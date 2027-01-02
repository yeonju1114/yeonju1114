# Role: Unit tests for the Game autoload's start/save logic (no frames; docs/MODULE_SPECS.md section 8)
# Usage: run via tests/run_tests.gd
# Author: YeonJu / Version : 1.0
extends TestBase

const GameScript := preload("res://scripts/game/game.gd")


func _test_dir() -> String:
	return "user://test_game_%d_%d/" % [Time.get_ticks_usec(), randi()]


# WARNING: deletes files. Only removes the per-test folder created by _test_dir().
func _cleanup(dir: String) -> void:
	if not DirAccess.dir_exists_absolute(dir):
		return
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir + f)
	DirAccess.remove_absolute(dir)


func _game(dir: String, now: int) -> Node:
	var g: Node = GameScript.new()
	g.start(dir, now)
	return g


func test_start_without_save_is_new_game() -> void:
	var dir := _test_dir()
	var g := _game(dir, 1000)
	assert_eq(g.load_source, "new", "source")
	assert_true(g.save_enabled, "save enabled")
	assert_eq(g.load_error, SaveGame.OK, "no load error")
	assert_near(g.state.get_amount("scrap").to_float(), 50.0, 0.0001, "start scrap")
	g.free()
	_cleanup(dir)


func test_save_then_load_applies_offline() -> void:
	var dir := _test_dir()
	var g := _game(dir, 1000)
	var hull := ShipZones.bounds(g.state.layout.hull_cells())
	g.state.build_module("module_scrap_yard", hull.position.x + 1, hull.position.y)
	assert_eq(g.save_now(1000), SaveGame.OK, "save")
	g.free()
	var g2 := _game(dir, 1100)
	assert_eq(g2.load_source, "main", "source")
	# scrap_yard 1.0/s, 100 s offline, efficiency 0.5 -> 50 (50 start - 20 cost + 50)
	# plus one neutral voyage due at 1090: cargo 16 hull (5x2 + bridge 2x2 + engine room 1x2) x 10 x 0.6 = 96 scrap
	assert_near(g2.state.get_amount("scrap").to_float(), 176.0, 0.0001, "offline production + one voyage")
	assert_eq(int(g2.offline_summary["voyages"]), 1, "voyage counted in the offline summary")
	g2.free()
	_cleanup(dir)


func test_advance_autosaves_after_interval() -> void:
	var dir := _test_dir()
	var g := _game(dir, 1000)
	g.advance(GameScript.AUTOSAVE_SEC - 1.0, 1029)
	assert_true(not FileAccess.file_exists(dir + SaveGame.MAIN_FILE), "not yet")
	g.advance(1.0, 1030)
	assert_true(FileAccess.file_exists(dir + SaveGame.MAIN_FILE), "autosaved")
	g.free()
	_cleanup(dir)


func test_corrupt_save_disables_saving() -> void:
	var dir := _test_dir()
	DirAccess.make_dir_recursive_absolute(dir)
	var f := FileAccess.open(dir + SaveGame.MAIN_FILE, FileAccess.WRITE)
	f.store_string("{broken")
	f.close()
	var g := _game(dir, 1000)
	assert_eq(g.load_source, "new", "falls back to new game")
	assert_true(not g.save_enabled, "saving disabled so the broken file is kept")
	assert_eq(g.load_error, SaveGame.ERR_PARSE, "load error")
	assert_eq(g.save_now(1000), SaveGame.ERR_WRITE, "save refused")
	assert_eq(FileAccess.get_file_as_string(dir + SaveGame.MAIN_FILE), "{broken", "file untouched")
	g.free()
	_cleanup(dir)


func test_new_game_gets_start_pack_and_first_mission() -> void:
	var dir := _test_dir()
	var g := _game(dir, 1000)
	assert_true(g.state.crew_roster.has("crew_human_001"), "start crew")
	assert_eq(g.state.coin("route_coin"), 20, "start coins")
	assert_eq(g.state.missions.queue, ["mission_ch1_salvage"], "first mission")
	assert_eq(g.state.ship_classes.size(), 8, "ship classes attached (8 tiers)")
	assert_eq(g.offline_summary, {}, "no offline summary for a new game")
	g.free()
	_cleanup(dir)


