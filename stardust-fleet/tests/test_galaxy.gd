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
	assert_eq(g.galaxy["order"].size(), 35, "35 systems in acts 1-6")
	assert_eq([GalaxyRules.systems_in(g.galaxy, "sector_3").size(), GalaxyRules.systems_in(g.galaxy, "sector_6").size()], [6, 5],
		"acts 3-6 are filled in")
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


func _game_p2() -> GameState:
	var g := _game()
	g.set_galaxy(JSON.parse_string(FileAccess.get_file_as_string("res://data/galaxy.json")), _defs("faction.json", "factions"))
	return g


func test_nodes_and_contest_missions_built() -> void:
	var g := _game_p2()
	assert_true(g.galaxy["nodes"].size() >= 12, "every system has a node")
	assert_eq(g.nodes_at("sys_anvil").size(), 3, "red anvil: ore, gas, debris")
	assert_true(g.mission_defs.has("mission_contest_dock_station"), "contest mission registered")
	var rng := RandomNumberGenerator.new()
	g.refresh_missions(10000, rng)
	for id in g.missions.queue:
		assert_true(not g.mission_defs[id].get("contest", false), "contests never join the board")
	assert_near(GalaxyRules.node_difficulty(2, 2, "raven"), 20.0 * 2.0 * 2.7, 0.001, "act 2 level 2 held node (power curve)")
	assert_eq(GalaxyRules.node_difficulty(1, 1, "none"), 12.0, "free node is easier")


func test_contest_takes_the_node_and_stash_fills() -> void:
	var g := _game_p2()
	var rng := RandomNumberGenerator.new()
	assert_eq(g.can_contest("node_drift_debris"), GameState.ERR_NODE, "not in this system")
	assert_eq(g.dispatch_contest("node_dock_station", ["crew_human_001"], 100, rng)["error"], GameState.OK, "sent")
	assert_eq(g.can_contest("node_dock_station"), GameState.ERR_NODE, "already contested")
	g.missions.set_outcome(0, MissionRules.OUTCOME_SUCCESS)
	var c := g.claim_mission(0, 1000)
	assert_eq(c["node"], "node_dock_station", "taken")
	assert_eq(g.node_owner("node_dock_station"), "me", "mine")
	assert_eq(g.rep("union"), 10 + GalaxyRules.TAKE_REP, "union minds")
	assert_eq(g.node_stash("node_dock_station", 1000 + 3600), 300.0, "300 credits an hour")
	assert_eq(g.node_stash("node_dock_station", 1000 + 20 * 3600), 300.0 * 8.0, "capped at 8 hours")
	var before: float = g.get_amount("credit").to_float()
	var got := g.collect_all(1000 + 3600)
	assert_true(got.has("credit"), "collect-all shows node income")
	assert_eq(g.get_amount("credit").to_float(), before + 300.0, "credits added")
	assert_eq(g.node_stash("node_dock_station", 1000 + 3600), 0.0, "stash emptied")


func test_node_cap_follows_ship_tier() -> void:
	var g := _game_p2()
	g.nodes["node_drift_debris"] = {"lv": 1, "since": 0, "raid": 99999999}
	assert_eq(g.node_cap(), 1, "scavenger holds one node")
	assert_eq(g.can_contest("node_dock_station"), GameState.ERR_NODE_CAP, "full")


func test_crystal_pays_whole_coins_and_keeps_the_rest_growing() -> void:
	var g := _game_p2()
	g.nodes["node_beacon_crystal"] = {"lv": 1, "since": 0, "raid": 99999999}
	var coins := g.coin("route_coin")
	g.harvest_nodes(2700)
	assert_eq(g.coin("route_coin"), coins, "0.75 coin: nothing yet")
	g.harvest_nodes(3600)
	assert_eq(g.coin("route_coin"), coins + 1, "one coin after an hour")
	assert_eq(int(g.nodes["node_beacon_crystal"]["since"]), 3600, "time for that coin used")


