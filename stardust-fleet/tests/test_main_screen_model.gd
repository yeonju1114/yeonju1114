# Role: Unit tests for MainScreenModel (docs/MODULE_SPECS.md section 9)
# Usage: run via tests/run_tests.gd
# Author: YeonJu / Version : 1.0
extends TestBase


func _module_defs() -> Dictionary:
	return {
		"prod": {"id": "prod", "name_key": "module.prod", "category": "production", "main_resource": "scrap",
			"main_role": "mining", "size": {"w": 2, "h": 1}, "base_per_sec": 1.0, "slots_by_level": [2, 3],
			"deco_spots": 2, "ambience_base": 0, "unlock_chapter": 1, "build_cost": {"scrap": 50}},
		"ore_prod": {"id": "ore_prod", "name_key": "module.ore_prod", "category": "production",
			"main_resource": "ore", "main_role": "mining", "size": {"w": 1, "h": 1}, "base_per_sec": 2.0,
			"slots_by_level": [2], "deco_spots": 1, "ambience_base": 0, "unlock_chapter": 1,
			"build_cost": {"scrap": 10, "ore": 5}},
		"living": {"id": "living", "name_key": "module.living", "category": "living", "main_resource": null,
			"main_role": null, "size": {"w": 1, "h": 1}, "base_per_sec": 0, "slots_by_level": [0],
			"deco_spots": 3, "ambience_base": 4, "unlock_chapter": 1, "build_cost": {"scrap": 40}},
		"late": {"id": "late", "name_key": "module.late", "category": "living", "main_resource": null,
			"main_role": null, "size": {"w": 1, "h": 1}, "base_per_sec": 0, "slots_by_level": [0],
			"deco_spots": 1, "ambience_base": 8, "unlock_chapter": 3, "build_cost": {"scrap": 1}},
	}


func _new_game() -> GameState:
	return GameState.new_game(_module_defs(), {}, {}, {"id": "c", "chapter": 1, "grid_cols": 4, "grid_rows": 2})


func _rich_game() -> GameState:
	var g := _new_game()
	g.resources["scrap"] = BigNum.from_float(10000.0)
	g.resources["ore"] = BigNum.from_float(10000.0)
	return g


func _ids(rows: Array) -> Array:
	var result: Array = []
	for r in rows:
		result.append(r["id"])
	return result


func test_resource_rows_new_game_shows_scrap_only() -> void:
	var rows := MainScreenModel.resource_rows(_new_game())
	assert_eq(_ids(rows), ["scrap"], "only scrap")
	assert_near(rows[0]["amount"].to_float(), 50.0, 0.0001, "amount")
	assert_true(rows[0]["per_sec"].is_zero(), "no production")
	assert_eq(rows[0]["text"], "50 (+0/s)", "text")


func test_resource_rows_scrap_shown_even_when_zero() -> void:
	var g := _new_game()
	g.resources["scrap"] = BigNum.from_float(0.0)
	assert_eq(_ids(MainScreenModel.resource_rows(g)), ["scrap"], "scrap always")


func test_resource_rows_order_and_conditions() -> void:
	var g := _new_game()
	g.resources["zeta"] = BigNum.from_float(1.0)
	g.resources["alpha"] = BigNum.from_float(2.0)
	g.resources["fuel"] = BigNum.from_float(3.0)
	g.resources["empty"] = BigNum.from_float(0.0)
	g.resources["ore"] = BigNum.from_float(5.0)
	g.resources["scrap"] = BigNum.from_float(100.0)
	assert_eq(g.build_module("ore_prod", 0, 0)["error"], GameState.OK, "built")
	assert_true(g.get_amount("ore").is_zero(), "ore spent: shown only because it is produced")
	assert_eq(_ids(MainScreenModel.resource_rows(g)), ["scrap", "ore", "fuel", "alpha", "zeta"], "order")


func test_resource_rows_per_sec_text() -> void:
	var g := _rich_game()
	g.build_module("prod", 0, 0)
	var row: Dictionary = MainScreenModel.resource_rows(g)[0]
	assert_eq(row["id"], "scrap", "first row")
	assert_near(row["per_sec"].to_float(), g.per_sec()["scrap"].to_float(), 0.0001, "rate from GameState")
	assert_eq(row["text"], "9950 (+%s/s)" % g.per_sec()["scrap"].format(), "text")


func test_ambience_percent() -> void:
	var g := _rich_game()
	assert_eq(MainScreenModel.ambience_percent(g), 0, "empty ship")
	g.build_module("living", 0, 0)  # ambience_base 4 -> 4 * 0.005 = 2 %
	assert_eq(MainScreenModel.ambience_percent(g), 2, "one living room")


