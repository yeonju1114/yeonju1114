# Role: Game state that ties resources, ShipLayout and production together (docs/MODULE_SPECS.md section 8)
# Usage: var g := GameState.new_game(module_defs, crew_defs, deco_defs, ship_class); g.tick(delta)
# Author: YeonJu / Version : 1.0
class_name GameState
extends RefCounted

# Stateful container (exception to the static-calculation rule, like ShipLayout).
# *_defs: id -> data/*.json entry, passed in by the caller; this class never reads files.

const OK := 0
const ERR_COST := 100  # not enough resources (placement errors are ShipLayout codes)
const ERR_NOT_OWNED := 101       # crew or decoration not owned / none left to place
const ERR_ON_MISSION := 102      # crew is away on an expedition
const ERR_PARTY_SIZE := 103      # 1 .. MissionRules.PARTY_MAX crew
const ERR_BAD_INDEX := 104       # no queued / active mission at that index
const ERR_NOT_READY := 105       # expedition not back yet
const ERR_NOT_FOR_SALE := 106    # decoration source is not "shop"
const ERR_NO_DATA := 107         # no crew / ship class data to use
const ERR_LOCKED_STORY := 108    # ship upgrade needs the chapter boss cleared
const ERR_MAX_CHAPTER := 109     # last chapter of this build
const ERR_SHIP_LOCKED := 110     # ship class not sold yet in this chapter
const ERR_SHIP_OWNED := 111      # same or bigger ship class already owned
const ERR_NO_WORKSHOP := 112     # crafting needs a workshop of the item's grade level
const ERR_SLOTS_FULL := 113      # every exterior part slot is in use
const ERR_WRONG_SLOT := 114      # item is not equipment for that slot
const ERR_STYLE_LOCKED := 115    # ship style needs a crew of its race (ship_design.md 1-4)
const ERR_BAD_NAME := 116        # ship name too long
const ERR_BAD_SPOT := 117        # hardpoint index out of range or taken
const ERR_FIXED_ROOM := 118      # bridge / engine room are placed by the ship, not by the player (ship_design.md 3-2)
const ERR_MAX_LEVEL := 119       # room is at its max_level
const ERR_TRAVEL := 120          # not a lane from here, sector locked or already travelling (galaxy_design.md 1)
const ERR_NODE := 121            # node not here, already yours or already contested (galaxy_design.md 4)
const ERR_NODE_CAP := 122        # node count is at the ship tier
const ERR_FLEET_FULL := 123      # every escort slot of this ship tier is used (galaxy_design.md 6-1)
const ERR_FLEET := 124           # no such escort, not damaged, or out on a contest
const ERR_SIEGE := 125           # star siege not open here (control, owner, manager, already under way) (galaxy_design.md 5)
const ERR_PACT := 126            # alliance pact needs a friendly owner and the siege control
const ERR_WAR := 127             # no war, side already picked, not in the war system or no fights left (galaxy_design.md 6-3)
const ERR_ENDING := 128          # no ending to pick yet, or not one of the choices (galaxy_extras_design.md 2-3)
const ERR_MERGE := 129           # part merge: top tier, tier not open yet (act / workshop level) or fewer than 2 free
const ERR_MEDAL := 131           # medal shop: unknown item, act not reached, bought out (once / this week) or bad target
const ERR_LATE := 132            # garden / dark matter: act not reached, empty or busy bed, no seed, research done or locked
const ERR_WARP := 130            # warp not open yet (act 3 boss), or research at its top / unknown

# NEEDS CONFIRMATION: initial proposals, tune in prototype.
const LEVEL_COST_GROWTH := 1.10  # level-up cost = build_cost * growth^level (design.md: 1.07 ~ 1.15)
const START_RESOURCES := {"scrap": 50.0}
# BETA DEFAULT (docs/BETA.md): start pack given by apply_start_pack() to a new game.
const START_CREW := ["crew_human_001"]
const START_DECORATIONS := {"deco_plant_01": 1}
const START_CURRENCIES := {"route_coin": 20}
const WORK_EXP_SEC := 60.0      # crew working in a production room gain 1 exp per minute (online only)
const DECO_PRICE_BY_GRADE := [30.0, 80.0, 200.0, 500.0, 1200.0]  # scrap, shop decorations only
const DECO_PRICE_RESOURCE := "scrap"
const SHIP_UPGRADE_COST := {1: {"scrap": 500.0, "ore": 200.0}, 2: {"scrap": 3000.0, "ore": 1500.0, "fuel": 300.0},
	3: {"scrap": 12000.0, "ore": 6000.0, "fuel": 1200.0}, 4: {"scrap": 40000.0, "ore": 20000.0, "fuel": 4000.0},
	5: {"scrap": 120000.0, "ore": 60000.0, "fuel": 12000.0}}  # NEEDS CONFIRMATION: acts 3-6 numbers are first drafts
const BETA_MAX_CHAPTER := 6     # galaxy v3.8 phase 5 opens acts 3-6 (sectors, missions, bosses; other act features later)

var resources := {}  # resource id -> BigNum
var layout: ShipLayout
var crew_roster := CrewRoster.new()  # owned crew, level and exp (save version 2)
var inventory := Inventory.new()     # owned decorations and currencies (save version 2)
var missions := MissionLog.new()     # expedition progress (save version 2)
var outfit := ShipOutfit.new()       # items, crew equipment, exterior parts and paint (design.md 3-7)
var item_defs := {}      # id -> item.json entry (set by the caller)
var part_defs := {}      # id -> ship_part.json entry (set by the caller)
var progress := SaveGame.PROGRESS_DEFAULTS.duplicate()  # summon pity, counts, next mission time (save version 3)
var module_defs: Dictionary
var crew_defs: Dictionary
var deco_defs: Dictionary
var mission_defs := {}   # id -> mission.json entry (set by the caller)
var galaxy := {}         # GalaxyRules.build(galaxy.json) (set by the caller; empty = no galaxy rules, old tests)
var faction_defs := {}   # id -> faction.json entry
var escort_defs := {}    # id -> escort.json entry
var tutorial_steps: Array = []   # data/tutorial.json steps (first 30 minutes guide)
var end_lines: Array = []        # [{kind, at}] leaning milestones for a Mochi line (not saved)
var fleet: Array = []    # my escorts: [{id, row, repair (unix until repaired, 0 = ready), out (mission id or "")}] (save "fleet")
var control := {}        # my control per system: system id -> {pct, pact (0/1), toll (unix)} (save field "control")
var war := {}            # current faction war: {id, sys, atk, def, end, side, wins, fights, counter} (save field "war")
var owners := {}         # system id -> faction that took it in a war (overrides galaxy.json; save field "war")
var garden_now := 0      # last clock seen by update_voyages (star flowers bloom by it; not saved)
var garden := {}         # garden beds: room instance id (String) -> [[plant index, planted unix] or []] (save field "garden")
var nodes := {}          # my resource nodes: node id -> {lv, since, raid} (unix seconds; save field "nodes")
var npc_defs := {}       # id -> npc_ship.json entry (set by the caller; drawing only, ship_design.md 10)
var ship_classes := []   # ship_class.json entries (set by the caller)
var _work_seconds := 0.0
var gain_tally := {}         # id -> BigNum produced (and item id -> count) since the last collect_all (not saved)
var voyage_log: Array = []   # last VOYAGE_LOG_MAX voyage results (not saved)
const VOYAGE_LOG_MAX := 8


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
	var start: Dictionary = ship_class.get("start_hull", {}) if ship_class.get("start_hull") is Dictionary else {}
	if not start.is_empty():
		grid.set_hull_rect(0, 0, int(start.get("cols", grid.cols)), int(start.get("rows", grid.rows)))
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
	g.progress = s["progress"].duplicate()
	g.outfit = s["outfit"]
	g.nodes = (s.get("nodes", {}) as Dictionary).duplicate(true)
	g.garden = (s.get("garden", {}) as Dictionary).duplicate(true)
	g.fleet = (s.get("fleet", []) as Array).duplicate(true)
	g.control = (s.get("control", {}) as Dictionary).duplicate(true)
	var w: Dictionary = s.get("war", {}) if s.get("war") is Dictionary else {}
	g.war = (w.get("cur", {}) as Dictionary).duplicate(true)
	g.owners = (w.get("owners", {}) as Dictionary).duplicate(true)
	var res: Dictionary = state.get("resources", {})
	for id in res:
		g.resources[str(id)] = res[id]
	return g


func to_save() -> Dictionary:
	return {"resources": resources, "layout": layout, "crew_roster": crew_roster, "inventory": inventory,
		"missions": missions, "progress": progress, "outfit": outfit, "nodes": nodes, "fleet": fleet,
		"control": control, "war": {"cur": war, "owners": owners}, "garden": garden}


# Gives the beta start pack (crew, decoration, coins) to a new game.
func apply_start_pack() -> void:
	for crew_id in START_CREW:
		crew_roster.add(crew_id)
	for deco_id in START_DECORATIONS:
		inventory.add_decoration(deco_id, int(START_DECORATIONS[deco_id]))
	for cur in START_CURRENCIES:
		inventory.add_currency(cur, int(START_CURRENCIES[cur]))
	TutorialRules.start(self)


func get_amount(resource_id: String) -> BigNum:
	return resources.get(resource_id, BigNum.from_float(0.0))


# Resource id -> BigNum per second, summed over production rooms (v1.1 formula, sections 2 and 4).
# Unknown crew or decoration ids are skipped.
func per_sec() -> Dictionary:
	var ambience := ambience_bonus()
	var rates := {}
	for id in layout.instance_ids():
		var rate = _room_rate(id, ambience)
		if rate == null:
			continue
		var res_id: String = str(layout.get_module(id)["def"]["main_resource"])
		rates[res_id] = rate if not rates.has(res_id) else rates[res_id].add(rate)
	return rates


# {resource, rate: BigNum} of one production room; empty for other rooms.
func room_rate(instance_id: int) -> Dictionary:
	var rate = _room_rate(instance_id, ambience_bonus())
	if rate == null:
		return {}
	return {"resource": str(layout.get_module(instance_id)["def"]["main_resource"]), "rate": rate}


# BigNum per second, or null for a non-production room.
func _room_rate(id: int, ambience: float):
	var m: Dictionary = layout.get_module(id)
	if m.is_empty():
		return null
	var def: Dictionary = m["def"]
	if def.get("category", "") != "production" or def.get("main_resource") == null:
		return null
	var crews := _room_crews(id)
	var races: Array = []
	for c in crews:
		races.append(c["race"])
	var styles: Array = []
	for deco in _room_decos(id):
		styles.append(str(deco.get("style", "")))
	var module := {"main_role": str(def.get("main_role", "")), "level": int(m["level"]),
		"slots_by_level": def.get("slots_by_level", [])}
	var rate: BigNum = ModuleProduction.calc_per_sec(BigNum.from_float(float(def.get("base_per_sec", 0))), module,
		crews, Ambience.style_bonus(races, styles), ambience)
	var extra := room_work_bonus(id) + float(OutfitRules.part_effects(outfit.parts, part_defs)["production"]) \
		+ float(room_zone(id)["production"])
	rate = rate.mul_float(1.0 + extra) if extra > 0.0 else rate
	return rate.mul_float(warp_bonus()) if int(progress.get("coords_total", 0)) > 0 else rate


# Production bonus of one room from crew tools and work furniture (0.1 = +10%).
func room_work_bonus(instance_id: int) -> float:
	var bonus := 0.0
	var slots: int = ModuleProduction.slots_for_level(layout.get_module(instance_id)["def"].get("slots_by_level", []),
		int(layout.get_module(instance_id)["level"]))
	var crew_ids: Array = layout.room_crew(instance_id)
	for k in mini(crew_ids.size(), slots):
		bonus += float(OutfitRules.gear_bonus(outfit.equipped(crew_ids[k]), item_defs)["work"])
	for deco in _room_decos(instance_id):
		bonus += float(deco.get("work", 0.0))
	return bonus


# Ship-wide ambience bonus (section 4-1) from every room and its decorations.
func ambience_bonus() -> float:
	var room_values: Array = []
	for id in layout.instance_ids():
		var def: Dictionary = layout.get_module(id)["def"]
		var points: Array = []
		for deco in _room_decos(id):
			points.append(float(deco.get("ambience_points", 0)))
		room_values.append(Ambience.room_ambience(float(def.get("ambience_base", 0)) + float(room_zone(id)["ambience"])
			+ LateRules.STAR_AMBIENCE * garden_stars(id), points))
	return Ambience.ambience_bonus(Ambience.ship_ambience(room_values))


func tick(dt: float) -> void:
	var rates := per_sec()
	for id in rates:
		var amount: BigNum = rates[id].mul_float(dt)
		resources[id] = get_amount(id).add(amount)
		gain_tally[id] = gain_tally.get(id, BigNum.from_float(0.0)).add(amount)
		note_earned(str(id), amount.to_float())
	_settle_currencies()
	_work_seconds += dt
	while _work_seconds >= WORK_EXP_SEC:
		_work_seconds -= WORK_EXP_SEC
		for id in layout.instance_ids():
			if layout.get_module(id)["def"].get("category", "") == "production":
				for crew_id in layout.room_crew(id):
					crew_roster.add_exp(crew_id, 1)
		_rest_exp()


# Whole coins produced by rooms (e.g. trade hub route_coin) move from resources to the inventory;
# the fraction stays in resources until it adds up.
func _settle_currencies() -> void:
	for cur in MissionRules.CURRENCY_IDS:
		if not resources.has(cur):
			continue
		var whole := int(floor(get_amount(cur).to_float()))
		if whole > 0:
			inventory.add_currency(cur, whole)
			resources[cur] = get_amount(cur).sub(BigNum.from_float(float(whole)))


# Inventory coins (route_coin, signal_coin, awakening_shard ...) shown with resources.
func coin(currency_id: String) -> int:
	return inventory.currency(currency_id)


# Returns the gained amounts {resource id: BigNum} (OfflineReward cap and efficiency apply).
func apply_offline(saved_unix: int, now_unix: int) -> Dictionary:
	var rates := per_sec()
	var gained := {}
	for id in rates:
		gained[id] = OfflineReward.calc(rates[id], saved_unix, now_unix, OfflineReward.OFFLINE_EFFICIENCY, offline_cap())
		resources[id] = get_amount(id).add(gained[id])
		note_earned(str(id), (gained[id] as BigNum).to_float())
	_settle_currencies()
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
	if ShipZones.is_fixed(def):
		return {"error": ERR_FIXED_ROOM, "instance_id": 0}
	if def.has("research") and not has_dm(str(def["research"])):
		return {"error": ERR_LATE, "instance_id": 0}
	var err := layout.can_place(def, col, row)
	if err != ShipLayout.OK:
		return {"error": err, "instance_id": 0}
	var cost := _scaled_cost(def, 1.0)
	if not can_afford(cost):
		return {"error": ERR_COST, "instance_id": 0}
	_spend(cost)
	var placed := layout.place_module(def, col, row)
	if module_id == LateRules.GARDEN_ID and layout.chapter >= LateRules.GARDEN_CHAPTER and int(progress.get("garden_seeded", 0)) == 0:
		progress["garden_seeded"] = 1   # first garden in act 4+: a few seeds to start
		for pl in LateRules.PLANTS:
			inventory.add_currency(LateRules.SEED_PREFIX + str(pl), LateRules.START_SEEDS)
	return placed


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
	var max_level := int(m["def"].get("max_level", 0))
	if ShipZones.is_fixed(m["def"]) and max_level <= 1:
		return ERR_FIXED_ROOM
	if max_level > 0 and int(m["level"]) >= max_level:
		return ERR_MAX_LEVEL
	var cost := level_up_cost(instance_id)
	if not can_afford(cost):
		return ERR_COST
	_spend(cost)
	return layout.set_module_level(instance_id, int(m["level"]) + 1)


