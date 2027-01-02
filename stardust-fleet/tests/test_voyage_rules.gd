# Role: Unit tests for VoyageRules and GameState voyages / shipyard (docs/design.md sections 3-5, 3-6)
# Usage: run via tests/run_tests.gd
# Author: YeonJu / Version : 1.0
extends TestBase


func _ctx(power: float = 0.0, notoriety: int = 0, stock: Dictionary = {}) -> Dictionary:
	return VoyageRules.context(10, power, 1, notoriety, 0, 0, stock)


func _rng(seed_value: int = 1) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	return r


func test_cargo_grows_with_hull() -> void:
	assert_eq(VoyageRules.cargo(10), 100.0, "10 cells")
	assert_eq(VoyageRules.cargo(40), 400.0, "bigger ship, bigger hold")
	assert_eq(_ctx(5.0)["power"], 25.0, "hull adds power")


func test_neutral_is_safe_and_lowers_notoriety() -> void:
	var r := VoyageRules.resolve("neutral", _ctx(0.0, 3), _rng())
	assert_eq(r["outcome"], VoyageRules.OUTCOME_SUCCESS, "always works")
	assert_near(r["gain"]["scrap"], 60.0, 0.001, "cargo x 0.6")
	assert_eq(r["notoriety_delta"], -1, "calms down")
	assert_eq(VoyageRules.resolve("neutral", _ctx(), _rng())["notoriety_delta"], 0, "floor at 0")


func test_trade_sells_stock_for_credits() -> void:
	var r := VoyageRules.resolve("trade", _ctx(1000.0, 0, {"scrap": 100.0, "ore": 40.0}), _rng())
	assert_eq(r["spend"]["scrap"], 50.0, "half the scrap")
	assert_eq(r["spend"]["ore"], 20.0, "half the ore")
	assert_near(r["gain"]["credit"], 50.0 * 0.5 + 20.0 * 1.2, 0.001, "prices")
	var empty := VoyageRules.resolve("trade", _ctx(), _rng())
	assert_eq(empty["outcome"], VoyageRules.OUTCOME_EMPTY, "nothing to sell")
	assert_true(empty["gain"].is_empty(), "no income")


func test_trade_limited_by_cargo_and_notoriety() -> void:
	var r := VoyageRules.resolve("trade", _ctx(1000.0, 0, {"scrap": 1000.0, "ore": 1000.0}), _rng())
	assert_eq(r["spend"]["scrap"] + r["spend"].get("ore", 0.0), 100.0, "hold of 100 fills up")
	assert_near(VoyageRules.price_factor(_ctx(0.0, 10)), 0.8, 0.001, "notoriety 10 = -20%")
	assert_near(VoyageRules.price_factor(_ctx(0.0, 99)), 0.5, 0.001, "cut capped at 50%")


func test_raid_odds_follow_power() -> void:
	var strong := 0
	var weak := 0
	for i in 200:
		if VoyageRules.resolve("raid", _ctx(500.0), _rng(i))["outcome"] != VoyageRules.OUTCOME_FAIL:
			strong += 1
		if VoyageRules.resolve("raid", _ctx(0.0), _rng(i))["outcome"] != VoyageRules.OUTCOME_FAIL:
			weak += 1
	assert_true(strong > weak, "power helps: %d vs %d" % [strong, weak])
	var r := VoyageRules.resolve("raid", _ctx(500.0), _rng())
	assert_eq(r["notoriety_delta"], 1, "raids raise notoriety")
	assert_true(r["gain"]["credit"] > 0.0, "loot includes credits")


func test_role_index_roundtrip() -> void:
	for role in VoyageRules.ROLES:
		assert_eq(VoyageRules.role_at(VoyageRules.role_index(role)), role, role)
	assert_eq(VoyageRules.role_at(99), "raid", "clamped")


# ---------------------------------------------------------------- GameState

func _game() -> GameState:
	var classes: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/ship_class.json"))["ship_classes"]
	var mods: Dictionary = {}
	for m in JSON.parse_string(FileAccess.get_file_as_string("res://data/module.json"))["modules"]:
		mods[m["id"]] = m
	var g := GameState.new_game(mods, {}, {}, classes[0])
	g.ship_classes = classes
	return g


