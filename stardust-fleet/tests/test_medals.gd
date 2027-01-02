# Role: Unit tests for design v4.0-b war medals and the medal shop (war_medal_design.md)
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
	g.part_defs = _defs("ship_part.json", "parts")
	g.escort_defs = _defs("escort.json", "escorts")
	g.medal_shop = JSON.parse_string(FileAccess.get_file_as_string("res://data/medal_shop.json"))
	g.set_galaxy(JSON.parse_string(FileAccess.get_file_as_string("res://data/galaxy.json")), _defs("faction.json", "factions"))
	g.apply_start_pack()
	return g


func _item(g: GameState, id: String, now: int = 1000) -> Dictionary:
	for it in g.medal_items(now):
		if str(it["id"]) == id:
			return it
	return {}


func test_week_starts_monday_local() -> void:
	# 2027-01-04 00:00 KST (Monday) = 2027-01-03 15:00 UTC = 1798988400
	var mon := 1798988400
	var kst := 9 * 3600
	assert_eq(MedalRules.week_of(mon - 1, kst) + 1, MedalRules.week_of(mon, kst), "new week at Monday 00:00 local")
	assert_eq(MedalRules.week_of(mon, kst), MedalRules.week_of(mon + 6 * 86400 + 86399, kst), "same week until Sunday night")
	var pool := [{"id": "a"}, {"id": "b"}, {"id": "c"}, {"id": "d"}]
	assert_eq(MedalRules.rotation(0, pool).size(), 2, "two a week")
	assert_true(str(MedalRules.rotation(0, pool)[0]["id"]) != str(MedalRules.rotation(1, pool)[0]["id"]), "next week differs")


func test_buy_deco_and_weekly_limit_resets() -> void:
	var g := _game()
	g.add_medals(100)
	assert_eq(g.medals(), 100, "medals held")
	assert_eq(g.buy_medal_item("medal_deco_flag", 1000), GameState.OK, "bought a flag")
	assert_eq(g.inventory.owned_decoration("deco_medal_01"), 1, "flag in storage")
	assert_eq(g.medals(), 80, "paid 20")
	for k in 5:
		assert_eq(g.buy_medal_item("medal_signal_coin", 1000), GameState.OK, "signal coin %d" % k)
	assert_eq(g.buy_medal_item("medal_signal_coin", 1000), GameState.ERR_MEDAL, "5 a week")
	assert_eq(g.medal_bought(_item(g, "medal_signal_coin")), 5, "shown 5/5")
	var next_week := 1000 + MedalRules.WEEK_SEC
	assert_eq(g.buy_medal_item("medal_signal_coin", next_week), GameState.OK, "resets next week")
	assert_eq(int(g.progress["medals_total"]), 100, "total earned")


func test_paint_once_and_medal_only() -> void:
	var g := _game()
	g.resources["credit"] = BigNum.from_float(99999.0)
	assert_eq(g.set_paint("hull", 7), GameState.ERR_MEDAL, "night paint not for credits")
	g.add_medals(100)
	assert_eq(g.buy_medal_item("medal_paint_night", 1000), GameState.OK, "bought")
	assert_eq(g.buy_medal_item("medal_paint_night", 1000), GameState.ERR_MEDAL, "once only")
	assert_eq(g.set_paint("hull", 7), GameState.OK, "now paintable")
	assert_eq(g.set_paint("emblem", 6), GameState.ERR_MEDAL, "swords still locked")


func test_rep_cert_needs_a_faction() -> void:
	var g := _game()
	g.add_medals(100)
	var before := g.rep("raven")
	assert_eq(g.buy_medal_item("medal_rep_cert", 1000), GameState.ERR_MEDAL, "no faction picked")
	assert_eq(g.buy_medal_item("medal_rep_cert", 1000, "raven"), GameState.OK, "raven +5")
	assert_eq(g.rep("raven"), before + 5, "rep up")


func test_war_parts_locked_by_act_and_not_mergeable() -> void:
	var g := _game()
	g.add_medals(200)
	assert_eq(g.buy_medal_item("medal_part_shield", 1000), GameState.ERR_MEDAL, "act 2 first")
	g.layout.chapter = 3
	assert_eq(g.buy_medal_item("medal_part_shield", 1000), GameState.OK, "shield bought")
	assert_eq(g.buy_medal_item("medal_part_shield", 1000), GameState.ERR_MEDAL, "once")
	assert_eq(g.buy_part("part_shield_01"), GameState.ERR_NO_DATA, "not in the credit shop")
	g.outfit.add_item("part_shield_01", 1)
	assert_eq(g.can_merge_part("part_shield_01"), GameState.ERR_MERGE, "never merged")


func test_shield_lowers_war_threat_only() -> void:
	var g := _game()
	g.war = {"id": 1, "sys": "sys_dock", "atk": "raven", "def": "union", "end": 999999, "side": "atk", "wins": 0, "fights": 0, "counter": 0}
	var crew: Array = [str(g.crew_roster.ids()[0])]
	var base := float(g.war_preview(crew, 100)["difficulty"])
	g.outfit.parts.append("part_shield_01")
	assert_near(float(g.war_preview(crew, 100)["difficulty"]), base * 0.92, 0.01, "-8% threat in war")


func test_repair_kit_fixes_one_escort() -> void:
	var g := _game()
	g.fleet.append({"id": "x", "row": "front", "repair": 5000, "out": ""})
	assert_eq(g.use_repair_kit(0, 100), GameState.ERR_MEDAL, "no kit")
	g.add_medals(10)
	assert_eq(g.buy_medal_item("medal_repair_kit", 100), GameState.OK, "kit bought")
	assert_eq(g.use_repair_kit(0, 100), GameState.OK, "repaired")
	assert_eq(int(g.fleet[0]["repair"]), 0, "ready now")


func test_medals_from_war_end() -> void:
	var g := _game()
	g.war = {"id": 1, "sys": "sys_dock", "atk": "pirate", "def": "me", "end": 500, "side": "def", "wins": 3, "fights": 3, "counter": 1}
	var ev := g._end_war()
	assert_eq(int(ev["medals"]), MedalRules.EARN["counter_held"], "counter war held: 8")
	assert_eq(g.medals(), 8, "in the wallet")
	g.war = {"id": 2, "sys": "sys_dock", "atk": "pirate", "def": "me", "end": 500, "side": "def", "wins": 1, "fights": 2, "counter": 1}
	assert_eq(int(g._end_war()["medals"]), 1, "lost: 1 for trying")
	g.war = {"id": 3, "sys": "sys_dock", "atk": "pirate", "def": "me", "end": 500, "side": "def", "wins": 0, "fights": 0, "counter": 1}
	assert_eq(int(g._end_war()["medals"]), 0, "never fought: none")
