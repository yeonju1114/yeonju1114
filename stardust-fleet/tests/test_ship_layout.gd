# Role: Unit tests for ShipLayout (rules in docs/MODULE_SPECS.md section 3)
# Usage: run via tests/run_tests.gd
# Author: YeonJu / Version : 1.0
extends TestBase


func _defs() -> Dictionary:
	return {
		"mod_a": {"id": "mod_a", "size": {"w": 2, "h": 1}, "deco_spots": 2, "slots_by_level": [2, 3], "unlock_chapter": 1},
		"mod_b": {"id": "mod_b", "size": {"w": 1, "h": 1}, "deco_spots": 1, "slots_by_level": [1], "unlock_chapter": 1},
		"mod_late": {"id": "mod_late", "size": {"w": 1, "h": 1}, "deco_spots": 1, "slots_by_level": [2], "unlock_chapter": 4},
	}


func _layout() -> ShipLayout:
	return ShipLayout.new(4, 2, 1)


func test_place_inside_grid() -> void:
	var layout := _layout()
	var r: Dictionary = layout.place_module(_defs()["mod_a"], 2, 1)
	assert_eq(r["error"], ShipLayout.OK, "error")
	assert_eq(r["instance_id"], 1, "first instance id")


func test_place_out_of_grid() -> void:
	var layout := _layout()
	assert_eq(layout.can_place(_defs()["mod_a"], 3, 0), ShipLayout.ERR_OUT_OF_GRID, "right edge")
	assert_eq(layout.can_place(_defs()["mod_b"], 0, 2), ShipLayout.ERR_OUT_OF_GRID, "bottom edge")
	assert_eq(layout.can_place(_defs()["mod_b"], -1, 0), ShipLayout.ERR_OUT_OF_GRID, "negative")


func test_place_overlap() -> void:
	var layout := _layout()
	layout.place_module(_defs()["mod_a"], 0, 0)
	assert_eq(layout.can_place(_defs()["mod_b"], 1, 0), ShipLayout.ERR_OVERLAP, "overlap")
	assert_eq(layout.can_place(_defs()["mod_b"], 2, 0), ShipLayout.OK, "adjacent ok")


func test_place_locked_chapter() -> void:
	var layout := _layout()
	assert_eq(layout.can_place(_defs()["mod_late"], 0, 0), ShipLayout.ERR_LOCKED)


func test_resize_grid_keeps_rooms_and_rejects_shrink() -> void:
	var layout := _layout()
	var id: int = layout.place_module(_defs()["mod_a"], 2, 1)["instance_id"]
	assert_eq(layout.resize_grid(5, 3, 2), ShipLayout.OK, "expand")
	var m: Dictionary = layout.get_module(id)
	assert_eq([m["col"], m["row"]], [2, 1], "position kept")
	assert_eq(layout.resize_grid(4, 3, 2), ShipLayout.ERR_SHRINK, "shrink cols")


func test_decoration_spot_rules() -> void:
	var layout := _layout()
	var id: int = layout.place_module(_defs()["mod_a"], 0, 0)["instance_id"]
	assert_eq(layout.place_decoration(id, 0, "deco_lamp_01"), ShipLayout.OK, "spot 0")
	assert_eq(layout.place_decoration(id, 1, "deco_lamp_01"), ShipLayout.OK, "same deco id allowed")
	assert_eq(layout.place_decoration(id, 2, "deco_plant_01"), ShipLayout.ERR_BAD_SPOT, "spot out of range")
	assert_eq(layout.place_decoration(id, 0, "deco_plant_01"), ShipLayout.ERR_SPOT_TAKEN, "spot taken")
	assert_eq(layout.place_decoration(99, 0, "deco_plant_01"), ShipLayout.ERR_NO_MODULE, "no module")
	assert_eq(layout.remove_decoration(id, 0), "deco_lamp_01", "removed id")
	assert_eq(layout.room_decorations(id), ["deco_lamp_01"], "remaining")


func test_crew_slots_full() -> void:
	var layout := _layout()
	var id: int = layout.place_module(_defs()["mod_b"], 0, 0)["instance_id"]
	assert_eq(layout.assign_crew("crew_1", id), ShipLayout.OK, "first")
	assert_eq(layout.assign_crew("crew_2", id), ShipLayout.ERR_SLOTS_FULL, "over slots")


func test_crew_slots_follow_module_level() -> void:
	var layout := _layout()
	var id: int = layout.place_module(_defs()["mod_a"], 0, 0)["instance_id"]
	layout.assign_crew("crew_1", id)
	layout.assign_crew("crew_2", id)
	assert_eq(layout.assign_crew("crew_3", id), ShipLayout.ERR_SLOTS_FULL, "level 1 = 2 slots")
	layout.set_module_level(id, 2)
	assert_eq(layout.assign_crew("crew_3", id), ShipLayout.OK, "level 2 = 3 slots")
	assert_eq(layout.room_crew(id), ["crew_1", "crew_2", "crew_3"], "order kept")


