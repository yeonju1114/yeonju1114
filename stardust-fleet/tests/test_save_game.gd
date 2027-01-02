# Role: Unit tests for SaveGame (format in docs/MODULE_SPECS.md section 5-1)
# Usage: run via tests/run_tests.gd
# Author: YeonJu / Version : 1.0
extends TestBase


func _defs() -> Dictionary:
	return {
		"mod_a": {"id": "mod_a", "size": {"w": 2, "h": 1}, "deco_spots": 2, "slots_by_level": [2, 3], "unlock_chapter": 1},
		"mod_b": {"id": "mod_b", "size": {"w": 1, "h": 1}, "deco_spots": 1, "slots_by_level": [1], "unlock_chapter": 1},
	}


func _state(saved_unix: int = 1000) -> Dictionary:
	var layout := ShipLayout.new(4, 2, 1)
	var a: int = layout.place_module(_defs()["mod_a"], 0, 0)["instance_id"]
	layout.place_decoration(a, 0, "deco_lamp_01")
	layout.assign_crew("crew_1", a)
	layout.assign_expedition("crew_2")
	return {
		"resources": {"scrap": BigNum.from_float(1500.0), "ore": BigNum.from_parts(1.23456789, 42)},
		"layout": layout,
		"saved_unix": saved_unix,
	}


# Full version 2 state: owned crew with progress, decorations and coins, a mission under way.
func _state_v2(saved_unix: int = 1000) -> Dictionary:
	var state := _state(saved_unix)
	var roster := CrewRoster.from_layout(state["layout"])
	roster.add("crew_idle")
	roster.set_progress("crew_1", 12, 3456)
	var inv := Inventory.new()
	inv.add_decoration("deco_lamp_01", 3)
	inv.add_decoration("deco_plant_01", 1)
	inv.add_currency("route_coin", 25)
	var ml := MissionLog.new()
	ml.add_to_queue("mission_ch1_salvage")
	ml.start("mission_ch2_boss", ["crew_2"], 900, 1080)
	ml.set_outcome(0, "success")
	ml.record_clear("mission_ch1_salvage")
	ml.add_story_flag("ch1_clear")
	state["crew_roster"] = roster
	state["inventory"] = inv
	state["missions"] = ml
	return state


# Envelope around arbitrary data with a valid checksum (to test what is inside).
func _envelope(data: Dictionary, version: int) -> String:
	var data_json := JSON.stringify(data, "", true, true)
	return JSON.stringify({"format": SaveGame.FORMAT_ID, "version": version,
		"checksum": data_json.sha256_text(), "data_json": data_json})


# Inner data of an encoded save.
func _data(text: String) -> Dictionary:
	var env: Dictionary = JSON.parse_string(text)
	return JSON.parse_string(env["data_json"])


# Version 1 file as written before this change: resources + layout only.
func _v1_text(saved_unix: int) -> String:
	var data := _data(SaveGame.encode(_state(saved_unix), saved_unix))
	for key in ["crew_roster", "inventory", "missions"]:
		data.erase(key)
	return _envelope(data, 1)


func _test_dir() -> String:
	return "user://test_save_%d_%d/" % [Time.get_ticks_usec(), randi()]


# WARNING: deletes files. Only removes the per-test folder created by _test_dir().
func _cleanup(dir: String) -> void:
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir + f)
	DirAccess.remove_absolute(dir)


func test_encode_decode_roundtrip() -> void:
	var state := _state(1234)
	var r := SaveGame.decode(SaveGame.encode(state, 1234), _defs())
	assert_eq(r["error"], SaveGame.OK, "error")
	var loaded: Dictionary = r["state"]
	assert_eq(loaded["saved_unix"], 1234, "saved_unix")
	var scrap: BigNum = loaded["resources"]["scrap"]
	assert_near(scrap.to_float(), 1500.0, 0.0001, "scrap")
	var layout: ShipLayout = loaded["layout"]
	assert_eq(JSON.stringify(layout.to_dict()), JSON.stringify(state["layout"].to_dict()), "layout")


func test_bignum_precision() -> void:
	var r := SaveGame.decode(SaveGame.encode(_state(), 1000), _defs())
	var ore: BigNum = r["state"]["resources"]["ore"]
	assert_near(ore.mantissa, 1.23456789, 1e-9, "mantissa")
	assert_eq(ore.exponent, 42, "exponent")


func test_checksum_tamper() -> void:
	var text := SaveGame.encode(_state(), 1000).replace("\"checksum\":\"", "\"checksum\":\"0")
	assert_eq(SaveGame.decode(text, _defs())["error"], SaveGame.ERR_CHECKSUM)


