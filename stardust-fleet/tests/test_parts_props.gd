# Role: Unit tests for design v3.9-b (parts_props_design.md): part merge tiers and gacha crew look slots
# Usage: run via tests/run_tests.gd
# Author: YeonJu / Version : 1.0
extends TestBase


func _defs(file: String, key: String) -> Dictionary:
	var out := {}
	for e in JSON.parse_string(FileAccess.get_file_as_string("res://data/" + file))[key]:
		out[e["id"]] = e
	return out


func _game(chapter: int = 2) -> GameState:
	var g := GameState.new_game(_defs("module.json", "modules"), _defs("crew.json", "crew"), _defs("decoration.json", "decorations"),
		{"id": "class_scavenger", "chapter": chapter, "grid_cols": 8, "grid_rows": 3})
	g.item_defs = _defs("item.json", "items")
	g.part_defs = _defs("ship_part.json", "parts")
	g.apply_start_pack()
	g.resources["credit"] = BigNum.from_float(99999.0)
	g.resources["scrap"] = BigNum.from_float(99999.0)
	g.resources["ore"] = BigNum.from_float(99999.0)
	for id in ["item_alloy_01", "item_circuit_01", "item_crystal_01"]:
		g.outfit.add_item(id, 60)
	return g


func _workshop(g: GameState, level: int) -> void:
	var hull := ShipZones.bounds(g.layout.hull_cells())
	var r := g.build_module("module_workshop", hull.position.x + 1, hull.position.y)
	var id := int(r.get("instance_id", 0))
	if id == 0:
		for i in g.layout.instance_ids():
			if str(g.layout.get_module(i)["id"]) == "module_workshop":
				id = i
	g.layout.set_module_level(id, level)


func test_tier_keys_values_and_caps() -> void:
	assert_eq(OutfitRules.part_key("part_turret_01", 3), "part_turret_01@3", "tier key")
	assert_eq(OutfitRules.part_key("part_turret_01", 1), "part_turret_01", "tier 1 keeps the plain id (old saves)")
	assert_eq([OutfitRules.part_base("part_turret_01@3"), OutfitRules.part_tier("part_turret_01@3")], ["part_turret_01", 3], "parse")
	var defs := _defs("ship_part.json", "parts")
	assert_near(OutfitRules.part_value(defs["part_turret_01"], 2), 54.0, 0.001, "turret 30 -> 54")
	assert_near(OutfitRules.part_value(defs["part_turret_01"], 4), 135.0, 0.001, "turret tier 4 -> 135")
	assert_near(OutfitRules.part_value(defs["part_engine_01"], 4), 0.30, 0.0001, "engine interval capped at 30%")
	assert_near(OutfitRules.part_value(defs["part_collector_01"], 4), 0.60, 0.0001, "salvage capped at 60%")
	var fx := OutfitRules.part_effects(["part_turret_01@2", "part_turret_01"], defs)
	assert_near(float(fx["power"]), 84.0, 0.001, "effects read the tier")


func test_merge_two_into_the_next_tier() -> void:
	var g := _game(2)
	g.outfit.add_item("part_turret_01", 3)
	assert_eq(g.can_merge_part("part_turret_01"), GameState.ERR_MERGE, "no workshop Lv2 yet")
	_workshop(g, 2)
	assert_eq(g.workshop_level(), 2, "workshop Lv2")
	var credits := g.get_amount("credit").to_float()
	assert_eq(g.merge_part("part_turret_01"), GameState.OK, "merged")
	assert_eq(g.outfit.owned("part_turret_01"), 1, "two used")
	assert_eq(g.outfit.owned("part_turret_01@2"), 1, "one tier 2")
	assert_near(credits - g.get_amount("credit").to_float(), 600.0, 0.001, "600 credits")
	assert_eq(g.merge_part("part_turret_01"), GameState.ERR_MERGE, "only one left")
	g.outfit.add_item("part_turret_01@2", 1)
	assert_eq(g.can_merge_part("part_turret_01@2"), GameState.ERR_MERGE, "tier 3 opens in act 4")
	assert_eq(g.mount_part("part_turret_01@2"), GameState.OK, "tier 2 mounts")
	assert_eq(g.outfit.available("part_turret_01@2"), 1, "mounted one is not free")
	assert_eq(g.part_stacks().size(), 2, "two stacks: tier 1 and tier 2")


func test_mounted_parts_are_not_merged() -> void:
	var g := _game(2)
	_workshop(g, 2)
	g.outfit.add_item("part_solar_01", 2)
	g.mount_part("part_solar_01")
	assert_eq(g.can_merge_part("part_solar_01"), GameState.ERR_MERGE, "one is mounted: unmount first")
	g.unmount_part(0)
	assert_eq(g.can_merge_part("part_solar_01"), GameState.OK, "now it can")


func test_gacha_crew_look_slots_reach_the_figure() -> void:
	var crew := _defs("crew.json", "crew")
	var c := CrewArt.figure_params(CrewArt.look_for(crew["crew_demon_010"]))
	assert_eq(c["hair_style"], "tied", "hair from look_slots")
	assert_eq(c["face_marks"], ["cheek_line"], "face mark")
	assert_eq(c["prop"], "music_box", "grade 4 prop")
	var lead := CrewArt.figure_params(CrewArt.look_for(crew["crew_cyborg_001"]))
	assert_eq(lead["prop"], "wrench_big", "leads keep their own prop")
	for id in crew:
		var d: Dictionary = crew[id]
		assert_eq(d.has("look_slots"), not d.has("identity"), "look_slots only on gacha crew: " + str(id))


func test_look_tables_keep_lead_things_out() -> void:
	var lead_hair := ["wild", "low_bun", "swept", "buns", "mohawk", "undercut"]
	var lead_props := ["lantern", "teacup", "banner", "plant", "jar", "wrench_big", "book"]
	var schema = JSON.parse_string(FileAccess.get_file_as_string("res://data/schema/crew.schema.json"))
	var ls: Dictionary = schema["properties"]["crew"]["items"]["properties"]["look_slots"]["properties"]
	assert_eq((ls["hair"]["enum"] as Array).size(), 12, "12 hair styles")
	assert_eq((ls["mark"]["enum"] as Array).size(), 10, "10 face marks")
	assert_eq((ls["prop"]["enum"] as Array).size(), 15, "15 props")
	for h in lead_hair:
		assert_true(not (ls["hair"]["enum"] as Array).has(h), "lead hair kept out: " + h)
	for p in lead_props:
		assert_true(not (ls["prop"]["enum"] as Array).has(p), "lead prop kept out: " + p)
