# Role: Unit tests for galaxy design v3.8 phase 1: systems and lanes, travel, per-system mission board, reputation
# Usage: run via tests/run_tests.gd
# Author: YeonJu / Version : 1.0
extends TestBase


func _defs(file: String, key: String) -> Dictionary:
	var out := {}
	for e in JSON.parse_string(FileAccess.get_file_as_string("res://data/" + file))[key]:
		out[e["id"]] = e
	return out


func _game() -> GameState:
	var g := GameState.new_game(_defs("module.json", "modules"), _defs("crew.json", "crew"), _defs("decoration.json", "decorations"),
		{"id": "class_scavenger", "chapter": 1, "grid_cols": 4, "grid_rows": 2})
	g.mission_defs = _defs("mission.json", "missions")
	g.item_defs = _defs("item.json", "items")
	g.faction_defs = _defs("faction.json", "factions")
	g.galaxy = GalaxyRules.build(JSON.parse_string(FileAccess.get_file_as_string("res://data/galaxy.json")))
	g.apply_start_pack()
	return g


func test_galaxy_data_builds() -> void:
	var g := _game()
	assert_eq(g.galaxy["order"].size(), 12, "12 systems in acts 1-2")
	assert_eq(GalaxyRules.systems_in(g.galaxy, "sector_1").size(), 5, "act 1 has 5 systems")
	assert_eq(g.current_system(), "sys_dock", "start at the scrap dock")
	assert_true(g.sector_open("sector_1") and not g.sector_open("sector_2"), "act 2 opens after the act 1 boss")


func test_board_only_shows_the_current_system() -> void:
	var g := _game()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	g.refresh_missions(10000, rng)
	assert_true(g.missions.queue.size() > 0, "board filled")
	for id in g.missions.queue:
		assert_eq(str(g.mission_defs[id]["system"]), "sys_dock", "%s is a dock mission" % id)


func test_travel_along_lanes_costs_fuel_and_time() -> void:
	var g := _game()
	assert_eq(g.can_travel("sys_beacon"), GameState.ERR_TRAVEL, "no lane from the dock to the beacon")
	assert_eq(g.can_travel("sys_drift"), GameState.ERR_COST, "no fuel yet")
	g.resources["fuel"] = BigNum.from_float(20.0)
	g.missions.add_to_queue("mission_ch1_salvage")
	assert_eq(g.travel("sys_drift", 1000), GameState.OK, "set off")
	assert_eq(g.missions.queue.size(), 0, "the dock board stays behind")
	assert_eq(g.get_amount("fuel").to_float(), 20.0 - GalaxyRules.TRAVEL_FUEL, "fuel spent")
	assert_true(g.traveling(), "on the lane")
	assert_eq(g.can_travel("sys_market"), GameState.ERR_TRAVEL, "one trip at a time")
	var rng := RandomNumberGenerator.new()
	g.refresh_missions(1000, rng)
	assert_eq(g.missions.queue.size(), 0, "no board while travelling")
	assert_eq(g.update_travel(1000 + GalaxyRules.TRAVEL_SEC - 1), "", "not there yet")
	assert_eq(g.update_travel(1000 + GalaxyRules.TRAVEL_SEC), "sys_drift", "arrived")
	assert_eq(g.current_system(), "sys_drift", "moved")
	g.refresh_missions(1000 + GalaxyRules.TRAVEL_SEC, rng)
	assert_eq(g.missions.queue.size(), 2, "two missions show on arrival")
	for id in g.missions.queue:
		assert_eq(str(g.mission_defs[id]["system"]), "sys_drift", "drift missions")


func test_gate_to_act_2_needs_the_act_1_boss() -> void:
	var g := _game()
	g.progress["system_at"] = (g.galaxy["order"] as Array).find("sys_kennel") + 1
	g.resources["fuel"] = BigNum.from_float(50.0)
	assert_eq(g.can_travel("sys_anvil"), GameState.ERR_TRAVEL, "act 2 locked")
	g.missions.add_story_flag("ch1_clear")
	assert_eq(g.can_travel("sys_anvil"), GameState.OK, "gate open")


func test_reputation_starts_from_faction_data_and_clamps() -> void:
	var g := _game()
	assert_eq(g.rep("union"), 10, "union start")
	assert_eq(g.rep("pirate"), -60, "pirates hostile")
	assert_eq(GalaxyRules.rep_tier(g.rep("pirate")), "hostile", "tier")
	g.add_rep("pirate", -80)
	assert_eq(g.rep("pirate"), GalaxyRules.REP_MIN, "clamped")
	g.add_rep("union", 25)
	assert_eq(g.rep("union"), 35, "friendly now")
	assert_true(GalaxyRules.is_friendly(g.rep("union")), "friendly tier")
	var saved := SaveGame._progress_out(g.progress)
	assert_true(int(saved["rep_union"]) >= 0 and int(saved["rep_pirate"]) >= 0, "saved as whole numbers >= 0")


func test_claim_gives_rep_and_friend_bonus() -> void:
	var g := _game()
	g.add_rep("union", 25)
	var rng := RandomNumberGenerator.new()
	g.missions.add_to_queue("mission_ch1_engine")
	var r := g.dispatch(0, ["crew_human_001"], 100, rng)
	assert_eq(r["error"], GameState.OK, "dispatched")
	g.missions.set_outcome(0, MissionRules.OUTCOME_SUCCESS)
	var c := g.claim_mission(0, 100000)
	assert_eq(c["rep"], {"union": 6}, "request raises giver rep")
	assert_eq(g.rep("union"), 41, "rep added")
	assert_eq(float(c["rewards"]["resources"]["scrap"]), 180.0 * 1.1, "friendly giver pays +10%")


func test_voyage_roles_move_reputation() -> void:
	assert_eq(GalaxyRules.voyage_rep("trade", "success"), {"union": 1}, "trading helps the union")
	assert_eq(GalaxyRules.voyage_rep("trade", "robbed"), {}, "robbed trade changes nothing")
	assert_eq(GalaxyRules.voyage_rep("raid", "fail"), {"union": -2, "authority": -1}, "raids anger the union")
