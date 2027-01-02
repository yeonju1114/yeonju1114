# Role: Unit tests for MissionLog (docs/MODULE_SPECS.md section 10)
# Usage: run via tests/run_tests.gd
# Author: YeonJu / Version : 1.0
extends TestBase


func _setup() -> Dictionary:
	var def := {"id": "mod_a", "size": {"w": 1, "h": 1}, "deco_spots": 0, "slots_by_level": [2], "unlock_chapter": 1}
	var layout := ShipLayout.new(1, 1, 1)
	var a: int = layout.place_module(def, 0, 0)["instance_id"]
	layout.assign_crew("crew_room", a)
	layout.assign_expedition("crew_x")
	layout.assign_expedition("crew_y")
	var roster := CrewRoster.from_layout(layout)
	return {"layout": layout, "roster": roster}


func test_start_and_finish() -> void:
	var ml := MissionLog.new()
	assert_eq(ml.start("mission_a", ["crew_x"], 100, 160), MissionLog.OK, "start")
	assert_eq(ml.start("mission_b", ["crew_x"], 100, 160), MissionLog.ERR_CREW_BUSY, "crew busy")
	assert_eq(ml.start("mission_b", [], 100, 160), MissionLog.ERR_BAD_MISSION, "no crew")
	assert_eq(ml.start("mission_b", ["crew_y"], 100, 90), MissionLog.ERR_BAD_MISSION, "end before start")
	assert_eq(ml.start("mission_b", ["crew_y", "crew_y"], 100, 160), MissionLog.ERR_BAD_MISSION, "crew twice")
	assert_eq(ml.start("", ["crew_y"], 100, 160), MissionLog.ERR_BAD_MISSION, "empty id")
	assert_eq(ml.busy_crew(), {"crew_x": 0}, "busy")
	assert_eq(ml.set_outcome(0, "success"), MissionLog.OK, "outcome")
	assert_eq(ml.set_outcome(0, "won"), MissionLog.ERR_BAD_MISSION, "unknown outcome")
	assert_eq(ml.set_outcome(5, "success"), MissionLog.ERR_NO_MISSION, "bad index")
	var done := ml.finish(0)
	assert_eq(done["mission_id"], "mission_a", "finished entry")
	assert_eq(done["outcome"], "success", "outcome kept")
	assert_eq(ml.active.size(), 0, "removed")
	assert_eq(ml.finish(0), {}, "nothing left")


func test_records() -> void:
	var ml := MissionLog.new()
	ml.record_clear("mission_a")
	ml.record_clear("mission_a")
	ml.add_story_flag("ch2_clear")
	assert_eq(ml.clear_count("mission_a"), 2, "clear count")
	assert_eq(ml.clear_count("mission_b"), 0, "never cleared")
	assert_true(ml.has_story_flag("ch2_clear"), "flag")
	assert_eq(ml.add_to_queue(""), MissionLog.ERR_BAD_MISSION, "empty queue id")


func test_validate_against_roster_and_layout() -> void:
	var s := _setup()
	var ml := MissionLog.new()
	ml.start("mission_a", ["crew_x", "crew_y"], 100, 200)
	assert_eq(ml.validate(s["roster"], s["layout"]), MissionLog.OK, "ok")
	var not_owned := MissionLog.new()
	not_owned.start("mission_a", ["crew_ghost"], 100, 200)
	assert_eq(not_owned.validate(s["roster"], s["layout"]), MissionLog.ERR_NOT_OWNED, "not owned")
	var in_room := MissionLog.new()
	in_room.start("mission_a", ["crew_room"], 100, 200)
	assert_eq(in_room.validate(s["roster"], s["layout"]), MissionLog.ERR_NOT_ON_EXPEDITION, "crew works in a room")
	var twice := MissionLog.new()
	twice.active = [
		{"mission_id": "m1", "crew": ["crew_x"], "start_unix": 0, "end_unix": 1, "outcome": ""},
		{"mission_id": "m2", "crew": ["crew_x"], "start_unix": 0, "end_unix": 1, "outcome": ""},
	]
	assert_eq(twice.validate(s["roster"], s["layout"]), MissionLog.ERR_CREW_BUSY, "crew on two missions")


func test_dict_roundtrip() -> void:
	var ml := MissionLog.new()
	ml.add_to_queue("mission_q1")
	ml.add_to_queue("mission_q2")
	ml.start("mission_a", ["crew_x", "crew_y"], 100, 280)
	ml.set_outcome(0, "great")
	ml.record_clear("mission_b")
	ml.add_story_flag("ch2_clear")
	ml.add_story_flag("ch1_clear")
	var loaded := MissionLog.from_dict(JSON.parse_string(JSON.stringify(ml.to_dict())))
	assert_true(loaded != null, "loaded")
	assert_eq(JSON.stringify(loaded.to_dict()), JSON.stringify(ml.to_dict()), "same dict")
	assert_eq(loaded.active[0]["end_unix"], 280, "end_unix is int")
	assert_eq(loaded.to_dict()["story_flags"], ["ch1_clear", "ch2_clear"], "flags sorted")


func test_from_dict_rejects_bad_data() -> void:
	var base := MissionLog.new().to_dict()
	assert_true(MissionLog.from_dict(base) != null, "empty ok")
	for key in ["queue", "active", "cleared", "story_flags"]:
		var d: Dictionary = base.duplicate(true)
		d.erase(key)
		assert_eq(MissionLog.from_dict(d), null, "missing " + key)
	var entry := {"mission_id": "m", "crew": ["c"], "start_unix": 1, "end_unix": 2, "outcome": ""}
	var bad_entries := [
		{"crew": ["c"], "start_unix": 1, "end_unix": 2, "outcome": ""},
		{"mission_id": "m", "crew": "c", "start_unix": 1, "end_unix": 2, "outcome": ""},
		{"mission_id": "m", "crew": [3], "start_unix": 1, "end_unix": 2, "outcome": ""},
		{"mission_id": "m", "crew": ["c"], "end_unix": 2, "outcome": ""},
		{"mission_id": "m", "crew": ["c"], "start_unix": 1, "end_unix": 2.5, "outcome": ""},
		{"mission_id": "m", "crew": ["c"], "start_unix": 1, "end_unix": 2},
	]
	for i in bad_entries.size():
		var d: Dictionary = base.duplicate(true)
		d["active"] = [bad_entries[i]]
		assert_eq(MissionLog.from_dict(d), null, "bad entry %d" % i)
	var ok: Dictionary = base.duplicate(true)
	ok["active"] = [entry]
	assert_true(MissionLog.from_dict(ok) != null, "good entry")
	var bad_clear: Dictionary = base.duplicate(true)
	bad_clear["cleared"] = {"m": 0}
	assert_eq(MissionLog.from_dict(bad_clear), null, "zero clear count")
	var bad_flag: Dictionary = base.duplicate(true)
	bad_flag["story_flags"] = [""]
	assert_eq(MissionLog.from_dict(bad_flag), null, "empty flag")