# ---------------------------------------------------------------- hull building (design.md 3-5)

# {resource id: BigNum} for one hull cell of the current ship class (ship_class.json hull_cost).
func hull_cost() -> Dictionary:
	return _scaled_cost({"build_cost": current_ship_class().get("hull_cost", {})}, 1.0)


func build_hull(col: int, row: int) -> int:
	var err := layout.can_build_hull(col, row)
	if err != ShipLayout.OK:
		return err
	var cost := hull_cost()
	if cost.is_empty():
		return ERR_NO_DATA
	if not can_afford(cost):
		return ERR_COST
	_spend(cost)
	return layout.build_hull(col, row)


# Grows the grid to the current ship class frame (older saves had smaller frames). Hull stays.
func fit_frame() -> void:
	var c := current_ship_class()
	if c.is_empty():
		return
	layout.resize_grid(maxi(layout.cols, int(c.get("grid_cols", 0))), maxi(layout.rows, int(c.get("grid_rows", 0))),
		layout.chapter)
	var m := ShipShape.mask(ship_tier(), layout.cols, layout.rows)
	var cells: Array = layout.hull_cells()
	var outside := false
	for cell in cells:
		if not m.has(cell):
			outside = true
	if outside:  # older saves: move the hull into the silhouette when it fits as a whole
		var off := ShipShape.fit_offset(m, cells, layout.cols, layout.rows)
		var fits := true
		for cell in cells:
			if not m.has(cell + off):
				fits = false
		if fits:
			layout.shift(off.x, off.y)
	layout.set_mask(m)
	ensure_fixed_rooms()


# Removes a room (no refund). Its decorations go back to the inventory, its crew become idle.
func demolish(instance_id: int) -> int:
	if layout.get_module(instance_id).is_empty():
		return ShipLayout.ERR_NO_MODULE
	if ShipZones.is_fixed(layout.get_module(instance_id)["def"]):
		return ERR_FIXED_ROOM
	layout.remove_module(instance_id)
	return OK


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


# ---------------------------------------------------------------- crew placement


# "mission", "room" or "idle" for an owned crew ("" if not owned).
func crew_status(crew_id: String) -> String:
	if not crew_roster.has(crew_id):
		return ""
	if missions.busy_crew().has(crew_id):
		return "mission"
	var loc := layout.crew_location(crew_id)
	if loc > 0:
		return "room"
	return "idle"


# Moves an owned crew into a room (out of its old room first). Crew on a mission cannot move.
func assign_crew(crew_id: String, instance_id: int) -> int:
	if not crew_roster.has(crew_id):
		return ERR_NOT_OWNED
	if missions.busy_crew().has(crew_id):
		return ERR_ON_MISSION
	var old := layout.crew_location(crew_id)
	if old == instance_id:
		return OK
	layout.unassign_crew(crew_id)
	var err := layout.assign_crew(crew_id, instance_id)
	if err != ShipLayout.OK:
		if old > 0:
			layout.assign_crew(crew_id, old)
		elif old == ShipLayout.EXPEDITION:
			layout.assign_expedition(crew_id)
		return err
	return OK


func unassign_crew(crew_id: String) -> int:
	if not crew_roster.has(crew_id):
		return ERR_NOT_OWNED
	if missions.busy_crew().has(crew_id):
		return ERR_ON_MISSION
	layout.unassign_crew(crew_id)
	return OK


# ---------------------------------------------------------------- decorations


# {resource id: BigNum}; empty if the decoration is not sold in the shop.
func deco_base_price(deco_id: String) -> float:
	var def: Dictionary = deco_defs.get(deco_id, {})
	if def.is_empty() or str(def.get("source", "")) != "shop":
		return 0.0
	return float(DECO_PRICE_BY_GRADE[clampi(int(def.get("grade", 1)), 1, 5) - 1])


# Shop price after the managed-system discount for the decoration's style (galaxy_extras_design.md 1).
func deco_price(deco_id: String) -> Dictionary:
	var base := deco_base_price(deco_id)
	if base <= 0.0:
		return {}
	var off := deco_discount(str(deco_defs[deco_id].get("style", "")))
	return {DECO_PRICE_RESOURCE: BigNum.from_float(floorf(base * (1.0 - off)))}


# Managed systems whose first owner matches the style: 10% each (pact 5%), up to 30%.
func deco_discount(style: String) -> float:
	var off := 0.0
	for sys in control:
		var first := str(galaxy.get("systems", {}).get(sys, {}).get("owner", ""))
		if style == "" or str(GalaxyRules.STYLE_OF_FACTION.get(first, "")) != style:
			continue
		if is_manager(str(sys)):
			off += GalaxyRules.MANAGER_DECO_OFF
		elif has_pact(str(sys)):
			off += GalaxyRules.PACT_DECO_OFF
	return minf(off, GalaxyRules.MANAGER_DECO_CAP)


func buy_decoration(deco_id: String) -> int:
	var price := deco_price(deco_id)
	if price.is_empty():
		return ERR_NOT_FOR_SALE
	if not can_afford(price):
		return ERR_COST
	_spend(price)
	inventory.add_decoration(deco_id, 1)
	return OK


# Places an owned, unplaced copy at the spot; a decoration already there goes back to the inventory.
func place_decoration(instance_id: int, spot_index: int, deco_id: String) -> int:
	if layout.get_module(instance_id).is_empty():
		return ShipLayout.ERR_NO_MODULE
	var spots := int(layout.get_module(instance_id)["def"].get("deco_spots", 0))
	if spot_index < 0 or spot_index >= spots:
		return ShipLayout.ERR_BAD_SPOT
	if inventory.available_decoration(layout, deco_id) <= 0:
		return ERR_NOT_OWNED
	layout.remove_decoration(instance_id, spot_index)
	return layout.place_decoration(instance_id, spot_index, deco_id)


# Returns the removed deco id ("" if the spot was empty).
func remove_decoration(instance_id: int, spot_index: int) -> String:
	return layout.remove_decoration(instance_id, spot_index)


# deco id at each spot of a room ("" for empty spots).
func room_spots(instance_id: int) -> Array:
	var m := layout.get_module(instance_id)
	if m.is_empty():
		return []
	var spots: Array = []
	spots.resize(int(m["def"].get("deco_spots", 0)))
	spots.fill("")
	var d: Dictionary = layout.to_dict()
	for e in d["decorations"]:
		if int(e["instance"]) == instance_id and int(e["spot"]) < spots.size():
			spots[int(e["spot"])] = str(e["deco_id"])
	return spots


# ---------------------------------------------------------------- summon


# kind = Summon.NORMAL / ADVANCED. Returns {error, crew_id, grade, duplicate, shards}.
func summon(kind: String, rng: RandomNumberGenerator) -> Dictionary:
	var result := {"error": OK, "crew_id": "", "grade": 0, "duplicate": false, "shards": 0}
	if not Summon.COST.has(kind) or crew_defs.is_empty():
		result["error"] = ERR_NO_DATA
		return result
	var cost: Dictionary = Summon.COST[kind]
	for cur in cost:
		if coin(cur) < int(cost[cur]):
			result["error"] = ERR_COST
			return result
	for cur in cost:
		inventory.spend_currency(cur, int(cost[cur]))
	var grade := Summon.roll_grade(Summon.RATES[kind], rng.randf())
	if int(progress["summons"]) == 0 and TutorialRules.active(self):  # first summon in the guide: 2 stars or more
		grade = maxi(grade, TutorialRules.FIRST_SUMMON_MIN_GRADE)
	if kind == Summon.ADVANCED:
		var since_hero := int(progress["summon_since_hero"])
		var since_legend := int(progress["summon_since_legend"])
		grade = Summon.apply_pity(grade, since_hero, since_legend)
		var nxt := Summon.next_pity(grade, since_hero, since_legend)
		progress["summon_since_hero"] = nxt[0]
		progress["summon_since_legend"] = nxt[1]
	progress["summons"] = int(progress["summons"]) + 1
	var ether := LateRules.RESONANCE_MULT if kind == Summon.ADVANCED and has_dm("dm_resonance") else 1.0
	var crew_id := Summon.pick_crew(crew_defs, grade, rng.randf(), ether)
	var actual_grade := int(crew_defs[crew_id].get("grade", grade))
	result["crew_id"] = crew_id
	result["grade"] = actual_grade
	if not crew_roster.add(crew_id):
		result["duplicate"] = true
		result["shards"] = Summon.shards_for(actual_grade)
		inventory.add_currency(Summon.SHARD_ID, result["shards"])
	return result


# ---------------------------------------------------------------- expeditions


func _mission_unlocked(def: Dictionary) -> bool:
	return int(def.get("chapter", 1)) <= layout.chapter and _mission_here(def) and not def.get("contest", false) \
		and not boss_locked(def)


# Act 2+ bosses wait for 30% control of the act's key system (galaxy_extras_design.md 3); cleared bosses stay open.
func boss_locked(def: Dictionary) -> bool:
	if str(def.get("type", "")) != "boss" or galaxy.is_empty():
		return false
	var key := key_system(int(def.get("chapter", 1)))
	return key != "" and missions.clear_count(str(def.get("id", ""))) == 0 and control_of(key) < GalaxyRules.KEY_CONTROL


func key_system(chapter: int) -> String:
	for sec in galaxy.get("sectors", {}).values():
		if int(sec.get("chapter", 0)) == chapter:
			return str(sec.get("key_system", ""))
	return ""


# Missions belong to a system (galaxy_design.md 3): the board shows the system the ship is in.
func _mission_here(def: Dictionary) -> bool:
	if galaxy.is_empty() or not def.has("system"):
		return true
	return not traveling() and str(def["system"]) == current_system()


# ---------------------------------------------------------------- galaxy (galaxy_design.md 1-3)


func _system_at(key: String) -> String:
	var order: Array = galaxy.get("order", [])
	var i := int(progress.get(key, 0)) - 1
	return str(order[i]) if i >= 0 and i < order.size() else ""


func current_system() -> String:
	if galaxy.is_empty():
		return ""
	var at := _system_at("system_at")
	return at if not at.is_empty() else str(galaxy.get("start_system", ""))


func traveling() -> bool:
	return not _system_at("travel_to").is_empty()


func travel_target() -> String:
	return _system_at("travel_to")


func travel_left(now_unix: int) -> int:
	return maxi(int(progress.get("arrive_unix", 0)) - now_unix, 0) if traveling() else 0


func sector_open(sector_id: String) -> bool:
	var s: Dictionary = galaxy.get("sectors", {}).get(sector_id, {})
	if s.is_empty():
		return false
	var flag := str(s.get("open_flag", ""))
	return flag.is_empty() or missions.has_story_flag(flag) or layout.chapter >= int(s.get("chapter", 1))


func system_open(system_id: String) -> bool:
	var d: Dictionary = galaxy.get("systems", {}).get(system_id, {})
	return not d.is_empty() and sector_open(str(d.get("sector", "")))


func can_travel(to: String) -> int:
	if galaxy.is_empty() or traveling() or to == current_system() or not system_open(to):
		return ERR_TRAVEL
	if not GalaxyRules.neighbors(galaxy, current_system()).has(to):
		return ERR_TRAVEL
	if not free_lane(to) and not get_amount("fuel").gte(BigNum.from_float(GalaxyRules.TRAVEL_FUEL)):
		return ERR_COST
	return OK


# Managed system to managed system: no fuel, half the time (galaxy_extras_design.md 1).
func free_lane(to: String) -> bool:
	return is_manager(current_system()) and is_manager(to)


func docked_managed() -> bool:
	return not traveling() and is_manager(current_system())


func travel(to: String, now_unix: int) -> int:
	var err := can_travel(to)
	if err != OK:
		return err
	var free := free_lane(to)
	if not free:
		resources["fuel"] = get_amount("fuel").sub(BigNum.from_float(GalaxyRules.TRAVEL_FUEL))
	missions.queue.clear()  # the old board stays behind (missions already out keep running)
	progress["travel_to"] = (galaxy["order"] as Array).find(to) + 1
	progress["arrive_unix"] = now_unix + (GalaxyRules.TRAVEL_SEC / 2 if free else GalaxyRules.TRAVEL_SEC)
	return OK


# Arrives when the time is up: two missions of the new system show at once.
# Returns the system id arrived at, or "".
func update_travel(now_unix: int) -> String:
	if not traveling() or int(progress.get("arrive_unix", 0)) > now_unix:
		return ""
	var to := travel_target()
	progress["system_at"] = progress["travel_to"]
	progress["travel_to"] = 0
	progress["arrive_unix"] = 0
	var bit := 1 << system_chapter(to)
	if system_chapter(to) >= 2 and int(progress.get("sectors_seen", 0)) & bit == 0:
		add_end("new_sector")
	progress["sectors_seen"] = int(progress.get("sectors_seen", 0)) | bit
	progress["next_mission_unix"] = now_unix - MissionRules.SPAWN_SEC
	return to


# Mission ids of a system the player can see (chapter open), for the galaxy panel.
func missions_at(system_id: String) -> Array:
	var out: Array = []
	for id in mission_defs:
		var d: Dictionary = mission_defs[id]
		if str(d.get("system", "")) == system_id and int(d.get("chapter", 1)) <= layout.chapter and not d.get("contest", false):
			out.append(str(id))
	out.sort()
	return out


# Galaxy data + factions; adds one contest mission per node (galaxy_design.md 4).
func set_galaxy(galaxy_json: Dictionary, factions: Dictionary) -> void:
	faction_defs = factions
	galaxy = GalaxyRules.build(galaxy_json)
	for id in galaxy["nodes"]:
		var m := GalaxyRules.contest_mission(galaxy["nodes"][id], faction_defs)
		mission_defs[m["id"]] = m
	for id in galaxy["systems"]:
		_build_siege(str(id))
	for ch in range(1, BETA_MAX_CHAPTER + 1):
		var wm := GalaxyRules.war_mission(ch)
		mission_defs[wm["id"]] = wm
	_abyss_defs()


# Siege mission of a system with its current owner (a war can change the owner).
func _build_siege(system_id: String) -> void:
	var sd: Dictionary = (galaxy["systems"].get(system_id, {}) as Dictionary).duplicate()
	sd["owner"] = system_owner(system_id)
	if GalaxyRules.FACTIONS.has(str(sd["owner"])):
		var sm := GalaxyRules.siege_mission(sd, system_chapter(system_id), faction_defs)
		mission_defs[sm["id"]] = sm


func node_owner(node_id: String) -> String:
	if nodes.has(node_id):
		return "me"
	return str(galaxy.get("nodes", {}).get(node_id, {}).get("owner", "none"))


