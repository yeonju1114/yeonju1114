# Role: Unit tests for the first 30 minutes guide (onboarding_design.md): steps, rewards, tab locks, skip, old saves, first summon
# Usage: run via tests/run_tests.gd
# Author: YeonJu / Version : 1.0
extends TestBase

const MainScreenScript := preload("res://scripts/ui/main_screen.gd")


func _defs(file: String, key: String) -> Dictionary:
	var out := {}
	for e in JSON.parse_string(FileAccess.get_file_as_string("res://data/" + file))[key]:
		out[e["id"]] = e
	return out


func _game() -> GameState:
	var g := GameState.new_game(_defs("module.json", "modules"), _defs("crew.json", "crew"), _defs("decoration.json", "decorations"),
		{"id": "class_scavenger", "chapter": 1, "grid_cols": 6, "grid_rows": 3})
	g.mission_defs = _defs("mission.json", "missions")
	g.item_defs = _defs("item.json", "items")
	g.tutorial_steps = JSON.parse_string(FileAccess.get_file_as_string("res://data/tutorial.json"))["steps"]
	g.apply_start_pack()
	return g


func _room(g: GameState, def_id: String) -> int:
	for id in g.layout.instance_ids():
		if str(g.layout.get_module(id)["id"]) == def_id:
			return id
	return 0


func test_new_game_starts_the_guide_with_tabs_locked() -> void:
	var g := _game()
	assert_eq(TutorialRules.step(g), 1, "step 1: Mochi says hello")
	assert_eq(TutorialRules.count(g), 10, "10 steps in data/tutorial.json")
	for pg in ["crew", "mission", "summon", "voyage", "shipyard", "storage", "exterior"]:
		assert_true(not TutorialRules.page_open(g, pg), pg + " locked at the start")
	assert_eq(TutorialRules.advance(g).size(), 0, "hello waits for OK")
	assert_eq(TutorialRules.advance(g, true).size(), 1, "OK moves on")
	assert_eq(TutorialRules.current(g)["id"], "scrap_yard", "then build a scrap yard")


func test_steps_follow_play_and_pay_rewards() -> void:
	var g := _game()
	TutorialRules.advance(g, true)
	var scrap := g.get_amount("scrap").to_float()
	g.build_module("module_scrap_yard", 1, 0)
	var done := TutorialRules.advance(g)
	assert_eq(done.size(), 1, "scrap yard step done")
	assert_near(g.get_amount("scrap").to_float(), scrap - 20.0 + 50.0, 0.01, "+50 scrap reward")
	assert_true(TutorialRules.page_open(g, "crew"), "crew tab opens with the assign step")
	assert_true(not TutorialRules.page_open(g, "mission"), "galaxy still locked")
	g.assign_crew("crew_human_001", _room(g, "module_scrap_yard"))
	TutorialRules.advance(g)
	assert_eq(TutorialRules.current(g)["id"], "mining", "next: mining bay")
	g.resources["scrap"] = BigNum.from_float(500.0)
	g.build_module("module_mining_bay", 3, 0)
	TutorialRules.advance(g)
	assert_eq(TutorialRules.current(g)["id"], "mission", "next: first job")
	assert_true(TutorialRules.page_open(g, "mission"), "galaxy tab open now")
	assert_eq(TutorialRules.opens(g, TutorialRules.step(g)), ["mission"], "the step names the tab it opened")


func test_several_finished_steps_pass_at_once_and_the_guide_ends() -> void:
	var g := _game()
	g.progress["tutorial_step"] = 8   # first summon
	var coins := g.coin("route_coin")
	g.progress["summons"] = 1
	var done := TutorialRules.advance(g)
	assert_eq(done.size(), 1, "summon step done")
	assert_eq(g.coin("route_coin"), coins + 10, "free summons: +10 route coins")
	g.missions.add_story_flag("ch1_clear")
	g.build_module("module_scrap_yard", 1, 0)
	g.resources["scrap"] = BigNum.from_float(9999.0)
	g.level_up(_room(g, "module_scrap_yard"))
	done = TutorialRules.advance(g)
	assert_eq(done.size(), 2, "level and boss done together")
	assert_eq(TutorialRules.step(g), TutorialRules.DONE, "guide finished")
	assert_eq(g.coin("signal_coin"), 3, "boss step gives 3 signal coins")
	assert_true(TutorialRules.page_open(g, "exterior") and TutorialRules.page_open(g, "summon"), "every tab open after the guide")


