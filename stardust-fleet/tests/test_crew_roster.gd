# Role: Unit tests for CrewRoster (docs/MODULE_SPECS.md section 10)
# Usage: run via tests/run_tests.gd
# Author: YeonJu / Version : 1.0
extends TestBase


func _defs() -> Dictionary:
	return {"mod_a": {"id": "mod_a", "size": {"w": 1, "h": 1}, "deco_spots": 1, "slots_by_level": [2], "unlock_chapter": 1}}


func test_add_and_defaults() -> void:
	var r := CrewRoster.new()
	assert_true(r.add("crew_a"), "add")
	assert_true(not r.add("crew_a"), "duplicate refused")
	assert_true(not r.add(""), "empty id refused")
	assert_true(r.has("crew_a"), "has")
	assert_eq(r.level("crew_a"), CrewRoster.START_LEVEL, "start level")
	assert_eq(r.get_exp("crew_a"), 0, "start exp")
	assert_eq(r.level("crew_missing"), CrewRoster.START_LEVEL, "unknown crew level")
	assert_eq(r.size(), 1, "size")


func test_set_progress_clamps() -> void:
	var r := CrewRoster.new()
	r.add("crew_a")
	assert_true(r.set_progress("crew_a", 99, -5), "set")
	assert_eq(r.level("crew_a"), CrewRoster.MAX_LEVEL, "level capped")
	assert_eq(r.get_exp("crew_a"), 0, "exp not negative")
	r.set_progress("crew_a", 0, 10)
	assert_eq(r.level("crew_a"), CrewRoster.START_LEVEL, "level floor")
	assert_true(not r.set_progress("crew_missing", 2, 0), "not owned")


func test_dict_roundtrip() -> void:
	var r := CrewRoster.new()
	r.add("crew_b")
	r.add("crew_a")
	r.set_progress("crew_b", 7, 123)
	var loaded := CrewRoster.from_dict(JSON.parse_string(JSON.stringify(r.to_dict())))
	assert_true(loaded != null, "loaded")
	assert_eq(loaded.ids(), ["crew_a", "crew_b"], "ids sorted")
	assert_eq(loaded.level("crew_b"), 7, "level")
	assert_eq(loaded.get_exp("crew_b"), 123, "exp")


func test_from_dict_rejects_bad_entries() -> void:
	var good := {"crew_id": "crew_a", "level": 1, "exp": 0}
	assert_true(CrewRoster.from_dict({"crew": [good]}) != null, "good")
	assert_eq(CrewRoster.from_dict({}), null, "missing list")
	assert_eq(CrewRoster.from_dict("x"), null, "not a dict")
	assert_eq(CrewRoster.from_dict({"crew": [good, good]}), null, "duplicate id")
	var cases := [
		{"level": 1, "exp": 0},
		{"crew_id": "", "level": 1, "exp": 0},
		{"crew_id": "crew_a", "exp": 0},
		{"crew_id": "crew_a", "level": 0, "exp": 0},
		{"crew_id": "crew_a", "level": CrewRoster.MAX_LEVEL + 1, "exp": 0},
		{"crew_id": "crew_a", "level": 1.5, "exp": 0},
		{"crew_id": "crew_a", "level": 1},
		{"crew_id": "crew_a", "level": 1, "exp": -1},
		{"crew_id": "crew_a", "level": "1", "exp": 0},
	]
	for i in cases.size():
		assert_eq(CrewRoster.from_dict({"crew": [cases[i]]}), null, "bad entry %d" % i)


func test_from_layout_and_covers_layout() -> void:
	var layout := ShipLayout.new(2, 1, 1)
	var a: int = layout.place_module(_defs()["mod_a"], 0, 0)["instance_id"]
	layout.assign_crew("crew_room", a)
	layout.assign_expedition("crew_away")
	var r := CrewRoster.from_layout(layout)
	assert_eq(r.ids(), ["crew_away", "crew_room"], "placed crew become owned")
	assert_true(r.covers_layout(layout), "covers")
	assert_true(not CrewRoster.new().covers_layout(layout), "empty roster does not cover")
