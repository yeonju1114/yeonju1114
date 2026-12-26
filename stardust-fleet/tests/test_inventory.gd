# Role: Unit tests for Inventory (docs/MODULE_SPECS.md section 10)
# Usage: run via tests/run_tests.gd
# Author: YeonJu / Version : 1.0
extends TestBase


func _layout() -> ShipLayout:
	var def := {"id": "mod_a", "size": {"w": 1, "h": 1}, "deco_spots": 3, "slots_by_level": [1], "unlock_chapter": 1}
	var layout := ShipLayout.new(2, 1, 1)
	var a: int = layout.place_module(def, 0, 0)["instance_id"]
	var b: int = layout.place_module(def, 1, 0)["instance_id"]
	layout.place_decoration(a, 0, "deco_lamp")
	layout.place_decoration(a, 1, "deco_lamp")
	layout.place_decoration(b, 0, "deco_plant")
	return layout


func test_decoration_counts() -> void:
	var inv := Inventory.new()
	assert_true(inv.add_decoration("deco_lamp", 3), "add")
	assert_true(not inv.add_decoration("deco_lamp", 0), "zero refused")
	assert_true(not inv.add_decoration("", 1), "empty id refused")
	assert_eq(inv.owned_decoration("deco_lamp"), 3, "owned")
	assert_eq(Inventory.placed_decoration(_layout(), "deco_lamp"), 2, "placed")
	assert_eq(inv.available_decoration(_layout(), "deco_lamp"), 1, "available = owned - placed")
	assert_eq(inv.owned_decoration("deco_none"), 0, "unknown")


func test_currency() -> void:
	var inv := Inventory.new()
	assert_true(inv.add_currency("route_coin", 5), "add")
	assert_true(not inv.add_currency("route_coin", -1), "negative refused")
	assert_true(not inv.spend_currency("route_coin", 6), "not enough")
	assert_eq(inv.currency("route_coin"), 5, "unchanged")
	assert_true(inv.spend_currency("route_coin", 5), "spend all")
	assert_eq(inv.currency("route_coin"), 0, "zero")
	assert_eq(inv.to_dict()["currencies"].size(), 0, "zero entries are dropped")


func test_covers_layout() -> void:
	var inv := Inventory.new()
	inv.add_decoration("deco_lamp", 2)
	assert_true(not inv.covers_layout(_layout()), "plant not owned")
	inv.add_decoration("deco_plant", 1)
	assert_true(inv.covers_layout(_layout()), "covered")
	var short := Inventory.new()
	short.add_decoration("deco_lamp", 1)
	short.add_decoration("deco_plant", 1)
	assert_true(not short.covers_layout(_layout()), "lamp placed twice, owned once")


func test_from_layout() -> void:
	var inv := Inventory.from_layout(_layout())
	assert_eq(inv.decoration_ids(), ["deco_lamp", "deco_plant"], "ids")
	assert_eq(inv.owned_decoration("deco_lamp"), 2, "lamp count = placements")
	assert_true(inv.covers_layout(_layout()), "covers")


func test_dict_roundtrip() -> void:
	var inv := Inventory.new()
	inv.add_decoration("deco_lamp", 4)
	inv.add_currency("signal_coin", 7)
	var loaded := Inventory.from_dict(JSON.parse_string(JSON.stringify(inv.to_dict())))
	assert_true(loaded != null, "loaded")
	assert_eq(loaded.owned_decoration("deco_lamp"), 4, "deco")
	assert_eq(loaded.currency("signal_coin"), 7, "currency")


func test_from_dict_rejects_bad_data() -> void:
	assert_true(Inventory.from_dict({"decorations": {}, "currencies": {}}) != null, "empty ok")
	assert_eq(Inventory.from_dict({"decorations": {}}), null, "missing currencies")
	assert_eq(Inventory.from_dict({"currencies": {}}), null, "missing decorations")
	assert_eq(Inventory.from_dict([]), null, "not a dict")
	assert_eq(Inventory.from_dict({"decorations": {"deco_lamp": 0}, "currencies": {}}), null, "zero count")
	assert_eq(Inventory.from_dict({"decorations": {"deco_lamp": 1.5}, "currencies": {}}), null, "fraction")
	assert_eq(Inventory.from_dict({"decorations": {}, "currencies": {"route_coin": "9"}}), null, "string amount")
	assert_eq(Inventory.from_dict({"decorations": [], "currencies": {}}), null, "wrong type")