func test_skip_and_old_saves_open_everything() -> void:
	var g := _game()
	TutorialRules.skip(g)
	assert_eq(TutorialRules.step(g), TutorialRules.SKIPPED, "skipped")
	assert_true(TutorialRules.page_open(g, "summon"), "skip opens every tab")
	assert_eq(int(SaveGame.PROGRESS_DEFAULTS["tutorial_step"]), TutorialRules.SKIPPED, "an old save without the key starts skipped")
	var fresh := GameState.new_game(_defs("module.json", "modules"), _defs("crew.json", "crew"), _defs("decoration.json", "decorations"),
		{"id": "class_scavenger", "chapter": 1, "grid_cols": 4, "grid_rows": 2})
	assert_true(not TutorialRules.active(fresh), "a state without the guide data never locks tabs")


func test_first_summon_in_the_guide_is_two_stars_or_better() -> void:
	for seed in 12:
		var g := _game()
		g.progress["tutorial_step"] = 8
		g.inventory.add_currency("route_coin", 10)
		var rng := RandomNumberGenerator.new()
		rng.seed = seed
		var r := g.summon(Summon.NORMAL, rng)
		assert_true(int(r["grade"]) >= 2, "first summon at least 2 stars (seed %d)" % seed)
	var low := 0
	var g2 := _game()
	TutorialRules.skip(g2)
	g2.inventory.add_currency("route_coin", 200)
	var rng2 := RandomNumberGenerator.new()
	rng2.seed = 1
	for i in 12:
		if int(g2.summon(Summon.NORMAL, rng2)["grade"]) == 1:
			low += 1
	assert_true(low > 0, "no guarantee outside the guide")


func test_screen_locks_tabs_points_and_skips() -> void:
	var g := _game()
	g.refresh_missions(1000, RandomNumberGenerator.new())
	var s: Control = MainScreenScript.new()
	s.state = g
	(Engine.get_main_loop() as SceneTree).root.add_child(s)
	s.now_override = 1000
	s.bind(g)
	var v: TutorialView = s.get_tutorial_view()
	assert_true(v.visible, "Mochi bubble shows")
	assert_true(s.tab_locked("summon") and s.tab_locked("crew"), "tabs locked")
	s.tutorial_ack()
	g.build_module("module_scrap_yard", 1, 0)
	s.slow_refresh()
	assert_true(not s.tab_locked("crew"), "crew tab opened")
	assert_true(s.get_menu_buttons()[0].new_text != "", "new tag on the crew tab")
	s.open_page("crew")
	assert_eq(s.get_menu_buttons()[0].new_text, "", "tag gone after a visit")
	s.close_page()
	g.assign_crew("crew_human_001", _room(g, "module_scrap_yard"))
	g.resources["scrap"] = BigNum.from_float(500.0)
	g.build_module("module_mining_bay", 3, 0)
	s.slow_refresh()
	assert_eq(TutorialRules.current(g)["id"], "mission", "at the first job")
	assert_true(v.target.size != Vector2.ZERO and v.dim, "gold ring on the galaxy tab, rest dimmed")
	s.tutorial_skip()
	assert_true(not v.visible, "bubble gone after skip")
	assert_true(not s.tab_locked("summon"), "all tabs open")
	s.queue_free()


func test_quit_dialog_and_saved_tag_on_screen() -> void:
	var g := _game()
	var s: Control = MainScreenScript.new()
	s.state = g
	(Engine.get_main_loop() as SceneTree).root.add_child(s)
	s.now_override = 1000
	s.bind(g)
	s.show_saved()
	assert_true(s.saved_visible(), "'saved' shows")
	s._process(1.1)
	assert_true(not s.saved_visible(), "gone after a second")
	s.show_quit_save_failed(SaveGame.ERR_WRITE)
	assert_true(s.quit_dialog_open(), "save failed on close: dialog")
	s.quit_dialog_choose("back")
	assert_true(not s.quit_dialog_open(), "go back closes it")
	s.queue_free()
