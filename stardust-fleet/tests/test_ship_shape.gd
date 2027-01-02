# Role: Unit tests for ShipShape archetypes, frame masks, style unlocks and ship look v3.1 in GameState (ship_design.md)
# Usage: run via tests/run_tests.gd
# Author: YeonJu / Version : 1.0
extends TestBase


func _defs(file: String, key: String) -> Dictionary:
	var out := {}
	for e in JSON.parse_string(FileAccess.get_file_as_string("res://data/" + file))[key]:
		out[e["id"]] = e
	return out


func _classes() -> Array:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/ship_class.json"))["ship_classes"]


func _game() -> GameState:
	var classes := _classes()
	var g := GameState.new_game(_defs("module.json", "modules"), _defs("crew.json", "crew"),
		_defs("decoration.json", "decorations"), classes[0])
	g.ship_classes = classes
	g.part_defs = _defs("ship_part.json", "parts")
	g.apply_start_pack()
	g.fit_frame()
	return g


func test_every_tier_has_an_archetype_with_rooms() -> void:
	for tier in range(1, 9):
		var box := ShipShape.room_box(tier)
		assert_true(box.size.x > 0.0 and box.size.y > 0.0, "room blocks for tier %d" % tier)
	var kinds := {}
	for tier in range(1, 9):
		var sig: Array = []
		for b in ShipShape.blocks(tier):
			sig.append(b[0])
		kinds[str(sig)] = true
	assert_eq(kinds.size(), 8, "eight different block layouts")


func test_masks_cover_most_of_each_class_grid() -> void:
	for c in _classes():
		var tier := GameState.class_tier(c)
		var m := ShipShape.mask(tier, int(c["grid_cols"]), int(c["grid_rows"]))
		var ratio := float(m.size()) / (int(c["grid_cols"]) * int(c["grid_rows"]))
		assert_true(ratio >= 0.6, "tier %d mask ratio %.2f" % [tier, ratio])
		var before: int = {6: 154, 7: 208, 8: 270}.get(tier, 0)  # v2.2 full-grid cell counts
		assert_true(m.size() >= before * 0.95, "tier %d keeps its room count: %d" % [tier, m.size()])
	var round_ship := ShipShape.mask(6, 26, 9)
	assert_true(not round_ship.has(Vector2i(0, 0)), "sphere ship has no top-left corner")
	assert_true(round_ship.has(Vector2i(13, 4)), "sphere ship center is buildable")


func test_fit_offset_prefers_no_move_and_moves_into_shape() -> void:
	var full := ShipShape.mask(1, 10, 4)
	assert_eq(ShipShape.fit_offset(full, [Vector2i(0, 0), Vector2i(1, 0)], 10, 4), Vector2i.ZERO, "full mask keeps place")
	var m := {Vector2i(3, 2): true, Vector2i(4, 2): true}
	assert_eq(ShipShape.fit_offset(m, [Vector2i(0, 0), Vector2i(1, 0)], 10, 4), Vector2i(3, 2), "moved into mask")


func test_layout_mask_blocks_new_hull_and_shift_moves_rooms() -> void:
	var l := ShipLayout.new(6, 3, 1)
	l.set_hull_rect(0, 0, 2, 2)
	l.set_mask({Vector2i(0, 0): true, Vector2i(1, 0): true, Vector2i(0, 1): true, Vector2i(1, 1): true, Vector2i(2, 0): true})
	assert_eq(l.can_build_hull(2, 1), ShipLayout.ERR_OUT_OF_SHAPE, "outside the silhouette")
	assert_eq(l.can_build_hull(2, 0), ShipLayout.OK, "inside the silhouette")
	var def := {"id": "room", "size": {"w": 1, "h": 1}, "deco_spots": 0, "slots_by_level": [1]}
	var placed := l.place_module(def, 1, 1)
	assert_eq(placed["error"], ShipLayout.OK, "room placed")
	assert_eq(l.shift(5, 0), ShipLayout.ERR_OUT_OF_GRID, "shift past the grid refused")
	assert_eq(l.shift(2, 1), ShipLayout.OK, "shift ok")
	assert_true(l.is_hull(2, 1) and l.is_hull(3, 2) and not l.is_hull(0, 0), "hull moved")
	assert_eq([l.get_module(placed["instance_id"])["col"], l.get_module(placed["instance_id"])["row"]], [3, 2], "room moved")
	assert_eq(l.validate(), ShipLayout.OK, "still valid")