func node_level(node_id: String) -> int:
	if nodes.has(node_id):
		return int(nodes[node_id].get("lv", 1))
	return int(galaxy.get("nodes", {}).get(node_id, {}).get("level", 1))


func nodes_at(system_id: String) -> Array:
	var out: Array = []
	for id in galaxy.get("nodes", {}):
		if str(galaxy["nodes"][id]["system"]) == system_id:
			out.append(str(id))
	out.sort()
	return out


func node_cap() -> int:
	return maxi(ship_tier(), 1) + (1 if has_dm("dm_anchor") else 0)


# Hours a node stores (void storage research: 8 -> 12 h).
func node_cap_sec() -> int:
	return LateRules.VAULT_CAP_SEC if has_dm("dm_vault") else GalaxyRules.NODE_CAP_SEC


func node_contested(node_id: String) -> bool:
	var mid := "mission_contest_" + node_id.trim_prefix("node_")
	for a in missions.active:
		if str(a["mission_id"]) == mid:
			return true
	return false


func can_contest(node_id: String) -> int:
	var n: Dictionary = galaxy.get("nodes", {}).get(node_id, {})
	if n.is_empty() or traveling() or str(n["system"]) != current_system() or nodes.has(node_id) or node_contested(node_id):
		return ERR_NODE
	if nodes.size() >= node_cap():
		return ERR_NODE_CAP
	return OK


func contest_mission_id(node_id: String) -> String:
	return "mission_contest_" + node_id.trim_prefix("node_")


# {power, chance, difficulty, duration_sec, type} for crew sent at a node.
func contest_preview(node_id: String, crew_ids: Array, now_unix: int = 0) -> Dictionary:
	var def: Dictionary = mission_defs.get(contest_mission_id(node_id), {})
	if def.is_empty():
		return {}
	return _fleet_preview(def, node_enemy_kind(node_id), crew_ids, now_unix)


func _fleet_preview(def: Dictionary, enemy: String, crew_ids: Array, now_unix: int) -> Dictionary:
	var crew_power := MissionRules.party_power(_party(crew_ids), str(def["type"]))
	var escorts := ready_escorts(now_unix)
	var escort_power := FleetRules.escorts_power(escorts, enemy)
	var power := crew_power + escort_power
	var difficulty := float(def["difficulty"])
	return {"power": power, "crew_power": crew_power, "escort_power": escort_power, "escorts": escorts.size(), "enemy_kind": enemy,
		"chance": MissionRules.success_chance(power, difficulty) if not crew_ids.is_empty() else 0.0,
		"difficulty": difficulty, "duration_sec": int(def["duration_sec"]), "type": str(def["type"])}


# Like dispatch(): judged now, crew leave their rooms, claim_mission gives the node on success.
func dispatch_contest(node_id: String, crew_ids: Array, now_unix: int, rng: RandomNumberGenerator) -> Dictionary:
	var err := can_contest(node_id)
	if err != OK:
		return {"error": err, "end_unix": 0}
	return _fleet_dispatch(contest_mission_id(node_id), contest_preview(node_id, crew_ids, now_unix), crew_ids, now_unix, rng,
		ERR_NODE)


func _fleet_dispatch(mission_id: String, preview: Dictionary, crew_ids: Array, now_unix: int, rng: RandomNumberGenerator,
		fail_code: int) -> Dictionary:
	if crew_ids.is_empty() or crew_ids.size() > MissionRules.PARTY_MAX:
		return {"error": ERR_PARTY_SIZE, "end_unix": 0}
	for crew_id in crew_ids:
		if not crew_roster.has(crew_id):
			return {"error": ERR_NOT_OWNED, "end_unix": 0}
		if missions.busy_crew().has(crew_id):
			return {"error": ERR_ON_MISSION, "end_unix": 0}
	var outcome := FleetRules.judge(float(preview["chance"]), rng.randf())
	var end_unix := now_unix + int(preview["duration_sec"])
	for crew_id in crew_ids:
		layout.unassign_crew(crew_id)
		layout.assign_expedition(crew_id)
	if missions.start(mission_id, crew_ids, now_unix, end_unix) != MissionLog.OK:
		for crew_id in crew_ids:
			layout.unassign_crew(crew_id)
		return {"error": fail_code, "end_unix": 0}
	missions.set_outcome(missions.active.size() - 1, outcome)
	for e in ready_escorts(now_unix):
		fleet[int(e["index"])]["out"] = mission_id
	return {"error": OK, "end_unix": end_unix}


# Amount waiting at one of my nodes.
func node_stash(node_id: String, now_unix: int) -> float:
	if not nodes.has(node_id):
		return 0.0
	var n: Dictionary = galaxy["nodes"].get(node_id, {})
	return GalaxyRules.stash(str(n.get("kind", "")), int(nodes[node_id]["lv"]), now_unix - int(nodes[node_id]["since"]),
		int(n.get("chapter", 1)), node_cap_sec()) \
		* node_mult(node_id)


# x1.1 for a node in a system I manage (galaxy_design.md 5).
func node_mult(node_id: String) -> float:
	var sys := str(galaxy.get("nodes", {}).get(node_id, {}).get("system", ""))
	var m := GalaxyRules.MANAGER_NODE_MULT if is_manager(sys) else 1.0
	return m * (1.0 + GalaxyRules.ENDLESS_NODE) if ending_kind() == "pioneer" else m


# Moves every stash into resources / coins (coins whole; the part of a coin still growing stays). Returns {id: amount}.
func harvest_nodes(now_unix: int) -> Dictionary:
	var out := {}
	for id in nodes:
		_harvest(str(id), now_unix, out)
	for sys in control:
		var t := toll_stash(str(sys), now_unix)
		if t > 0.0:
			resources["credit"] = get_amount("credit").add(BigNum.from_float(t))
			control[sys]["toll"] = now_unix
			var before := int(progress.get("toll_total", 0))
			progress["toll_total"] = before + int(t)
			add_end("toll", int(progress["toll_total"]) / GalaxyRules.TOLL_CREDITS_PER_POINT - before / GalaxyRules.TOLL_CREDITS_PER_POINT)
			out["credit"] = float(out.get("credit", 0.0)) + t
	return out


func _harvest(node_id: String, now_unix: int, out: Dictionary) -> void:
	var n: Dictionary = galaxy["nodes"].get(node_id, {})
	if n.is_empty():
		return
	var kind := str(n["kind"])
	var res := GalaxyRules.node_resource(kind)
	var lv := int(nodes[node_id]["lv"])
	var held := clampi(now_unix - int(nodes[node_id]["since"]), 0, node_cap_sec())
	var mult := node_mult(node_id)
	var ch := int(n.get("chapter", 1))
	var amount := GalaxyRules.stash(kind, lv, held, ch, node_cap_sec()) * mult
	if MissionRules.CURRENCY_IDS.has(res):
		var whole := int(floor(amount))
		if whole <= 0:
			return
		inventory.add_currency(res, whole)
		var used := int(ceil(float(whole) * 3600.0 / (GalaxyRules.node_rate(kind, lv, ch) * mult)))
		nodes[node_id]["since"] = maxi(int(nodes[node_id]["since"]), now_unix - node_cap_sec()) + used
		out[res] = int(out.get(res, 0)) + whole
		return
	if amount <= 0.0:
		return
	resources[res] = get_amount(res).add(BigNum.from_float(amount))
	note_earned(res, amount)
	nodes[node_id]["since"] = now_unix
	out[res] = float(out.get(res, 0.0)) + amount


func _tally_add(id: String, amount: float) -> void:
	var cur = gain_tally.get(id)
	gain_tally[id] = (cur as BigNum).add(BigNum.from_float(amount)) if cur is BigNum else BigNum.from_float(amount)


func upgrade_node(node_id: String) -> int:
	if not nodes.has(node_id) or int(nodes[node_id]["lv"]) >= GalaxyRules.NODE_MAX_LEVEL:
		return ERR_NODE
	var chapter := int(galaxy["nodes"][node_id]["chapter"])
	var cost := GalaxyRules.upgrade_cost(chapter, int(nodes[node_id]["lv"]))
	for id in cost:
		if not get_amount(id).gte(BigNum.from_float(float(cost[id]))):
			return ERR_COST
	for id in cost:
		resources[id] = get_amount(id).sub(BigNum.from_float(float(cost[id])))
	nodes[node_id]["lv"] = int(nodes[node_id]["lv"]) + 1
	return OK


# Retake raids (galaxy_design.md 4): every RAID_EVERY_SEC a node may be raided; the garrison holds by the usual chance.
# A lost node pays out its stash first. Returns [{node, held}].
func update_nodes(now_unix: int) -> Array:
	var events: Array = []
	for id in nodes.keys():
		var guard := 0
		while nodes.has(id) and int(nodes[id]["raid"]) <= now_unix and guard < GalaxyRules.RAID_CATCH_UP:
			guard += 1
			var at := int(nodes[id]["raid"])
			nodes[id]["raid"] = at + GalaxyRules.RAID_EVERY_SEC
			var r := RandomNumberGenerator.new()
			r.seed = hash([str(id), at])
			if r.randf() >= GalaxyRules.RAID_CHANCE:
				continue
			var n: Dictionary = galaxy["nodes"].get(id, {})
			var chapter := int(n.get("chapter", 1))
			var threat := GalaxyRules.node_difficulty(chapter, int(n.get("level", 1)), "raid") * GalaxyRules.RAID_THREAT_MULT
			var guard_power := GalaxyRules.garrison(chapter, int(nodes[id]["lv"]))
			if ending_kind() == "guardian":
				guard_power *= 1.0 + GalaxyRules.ENDLESS_GARRISON
			var hold := MissionRules.success_chance(guard_power, threat)
			var held := r.randf() < hold
			if held:
				add_control(str(n.get("system", "")), int(GalaxyRules.CONTROL_GAIN["hold"]), at)
				add_end("raid_held")
			else:
				var got := {}
				_harvest(str(id), at, got)
				for k in got:
					if not MissionRules.CURRENCY_IDS.has(k):
						_tally_add(str(k), float(got[k]))
				nodes.erase(id)
			events.append({"node": str(id), "held": held, "unix": at})
	return events


# ---------------------------------------------------------------- fleet (galaxy_design.md 6)


func escort_slots() -> int:
	return FleetRules.slots(ship_tier())


func escort_ready(index: int, now_unix: int) -> bool:
	if index < 0 or index >= fleet.size():
		return false
	return str(fleet[index].get("out", "")) == "" and int(fleet[index].get("repair", 0)) <= now_unix


func buy_escort(escort_id: String) -> int:
	var def: Dictionary = escort_defs.get(escort_id, {})
	if def.is_empty() or int(def.get("chapter", 1)) > layout.chapter:
		return ERR_FLEET
	if fleet.size() >= escort_slots():
		return ERR_FLEET_FULL
	var cost: Dictionary = def.get("cost", {})
	for id in cost:
		if not get_amount(id).gte(BigNum.from_float(float(cost[id]))):
			return ERR_COST
	for id in cost:
		resources[id] = get_amount(id).sub(BigNum.from_float(float(cost[id])))
	var kind := str(def.get("kind", "guard"))
	fleet.append({"id": escort_id, "row": str(FleetRules.BEST_ROW.get(kind, "front")), "repair": 0, "out": ""})
	return OK


func set_escort_row(index: int, row: String) -> int:
	if index < 0 or index >= fleet.size() or (row != "front" and row != "back"):
		return ERR_FLEET
	fleet[index]["row"] = row
	return OK


func repair_escort(index: int, now_unix: int) -> int:
	if index < 0 or index >= fleet.size() or int(fleet[index]["repair"]) <= now_unix:
		return ERR_FLEET
	var cost := FleetRules.repair_cost(int(fleet[index]["repair"]) - now_unix)
	if docked_managed():
		for id in cost:
			cost[id] = ceilf(float(cost[id]) * (1.0 - GalaxyRules.DOCK_REPAIR_OFF))
	for id in cost:
		if not get_amount(id).gte(BigNum.from_float(float(cost[id]))):
			return ERR_COST
	for id in cost:
		resources[id] = get_amount(id).sub(BigNum.from_float(float(cost[id])))
	fleet[index]["repair"] = 0
	return OK


# Escorts that would sail now: [{index, def, row}].
func ready_escorts(now_unix: int) -> Array:
	var out: Array = []
	for i in fleet.size():
		if escort_ready(i, now_unix) and escort_defs.has(str(fleet[i]["id"])):
			out.append({"index": i, "def": escort_defs[str(fleet[i]["id"])], "row": str(fleet[i]["row"])})
	return out


func node_enemy_kind(node_id: String) -> String:
	return FleetRules.faction_kind(str(galaxy.get("nodes", {}).get(node_id, {}).get("owner", "none")))


# ---------------------------------------------------------------- control and star siege (galaxy_design.md 5)


func system_chapter(system_id: String) -> int:
	var sec := str(galaxy.get("systems", {}).get(system_id, {}).get("sector", ""))
	return int(galaxy.get("sectors", {}).get(sec, {}).get("chapter", 1))


func system_owner(system_id: String) -> String:
	if owners.has(system_id):
		return str(owners[system_id])
	return str(galaxy.get("systems", {}).get(system_id, {}).get("owner", "none"))


func control_of(system_id: String) -> int:
	return int(control.get(system_id, {}).get("pct", 0))


func has_pact(system_id: String) -> bool:
	return int(control.get(system_id, {}).get("pact", 0)) > 0


func is_manager(system_id: String) -> bool:
	return control_of(system_id) >= GalaxyRules.CONTROL_MANAGER and not has_pact(system_id)


# Adds control (0..100); becoming manager starts the toll clock. Returns the new control.
func add_control(system_id: String, delta: int, now_unix: int) -> int:
	if not galaxy.get("systems", {}).has(system_id):
		return 0
	var e: Dictionary = control.get(system_id, {"pct": 0, "pact": 0, "toll": 0})
	var was := int(e["pct"]) >= GalaxyRules.CONTROL_MANAGER
	e["pct"] = clampi(int(e["pct"]) + delta, 0, GalaxyRules.CONTROL_MAX)
	if int(e["pct"]) >= GalaxyRules.CONTROL_MANAGER and not was and int(e["pact"]) == 0:
		e["toll"] = now_unix
		add_end("manager")
	control[system_id] = e
	return int(e["pct"])


# Whole days of drift since the last call (first call only starts the clock).
func update_control(now_unix: int) -> void:
	var at := int(progress.get("control_unix", 0))
	if at <= 0 or now_unix < at:
		progress["control_unix"] = maxi(now_unix, 0)
		return
	var days := int((now_unix - at) / 86400)
	if days <= 0:
		return
	progress["control_unix"] = at + days * 86400
	for sys in control:
		if int(control[sys]["pact"]) == 0:
			control[sys]["pct"] = GalaxyRules.control_decay(int(control[sys]["pct"]), days)


func siege_mission_id(system_id: String) -> String:
	return "mission_siege_" + system_id.trim_prefix("sys_")


func siege_running(system_id: String) -> bool:
	var mid := siege_mission_id(system_id)
	for a in missions.active:
		if str(a["mission_id"]) == mid:
			return true
	return false


func can_siege(system_id: String) -> int:
	if not mission_defs.has(siege_mission_id(system_id)) or traveling() or system_id != current_system() \
			or control_of(system_id) < GalaxyRules.CONTROL_SIEGE_OPEN or is_manager(system_id) or has_pact(system_id) \
			or siege_running(system_id):
		return ERR_SIEGE
	return OK


