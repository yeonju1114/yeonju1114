# Role: Unit tests for GameState (docs/MODULE_SPECS.md section 8)
# Usage: run via tests/run_tests.gd
# Author: YeonJu / Version : 1.0
extends TestBase


func _module_defs() -> Dictionary:
	return {
		"prod": {"id": "prod", "category": "production", "main_resource": "scrap", "main_role": "mining",
			"size": {"w": 2, "h": 1}, "base_per_sec": 1.0, "slots_by_level": [2, 3], "deco_spots": 2,
			"ambience_base": 0, "unlock_chapter": 1, "build_cost": {"scrap": 50}},
		"ore_prod": {"id": "ore_prod", "category": "production", "main_resource": "ore", "main_role": "mining",
			"size": {"w": 1, "h": 1}, "base_per_sec": 2.0, "slots_by_level": [2], "deco_spots": 1,
			"ambience_base": 0, "unlock_chapter": 1, "build_cost": {"scrap": 10, "ore": 5}},
		"living": {"id": "living", "category": "living", "main_resource": null, "main_role": null,
			"size": {"w": 1, "h": 1}, "base_per_sec": 0, "slots_by_level": [0], "deco_spots": 3,
			"ambience_base": 4, "unlock_chapter": 1, "build_cost": {"scrap": 40}},
	}


func _crew_defs() -> Dictionary:
	return {"crew_h": {"id": "crew_h", "race": "human", "grade": 2, "role": "mining"}}


func _deco_defs() -> Dictionary:
	return {"deco_cozy": {"id": "deco_cozy", "style": "cozy", "ambience_points": 3}}


func _ship_class() -> Dictionary:
	return {"id": "class_test", "chapter": 1, "grid_cols": 4, "grid_rows": 2}


func _new_game() -> GameState:
	return GameState.new_game(_module_defs(), _crew_defs(), _deco_defs(), _ship_class())


func _rich_game() -> GameState:
	var g := _new_game()
	g.resources["scrap"] = BigNum.from_float(10000.0)
	g.resources["ore"] = BigNum.from_float(10000.0)
	return g


func _amount(g: GameState, id: String) -> float:
	return g.get_amount(id).to_float()


func test_new_game_start_state() -> void:
	var g := _new_game()
	assert_eq(g.layout.cols, 4, "cols")
	assert_eq(g.layout.rows, 2, "rows")
	assert_eq(g.layout.chapter, 1, "chapter")
	assert_eq(g.layout.instance_ids(), [], "empty grid")
	assert_near(_amount(g, "scrap"), 50.0, 0.0001, "start scrap")
	assert_true(g.get_amount("ore").is_zero(), "unknown resource is 0")


func test_per_sec_empty_and_living_only() -> void:
	var g := _rich_game()
	assert_eq(g.per_sec().size(), 0, "empty")
	g.build_module("living", 0, 0)
	assert_eq(g.per_sec().size(), 0, "living room produces nothing")


func test_per_sec_base_rate() -> void:
	var g := _rich_game()
	g.build_module("prod", 0, 0)
	g.build_module("ore_prod", 2, 0)
	var rates := g.per_sec()
	assert_near(rates["scrap"].to_float(), 1.0, 0.0001, "scrap")
	assert_near(rates["ore"].to_float(), 2.0, 0.0001, "ore")


func test_per_sec_with_crew_style_and_ambience() -> void:
	var g := _rich_game()
	var prod: int = g.build_module("prod", 0, 0)["instance_id"]
	g.build_module("living", 2, 0)
	g.layout.assign_crew("crew_h", prod)
	g.layout.place_decoration(prod, 0, "deco_cozy")
	# crew 0.10*1.5=0.15, style 1 match=0.03, ship ambience 3+4=7 -> 0.035
	var expected := 1.0 * 1.15 * 1.03 * 1.0 * 1.035
	assert_near(g.per_sec()["scrap"].to_float(), expected, 0.0001, "multiplier")


func test_per_sec_ignores_unknown_crew_and_deco() -> void:
	var g := _rich_game()
	var prod: int = g.build_module("prod", 0, 0)["instance_id"]
	g.layout.assign_crew("crew_missing", prod)
	g.layout.place_decoration(prod, 0, "deco_missing")
	assert_near(g.per_sec()["scrap"].to_float(), 1.0, 0.0001, "unknown ids skipped")


func test_tick_adds_rate_times_dt() -> void:
	var g := _rich_game()
	g.build_module("ore_prod", 0, 0)
	var before := _amount(g, "ore")
	g.tick(1.5)
	assert_near(_amount(g, "ore") - before, 3.0, 0.0001, "2/s * 1.5s")


func test_build_module_charges_cost() -> void:
	var g := _new_game()
	var r := g.build_module("prod", 0, 0)
	assert_eq(r["error"], GameState.OK, "error")
	assert_true(r["instance_id"] > 0, "instance id")
	assert_true(g.get_amount("scrap").is_zero(), "50 - 50 = 0")


func test_build_module_not_enough_resources() -> void:
	var g := _new_game()
	var r := g.build_module("ore_prod", 0, 0)
	assert_eq(r["error"], GameState.ERR_COST, "ore missing")
	assert_eq(g.layout.instance_ids(), [], "nothing placed")
	assert_near(_amount(g, "scrap"), 50.0, 0.0001, "scrap untouched")


