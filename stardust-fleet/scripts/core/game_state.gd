# Role: Game state that ties resources, ShipLayout and production together (docs/MODULE_SPECS.md section 8)
# Usage: var g := GameState.new_game(module_defs, crew_defs, deco_defs, ship_class); g.tick(delta)
# Author: YeonJu / Version : 1.0
class_name GameState
extends RefCounted

# Stateful container (exception to the static-calculation rule, like ShipLayout).
# *_defs: id -> data/*.json entry, passed in by the caller; this class never reads files.

const OK := 0
const ERR_COST := 100  # not enough resources (placement errors are ShipLayout codes)

# NEEDS CONFIRMATION: initial proposals, tune in prototype.
const LEVEL_COST_GROWTH := 1.10  # level-up cost = build_cost * growth^level (design.md: 1.07 ~ 1.15)
const START_RESOURCES := {"scrap": 50.0}

var resources := {}  # resource id -> BigNum
var layout: ShipLayout
var crew_roster := CrewRoster.new()  # owned crew, level and exp (save version 2)
var inventory := Inventory.new()     # owned decorations and currencies (save version 2)
var missions := MissionLog.new()     # expedition progress (save version 2)
var module_defs: Dictionary
var crew_defs: Dictionary
var deco_defs: Dictionary


func _init(p_layout: ShipLayout, p_module_defs: Dictionary, p_crew_defs: Dictionary, p_deco_defs: Dictionary) -> void:
	layout = p_layout
	module_defs = p_module_defs
	crew_defs = p_crew_defs
	deco_defs = p_deco_defs


# Empty grid of the given ship class (ship_class.json entry) with START_RESOURCES.
# NEEDS CONFIRMATION: starting crew and decorations (design.md chapter 1 unlocks crew
# placement, the first decoration and normal summons); a new game owns none yet.
static func new_game(p_module_defs: Dictionary, p_crew_defs: Dictionary, p_deco_defs: Dictionary,
		ship_class: Dictionary) -> GameState:
	var grid := ShipLayout.new(int(ship_class.get("grid_cols", 0)), int(ship_class.get("grid_rows", 0)),
		int(ship_class.get("chapter", 1)))
	var g := GameState.new(grid, p_module_defs, p_crew_defs, p_deco_defs)
	for id in START_RESOURCES:
		g.resources[id] = BigNum.from_float(float(START_RESOURCES[id]))
	return g


# state: SaveGame.decode(...)["state"] = {resources, layout, crew_roster, inventory, missions, saved_unix}.
# A state without roster / inventory / missions is completed like version 1 data (SaveGame.complete_state).
static func from_save(state: Dictionary, p_module_defs: Dictionary, p_crew_defs: Dictionary,
		p_deco_defs: Dictionary) -> GameState:
	var s := SaveGame.complete_state(state)
	var g := GameState.new(s["layout"], p_module_defs, p_crew_defs, p_deco_defs)
	g.crew_roster = s["crew_roster"]
	g.inventory = s["inventory"]
	g.missions = s["missions"]
	var res: Dictionary = state.get("resources", {})
	for id in res:
		g.resources[str(id)] = res[id]
	return g


func to_save() -> Dictionary:
	return {"resources": resources, "layout": layout, "crew_roster": crew_roster, "inventory": inventory,
		"missions": missions}


func get_amount(resource_id: String) -> BigNum:
	return resources.get(resource_id, BigNum.from_float(0.0))


# Resource id -> BigNum per second, summed over production rooms (v1.1 formula, sections 2 and 4).
# Unknown crew or decoration ids are skipped.
func per_sec() -> Dictionary:
	var ids := layout.instance_ids()
	var ambience := ambience_bonus()
	var rates := {}
	for id in ids:
		var m: Dictionary = layout.get_module(id)
		var def: Dictionary = m["def"]
		if def.get("category", "") != "production" or def.get("main_resource") == null:
			continue
		var crews := _room_crews(id)
		var races: Array = []
		for c in crews:
			races.append(c["race"])
		var styles: Array = []
		for deco in _room_decos(id):
			styles.append(str(deco.get("style", "")))
		var module := {"main_role": str(def.get("main_role", "")), "level": int(m["level"]),
			"slots_by_level": def.get("slots_by_level", [])}
		var rate := ModuleProduction.calc_per_sec(BigNum.from_float(float(def.get("base_per_sec", 0))), module,
			crews, Ambience.style_bonus(races, styles), ambience)
		var res_id: String = str(def["main_resource"])
		rates[res_id] = rate if not rates.has(res_id) else rates[res_id].add(rate)
	return rates