func siege_preview(system_id: String, crew_ids: Array, now_unix: int = 0) -> Dictionary:
	var def: Dictionary = mission_defs.get(siege_mission_id(system_id), {})
	if def.is_empty():
		return {}
	return _fleet_preview(def, FleetRules.faction_kind(system_owner(system_id)), crew_ids, now_unix)


func dispatch_siege(system_id: String, crew_ids: Array, now_unix: int, rng: RandomNumberGenerator) -> Dictionary:
	var err := can_siege(system_id)
	if err != OK:
		return {"error": err, "end_unix": 0}
	return _fleet_dispatch(siege_mission_id(system_id), siege_preview(system_id, crew_ids, now_unix), crew_ids, now_unix, rng,
		ERR_SIEGE)


# Alliance pact (galaxy_design.md 5): with a friendly owner, half the toll and +rep instead of a siege.
func can_pact(system_id: String) -> int:
	var owner := system_owner(system_id)
	if not GalaxyRules.FACTIONS.has(owner) or not GalaxyRules.is_friendly(rep(owner)) or has_pact(system_id) \
			or is_manager(system_id) or control_of(system_id) < GalaxyRules.CONTROL_SIEGE_OPEN or siege_running(system_id):
		return ERR_PACT
	return OK


func sign_pact(system_id: String, now_unix: int) -> int:
	var err := can_pact(system_id)
	if err != OK:
		return err
	control[system_id]["pact"] = 1
	control[system_id]["toll"] = now_unix
	add_rep(system_owner(system_id), GalaxyRules.PACT_REP)
	add_end("pact")
	return OK


# Credits waiting from a managed or pact system.
func toll_stash(system_id: String, now_unix: int) -> float:
	if not control.has(system_id) or not (is_manager(system_id) or has_pact(system_id)):
		return 0.0
	var t := GalaxyRules.toll(system_chapter(system_id), has_pact(system_id), now_unix - int(control[system_id]["toll"]))
	return t * (1.0 + GalaxyRules.ENDLESS_TOLL) if ending_kind() == "merchant" else t


# ---------------------------------------------------------------- faction wars (galaxy_design.md 6-3)


func war_active(now_unix: int) -> bool:
	return not war.is_empty() and int(war["end"]) > now_unix


func war_left(now_unix: int) -> int:
	return maxi(int(war.get("end", 0)) - now_unix, 0) if not war.is_empty() else 0


# Faction on my side ("" when I stayed out; "me" in a counter war).
func war_my_faction() -> String:
	if war.is_empty():
		return ""
	if int(war["counter"]) == 1:
		return "me"
	return str(war.get(str(war["side"]), "")) if str(war["side"]) != "" else ""


func war_enemy() -> String:
	if war.is_empty():
		return "none"
	if int(war["counter"]) == 1 or str(war["side"]) == "def":
		return str(war["atk"])
	return str(war["def"])


# Starts and ends wars on the clock. Returns [{kind: start|end, ...war, result}] for messages.
func update_war(now_unix: int) -> Array:
	var events: Array = []
	if galaxy.is_empty():
		return events
	var next := int(progress.get("war_next_unix", 0))
	if next <= 0:
		progress["war_next_unix"] = now_unix + GalaxyRules.WAR_FIRST_DELAY
		return events
	if not war.is_empty() and int(war["end"]) <= now_unix:
		var ev := _end_war()
		events.append(ev)
	if war.is_empty() and next <= now_unix:
		var guard := 0
		while next + GalaxyRules.WAR_SEC <= now_unix and guard < 100:  # wars missed while away pass without the player
			next += GalaxyRules.war_gap(hash(["war", next]))
			guard += 1
		progress["war_next_unix"] = next
		if next <= now_unix:
			progress["war_next_unix"] = next + GalaxyRules.war_gap(hash(["war", next]))
			if _start_war(next):
				events.append({"kind": "start", "sys": str(war["sys"]), "atk": str(war["atk"]), "def": str(war["def"]),
					"counter": int(war["counter"])})
	return events


func _start_war(start_unix: int) -> bool:
	var r := RandomNumberGenerator.new()
	r.seed = hash(["war_pick", start_unix])
	var managed: Array = []
	var held: Array = []
	for id in galaxy["order"]:
		var sid := str(id)
		if not system_open(sid):
			continue
		if is_manager(sid):
			managed.append(sid)
		elif not has_pact(sid) and GalaxyRules.FACTIONS.has(system_owner(sid)):
			held.append(sid)
	if not managed.is_empty() and (held.is_empty() or r.randf() < GalaxyRules.COUNTER_CHANCE):
		var ms: String = managed[r.randi_range(0, managed.size() - 1)]
		var back := system_owner(ms)
		war = {"id": start_unix, "sys": ms, "atk": back if GalaxyRules.FACTIONS.has(back) else "pirate", "def": "me",
			"end": start_unix + GalaxyRules.WAR_SEC, "side": "def", "wins": 0, "fights": 0, "counter": 1}
		return true
	if held.is_empty():
		return false
	var hs: String = held[r.randi_range(0, held.size() - 1)]
	var defender := system_owner(hs)
	var others: Array = []
	for f in GalaxyRules.FACTIONS:
		if f != defender:
			others.append(f)
	war = {"id": start_unix, "sys": hs, "atk": str(others[r.randi_range(0, others.size() - 1)]), "def": defender,
		"end": start_unix + GalaxyRules.WAR_SEC, "side": "", "wins": 0, "fights": 0, "counter": 0}
	return true


func _end_war() -> Dictionary:
	var sys := str(war["sys"])
	var ev := {"kind": "end", "sys": sys, "atk": str(war["atk"]), "def": str(war["def"]), "counter": int(war["counter"]),
		"side": str(war["side"]), "rep": {}, "prize": 0.0}
	var at := int(war["end"])
	if int(war["counter"]) == 1:
		ev["held"] = int(war["wins"]) >= GalaxyRules.WAR_FIGHTS
		ev["medals"] = int(MedalRules.EARN["counter_held" if ev["held"] else "counter_lost"]) if int(war["fights"]) > 0 else 0
		add_medals(int(ev["medals"]))
		if ev["held"]:
			add_end("counter_held")
		if not ev["held"] and control.has(sys):
			control[sys]["pct"] = mini(int(control[sys]["pct"]), GalaxyRules.COUNTER_LOST_PCT)
		war = {}
		return ev
	var r := RandomNumberGenerator.new()
	r.seed = hash(["war_end", int(war["id"])])
	var side := str(war["side"])
	var atk_won := r.randf() < GalaxyRules.attacker_chance(side, int(war["wins"]))
	ev["attacker_won"] = atk_won
	if atk_won:
		owners[sys] = str(war["atk"])
		_build_siege(sys)
		if side != "atk" and control_of(sys) > 0:
			add_control(sys, GalaxyRules.WAR_LOST_CONTROL, at)
	var mine_won := (side == "atk" and atk_won) or (side == "def" and not atk_won)
	ev["mine_won"] = mine_won
	ev["medals"] = int(MedalRules.EARN["side_won"]) if side != "" and mine_won else 0
	add_medals(int(ev["medals"]))
	if side == "def" and mine_won:
		add_end("war_defended")
	if side != "" and mine_won:
		var friend := str(war[side])
		var foe := str(war["def" if side == "atk" else "atk"])
		add_rep(friend, GalaxyRules.WAR_END_REP)
		add_rep(foe, -GalaxyRules.WAR_END_REP)
		ev["rep"] = {friend: GalaxyRules.WAR_END_REP, foe: -GalaxyRules.WAR_END_REP}
		var prize := GalaxyRules.WAR_PRIZE * GalaxyRules.act_factor(system_chapter(sys))
		resources["credit"] = get_amount("credit").add(BigNum.from_float(prize))
		ev["prize"] = prize
		add_control(sys, GalaxyRules.WAR_JOIN_CONTROL, at)
	war = {}
	return ev


func join_war(side: String, now_unix: int) -> int:
	if not war_active(now_unix) or int(war["counter"]) == 1 or str(war["side"]) != "" or not (side in ["atk", "def"]):
		return ERR_WAR
	war["side"] = side
	return OK


func war_mission_id() -> String:
	return "mission_war_ch%d" % system_chapter(str(war.get("sys", "")))


func war_fight_running() -> bool:
	for a in missions.active:
		if str(a["mission_id"]).begins_with("mission_war_"):
			return true
	return false


func can_war_fight(now_unix: int) -> int:
	if not war_active(now_unix) or war_my_faction() == "" or traveling() or current_system() != str(war["sys"]) \
			or int(war["fights"]) >= GalaxyRules.WAR_FIGHTS or war_fight_running() or not mission_defs.has(war_mission_id()):
		return ERR_WAR
	return OK


func war_preview(crew_ids: Array, now_unix: int = 0) -> Dictionary:
	var def: Dictionary = mission_defs.get(war_mission_id(), {})
	if def.is_empty() or war.is_empty():
		return {}
	var guard := float(OutfitRules.part_effects(outfit.parts, part_defs)["war_guard"])
	if guard > 0.0:
		def = def.duplicate()
		def["difficulty"] = float(def["difficulty"]) * (1.0 - guard)   # shield generator: war fights only
	return _fleet_preview(def, FleetRules.faction_kind(war_enemy()), crew_ids, now_unix)


func dispatch_war(crew_ids: Array, now_unix: int, rng: RandomNumberGenerator) -> Dictionary:
	var err := can_war_fight(now_unix)
	if err != OK:
		return {"error": err, "end_unix": 0}
	var r := _fleet_dispatch(war_mission_id(), war_preview(crew_ids, now_unix), crew_ids, now_unix, rng, ERR_WAR)
	if int(r["error"]) == OK:
		war["fights"] = int(war["fights"]) + 1
	return r


func rep(faction: String) -> int:
	var stored := int(progress.get("rep_" + faction, 0))
	if stored > 0:
		return stored - GalaxyRules.REP_SAVE_OFFSET
	return int(faction_defs.get(faction, {}).get("start_rep", 0))


func add_rep(faction: String, delta: int) -> int:
	if not GalaxyRules.FACTIONS.has(faction):
		return 0
	var v := clampi(rep(faction) + delta, GalaxyRules.REP_MIN, GalaxyRules.REP_MAX)
	progress["rep_" + faction] = v + GalaxyRules.REP_SAVE_OFFSET
	return v


# Fills the queue up to QUEUE_MAX, one mission per SPAWN_SEC (offline time counts).
func refresh_missions(now_unix: int, rng: RandomNumberGenerator) -> int:
	var added := 0
	if int(progress["next_mission_unix"]) <= 0:
		progress["next_mission_unix"] = now_unix
	while missions.queue.size() < MissionRules.QUEUE_MAX and int(progress["next_mission_unix"]) <= now_unix:
		var id := _pick_mission(rng)
		if id.is_empty():
			break
		missions.add_to_queue(id)
		added += 1
		progress["next_mission_unix"] = int(progress["next_mission_unix"]) + MissionRules.SPAWN_SEC
	if missions.queue.size() >= MissionRules.QUEUE_MAX and int(progress["next_mission_unix"]) <= now_unix:
		progress["next_mission_unix"] = now_unix + MissionRules.SPAWN_SEC
	return added


# Seconds until the next mission joins the queue (0 if due or the queue is full).
func next_mission_in(now_unix: int) -> int:
	if missions.queue.size() >= MissionRules.QUEUE_MAX:
		return 0
	return maxi(0, int(progress["next_mission_unix"]) - now_unix)


# The very first mission is the easiest one; later picks favour the current chapter and
# skip missions already queued when another choice exists.
func _pick_mission(rng: RandomNumberGenerator) -> String:
	var pool: Array = []
	for id in mission_defs:
		if _mission_unlocked(mission_defs[id]):
			pool.append(str(id))
	if pool.is_empty():
		return ""
	pool.sort()
	if missions.queue.is_empty() and missions.active.is_empty() and _total_clears() == 0:
		var best: String = pool[0]
		for id in pool:
			if float(mission_defs[id].get("difficulty", 0)) < float(mission_defs[best].get("difficulty", 0)):
				best = id
		return best
	var fresh: Array = []
	for id in pool:
		if not missions.queue.has(id):
			fresh.append(id)
	if not fresh.is_empty():
		pool = fresh
	var weighted: Array = []
	for id in pool:
		var w := MissionRules.CURRENT_CHAPTER_WEIGHT if int(mission_defs[id].get("chapter", 1)) == layout.chapter else 1
		for i in w:
			weighted.append(id)
	return weighted[rng.randi_range(0, weighted.size() - 1)]


func _total_clears() -> int:
	var total := 0
	for id in mission_defs:
		total += missions.clear_count(str(id))
	return total


func _party(crew_ids: Array) -> Array:
	var party: Array = []
	for crew_id in crew_ids:
		party.append(_party_entry(crew_id))
	return party


func _party_entry(crew_id: String) -> Dictionary:
	return {"def": crew_defs.get(crew_id, {}), "level": crew_roster.level(crew_id),
		"gear": float(OutfitRules.gear_bonus(outfit.equipped(crew_id), item_defs)["power"])}


# {power, chance, difficulty, duration_sec, type}; empty for a bad queue index.
func mission_preview(queue_index: int, crew_ids: Array, now_unix: int = 0) -> Dictionary:
	if queue_index < 0 or queue_index >= missions.queue.size():
		return {}
	var def: Dictionary = mission_defs.get(missions.queue[queue_index], {})
	var mtype := str(def.get("type", ""))
	if bool(def.get("fleet", false)):  # act 3+ bosses are fleet battles (economy_design.md Q4)
		return _fleet_preview(def, FleetRules.faction_kind(system_owner(str(def.get("system", "")))), crew_ids, now_unix)
	var power := MissionRules.party_power(_party(crew_ids), mtype)
	var difficulty := float(def.get("difficulty", 1))
	var chance := MissionRules.success_chance(power, difficulty) if not crew_ids.is_empty() else 0.0
	var tomato := int(progress.get("tomato_buff", 0)) > 0 and not crew_ids.is_empty()
	if tomato:
		chance = minf(1.0, chance + LateRules.TOMATO_CHANCE)   # meteor tomato: next mission +3%p
	return {"power": power, "chance": chance, "tomato": tomato,
		"difficulty": difficulty, "duration_sec": int(def.get("duration_sec", 0)), "type": mtype}


