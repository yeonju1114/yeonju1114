# Role: Flow tests for the main screen script with an injected GameState (no frames; docs/MODULE_SPECS.md section 9)
# Usage: run via tests/run_tests.gd
# Author: YeonJu / Version : 1.0
extends TestBase

const MainScreenScript := preload("res://scripts/ui/main_screen.gd")


func _module_defs() -> Dictionary:
	return {
		"prod": {"id": "prod", "name_key": "module.prod", "category": "production", "main_resource": "scrap",
			"main_role": "mining", "size": {"w": 2, "h": 1}, "base_per_sec": 1.0, "slots_by_level": [2, 3],
			"deco_spots": 2, "ambience_base": 0, "unlock_chapter": 1, "build_cost": {"scrap": 20}},
		"living": {"id": "living", "name_key": "module.living", "category": "living", "main_resource": null,
			"main_role": null, "size": {"w": 1, "h": 1}, "base_per_sec": 0, "slots_by_level": [0],
			"deco_spots": 3, "ambience_base": 4, "unlock_chapter": 1, "build_cost": {"scrap": 40}},
	}


func _screen() -> Control:
	var g := GameState.new_game(_module_defs(), {}, {}, {"id": "c", "chapter": 1, "grid_cols": 4, "grid_rows": 2})
	var s: Control = MainScreenScript.new()
	s.bind(g)
	return s


func _button_for(s: Control, module_id: String) -> Button:
	for b in s.get_build_buttons():
		if b.get_meta("module_id") == module_id:
			return b
	return null


func test_bind_shows_resources_and_empty_grid() -> void:
	var s := _screen()
	assert_true(s.get_resource_text().contains("50 (+0/s)"), "scrap shown: " + s.get_resource_text())
	assert_eq(s.get_cell_buttons().size(), 8, "4x2 empty cells")
	assert_eq(s.get_room_buttons().size(), 0, "no rooms")
	s.free()


func test_select_empty_cell_lists_build_options() -> void:
	var s := _screen()
	s.select_cell(0, 0)
	assert_eq(s.selected_cell, Vector2i(0, 0), "cell selected")
	assert_eq(s.selected_instance, 0, "no room selected")
	assert_eq(s.get_build_buttons().size(), 2, "two modules")
	assert_true(not _button_for(s, "prod").disabled, "prod affordable")
	assert_true(not _button_for(s, "living").disabled, "living affordable (50 >= 40)")
	s.select_cell(3, 0)
	assert_true(_button_for(s, "prod").disabled, "prod does not fit at col 3")
	s.free()


func test_build_then_level_up_flow() -> void:
	var s := _screen()
	s.select_cell(0, 0)
	assert_eq(s.build("prod"), GameState.OK, "build ok")
	assert_eq(s.status_key, "ui.ok", "status")
	assert_eq(s.get_room_buttons().size(), 1, "room drawn")
	assert_eq(s.get_cell_buttons().size(), 6, "two cells covered")
	assert_true(s.selected_instance > 0, "new room selected")
	assert_true(s.get_resource_text().contains("30 (+"), "scrap 50 - 20: " + s.get_resource_text())
	assert_true(s.get_level_up_button() != null and not s.get_level_up_button().disabled, "level up enabled (cost 22)")
	assert_eq(s.level_up_selected(), GameState.OK, "level up ok")
	assert_eq(s.state.layout.get_module(s.selected_instance)["level"], 2, "level 2")
	assert_true(s.get_level_up_button().disabled, "8 scrap < 24.2")
	assert_eq(s.level_up_selected(), GameState.ERR_COST, "cannot afford")
	assert_eq(s.status_key, "ui.err.cost", "cost status")
	s.free()


func test_select_room_cell_selects_room() -> void:
	var s := _screen()
	s.select_cell(1, 1)
	s.build("living")
	s.select_cell(0, 0)
	assert_eq(s.selected_instance, 0, "empty cell")
	s.select_cell(1, 1)
	assert_true(s.selected_instance > 0, "room selected")
	assert_eq(s.selected_cell, Vector2i(-1, -1), "no cell")
	assert_eq(s.get_build_buttons().size(), 0, "no build list for a room")
	s.free()


func test_build_without_cell_is_refused() -> void:
	var s := _screen()
	assert_eq(s.build("prod"), ShipLayout.ERR_OUT_OF_GRID, "no cell selected")
	assert_eq(s.state.layout.instance_ids(), [], "nothing built")
	s.free()


func test_refresh_after_tick_updates_resources() -> void:
	var s := _screen()
	s.select_cell(0, 0)
	s.build("prod")
	s.state.tick(10.0)
	s.refresh()
	assert_true(not s.get_resource_text().contains("30 (+"), "amount changed: " + s.get_resource_text())
	s.free()
