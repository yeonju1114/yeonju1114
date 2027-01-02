# Role: Unit tests for GameState beta actions: crew placement, decorations, summon, expeditions, ship upgrade (docs/MODULE_SPECS.md sections 8, 11-13)
# Usage: run via tests/run_tests.gd
# Author: YeonJu / Version : 1.0
extends TestBase


func _module_defs() -> Dictionary:
	return {
		"prod": {"id": "prod", "category": "production", "main_resource": "scrap", "main_role": "mining",
			"size": {"w": 2, "h": 1}, "base_per_sec": 1.0, "slots_by_level": [2, 3], "deco_spots": 2,
			"ambience_base": 0, "unlock_chapter": 1, "build_cost": {"scrap": 50}},
		"coin": {"id": "coin", "category": "production", "main_resource": "route_coin", "main_role": "trade",
			"size": {"w": 1, "h": 1}, "base_per_sec": 0.5, "slots_by_level": [2], "deco_spots": 0,
			"ambience_base": 0, "unlock_chapter": 1, "build_cost": {"scrap": 10}},
		"living": {"id": "living", "category": "living", "main_resource": null, "main_role": null,
			"size": {"w": 1, "h": 1}, "base_per_sec": 0, "slots_by_level": [0], "deco_spots": 3,
			"ambience_base": 4, "unlock_chapter": 1, "build_cost": {"scrap": 40}},
	}


func _crew_defs() -> Dictionary:
	return {
		"crew_human_001": {"id": "crew_human_001", "race": "human", "grade": 1, "role": "mining"},
		"crew_a": {"id": "crew_a", "race": "demon", "grade": 2, "role": "combat"},
		"crew_b": {"id": "crew_b", "race": "android", "grade": 3, "role": "explore"},
	}


func _deco_defs() -> Dictionary:
	return {
		"deco_plant_01": {"id": "deco_plant_01", "style": "organic", "ambience_points": 2, "grade": 1, "source": "shop"},
		"deco_lamp_01": {"id": "deco_lamp_01", "style": "neon", "ambience_points": 3, "grade": 2, "source": "shop"},
		"deco_relic_01": {"id": "deco_relic_01", "style": "void", "ambience_points": 5, "grade": 4, "source": "mission"},
	}


func _mission_defs() -> Dictionary:
	return {
		"m_easy": {"id": "m_easy", "chapter": 1, "type": "explore", "difficulty": 10, "duration_sec": 60,
			"use_battle_view": false, "rewards": {"scrap": 100, "route_coin": 3}},
		"m_boss": {"id": "m_boss", "chapter": 1, "type": "boss", "difficulty": 60, "duration_sec": 180,
			"use_battle_view": true, "rewards": {"ore": 200, "signal_coin": 5, "story_flag": "ch1_clear"}},
		"m_ch2": {"id": "m_ch2", "chapter": 2, "type": "ruins", "difficulty": 100, "duration_sec": 300,
			"use_battle_view": false, "rewards": {"ore": 500}},
	}


func _classes() -> Array:
	return [{"id": "c1", "chapter": 1, "grid_cols": 4, "grid_rows": 2},
		{"id": "c2", "chapter": 2, "grid_cols": 5, "grid_rows": 3},
		{"id": "c3", "chapter": 3, "grid_cols": 6, "grid_rows": 3}]


func _game() -> GameState:
	var g := GameState.new_game(_module_defs(), _crew_defs(), _deco_defs(), _classes()[0])
	g.mission_defs = _mission_defs()
	g.ship_classes = _classes()
	g.resources["scrap"] = BigNum.from_float(10000.0)
	g.resources["ore"] = BigNum.from_float(10000.0)
	return g


# Fixed-seed RNG so rolls are repeatable.
func _rng(seed_value: int = 7) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	return r


func test_start_pack() -> void:
	var g := _game()
	g.apply_start_pack()
	assert_true(g.crew_roster.has("crew_human_001"), "start crew")
	assert_eq(g.inventory.owned_decoration("deco_plant_01"), 1, "start decoration")
	assert_eq(g.coin("route_coin"), 20, "start coins")


