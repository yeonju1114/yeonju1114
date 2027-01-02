# Role: Unit tests for design v4.0-c garden (act 4) and dark matter (act 5) (late_acts_design.md 2-3)
# Usage: run via tests/run_tests.gd
# Author: YeonJu / Version : 1.0
extends TestBase


func _defs(file: String, key: String) -> Dictionary:
	var out := {}
	for e in JSON.parse_string(FileAccess.get_file_as_string("res://data/" + file))[key]:
		out[e["id"]] = e
	return out


func _game(chapter: int = 4) -> GameState:
	var g := GameState.new_game(_defs("module.json", "modules"), _defs("crew.json", "crew"), _defs("decoration.json", "decorations"),
		{"id": "class_scavenger", "chapter": chapter, "grid_cols": 8, "grid_rows": 4})
	g.mission_defs = _defs("mission.json", "missions")
	g.item_defs = _defs("item.json", "items")
	g.part_defs = _defs("ship_part.json", "parts")
	g.escort_defs = _defs("escort.json", "escorts")
	g.set_galaxy(JSON.parse_string(FileAccess.get_file_as_string("res://data/galaxy.json")), _defs("faction.json", "factions"))
	g.apply_start_pack()
	for r in ["scrap", "ore", "fuel", "credit"]:
		g.resources[r] = BigNum.from_float(999999.0)
	return g


func _garden(g: GameState) -> int:
	var r := g.build_module(LateRules.GARDEN_ID, 0, 0)
	return int(r["instance_id"])


func test_first_garden_gives_seeds_and_beds_by_level() -> void:
	var g := _game()
	var id := _garden(g)
	assert_true(id > 0, "garden built")
	assert_eq(g.coin("seed_herb"), LateRules.START_SEEDS, "starter herb seeds")
	assert_eq(g.garden_beds(id, 0).size(), 3, "3 beds at Lv1")
	g.layout.set_module_level(id, 3)
	assert_eq(g.garden_beds(id, 0).size(), 5, "5 beds at Lv3")
	assert_eq(LateRules.grow_sec(3), 4 * 3600, "4 h at Lv3")


func test_plant_grow_and_harvest_tomato() -> void:
	var g := _game()
	var id := _garden(g)
	assert_eq(g.plant(id, 0, "tomato", 1000), GameState.OK, "planted")
	assert_eq(g.plant(id, 0, "herb", 1000), GameState.ERR_LATE, "bed busy")
	assert_eq(g.coin("seed_tomato"), 1, "seed used")
	assert_eq(int(g.harvest_bed(id, 0, 1000 + 3600)["error"]), GameState.ERR_LATE, "not ripe yet")
	var r := g.harvest_bed(id, 0, 1000 + 6 * 3600)
	assert_eq(str(r["plant"]), "tomato", "harvested")
	assert_eq(int(g.progress["tomato_buff"]), 1, "next mission buff")
	assert_eq(g.garden_beds(id, 0)[0]["plant"], "", "bed empty again")


func test_plant_locked_before_act_4() -> void:
	var g := _game(3)
	g.module_defs[LateRules.GARDEN_ID]["unlock_chapter"] = 1
	var id := _garden(g)
	g.inventory.add_currency("seed_herb", 1)
	assert_eq(g.plant(id, 0, "herb", 0), GameState.ERR_LATE, "act 4 first")


func test_herb_shortens_repair() -> void:
	var g := _game()
	var id := _garden(g)
	g.fleet.append({"id": "x", "row": "front", "repair": 50000, "out": ""})
	g.plant(id, 1, "herb", 1000)
	g.harvest_bed(id, 1, 1000 + 6 * 3600)
	assert_eq(int(g.fleet[0]["repair"]), 50000 - LateRules.HERB_REPAIR_SEC, "-30 min")
	assert_eq(int(g.progress["herb_charges"]), 0, "charge used")