# Judges the result now (design.md 4-2), sends the crew (out of their rooms) and starts the timer.
# Returns {error, end_unix}.
func dispatch(queue_index: int, crew_ids: Array, now_unix: int, rng: RandomNumberGenerator) -> Dictionary:
	if queue_index < 0 or queue_index >= missions.queue.size() or not mission_defs.has(missions.queue[queue_index]):
		return {"error": ERR_BAD_INDEX, "end_unix": 0}
	if crew_ids.is_empty() or crew_ids.size() > MissionRules.PARTY_MAX:
		return {"error": ERR_PARTY_SIZE, "end_unix": 0}
	var seen := {}
	for crew_id in crew_ids:
		if not crew_roster.has(crew_id) or seen.has(crew_id):
			return {"error": ERR_NOT_OWNED, "end_unix": 0}
		seen[crew_id] = true
		if missions.busy_crew().has(crew_id):
			return {"error": ERR_ON_MISSION, "end_unix": 0}
	var mission_id: String = missions.queue[queue_index]
	var preview := mission_preview(queue_index, crew_ids, now_unix)
	var fleet_boss := bool(mission_defs[mission_id].get("fleet", false))
	var outcome := FleetRules.judge(float(preview["chance"]), rng.randf()) if fleet_boss \
		else MissionRules.judge(float(preview["chance"]), rng.randf())
	var end_unix := now_unix + int(preview["duration_sec"])
	for crew_id in crew_ids:
		layout.unassign_crew(crew_id)
		layout.assign_expedition(crew_id)
	var err := missions.start(mission_id, crew_ids, now_unix, end_unix)
	if err != MissionLog.OK:
		for crew_id in crew_ids:
			layout.unassign_crew(crew_id)
		return {"error": ERR_BAD_INDEX, "end_unix": 0}
	missions.set_outcome(missions.active.size() - 1, outcome)
	if bool(preview.get("tomato", false)):
		progress["tomato_buff"] = int(progress["tomato_buff"]) - 1
	if fleet_boss:
		for e in ready_escorts(now_unix):
			fleet[int(e["index"])]["out"] = mission_id
	missions.queue.remove_at(queue_index)
	return {"error": OK, "end_unix": end_unix}


# Indexes of active missions whose timer has run out.
func ready_missions(now_unix: int) -> Array:
	var result: Array = []
	for i in missions.active.size():
		if int(missions.active[i]["end_unix"]) <= now_unix:
			result.append(i)
	return result


# Gives rewards and exp, brings the crew home (idle). Returns
# {error, mission_id, outcome, battle, crew, rewards, exp, level_ups: {crew_id: levels}}.
func claim_mission(index: int, now_unix: int) -> Dictionary:
	if index < 0 or index >= missions.active.size():
		return {"error": ERR_BAD_INDEX}
	if int(missions.active[index]["end_unix"]) > now_unix:
		return {"error": ERR_NOT_READY}
	_abyss_defs()
	var entry := missions.finish(index)
	var def: Dictionary = mission_defs.get(entry["mission_id"], {})
	var outcome := str(entry["outcome"])
	if outcome.is_empty():
		outcome = MissionRules.OUTCOME_SUCCESS  # NEEDS CONFIRMATION: unjudged entries (old saves) count as success
	var rw := MissionRules.rewards(def, outcome)
	var giver := str(def.get("giver", ""))
	if not giver.is_empty() and GalaxyRules.is_friendly(rep(giver)):
		for id in rw["resources"]:
			rw["resources"][id] = float(rw["resources"][id]) * (1.0 + GalaxyRules.FRIEND_BONUS)
	var rep_gain := {}
	var taken := ""
	var escorts_back: Array = []
	var damaged: Array = []
	for i in fleet.size():
		if str(fleet[i].get("out", "")) == str(entry["mission_id"]):
			fleet[i]["out"] = ""
			escorts_back.append(i)
	var hurt := FleetRules.damaged_count(outcome, escorts_back.size())
	for k in hurt:
		var i: int = escorts_back[k]
		var rsec := float(escort_defs.get(str(fleet[i]["id"]), {}).get("repair_sec", 1200))
		fleet[i]["repair"] = now_unix + int(rsec * (1.0 - GalaxyRules.DOCK_REPAIR_OFF if docked_managed() else 1.0))
		damaged.append(i)
	var node_id := str(def.get("node", ""))
	if not node_id.is_empty() and outcome != MissionRules.OUTCOME_FAIL and not nodes.has(node_id) \
			and nodes.size() < node_cap() and galaxy.get("nodes", {}).has(node_id):
		var owner := node_owner(node_id)
		nodes[node_id] = {"lv": int(galaxy["nodes"][node_id].get("level", 1)), "since": now_unix,
			"raid": now_unix + GalaxyRules.RAID_EVERY_SEC}
		taken = node_id
		if GalaxyRules.FACTIONS.has(owner):
			add_rep(owner, GalaxyRules.TAKE_REP)
			rep_gain[owner] = GalaxyRules.TAKE_REP
		else:
			add_end("free_node")
	var war_gain := 0
	var medal_gain := 0
	if bool(def.get("war", false)) and not war.is_empty() and outcome != MissionRules.OUTCOME_FAIL:
		war_gain = 2 if outcome == MissionRules.OUTCOME_GREAT else 1
		war["wins"] = int(war["wins"]) + war_gain
		medal_gain = int(MedalRules.EARN["great" if outcome == MissionRules.OUTCOME_GREAT else "fight"]) \
			+ int(OutfitRules.part_effects(outfit.parts, part_defs)["war_medal"])
		add_medals(medal_gain)
		var my_side := war_my_faction()
		if GalaxyRules.FACTIONS.has(my_side) and int(war["counter"]) == 0:
			add_rep(my_side, GalaxyRules.WAR_FIGHT_REP)
			rep_gain[my_side] = int(rep_gain.get(my_side, 0)) + GalaxyRules.WAR_FIGHT_REP
	var ctl_gain := {}
	var sys_id := str(def.get("system", ""))
	if galaxy.get("systems", {}).has(sys_id) and outcome != MissionRules.OUTCOME_FAIL:
		var delta := int(GalaxyRules.CONTROL_GAIN["mission"])
		if bool(def.get("siege", false)):
			delta = int(GalaxyRules.CONTROL_SIEGE.get(outcome, 0))
			add_end("siege_win")
			var sowner := system_owner(sys_id)
			if GalaxyRules.FACTIONS.has(sowner):
				add_rep(sowner, GalaxyRules.SIEGE_REP)
				rep_gain[sowner] = int(rep_gain.get(sowner, 0)) + GalaxyRules.SIEGE_REP
		elif bool(def.get("contest", false)):
			delta = int(GalaxyRules.CONTROL_GAIN["node"]) if not taken.is_empty() else 0
		if delta > 0:
			var before := control_of(sys_id)
			ctl_gain[sys_id] = add_control(sys_id, delta, now_unix) - before
	if outcome != MissionRules.OUTCOME_FAIL:
		var reps: Dictionary = def.get("rep", {}) if def.get("rep") is Dictionary else {}
		for f in reps:
			add_rep(str(f), int(reps[f]))
			rep_gain[str(f)] = int(reps[f])
	for id in rw["resources"]:
		resources[id] = get_amount(id).add(BigNum.from_float(float(rw["resources"][id])))
		note_earned(str(id), float(rw["resources"][id]))
	for cur in rw["currencies"]:
		inventory.add_currency(cur, int(rw["currencies"][cur]))
	var ch := int(def.get("chapter", 1))
	if outcome != MissionRules.OUTCOME_FAIL and ch >= LateRules.GARDEN_CHAPTER and str(def.get("type", "")) != "boss" \
			and not bool(def.get("contest", false)) and not bool(def.get("war", false)):
		var seed_id := LateRules.seed_for("%s:%d" % [entry["mission_id"], int(progress.get("summons", 0)) + missions.active.size()])
		inventory.add_currency(seed_id, 1)
		rw["currencies"][seed_id] = int(rw["currencies"].get(seed_id, 0)) + 1
	if outcome != MissionRules.OUTCOME_FAIL and ch >= LateRules.DM_CHAPTER and str(def.get("type", "")) == "ruins":
		var dm := LateRules.RUINS_DM[0] + posmod(hash(str(entry["mission_id"]) + str(entry.get("start_unix", 0))),
			LateRules.RUINS_DM[1] - LateRules.RUINS_DM[0] + 1)
		for crew_id in entry["crew"]:
			if str(crew_defs.get(crew_id, {}).get("race", "")) == LateRules.ETHER_RACE:
				dm += 1   # an ether crew member in the party
				break
		inventory.add_currency(LateRules.DM, dm)
		rw["currencies"][LateRules.DM] = int(rw["currencies"].get(LateRules.DM, 0)) + dm
	if not str(rw["story_flag"]).is_empty():
		missions.add_story_flag(rw["story_flag"])
	if outcome != MissionRules.OUTCOME_FAIL:
		missions.record_clear(entry["mission_id"])
		if not giver.is_empty() and GalaxyRules.is_friendly(rep(giver)):
			add_end("friend_job")
		if str(def.get("type", "")) == "rescue":
			add_end("rescue")
	var abyss := {}
	if def.has("abyss") and outcome != MissionRules.OUTCOME_FAIL:
		abyss = _abyss_clear(int(def["abyss"]))
	if ending_pending() and ending_choices().size() == 1:
		choose_ending(str(ending_choices()[0]))   # a clear leaning: that ending
	var gain := MissionRules.exp_gain(def, outcome)
	var level_ups := {}
	for crew_id in entry["crew"]:
		layout.unassign_crew(crew_id)
		level_ups[crew_id] = crew_roster.add_exp(crew_id, gain)
	return {"error": OK, "mission_id": entry["mission_id"], "outcome": outcome,
		"battle": bool(def.get("use_battle_view", false)), "crew": entry["crew"], "rewards": rw, "exp": gain,
		"level_ups": level_ups, "rep": rep_gain, "node": taken, "escorts": escorts_back,
		"damaged": damaged, "control": ctl_gain, "war": war_gain, "medals": medal_gain, "abyss": abyss}


# ---------------------------------------------------------------- ship class


static func class_tier(c: Dictionary) -> int:
	return int(c.get("tier", c.get("chapter", 0)))


# Story ship of a chapter: the lowest tier whose chapter matches (the one the chapter upgrade gives).
func _class_for(chapter: int) -> Dictionary:
	var best := {}
	for c in ship_classes:
		if int(c.get("chapter", 0)) == chapter and (best.is_empty() or class_tier(c) < class_tier(best)):
			best = c
	return best


func _class_by_tier(tier: int) -> Dictionary:
	for c in ship_classes:
		if class_tier(c) == tier:
			return c
	return {}


# Owned ship tier: bought or story ship (progress.ship_tier), else the chapter's story ship.
func ship_tier() -> int:
	var t := int(progress.get("ship_tier", 0))
	return t if t > 0 else class_tier(_class_for(layout.chapter))


func current_ship_class() -> Dictionary:
	var c := _class_by_tier(ship_tier())
	return c if not c.is_empty() else _class_for(layout.chapter)


# Bigger frame, the ship moved into the new class silhouette (ShipShape) and the class start hull added
# inside it; rooms, decorations and crew move with the hull (ship_design.md 3-3).
func _adopt_class(c: Dictionary) -> void:
	progress["ship_tier"] = class_tier(c)
	layout.resize_grid(maxi(layout.cols, int(c.get("grid_cols", 0))), maxi(layout.rows, int(c.get("grid_rows", 0))),
		layout.chapter)
	var m := ShipShape.mask(class_tier(c), layout.cols, layout.rows)
	var start: Dictionary = c.get("start_hull", {}) if c.get("start_hull") is Dictionary else {}
	var cells: Array = layout.hull_cells()
	var lo := Vector2i.ZERO
	if not cells.is_empty():
		lo = Vector2i(999, 999)
		for cell in cells:
			lo = Vector2i(mini(lo.x, cell.x), mini(lo.y, cell.y))
	var rect: Array = []
	for r in int(start.get("rows", 0)):
		for col in int(start.get("cols", 0)):
			var cell := lo + Vector2i(col, r)
			if cell.x < layout.cols and cell.y < layout.rows:
				rect.append(cell)
	var off := ShipShape.fit_offset(m, cells + rect, layout.cols, layout.rows)
	layout.shift(off.x, off.y)
	for cell in rect:
		var at: Vector2i = cell + off
		if m.is_empty() or m.has(at):
			layout.add_hull_rect(at.x, at.y, 1, 1)
	layout.set_mask(m)
	ensure_fixed_rooms()


# ---------------------------------------------------------------- shipyard (design.md 3-5)

# Ship classes above the owned tier, by tier: {class, price: {credit: BigNum}, error}.
func shipyard_rows() -> Array:
	var classes: Array = ship_classes.duplicate()
	classes.sort_custom(func(a, b): return class_tier(a) < class_tier(b))
	var rows: Array = []
	for c in classes:
		if class_tier(c) <= ship_tier():
			continue
		var price := _scaled_cost({"build_cost": c.get("buy_price", {})}, 1.0)
		var err := OK
		if int(c.get("chapter", 99)) > layout.chapter:
			err = ERR_SHIP_LOCKED
		elif price.is_empty():
			err = ERR_NO_DATA
		elif not can_afford(price):
			err = ERR_COST
		rows.append({"class": c, "price": price, "error": err})
	return rows


func buy_ship(tier: int) -> int:
	if tier <= ship_tier():
		return ERR_SHIP_OWNED
	for row in shipyard_rows():
		if class_tier(row["class"]) == tier:
			if row["error"] != OK:
				return int(row["error"])
			_spend(row["price"])
			_adopt_class(row["class"])
			return OK
	return ERR_NO_DATA


# {next: ship class or {}, cost, story_flag, error} for the upgrade to the next chapter.
func ship_upgrade_info() -> Dictionary:
	var info := {"next": _class_for(layout.chapter + 1), "cost": {}, "story_flag": "ch%d_clear" % layout.chapter,
		"error": OK}
	var base: Dictionary = SHIP_UPGRADE_COST.get(layout.chapter, {})
	for id in base:
		info["cost"][id] = BigNum.from_float(float(base[id]))
	if layout.chapter >= BETA_MAX_CHAPTER or base.is_empty():
		info["error"] = ERR_MAX_CHAPTER
	elif info["next"].is_empty():
		info["error"] = ERR_NO_DATA
	elif not missions.has_story_flag(info["story_flag"]):
		info["error"] = ERR_LOCKED_STORY
	elif not can_afford(info["cost"]):
		info["error"] = ERR_COST
	return info


# Next ship class: bigger frame, next chapter (rooms and hull keep their cells; new frame cells are built as hull).
func upgrade_ship() -> int:
	var info := ship_upgrade_info()
	if info["error"] != OK:
		return int(info["error"])
	var nxt: Dictionary = info["next"]
	progress["ship_tier"] = ship_tier()  # keep the owned ship before the chapter changes
	var err := layout.resize_grid(layout.cols, layout.rows, int(nxt["chapter"]))
	if err != ShipLayout.OK:
		return err
	_spend(info["cost"])
	if ship_tier() < class_tier(nxt):
		_adopt_class(nxt)
	return OK


# ---------------------------------------------------------------- voyages (design.md 3-6)

func voyage_role() -> String:
	return VoyageRules.role_at(int(progress.get("voyage_role", 0)))


func set_voyage_role(role: String) -> int:
	if not VoyageRules.ROLES.has(role):
		return ERR_NO_DATA
	progress["voyage_role"] = VoyageRules.role_index(role)
	return OK


# Crew aboard (in a room or idle, not on an expedition) as [{def, level}].
func onboard_party() -> Array:
	var party: Array = []
	for crew_id in crew_roster.ids():
		if crew_status(crew_id) != "mission":
			party.append(_party_entry(crew_id))
	return party


