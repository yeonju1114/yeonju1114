# Role: Unit tests for design v4.0-a ending scenes, ending dex and the abyss lane (ending_endless_design.md)
# Usage: run via tests/run_tests.gd
# Author: YeonJu / Version : 1.0
extends TestBase

const MainScreenScript := preload("res://scripts/ui/main_screen.gd")


func _defs(file: String, key: String) -> Dictionary:
	var out := {}
	for e in JSON.parse_string(FileAccess.get_file_as_string("res://data/" + file))[key]:
		out[e["id"]] = e
	return out


func _game() -> GameState:
	var g := GameState.new_game(_defs("module.json", "modules"), _defs("crew.json", "crew"), _defs("decoration.json", "decorations"),
		{"id": "class_scavenger", "chapter": 6, "grid_cols": 4, "grid_rows": 2})
	g.mission_defs = _defs("mission.json", "missions")
	g.item_defs = _defs("item.json", "items")
	g.part_defs = _defs("ship_part.json", "parts")
	g.escort_defs = _defs("escort.json", "escorts")
	g.set_galaxy(JSON.parse_string(FileAccess.get_file_as_string("res://data/galaxy.json")), _defs("faction.json", "factions"))
	g.apply_start_pack()
	return g


func _reach_ending(g: GameState, kind: String) -> void:
	g.missions.add_story_flag("ch6_clear")
	g.progress["end_" + kind] = 50
	assert_eq(g.choose_ending(kind), GameState.OK, "ending set")


func test_scene_list_and_data_match() -> void:
	assert_eq(EndingRules.scene_ids("merchant"), ["heart", "merchant_1", "merchant_2", "merchant_3"], "heart + 3 cuts")
	var ids := {}
	for sc in JSON.parse_string(FileAccess.get_file_as_string("res://data/ending.json"))["scenes"]:
		ids[str(sc["id"])] = true
	for k in GalaxyRules.END_KINDS:
		for id in EndingRules.scene_ids(str(k)):
			assert_true(ids.has(id), "scene in data: " + str(id))
	assert_true(ids.has("hidden"), "hidden scene")


func test_dex_bits_and_hidden_reward() -> void:
	var g := _game()
	_reach_ending(g, "pioneer")
	assert_true(g.ending_unseen(), "scenes wait")
	assert_true(not g.mark_ending_seen("pioneer"), "one of three")
	assert_true(not g.ending_unseen(), "seen")
	g.mark_ending_seen("merchant")
	assert_true(g.mark_ending_seen("guardian"), "all three: hidden scene")
	assert_eq(g.inventory.owned_decoration(EndingRules.HIDDEN_DECO), 1, "core shard")
	assert_true(not g.mark_ending_seen("guardian"), "only once")
	assert_eq(g.inventory.owned_decoration(EndingRules.HIDDEN_DECO), 1, "still one")


func test_abyss_curve_and_rewards() -> void:
	assert_near(EndingRules.abyss_difficulty(1), 4650.0, 0.01, "floor 1 = act 6 boss")
	assert_near(EndingRules.abyss_difficulty(3), 4650.0 * 1.5625, 0.01, "x1.25 per floor")
	assert_eq(str(EndingRules.abyss_reward(9)["deco"]), "", "no deco on 9")
	assert_eq(str(EndingRules.abyss_reward(10)["deco"]), "deco_abyss_01", "deco on 10")
	var dm := int(EndingRules.abyss_reward(5)["dark_matter"])
	assert_true(dm >= 2 and dm <= 5, "2-5 dark matter")


func test_abyss_opens_after_ending_and_waits_an_hour() -> void:
	var g := _game()
	assert_eq(g.can_abyss(100), GameState.ERR_LATE, "closed before an ending")
	_reach_ending(g, "guardian")
	assert_eq(g.can_abyss(100), GameState.OK, "open")
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var crew: Array = [str(g.crew_roster.ids()[0])]
	var r := g.dispatch_abyss(crew, 100, rng)
	assert_eq(int(r["error"]), GameState.OK, "dispatched")
	assert_eq(g.can_abyss(200), GameState.ERR_LATE, "running")
	assert_eq(g.abyss_wait(100), EndingRules.ABYSS_GAP_SEC, "1 h wait")
	g.missions.set_outcome(0, MissionRules.OUTCOME_SUCCESS)
	var c := g.claim_mission(0, 100 + EndingRules.ABYSS_SEC)
	assert_eq(int(c["abyss"]["floor"]), 1, "floor 1 cleared")
	assert_eq(int(g.progress["abyss_floor"]), 1, "best 1")
	assert_eq(g.abyss_next_floor(), 2, "next 2")
	assert_eq(g.dark_matter(), int(EndingRules.abyss_reward(1)["dark_matter"]), "dark matter")
	assert_eq(int(g.progress["route_coords"]), int(EndingRules.abyss_reward(1)["coords"]), "coords")
	assert_eq(g.can_abyss(100 + 3600), GameState.OK, "again after an hour")


func test_abyss_navigation_shortens_the_wait() -> void:
	var g := _game()
	_reach_ending(g, "merchant")
	g.progress["dm_abyss"] = 1
	var rng := RandomNumberGenerator.new()
	g.dispatch_abyss([str(g.crew_roster.ids()[0])], 100, rng)
	assert_eq(g.abyss_wait(100), EndingRules.ABYSS_GAP_NAV_SEC, "40 min")


func test_abyss_def_comes_back_after_reload() -> void:
	var g := _game()
	_reach_ending(g, "merchant")
	g.dispatch_abyss([str(g.crew_roster.ids()[0])], 100, RandomNumberGenerator.new())
	g.mission_defs.erase("mission_abyss_1")
	g.missions.set_outcome(0, MissionRules.OUTCOME_SUCCESS)
	var c := g.claim_mission(0, 100 + EndingRules.ABYSS_SEC)
	assert_eq(int(c["error"]), GameState.OK, "claimed")
	assert_eq(int(c["abyss"]["floor"]), 1, "def rebuilt")


func test_screen_plays_ending_then_popup() -> void:
	var g := _game()
	var s: Control = MainScreenScript.new()
	s.state = g
	(Engine.get_main_loop() as SceneTree).root.add_child(s)
	s.bind(g)
	_reach_ending(g, "pioneer")
	s._ending_asked = true
	s._check_ending()
	assert_true(s.ending_playing(), "scenes play")
	s._ending.skip()
	assert_true(not s.ending_playing(), "skipped")
	assert_true(g.ending_seen("pioneer"), "marked seen")
	assert_true(s.has_popup(), "ending popup after the scenes")
	s.free()
