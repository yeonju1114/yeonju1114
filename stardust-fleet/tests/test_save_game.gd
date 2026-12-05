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
	var text := SaveGame.encode(_state(), 1000).replace("\"version\":1", "\"version\":2")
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