func voyage_context() -> Dictionary:
	var party := onboard_party()
	var trade_crew := 0
	for m in party:
		if str(m["def"].get("role", "")) == "trade":
			trade_crew += 1
	var hubs := 0
	for id in layout.instance_ids():
		if str(layout.get_module(id)["def"].get("main_role", "")) == "trade":
			hubs += 1
	var stock := {}
	for id in VoyageRules.PRICE:
		stock[id] = get_amount(id).to_float()
	var ctx := VoyageRules.context(layout.hull_count(), MissionRules.party_power(party, "defense"), layout.chapter,
		int(progress.get("notoriety", 0)), trade_crew, hubs, stock)
	return OutfitRules.apply_to_voyage(ctx, OutfitRules.part_effects(outfit.parts, part_defs), support_effects())


func voyage_interval() -> int:
	var fx := OutfitRules.part_effects(outfit.parts, part_defs).duplicate()
	for id in layout.instance_ids():
		var m := layout.get_module(id)
		if str(m["def"].get("id", "")) == ShipZones.ENGINE_ROOM:
			fx["interval"] = float(fx["interval"]) + ShipZones.ENGINE_INTERVAL_PER_LEVEL * (int(m["level"]) - 1)
	fx["interval"] = float(fx["interval"]) + warp_research("voyage_speed") * float(WarpRules.RESEARCH["voyage_speed"]["per"])
	return OutfitRules.voyage_interval(VoyageRules.VOYAGE_SEC, fx)


# Resolves every voyage that is due (offline time counts, at most MAX_CATCH_UP). Returns the results.
func update_voyages(now_unix: int, rng: RandomNumberGenerator) -> Array:
	garden_now = now_unix
	var done: Array = []
	if int(progress.get("next_voyage_unix", 0)) <= 0:
		progress["next_voyage_unix"] = now_unix + voyage_interval()
		return done
	while int(progress["next_voyage_unix"]) <= now_unix and done.size() < VoyageRules.MAX_CATCH_UP:
		var r := VoyageRules.resolve(voyage_role(), voyage_context(), rng)
		# material drops on their own seeded rng, so the voyage rolls above stay the same
		var drop_rng := RandomNumberGenerator.new()
		drop_rng.seed = hash([int(progress["next_voyage_unix"]), int(progress.get("voyages", 0))])
		r["items"] = OutfitRules.roll_drops(str(r["role"]), str(r["outcome"]), drop_rng)
		_apply_voyage(r)
		r["unix"] = int(progress["next_voyage_unix"])
		done.append(r)
		progress["next_voyage_unix"] = int(progress["next_voyage_unix"]) + voyage_interval()
	if int(progress["next_voyage_unix"]) <= now_unix:
		progress["next_voyage_unix"] = now_unix + voyage_interval()
	return done


func next_voyage_in(now_unix: int) -> int:
	return maxi(int(progress.get("next_voyage_unix", 0)) - now_unix, 0)


func _apply_voyage(r: Dictionary) -> void:
	for id in r["spend"]:
		var amount := BigNum.from_float(float(r["spend"][id]))
		resources[id] = get_amount(id).sub(amount) if get_amount(id).gte(amount) else BigNum.from_float(0.0)
	for id in r["gain"]:
		if MissionRules.CURRENCY_IDS.has(id):
			inventory.add_currency(id, int(r["gain"][id]))
		else:
			resources[id] = get_amount(id).add(BigNum.from_float(float(r["gain"][id])))
			note_earned(str(id), float(r["gain"][id]))
	progress["notoriety"] = clampi(int(progress.get("notoriety", 0)) + int(r["notoriety_delta"]), 0,
		VoyageRules.NOTORIETY_MAX)
	progress["voyages"] = int(progress.get("voyages", 0)) + 1
	if str(r["role"]) == VoyageRules.TRADE and str(r["outcome"]) != VoyageRules.OUTCOME_FAIL \
			and str(r["outcome"]) != VoyageRules.OUTCOME_ROBBED:
		progress["trade_voyages"] = int(progress.get("trade_voyages", 0)) + 1
		if layout.chapter >= LateRules.GARDEN_CHAPTER and int(progress["trade_voyages"]) % 3 == 0:
			inventory.add_currency(LateRules.SEED_PREFIX + "tomato", 1)   # every third trade voyage in act 4+
		if int(progress["trade_voyages"]) % GalaxyRules.TRADE_VOYAGES_PER_POINT == 0:
			add_end("trade_voyages")
	var vr := GalaxyRules.voyage_rep(str(r["role"]), str(r["outcome"]))
	for f in vr:
		add_rep(f, int(vr[f]))
	if str(r["outcome"]) == VoyageRules.OUTCOME_FAIL or str(r["outcome"]) == VoyageRules.OUTCOME_ROBBED:
		outfit.wear_patches += 1  # cosmetic patch plates (ship_design.md 6-1)
	for id in r.get("items", {}):
		outfit.add_item(str(id), int(r["items"][id]))
		gain_tally[str(id)] = int(gain_tally.get(str(id), 0)) + int(r["items"][id])
	voyage_log.push_front(r)
	if voyage_log.size() > VOYAGE_LOG_MAX:
		voyage_log.resize(VOYAGE_LOG_MAX)


# ---------------------------------------------------------------- items, equipment, parts, paint (design.md 3-7)

# Support room effects of the built rooms (cargo hold, gun deck, workshop).
func support_effects() -> Dictionary:
	var rooms: Array = []
	for id in layout.instance_ids():
		var m := layout.get_module(id)
		rooms.append({"id": str(m["def"].get("id", "")), "level": int(m["level"])})
	var fx := OutfitRules.room_effects(rooms)
	for id in layout.instance_ids():
		fx["cargo"] += float(room_zone(id)["cargo"])
	return fx


func workshop_level() -> int:
	return int(support_effects()["workshop"])


# {item id or "credit": amount} to craft one item (empty if it cannot be crafted).
func craft_cost(item_id: String) -> Dictionary:
	var def: Dictionary = item_defs.get(item_id, {})
	if not def.get("craft") is Dictionary:
		return {}
	var cost: Dictionary = def["craft"]["materials"].duplicate()
	cost["credit"] = float(def["craft"].get("credit", 0.0))
	return cost


func craft(item_id: String) -> int:
	var cost := craft_cost(item_id)
	if cost.is_empty():
		return ERR_NO_DATA
	if workshop_level() < int(item_defs[item_id]["craft"].get("workshop_level", 1)):
		return ERR_NO_WORKSHOP
	return _pay_mixed(cost, item_id)


func part_cost(part_id: String) -> Dictionary:
	return part_defs.get(part_id, {}).get("cost", {}).duplicate()


func buy_part(part_id: String) -> int:
	if not part_defs.has(part_id) or str(part_defs[part_id].get("source", "shop")) == "medal":
		return ERR_NO_DATA
	return _pay_mixed(part_cost(part_id), part_id)


# Cost mixes resources (credit ...) and items (materials); everything is checked before anything is spent.
func _pay_mixed(cost: Dictionary, gain_id: String) -> int:
	var res := {}
	var mats := {}
	for id in cost:
		if str(id).begins_with("item_"):
			mats[id] = int(cost[id])
		else:
			res[id] = BigNum.from_float(float(cost[id]))
	if not can_afford(res):
		return ERR_COST
	for id in mats:
		if outfit.available(str(id)) < int(mats[id]):
			return ERR_COST
	_spend(res)
	outfit.take_items(mats)
	outfit.add_item(gain_id, 1)
	return OK


func equip_item(crew_id: String, slot: String, item_id: String) -> int:
	if not crew_roster.has(crew_id):
		return ERR_NOT_OWNED
	var def: Dictionary = item_defs.get(item_id, {})
	if str(def.get("kind", "")) != "equipment" or str(def.get("slot", "")) != slot:
		return ERR_WRONG_SLOT
	if outfit.equipped(crew_id).get(slot, "") == item_id:
		return OK
	if outfit.available(item_id) < 1:
		return ERR_NOT_OWNED
	outfit.set_equip(crew_id, slot, item_id)
	return OK


func unequip_item(crew_id: String, slot: String) -> int:
	outfit.set_equip(crew_id, slot, "")
	return OK


func part_slot_count() -> int:
	return OutfitRules.part_slots(ship_tier())


func mount_part(part_id: String) -> int:
	if not part_defs.has(OutfitRules.part_base(part_id)):
		return ERR_NO_DATA
	if outfit.parts.size() >= part_slot_count():
		return ERR_SLOTS_FULL
	if outfit.available(part_id) < 1:
		return ERR_NOT_OWNED
	outfit.parts.append(part_id)
	while outfit.part_spots.size() < outfit.parts.size():
		outfit.part_spots.append(-1)
	return OK


# ---- part merge (parts_props_design.md 1): two of the same part and tier -> next tier, no failure

# OK, ERR_NO_DATA, ERR_MERGE (top tier / act / workshop / fewer than 2 unmounted) or ERR_COST.
func can_merge_part(key: String) -> int:
	if not part_defs.has(OutfitRules.part_base(key)):
		return ERR_NO_DATA
	if str(part_defs[OutfitRules.part_base(key)].get("source", "shop")) == "medal":
		return ERR_MERGE   # war parts stay tier 1 (war_medal_design.md 2)
	var next := OutfitRules.part_tier(key) + 1
	if next > OutfitRules.TIER_MAX or layout.chapter < int(OutfitRules.MERGE_CHAPTER[next]) or workshop_level() < next \
			or outfit.available(key) < 2:
		return ERR_MERGE
	var cost := merge_cost(next)
	for id in cost:
		if str(id).begins_with("item_"):
			if outfit.available(str(id)) < int(cost[id]):
				return ERR_COST
		elif not get_amount(str(id)).gte(BigNum.from_float(float(cost[id]))):
			return ERR_COST
	return OK


func merge_part(key: String) -> int:
	var err := can_merge_part(key)
	if err != OK:
		return err
	var next := OutfitRules.part_tier(key) + 1
	err = _pay_mixed(merge_cost(next), OutfitRules.part_key(OutfitRules.part_base(key), next))
	if err == OK:
		outfit.take_items({key: 2})
	return err


# Owned part stacks [{key, base, tier, owned, free}] sorted by part then tier.
func part_stacks() -> Array:
	var out: Array = []
	for key in outfit.items:
		if part_defs.has(OutfitRules.part_base(str(key))):
			out.append({"key": str(key), "base": OutfitRules.part_base(str(key)), "tier": OutfitRules.part_tier(str(key)),
				"owned": outfit.owned(str(key)), "free": outfit.available(str(key))})
	out.sort_custom(func(a, b) -> bool: return a["key"] < b["key"])
	return out


func unmount_part(index: int) -> int:
	if index < 0 or index >= outfit.parts.size():
		return ERR_BAD_INDEX
	outfit.parts.remove_at(index)
	if index < outfit.part_spots.size():
		outfit.part_spots.remove_at(index)
	return OK


# Picks a paint option; a locked option is bought once with credits.
func set_paint(channel: String, index: int) -> int:
	if not OutfitRules.PAINT_COUNT.has(channel) or index < 0 or index >= int(OutfitRules.PAINT_COUNT[channel]):
		return ERR_NO_DATA
	if not outfit.is_unlocked(channel, index) and (OutfitRules.MEDAL_PAINTS.get(channel, []) as Array).has(index):
		return ERR_MEDAL   # medal shop only
	if not outfit.is_unlocked(channel, index):
		var cost := {OutfitRules.PAINT_RESOURCE: BigNum.from_float(OutfitRules.paint_cost(channel))}
		if not can_afford(cost):
			return ERR_COST
		_spend(cost)
		outfit.unlock(channel, index)
	outfit.paint[channel] = index
	return OK


# ---------------------------------------------------------------- ship look v3.1 (ship_design.md 1-4, 5, 6)

func owned_races() -> Array:
	var out: Array = []
	for id in crew_roster.ids():
		var race := str(crew_defs.get(id, {}).get("race", ""))
		if not race.is_empty() and not out.has(race):
			out.append(race)
	return out


func available_styles() -> Array:
	return ShipShape.unlocked_styles(owned_races())


func set_ship_style(style: String) -> int:
	if not ShipShape.STYLES.has(style):
		return ERR_NO_DATA
	if not available_styles().has(style):
		return ERR_STYLE_LOCKED
	outfit.style = style
	return OK


# "" restores the default name. Leading and trailing spaces are dropped.
func set_ship_name(name: String) -> int:
	var n := name.strip_edges()
	if n.length() > OutfitRules.NAME_MAX:
		return ERR_BAD_NAME
	outfit.ship_name = n
	return OK


func wear_state() -> String:
	return OutfitRules.wear_state(int(progress.get("voyages", 0)), outfit.wear_base, outfit.wear_patches)


# "Paint like new": clears wear marks (cosmetic only).
func repaint() -> int:
	var cost := {OutfitRules.PAINT_RESOURCE: BigNum.from_float(OutfitRules.REPAINT_COST)}
	if not can_afford(cost):
		return ERR_COST
	_spend(cost)
	outfit.wear_base = int(progress.get("voyages", 0))
	outfit.wear_patches = 0
	return OK


# Hull cells that can carry a part of this mount: top / bottom edge cells left to right, rear = stern column.
func hardpoints(mount: String) -> Array:
	var cells: Array = layout.hull_cells()
	var has := {}
	var min_c := 999
	for cell in cells:
		has[cell] = true
		min_c = mini(min_c, cell.x)
	var out: Array = []
	for cell in cells:
		match mount:
			"top":
				if not has.has(cell + Vector2i(0, -1)):
					out.append(cell)
			"bottom":
				if not has.has(cell + Vector2i(0, 1)):
					out.append(cell)
			"rear":
				if cell.x == min_c:
					out.append(cell)
	out.sort_custom(func(a, b): return a.x < b.x or (a.x == b.x and a.y < b.y))
	return out


# Hardpoint index for a mounted part (-1 = automatic). Two parts of one mount may not share a spot.
func set_part_spot(part_index: int, spot: int) -> int:
	if part_index < 0 or part_index >= outfit.parts.size():
		return ERR_BAD_INDEX
	while outfit.part_spots.size() < outfit.parts.size():
		outfit.part_spots.append(-1)
	if spot == -1:
		outfit.part_spots[part_index] = -1
		return OK
	var mount := str(part_defs.get(OutfitRules.part_base(outfit.parts[part_index]), {}).get("mount", ""))
	if spot < 0 or spot >= hardpoints(mount).size():
		return ERR_BAD_SPOT
	for i in outfit.parts.size():
		if i != part_index and i < outfit.part_spots.size() and int(outfit.part_spots[i]) == spot \
				and str(part_defs.get(OutfitRules.part_base(outfit.parts[i]), {}).get("mount", "")) == mount:
			return ERR_BAD_SPOT
	outfit.part_spots[part_index] = spot
	return OK


# ---------------------------------------------------------------- fixed rooms and zones (ship_design.md 3-1, 3-2)

# Zone bonus of one room (ShipZones.room_zone) against the current hull.
func room_zone(instance_id: int) -> Dictionary:
	var m := layout.get_module(instance_id)
	if m.is_empty():
		return ShipZones.room_zone({}, 0, 0, Rect2i())
	return ShipZones.room_zone(m["def"], int(m["col"]), int(m["row"]), ShipZones.bounds(layout.hull_cells()))


