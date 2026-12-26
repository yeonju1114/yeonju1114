# Role: Unit tests for OutfitRules, ShipOutfit and GameState items / equipment / parts / paint (design.md 3-7)
# Usage: run via tests/run_tests.gd
# Author: YeonJu / Version : 1.0
extends TestBase


func _defs(file: String, key: String) -> Dictionary:
	var out := {}
	for e in JSON.parse_string(FileAccess.get_file_as_string("res://data/" + file))[key]:
		out[e["id"]] = e
	return out


func _rng(seed_value: int = 1) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	return r


func _game() -> GameState:
	var classes: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/ship_class.json"))["ship_classes"]
	var g := GameState.new_game(_defs("module.json", "modules"), _defs("crew.json", "crew"),
		_defs("decoration.json", "decorations"), classes[0])
	g.ship_classes = classes
	g.item_defs = _defs("item.json", "items")
	g.part_defs = _defs("ship_part.json", "parts")
	g.apply_start_pack()
	return g


func test_drops_follow_outcome() -> void:
	assert_eq(OutfitRules.roll_drops("raid", "fail", _rng()), {}, "failed raid drops nothing")
	var many := {}
	for k in 200:
		var d := OutfitRules.roll_drops("raid", "great", _rng(k))
		for id in d:
			assert_eq(d[id], 2, "great drops 2")
			many[id] = true
	assert_eq(many.size(), 3, "raid can drop alloy, circuit and crystal")
	var neutral := OutfitRules.roll_drops("neutral", "success", _rng(3))
	for id in neutral:
		assert_true(id in ["item_alloy_01", "item_fabric_01"], "neutral table")


func test_part_and_room_effects() -> void:
	var parts := _defs("ship_part.json", "parts")
	var fx := OutfitRules.part_effects(["part_cargo_01", "part_cargo_01", "part_turret_01", "part_engine_01"], parts)
	assert_near(fx["cargo"], 0.3, 0.0001, "two cargo pods")
	assert_near(fx["power"], 30.0, 0.0001, "turret")
	assert_eq(OutfitRules.voyage_interval(90, fx), 83, "engine -8%")
	var rooms := OutfitRules.room_effects([{"id": "module_cargo_hold", "level": 2}, {"id": "module_gun_deck", "level": 9}])
	assert_near(rooms["cargo"], 0.3, 0.0001, "hold lv2")
	assert_near(rooms["power"], 100.0, 0.0001, "gun deck capped at lv5")
	var ctx := OutfitRules.apply_to_voyage(VoyageRules.context(10, 0.0, 1, 0, 0, 0, {}), fx, rooms)
	assert_near(ctx["cargo"], 160.0, 0.0001, "100 x (1 + 0.3 + 0.3)")
	assert_near(ctx["power"], 150.0, 0.0001, "20 hull + 30 turret + 100 deck")


func test_craft_needs_workshop_and_materials() -> void:
	var g := _game()
	g.resources["credit"] = BigNum.from_float(1000.0)
	assert_eq(g.craft("item_weapon_01"), GameState.ERR_NO_WORKSHOP, "no workshop")
	g.resources["scrap"] = BigNum.from_float(500.0)
	g.resources["ore"] = BigNum.from_float(100.0)
	g.layout.add_hull_rect(0, 0, 10, 4)
	assert_eq(g.build_module("module_workshop", 0, 0)["error"], GameState.OK, "workshop built")
	assert_eq(g.craft("item_weapon_01"), GameState.ERR_COST, "no alloy")
	g.outfit.add_item("item_alloy_01", 3)
	assert_eq(g.craft("item_weapon_01"), GameState.OK, "crafted")
	assert_eq(g.outfit.owned("item_weapon_01"), 1, "pistol owned")
	assert_eq(g.outfit.owned("item_alloy_01"), 1, "2 alloy used")
	assert_near(g.get_amount("credit").to_float(), 960.0, 0.001, "40 credits")
	g.outfit.add_item("item_alloy_01", 10)
	g.outfit.add_item("item_circuit_01", 5)
	assert_eq(g.craft("item_weapon_02"), GameState.ERR_NO_WORKSHOP, "grade 2 needs workshop lv2")