func test_upgrade_and_raids() -> void:
	var g := _game_p2()
	g.nodes["node_kennel_ore"] = {"lv": 1, "since": 0, "raid": GalaxyRules.RAID_EVERY_SEC}
	g.resources["scrap"] = BigNum.from_float(1000.0)
	g.resources["ore"] = BigNum.from_float(1000.0)
	assert_eq(g.upgrade_node("node_kennel_ore"), GameState.OK, "upgraded")
	assert_eq(g.node_level("node_kennel_ore"), 2, "level 2")
	var events := g.update_nodes(GalaxyRules.RAID_EVERY_SEC * 30)
	assert_true(int(g.nodes.get("node_kennel_ore", {"raid": 1 << 40})["raid"]) > GalaxyRules.RAID_EVERY_SEC * 30 \
		or not g.nodes.has("node_kennel_ore"), "raid timer caught up")
	for ev in events:
		assert_eq(ev["node"], "node_kennel_ore", "event names the node")


func test_nodes_survive_save() -> void:
	var g := _game_p2()
	g.nodes["node_dock_station"] = {"lv": 2, "since": 500, "raid": 900}
	var text := SaveGame.encode(g.to_save(), 1000)
	var r := SaveGame.decode(text, _defs("module.json", "modules"))
	assert_eq(r["error"], SaveGame.OK, "loads")
	assert_eq(r["state"]["nodes"], {"node_dock_station": {"lv": 2, "since": 500, "raid": 900}}, "nodes kept")


func _game_p3() -> GameState:
	var g := _game_p2()
	g.escort_defs = _defs("escort.json", "escorts")
	return g


func test_escort_slots_follow_ship_tier() -> void:
	assert_eq(FleetRules.slots(1), 0, "scavenger: no escorts")
	assert_eq(FleetRules.slots(2), 1, "hauler: one")
	assert_eq(FleetRules.slots(8), 4, "flagship: four")
	var g := _game_p3()
	g.resources["scrap"] = BigNum.from_float(5000.0)
	g.resources["ore"] = BigNum.from_float(5000.0)
	assert_eq(g.buy_escort("escort_gun_1"), GameState.ERR_FLEET_FULL, "no slot on a scavenger")
	g.progress["ship_tier"] = 2
	assert_eq(g.buy_escort("escort_gun_2"), GameState.ERR_FLEET, "act 2 escort not sold in act 1")
	assert_eq(g.buy_escort("escort_gun_1"), GameState.OK, "bought")
	assert_eq(g.get_amount("scrap").to_float(), 4600.0, "paid")
	assert_eq(str(g.fleet[0]["row"]), "back", "artillery starts in the back row")
	assert_eq(g.buy_escort("escort_guard_1"), GameState.ERR_FLEET_FULL, "one slot")


func test_counters_and_rows() -> void:
	var gun := {"kind": "artillery", "power": 10.0}
	assert_eq(FleetRules.escort_power(gun, "back", "guard"), 10.0 * 1.25 * 1.1, "beats guard, best row")
	assert_eq(FleetRules.escort_power(gun, "front", "assault"), 10.0 * 0.8, "assault beats artillery")
	assert_eq(FleetRules.escort_power(gun, "front", "artillery"), 10.0, "same kind")
	assert_eq(FleetRules.judge(0.8, 0.1), "great", "great")
	assert_eq(FleetRules.judge(0.8, 0.5), "success", "win")
	assert_eq(FleetRules.judge(0.8, 0.7), "close", "close win")
	assert_eq(FleetRules.judge(0.8, 0.9), "fail", "loss")


func test_contest_sends_escorts_and_damage_needs_repair() -> void:
	var g := _game_p3()
	g.progress["ship_tier"] = 2
	g.resources["scrap"] = BigNum.from_float(5000.0)
	g.resources["ore"] = BigNum.from_float(5000.0)
	g.buy_escort("escort_guard_1")
	var crew_only := g.contest_preview("node_dock_station", ["crew_human_001"], 100)
	assert_true(float(crew_only["escort_power"]) > 0.0, "escort adds power")
	assert_eq(crew_only["enemy_kind"], "guard", "union guards the station")
	var rng := RandomNumberGenerator.new()
	assert_eq(g.dispatch_contest("node_dock_station", ["crew_human_001"], 100, rng)["error"], GameState.OK, "sent")
	assert_true(not g.escort_ready(0, 100), "escort is out")
	g.missions.set_outcome(0, FleetRules.OUTCOME_CLOSE)
	var c := g.claim_mission(0, 1000)
	assert_eq(c["node"], "node_dock_station", "close win still takes the node")
	assert_eq(c["damaged"], [0], "one escort damaged")
	assert_true(not g.escort_ready(0, 1000), "under repair")
	assert_true(g.escort_ready(0, 1000 + 1200), "repaired by time")
	assert_eq(g.repair_escort(0, 1000), GameState.OK, "or repaired with scrap")
	assert_true(g.escort_ready(0, 1000), "ready again")


