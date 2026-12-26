# Role: Unit tests for the fixed bridge / engine room and soft zone bonuses (ship_design.md 3-1, 3-2)
# Usage: run via tests/run_tests.gd
# Author: YeonJu / Version : 1.0
extends TestBase


func _defs(file: String, key: String) -> Dictionary:
	var out := {}
	for e in JSON.parse_string(FileAccess.get_file_as_string("res://data/" + file))[key]:
		out[e["id"]] = e
	return out


func _classes() -> Array:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/ship_class.json"))["ship_classes"]


func _game() -> GameState:
	var classes := _classes()
	var g := GameState.new_game(_defs("module.json", "modules"), _defs("crew.json", "crew"),
		_defs("decoration.json", "decorations"), classes[0])
	g.ship_classes = classes
	g.part_defs = _defs("ship_part.json", "parts")
	g.apply_start_pack()
	g.fit_frame()
	return g


func _find(g: GameState, module_id: String) -> int:
	for id in g.layout.instance_ids():
		if str(g.layout.get_module(id)["def"]["id"]) == module_id:
			return id
	return 0


func test_new_ship_gets_bridge_at_bow_and_engine_room_at_stern() -> void:
	var g := _game()
	var bridge := _find(g, "module_bridge")
	var engine := _find(g, "module_engine_room")
	assert_true(bridge != 0 and engine != 0, "both fixed rooms placed")
	var b := ShipZones.bounds(g.layout.hull_cells())
	assert_eq(int(g.layout.get_module(engine)["col"]), b.position.x, "engine room at the stern column")
	assert_eq(int(g.layout.get_module(bridge)["col"]) + 2, b.end.x, "bridge at the bow")
	assert_eq(g.layout.hull_count(), 5 * 2 + 2 + 4, "start hull kept, fixed rooms bring their own hull")
	assert_eq(g.layout.validate(), ShipLayout.OK, "layout valid")
	g.fit_frame()
	assert_eq(g.layout.instance_ids().size(), 2, "placed once")


func test_fixed_rooms_cannot_be_built_moved_or_removed() -> void:
	var g := _game()
	assert_eq(g.demolish(_find(g, "module_bridge")), GameState.ERR_FIXED_ROOM, "bridge stays")
	assert_eq(g.level_up(_find(g, "module_bridge")), GameState.ERR_FIXED_ROOM, "bridge level follows the ship tier")
	assert_eq(g.build_module("module_bridge", 2, 2)["error"], GameState.ERR_FIXED_ROOM, "no second bridge")
	for o in MainScreenModel.build_options(g, 2, 0):
		assert_true(o["module_id"] != "module_bridge" and o["module_id"] != "module_engine_room", "not in the build list")
	assert_eq(g.room_level(_find(g, "module_bridge")), 1, "bridge level = tier 1")


func test_engine_room_levels_shorten_voyages() -> void:
	var g := _game()
	var engine := _find(g, "module_engine_room")
	var base := g.voyage_interval()
	g.resources["scrap"] = BigNum.from_float(1e6)
	g.resources["ore"] = BigNum.from_float(1e6)
	assert_eq(g.level_up(engine), GameState.OK, "engine to lv2")
	assert_eq(g.level_up(engine), GameState.OK, "engine to lv3")
	assert_eq(g.voyage_interval(), int(round(base * 0.94)), "-3% per level above 1")
	g.level_up(engine)
	g.level_up(engine)
	assert_eq(g.level_up(engine), GameState.ERR_MAX_LEVEL, "engine room stops at lv5")


func test_zone_bonuses() -> void:
	var b := Rect2i(1, 0, 10, 4)
	var refinery := {"id": "module_refinery", "category": "production", "main_resource": "fuel", "size": {"w": 2, "h": 1}}
	assert_eq(ShipZones.room_zone(refinery, 1, 0, b)["production"], 0.10, "fuel room in the engine zone")
	assert_eq(ShipZones.room_zone(refinery, 6, 0, b)["production"], 0.0, "fuel room away from the engines")
	var yard := {"id": "module_scrap_yard", "category": "production", "main_resource": "scrap", "size": {"w": 2, "h": 1}}
	assert_eq(ShipZones.room_zone(yard, 5, 3, b)["production"], 0.05, "machine room on the lower floor")
	assert_eq(ShipZones.room_zone(yard, 5, 0, b)["production"], 0.0, "machine room upstairs")
	var hold := {"id": "module_cargo_hold", "category": "support", "size": {"w": 2, "h": 1}}
	assert_eq(ShipZones.room_zone(hold, 5, 3, b)["cargo"], 0.05, "cargo hold on the bottom row")
	assert_eq(ShipZones.room_zone(hold, 5, 2, b)["cargo"], 0.0, "cargo hold above the bottom row")
	var quarters := {"id": "module_crew_quarters", "category": "living", "size": {"w": 1, "h": 1}}
	assert_eq(ShipZones.room_zone(quarters, 5, 0, b)["ambience"], 1.0, "living room upstairs")
	assert_eq(ShipZones.room_zone(quarters, 5, 3, b)["ambience"], 0.0, "living room downstairs")


func test_zone_bonus_reaches_production() -> void:
	var g := _game()
	g.resources["scrap"] = BigNum.from_float(1e6)
	g.resources["ore"] = BigNum.from_float(1e6)
	var b0 := ShipZones.bounds(g.layout.hull_cells())
	for c in range(b0.position.x + 1, b0.position.x + 3):
		assert_eq(g.build_hull(c, b0.end.y), ShipLayout.OK, "third deck row")
	var b := ShipZones.bounds(g.layout.hull_cells())
	assert_eq(b.size.y, 3, "three rows tall")
	var upper := g.build_module("module_scrap_yard", b.position.x + 1, b.position.y)
	var lower := g.build_module("module_scrap_yard", b.position.x + 1, b.end.y - 1)
	assert_eq(upper["error"], GameState.OK, "upper yard")
	assert_eq(lower["error"], GameState.OK, "lower yard")
	var ru: float = g.room_rate(upper["instance_id"])["rate"].to_float()
	var rl: float = g.room_rate(lower["instance_id"])["rate"].to_float()
	assert_true(absf(rl - ru * 1.05) < 1e-6, "lower floor +5%%: %f vs %f" % [rl, ru])


func test_big_ship_gets_the_large_bridge() -> void:
	var g := _game()
	for c in g.ship_classes:
		if GameState.class_tier(c) == 5:
			g._adopt_class(c)
	assert_true(_find(g, "module_bridge_large") != 0, "3x2 bridge from tier 5")
	assert_eq(_find(g, "module_bridge"), 0, "small bridge replaced")
	assert_eq(g.room_level(_find(g, "module_bridge_large")), 5, "bridge level = tier")
	assert_eq(g.layout.validate(), ShipLayout.OK, "layout valid")


func test_old_save_without_defs_is_left_alone() -> void:
	var g := GameState.new_game({}, {}, {}, {"id": "c", "chapter": 1, "grid_cols": 4, "grid_rows": 2})
	g.ensure_fixed_rooms()
	assert_eq(g.layout.instance_ids().size(), 0, "no fixed room data, nothing placed")
