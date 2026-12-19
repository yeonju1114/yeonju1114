# Role: Game autoload: loads data and save, runs the tick loop, autosaves every 30 s (docs/MODULE_SPECS.md section 8)
# Usage: registered as autoload "Game" in project.godot; read Game.state from scenes
# Author: YeonJu / Version : 1.0
extends Node

const AUTOSAVE_SEC := 30.0
const DATA_DIR := "res://data/"
const START_CHAPTER := 1
const DEFAULT_LOCALE := "ko"  # locale/strings.csv; a language setting comes later

var state: GameState
var load_source := ""  # "main" / "bak1" / "bak2" from SaveGame, or "new"
var save_enabled := true
var load_error := SaveGame.OK  # SaveGame error when save files exist but none loads
var _save_dir := SaveGame.DEFAULT_DIR
var _since_save := 0.0


func _ready() -> void:
	TranslationServer.set_locale(DEFAULT_LOCALE)
	start(SaveGame.DEFAULT_DIR, int(Time.get_unix_time_from_system()))
	if load_error != SaveGame.OK:
		push_error("Save files could not be loaded (error %d); autosave disabled." % load_error)


func _process(delta: float) -> void:
	advance(delta, int(Time.get_unix_time_from_system()))


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and state != null:
		save_now(int(Time.get_unix_time_from_system()))


# Loads the save in save_dir (offline reward applied) or starts a new game.
# If save files exist but none loads, saving is disabled so they are not rotated away.
func start(save_dir: String, now_unix: int) -> void:
	_save_dir = save_dir
	_since_save = 0.0
	var module_defs := load_defs("module.json", "modules")
	var crew_defs := load_defs("crew.json", "crew")
	var deco_defs := load_defs("decoration.json", "decorations")
	var r := SaveGame.load_game(save_dir, module_defs)
	if r["error"] == SaveGame.OK:
		state = GameState.from_save(r["state"], module_defs, crew_defs, deco_defs)
		state.apply_offline(int(r["state"]["saved_unix"]), now_unix)
		load_source = str(r["source"])
		save_enabled = true
		load_error = SaveGame.OK
		return
	save_enabled = r["error"] == SaveGame.ERR_NOT_FOUND
	load_error = SaveGame.OK if save_enabled else int(r["error"])
	state = GameState.new_game(module_defs, crew_defs, deco_defs, _ship_class(START_CHAPTER))
	load_source = "new"


func advance(delta: float, now_unix: int) -> void:
	state.tick(delta)
	_since_save += delta
	if _since_save >= AUTOSAVE_SEC:
		_since_save = 0.0
		save_now(now_unix)


func save_now(now_unix: int) -> int:
	if not save_enabled:
		return SaveGame.ERR_WRITE
	return SaveGame.save(_save_dir, state.to_save(), now_unix)


# id -> entry for one data/*.json array.
static func load_defs(file_name: String, array_key: String) -> Dictionary:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(DATA_DIR + file_name))
	var result := {}
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Cannot parse " + DATA_DIR + file_name)
		return result
	for entry in parsed.get(array_key, []):
		result[str(entry["id"])] = entry
	return result


func _ship_class(chapter: int) -> Dictionary:
	for entry in load_defs("ship_class.json", "ship_classes").values():
		if int(entry.get("chapter", 0)) == chapter:
			return entry
	push_error("No ship class for chapter %d" % chapter)
	return {}