func test_offline_summary_and_mission_return() -> void:
	var dir := _test_dir()
	var g := _game(dir, 1000)
	var hull := ShipZones.bounds(g.state.layout.hull_cells())
	assert_eq(g.state.build_module("module_scrap_yard", hull.position.x + 1, hull.position.y)["error"], GameState.OK, "yard")
	var rng := RandomNumberGenerator.new()
	assert_eq(g.state.dispatch(0, ["crew_human_001"], 1000, rng)["error"], GameState.OK, "dispatch")
	assert_eq(g.save_now(1000), SaveGame.OK, "save")
	g.free()
	var g2 := _game(dir, 1000 + 3600)
	assert_eq(g2.offline_summary["seconds"], 3600, "an hour away")
	assert_near(g2.offline_summary["gained"]["scrap"].to_float(), 1800.0, 0.0001, "1/s * 3600 * 0.5")
	assert_eq(g2.offline_summary["ready_missions"], 1, "expedition came back")
	assert_eq(g2.state.missions.queue.size(), MissionRules.QUEUE_MAX, "queue refilled while away")
	assert_eq(g2.state.claim_mission(0, 1000 + 3600)["error"], GameState.OK, "claim after load")
	g2.free()
	_cleanup(dir)


# ---- save flow (save_cloud_design.md)

class FailSaveGame extends "res://scripts/game/game.gd":
	func save_now(_now_unix: int) -> int:
		return SaveGame.ERR_WRITE   # disk full / no permission, without touching the disk


func test_migrate_copies_old_saves_once_and_keeps_them() -> void:
	var old := _test_dir()
	var new := _test_dir()
	var g := _game(old, 1000)
	assert_eq(g.save_now(1000), SaveGame.OK, "old save")
	assert_eq(g.save_now(1030), SaveGame.OK, "second save makes a backup")
	g.free()
	assert_eq(SaveGame.migrate(old, new), 2, "main + backup copied")
	assert_true(FileAccess.file_exists(old + SaveGame.MAIN_FILE), "old file kept")
	var g2 := _game(new, 1100)
	assert_eq(g2.load_source, "main", "game loads from the new folder")
	g2.free()
	assert_eq(SaveGame.migrate(old, new), 0, "never again once the new folder has a save")
	assert_eq(SaveGame.migrate(_test_dir(), _test_dir()), 0, "nothing to copy")
	assert_true(SaveGame.legacy_dir().ends_with("app_userdata/Stardust Fleet/save/"), "old Godot folder")
	_cleanup(old)
	_cleanup(new)


func test_steam_players_get_their_own_folder() -> void:
	assert_eq(GameScript.player_save_dir("user://save/", 0), "user://save/", "no Steam: shared folder")
	assert_eq(GameScript.player_save_dir("user://save/", 76561198000000001), "user://save/76561198000000001/", "Steam ID folder")
	assert_eq(GameScript.steam_id(), 0, "no GodotSteam in tests")
	assert_eq(ProjectSettings.get_setting("application/config/custom_user_dir_name"), "StardustFleet", "game-name user folder")
	assert_true(ProjectSettings.get_setting("application/config/use_custom_user_dir"), "custom user dir on")


func test_saved_tag_only_after_player_actions() -> void:
	var dir := _test_dir()
	var g := _game(dir, 1000)
	var hits := [0]
	g.saved_after_action.connect(func() -> void: hits[0] += 1)
	g.save_now(1000)
	assert_eq(hits[0], 0, "autosave alone shows nothing")
	g.player_acted = true
	g.save_now(1030)
	assert_eq(hits[0], 1, "save after a click shows 'saved'")
	assert_true(not g.player_acted, "flag cleared")
	g.free()
	_cleanup(dir)


func test_close_with_failed_save_asks_first() -> void:
	var dir := _test_dir()
	var g := FailSaveGame.new()
	g.start(dir, 1000)
	var errs: Array = []
	g.quit_save_failed.connect(func(e: int) -> void: errs.append(e))
	g.try_quit()
	assert_eq(errs.size(), 1, "the screen is asked instead of quitting")
	assert_true(int(errs[0]) != SaveGame.OK, "with the save error")
	g.free()
	_cleanup(dir)


func test_future_save_time_gives_no_offline_reward() -> void:
	var dir := _test_dir()
	var g := _game(dir, 1000)
	var hull := ShipZones.bounds(g.state.layout.hull_cells())
	g.state.build_module("module_scrap_yard", hull.position.x + 1, hull.position.y)
	g.save_now(50000)   # another PC's clock ran fast
	g.free()
	var g2 := _game(dir, 1000)
	assert_eq(int(g2.offline_summary["seconds"]), 0, "no offline time")
	assert_near(g2.state.get_amount("scrap").to_float(), 30.0, 0.0001, "nothing gained (50 start - 20 cost)")
	g2.free()
	_cleanup(dir)