func test_fleet_survives_save() -> void:
	var g := _game_p3()
	g.fleet = [{"id": "escort_gun_1", "row": "back", "repair": 1500, "out": ""}]
	var r := SaveGame.decode(SaveGame.encode(g.to_save(), 1000), _defs("module.json", "modules"))
	assert_eq(r["error"], SaveGame.OK, "loads")
	assert_eq(r["state"]["fleet"], g.fleet, "fleet kept")


func test_siege_needs_an_owner_and_30_control() -> void:
	var g := _game_p2()
	assert_true(g.mission_defs.has("mission_siege_dock"), "owned system has a siege")
	assert_true(not g.mission_defs.has("mission_siege_drift"), "free system has none")
	assert_eq(g.mission_defs["mission_siege_dock"]["difficulty"], 70.0, "act 1 siege threat")
	assert_eq(g.can_siege("sys_dock"), GameState.ERR_SIEGE, "closed at 0%")
	g.add_control("sys_dock", 30, 100)
	assert_eq(g.can_siege("sys_dock"), GameState.OK, "open at 30%")
	assert_eq(g.can_siege("sys_market"), GameState.ERR_SIEGE, "only where the ship is")


func test_siege_win_makes_me_manager_with_toll() -> void:
	var g := _game_p2()
	g.add_control("sys_dock", 30, 100)
	var rng := RandomNumberGenerator.new()
	assert_eq(g.dispatch_siege("sys_dock", ["crew_human_001"], 100, rng)["error"], GameState.OK, "fleet sent")
	assert_eq(g.can_siege("sys_dock"), GameState.ERR_SIEGE, "one siege at a time")
	g.missions.set_outcome(0, MissionRules.OUTCOME_SUCCESS)
	var c := g.claim_mission(0, 1000)
	assert_eq(c["control"], {"sys_dock": 25}, "+25 control")
	assert_true(g.is_manager("sys_dock"), "55% = manager")
	assert_eq(g.rep("union"), 0, "union rep 10 - 10")
	assert_eq(g.node_mult("node_dock_station"), GalaxyRules.MANAGER_NODE_MULT, "nodes there +10%")
	assert_eq(g.toll_stash("sys_dock", 1000 + 3600), 200.0, "toll 200 credits an hour in act 1")
	var before := g.get_amount("credit").to_float()
	var got := g.harvest_nodes(1000 + 3600)
	assert_eq(float(got["credit"]), 200.0, "toll collected")
	assert_eq(g.get_amount("credit").to_float(), before + 200.0, "credits paid")
	assert_eq(g.can_siege("sys_dock"), GameState.ERR_SIEGE, "no siege once managed")


func test_mission_and_node_wins_raise_control() -> void:
	var g := _game_p2()
	var rng := RandomNumberGenerator.new()
	g.dispatch_contest("node_dock_station", ["crew_human_001"], 100, rng)
	g.missions.set_outcome(0, MissionRules.OUTCOME_SUCCESS)
	var c := g.claim_mission(0, 1000)
	assert_eq(c["control"], {"sys_dock": 10}, "taking a node +10")
	assert_eq(g.control_of("sys_dock"), 10, "kept")


func test_control_drifts_back_but_manager_holds() -> void:
	var g := _game_p2()
	g.update_control(1000)
	g.add_control("sys_market", 20, 1000)
	g.add_control("sys_dock", 55, 1000)
	g.update_control(1000 + 86400 - 1)
	assert_eq(g.control_of("sys_market"), 20, "less than a day: no drift")
	g.update_control(1000 + 2 * 86400)
	assert_eq(g.control_of("sys_market"), 14, "-3 a day")
	assert_eq(g.control_of("sys_dock"), 51, "manager floor")


func test_pact_with_a_friendly_owner() -> void:
	var g := _game_p2()
	g.add_control("sys_dock", 30, 100)
	assert_eq(g.can_pact("sys_dock"), GameState.ERR_PACT, "union only neutral at start")
	g.add_rep("union", 30)
	assert_eq(g.sign_pact("sys_dock", 100), GameState.OK, "signed")
	assert_true(g.has_pact("sys_dock") and not g.is_manager("sys_dock"), "pact, not manager")
	assert_eq(g.rep("union"), 50, "+10 rep")
	assert_eq(g.can_siege("sys_dock"), GameState.ERR_SIEGE, "no siege after a pact")
	assert_eq(g.toll_stash("sys_dock", 100 + 3600), 100.0, "half toll")
	g.update_control(1000)
	g.update_control(1000 + 5 * 86400)
	assert_eq(g.control_of("sys_dock"), 30, "pact does not drift")