func test_assign_and_move_crew() -> void:
	var g := _game()
	g.crew_roster.add("crew_a")
	var r1: int = g.build_module("prod", 0, 0)["instance_id"]
	var r2: int = g.build_module("prod", 2, 0)["instance_id"]
	assert_eq(g.assign_crew("crew_x", r1), GameState.ERR_NOT_OWNED, "not owned")
	assert_eq(g.crew_status("crew_a"), "idle", "idle")
	assert_eq(g.assign_crew("crew_a", r1), GameState.OK, "assign")
	assert_eq(g.crew_status("crew_a"), "room", "room")
	assert_eq(g.assign_crew("crew_a", r2), GameState.OK, "move")
	assert_eq(g.layout.crew_location("crew_a"), r2, "moved")
	assert_eq(g.assign_crew("crew_a", 999), ShipLayout.ERR_NO_MODULE, "bad room keeps old place")
	assert_eq(g.layout.crew_location("crew_a"), r2, "still in r2")
	assert_eq(g.unassign_crew("crew_a"), GameState.OK, "unassign")
	assert_eq(g.crew_status("crew_a"), "idle", "idle again")


func test_assign_respects_slots() -> void:
	var g := _game()
	var r: int = g.build_module("prod", 0, 0)["instance_id"]
	for id in ["crew_human_001", "crew_a", "crew_b"]:
		g.crew_roster.add(id)
	assert_eq(g.assign_crew("crew_human_001", r), GameState.OK, "1")
	assert_eq(g.assign_crew("crew_a", r), GameState.OK, "2")
	assert_eq(g.assign_crew("crew_b", r), ShipLayout.ERR_SLOTS_FULL, "level 1 has 2 slots")
	assert_eq(g.crew_status("crew_b"), "idle", "not placed")


func test_work_exp_per_minute() -> void:
	var g := _game()
	g.crew_roster.add("crew_a")
	g.assign_crew("crew_a", g.build_module("prod", 0, 0)["instance_id"])
	g.tick(59.0)
	assert_eq(g.crew_roster.get_exp("crew_a"), 0, "not yet")
	g.tick(1.0)
	assert_eq(g.crew_roster.get_exp("crew_a"), 1, "1 exp after 60 s")


func test_room_coins_move_to_inventory() -> void:
	var g := _game()
	g.build_module("coin", 0, 0)
	g.tick(3.0)  # 0.5/s -> 1.5 coins
	assert_eq(g.coin("route_coin"), 1, "whole coin moved")
	assert_near(g.get_amount("route_coin").to_float(), 0.5, 0.0001, "fraction kept")


func test_buy_and_place_decorations() -> void:
	var g := _game()
	var room: int = g.build_module("living", 0, 0)["instance_id"]
	var before := g.get_amount("scrap").to_float()
	assert_eq(g.buy_decoration("deco_lamp_01"), GameState.OK, "buy")
	assert_near(before - g.get_amount("scrap").to_float(), 80.0, 0.0001, "grade 2 price")
	assert_eq(g.buy_decoration("deco_relic_01"), GameState.ERR_NOT_FOR_SALE, "mission reward not sold")
	assert_eq(g.place_decoration(room, 0, "deco_lamp_01"), GameState.OK, "place")
	assert_eq(g.place_decoration(room, 1, "deco_lamp_01"), GameState.ERR_NOT_OWNED, "only one owned")
	assert_eq(g.place_decoration(room, 5, "deco_lamp_01"), ShipLayout.ERR_BAD_SPOT, "bad spot")
	assert_eq(g.room_spots(room), ["deco_lamp_01", "", ""], "spots")
	g.inventory.add_decoration("deco_plant_01")
	assert_eq(g.place_decoration(room, 0, "deco_plant_01"), GameState.OK, "swap")
	assert_eq(g.inventory.available_decoration(g.layout, "deco_lamp_01"), 1, "swapped lamp is back")
	assert_eq(g.remove_decoration(room, 0), "deco_plant_01", "remove")
	assert_eq(g.room_spots(room), ["", "", ""], "empty")


