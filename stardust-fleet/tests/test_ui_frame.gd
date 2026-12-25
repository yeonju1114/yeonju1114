# Role: Unit tests for UI frame v3.5 rules: fixed navy UI colors, ten-pull, gain tally, gear power preview (art_design.md 9)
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
	g.item_defs = _defs("item.json", "items")
	g.apply_start_pack()
	return g


func test_ui_colors_stay_navy_when_the_ship_palette_swaps() -> void:
	UiKit.set_palette("neon")
	var navy: Array = Palette.colors(UiKit.UI_SET)
	assert_eq(UiKit.c(Palette.BG_MID), navy[Palette.BG_MID], "UI panel stays navy")
	assert_eq(UiKit.art(Palette.BG_MID), Palette.colors("neon")[Palette.BG_MID], "ship art follows the palette")
	UiKit.set_palette(Palette.DEFAULT_SET)
	assert_eq(UiKit.c(Palette.BG_MID), navy[Palette.BG_MID], "still navy")


func test_ten_pull_costs_ten_and_checks_coins_first() -> void:
	var g := _game()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	g.inventory.add_currency("signal_coin", 49)
	var r := g.summon_many(Summon.ADVANCED, 10, rng)
	assert_eq(r["error"], GameState.ERR_COST, "49 coins are short")
	assert_eq(g.coin("signal_coin"), 49, "nothing spent")
	g.inventory.add_currency("signal_coin", 1)
	r = g.summon_many(Summon.ADVANCED, 10, rng)
	assert_eq(r["error"], GameState.OK, "ten pulls")
	assert_eq((r["results"] as Array).size(), 10, "ten results")
	assert_eq(g.coin("signal_coin"), 0, "50 spent")
	var hero := false
	for x in r["results"]:
		hero = hero or int(x["grade"]) >= 4
	assert_true(hero, "pity still gives a hero within ten advanced pulls")


func test_collect_all_reports_gains_without_changing_them() -> void:
	var g := _game()
	g.resources["scrap"] = BigNum.from_float(5000.0)
	g.resources["ore"] = BigNum.from_float(500.0)
	var built := g.build_module("module_scrap_yard", 0, 0)
	assert_eq(built["error"], GameState.OK, "scrap yard built")
	g.assign_crew("crew_human_001", int(built["instance_id"]))
	g.collect_all()
	var rates := g.per_sec()
	var id := ""
	for k in rates:
		if not MissionRules.CURRENCY_IDS.has(k) and not rates[k].is_zero():
			id = k
	assert_true(id != "", "some room produces")
	var before := g.get_amount(id).to_float()
	g.tick(10.0)
	var gained := g.get_amount(id).to_float() - before
	var tally := g.collect_all()
	assert_true(gained > 0.0, "rooms produce")
	assert_near(tally[id].to_float(), gained, 0.001, "tally equals what was added")
	assert_near(g.get_amount(id).to_float(), before + gained, 0.001, "collecting adds nothing extra")
	assert_true(g.collect_all().is_empty(), "cleared")


func test_gear_power_preview_and_best() -> void:
	var g := _game()
	var id := "crew_human_001"
	var base := g.crew_card_power(id)
	assert_true(base > 0.0, "base power")
	assert_near(g.crew_card_power(id, {"weapon": "item_weapon_02"}), base * 1.2, 0.01, "pulse rifle +20%")
	g.outfit.add_item("item_weapon_01", 1)
	g.outfit.add_item("item_weapon_03", 1)
	g.outfit.add_item("item_armor_02", 1)
	var best := g.best_gear(id)
	assert_eq(best.get("weapon", ""), "item_weapon_03", "best weapon")
	assert_eq(best.get("armor", ""), "item_armor_02", "best armor")
	assert_eq(g.equip_best(id), GameState.OK, "equipped")
	assert_eq(g.outfit.equipped(id).get("weapon", ""), "item_weapon_03", "worn")