func test_build_module_placement_error_is_free() -> void:
	var g := _new_game()
	assert_eq(g.build_module("prod", 3, 0)["error"], ShipLayout.ERR_OUT_OF_GRID, "out of grid")
	assert_eq(g.build_module("nope", 0, 0)["error"], ShipLayout.ERR_NO_MODULE, "unknown module id")
	assert_near(_amount(g, "scrap"), 50.0, 0.0001, "no charge")


func test_level_up_cost_curve() -> void:
	var g := _rich_game()
	var id: int = g.build_module("prod", 0, 0)["instance_id"]
	assert_near(g.level_up_cost(id)["scrap"].to_float(), 55.0, 0.0001, "level 1 -> 50*1.1")
	g.layout.set_module_level(id, 2)
	assert_near(g.level_up_cost(id)["scrap"].to_float(), 60.5, 0.0001, "level 2 -> 50*1.1^2")
	assert_eq(g.level_up_cost(999).size(), 0, "unknown instance")


func test_level_up_charges_and_increments() -> void:
	var g := _rich_game()
	var id: int = g.build_module("prod", 0, 0)["instance_id"]
	var before := _amount(g, "scrap")
	assert_eq(g.level_up(id), GameState.OK, "ok")
	assert_eq(int(g.layout.get_module(id)["level"]), 2, "level")
	assert_near(before - _amount(g, "scrap"), 55.0, 0.0001, "charged")
	assert_eq(g.level_up(999), ShipLayout.ERR_NO_MODULE, "unknown instance")


func test_level_up_not_enough_resources() -> void:
	var g := _new_game()
	var id: int = g.build_module("prod", 0, 0)["instance_id"]
	assert_eq(g.level_up(id), GameState.ERR_COST, "scrap 0")
	assert_eq(int(g.layout.get_module(id)["level"]), 1, "level unchanged")


func test_apply_offline() -> void:
	var g := _rich_game()
	g.build_module("ore_prod", 0, 0)
	var before := _amount(g, "ore")
	var gained := g.apply_offline(1000, 1100)
	assert_near(gained["ore"].to_float(), 100.0, 0.0001, "2/s * 100s * 0.5")
	assert_near(_amount(g, "ore") - before, 100.0, 0.0001, "added")
	assert_true(g.apply_offline(1100, 1000)["ore"].is_zero(), "clock rollback")


func test_save_roundtrip() -> void:
	var g := _rich_game()
	var prod: int = g.build_module("prod", 0, 0)["instance_id"]
	g.crew_roster.add("crew_h")
	g.crew_roster.set_progress("crew_h", 5, 40)
	g.inventory.add_decoration("deco_cozy", 2)
	g.inventory.add_currency("route_coin", 3)
	g.missions.add_story_flag("ch1_clear")
	g.layout.assign_crew("crew_h", prod)
	g.layout.place_decoration(prod, 0, "deco_cozy")
	var r := SaveGame.decode(SaveGame.encode(g.to_save(), 500), _module_defs())
	assert_eq(r["error"], SaveGame.OK, "decode")
	var loaded := GameState.from_save(r["state"], _module_defs(), _crew_defs(), _deco_defs())
	assert_near(_amount(loaded, "scrap"), _amount(g, "scrap"), 0.0001, "scrap")
	assert_near(loaded.per_sec()["scrap"].to_float(), g.per_sec()["scrap"].to_float(), 0.0001, "rate")
	assert_eq(loaded.crew_roster.level("crew_h"), 5, "crew level")
	assert_eq(loaded.inventory.owned_decoration("deco_cozy"), 2, "owned decorations")
	assert_eq(loaded.inventory.currency("route_coin"), 3, "coins")
	assert_true(loaded.missions.has_story_flag("ch1_clear"), "story flag")


func test_ambience_bonus_matches_rooms() -> void:
	var g := _rich_game()
	assert_near(g.ambience_bonus(), 0.0, 0.000001, "empty")
	var id: int = g.build_module("living", 0, 0)["instance_id"]
	assert_near(g.ambience_bonus(), 0.02, 0.000001, "ambience_base 4 * 0.005")
	g.layout.place_decoration(id, 0, "deco_cozy")
	assert_near(g.ambience_bonus(), 0.035, 0.000001, "(4 + 3) * 0.005")


func test_new_game_owns_nothing() -> void:
	var g := _new_game()
	assert_eq(g.crew_roster.size(), 0, "no crew")
	assert_eq(g.inventory.decoration_ids(), [], "no decorations")
	assert_eq(g.missions.active.size(), 0, "no missions")


func test_crew_level_from_roster_raises_production() -> void:
	var g := _rich_game()
	var prod: int = g.build_module("prod", 0, 0)["instance_id"]
	g.crew_roster.add("crew_h")
	g.layout.assign_crew("crew_h", prod)
	# grade 2 (0.10) * role match 1.5 * (1 + 0.02 * (level - 1))
	assert_near(g.per_sec()["scrap"].to_float(), 1.0 * (1.0 + 0.15), 0.0001, "level 1")
	g.crew_roster.set_progress("crew_h", 11, 0)
	assert_near(g.per_sec()["scrap"].to_float(), 1.0 * (1.0 + 0.15 * 1.2), 0.0001, "level 11")


func test_from_save_completes_v1_state() -> void:
	var g := _rich_game()
	var prod: int = g.build_module("prod", 0, 0)["instance_id"]
	g.layout.assign_crew("crew_h", prod)
	var loaded := GameState.from_save({"resources": g.resources, "layout": g.layout}, _module_defs(),
		_crew_defs(), _deco_defs())
	assert_true(loaded.crew_roster.has("crew_h"), "placed crew owned")
