# Role: Display data for the main screen: resource bar, grid rooms, build list, room panel (docs/MODULE_SPECS.md section 9)
# Usage: var rows := MainScreenModel.resource_rows(Game.state); var opts := MainScreenModel.build_options(state, col, row)
# Author: YeonJu / Version : 1.0
class_name MainScreenModel
extends RefCounted

# Pure helpers: read a GameState, never change it. UI scripts only display these values.

# NEEDS CONFIRMATION: display order of known resources; other ids follow in alphabetical order.
const RESOURCE_ORDER := ["scrap", "ore", "fuel"]
const ALWAYS_SHOWN := ["scrap"]

const ERROR_KEYS := {
	GameState.OK: "ui.ok",
	GameState.ERR_COST: "ui.err.cost",
	ShipLayout.ERR_OUT_OF_GRID: "ui.err.out_of_grid",
	ShipLayout.ERR_OVERLAP: "ui.err.overlap",
	ShipLayout.ERR_LOCKED: "ui.err.locked",
	ShipLayout.ERR_NO_MODULE: "ui.err.no_module",
}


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
			"text": "%s (+%s/s)" % [amount.format(), rate.format()]})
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
			"level": int(m["level"])})
	return result


# Instance id of the room covering the cell, 0 if empty or outside the grid.
static func cell_owner(state: GameState, col: int, row: int) -> int:
	for r in rooms(state):
		if col >= r["col"] and col < r["col"] + r["w"] and row >= r["row"] and row < r["row"] + r["h"]:
			return r["instance_id"]
	return 0


# Every module def sorted by (unlock_chapter, id): {module_id, name_key, cost, error}.
# error: placement error (ShipLayout) first, then GameState.ERR_COST, else GameState.OK.
static func build_options(state: GameState, col: int, row: int) -> Array:
	var defs: Array = state.module_defs.values()
	defs.sort_custom(_def_before)
	var result: Array = []
	for def in defs:
		var cost := {}
		var base: Dictionary = def.get("build_cost", {})
		for id in base:
			cost[str(id)] = BigNum.from_float(float(base[id]))
		var err := state.layout.can_place(def, col, row)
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
	return {"module_id": str(m["id"]), "name_key": str(def.get("name_key", "")), "level": level, "slots": slots,
		"level_up_cost": cost, "error": GameState.OK if state.can_afford(cost) else GameState.ERR_COST}


static func error_key(code: int) -> String:
	return ERROR_KEYS.get(code, "ui.err.unknown")