func test_parse_and_format_errors() -> void:
	assert_eq(SaveGame.decode("{not json", _defs())["error"], SaveGame.ERR_PARSE, "parse")
	assert_eq(SaveGame.decode("{\"version\":1}", _defs())["error"], SaveGame.ERR_FORMAT, "format")


func test_future_version_rejected() -> void:
	var text := SaveGame.encode(_state(), 1000).replace("\"version\":3", "\"version\":4")
	assert_eq(SaveGame.decode(text, _defs())["error"], SaveGame.ERR_VERSION)


func test_invalid_layout_rejected() -> void:
	var d: Dictionary = _state()["layout"].to_dict()
	d["modules"].append({"instance": 2, "id": "mod_b", "col": 1, "row": 0, "level": 1})
	var state := _state()
	state["layout"] = ShipLayout.from_dict(d, _defs())
	assert_eq(SaveGame.decode(SaveGame.encode(state, 1000), _defs())["error"], SaveGame.ERR_INVALID_LAYOUT, "overlap")
	var defs := _defs()
	defs.erase("mod_a")
	assert_eq(SaveGame.decode(SaveGame.encode(_state(), 1000), defs)["error"], SaveGame.ERR_INVALID_LAYOUT, "unknown module")


func test_file_rotation() -> void:
	var dir := _test_dir()
	for t in [100, 200, 300]:
		assert_eq(SaveGame.save(dir, _state(t), t), SaveGame.OK, "save %d" % t)
	var expected := {SaveGame.MAIN_FILE: 300, SaveGame.BACKUP_FILES[0]: 200, SaveGame.BACKUP_FILES[1]: 100}
	for f in expected:
		var r := SaveGame.decode(FileAccess.get_file_as_string(dir + f), _defs())
		assert_eq(r["error"], SaveGame.OK, f)
		if r["error"] == SaveGame.OK:
			assert_eq(r["state"]["saved_unix"], expected[f], f)
	assert_true(not FileAccess.file_exists(dir + SaveGame.TMP_FILE), "tmp removed")
	_cleanup(dir)


func test_load_falls_back_to_backup() -> void:
	var dir := _test_dir()
	SaveGame.save(dir, _state(100), 100)
	SaveGame.save(dir, _state(200), 200)
	var f := FileAccess.open(dir + SaveGame.MAIN_FILE, FileAccess.WRITE)
	f.store_string("corrupted")
	f.close()
	var r := SaveGame.load_game(dir, _defs())
	assert_eq(r["error"], SaveGame.OK, "error")
	assert_eq(r["source"], "bak1", "source")
	if r["error"] == SaveGame.OK:
		assert_eq(r["state"]["saved_unix"], 100, "saved_unix from bak1")
	_cleanup(dir)


func test_load_all_corrupted() -> void:
	var dir := _test_dir()
	DirAccess.make_dir_recursive_absolute(dir)
	for name in [SaveGame.MAIN_FILE, SaveGame.BACKUP_FILES[0], SaveGame.BACKUP_FILES[1]]:
		var f := FileAccess.open(dir + name, FileAccess.WRITE)
		f.store_string("corrupted")
		f.close()
	var r := SaveGame.load_game(dir, _defs())
	assert_true(r["error"] != SaveGame.OK, "error")
	assert_true(r["state"].is_empty(), "no state")
	_cleanup(dir)


func test_load_not_found() -> void:
	var dir := _test_dir()
	var r := SaveGame.load_game(dir, _defs())
	assert_eq(r["error"], SaveGame.ERR_NOT_FOUND, "error")
	assert_eq(r["source"], "", "source")


func test_writes_current_version() -> void:
	var env: Dictionary = JSON.parse_string(SaveGame.encode(_state_v2(), 1000))
	assert_eq(int(env["version"]), SaveGame.CURRENT_VERSION, "version")
	assert_eq(SaveGame.CURRENT_VERSION, 3, "current version is 3")