func test_buy_decoration_cost() -> void:
	var g := _game()
	g.resources["scrap"] = BigNum.from_float(10.0)
	assert_eq(g.buy_decoration("deco_plant_01"), GameState.ERR_COST, "30 needed")
	assert_eq(g.inventory.owned_decoration("deco_plant_01"), 0, "nothing bought")


func test_demolish_returns_decorations_and_crew() -> void:
	var g := _game()
	var room: int = g.build_module("prod", 0, 0)["instance_id"]
	g.crew_roster.add("crew_a")
	g.inventory.add_decoration("deco_plant_01")
	g.assign_crew("crew_a", room)
	g.place_decoration(room, 0, "deco_plant_01")
	assert_eq(g.demolish(room), GameState.OK, "demolish")
	assert_eq(g.layout.instance_ids(), [], "gone")
	assert_eq(g.crew_status("crew_a"), "idle", "crew idle")
	assert_eq(g.inventory.available_decoration(g.layout, "deco_plant_01"), 1, "decoration back")
	assert_eq(g.demolish(room), ShipLayout.ERR_NO_MODULE, "twice")


func test_summon_spends_coins_and_adds_crew() -> void:
	var g := _game()
	assert_eq(g.summon(Summon.NORMAL, _rng())["error"], GameState.ERR_COST, "no coins")
	g.inventory.add_currency("route_coin", 30)
	var r := g.summon(Summon.NORMAL, _rng())
	assert_eq(r["error"], GameState.OK, "ok")
	assert_eq(g.coin("route_coin"), 20, "10 spent")
	assert_true(g.crew_roster.has(r["crew_id"]), "crew owned")
	assert_eq(int(g.progress["summons"]), 1, "counted")


func test_summon_duplicate_gives_shards() -> void:
	var g := _game()
	g.crew_defs = {"only": {"id": "only", "grade": 2, "race": "human", "role": "mining"}}
	g.inventory.add_currency("route_coin", 20)
	assert_true(not g.summon(Summon.NORMAL, _rng(1))["duplicate"], "first is new")
	var r := g.summon(Summon.NORMAL, _rng(2))
	assert_true(r["duplicate"], "second is a duplicate")
	assert_eq(r["shards"], 2, "grade 2 shards")
	assert_eq(g.coin(Summon.SHARD_ID), 2, "shards stored")


func test_advanced_summon_pity() -> void:
	var g := _game()
	g.crew_defs = {"low": {"id": "low", "grade": 2}, "hero": {"id": "hero", "grade": 4}}
	g.inventory.add_currency("signal_coin", 5)
	g.progress["summon_since_hero"] = Summon.PITY_HERO - 1
	var r := g.summon(Summon.ADVANCED, _rng())
	assert_eq(r["grade"], 4, "pity gives hero")
	assert_eq(int(g.progress["summon_since_hero"]), 0, "reset")


func test_refresh_missions_fills_queue_over_time() -> void:
	var g := _game()
	var rng := _rng()
	assert_eq(g.refresh_missions(1000, rng), 1, "first mission at once")
	assert_eq(g.missions.queue, ["m_easy"], "easiest first")
	assert_eq(g.refresh_missions(1000 + MissionRules.SPAWN_SEC - 1, rng), 0, "not yet")
	assert_eq(g.refresh_missions(1000 + MissionRules.SPAWN_SEC * 10, rng), 2, "offline catch-up stops at max")
	assert_eq(g.missions.queue.size(), MissionRules.QUEUE_MAX, "full")
	for id in g.missions.queue:
		assert_true(id != "m_ch2", "chapter 2 locked")


