# Role: Unit tests for HintModel
# Usage: run via tests/run_tests.gd
# Author: YeonJu / Version : 1.0
extends TestBase


func _game() -> GameState:
	var defs := {"prod": {"id": "prod", "category": "production", "main_resource": "scrap", "main_role": "mining",
		"size": {"w": 1, "h": 1}, "base_per_sec": 1.0, "slots_by_level": [2], "deco_spots": 1,
		"ambience_base": 0, "unlock_chapter": 1, "build_cost": {"scrap": 10}}}
	var g := GameState.new_game(defs, {"c1": {"grade": 1, "role": "mining"}}, {}, {"chapter": 1, "grid_cols": 4,
		"grid_rows": 2})
	g.ship_classes = [{"chapter": 1, "grid_cols": 4, "grid_rows": 2}, {"chapter": 2, "grid_cols": 5, "grid_rows": 3}]
	return g


func test_hint_order() -> void:
	var g := _game()
	assert_eq(HintModel.hint_key(g, 0), "hint.build_first", "no rooms")
	var room: int = g.build_module("prod", 0, 0)["instance_id"]
	g.crew_roster.add("c1")
	assert_eq(HintModel.hint_key(g, 0), "hint.assign_crew", "idle crew")
	g.missions.add_to_queue("m")
	assert_eq(HintModel.hint_key(g, 0), "hint.send_mission", "mission waiting")
	g.assign_crew("c1", room)
	assert_eq(HintModel.hint_key(g, 0), "hint.boss", "boss next")
	g.inventory.add_currency("route_coin", 10)
	assert_eq(HintModel.hint_key(g, 0), "hint.summon", "can summon")


func test_hint_build_hull_when_hull_is_full() -> void:
	var defs := {"prod": {"id": "prod", "category": "production", "main_resource": "scrap", "main_role": "mining",
		"size": {"w": 1, "h": 1}, "base_per_sec": 1.0, "slots_by_level": [2], "deco_spots": 1,
		"ambience_base": 0, "unlock_chapter": 1, "build_cost": {"scrap": 1}}}
	var ship := {"chapter": 1, "grid_cols": 3, "grid_rows": 1, "hull_cost": {"scrap": 40}, "start_hull": {"cols": 1, "rows": 1}}
	var g := GameState.new_game(defs, {}, {}, ship)
	g.ship_classes = [ship]
	g.build_module("prod", 0, 0)
	g.resources["scrap"] = BigNum.from_float(100.0)
	assert_eq(HintModel.hint_key(g, 0), "hint.build_hull", "hull full, frame buildable, affordable")
	g.resources["scrap"] = BigNum.from_float(10.0)
	assert_true(HintModel.hint_key(g, 0) != "hint.build_hull", "not affordable -> other hint")
