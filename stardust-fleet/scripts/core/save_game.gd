# Role: Save/load of game state as checksummed JSON with 2 rotating backups (docs/MODULE_SPECS.md section 5-1)
# Usage: SaveGame.save(SaveGame.DEFAULT_DIR, state, now_unix); var r := SaveGame.load_game(SaveGame.DEFAULT_DIR, module_defs)
# Author: YeonJu / Version : 1.0
class_name SaveGame
extends RefCounted

# state = {resources: {resource_id: BigNum}, layout: ShipLayout, saved_unix: int}
# File  = {format, version, checksum, data_json}; checksum = sha256(data_json).
# The checksum detects corruption only; it is not tamper-proof.

const OK := 0
const ERR_NOT_FOUND := 1
const ERR_PARSE := 2
const ERR_FORMAT := 3
const ERR_VERSION := 4
const ERR_CHECKSUM := 5
const ERR_INVALID_LAYOUT := 6
const ERR_WRITE := 7

const FORMAT_ID := "stardust_save"
const CURRENT_VERSION := 1
const DEFAULT_DIR := "user://save/"
const MAIN_FILE := "save.json"
const BACKUP_FILES := ["save.bak1.json", "save.bak2.json"]
const TMP_FILE := "save.tmp"


static func encode(state: Dictionary, now_unix: int) -> String:
	var resources := {}
	var res: Dictionary = state.get("resources", {})
	for key in res:
		var n: BigNum = res[key]
		resources[str(key)] = {"m": n.mantissa, "e": n.exponent}
	var layout: ShipLayout = state["layout"]
	var data := {"saved_unix": now_unix, "resources": resources, "layout": layout.to_dict()}
	# sort_keys + full_precision: deterministic text, no BigNum mantissa loss.
	var data_json := JSON.stringify(data, "", true, true)
	var envelope := {
		"format": FORMAT_ID,
		"version": CURRENT_VERSION,
		"checksum": data_json.sha256_text(),
		"data_json": data_json,
	}
	return JSON.stringify(envelope)


# Returns {error, state}; state is empty on error.
static func decode(text: String, module_defs: Dictionary) -> Dictionary:
	var fail := func(code: int) -> Dictionary: return {"error": code, "state": {}}
	var parser := JSON.new()
	if parser.parse(text) != OK or typeof(parser.data) != TYPE_DICTIONARY:
		return fail.call(ERR_PARSE)
	var env: Dictionary = parser.data
	if env.get("format", "") != FORMAT_ID or not env.has("version") \
			or typeof(env.get("data_json")) != TYPE_STRING or typeof(env.get("checksum")) != TYPE_STRING:
		return fail.call(ERR_FORMAT)
	var version: int = int(env["version"])
	if version < 1 or version > CURRENT_VERSION:
		return fail.call(ERR_VERSION)
	var data_json: String = env["data_json"]
	if data_json.sha256_text() != env["checksum"]:
		return fail.call(ERR_CHECKSUM)
	var inner := JSON.new()
	if inner.parse(data_json) != OK or typeof(inner.data) != TYPE_DICTIONARY:
		return fail.call(ERR_PARSE)
	var data: Dictionary = inner.data
	var resources := {}
	var res: Dictionary = data.get("resources", {})
	for key in res:
		resources[str(key)] = BigNum.from_parts(float(res[key].get("m", 0.0)), int(res[key].get("e", 0)))
	var layout := ShipLayout.from_dict(data.get("layout", {}), module_defs)
	if layout == null or layout.validate() != ShipLayout.OK:
		return fail.call(ERR_INVALID_LAYOUT)
	return {"error": OK, "state": {
		"resources": resources, "layout": layout, "saved_unix": int(data.get("saved_unix", 0))}}


# WARNING: overwrites save files. Writes tmp, rotates main -> bak1 -> bak2, then tmp -> main.
static func save(dir: String, state: Dictionary, now_unix: int) -> int:
	DirAccess.make_dir_recursive_absolute(dir)
	var f := FileAccess.open(dir + TMP_FILE, FileAccess.WRITE)
	if f == null:
		return ERR_WRITE
	f.store_string(encode(state, now_unix))
	f.close()
	var chain: Array = [MAIN_FILE] + BACKUP_FILES
	for i in range(chain.size() - 1, 0, -1):
		if FileAccess.file_exists(dir + chain[i - 1]):
			if _replace(dir + chain[i - 1], dir + chain[i]) != OK:
				return ERR_WRITE
	return OK if _replace(dir + TMP_FILE, dir + MAIN_FILE) == OK else ERR_WRITE


# WARNING: deletes `to` before renaming (rename-over-existing behavior differs by OS).
static func _replace(from: String, to: String) -> int:
	if FileAccess.file_exists(to) and DirAccess.remove_absolute(to) != OK:
		return ERR_WRITE
	return OK if DirAccess.rename_absolute(from, to) == OK else ERR_WRITE


# Tries main, then bak1, bak2. Returns {error, state, source}; source is "main"/"bak1"/"bak2" or "".
static func load_game(dir: String, module_defs: Dictionary) -> Dictionary:
	var names: Array = [MAIN_FILE] + BACKUP_FILES
	var sources := ["main", "bak1", "bak2"]
	var first_error := ERR_NOT_FOUND
	for i in names.size():
		var path: String = dir + names[i]
		if not FileAccess.file_exists(path):
			continue
		var r := decode(FileAccess.get_file_as_string(path), module_defs)
		if r["error"] == OK:
			r["source"] = sources[i]
			return r
		if first_error == ERR_NOT_FOUND:
			first_error = r["error"]
	return {"error": first_error, "state": {}, "source": ""}