func test_dispatch_and_claim() -> void:
	var g := _game()
	g.crew_roster.add("crew_b")
	var room: int = g.build_module("prod", 0, 0)["instance_id"]
	g.assign_crew("crew_b", room)
	g.missions.add_to_queue("m_easy")
	assert_eq(g.dispatch(0, [], 1000, _rng())["error"], GameState.ERR_PARTY_SIZE, "empty party")
	assert_eq(g.dispatch(0, ["nobody"], 1000, _rng())["error"], GameState.ERR_NOT_OWNED, "not owned")
	assert_eq(g.dispatch(3, ["crew_b"], 1000, _rng())["error"], GameState.ERR_BAD_INDEX, "bad index")
	var p := g.mission_preview(0, ["crew_b"])
	assert_near(p["power"], 60.0, 0.0001, "grade 3 explorer on explore")
	assert_near(p["chance"], 0.95, 0.0001, "capped")
	var d := g.dispatch(0, ["crew_b"], 1000, _rng())
	assert_eq(d["error"], GameState.OK, "dispatch")
	assert_eq(d["end_unix"], 1060, "60 s")
	assert_eq(g.missions.queue.size(), 0, "left the queue")
	assert_eq(g.crew_status("crew_b"), "mission", "away")
	assert_eq(g.layout.room_crew(room), [], "left the room")
	assert_eq(g.assign_crew("crew_b", room), GameState.ERR_ON_MISSION, "cannot work while away")
	assert_eq(g.claim_mission(0, 1059)["error"], GameState.ERR_NOT_READY, "not back")
	assert_eq(g.ready_missions(1060), [0], "ready")
	var before := g.get_amount("scrap").to_float()
	var r := g.claim_mission(0, 1060)
	assert_eq(r["error"], GameState.OK, "claim")
	assert_true(["great", "success", "fail"].has(r["outcome"]), "outcome")
	assert_true(g.get_amount("scrap").to_float() > before, "scrap reward")
	assert_eq(g.crew_status("crew_b"), "idle", "home")
	assert_true(g.crew_roster.get_exp("crew_b") > 0 or g.crew_roster.level("crew_b") > 1, "exp")
	assert_eq(g.missions.active.size(), 0, "done")


func test_claim_boss_sets_story_flag_on_success() -> void:
	var g := _game()
	g.crew_roster.add("crew_a")
	g.missions.add_to_queue("m_boss")
	g.dispatch(0, ["crew_a"], 0, _rng())
	g.missions.set_outcome(0, "success")
	var r := g.claim_mission(0, 1000)
	assert_eq(r["outcome"], "success", "forced success")
	assert_true(r["battle"], "battle view")
	assert_true(g.missions.has_story_flag("ch1_clear"), "flag")
	assert_eq(g.coin("signal_coin"), 5, "signal coins")
	assert_eq(g.missions.clear_count("m_boss"), 1, "clear recorded")


func test_claim_fail_gives_little_and_no_flag() -> void:
	var g := _game()
	g.crew_roster.add("crew_a")
	g.missions.add_to_queue("m_boss")
	g.dispatch(0, ["crew_a"], 0, _rng())
	g.missions.set_outcome(0, "fail")
	g.claim_mission(0, 1000)
	assert_true(not g.missions.has_story_flag("ch1_clear"), "no flag")
	assert_eq(g.missions.clear_count("m_boss"), 0, "not cleared")
	assert_eq(g.coin("signal_coin"), 1, "20% of 5")


func test_dispatch_party_limit_and_busy() -> void:
	var g := _game()
	for id in ["crew_human_001", "crew_a", "crew_b"]:
		g.crew_roster.add(id)
	g.missions.add_to_queue("m_easy")
	g.missions.add_to_queue("m_boss")
	assert_eq(g.dispatch(0, ["crew_a", "crew_a"], 0, _rng())["error"], GameState.ERR_NOT_OWNED, "listed twice")
	assert_eq(g.dispatch(0, ["a", "b", "c", "d", "e"], 0, _rng())["error"], GameState.ERR_PARTY_SIZE, "over 4")
	assert_eq(g.dispatch(0, ["crew_a"], 0, _rng())["error"], GameState.OK, "first")
	assert_eq(g.dispatch(0, ["crew_a"], 0, _rng())["error"], GameState.ERR_ON_MISSION, "busy")