# Ship-wide ambience bonus (section 4-1) from every room and its decorations.
func ambience_bonus() -> float:
	var room_values: Array = []
	for id in layout.instance_ids():
		var def: Dictionary = layout.get_module(id)["def"]
		var points: Array = []
		for deco in _room_decos(id):
			points.append(float(deco.get("ambience_points", 0)))
		room_values.append(Ambience.room_ambience(float(def.get("ambience_base", 0)), points))
	return Ambience.ambience_bonus(Ambience.ship_ambience(room_values))


func tick(dt: float) -> void:
	var rates := per_sec()
	for id in rates:
		resources[id] = get_amount(id).add(rates[id].mul_float(dt))


# Returns the gained amounts {resource id: BigNum} (OfflineReward cap and efficiency apply).
func apply_offline(saved_unix: int, now_unix: int) -> Dictionary:
	var rates := per_sec()
	var gained := {}
	for id in rates:
		gained[id] = OfflineReward.calc(rates[id], saved_unix, now_unix)
		resources[id] = get_amount(id).add(gained[id])
	return gained


func can_afford(cost: Dictionary) -> bool:
	for id in cost:
		if not get_amount(id).gte(cost[id]):
			return false
	return true


# Placement errors are checked first and cost nothing. Returns {error, instance_id}.
func build_module(module_id: String, col: int, row: int) -> Dictionary:
	if not module_defs.has(module_id):
		return {"error": ShipLayout.ERR_NO_MODULE, "instance_id": 0}
	var def: Dictionary = module_defs[module_id]
	var err := layout.can_place(def, col, row)
	if err != ShipLayout.OK:
		return {"error": err, "instance_id": 0}
	var cost := _scaled_cost(def, 1.0)
	if not can_afford(cost):
		return {"error": ERR_COST, "instance_id": 0}
	_spend(cost)
	return layout.place_module(def, col, row)


# {resource id: BigNum}; empty for an unknown instance. No level cap.
func level_up_cost(instance_id: int) -> Dictionary:
	var m := layout.get_module(instance_id)
	if m.is_empty():
		return {}
	return _scaled_cost(m["def"], pow(LEVEL_COST_GROWTH, float(m["level"])))


func level_up(instance_id: int) -> int:
	var m := layout.get_module(instance_id)
	if m.is_empty():
		return ShipLayout.ERR_NO_MODULE
	var cost := level_up_cost(instance_id)
	if not can_afford(cost):
		return ERR_COST
	_spend(cost)
	return layout.set_module_level(instance_id, int(m["level"]) + 1)


func _scaled_cost(def: Dictionary, factor: float) -> Dictionary:
	var cost := {}
	var base: Dictionary = def.get("build_cost", {})
	for id in base:
		cost[str(id)] = BigNum.from_float(float(base[id]) * factor)
	return cost


func _spend(cost: Dictionary) -> void:
	for id in cost:
		resources[id] = get_amount(id).sub(cost[id])


# Crew dicts for ModuleProduction in assignment order; level comes from the roster (1 if not owned).
func _room_crews(instance_id: int) -> Array:
	var result: Array = []
	for crew_id in layout.room_crew(instance_id):
		if crew_defs.has(crew_id):
			var c: Dictionary = crew_defs[crew_id]
			result.append({"grade": int(c.get("grade", 1)), "race": str(c.get("race", "")),
				"role": str(c.get("role", "")), "level": crew_roster.level(crew_id)})
	return result


func _room_decos(instance_id: int) -> Array:
	var result: Array = []
	for deco_id in layout.room_decorations(instance_id):
		if deco_defs.has(deco_id):
			result.append(deco_defs[deco_id])
	return result