func test_crew_exclusive_assignment() -> void:
	var layout := _layout()
	var a: int = layout.place_module(_defs()["mod_a"], 0, 0)["instance_id"]
	var b: int = layout.place_module(_defs()["mod_b"], 2, 0)["instance_id"]
	layout.assign_crew("crew_1", a)
	assert_eq(layout.assign_crew("crew_1", b), ShipLayout.ERR_CREW_BUSY, "room to room")
	assert_eq(layout.assign_expedition("crew_1"), ShipLayout.ERR_CREW_BUSY, "room to expedition")
	layout.assign_expedition("crew_2")
	assert_eq(layout.assign_crew("crew_2", b), ShipLayout.ERR_CREW_BUSY, "expedition to room")
	layout.unassign_crew("crew_2")
	assert_eq(layout.assign_crew("crew_2", b), ShipLayout.OK, "after unassign")


func test_remove_module_frees_decorations_and_crew() -> void:
	var layout := _layout()
	var id: int = layout.place_module(_defs()["mod_a"], 0, 0)["instance_id"]
	layout.place_decoration(id, 0, "deco_lamp_01")
	layout.assign_crew("crew_1", id)
	var r: Dictionary = layout.remove_module(id)
	assert_eq(r["error"], ShipLayout.OK, "error")
	assert_eq(r["freed_decorations"], ["deco_lamp_01"], "freed decorations")
	assert_eq(layout.assign_crew("crew_1", 99), ShipLayout.ERR_NO_MODULE, "module gone")
	assert_eq(layout.assign_expedition("crew_1"), ShipLayout.OK, "crew freed")
	assert_eq(layout.can_place(_defs()["mod_a"], 0, 0), ShipLayout.OK, "cells freed")


func test_save_roundtrip_through_json() -> void:
	var layout := _layout()
	var a: int = layout.place_module(_defs()["mod_a"], 0, 0)["instance_id"]
	var b: int = layout.place_module(_defs()["mod_b"], 3, 1)["instance_id"]
	layout.set_module_level(a, 2)
	layout.place_decoration(a, 1, "deco_sofa_01")
	layout.place_decoration(b, 0, "deco_plant_01")
	layout.assign_crew("crew_1", a)
	layout.assign_crew("crew_2", b)
	layout.assign_expedition("crew_3")
	var saved := JSON.stringify(layout.to_dict())
	var loaded := ShipLayout.from_dict(JSON.parse_string(saved), _defs())
	assert_true(loaded != null, "loaded")
	if loaded == null:
		return
	assert_eq(JSON.stringify(loaded.to_dict()), saved, "roundtrip")
	var c: int = loaded.place_module(_defs()["mod_b"], 2, 0)["instance_id"]
	assert_eq(c, 3, "instance ids continue after load")


func test_load_unknown_module_returns_null() -> void:
	var layout := _layout()
	layout.place_module(_defs()["mod_a"], 0, 0)
	var defs := _defs()
	defs.erase("mod_a")
	assert_true(ShipLayout.from_dict(layout.to_dict(), defs) == null)


func _saved_layout() -> Dictionary:
	var layout := _layout()
	var a: int = layout.place_module(_defs()["mod_a"], 0, 0)["instance_id"]
	layout.place_decoration(a, 1, "deco_lamp_01")
	layout.assign_crew("crew_1", a)
	return layout.to_dict()


func test_validate_ok() -> void:
	var loaded := ShipLayout.from_dict(_saved_layout(), _defs())
	assert_eq(loaded.validate(), ShipLayout.OK)


func test_validate_overlap_and_out_of_grid() -> void:
	var d := _saved_layout()
	d["modules"].append({"instance": 2, "id": "mod_b", "col": 1, "row": 0, "level": 1})
	assert_eq(ShipLayout.from_dict(d, _defs()).validate(), ShipLayout.ERR_OVERLAP, "overlap")
	d = _saved_layout()
	d["modules"].append({"instance": 2, "id": "mod_b", "col": 4, "row": 0, "level": 1})
	assert_eq(ShipLayout.from_dict(d, _defs()).validate(), ShipLayout.ERR_OUT_OF_GRID, "out of grid")


func test_validate_slots_full() -> void:
	var d := _saved_layout()
	d["crew"].append({"crew_id": "crew_2", "instance": 1})
	d["crew"].append({"crew_id": "crew_3", "instance": 1})
	assert_eq(ShipLayout.from_dict(d, _defs()).validate(), ShipLayout.ERR_SLOTS_FULL)