func test_ship_upgrade() -> void:
	var g := _game()
	assert_eq(g.ship_upgrade_info()["error"], GameState.ERR_LOCKED_STORY, "boss first")
	g.missions.add_story_flag("ch1_clear")
	g.resources["scrap"] = BigNum.from_float(100.0)
	assert_eq(g.ship_upgrade_info()["error"], GameState.ERR_COST, "cost")
	g.resources["scrap"] = BigNum.from_float(10000.0)
	g.build_module("prod", 0, 0)
	assert_eq(g.upgrade_ship(), GameState.OK, "upgrade")
	assert_eq([g.layout.cols, g.layout.rows, g.layout.chapter], [5, 3, 2], "bigger ship")
	assert_near(g.get_amount("scrap").to_float(), 10000.0 - 50.0 - 500.0, 0.0001, "charged")
	assert_eq(g.layout.instance_ids().size(), 1, "room kept")
	g.missions.add_story_flag("ch2_clear")
	assert_eq(g.upgrade_ship(), GameState.ERR_COST, "act 3 ship costs more")
	g.layout.resize_grid(g.layout.cols, g.layout.rows, GameState.BETA_MAX_CHAPTER)
	assert_eq(g.ship_upgrade_info()["error"], GameState.ERR_MAX_CHAPTER, "the build ends at chapter 6")


func test_save_roundtrip_keeps_progress() -> void:
	var g := _game()
	g.progress["summon_since_hero"] = 3
	g.progress["next_mission_unix"] = 4321
	var r := SaveGame.decode(SaveGame.encode(g.to_save(), 100), _module_defs())
	assert_eq(r["error"], SaveGame.OK, "decode")
	var loaded := GameState.from_save(r["state"], _module_defs(), _crew_defs(), _deco_defs())
	assert_eq(int(loaded.progress["summon_since_hero"]), 3, "pity")
	assert_eq(int(loaded.progress["next_mission_unix"]), 4321, "next mission")


# ---------------------------------------------------------------- hull building (design.md 3-5)

func _framed_game() -> GameState:
	var ship := {"id": "c1", "chapter": 1, "grid_cols": 6, "grid_rows": 3, "hull_cost": {"scrap": 40},
		"start_hull": {"cols": 4, "rows": 2}}
	var g := GameState.new_game(_module_defs(), _crew_defs(), _deco_defs(), ship)
	g.ship_classes = [ship, {"id": "c2", "chapter": 2, "grid_cols": 8, "grid_rows": 3, "hull_cost": {"scrap": 200, "ore": 80}}]
	return g


func test_new_game_start_hull() -> void:
	var g := _framed_game()
	assert_eq([g.layout.cols, g.layout.rows], [6, 3], "frame 6x3")
	assert_eq(g.layout.hull_count(), 8, "start hull 4x2")


func test_build_hull_spends_scrap() -> void:
	var g := _framed_game()
	g.resources["scrap"] = BigNum.from_float(100.0)
	assert_eq(g.hull_cost()["scrap"].to_float(), 40.0, "class hull cost")
	assert_eq(g.build_hull(5, 0), ShipLayout.ERR_NOT_ADJACENT, "gap first, free")
	assert_near(g.get_amount("scrap").to_float(), 100.0, 0.001, "nothing spent on error")
	assert_eq(g.build_hull(4, 0), GameState.OK, "built")
	assert_near(g.get_amount("scrap").to_float(), 60.0, 0.001, "40 spent")
	assert_eq(g.build_hull(4, 1), GameState.OK, "second")
	assert_eq(g.build_hull(5, 0), GameState.ERR_COST, "20 left < 40")
	assert_eq(g.layout.hull_count(), 10, "10 cells")


func test_fit_frame_grows_old_grid() -> void:
	var g := GameState.new_game(_module_defs(), _crew_defs(), _deco_defs(), {"chapter": 1, "grid_cols": 4, "grid_rows": 2})
	g.ship_classes = [{"chapter": 1, "grid_cols": 6, "grid_rows": 3, "hull_cost": {"scrap": 40}}]
	g.fit_frame()
	assert_eq([g.layout.cols, g.layout.rows], [6, 3], "grown to class frame")
	assert_eq(g.layout.hull_count(), 8, "old grid stays hull")


func test_hull_cost_without_data() -> void:
	var g := _framed_game()
	g.ship_classes = []
	assert_true(g.hull_cost().is_empty(), "no class data")
	assert_eq(g.build_hull(4, 0), GameState.ERR_NO_DATA, "no data error")