# Shown level: the bridge follows the ship tier, other rooms their own level.
func room_level(instance_id: int) -> int:
	var m := layout.get_module(instance_id)
	if m.is_empty():
		return 0
	var id := str(m["def"].get("id", ""))
	if id == ShipZones.BRIDGE or id == ShipZones.BRIDGE_LARGE:
		return ship_tier()
	return int(m["level"])


# Places the bridge at the bow and the engine room at the stern when they are missing (new games, old saves,
# bought ships). Each brings its own hull cells. Skipped when the module data has no fixed rooms or nothing fits;
# tried again on the next frame fit or ship change.
func ensure_fixed_rooms() -> void:
	if not module_defs.has(ShipZones.BRIDGE) or not module_defs.has(ShipZones.ENGINE_ROOM):
		return
	if layout.hull_cells().is_empty():
		return
	var have := {}
	for id in layout.instance_ids():
		have[str(layout.get_module(id)["def"].get("id", ""))] = id
	if not have.has(ShipZones.ENGINE_ROOM):
		var b := ShipZones.bounds(layout.hull_cells())
		if b.position.x == 0 and _can_shift_right():
			layout.shift(1, 0)
		_place_fixed(module_defs[ShipZones.ENGINE_ROOM], false)
	var large: Dictionary = module_defs.get(ShipZones.BRIDGE_LARGE, {})
	var want_large := not large.is_empty() and ship_tier() >= int(large.get("min_tier", 99))
	if have.has(ShipZones.BRIDGE) and want_large:
		var old := layout.get_module(have[ShipZones.BRIDGE])
		var at := Vector2i(int(old["col"]), int(old["row"]))
		layout.remove_module(have[ShipZones.BRIDGE])
		if not _place_fixed(large, true):
			layout.place_module(module_defs[ShipZones.BRIDGE], at.x, at.y)
	elif not have.has(ShipZones.BRIDGE) and not have.has(ShipZones.BRIDGE_LARGE):
		if not (want_large and _place_fixed(large, true)):
			_place_fixed(module_defs[ShipZones.BRIDGE], true)


func _can_shift_right() -> bool:
	for cell in layout.hull_cells():
		if cell.x + 1 >= layout.cols or not layout.in_shape(cell.x + 1, cell.y):
			return false
	return true


# Bow: rightmost spot first; stern: leftmost. Rows from the hull top. Free cells become hull.
func _place_fixed(def: Dictionary, bow: bool) -> bool:
	var b := ShipZones.bounds(layout.hull_cells())
	var w := int(def["size"]["w"])
	var h := int(def["size"]["h"])
	var cols: Array = []
	if bow:
		cols = [b.end.x] + range(b.end.x - w, b.position.x - 1, -1)
	else:
		cols = [b.position.x - w] + range(b.position.x, b.end.x - w + 1)
	for c in cols:
		for r in range(b.position.y, b.end.y - h + 1):
			if _fixed_fits(def, c, r):
				for dy in h:
					for dx in w:
						if not layout.is_hull(c + dx, r + dy):
							layout.add_hull_rect(c + dx, r + dy, 1, 1)
				return layout.place_module(def, c, r)["error"] == ShipLayout.OK
	return false


func _fixed_fits(def: Dictionary, col: int, row: int) -> bool:
	var w := int(def["size"]["w"])
	var h := int(def["size"]["h"])
	if col < 0 or row < 0 or col + w > layout.cols or row + h > layout.rows:
		return false
	var rect := Rect2i(col, row, w, h)
	var touches := false
	for id in layout.instance_ids():
		var m := layout.get_module(id)
		var s: Dictionary = m["def"]["size"]
		if rect.intersects(Rect2i(int(m["col"]), int(m["row"]), int(s["w"]), int(s["h"]))):
			return false
	for dy in h:
		for dx in w:
			var c := col + dx
			var r := row + dy
			if not layout.in_shape(c, r):
				return false
			for n in [Vector2i(c, r), Vector2i(c - 1, r), Vector2i(c + 1, r), Vector2i(c, r - 1), Vector2i(c, r + 1)]:
				if layout.is_hull(n.x, n.y):
					touches = true
	return touches


# ---------------------------------------------------------------- captain look (character_design.md 7 Q1)

const CAPTAIN_SLOTS := ["hair", "skin", "coat"]
const CAPTAIN_CHOICES := 3


# {hair, skin, coat: index 0..2} of the player captain Nova (kept in progress).
func captain_look() -> Dictionary:
	var saved: Dictionary = progress.get("captain", {}) if progress.get("captain") is Dictionary else {}
	var out := {}
	for slot in CAPTAIN_SLOTS:
		out[slot] = clampi(int(saved.get(slot, 0)), 0, CAPTAIN_CHOICES - 1)
	return out


func set_captain_look(slot: String, index: int) -> int:
	if not CAPTAIN_SLOTS.has(slot):
		return ERR_NO_DATA
	if index < 0 or index >= CAPTAIN_CHOICES:
		return ERR_BAD_INDEX
	var look := captain_look()
	look[slot] = index
	progress["captain"] = look
	return OK


# Encounter scenes on voyages (ship_design.md 9 Q13: on, can be turned off). Kept in progress.
func show_encounters() -> bool:
	return bool(progress.get("show_encounters", true))


func set_show_encounters(on: bool) -> void:
	progress["show_encounters"] = on


# ---------------------------------------------------------------- UI frame v3.5 helpers (art_design.md 9)

# What rooms and voyages added since the last call: {resource id: BigNum, item id: int}. Show only: everything was
# already added when it was produced, so collecting changes no amount (art_design.md 9-3 #4).
func collect_all(now_unix: int = -1) -> Dictionary:
	var out := {}
	if now_unix >= 0:
		var got := harvest_nodes(now_unix)
		for k in got:
			if MissionRules.CURRENCY_IDS.has(k):
				out[k] = int(got[k])
			else:
				_tally_add(str(k), float(got[k]))
	if now_unix >= 0:
		var crops := harvest_garden(now_unix)
		for pl in crops:
			out["plant_" + str(pl)] = int(crops[pl])
	for id in gain_tally:
		var v = gain_tally[id]
		if v is BigNum:
			if not v.is_zero():
				out[id] = v
		elif int(v) > 0:
			out[id] = int(v)
	gain_tally = {}
	return out


# count pulls in a row; coins for all of them are checked first. Returns {error, results: [summon() results]}.
func summon_many(kind: String, count: int, rng: RandomNumberGenerator) -> Dictionary:
	if not Summon.COST.has(kind) or crew_defs.is_empty():
		return {"error": ERR_NO_DATA, "results": []}
	var cost: Dictionary = Summon.COST[kind]
	for cur in cost:
		if coin(cur) < int(cost[cur]) * count:
			return {"error": ERR_COST, "results": []}
	var results: Array = []
	for i in count:
		results.append(summon(kind, rng))
	return {"error": OK, "results": results}


# Crew card power (no mission type) with equipment; override {slot: item id} previews other gear.
func crew_card_power(crew_id: String, override: Dictionary = {}) -> float:
	var worn := outfit.equipped(crew_id).duplicate()
	for slot in override:
		worn[slot] = override[slot]
	var gear: float = float(OutfitRules.gear_bonus(worn, item_defs)["power"])
	return MissionRules.crew_power(crew_defs.get(crew_id, {}), crew_roster.level(crew_id), "") * (1.0 + gear)


# Best item per slot among the ones this crew can wear now (own spare or already worn): power, then work.
func best_gear(crew_id: String) -> Dictionary:
	var worn := outfit.equipped(crew_id)
	var best := {}
	for slot in OutfitRules.SLOTS:
		var pick := str(worn.get(slot, ""))
		var score := _gear_score(pick)
		for id in item_defs:
			var def: Dictionary = item_defs[id]
			if str(def.get("slot", "")) != slot or (outfit.available(id) < 1 and id != pick):
				continue
			if _gear_score(id) > score:
				pick = id
				score = _gear_score(id)
		if pick != "":
			best[slot] = pick
	return best


func equip_best(crew_id: String) -> int:
	if not crew_roster.has(crew_id):
		return ERR_NOT_OWNED
	var best := best_gear(crew_id)
	for slot in best:
		var err := equip_item(crew_id, slot, best[slot])
		if err != OK:
			return err
	return OK


func _gear_score(item_id: String) -> float:
	var def: Dictionary = item_defs.get(item_id, {})
	return float(def.get("power", 0.0)) * 10.0 + float(def.get("work", 0.0)) * 10.0 + float(def.get("grade", 0)) * 0.01


# ---------------------------------------------------------------- ending leanings (galaxy_extras_design.md 2)

func end_score(kind: String) -> int:
	return int(progress.get("end_" + kind, 0))


func end_scores() -> Dictionary:
	var out := {}
	for k in GalaxyRules.END_KINDS:
		out[k] = end_score(k)
	return out


# Points never go down. Crossing 20 or 50 queues a Mochi line.
func add_end(event: String, times: int = 1) -> void:
	if times <= 0 or not GalaxyRules.END_POINTS.has(event):
		return
	var kind := str(GalaxyRules.END_POINTS[event][0])
	var before := end_score(kind)
	var after := before + int(GalaxyRules.END_POINTS[event][1]) * times
	progress["end_" + kind] = after
	for at in GalaxyRules.END_LINES:
		if before < int(at) and after >= int(at):
			end_lines.append({"kind": kind, "at": int(at)})


# The leaning now ("" while every score is 0).
func leaning() -> String:
	var best := ""
	for k in GalaxyRules.END_KINDS:
		if end_score(k) > 0 and (best == "" or end_score(k) > end_score(best)):
			best = k
	return best


func voyage_log_open() -> bool:
	return layout.chapter >= GalaxyRules.END_LOG_CHAPTER


func ending_kind() -> String:
	var e := int(progress.get("ending", 0))
	return str(GalaxyRules.END_KINDS[e - 1]) if e >= 1 and e <= GalaxyRules.END_KINDS.size() else ""


func ending_pending() -> bool:
	return missions.has_story_flag("ch6_clear") and int(progress.get("ending", 0)) == 0


func ending_choices() -> Array:
	return GalaxyRules.ending_choices(end_scores())


func choose_ending(kind: String) -> int:
	if not ending_pending() or not ending_choices().has(kind):
		return ERR_ENDING
	progress["ending"] = GalaxyRules.END_KINDS.find(kind) + 1
	return OK


# ---------------------------------------------------------------- warp jump (late_acts_design.md 1)

var _earn_frac := 0.0   # part of a credit-equivalent not yet counted in progress.cycle_earned


# Adds credit-equivalent earnings to this warp cycle (production, offline, missions, nodes, voyages).
func note_earned(res_id: String, amount: float) -> void:
	if amount <= 0.0 or not WarpRules.EARN_WEIGHT.has(res_id):
		return
	_earn_frac += amount * float(WarpRules.EARN_WEIGHT[res_id])
	var whole := int(floor(_earn_frac))
	if whole > 0:
		progress["cycle_earned"] = int(progress.get("cycle_earned", 0)) + whole
		_earn_frac -= float(whole)


func warp_open() -> bool:
	return missions.has_story_flag(WarpRules.OPEN_FLAG)


func warp_preview() -> int:
	return WarpRules.coords_for(float(progress.get("cycle_earned", 0)))


func warp_bonus() -> float:
	return WarpRules.bonus(int(progress.get("coords_total", 0)))


func warp_research(id: String) -> int:
	return int(progress.get("wr_" + id, 0))


func offline_cap() -> int:
	return OfflineReward.MAX_OFFLINE_SEC + warp_research("long_sleep") * int(WarpRules.RESEARCH["long_sleep"]["per"])


func buy_warp_research(id: String) -> int:
	var cost: int = WarpRules.research_cost(id, warp_research(id))
	if not warp_open() or cost < 0:
		return ERR_WARP
	if int(progress.get("route_coords", 0)) < cost:
		return ERR_COST
	progress["route_coords"] = int(progress["route_coords"]) - cost
	progress["wr_" + id] = warp_research(id) + 1
	return OK


# Light prestige: rooms back to Lv1, basic resources, nodes and running missions go; control halves; crew keep half
# their level (+research). Act progress, crew, gear, decorations, paint, reputation, coins, medals and research stay.
# new_journal = start the ending leanings again (ending_endless_design.md 3-2). Returns {error, coords}.
func warp(now_unix: int, new_journal: bool = false) -> Dictionary:
	if not warp_open():
		return {"error": ERR_WARP, "coords": 0}
	var got := warp_preview()
	progress["route_coords"] = int(progress.get("route_coords", 0)) + got
	progress["coords_total"] = int(progress.get("coords_total", 0)) + got
	progress["cycle_earned"] = 0
	_earn_frac = 0.0
	progress["warp_count"] = int(progress.get("warp_count", 0)) + 1
	for id in layout.instance_ids():
		if int(layout.get_module(id)["level"]) > 1:
			layout.set_module_level(id, 1)
	for res in ["scrap", "ore", "fuel", "credit"]:
		resources[res] = BigNum.from_float(0.0)
	var fs: Dictionary = WarpRules.RESEARCH["fast_start"]
	resources["scrap"] = BigNum.from_float(float(START_RESOURCES.get("scrap", 0.0)) + float(fs["scrap"]) * warp_research("fast_start"))
	resources["ore"] = BigNum.from_float(float(fs["ore"]) * warp_research("fast_start"))
	var keep_n := warp_research("node_memory")
	var kept: Array = nodes.keys()
	kept.sort_custom(func(a, b) -> bool: return int(nodes[a]["lv"]) > int(nodes[b]["lv"]))
	for i in kept.size():
		if i >= keep_n:
			nodes.erase(kept[i])
		else:
			nodes[kept[i]]["since"] = now_unix
	for sys in control:
		control[sys]["pct"] = int(control[sys]["pct"]) / 2
		control[sys]["toll"] = now_unix
	for a in missions.active:
		for crew_id in a.get("crew", []):
			layout.unassign_crew(str(crew_id))
	missions.active.clear()
	missions.queue.clear()
	progress["next_mission_unix"] = now_unix
	progress["next_voyage_unix"] = now_unix + voyage_interval()
	for e in fleet:
		e["out"] = ""
		e["repair"] = 0
	var keep := minf(1.0, WarpRules.CREW_KEEP_BASE + float(WarpRules.RESEARCH["skill_keep"]["per"]) * warp_research("skill_keep"))
	for crew_id in crew_roster.ids():
		crew_roster.set_progress(crew_id, maxi(1, int(ceil(crew_roster.level(crew_id) * keep))), 0)
	if new_journal:
		for k in GalaxyRules.END_KINDS:
			progress["end_" + str(k)] = 0
		progress["journal_cycle"] = int(progress.get("journal_cycle", 0)) + 1
	return {"error": OK, "coords": got}


# Mochi helper research: levels up the lowest production room it can afford, one per call. Returns the room or 0.
func auto_level_step() -> int:
	if warp_research("mochi_auto") < 1:
		return 0
	var best := 0
	for id in layout.instance_ids():
		var m := layout.get_module(id)
		if str(m["def"].get("category", "")) != "production" or int(m["level"]) >= OutfitRules.ROOM_LEVEL_CAP:
			continue
		if not can_afford(level_up_cost(id)):
			continue
		if best == 0 or int(m["level"]) < int(layout.get_module(best)["level"]):
			best = id
	if best != 0 and level_up(best) == OK:
		return best
	return 0