func test_validate_bad_spot_and_missing_module() -> void:
	var d := _saved_layout()
	d["decorations"].append({"instance": 1, "spot": 5, "deco_id": "deco_plant_01"})
	assert_eq(ShipLayout.from_dict(d, _defs()).validate(), ShipLayout.ERR_BAD_SPOT, "bad spot")
	d = _saved_layout()
	d["crew"].append({"crew_id": "crew_9", "instance": 7})
	assert_eq(ShipLayout.from_dict(d, _defs()).validate(), ShipLayout.ERR_NO_MODULE, "crew in missing module")


func test_instance_ids_sorted() -> void:
	var layout := ShipLayout.new(4, 2, 1)
	var def := {"id": "m", "size": {"w": 1, "h": 1}, "unlock_chapter": 1}
	var a: int = layout.place_module(def, 0, 0)["instance_id"]
	var b: int = layout.place_module(def, 1, 0)["instance_id"]
	var c: int = layout.place_module(def, 2, 0)["instance_id"]
	layout.remove_module(b)
	assert_eq(layout.instance_ids(), [a, c])


# ---------------------------------------------------------------- hull building (design.md 3-5)

func test_new_layout_is_full_hull() -> void:
	var layout := _layout()
	assert_eq(layout.hull_count(), 8, "4x2 all hull")
	assert_true(layout.is_hull(3, 1), "corner is hull")


func test_rooms_need_hull() -> void:
	var layout := ShipLayout.new(6, 3, 1)
	layout.set_hull_rect(0, 0, 4, 2)
	assert_eq(layout.hull_count(), 8, "start hull 4x2")
	assert_eq(layout.can_place(_defs()["mod_a"], 3, 0), ShipLayout.ERR_NO_HULL, "half on frame")
	assert_eq(layout.can_place(_defs()["mod_b"], 0, 2), ShipLayout.ERR_NO_HULL, "frame row")
	assert_eq(layout.can_place(_defs()["mod_a"], 2, 1), ShipLayout.OK, "inside hull")


func test_build_hull_rules() -> void:
	var layout := ShipLayout.new(6, 3, 1)
	layout.set_hull_rect(0, 0, 4, 2)
	assert_eq(layout.can_build_hull(4, 0), ShipLayout.OK, "right of hull")
	assert_eq(layout.can_build_hull(0, 2), ShipLayout.OK, "below hull")
	assert_eq(layout.can_build_hull(5, 0), ShipLayout.ERR_NOT_ADJACENT, "gap")
	assert_eq(layout.can_build_hull(1, 1), ShipLayout.ERR_HULL_EXISTS, "already hull")
	assert_eq(layout.can_build_hull(6, 0), ShipLayout.ERR_OUT_OF_GRID, "outside frame")
	assert_eq(layout.build_hull(4, 0), ShipLayout.OK, "build")
	assert_eq(layout.can_build_hull(5, 0), ShipLayout.OK, "now adjacent")
	assert_eq(layout.hull_count(), 9, "9 cells")
	assert_eq(layout.can_place(_defs()["mod_a"], 3, 0), ShipLayout.OK, "room fits on new hull")


func test_hull_survives_resize_and_save() -> void:
	var layout := ShipLayout.new(6, 3, 1)
	layout.set_hull_rect(0, 0, 4, 2)
	layout.build_hull(4, 1)
	assert_eq(layout.resize_grid(8, 3, 2), ShipLayout.OK, "grow frame")
	assert_eq(layout.hull_count(), 9, "hull unchanged by resize")
	assert_true(not layout.is_hull(7, 2), "new frame is empty")
	var d := layout.to_dict()
	var copy := ShipLayout.from_dict(JSON.parse_string(JSON.stringify(d)), _defs())
	assert_eq(copy.hull_cells(), layout.hull_cells(), "hull round trip")
	assert_eq(copy.validate(), ShipLayout.OK, "valid")


func test_old_save_without_hull_is_full_grid() -> void:
	var copy := ShipLayout.from_dict({"cols": 4, "rows": 2, "chapter": 1, "next_id": 1}, _defs())
	assert_eq(copy.hull_count(), 8, "full grid")


func test_validate_rejects_room_off_hull() -> void:
	var layout := _layout()
	layout.place_module(_defs()["mod_b"], 3, 1)
	var d := layout.to_dict()
	d["hull"] = [[0, 0]]
	assert_eq(ShipLayout.from_dict(d, _defs()).validate(), ShipLayout.ERR_NO_HULL, "room off hull")
	d["hull"] = [[9, 9]]
	assert_eq(ShipLayout.from_dict(d, _defs()).validate(), ShipLayout.ERR_OUT_OF_GRID, "hull outside grid")
