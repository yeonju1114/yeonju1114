# Role: Unit tests for design v4.0-c warp jump (late_acts_design.md 1): coords, bonus, reset/keep, research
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
	g.resources["scrap"] = BigNum.from_float(100.0)
	g.build_module("module_scrap_yard", 0, 0)
	g.build_module("module_mining_bay", 2, 0)
	return g


func test_coords_and_bonus_formula() -> void:
	assert_eq(WarpRules.coords_for(0.0), 0, "nothing earned")
	assert_eq(WarpRules.coords_for(9999.0), 0, "under 10,000")
	assert_eq(WarpRules.coords_for(40000.0), 2, "sqrt(4) = 2")
	assert_eq(WarpRules.coords_for(1000000.0), 10, "sqrt(100) = 10")
	assert_near(WarpRules.bonus(0), 1.0, 0.0001, "no coords, no bonus")
	assert_near(WarpRules.bonus(100), 2.0, 0.0001, "100 coords = x2")
	assert_eq(WarpRules.research_cost("fast_start", 0), 3, "level 1 cost")
	assert_eq(WarpRules.research_cost("fast_start", 1), 5, "x1.6 rounded")
	assert_eq(WarpRules.research_cost("mochi_auto", 1), -1, "one level only")


func test_warp_locked_before_act_3_boss() -> void:
	var g := _game()
	assert_true(not (g.warp_open()), "closed")
	assert_eq(int(g.warp(100)["error"]), GameState.ERR_WARP, "cannot warp")
	assert_eq(g.buy_warp_research("fast_start"), GameState.ERR_WARP, "cannot buy research")


func test_earnings_count_toward_cycle() -> void:
	var g := _game()
	g.note_earned("credit", 100.0)
	g.note_earned("fuel", 10.0)
	g.note_earned("route_coin", 50.0)
	assert_eq(int(g.progress["cycle_earned"]), 130, "credit 1 + fuel x3, coins ignored")
	g.tick(10.0)
	assert_true(int(g.progress["cycle_earned"]) >= 130, "production adds")


func test_warp_resets_and_keeps() -> void:
	var g := _game()
	g.missions.add_story_flag(WarpRules.OPEN_FLAG)
	var room := int(g.layout.instance_ids()[0])
	g.layout.set_module_level(room, 4)
	var crew_id := str(g.crew_roster.ids()[0])
	g.crew_roster.set_progress(crew_id, 20, 5)
	g.resources["credit"] = BigNum.from_float(5000.0)
	g.progress["cycle_earned"] = 250000
	g.progress["rep_union"] = 40
	g.add_control("sys_dock", 60, 100)
	var r := g.warp(1000)
	assert_eq(int(r["error"]), GameState.OK, "warp ok")
	assert_eq(int(r["coords"]), 5, "sqrt(25) = 5")
	assert_eq(int(g.progress["route_coords"]), 5, "coords held")
	assert_eq(int(g.progress["coords_total"]), 5, "coords total")
	assert_eq(int(g.progress["cycle_earned"]), 0, "new cycle")
	assert_eq(int(g.progress["warp_count"]), 1, "count")
	assert_eq(int(g.layout.get_module(room)["level"]), 1, "rooms back to Lv1")
	assert_eq(g.get_amount("credit").to_float(), 0.0, "credit gone")
	assert_eq(g.crew_roster.level(crew_id), 10, "crew keep half")
	assert_true(g.crew_roster.has(crew_id), "crew stay")
	assert_eq(int(g.control["sys_dock"]["pct"]), 30, "control halves")
	assert_true(g.missions.has_story_flag(WarpRules.OPEN_FLAG), "act progress stays")
	assert_eq(int(g.progress["rep_union"]), 40, "reputation stays")
	assert_near(g.warp_bonus(), WarpRules.bonus(5), 0.0001, "bonus from total")


func test_warp_bonus_raises_production() -> void:
	var g := _game()
	var before := 0.0
	for id in g.per_sec():
		before += g.per_sec()[id].to_float()
	g.progress["coords_total"] = 100
	var after := 0.0
	for id in g.per_sec():
		after += g.per_sec()[id].to_float()
	assert_true(before > 0.0, "ship produces")
	assert_near(after, before * 2.0, before * 0.01, "100 coords doubles production")


func test_research_buy_and_effects() -> void:
	var g := _game()
	g.missions.add_story_flag(WarpRules.OPEN_FLAG)
	g.progress["route_coords"] = 2
	assert_eq(g.buy_warp_research("fast_start"), GameState.ERR_COST, "3 needed")
	g.progress["route_coords"] = 100
	assert_eq(g.buy_warp_research("fast_start"), GameState.OK, "bought")
	assert_eq(int(g.progress["route_coords"]), 97, "paid 3")
	assert_eq(g.buy_warp_research("nope"), GameState.ERR_WARP, "unknown research")
	assert_eq(g.buy_warp_research("long_sleep"), GameState.OK, "long sleep 1")
	assert_eq(g.offline_cap(), OfflineReward.MAX_OFFLINE_SEC + 3600, "+1 h offline")
	var base_iv := g.voyage_interval()
	assert_eq(g.buy_warp_research("voyage_speed"), GameState.OK, "voyage speed 1")
	assert_true(g.voyage_interval() < base_iv, "shorter voyages")
	assert_eq(g.buy_warp_research("skill_keep"), GameState.OK, "skill keep 1")
	var crew_id := str(g.crew_roster.ids()[0])
	g.crew_roster.set_progress(crew_id, 20, 0)
	g.warp(1000)
	assert_eq(g.crew_roster.level(crew_id), 12, "keep 60%")
	assert_eq(g.get_amount("scrap").to_float(), 550.0, "fast start scrap")
	assert_eq(g.get_amount("ore").to_float(), 200.0, "fast start ore")


func test_mochi_auto_levels_cheapest_room() -> void:
	var g := _game()
	g.resources["scrap"] = BigNum.from_float(999999.0)
	g.resources["ore"] = BigNum.from_float(999999.0)
	assert_eq(g.auto_level_step(), 0, "needs the research")
	g.progress["wr_mochi_auto"] = 1
	var room := g.auto_level_step()
	assert_true(room != 0, "levelled a room")
	assert_eq(int(g.layout.get_module(room)["level"]), 2, "Lv2")


func test_new_journal_clears_leanings() -> void:
	var g := _game()
	g.missions.add_story_flag(WarpRules.OPEN_FLAG)
	g.progress["end_pioneer"] = 30
	g.warp(1000)
	assert_eq(int(g.progress["end_pioneer"]), 30, "kept by default")
	g.warp(2000, true)
	assert_eq(int(g.progress["end_pioneer"]), 0, "new journal clears")
	assert_eq(int(g.progress["journal_cycle"]), 1, "journal cycle")
