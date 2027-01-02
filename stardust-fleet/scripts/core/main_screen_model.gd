# Role: Display data for the main screen: resource bar, grid rooms, build list, room panel (docs/MODULE_SPECS.md section 9)
# Usage: var rows := MainScreenModel.resource_rows(Game.state); var opts := MainScreenModel.build_options(state, col, row)
# Author: YeonJu / Version : 1.0
class_name MainScreenModel
extends RefCounted

# Pure helpers: read a GameState, never change it. UI scripts only display these values.

# NEEDS CONFIRMATION: display order of known resources; other ids follow in alphabetical order.
const RESOURCE_ORDER := ["credit", "scrap", "ore", "fuel"]
const ALWAYS_SHOWN := ["scrap"]

const ERROR_KEYS := {
	GameState.OK: "ui.ok",
	GameState.ERR_COST: "ui.err.cost",
	GameState.ERR_TRAVEL: "ui.err.travel",
	GameState.ERR_NODE: "ui.err.node",
	GameState.ERR_NODE_CAP: "ui.err.node_cap",
	GameState.ERR_FLEET_FULL: "ui.err.fleet_full",
	GameState.ERR_FLEET: "ui.err.fleet",
	GameState.ERR_SIEGE: "ui.err.siege",
	GameState.ERR_PACT: "ui.err.pact",
	GameState.ERR_WAR: "ui.err.war",
	GameState.ERR_ENDING: "ui.err.ending",
	GameState.ERR_MERGE: "ui.err.merge",
	GameState.ERR_MEDAL: "ui.err.medal",
	GameState.ERR_WARP: "ui.err.warp",
	GameState.ERR_LATE: "ui.err.late",
	ShipLayout.ERR_OUT_OF_GRID: "ui.err.out_of_grid",
	ShipLayout.ERR_OVERLAP: "ui.err.overlap",
	ShipLayout.ERR_LOCKED: "ui.err.locked",
	ShipLayout.ERR_NO_MODULE: "ui.err.no_module",
	ShipLayout.ERR_SLOTS_FULL: "ui.err.slots_full",
	ShipLayout.ERR_BAD_SPOT: "ui.err.bad_spot",
	ShipLayout.ERR_NO_HULL: "ui.err.no_hull",
	GameState.ERR_SHIP_LOCKED: "ui.err.ship_locked",
	GameState.ERR_SHIP_OWNED: "ui.err.ship_owned",
	ShipLayout.ERR_HULL_EXISTS: "ui.err.hull_exists",
	ShipLayout.ERR_NOT_ADJACENT: "ui.err.not_adjacent",
	GameState.ERR_NOT_OWNED: "ui.err.not_owned",
	GameState.ERR_ON_MISSION: "ui.err.on_mission",
	GameState.ERR_PARTY_SIZE: "ui.err.party_size",
	GameState.ERR_BAD_INDEX: "ui.err.bad_index",
	GameState.ERR_NOT_READY: "ui.err.not_ready",
	GameState.ERR_NOT_FOR_SALE: "ui.err.not_for_sale",
	GameState.ERR_NO_DATA: "ui.err.no_data",
	GameState.ERR_LOCKED_STORY: "ui.err.locked_story",
	GameState.ERR_MAX_CHAPTER: "ui.err.max_chapter",
	GameState.ERR_NO_WORKSHOP: "ui.err.no_workshop",
	GameState.ERR_SLOTS_FULL: "ui.err.part_slots_full",
	GameState.ERR_WRONG_SLOT: "ui.err.wrong_slot",
	ShipLayout.ERR_OUT_OF_SHAPE: "ui.err.out_of_shape",
	GameState.ERR_STYLE_LOCKED: "ui.err.style_locked",
	GameState.ERR_BAD_NAME: "ui.err.bad_name",
	GameState.ERR_BAD_SPOT: "ui.err.bad_part_spot",
	GameState.ERR_FIXED_ROOM: "ui.err.fixed_room",
	GameState.ERR_MAX_LEVEL: "ui.err.max_level",
}
const COIN_ORDER := ["route_coin", "signal_coin", "awakening_shard"]
const ALWAYS_SHOWN_COINS := ["route_coin", "signal_coin"]