func test_control_survives_save() -> void:
	var g := _game_p2()
	g.add_control("sys_dock", 60, 500)
	var r := SaveGame.decode(SaveGame.encode(g.to_save(), 1000), _defs("module.json", "modules"))
	assert_eq(r["error"], SaveGame.OK, "loads")
	assert_eq(r["state"]["control"], {"sys_dock": {"pct": 60, "pact": 0, "toll": 500}}, "control kept")


func test_acts_3_to_6_have_bosses_and_gates() -> void:
	var g := _game_p2()
	for ch in [3, 4, 5, 6]:
		var boss := ""
		for id in g.mission_defs:
			var d: Dictionary = g.mission_defs[id]
			if int(d.get("chapter", 0)) == ch and str(d.get("type", "")) == "boss" and not d.get("contest", false):
				boss = str(id)
		assert_true(not boss.is_empty(), "act %d boss" % ch)
		assert_eq(g.mission_defs[boss]["rewards"]["story_flag"], "ch%d_clear" % ch, "boss opens the next act")
	assert_true(GalaxyRules.neighbors(g.galaxy, "sys_black_star").has("sys_gate_ring"), "act 2 -> 3 gate")
	assert_true(not g.sector_open("sector_3"), "act 3 closed at start")
	g.missions.add_story_flag("ch2_clear")
	assert_true(g.sector_open("sector_3"), "act 3 opens after the act 2 boss")
	assert_true(g.mission_defs.has("mission_war_ch6"), "war battle defs up to act 6")


func _war_game() -> GameState:
	var g := _game_p2()
	g.update_war(1000)
	return g


func test_war_clock_starts_a_war_and_ends_it() -> void:
	var g := _war_game()
	assert_eq(int(g.progress["war_next_unix"]), 1000 + GalaxyRules.WAR_FIRST_DELAY, "first war a day later")
	var t := 1000 + GalaxyRules.WAR_FIRST_DELAY
	var ev := g.update_war(t)
	assert_eq(ev.size(), 1, "war started")
	assert_eq(ev[0]["kind"], "start", "start event")
	assert_true(g.war_active(t), "active")
	assert_true(g.system_open(str(g.war["sys"])), "in an open act")
	assert_true(str(g.war["atk"]) != str(g.war["def"]), "two different factions")
	var next := int(g.progress["war_next_unix"])
	assert_true(next >= t + GalaxyRules.WAR_GAP_MIN and next <= t + GalaxyRules.WAR_GAP_MAX, "next in 2-3 days")
	var end := g.update_war(t + GalaxyRules.WAR_SEC)
	assert_eq(end[0]["kind"], "end", "ended after 24 h")
	assert_true(g.war.is_empty(), "cleared")


func test_war_side_and_fights() -> void:
	var g := _war_game()
	var t := 1000 + GalaxyRules.WAR_FIRST_DELAY
	g.update_war(t)
	g.war = {"id": t, "sys": "sys_dock", "atk": "company", "def": "union", "end": t + GalaxyRules.WAR_SEC, "side": "",
		"wins": 0, "fights": 0, "counter": 0}
	assert_eq(g.can_war_fight(t), GameState.ERR_WAR, "pick a side first")
	assert_eq(g.join_war("def", t), GameState.OK, "side with the union")
	assert_eq(g.join_war("atk", t), GameState.ERR_WAR, "only once")
	var rng := RandomNumberGenerator.new()
	assert_eq(g.dispatch_war(["crew_human_001"], t, rng)["error"], GameState.OK, "fleet sent")
	assert_eq(g.war_preview(["crew_human_001"], t)["enemy_kind"], "artillery", "company ships are artillery")
	assert_eq(int(g.war["fights"]), 1, "fight counted")
	assert_eq(g.can_war_fight(t), GameState.ERR_WAR, "one fight at a time")
	g.missions.set_outcome(0, MissionRules.OUTCOME_GREAT)
	var c := g.claim_mission(0, t + 600)
	assert_eq(c["war"], 2, "a great win counts twice")
	assert_eq(g.rep("union"), 10 + GalaxyRules.WAR_FIGHT_REP, "rep with my side")
	assert_near(GalaxyRules.attacker_chance("def", 2), 0.15, 0.0001, "my wins push the odds")