func test_v2_roundtrip() -> void:
	var state := _state_v2()
	var r := SaveGame.decode(SaveGame.encode(state, 1000), _defs())
	assert_eq(r["error"], SaveGame.OK, "error")
	if r["error"] != SaveGame.OK:
		return
	var loaded: Dictionary = r["state"]
	for key in ["crew_roster", "inventory", "missions"]:
		assert_eq(JSON.stringify(loaded[key].to_dict()), JSON.stringify(state[key].to_dict()), key)
	assert_eq(loaded["crew_roster"].level("crew_1"), 12, "crew level")
	assert_eq(loaded["crew_roster"].get_exp("crew_1"), 3456, "crew exp")
	assert_true(loaded["crew_roster"].has("crew_idle"), "unplaced crew kept")
	assert_eq(loaded["inventory"].available_decoration(loaded["layout"], "deco_lamp_01"), 2, "available lamps")
	assert_eq(loaded["inventory"].currency("route_coin"), 25, "coins")
	assert_eq(loaded["missions"].active[0]["crew"], ["crew_2"], "mission crew")
	assert_eq(loaded["missions"].clear_count("mission_ch1_salvage"), 1, "clear record")
	assert_true(loaded["missions"].has_story_flag("ch1_clear"), "story flag")


func test_v1_save_is_converted() -> void:
	var r := SaveGame.decode(_v1_text(777), _defs())
	assert_eq(r["error"], SaveGame.OK, "error")
	if r["error"] != SaveGame.OK:
		return
	var loaded: Dictionary = r["state"]
	assert_eq(loaded["saved_unix"], 777, "saved_unix")
	assert_near(loaded["resources"]["scrap"].to_float(), 1500.0, 0.0001, "resources kept")
	assert_eq(loaded["crew_roster"].ids(), ["crew_1", "crew_2"], "placed crew become owned")
	assert_eq(loaded["crew_roster"].level("crew_1"), CrewRoster.START_LEVEL, "start level")
	assert_eq(loaded["inventory"].owned_decoration("deco_lamp_01"), 1, "placed decoration becomes owned")
	assert_eq(loaded["missions"].active.size(), 0, "no missions")
	# Re-saving writes version 2 that loads back the same.
	var again := SaveGame.decode(SaveGame.encode(loaded, 777), _defs())
	assert_eq(again["error"], SaveGame.OK, "re-save")


func test_v1_file_loads_from_disk() -> void:
	var dir := _test_dir()
	DirAccess.make_dir_recursive_absolute(dir)
	var f := FileAccess.open(dir + SaveGame.MAIN_FILE, FileAccess.WRITE)
	f.store_string(_v1_text(500))
	f.close()
	var r := SaveGame.load_game(dir, _defs())
	assert_eq(r["error"], SaveGame.OK, "error")
	assert_eq(r["source"], "main", "source")
	_cleanup(dir)


func test_v2_missing_section_rejected() -> void:
	var text := SaveGame.encode(_state_v2(), 1000)
	for key in SaveGame.DATA_KEYS_V2:
		var data := _data(text)
		data.erase(key)
		assert_eq(SaveGame.decode(_envelope(data, 2), _defs())["error"], SaveGame.ERR_MISSING_FIELD, "missing " + key)
	var data := _data(text)
	data["saved_unix"] = "soon"
	assert_eq(SaveGame.decode(_envelope(data, 2), _defs())["error"], SaveGame.ERR_MISSING_FIELD, "bad saved_unix")


func test_v2_bad_sections_rejected() -> void:
	var text := SaveGame.encode(_state_v2(), 1000)
	var cases := [
		["crew_roster", {"crew": [{"crew_id": "crew_1", "level": 0, "exp": 0}]}, SaveGame.ERR_INVALID_CREW],
		["crew_roster", "broken", SaveGame.ERR_INVALID_CREW],
		["inventory", {"decorations": {"deco_lamp_01": -1}, "currencies": {}}, SaveGame.ERR_INVALID_INVENTORY],
		["missions", {"queue": [], "active": [{"mission_id": "m"}], "cleared": {}, "story_flags": []},
			SaveGame.ERR_INVALID_MISSIONS],
		["resources", {"scrap": 5}, SaveGame.ERR_INVALID_RESOURCES],
		["resources", {"scrap": {"m": "1", "e": 0}}, SaveGame.ERR_INVALID_RESOURCES],
		["layout", [], SaveGame.ERR_INVALID_LAYOUT],
	]
	for c in cases:
		var data := _data(text)
		data[c[0]] = c[1]
		assert_eq(SaveGame.decode(_envelope(data, 2), _defs())["error"], c[2], "%s = %s" % [c[0], str(c[1])])