func test_voyages_run_on_the_clock() -> void:
	var g := _game()
	var rng := _rng()
	assert_eq(g.update_voyages(1000, rng).size(), 0, "first call sets the clock")
	assert_eq(g.next_voyage_in(1000), VoyageRules.VOYAGE_SEC, "90 s")
	var done := g.update_voyages(1000 + VoyageRules.VOYAGE_SEC * 3, rng)
	assert_eq(done.size(), 3, "three voyages (offline catch-up)")
	assert_eq(int(g.progress["voyages"]), 3, "counted")
	assert_true(g.get_amount("scrap").to_float() > 50.0, "neutral salvage added scrap")
	assert_eq(g.voyage_log.size(), 3, "log")


func test_catch_up_is_capped() -> void:
	var g := _game()
	g.update_voyages(0, _rng())
	var done := g.update_voyages(VoyageRules.VOYAGE_SEC * 1000, _rng())
	assert_eq(done.size(), VoyageRules.MAX_CATCH_UP, "cap")
	assert_eq(g.next_voyage_in(VoyageRules.VOYAGE_SEC * 1000), VoyageRules.VOYAGE_SEC, "clock moves on")


func test_trade_voyage_turns_scrap_into_credits() -> void:
	var g := _game()
	assert_eq(g.set_voyage_role("trade"), GameState.OK, "role")
	assert_eq(g.set_voyage_role("smuggler"), GameState.ERR_NO_DATA, "unknown role")
	g.resources["scrap"] = BigNum.from_float(200.0)
	g.update_voyages(0, _rng())
	g.update_voyages(VoyageRules.VOYAGE_SEC, _rng())
	assert_near(g.get_amount("scrap").to_float(), 100.0, 0.001, "100 scrap sold (cargo 10 cells x 10)")
	assert_true(g.get_amount("credit").to_float() > 0.0, "credits earned")


func test_shipyard_buy_bigger_ship() -> void:
	var g := _game()
	assert_eq(g.ship_tier(), 1, "starts on tier 1")
	assert_eq([g.layout.cols, g.layout.rows, g.layout.hull_count()], [10, 4, 10], "10x4 frame, 5x2 hull")
	var rows := g.shipyard_rows()
	assert_eq(int(rows[0]["class"]["tier"]), 2, "next tier listed first")
	assert_eq(rows[0]["error"], GameState.ERR_COST, "no credits")
	assert_eq(rows[1]["error"], GameState.ERR_SHIP_LOCKED, "chapter 2 ship locked in chapter 1")
	g.resources["credit"] = BigNum.from_float(1000.0)
	g.build_module("module_scrap_yard", 0, 0)
	assert_eq(g.buy_ship(2), GameState.OK, "bought")
	assert_near(g.get_amount("credit").to_float(), 400.0, 0.001, "600 spent")
	assert_eq([g.layout.cols, g.layout.rows], [14, 5], "bigger frame")
	assert_eq(g.layout.hull_count(), 21 + 6, "7x3 base hull + bridge 2x2 and engine room 1x2")
	assert_eq(g.layout.instance_ids().size(), 3, "room kept, bridge and engine room added")
	assert_eq(g.current_ship_class()["id"], "class_freighter", "class")
	assert_eq(g.buy_ship(2), GameState.ERR_SHIP_OWNED, "already owned")
	assert_eq(g.hull_cost()["scrap"].to_float(), 60.0, "new class hull cost")


func test_story_upgrade_keeps_a_bought_ship() -> void:
	var g := _game()
	g.resources["credit"] = BigNum.from_float(1000.0)
	g.buy_ship(2)
	g.missions.add_story_flag("ch1_clear")
	g.resources["scrap"] = BigNum.from_float(1000.0)
	g.resources["ore"] = BigNum.from_float(1000.0)
	assert_eq(g.upgrade_ship(), GameState.OK, "chapter 2")
	assert_eq(g.layout.chapter, 2, "chapter")
	assert_eq(g.ship_tier(), 3, "story ship of chapter 2 (hauler) is bigger than the freighter")
	assert_eq([g.layout.cols, g.layout.rows], [16, 5], "hauler frame")