func test_star_flowers_raise_ambience_when_bloomed() -> void:
	var g := _game()
	var id := _garden(g)
	var before := g.ambience_bonus()
	g.plant(id, 0, "star", 1000)
	g.garden_now = 1000
	assert_near(g.ambience_bonus(), before, 0.0001, "not yet")
	g.garden_now = 1000 + 6 * 3600
	assert_true(g.ambience_bonus() > before, "bloomed: more ambience")
	var crops := g.harvest_garden(1000 + 6 * 3600)
	assert_true(not crops.has("star"), "collect-all leaves star flowers")


func test_resting_crew_gain_exp_in_the_garden() -> void:
	var g := _game()
	var id := _garden(g)
	var crew_id := str(g.crew_roster.ids()[0])
	assert_eq(g.layout.assign_crew(crew_id, id), ShipLayout.OK, "crew sits in the garden")
	var before := g.crew_roster.get_exp(crew_id) + g.crew_roster.level(crew_id) * 100000
	g.tick(GameState.WORK_EXP_SEC * 5.0)
	var after := g.crew_roster.get_exp(crew_id) + g.crew_roster.level(crew_id) * 100000
	assert_true(after > before, "rest exp")


func test_dark_matter_research_effects() -> void:
	var g := _game(5)
	assert_eq(g.buy_dm_research("dm_anchor"), GameState.ERR_COST, "no dark matter")
	g.inventory.add_currency(LateRules.DM, 200)
	var cap := g.node_cap()
	assert_eq(g.buy_dm_research("dm_anchor"), GameState.OK, "anchor")
	assert_eq(g.node_cap(), cap + 1, "+1 node")
	assert_eq(g.buy_dm_research("dm_anchor"), GameState.ERR_LATE, "once")
	assert_eq(g.node_cap_sec(), GalaxyRules.NODE_CAP_SEC, "8 h")
	g.buy_dm_research("dm_vault")
	assert_eq(g.node_cap_sec(), LateRules.VAULT_CAP_SEC, "12 h")
	var c4 := int(g.merge_cost(4)["item_crystal_01"])
	g.buy_dm_research("dm_alloy")
	assert_eq(int(g.merge_cost(4)["item_crystal_01"]), c4 - 1, "one crystal less")
	assert_eq(int(g.build_module("module_refinery_large", 0, 0)["error"]), GameState.ERR_LATE, "plans first")
	g.buy_dm_research("dm_large")
	assert_eq(int(g.build_module("module_refinery_large", 0, 0)["error"]), GameState.OK, "large refinery")
	assert_eq(g.buy_rare_deco("deco_abyss_01"), GameState.ERR_LATE, "shop research first")
	g.buy_dm_research("dm_rare_shop")
	assert_eq(g.buy_rare_deco("deco_abyss_01"), GameState.OK, "rare decoration")
	assert_eq(g.inventory.owned_decoration("deco_abyss_01"), 1, "owned")


func test_dark_matter_locked_before_act_5() -> void:
	var g := _game(4)
	g.inventory.add_currency(LateRules.DM, 200)
	assert_eq(g.buy_dm_research("dm_anchor"), GameState.ERR_LATE, "act 5 first")


func test_nebula_nodes_give_whole_dark_matter() -> void:
	var g := _game(5)
	g.nodes["node_cut_nebula"] = {"lv": 1, "since": 0, "raid": 999999}
	var got := g.harvest_nodes(4 * 3600)
	assert_eq(int(got.get(LateRules.DM, 0)), 2, "0.5/h x 4 h")
	assert_eq(g.dark_matter(), 2, "in the wallet")


func test_ether_resonance_weights_ether_crew() -> void:
	var defs := {"a": {"grade": 5, "race": "human"}, "b": {"grade": 5, "race": "ether"}}
	assert_eq(Summon.pick_crew(defs, 5, 0.45), "a", "even split: a below 0.5")
	assert_eq(Summon.pick_crew(defs, 5, 0.45, 1.5), "b", "ether weighs 1.5: a only below 0.4")