func test_attacker_win_changes_the_owner_and_siege() -> void:
	var g := _war_game()
	g.add_control("sys_dock", 20, 0)
	g.war = {"id": 5, "sys": "sys_dock", "atk": "raven", "def": "union", "end": 100, "side": "atk", "wins": 3,
		"fights": 3, "counter": 0}
	var won := false
	var ev: Dictionary = g._end_war()
	won = bool(ev["attacker_won"])
	assert_near(GalaxyRules.attacker_chance("atk", 3), 0.9, 0.0001, "three wins make it likely")
	if won:
		assert_eq(g.system_owner("sys_dock"), "raven", "raven holds it now")
		assert_eq(g.mission_defs["mission_siege_dock"]["npc_ship"], "raider", "siege is against the raven now")
		assert_eq(g.control_of("sys_dock"), 30, "+10 for being on the winning side")
		assert_true(ev["prize"] > 0.0, "prize paid")


func test_counter_war_on_a_managed_system() -> void:
	var g := _war_game()
	g.add_control("sys_dock", 60, 0)
	g.war = {"id": 7, "sys": "sys_dock", "atk": "union", "def": "me", "end": 100, "side": "def", "wins": 2,
		"fights": 3, "counter": 1}
	assert_eq(g.war_my_faction(), "me", "I defend")
	var ev: Dictionary = g._end_war()
	assert_true(not ev["held"], "two wins are not enough")
	assert_eq(g.control_of("sys_dock"), GalaxyRules.COUNTER_LOST_PCT, "lost the manager seat")
	assert_true(not g.is_manager("sys_dock"), "no longer manager")
	g.add_control("sys_dock", 30, 0)
	g.war = {"id": 8, "sys": "sys_dock", "atk": "union", "def": "me", "end": 100, "side": "def", "wins": 3,
		"fights": 3, "counter": 1}
	assert_true(g._end_war()["held"], "three wins hold it")
	assert_eq(g.control_of("sys_dock"), 70, "kept")


func test_war_survives_save() -> void:
	var g := _war_game()
	g.war = {"id": 9, "sys": "sys_dock", "atk": "raven", "def": "union", "end": 90000, "side": "atk", "wins": 1,
		"fights": 2, "counter": 0}
	g.owners = {"sys_anvil": "company"}
	var r := SaveGame.decode(SaveGame.encode(g.to_save(), 1000), _defs("module.json", "modules"))
	assert_eq(r["error"], SaveGame.OK, "loads")
	assert_eq(r["state"]["war"], {"cur": g.war, "owners": g.owners}, "war kept")



func test_power_curve_and_act_3_fleet_boss() -> void:
	assert_eq(GalaxyRules.act_factor(6), 26.0, "act 6 curve")
	assert_eq(GalaxyRules.node_rate("ore", 1, 3), 400.0 * 4.8, "ore grows with the curve")
	assert_eq(GalaxyRules.node_rate("crystal", 2, 6), 2.0, "coins do not")
	var g := _game_p3()
	var boss: Dictionary = g.mission_defs["mission_ch3_boss"]
	assert_true(bool(boss.get("fleet", false)), "act 3 boss is a fleet battle")
	assert_eq(boss["difficulty"], 620.0, "threat from the economy sheet")
	assert_true(not bool(g.mission_defs["mission_ch2_boss"].get("fleet", false)), "act 2 boss stays a crew battle")
	g.progress["ship_tier"] = 5
	g.resources["scrap"] = BigNum.from_float(99999.0)
	g.resources["ore"] = BigNum.from_float(99999.0)
	g.resources["fuel"] = BigNum.from_float(9999.0)
	g.layout.resize_grid(g.layout.cols, g.layout.rows, 3)
	assert_eq(g.buy_escort("escort_gun_2"), GameState.OK, "escort bought")
	g.missions.queue.append("mission_ch3_boss")
	var pv := g.mission_preview(g.missions.queue.size() - 1, ["crew_human_001"], 100)
	assert_true(float(pv["escort_power"]) > 0.0, "escorts count for the boss")
	var rng := RandomNumberGenerator.new()
	assert_eq(g.dispatch(g.missions.queue.size() - 1, ["crew_human_001"], 100, rng)["error"], GameState.OK, "sent")
	assert_true(not g.escort_ready(0, 100), "escort went with the boss fleet")