# [{id, amount: BigNum, per_sec: BigNum, text}] for resources held or produced (scrap always).
static func resource_rows(state: GameState) -> Array:
	var rates := state.per_sec()
	var shown := {}
	for id in ALWAYS_SHOWN:
		shown[id] = true
	for id in state.resources:
		if not state.get_amount(id).is_zero():
			shown[str(id)] = true
	for id in rates:
		if not rates[id].is_zero():
			shown[str(id)] = true
	var ordered: Array = []
	for id in RESOURCE_ORDER:
		if shown.has(id):
			ordered.append(id)
	var rest: Array = []
	for id in shown:
		if not RESOURCE_ORDER.has(id):
			rest.append(id)
	rest.sort()
	ordered.append_array(rest)
	var rows: Array = []
	for id in ordered:
		var amount := state.get_amount(id)
		var rate: BigNum = rates.get(id, BigNum.from_float(0.0))
		rows.append({"id": id, "amount": amount, "per_sec": rate,
			"text": "%s (+%s/s)" % [amount.format(), rate.format_rate()]})
	return rows


static func ambience_percent(state: GameState) -> int:
	return int(round(state.ambience_bonus() * 100.0))


# Rooms in instance id order: {instance_id, module_id, name_key, col, row, w, h, level}
static func rooms(state: GameState) -> Array:
	var result: Array = []
	for id in state.layout.instance_ids():
		var m := state.layout.get_module(id)
		var def: Dictionary = m["def"]
		var size: Dictionary = def.get("size", {})
		result.append({"instance_id": id, "module_id": str(m["id"]), "name_key": str(def.get("name_key", "")),
			"col": int(m["col"]), "row": int(m["row"]), "w": int(size.get("w", 1)), "h": int(size.get("h", 1)),
			"level": state.room_level(id)})
	return result


# Instance id of the room covering the cell, 0 if empty or outside the grid.
static func cell_owner(state: GameState, col: int, row: int) -> int:
	for r in rooms(state):
		if col >= r["col"] and col < r["col"] + r["w"] and row >= r["row"] and row < r["row"] + r["h"]:
			return r["instance_id"]
	return 0


# Hull state of a cell: {is_hull, cost: {id: BigNum}, error} (error: ShipLayout code, ERR_COST, ERR_NO_DATA or OK).
static func hull_info(state: GameState, col: int, row: int) -> Dictionary:
	var cost := state.hull_cost()
	var err := state.layout.can_build_hull(col, row)
	if err == ShipLayout.OK and cost.is_empty():
		err = GameState.ERR_NO_DATA
	elif err == ShipLayout.OK and not state.can_afford(cost):
		err = GameState.ERR_COST
	return {"is_hull": state.layout.is_hull(col, row), "cost": cost, "error": err}


# Every module def sorted by (unlock_chapter, id): {module_id, name_key, cost, error}.
# error: placement error (ShipLayout) first, then GameState.ERR_COST, else GameState.OK.
static func build_options(state: GameState, col: int, row: int) -> Array:
	var defs: Array = state.module_defs.values()
	defs.sort_custom(_def_before)
	var result: Array = []
	for def in defs:
		if ShipZones.is_fixed(def):
			continue  # bridge / engine room are placed by the ship (ship_design.md 3-2)
		var cost := {}
		var base: Dictionary = def.get("build_cost", {})
		for id in base:
			cost[str(id)] = BigNum.from_float(float(base[id]))
		var err := state.layout.can_place(def, col, row)
		if def.has("research") and not state.has_dm(str(def["research"])):
			err = GameState.ERR_LATE   # large rooms: dark matter research first
		if err == ShipLayout.OK and not state.can_afford(cost):
			err = GameState.ERR_COST
		result.append({"module_id": str(def.get("id", "")), "name_key": str(def.get("name_key", "")),
			"cost": cost, "error": err})
	return result