func test_equipment_raises_power_and_work() -> void:
	var g := _game()
	var crew_id: String = g.crew_roster.ids()[0]
	var before := MissionRules.party_power(g.onboard_party(), "defense")
	assert_eq(g.equip_item(crew_id, "weapon", "item_weapon_01"), GameState.ERR_NOT_OWNED, "not owned")
	g.outfit.add_item("item_weapon_01")
	assert_eq(g.equip_item(crew_id, "armor", "item_weapon_01"), GameState.ERR_WRONG_SLOT, "wrong slot")
	assert_eq(g.equip_item(crew_id, "weapon", "item_weapon_01"), GameState.OK, "equipped")
	assert_near(MissionRules.party_power(g.onboard_party(), "defense"), before * 1.1, 0.001, "+10% power")
	assert_eq(g.outfit.available("item_weapon_01"), 0, "in use")
	g.outfit.add_item("item_tool_02")
	g.equip_item(crew_id, "tool", "item_tool_02")
	var yard: int = g.build_module("module_scrap_yard", 0, 0)["instance_id"]
	var plain: float = g.room_rate(yard)["rate"].to_float()
	g.assign_crew(crew_id, yard)
	var base_with_crew: float = g.room_rate(yard)["rate"].to_float()
	assert_near(g.room_work_bonus(yard), 0.1, 0.0001, "scanner +10% work")
	assert_true(base_with_crew > plain, "crew works")
	g.unequip_item(crew_id, "tool")
	assert_near(g.room_rate(yard)["rate"].to_float() * 1.1, base_with_crew, 0.001, "tool bonus removed")


func test_parts_buy_mount_and_slots() -> void:
	var g := _game()
	assert_eq(g.part_slot_count(), 2, "tier 1 has 2 slots")
	assert_eq(g.buy_part("part_turret_01"), GameState.ERR_COST, "no credits")
	g.resources["credit"] = BigNum.from_float(2000.0)
	g.outfit.add_item("item_alloy_01", 20)
	g.outfit.add_item("item_circuit_01", 5)
	assert_eq(g.buy_part("part_turret_01"), GameState.OK, "bought")
	assert_eq(g.buy_part("part_engine_01"), GameState.OK, "bought")
	assert_eq(g.buy_part("part_engine_01"), GameState.OK, "bought")
	assert_eq(g.mount_part("part_turret_01"), GameState.OK, "mounted")
	assert_eq(g.mount_part("part_turret_01"), GameState.ERR_NOT_OWNED, "only one turret")
	assert_eq(g.mount_part("part_engine_01"), GameState.OK, "mounted")
	assert_eq(g.mount_part("part_engine_01"), GameState.ERR_SLOTS_FULL, "2 slots")
	assert_eq(g.voyage_interval(), 83, "engine shortens voyages")
	var ctx := g.voyage_context()
	assert_true(float(ctx["power"]) >= 30.0, "turret power")
	assert_eq(g.unmount_part(0), GameState.OK, "removed")
	assert_eq(g.outfit.available("part_turret_01"), 1, "back in storage")


func test_paint_unlock_once() -> void:
	var g := _game()
	assert_eq(g.set_paint("hull", 2), GameState.ERR_COST, "locked, no credits")
	g.resources["credit"] = BigNum.from_float(250.0)
	assert_eq(g.set_paint("hull", 2), GameState.OK, "bought")
	assert_near(g.get_amount("credit").to_float(), 50.0, 0.001, "200 credits")
	g.set_paint("hull", 0)
	assert_eq(g.set_paint("hull", 2), GameState.OK, "owned now, free")
	assert_near(g.get_amount("credit").to_float(), 50.0, 0.001, "no second charge")
	assert_eq(g.set_paint("emblem", 9), GameState.ERR_NO_DATA, "no such emblem")


func test_voyage_drops_materials_without_changing_results() -> void:
	var g := _game()
	g.update_voyages(0, _rng(7))
	var done := g.update_voyages(VoyageRules.VOYAGE_SEC * 10, _rng(7))
	var total := 0
	for r in done:
		for id in r["items"]:
			total += int(r["items"][id])
	assert_true(total > 0, "neutral voyages found materials")
	assert_eq(g.outfit.owned("item_alloy_01") + g.outfit.owned("item_fabric_01"), total, "stored")


func test_outfit_save_roundtrip_and_old_saves() -> void:
	var g := _game()
	var crew_id: String = g.crew_roster.ids()[0]
	g.outfit.add_item("item_armor_01")
	g.outfit.add_item("part_solar_01")
	g.equip_item(crew_id, "armor", "item_armor_01")
	g.mount_part("part_solar_01")
	g.outfit.unlock("emblem", 3)
	g.outfit.paint["emblem"] = 3
	var text := SaveGame.encode(g.to_save(), 100)
	var r := SaveGame.decode(text, g.module_defs)
	assert_eq(r["error"], SaveGame.OK, "decodes")
	var o: ShipOutfit = r["state"]["outfit"]
	assert_eq(o.equipped(crew_id), {"armor": "item_armor_01"}, "equipment kept")
	assert_eq(o.parts, ["part_solar_01"], "parts kept")
	assert_eq(int(o.paint["emblem"]), 3, "paint kept")
	assert_eq(ShipOutfit.from_dict(null).parts.size(), 0, "missing outfit -> empty")
	var bad := g.outfit.to_dict()
	bad["parts"] = ["part_solar_01", "part_solar_01"]
	assert_true(not ShipOutfit.from_dict(bad).validate(g.crew_roster), "two mounted, one owned")