func test_buying_ships_keeps_rooms_on_hull_inside_the_shape() -> void:
	var g := _game()
	for tier in range(2, 9):
		var c := {}
		for x in g.ship_classes:
			if GameState.class_tier(x) == tier:
				c = x
		g._adopt_class(c)
		assert_eq(g.layout.validate(), ShipLayout.OK, "valid after tier %d" % tier)
		var m := ShipShape.mask(tier, g.layout.cols, g.layout.rows)
		var inside := 0
		for cell in g.layout.hull_cells():
			if m.has(cell):
				inside += 1
		assert_true(inside >= g.layout.hull_count() * 0.8, "hull mostly inside the tier %d shape" % tier)
		assert_true(g.layout.hull_count() > 0, "hull kept")


func test_styles_unlock_by_owned_races() -> void:
	assert_eq(ShipShape.unlocked_styles([]), ["patch"], "base style only")
	assert_eq(ShipShape.unlocked_styles(["android", "ether", "human"]), ["patch", "white", "vessel"], "per race")
	var g := _game()
	assert_eq(g.set_ship_style("dragon"), GameState.ERR_NO_DATA, "unknown style")
	var locked := ""
	for s in ShipShape.STYLES:
		if not g.available_styles().has(s):
			locked = s
	if not locked.is_empty():
		assert_eq(g.set_ship_style(locked), GameState.ERR_STYLE_LOCKED, "style needs that race")
	assert_eq(g.set_ship_style("patch"), GameState.OK, "base style")


func test_name_wear_and_repaint() -> void:
	var g := _game()
	assert_eq(g.set_ship_name("  Stardust  "), GameState.OK, "name set")
	assert_eq(g.outfit.ship_name, "Stardust", "trimmed")
	assert_eq(g.set_ship_name("x".repeat(OutfitRules.NAME_MAX + 1)), GameState.ERR_BAD_NAME, "too long")
	assert_eq(g.wear_state(), "new", "new ship")
	g.progress["voyages"] = OutfitRules.WEAR_USED_VOYAGES
	assert_eq(g.wear_state(), "used", "used after many voyages")
	g.outfit.wear_patches = 1
	assert_eq(g.wear_state(), "patched", "patched after a robbed voyage")
	g.resources["credit"] = BigNum.from_float(1000.0)
	assert_eq(g.repaint(), GameState.OK, "repaint")
	assert_eq(g.wear_state(), "new", "like new again")


func test_part_spots_follow_mounts() -> void:
	var g := _game()
	g.resources["credit"] = BigNum.from_float(1e9)
	var top_id := ""
	for id in g.part_defs:
		if str(g.part_defs[id]["mount"]) == "top":
			top_id = id
	g.outfit.add_item(top_id, 2)
	assert_eq(g.mount_part(top_id), GameState.OK, "mounted")
	assert_eq(g.outfit.part_spots, [-1], "automatic spot")
	assert_eq(g.set_part_spot(0, 99), GameState.ERR_BAD_SPOT, "no such hardpoint")
	assert_eq(g.set_part_spot(0, 1), GameState.OK, "spot chosen")
	if g.part_slot_count() >= 2:
		assert_eq(g.mount_part(top_id), GameState.OK, "second mounted")
		assert_eq(g.set_part_spot(1, 1), GameState.ERR_BAD_SPOT, "spot taken")
	assert_eq(g.unmount_part(0), GameState.OK, "unmounted")
	assert_eq(g.outfit.part_spots.size(), g.outfit.parts.size(), "spots follow parts")


func test_outfit_look_fields_roundtrip() -> void:
	var o := ShipOutfit.new()
	o.style = "ember"
	o.ship_name = "Ash"
	o.part_spots = [2, -1]
	o.wear_base = 4
	o.wear_patches = 1
	o.paint["lights"] = 2
	o.unlock("lights", 2)
	var back := ShipOutfit.from_dict(JSON.parse_string(JSON.stringify(o.to_dict())))
	assert_true(back != null, "parsed")
	assert_eq([back.style, back.ship_name, back.part_spots, back.wear_base, back.wear_patches, back.paint["lights"]],
		["ember", "Ash", [2, -1], 4, 1, 2], "fields kept")
	assert_eq(ShipOutfit.from_dict({"style": "dragon"}), null, "unknown style refused")
	var old := ShipOutfit.from_dict({"paint": {"hull": 1}})
	assert_eq([old.style, old.ship_name, old.paint["lights"]], ["patch", "", 0], "old saves get defaults")