func test_rooms_and_cell_owner() -> void:
	var g := _rich_game()
	var a: int = g.build_module("prod", 0, 0)["instance_id"]
	var b: int = g.build_module("living", 3, 1)["instance_id"]
	g.level_up(b)
	var rooms := MainScreenModel.rooms(g)
	assert_eq(rooms.size(), 2, "two rooms")
	assert_eq(rooms[0], {"instance_id": a, "module_id": "prod", "name_key": "module.prod", "col": 0, "row": 0,
		"w": 2, "h": 1, "level": 1}, "room a")
	assert_eq(rooms[1]["instance_id"], b, "room b id")
	assert_eq(rooms[1]["level"], 2, "room b level")
	assert_eq(MainScreenModel.cell_owner(g, 0, 0), a, "a origin")
	assert_eq(MainScreenModel.cell_owner(g, 1, 0), a, "a second cell")
	assert_eq(MainScreenModel.cell_owner(g, 2, 0), 0, "empty")
	assert_eq(MainScreenModel.cell_owner(g, 3, 1), b, "b")
	assert_eq(MainScreenModel.cell_owner(g, 9, 9), 0, "outside grid")


func test_build_options_order_and_errors() -> void:
	var g := _new_game()  # scrap 50, ore 0
	g.build_module("living", 1, 0)  # scrap 10 left
	var opts := MainScreenModel.build_options(g, 0, 0)
	var ids: Array = []
	for o in opts:
		ids.append(o["module_id"])
	assert_eq(ids, ["living", "ore_prod", "prod", "late"], "sorted by (unlock_chapter, id)")
	var by_id := {}
	for o in opts:
		by_id[o["module_id"]] = o
	assert_eq(by_id["prod"]["error"], ShipLayout.ERR_OVERLAP, "placement error before cost")
	assert_eq(by_id["ore_prod"]["error"], GameState.ERR_COST, "no ore")
	assert_eq(by_id["living"]["error"], GameState.ERR_COST, "scrap 10 < 40")
	assert_eq(by_id["late"]["error"], ShipLayout.ERR_LOCKED, "locked")
	assert_eq(by_id["prod"]["name_key"], "module.prod", "name key")
	assert_near(by_id["ore_prod"]["cost"]["ore"].to_float(), 5.0, 0.0001, "cost as BigNum")


func test_build_options_ok_when_affordable() -> void:
	var g := _rich_game()
	var by_id := {}
	for o in MainScreenModel.build_options(g, 0, 1):
		by_id[o["module_id"]] = o
	assert_eq(by_id["prod"]["error"], GameState.OK, "fits and affordable")
	assert_eq(by_id["ore_prod"]["error"], GameState.OK, "ok")


func test_room_panel() -> void:
	var g := _rich_game()
	var id: int = g.build_module("prod", 0, 0)["instance_id"]
	var p := MainScreenModel.room_panel(g, id)
	assert_eq(p["module_id"], "prod", "module id")
	assert_eq(p["name_key"], "module.prod", "name key")
	assert_eq(p["level"], 1, "level")
	assert_eq(p["slots"], 2, "slots at level 1")
	assert_near(p["level_up_cost"]["scrap"].to_float(), 55.0, 0.0001, "50 * 1.10")
	assert_eq(p["error"], GameState.OK, "affordable")
	g.level_up(id)
	g.level_up(id)
	assert_eq(MainScreenModel.room_panel(g, id)["slots"], 3, "last value kept past table end")
	g.resources["scrap"] = BigNum.from_float(0.0)
	assert_eq(MainScreenModel.room_panel(g, id)["error"], GameState.ERR_COST, "not affordable")


func test_room_panel_unknown_instance_is_empty() -> void:
	assert_eq(MainScreenModel.room_panel(_new_game(), 42), {}, "empty")


func test_error_key() -> void:
	assert_eq(MainScreenModel.error_key(GameState.OK), "ui.ok", "ok")
	assert_eq(MainScreenModel.error_key(GameState.ERR_COST), "ui.err.cost", "cost")
	assert_eq(MainScreenModel.error_key(ShipLayout.ERR_OVERLAP), "ui.err.overlap", "overlap")
	assert_eq(MainScreenModel.error_key(ShipLayout.ERR_LOCKED), "ui.err.locked", "locked")
	assert_eq(MainScreenModel.error_key(ShipLayout.ERR_OUT_OF_GRID), "ui.err.out_of_grid", "grid")
	assert_eq(MainScreenModel.error_key(ShipLayout.ERR_NO_MODULE), "ui.err.no_module", "no module")
	assert_eq(MainScreenModel.error_key(999), "ui.err.unknown", "unknown")
