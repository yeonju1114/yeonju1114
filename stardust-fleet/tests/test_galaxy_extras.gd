# Role: Unit tests for design v3.9-a (galaxy_extras_design.md): manager perks, ending leanings and choice, key systems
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
	g.escort_defs = _defs("escort.json", "escorts")
	g.set_galaxy(JSON.parse_string(FileAccess.get_file_as_string("res://data/galaxy.json")), _defs("faction.json", "factions"))
	g.apply_start_pack()
	return g


func _deco_of_style(g: GameState, style: String) -> String:
	for id in g.deco_defs:
		if str(g.deco_defs[id].get("style", "")) == style and g.deco_base_price(str(id)) > 0.0:
			return str(id)
	return ""


func test_decoration_discount_by_managed_systems() -> void:
	var g := _game()
	var ruin := _deco_of_style(g, "ruin")
	assert_true(ruin != "", "a ruin decoration in the shop")
	var base := g.deco_base_price(ruin)
	g.add_control("sys_dock", 60, 100)        # union -> ruin
	assert_near(g.deco_discount("ruin"), 0.10, 0.0001, "one union system managed: 10%")
	assert_eq(g.deco_price(ruin)[GameState.DECO_PRICE_RESOURCE].to_float(), floorf(base * 0.9), "price after the discount")
	assert_eq(g.deco_discount("tech"), 0.0, "other styles full price")
	g.add_control("sys_kennel", 60, 100)      # pirate -> ruin
	g.add_control("sys_anvil", 60, 100)       # raven -> ruin
	g.add_control("sys_ember_ring", 60, 100)  # raven -> ruin
	assert_near(g.deco_discount("ruin"), GalaxyRules.MANAGER_DECO_CAP, 0.0001, "capped at 30%")
	assert_eq(g.deco_discount("cozy"), 0.0, "cozy never discounted")


func test_dock_repair_and_free_lanes_between_managed_systems() -> void:
	var g := _game()
	g.resources["fuel"] = BigNum.from_float(0.0)
	assert_eq(g.can_travel("sys_drift"), GameState.ERR_COST, "no fuel, normal lane")
	g.add_control("sys_dock", 60, 100)
	g.add_control("sys_drift", 60, 100)
	assert_true(g.free_lane("sys_drift"), "both managed")
	assert_eq(g.travel("sys_drift", 1000), GameState.OK, "free lane needs no fuel")
	assert_eq(int(g.progress["arrive_unix"]), 1000 + GalaxyRules.TRAVEL_SEC / 2, "half the time")
	assert_eq(g.update_travel(99999), "sys_drift", "arrived")
	assert_true(g.docked_managed(), "docked at a managed system")
	g.progress["ship_tier"] = 2
	g.resources["scrap"] = BigNum.from_float(9999.0)
	g.resources["ore"] = BigNum.from_float(9999.0)
	g.buy_escort("escort_gun_1")
	g.fleet[0]["repair"] = 1000 + 1200
	var plain := FleetRules.repair_cost(1200)
	var before := g.get_amount("scrap").to_float()
	assert_eq(g.repair_escort(0, 1000), GameState.OK, "repaired")
	assert_near(before - g.get_amount("scrap").to_float(), ceilf(float(plain.get("scrap", 0)) * 0.75), 0.001, "scrap -25%")


func test_leaning_points_lines_and_log() -> void:
	var g := _game()
	g.add_control("sys_dock", 60, 100)
	assert_eq(g.end_score("pioneer"), 5, "becoming manager: pioneer +5")
	g.add_end("siege_win", 5)
	assert_eq(g.end_score("pioneer"), 20, "+3 per siege win")
	assert_eq(g.end_lines.size(), 1, "crossing 20 queues a Mochi line")
	assert_eq(g.end_lines[0], {"kind": "pioneer", "at": 20}, "the 20 line")
	g.add_end("war_defended")
	assert_eq(g.leaning(), "pioneer", "leaning: pioneer")
	assert_true(not g.voyage_log_open(), "voyage log opens in act 3")
	g.layout.resize_grid(g.layout.cols, g.layout.rows, 3)
	assert_true(g.voyage_log_open(), "act 3: log open")