func test_v2_cross_checks() -> void:
	var text := SaveGame.encode(_state_v2(), 1000)
	var data := _data(text)
	data["crew_roster"]["crew"] = data["crew_roster"]["crew"].filter(func(e): return e["crew_id"] != "crew_1")
	assert_eq(SaveGame.decode(_envelope(data, 2), _defs())["error"], SaveGame.ERR_INVALID_CREW, "placed crew not owned")
	data = _data(text)
	data["inventory"]["decorations"] = {}
	assert_eq(SaveGame.decode(_envelope(data, 2), _defs())["error"], SaveGame.ERR_INVALID_INVENTORY, "placed deco not owned")
	data = _data(text)
	data["missions"]["active"][0]["crew"] = ["crew_1"]
	assert_eq(SaveGame.decode(_envelope(data, 2), _defs())["error"], SaveGame.ERR_INVALID_MISSIONS, "mission crew works in a room")


func test_save_refuses_invalid_state() -> void:
	var dir := _test_dir()
	assert_eq(SaveGame.save(dir, _state_v2(100), 100), SaveGame.OK, "first save")
	var bad := _state_v2(200)
	bad["inventory"] = Inventory.new()
	assert_eq(SaveGame.save(dir, bad, 200), SaveGame.ERR_INVALID_INVENTORY, "refused")
	var r := SaveGame.load_game(dir, _defs())
	assert_eq(r["source"], "main", "main untouched")
	if r["error"] == SaveGame.OK:
		assert_eq(r["state"]["saved_unix"], 100, "previous save kept")
	assert_true(not FileAccess.file_exists(dir + SaveGame.BACKUP_FILES[0]), "no rotation")
	_cleanup(dir)


func test_v3_progress_roundtrip() -> void:
	var state := _state_v2()
	state["progress"] = {"summon_since_hero": 4, "summon_since_legend": 17, "summons": 30,
		"next_mission_unix": 1234, "ship_tier": 2, "voyage_role": 2, "next_voyage_unix": 999, "notoriety": 5, "voyages": 7,
		"system_at": 3, "travel_to": 4, "arrive_unix": 1500, "rep_union": 136, "rep_colony": 0, "rep_authority": 101,
		"rep_company": 0, "rep_rift": 0, "rep_raven": 61, "rep_pirate": 1, "control_unix": 86400, "war_next_unix": 259200, "tutorial_step": 4,
		"end_pioneer": 12, "end_merchant": 7, "end_guardian": 3, "sectors_seen": 14, "trade_voyages": 9, "toll_total": 2500, "ending": 2, "route_coords": 7, "wr_long_sleep": 2}
	for k in SaveGame.PROGRESS_DEFAULTS:
		if not state["progress"].has(k):
			state["progress"][k] = SaveGame.PROGRESS_DEFAULTS[k]
	var r := SaveGame.decode(SaveGame.encode(state, 1000), _defs())
	assert_eq(r["error"], SaveGame.OK, "error")
	if r["error"] == SaveGame.OK:
		assert_eq(r["state"]["progress"], state["progress"], "progress kept (galaxy v3.8 keys too)")


func test_progress_without_voyage_keys_gets_defaults() -> void:
	var state := _state_v2()
	state["progress"] = {"summon_since_hero": 1, "summon_since_legend": 2, "summons": 3, "next_mission_unix": 4}
	var r := SaveGame.decode(SaveGame.encode(state, 1000), _defs())
	assert_eq(r["error"], SaveGame.OK, "older progress still loads")
	if r["error"] == SaveGame.OK:
		assert_eq([r["state"]["progress"]["ship_tier"], r["state"]["progress"]["voyage_role"]], [0, 0], "defaults")


func test_v2_file_gets_default_progress() -> void:
	var data := _data(SaveGame.encode(_state_v2(), 1000))
	data.erase("progress")
	var r := SaveGame.decode(_envelope(data, 2), _defs())
	assert_eq(r["error"], SaveGame.OK, "v2 loads")
	if r["error"] == SaveGame.OK:
		assert_eq(r["state"]["progress"], SaveGame.PROGRESS_DEFAULTS, "default progress")


func test_v3_bad_progress_rejected() -> void:
	var text := SaveGame.encode(_state_v2(), 1000)
	var missing := _data(text)
	missing.erase("progress")
	assert_eq(SaveGame.decode(_envelope(missing, 3), _defs())["error"], SaveGame.ERR_MISSING_FIELD, "missing")
	for bad in ["x", {"summon_since_hero": -1, "summon_since_legend": 0, "summons": 0, "next_mission_unix": 0},
			{"summon_since_hero": 0}]:
		var data := _data(text)
		data["progress"] = bad
		assert_eq(SaveGame.decode(_envelope(data, 3), _defs())["error"], SaveGame.ERR_INVALID_PROGRESS, str(bad))