static func _def_before(a: Dictionary, b: Dictionary) -> bool:
	var ca := int(a.get("unlock_chapter", 1))
	var cb := int(b.get("unlock_chapter", 1))
	if ca != cb:
		return ca < cb
	return str(a.get("id", "")) < str(b.get("id", ""))


# {module_id, name_key, level, slots, level_up_cost, error}; empty for an unknown instance.
static func room_panel(state: GameState, instance_id: int) -> Dictionary:
	var m := state.layout.get_module(instance_id)
	if m.is_empty():
		return {}
	var def: Dictionary = m["def"]
	var level := int(m["level"])
	var table: Array = def.get("slots_by_level", [])
	var slots := 0
	if not table.is_empty():
		slots = int(table[mini(level, table.size()) - 1])
	var cost := state.level_up_cost(instance_id)
	var err := GameState.OK if state.can_afford(cost) else GameState.ERR_COST
	var max_level := int(def.get("max_level", 0))
	if ShipZones.is_fixed(def) and max_level <= 1:
		err = GameState.ERR_FIXED_ROOM
	elif max_level > 0 and level >= max_level:
		err = GameState.ERR_MAX_LEVEL
	return {"module_id": str(m["id"]), "name_key": str(def.get("name_key", "")), "level": state.room_level(instance_id),
		"slots": slots, "level_up_cost": cost, "error": err, "fixed": ShipZones.is_fixed(def),
		"zone": str(state.room_zone(instance_id)["zone"])}


static func error_key(code: int) -> String:
	return ERROR_KEYS.get(code, "ui.err.unknown")



# ---------------------------------------------------------------- beta screens


# [{id, amount: int}] inventory coins: route / signal always, others when held.
static func coin_rows(state: GameState) -> Array:
	var rows: Array = []
	for id in COIN_ORDER:
		if ALWAYS_SHOWN_COINS.has(id) or state.coin(id) > 0:
			rows.append({"id": id, "amount": state.coin(id)})
	return rows


static func format_duration(sec: int) -> String:
	sec = maxi(sec, 0)
	if sec >= 3600:
		return "%d:%02d:%02d" % [sec / 3600, (sec % 3600) / 60, sec % 60]
	return "%d:%02d" % [sec / 60, sec % 60]


static func _crew_row(state: GameState, crew_id: String) -> Dictionary:
	var def: Dictionary = state.crew_defs.get(crew_id, {})
	var lv := state.crew_roster.level(crew_id)
	return {"crew_id": crew_id, "name_key": str(def.get("name_key", crew_id)), "race": str(def.get("race", "")),
		"grade": int(def.get("grade", 1)), "role": str(def.get("role", "")), "level": lv,
		"exp": state.crew_roster.get_exp(crew_id), "exp_next": CrewRoster.exp_to_next(lv),
		"status": state.crew_status(crew_id), "location": state.layout.crew_location(crew_id)}


static func _crew_before(a: Dictionary, b: Dictionary) -> bool:
	if a["grade"] != b["grade"]:
		return a["grade"] > b["grade"]
	return a["crew_id"] < b["crew_id"]


# Every owned crew, best grade first.
static func crew_rows(state: GameState) -> Array:
	var rows: Array = []
	for crew_id in state.crew_roster.ids():
		rows.append(_crew_row(state, crew_id))
	rows.sort_custom(_crew_before)
	return rows


# Crew working in the room, in slot order.
static func room_crew_rows(state: GameState, instance_id: int) -> Array:
	var rows: Array = []
	for crew_id in state.layout.room_crew(instance_id):
		rows.append(_crew_row(state, crew_id))
	return rows