# ---------------------------------------------------------------- war medals (war_medal_design.md)

var medal_shop := {}      # data/medal_shop.json {items, weekly_pool}
var tz_bias_sec := 0      # player's local offset from UTC, for the Monday reset


func add_medals(n: int) -> void:
	if n <= 0:
		return
	inventory.add_currency(MedalRules.CURRENCY, n)
	progress["medals_total"] = int(progress.get("medals_total", 0)) + n


func medals() -> int:
	return inventory.currency(MedalRules.CURRENCY)


# New week: weekly counters start over.
func _medal_week(now_unix: int) -> void:
	var wk := MedalRules.week_of(now_unix, tz_bias_sec)
	if int(progress.get("medal_week", 0)) == wk:
		return
	progress["medal_week"] = wk
	for k in progress.keys():
		if str(k).begins_with("mw_"):
			progress[k] = 0


# Items on sale now: fixed items + this week's two rotating ones ({..., slot} for those).
func medal_items(now_unix: int) -> Array:
	_medal_week(now_unix)
	var out: Array = []
	for it in medal_shop.get("items", []):
		out.append(it)
	var rot := MedalRules.rotation(int(progress["medal_week"]), medal_shop.get("weekly_pool", []))
	for k in rot.size():
		var it: Dictionary = (rot[k] as Dictionary).duplicate()
		it["slot"] = k
		out.append(it)
	return out


func _medal_counter(it: Dictionary) -> String:
	return "mw_rot_%d" % int(it["slot"]) if it.has("slot") else "mw_" + str(it["id"])


# Bought this week (weekly), or 1 once owned (once); 0 otherwise.
func medal_bought(it: Dictionary) -> int:
	var g: Dictionary = it["grant"]
	match str(it["limit"]):
		"weekly":
			return int(progress.get(_medal_counter(it), 0))
		"once":
			if g.has("paint"):
				return 1 if outfit.is_unlocked(str(g["paint"]), int(g["index"])) else 0
			if g.has("part"):
				return 1 if outfit.available(str(g["part"])) > 0 or outfit.parts.has(str(g["part"])) else 0
	return 0


func can_buy_medal(it: Dictionary) -> int:
	if layout.chapter < int(it.get("chapter", 1)):
		return ERR_MEDAL
	var lim := str(it["limit"])
	if (lim == "once" and medal_bought(it) > 0) or (lim == "weekly" and medal_bought(it) >= int(it.get("n", 1))):
		return ERR_MEDAL
	if medals() < int(it["price"]):
		return ERR_COST
	return OK


# target: faction id for the reputation certificate. Returns OK or an error code.
func buy_medal_item(item_id: String, now_unix: int, target: String = "") -> int:
	var it := {}
	for e in medal_items(now_unix):
		if str(e["id"]) == item_id:
			it = e
	if it.is_empty():
		return ERR_MEDAL
	var err := can_buy_medal(it)
	if err != OK:
		return err
	var g: Dictionary = it["grant"]
	if g.has("rep") and not MedalRules.REP_CERT_FACTIONS.has(target):
		return ERR_MEDAL
	inventory.spend_currency(MedalRules.CURRENCY, int(it["price"]))
	if g.has("deco"):
		inventory.add_decoration(str(g["deco"]), 1)
	elif g.has("paint"):
		outfit.unlock(str(g["paint"]), int(g["index"]))
	elif g.has("part"):
		outfit.add_item(str(g["part"]), 1)
	elif g.has("repair_kit"):
		progress["repair_kits"] = int(progress.get("repair_kits", 0)) + int(g["repair_kit"])
	elif g.has("rep"):
		add_rep(target, int(g["rep"]))
	elif g.has("currency"):
		inventory.add_currency(str(g["currency"]), int(g.get("n", 1)))
	if str(it["limit"]) == "weekly":
		progress[_medal_counter(it)] = int(progress.get(_medal_counter(it), 0)) + 1
	return OK


# Instant repair kit: one damaged escort is ready now.
func use_repair_kit(index: int, now_unix: int) -> int:
	if int(progress.get("repair_kits", 0)) <= 0 or index < 0 or index >= fleet.size() or int(fleet[index]["repair"]) <= now_unix:
		return ERR_MEDAL
	progress["repair_kits"] = int(progress["repair_kits"]) - 1
	fleet[index]["repair"] = 0
	return OK


# ---------------------------------------------------------------- garden (late_acts_design.md 2)

func garden_open() -> bool:
	return layout.chapter >= LateRules.GARDEN_CHAPTER


func garden_rooms() -> Array:
	var out: Array = []
	for id in layout.instance_ids():
		if str(layout.get_module(id)["def"].get("id", "")) == LateRules.GARDEN_ID:
			out.append(int(id))
	return out


# Beds of one garden room: [{plant ("" = empty), planted, ripe}] sized by the room level.
func garden_beds(instance_id: int, now_unix: int) -> Array:
	var m := layout.get_module(instance_id)
	if m.is_empty() or str(m["def"].get("id", "")) != LateRules.GARDEN_ID:
		return []
	var lv := int(m["level"])
	var raw: Array = garden.get(str(instance_id), [])
	var out: Array = []
	for k in LateRules.beds(lv):
		var b: Array = raw[k] if k < raw.size() and raw[k] is Array else []
		if b.size() < 2:
			out.append({"plant": "", "planted": 0, "ripe": false})
		else:
			var pl := str(LateRules.PLANTS[clampi(int(b[0]), 0, LateRules.PLANTS.size() - 1)])
			out.append({"plant": pl, "planted": int(b[1]), "ripe": now_unix >= int(b[1]) + LateRules.grow_sec(lv)})
	return out


func _set_bed(instance_id: int, bed: int, value: Array) -> void:
	var raw: Array = garden.get(str(instance_id), [])
	while raw.size() <= bed:
		raw.append([])
	raw[bed] = value
	garden[str(instance_id)] = raw


func plant(instance_id: int, bed: int, plant_id: String, now_unix: int) -> int:
	var beds := garden_beds(instance_id, now_unix)
	var seed_id := LateRules.SEED_PREFIX + plant_id
	if not garden_open() or bed < 0 or bed >= beds.size() or str(beds[bed]["plant"]) != "" \
			or not LateRules.PLANTS.has(plant_id):
		return ERR_LATE
	if plant_id == "star" and garden_stars(instance_id, true) >= LateRules.STAR_MAX:
		return ERR_LATE
	if not inventory.spend_currency(seed_id, 1):
		return ERR_COST
	_set_bed(instance_id, bed, [LateRules.PLANTS.find(plant_id), now_unix])
	return OK


# Star flowers blooming in a garden room (counted = also the ones still growing).
func garden_stars(instance_id: int, counted: bool = false) -> int:
	if not garden.has(str(instance_id)):
		return 0
	var n := 0
	for b in garden_beds(instance_id, garden_now):
		if str(b["plant"]) == "star" and (counted or bool(b["ripe"])):
			n += 1
	return mini(n, LateRules.STAR_MAX)


# Harvests one ripe bed. herb: an escort's repair -30 min (kept for later if none is damaged);
# tomato: next mission +3%p; star: pulled out (it only blooms). Returns {error, plant}.
func harvest_bed(instance_id: int, bed: int, now_unix: int) -> Dictionary:
	var beds := garden_beds(instance_id, now_unix)
	if bed < 0 or bed >= beds.size() or str(beds[bed]["plant"]) == "" or not bool(beds[bed]["ripe"]):
		return {"error": ERR_LATE, "plant": ""}
	var pl := str(beds[bed]["plant"])
	match pl:
		"herb":
			progress["herb_charges"] = int(progress.get("herb_charges", 0)) + 1
			use_herbs(now_unix)
		"tomato":
			progress["tomato_buff"] = int(progress.get("tomato_buff", 0)) + 1
	_set_bed(instance_id, bed, [])
	return {"error": OK, "plant": pl}


# Herb charges shorten the repairs of damaged escorts, 30 min each.
func use_herbs(now_unix: int) -> void:
	for i in fleet.size():
		while int(progress.get("herb_charges", 0)) > 0 and int(fleet[i]["repair"]) > now_unix:
			fleet[i]["repair"] = int(fleet[i]["repair"]) - LateRules.HERB_REPAIR_SEC
			progress["herb_charges"] = int(progress["herb_charges"]) - 1


# Collect-all: ripe herbs and tomatoes (star flowers stay to bloom). Returns {plant: count}.
func harvest_garden(now_unix: int) -> Dictionary:
	var out := {}
	for id in garden_rooms():
		var beds := garden_beds(int(id), now_unix)
		for k in beds.size():
			if bool(beds[k]["ripe"]) and str(beds[k]["plant"]) != "star":
				var r := harvest_bed(int(id), k, now_unix)
				if int(r["error"]) == OK:
					out[r["plant"]] = int(out.get(r["plant"], 0)) + 1
	return out


# Crew resting in a garden (act 4+) earn work exp x1.2 (kept in thousandths between ticks).
func _rest_exp() -> void:
	if not garden_open():
		return
	for id in garden_rooms():
		for crew_id in layout.room_crew(int(id)):
			var milli := int(progress.get("rest_exp_milli", 0)) + int(round(LateRules.REST_EXP_MULT * 1000.0))
			crew_roster.add_exp(crew_id, milli / 1000)
			progress["rest_exp_milli"] = milli % 1000


# ---------------------------------------------------------------- dark matter (late_acts_design.md 3)

func dark_matter() -> int:
	return inventory.currency(LateRules.DM)


func dm_open() -> bool:
	return layout.chapter >= LateRules.DM_CHAPTER


func has_dm(id: String) -> bool:
	return int(progress.get(id, 0)) > 0


func buy_dm_research(id: String) -> int:
	if not dm_open() or not LateRules.DM_RESEARCH.has(id) or has_dm(id):
		return ERR_LATE
	if not inventory.spend_currency(LateRules.DM, int(LateRules.DM_RESEARCH[id])):
		return ERR_COST
	progress[id] = 1
	return OK


# Tier merge cost; stardust alloy research: one ether crystal less at tier 4.
func merge_cost(tier: int) -> Dictionary:
	var cost: Dictionary = (OutfitRules.MERGE_COST[tier] as Dictionary).duplicate()
	if tier == OutfitRules.TIER_MAX and has_dm("dm_alloy") and cost.has("item_crystal_01"):
		cost["item_crystal_01"] = maxi(int(cost["item_crystal_01"]) - 1, 0)
	return cost


# Rare void decorations (dark matter research): credits + dark matter.
func rare_deco_ids() -> Array:
	var out: Array = []
	for id in deco_defs:
		if str(deco_defs[id].get("source", "")) == "dark":
			out.append(str(id))
	out.sort()
	return out


func buy_rare_deco(deco_id: String) -> int:
	var def: Dictionary = deco_defs.get(deco_id, {})
	if def.is_empty() or str(def.get("source", "")) != "dark" or not has_dm("dm_rare_shop"):
		return ERR_LATE
	var cr := {"credit": BigNum.from_float(float(def.get("price_credit", 0)))}
	if not can_afford(cr) or dark_matter() < LateRules.RARE_DECO_DM:
		return ERR_COST
	_spend(cr)
	inventory.spend_currency(LateRules.DM, LateRules.RARE_DECO_DM)
	inventory.add_decoration(deco_id, 1)
	return OK


# ---------------------------------------------------------------- ending scenes, dex, abyss lane (ending_endless_design.md)

func ending_seen(kind: String) -> bool:
	return int(progress.get("endings_seen", 0)) & EndingRules.bit(kind) != 0


# The current ending was reached but its scenes were not played yet.
func ending_unseen() -> bool:
	return ending_kind() != "" and not ending_seen(ending_kind())


# Marks an ending's scenes as seen. All three seen: the hidden scene and the core shard decoration, once.
# Returns true when the hidden scene is newly earned.
func mark_ending_seen(kind: String) -> bool:
	var b := EndingRules.bit(kind)
	if b == 0:
		return false
	var seen := int(progress.get("endings_seen", 0)) | b
	var all := EndingRules.bit("pioneer") | EndingRules.bit("merchant") | EndingRules.bit("guardian")
	var hidden_new := seen & all == all and seen & EndingRules.HIDDEN_BIT == 0
	if hidden_new:
		seen |= EndingRules.HIDDEN_BIT
		inventory.add_decoration(EndingRules.HIDDEN_DECO, 1)
	progress["endings_seen"] = seen
	return hidden_new


func hidden_seen() -> bool:
	return int(progress.get("endings_seen", 0)) & EndingRules.HIDDEN_BIT != 0


func abyss_open() -> bool:
	return ending_kind() != ""


func abyss_next_floor() -> int:
	return int(progress.get("abyss_floor", 0)) + 1


func _abyss_defs() -> void:
	for f in range(1, abyss_next_floor() + 1):
		var id := "mission_abyss_%d" % f
		if not mission_defs.has(id):
			mission_defs[id] = EndingRules.abyss_mission(f)
	for a in missions.active:
		var mid := str(a["mission_id"])
		if mid.begins_with("mission_abyss_") and not mission_defs.has(mid):
			mission_defs[mid] = EndingRules.abyss_mission(int(mid.trim_prefix("mission_abyss_")))


func abyss_running() -> bool:
	for a in missions.active:
		if str(a["mission_id"]).begins_with("mission_abyss_"):
			return true
	return false


func abyss_wait(now_unix: int) -> int:
	return maxi(int(progress.get("abyss_next_unix", 0)) - now_unix, 0)


func can_abyss(now_unix: int) -> int:
	if not abyss_open() or abyss_running() or abyss_wait(now_unix) > 0:
		return ERR_LATE
	return OK


func abyss_preview(crew_ids: Array, now_unix: int = 0) -> Dictionary:
	var def := EndingRules.abyss_mission(abyss_next_floor())
	return _fleet_preview(def, FleetRules.faction_kind(system_owner(EndingRules.ABYSS_SYSTEM)), crew_ids, now_unix)


func dispatch_abyss(crew_ids: Array, now_unix: int, rng: RandomNumberGenerator) -> Dictionary:
	var err := can_abyss(now_unix)
	if err != OK:
		return {"error": err, "end_unix": 0}
	_abyss_defs()
	var r := _fleet_dispatch("mission_abyss_%d" % abyss_next_floor(), abyss_preview(crew_ids, now_unix), crew_ids, now_unix, rng,
		ERR_LATE)
	if int(r["error"]) == OK:
		var gap := EndingRules.ABYSS_GAP_NAV_SEC if has_dm("dm_abyss") else EndingRules.ABYSS_GAP_SEC
		progress["abyss_next_unix"] = now_unix + gap
	return r


func _abyss_clear(floor: int) -> Dictionary:
	if floor < abyss_next_floor():
		return {}
	progress["abyss_floor"] = floor
	var rw := EndingRules.abyss_reward(floor)
	progress["route_coords"] = int(progress.get("route_coords", 0)) + int(rw["coords"])
	progress["coords_total"] = int(progress.get("coords_total", 0)) + int(rw["coords"])
	inventory.add_currency(LateRules.DM, int(rw["dark_matter"]))
	if str(rw["deco"]) != "":
		inventory.add_decoration(str(rw["deco"]), 1)
	rw["floor"] = floor
	_abyss_defs()
	return rw