func test_toll_and_trade_voyages_feed_the_merchant() -> void:
	var g := _game()
	g.add_control("sys_dock", 60, 0)
	g.harvest_nodes(6 * 3600)   # 200/h x 6h = 1200 credits
	assert_eq(int(g.progress["toll_total"]), 1200, "toll counted")
	assert_eq(g.end_score("merchant"), 1, "1,000 credits of toll: +1")
	for i in 5:
		g._apply_voyage({"spend": {}, "gain": {}, "notoriety_delta": 0, "role": VoyageRules.TRADE, "outcome": "success"})
	assert_eq(g.end_score("merchant"), 2, "5 trade voyages: +1")


func test_key_system_gates_the_act_2_boss() -> void:
	var g := _game()
	assert_eq(g.key_system(2), "sys_black_star", "act 2 key = black star")
	assert_eq(g.key_system(1), "", "act 1 has none")
	assert_true(not g.boss_locked(g.mission_defs["mission_ch1_boss"]), "act 1 boss never locked")
	assert_true(g.boss_locked(g.mission_defs["mission_ch2_boss"]), "act 2 boss waits for the key")
	g.add_control("sys_black_star", 30, 100)
	assert_true(not g.boss_locked(g.mission_defs["mission_ch2_boss"]), "30% opens it")
	g.control.erase("sys_black_star")
	g.missions.record_clear("mission_ch2_boss")
	assert_true(not g.boss_locked(g.mission_defs["mission_ch2_boss"]), "already beaten: stays open")


func test_ending_choice_and_endless_bonus() -> void:
	assert_eq(GalaxyRules.ending_choices({"pioneer": 30, "merchant": 10, "guardian": 5}), ["pioneer"], "clear leaning")
	assert_eq(GalaxyRules.ending_choices({"pioneer": 30, "merchant": 27, "guardian": 5}), ["pioneer", "merchant"], "close: pick")
	var g := _game()
	assert_eq(g.choose_ending("pioneer"), GameState.ERR_ENDING, "no ending before the act 6 boss")
	g.progress["end_merchant"] = 40
	g.progress["end_guardian"] = 37
	g.missions.add_story_flag("ch6_clear")
	assert_true(g.ending_pending(), "ending to pick")
	assert_eq(g.choose_ending("pioneer"), GameState.ERR_ENDING, "not one of the two")
	assert_eq(g.choose_ending("guardian"), GameState.OK, "picked")
	assert_eq(g.ending_kind(), "guardian", "guardian ending")
	g.progress["ending"] = 2
	g.add_control("sys_dock", 60, 0)
	assert_near(g.toll_stash("sys_dock", 3600), 200.0 * 1.2, 0.001, "merchant ending: toll +20%")
	g.progress["ending"] = 1
	g.nodes["node_dock_station"] = {"lv": 1, "since": 0, "raid": 99999999}
	assert_near(g.node_mult("node_dock_station"), GalaxyRules.MANAGER_NODE_MULT * 1.1, 0.0001, "pioneer ending: nodes +10%")


func _find_meta(n: Node, key: String) -> Node:
	if n.has_meta(key):
		return n
	for c in n.get_children():
		var f := _find_meta(c, key)
		if f != null:
			return f
	return null


func test_screen_log_key_line_and_ending_pick() -> void:
	var g := _game()
	var s: Control = load("res://scripts/ui/main_screen.gd").new()
	s.state = g
	(Engine.get_main_loop() as SceneTree).root.add_child(s)
	s.now_override = 1000
	s.bind(g)
	s.open_page("mission")
	assert_true(_find_meta(s, "voyage_log") == null, "no voyage log before act 3")
	g.missions.add_story_flag("ch1_clear")
	s.pick_system("sys_black_star")
	assert_true(_find_meta(s, "key") != null, "key line on the black star")
	g.layout.resize_grid(g.layout.cols, g.layout.rows, 3)
	s.open_page("mission")
	assert_true(_find_meta(s, "voyage_log") != null, "voyage log button in act 3")
	g.add_end("siege_win", 2)
	s.show_voyage_log()
	assert_true(s.has_popup(), "log popup")
	s.close_popup()
	g.progress["end_merchant"] = 30
	g.progress["end_guardian"] = 28
	g.missions.add_story_flag("ch6_clear")
	s.slow_refresh()
	var b := _find_meta(s, "ending")
	assert_true(b != null, "ending choice buttons")
	assert_eq(s.pick_ending("guardian"), GameState.OK, "picked guardian")
	assert_eq(g.ending_kind(), "guardian", "saved")
	s.queue_free()