# Owned crew that could move into the room (not away, not already there); role match first.
static func assignable_crew(state: GameState, instance_id: int) -> Array:
	var m := state.layout.get_module(instance_id)
	var role := "" if m.is_empty() else str(m["def"].get("main_role", ""))
	var match_rows: Array = []
	var other_rows: Array = []
	for row in crew_rows(state):
		if row["status"] == "mission" or row["location"] == instance_id:
			continue
		row["match"] = role != "" and row["role"] == role
		(match_rows if row["match"] else other_rows).append(row)
	return match_rows + other_rows


# Crew that can join an expedition (not already away), best grade first.
static func party_candidates(state: GameState) -> Array:
	var rows: Array = []
	for row in crew_rows(state):
		if row["status"] != "mission":
			rows.append(row)
	return rows


# Owned decorations with at least one copy not placed.
static func deco_choices(state: GameState) -> Array:
	var rows: Array = []
	for deco_id in state.inventory.decoration_ids():
		var left := state.inventory.available_decoration(state.layout, deco_id)
		if left > 0:
			var def: Dictionary = state.deco_defs.get(deco_id, {})
			rows.append({"deco_id": deco_id, "name_key": str(def.get("name_key", deco_id)), "available": left,
				"style": str(def.get("style", "")), "points": int(def.get("ambience_points", 0))})
	return rows


# Every decoration definition (shop items first, then by grade and id).
static func shop_rows(state: GameState) -> Array:
	var rows: Array = []
	for deco_id in state.deco_defs:
		var def: Dictionary = state.deco_defs[deco_id]
		var price := state.deco_price(deco_id)
		var err := GameState.OK
		if price.is_empty():
			err = GameState.ERR_NOT_FOR_SALE
		elif not state.can_afford(price):
			err = GameState.ERR_COST
		rows.append({"deco_id": str(deco_id), "name_key": str(def.get("name_key", deco_id)),
			"style": str(def.get("style", "")), "points": int(def.get("ambience_points", 0)),
			"grade": int(def.get("grade", 1)), "source": str(def.get("source", "")), "price": price,
			"owned": state.inventory.owned_decoration(deco_id),
			"available": state.inventory.available_decoration(state.layout, deco_id), "error": err})
	rows.sort_custom(func(a, b):
		if (a["source"] == "shop") != (b["source"] == "shop"):
			return a["source"] == "shop"
		if a["grade"] != b["grade"]:
			return a["grade"] < b["grade"]
		return a["deco_id"] < b["deco_id"])
	return rows


static func queue_rows(state: GameState) -> Array:
	var rows: Array = []
	for i in state.missions.queue.size():
		var id: String = state.missions.queue[i]
		var def: Dictionary = state.mission_defs.get(id, {})
		rows.append({"index": i, "mission_id": id, "name_key": str(def.get("name_key", id)),
			"type": str(def.get("type", "")), "difficulty": float(def.get("difficulty", 0)),
			"duration_sec": int(def.get("duration_sec", 0)), "battle": bool(def.get("use_battle_view", false)),
			"rewards": def.get("rewards", {})})
	return rows


static func active_rows(state: GameState, now_unix: int) -> Array:
	var rows: Array = []
	for i in state.missions.active.size():
		var e: Dictionary = state.missions.active[i]
		var def: Dictionary = state.mission_defs.get(e["mission_id"], {})
		var left := int(e["end_unix"]) - now_unix
		rows.append({"index": i, "mission_id": str(e["mission_id"]), "name_key": str(def.get("name_key", e["mission_id"])),
			"crew": e["crew"], "left_sec": maxi(left, 0), "ready": left <= 0})
	return rows


static func summon_info(state: GameState) -> Dictionary:
	var info := {}
	for kind in [Summon.NORMAL, Summon.ADVANCED]:
		var cost: Dictionary = Summon.COST[kind]
		var ok := true
		for cur in cost:
			if state.coin(cur) < int(cost[cur]):
				ok = false
		info[kind] = {"cost": cost, "can": ok}
	info["pity_hero_left"] = Summon.PITY_HERO - int(state.progress["summon_since_hero"])
	info["pity_legend_left"] = Summon.PITY_LEGEND - int(state.progress["summon_since_legend"])
	return info
