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
	s.state = g  # set before entering the tree so _ready does not look for the Game autoload
	(Engine.get_main_loop() as SceneTree).root.add_child(s)  # theme and fonts resolve only inside the tree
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
	assert_eq(s.status_key, "msg.built", "status")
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


func test_layout_regions_and_fixed_cell() -> void:
	var s := _screen()
	assert_eq(s.CELL, 64, "cell 64 (v1.0 32 x2)")
	assert_eq(s.grid_zoom(), 1.5, "small ship shown at the 1.5 zoom cap")
	assert_eq(s.grid_origin(), Vector2(272, 235), "4x2 grid x1.5 centered in ship view (0,32,928,598)")
	var b: Button = s.get_cell_buttons()[0]
	assert_eq(b.size, Vector2(64, 64), "empty cell size")
	s.select_cell(0, 0)
	s.build("prod")
	var room: Button = s.get_room_buttons()[0]
	assert_eq(room.size, Vector2(128, 64), "2x1 room tile")
	assert_eq(room.text, "", "no text on tile")
	assert_true(room.tooltip_text.contains("Lv1"), "name and level in tooltip: " + room.tooltip_text)
	s.free()


func test_tabs_and_bottom_menu() -> void:
	var s := _screen()
	var tabs: Array = s.get_tab_buttons()
	assert_eq(tabs.size(), 3, "three tabs")
	for t in tabs:
		assert_true(not t.disabled, "room, deco and crew tabs work in the beta")
	var menu: Array = s.get_menu_buttons()
	assert_eq(menu.size(), 8, "eight bottom tabs (art_design.md 9-3: crew first)")
	assert_eq(menu[0].get_meta("page"), "crew", "crew tab first")
	for i in 7:
		assert_true(not menu[i].disabled, "tab %d opens a page" % i)
	assert_true(menu[7].disabled, "warp is a frame")
	for m in menu:
		assert_true(m.position.y + m.size.y <= 720 and m.position.x + m.size.x <= 1280, "menu button inside the screen: " + str(m.size))
	s.select_cell(0, 0)
	s.build("prod")
	assert_eq(s.get_status_rect(), Rect2(0, 630, 928, 32), "status in dialogue strip above the 58px tab bar")
	s.free()


func test_galmuri_theme_font() -> void:
	var s := _screen()
	assert_true(s.theme.default_font != null and s.theme.default_font.resource_path.ends_with("Galmuri9.ttf"),
		"Galmuri9 default font")
	assert_eq(s.theme.default_font_size, 20, "20px body (Galmuri9 x2)")
	s.free()


# Full data set from data/*.json, like the real game.
func _real_screen() -> Control:
	var g := GameState.new_game(_load("module.json", "modules"), _load("crew.json", "crew"),
		_load("decoration.json", "decorations"), {"id": "class_scavenger", "chapter": 1, "grid_cols": 4, "grid_rows": 2})
	g.mission_defs = _load("mission.json", "missions")
	var classes: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/ship_class.json"))["ship_classes"]
	g.ship_classes = classes
	g.item_defs = _load("item.json", "items")
	g.part_defs = _load("ship_part.json", "parts")
	g.apply_start_pack()
	g.resources["scrap"] = BigNum.from_float(5000.0)
	var s: Control = MainScreenScript.new()
	s.state = g
	(Engine.get_main_loop() as SceneTree).root.add_child(s)
	s.now_override = 1000
	s.rng.seed = 3
	s.bind(g)
	return s


func _load(file: String, key: String) -> Dictionary:
	var result := {}
	for e in JSON.parse_string(FileAccess.get_file_as_string("res://data/" + file))[key]:
		result[str(e["id"])] = e
	return result


func _find(buttons: Array, meta: String, value) -> Button:
	for b in buttons:
		if b.has_meta(meta) and b.get_meta(meta) == value:
			return b
	return null


func test_room_crew_and_decoration_through_panel() -> void:
	var s := _real_screen()
	s.select_cell(0, 0)
	assert_eq(s.build("module_scrap_yard"), GameState.OK, "build")
	s.set_panel_tab("crew")
	var crew_b := _find(s.buttons_in("panel"), "crew_id", "crew_human_001")
	assert_true(crew_b != null, "start crew listed")
	crew_b.pressed.emit()
	assert_eq(s.state.crew_status("crew_human_001"), "room", "assigned by button")
	assert_true(_find(s.buttons_in("panel"), "unassign", "crew_human_001") != null, "working crew listed")
	assert_true(_has_crew_sprite(s.get_room_buttons()[0], "crew_human_001"), "assigned crew stands in the room tile")
	assert_true(_count_portraits(s) > 0, "crew rows show portraits")
	s.set_panel_tab("deco")
	s.select_spot(0)
	var deco_b := _find(s.buttons_in("panel"), "deco_id", "deco_plant_01")
	assert_true(deco_b != null, "start decoration listed")
	deco_b.pressed.emit()
	assert_eq(s.state.room_spots(s.selected_instance)[0], "deco_plant_01", "placed by button")
	assert_true(s.state.ambience_bonus() > 0.0, "ambience up")
	s.free()


func test_shop_and_summon_tabs() -> void:
	var s := _real_screen()
	s.open_page("shop")
	var buy_b := _find(s.buttons_in("shop"), "deco_id", "deco_lamp_01")
	assert_true(buy_b != null and not buy_b.disabled, "lamp for sale")
	buy_b.pressed.emit()
	assert_eq(s.state.inventory.owned_decoration("deco_lamp_01"), 1, "bought")
	s.open_page("summon")
	var sum_b := _find(s.buttons_in("summon"), "kind", Summon.NORMAL)
	assert_true(sum_b != null and not sum_b.disabled, "20 route coins allow a normal summon")
	sum_b.pressed.emit()
	assert_eq(s.state.coin("route_coin"), 10, "10 spent")
	assert_true(not s.last_summon.is_empty(), "result kept")
	assert_eq(s.summon_result_count(), 1, "one card in the result popup")
	assert_eq(s.summon_face_up_count(), 0, "card starts face down")
	s.summon_flip_all(false)
	assert_eq(s.summon_face_up_count(), 1, "flip all")
	s.close_popup()
	s.set_summon_kind(Summon.ADVANCED)
	assert_true(_find(s.buttons_in("summon"), "kind", Summon.ADVANCED).disabled, "no signal coins")
	s.free()


func test_mission_flow_with_battle_and_popup() -> void:
	var s := _real_screen()
	s.slow_refresh()
	assert_eq(s.state.missions.queue, ["mission_ch1_salvage"], "first mission arrives")
	s.state.missions.queue = ["mission_ch1_patrol"]
	s.open_page("mission")
	_find(s.buttons_in("mission"), "queue_index", 0).pressed.emit()
	assert_eq(s.selected_queue, 0, "mission selected")
	_find(s.buttons_in("mission"), "crew_id", "crew_human_001").pressed.emit()
	assert_eq(s.party, ["crew_human_001"], "picked")
	assert_eq(s.dispatch_selected(), GameState.OK, "dispatched")
	assert_eq(s.state.crew_status("crew_human_001"), "mission", "away")
	s.now_override = 1000 + 90
	assert_eq(s.claim(0), GameState.OK, "claimed")
	assert_true(s.is_battle_playing(), "patrol uses the battle view")
	s.skip_battle()
	assert_true(not s.is_battle_playing(), "battle closed")
	assert_true(s.has_popup(), "result popup")
	assert_eq(s.popup_title(), TranslationServer.translate("mission.ch1_patrol"), "translated mission name")
	s.close_popup()
	assert_true(not s.has_popup(), "closed")
	s.free()


func test_ship_upgrade_from_panel() -> void:
	var s := _real_screen()
	s.state.missions.add_story_flag("ch1_clear")
	s.state.resources["ore"] = BigNum.from_float(500.0)
	s.clear_selection()
	assert_eq(s.upgrade_ship(), GameState.OK, "upgrade")
	assert_eq([s.state.layout.cols, s.state.layout.rows], [16, 5], "hauler frame 16x5")
	assert_true(s.has_popup(), "chapter popup")
	assert_eq(s.get_cell_buttons().size(), 80 - 6, "16x5 cells minus bridge 2x2 and engine room 1x2")
	assert_eq(s.state.layout.hull_count(), 27 + 6, "4x2 kept + hauler base hull 9x3 + bridge and engine room")
	assert_near(s.grid_zoom(), 0.75, 0.001, "16 cells fit at 0.75")
	assert_eq(s.grid_origin(), Vector2(80, 211), "16x5 grid centered")
	s.free()


func test_menu_toggles_pages() -> void:
	var s := _real_screen()
	s.get_menu_buttons()[1].pressed.emit()
	assert_eq(s.page, "mission", "expedition page open")
	s.get_menu_buttons()[2].pressed.emit()
	assert_eq(s.page, "summon", "summon page open")
	s.get_menu_buttons()[2].pressed.emit()
	assert_eq(s.page, "", "same button closes")
	s.free()


func _has_crew_sprite(room: Node, crew_id: String) -> bool:
	for ch in room.get_children():
		if ch is CrewSprite and ch.has_meta("crew_id") and ch.get_meta("crew_id") == crew_id:
			return ch.mode == "figure" and ch.look["race"] == "human"
	return false


func _count_portraits(s: Control) -> int:
	var n := 0
	var stack: Array = [s]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is CrewSprite and node.mode == "portrait" and not node.is_queued_for_deletion():
			n += 1
		stack.append_array(node.get_children())
	return n


func test_build_hull_from_panel() -> void:
	var s := _real_screen()
	s.state.fit_frame()
	s._rebuild_grid()
	assert_eq([s.state.layout.cols, s.state.layout.rows], [10, 4], "frame from ship_class.json")
	var hull := ShipZones.bounds(s.state.layout.hull_cells())
	var far := hull.end.x + 1
	var near := hull.end.x
	s.select_cell(far, 0)
	var b := _find(s.buttons_in("panel"), "hull_build", true)
	assert_true(b != null, "hull button for a frame cell")
	s.refresh()
	assert_true(b.disabled, "not adjacent yet")
	s.select_cell(near, 0)
	b = _find(s.buttons_in("panel"), "hull_build", true)
	s.refresh()
	assert_true(not b.disabled, "adjacent cell can be built")
	var before: float = s.state.get_amount("scrap").to_float()
	b.pressed.emit()
	assert_true(s.state.layout.is_hull(near, 0), "hull built by button")
	assert_near(s.state.get_amount("scrap").to_float(), before - 40.0, 0.01, "class hull cost spent")
	assert_eq(s.panel_tab, "room", "room tab stays")
	s.select_cell(near, 0)
	assert_true(_find(s.buttons_in("panel"), "module_id", "module_crew_quarters") != null, "new hull offers rooms")
	s.free()


func test_camera_zoom_and_pan() -> void:
	var s := _real_screen()
	var z0: float = s.grid_zoom()
	var at := Vector2(400, 300)
	s.zoom_camera(2.0, at)
	assert_near(s.grid_zoom(), minf(z0 * 2.0, s.ZOOM_MAX * 1.5), 0.001, "zoomed in (capped)")
	s.pan_camera(Vector2(10000, 0))
	assert_true(s.cam_pan.x < 10000.0, "pan is limited")
	s.reset_camera()
	assert_eq([s.cam_zoom, s.cam_pan], [1.0, Vector2.ZERO], "reset")
	s.free()


func test_voyage_and_shipyard_pages() -> void:
	var s := _real_screen()
	s.open_page("voyage")
	var raid := _find(s.buttons_in("voyage"), "voyage_role", "raid")
	assert_true(raid != null, "role buttons")
	raid.pressed.emit()
	assert_eq(s.state.voyage_role(), "raid", "role chosen by button")
	s.open_page("shipyard")
	var buy := _find(s.buttons_in("shipyard"), "ship_tier", 2)
	assert_true(buy != null and buy.disabled, "freighter listed, no credits yet")
	s.state.resources["credit"] = BigNum.from_float(1000.0)
	s.open_page("shipyard")
	buy = _find(s.buttons_in("shipyard"), "ship_tier", 2)
	assert_true(not buy.disabled, "affordable")
	buy.pressed.emit()
	assert_eq(s.state.ship_tier(), 2, "bought by button")
	s.free()


func test_storage_and_exterior_pages() -> void:
	var s := _real_screen()
	s.state.resources["ore"] = BigNum.from_float(100.0)
	assert_eq(s.state.build_module("module_workshop", 0, 0)["error"], GameState.OK, "workshop built")
	s.state.resources["credit"] = BigNum.from_float(5000.0)
	s.state.outfit.add_item("item_alloy_01", 10)
	s.open_page("storage")
	var craft := _find(s.buttons_in("storage"), "craft_item", "item_weapon_01")
	assert_true(craft != null and not craft.disabled, "pistol craftable with a workshop")
	assert_true(_find(s.buttons_in("storage"), "craft_item", "item_weapon_02").disabled, "rifle needs workshop lv2")
	craft.pressed.emit()
	assert_eq(s.state.outfit.owned("item_weapon_01"), 1, "crafted by button")
	assert_eq(s.popup_title(), TranslationServer.translate("ui.item_get"), "item acquired popup")
	s.close_popup()
	s.open_gear("crew_human_001")
	var eq := _find(s.buttons_in("gear"), "equip_item", "item_weapon_01")
	assert_true(eq != null, "equip button for the new pistol")
	eq.pressed.emit()
	assert_eq(s.state.outfit.equipped("crew_human_001").get("weapon", ""), "item_weapon_01", "equipped by button")
	s.open_page("exterior")
	_find(s.buttons_in("exterior"), "paint", "hull:1").pressed.emit()
	assert_eq(int(s.state.outfit.paint["hull"]), 1, "painted navy")
	_find(s.buttons_in("exterior"), "part_buy", "part_engine_01").pressed.emit()
	var mount := _find(s.buttons_in("exterior"), "part_mount", "part_engine_01")
	assert_true(not mount.disabled, "bought engine can be mounted")
	mount.pressed.emit()
	assert_eq(s.state.outfit.parts, ["part_engine_01"], "mounted by button")
	s.free()


# ship_design.md 1-4, 6, 7: style buttons, name, repaint, exterior view toggle.
func test_exterior_style_name_and_view() -> void:
	var s := _real_screen()
	s.state.resources["credit"] = BigNum.from_float(5000.0)
	s.open_page("exterior")
	var white := _find(s.buttons_in("exterior"), "style", "white")
	assert_true(white != null and white.disabled, "android style locked without android crew")
	assert_true(not _find(s.buttons_in("exterior"), "style", "patch").disabled, "patchwork always open")
	assert_eq(s.choose_style("white"), GameState.ERR_STYLE_LOCKED, "locked style refused")
	assert_eq(s.rename_ship("  Hanbyeol  "), GameState.OK, "renamed")
	assert_eq(s.state.outfit.ship_name, "Hanbyeol", "name trimmed")
	assert_eq(s.rename_ship("x".repeat(OutfitRules.NAME_MAX + 1)), GameState.ERR_BAD_NAME, "too long refused")
	assert_true(_find(s.buttons_in("exterior"), "repaint", true).disabled, "new hull needs no repaint")
	s.state.outfit.wear_patches = 2
	s.open_page("exterior")
	assert_true(not _find(s.buttons_in("exterior"), "repaint", true).disabled, "patched hull can be repainted")
	assert_eq(s.repaint_ship(), GameState.OK, "repainted")
	assert_eq(s.state.wear_state(), "new", "looks new again")
	s.close_page()
	s.set_exterior_view(true)
	assert_true(s._ship_view.exterior, "exterior view on")
	assert_eq(s.get_cell_buttons().size(), 0, "no cell buttons over the closed hull")
	s.set_exterior_view(false)
	assert_true(s.get_cell_buttons().size() > 0, "cell buttons back in the cutaway")
	s.free()


# character_design.md 3-2: crew story popup from the crew tab; Nova on the bridge.
func test_crew_info_popup_and_captain() -> void:
	var s := _real_screen()
	s.state.fit_frame()
	s.set_panel_tab("crew")
	var info := _find(s.buttons_in("panel"), "crew_info", "crew_human_001")
	assert_true(info != null, "info button on the crew row")
	info.pressed.emit()
	assert_true(s.has_popup(), "story popup")
	assert_eq(s.popup_title(), tr("crew.human.001"), "named popup")
	s.close_popup()
	var pick := _find(s.buttons_in("panel"), "captain", "coat:1")
	assert_true(pick != null, "captain look buttons in the crew tab")
	pick.pressed.emit()
	assert_eq(s.state.captain_look()["coat"], 1, "coat picked by button")
	var captain_seen := false
	for b in s._room_buttons:
		for ch in b.get_children():
			if ch.has_meta("captain"):
				captain_seen = true
	assert_true(captain_seen, "Nova stands on the bridge")
	s.free()


# ship_design.md 10: mission enemies are faction ships; voyages show a short encounter scene.
func test_battle_enemy_ship_and_voyage_encounter() -> void:
	var s := _real_screen()
	s.state.npc_defs = _load("npc_ship.json", "ships")
	s.slow_refresh()
	s.state.missions.queue = ["mission_ch1_patrol"]
	s.open_page("mission")
	_find(s.buttons_in("mission"), "queue_index", 0).pressed.emit()
	_find(s.buttons_in("mission"), "crew_id", "crew_human_001").pressed.emit()
	assert_eq(s.dispatch_selected(), GameState.OK, "dispatched")
	s.now_override = 1000 + 90
	assert_eq(s.claim(0), GameState.OK, "claimed")
	var enemy := ""
	for ch in s._battle.get_children():
		if ch.has_meta("npc_ship"):
			enemy = ch.get_meta("npc_ship")
	assert_eq(enemy, NpcShips.for_mission(s.state.mission_defs["mission_ch1_patrol"]), "patrol mission enemy ship")
	s.skip_battle()
	s.close_popup()
	s.show_encounter({"role": "trade", "outcome": "robbed"})
	assert_true(s.is_encounter_showing(), "encounter scene up")
	assert_eq(s.encounter_ships(), ["raider", "raider", "raider"], "raiders drawn")
	s.advance_encounter(NpcShips.SCENE_SEC + 0.1)
	assert_true(not s.is_encounter_showing(), "scene closes by itself")
	s.state.set_show_encounters(false)
	s.show_encounter({"role": "trade", "outcome": "success"})
	assert_true(not s.is_encounter_showing(), "off in settings")
	s.free()


# art_design.md 9: crew list page, collect-all, ten-pull results, gear pick with preview.
func test_ui_frame_crew_summon_gear() -> void:
	var s := _real_screen()
	s.get_menu_buttons()[0].pressed.emit()
	assert_eq(s.page, "crew", "crew page from the first tab")
	var rows: Array = []
	for b in s.buttons_in("crew"):
		if b.has_meta("crew_row"):
			rows.append(b)
	assert_eq(rows.size(), s.state.crew_roster.size(), "one row per crew")
	rows[rows.size() - 1].pressed.emit()
	assert_eq(s.crew_pick, rows[rows.size() - 1].get_meta("crew_row"), "row picks the crew for the card")
	s.state.tick(30.0)
	_find(s.buttons_in("crew"), "collect_all", true).pressed.emit()
	assert_eq(s.popup_title(), TranslationServer.translate("ui.collect_title"), "collect-all popup")
	s.close_popup()
	assert_true(s.state.collect_all().is_empty(), "tally cleared by the button")
	s.state.inventory.add_currency("signal_coin", 50)
	s.open_page("summon")
	s.set_summon_kind(Summon.ADVANCED)
	var ten := _find(s.buttons_in("summon"), "count", 10)
	assert_true(ten != null and not ten.disabled, "ten-pull with 50 signal coins")
	ten.pressed.emit()
	assert_eq(s.state.coin("signal_coin"), 0, "ten pulls cost 10x")
	assert_eq(s.summon_result_count(), 10, "ten cards")
	var grades: Array = s.summon_card_grades()
	for i in range(1, grades.size()):
		assert_true(int(grades[i - 1]) <= int(grades[i]), "low grade flips first")
	s.summon_flip_all(false)
	assert_eq(s.summon_face_up_count(), 10, "all ten face up")
	s.show_card_detail(s._summon_card_nodes[9])
	assert_true(s.has_card_detail(), "big card detail")
	s.close_card_detail()
	assert_true(not s.has_card_detail(), "detail closed")
	s.close_popup()
	s.state.outfit.add_item("item_weapon_02", 1)
	s.open_gear("crew_human_001")
	var before: float = s.state.crew_card_power("crew_human_001")
	_find(s.buttons_in("gear"), "preview_item", "item_weapon_02").pressed.emit()
	assert_true(s.gear_preview_power() > before, "preview shows more power")
	assert_eq(s.state.outfit.equipped("crew_human_001").get("weapon", ""), "", "preview does not equip yet")
	_find(s.buttons_in("gear"), "apply_preview", true).pressed.emit()
	assert_eq(s.state.outfit.equipped("crew_human_001").get("weapon", ""), "item_weapon_02", "applied")
	assert_true(s.menu_badge("crew") >= 0, "badge count readable")
	s.free()


# Crew drawn in rooms use the ship profile; battle and cards do not.
func test_room_crew_use_ship_profile() -> void:
	var s := _real_screen()
	var built: Dictionary = {}
	for col in range(1, 5):
		built = s.state.build_module("module_scrap_yard", col, 0)
		if built["error"] == GameState.OK:
			break
	assert_eq(built["error"], GameState.OK, "room built")
	s.state.assign_crew("crew_human_001", int(built["instance_id"]))
	s._rebuild_grid()
	var found := 0
	for b in s.get_room_buttons():
		for ch in b.get_children():
			if ch is CrewSprite and ch.mode == "figure":
				assert_true(ch.look.get("ship", false), "room figure uses the ship profile")
				assert_true(ch.dot, "room crew drawn as dot sprites")
				found += 1
	assert_true(found > 0, "some crew stand in rooms")
	s.free()


func test_galaxy_page_map_and_travel() -> void:
	var s := _real_screen()
	s.state.faction_defs = _load("faction.json", "factions")
	s.state.galaxy = GalaxyRules.build(JSON.parse_string(FileAccess.get_file_as_string("res://data/galaxy.json")))
	s.state.resources["fuel"] = BigNum.from_float(30.0)
	s.open_page("mission")
	var maps := s.find_children("*", "SectorMap", true, false)
	assert_eq(maps.size(), 1, "sector map on the galaxy page")
	var map: SectorMap = maps[0]
	map.size = Vector2(470, 300)
	assert_eq(map.system_at(map.point("sys_drift")), "sys_drift", "click finds the system")
	s.pick_system("sys_drift")
	var travel_b: Button = null
	for b in s.find_children("*", "Button", true, false):
		if b.has_meta("travel"):
			travel_b = b
	assert_true(travel_b != null and not travel_b.disabled, "travel button for a lane neighbour")
	travel_b.pressed.emit()
	assert_true(s.state.traveling(), "travelling")
	s.now_override = 1000 + GalaxyRules.TRAVEL_SEC
	s.slow_refresh()
	assert_eq(s.state.current_system(), "sys_drift", "arrived")
	assert_eq(s.status_key, "msg.travel_arrived", "arrival message")
	s.free()


func test_node_contest_from_galaxy_panel() -> void:
	var s := _real_screen()
	s.state.set_galaxy(JSON.parse_string(FileAccess.get_file_as_string("res://data/galaxy.json")), _load("faction.json", "factions"))
	s.open_page("mission")
	var cb: Button = null
	for b in s.find_children("*", "Button", true, false):
		if b.get_meta("node_contest", "") == "node_dock_station":
			cb = b
	assert_true(cb != null and not cb.disabled, "contest button for the dock station")
	cb.pressed.emit()
	assert_eq(s.selected_node, "node_dock_station", "node picked")
	s.toggle_party("crew_human_001")
	assert_eq(s.dispatch_selected(), GameState.OK, "crew sent")
	assert_eq(s.state.missions.active.size(), 1, "contest under way")
	assert_true(s.state.node_contested("node_dock_station"), "marked as contested")
	s.free()


func test_shipyard_escorts_and_fleet_battle_show() -> void:
	var s := _real_screen()
	s.state.escort_defs = _load("escort.json", "escorts")
	s.state.npc_defs = _load("npc_ship.json", "ships")
	s.state.set_galaxy(JSON.parse_string(FileAccess.get_file_as_string("res://data/galaxy.json")), _load("faction.json", "factions"))
	s.state.progress["ship_tier"] = 2
	s.state.resources["ore"] = BigNum.from_float(2000.0)
	s.open_page("shipyard")
	var buy: Button = null
	for b in s.find_children("*", "Button", true, false):
		if b.get_meta("escort_buy", "") == "escort_guard_1":
			buy = b
	assert_true(buy != null and not buy.disabled, "escort for sale")
	buy.pressed.emit()
	assert_eq(s.state.fleet.size(), 1, "bought from the shipyard")
	s.close_page()
	s.select_node("node_dock_station")
	s.toggle_party("crew_human_001")
	assert_eq(s.dispatch_selected(), GameState.OK, "fleet sent")
	s.state.missions.set_outcome(0, MissionRules.OUTCOME_SUCCESS)
	s.now_override = 100000
	assert_eq(s.claim(0), GameState.OK, "claimed")
	var views := s.find_children("*", "FleetBattleView", true, false)
	assert_eq(views.size(), 1, "fleet battle show plays")
	var v: FleetBattleView = views[0]
	assert_eq(v.mine.size(), 2, "flagship + escort")
	v.skip()
	assert_true(v.done, "skip ends it")
	s.free()


func test_siege_from_the_galaxy_panel() -> void:
	var s := _real_screen()
	s.state.npc_defs = _load("npc_ship.json", "ships")
	s.state.set_galaxy(JSON.parse_string(FileAccess.get_file_as_string("res://data/galaxy.json")), _load("faction.json", "factions"))
	s.state.add_control("sys_dock", 35, 0)
	s.open_page("mission")
	s.pick_system("sys_dock")
	var sb: Button = null
	for b in s.find_children("*", "Button", true, false):
		if b.get_meta("siege", "") == "sys_dock":
			sb = b
	assert_true(sb != null and not sb.disabled, "siege button open at 35%")
	sb.pressed.emit()
	s.toggle_party("crew_human_001")
	assert_eq(s.dispatch_selected(), GameState.OK, "siege fleet sent")
	s.state.missions.set_outcome(0, MissionRules.OUTCOME_SUCCESS)
	s.now_override = 100000
	assert_eq(s.claim(0), GameState.OK, "claimed")
	var views := s.find_children("*", "FleetBattleView", true, false)
	assert_eq(views.size(), 1, "fleet battle show")
	assert_eq((views[0] as FleetBattleView).enemy.size(), GalaxyRules.SIEGE_SHIPS, "flagship group")
	assert_true(s.state.is_manager("sys_dock"), "now the manager")
	s.free()


func test_war_banner_side_and_fight() -> void:
	var s := _real_screen()
	s.state.npc_defs = _load("npc_ship.json", "ships")
	s.state.set_galaxy(JSON.parse_string(FileAccess.get_file_as_string("res://data/galaxy.json")), _load("faction.json", "factions"))
	var t: int = s.now()
	s.state.war = {"id": t, "sys": "sys_dock", "atk": "company", "def": "union", "end": t + 3600, "side": "", "wins": 0,
		"fights": 0, "counter": 0}
	s.open_page("mission")
	s.pick_system("sys_dock")
	var join: Button = null
	for b in s.find_children("*", "Button", true, false):
		if b.get_meta("war_join", "") == "def":
			join = b
	assert_true(join != null, "side buttons shown")
	join.pressed.emit()
	assert_eq(str(s.state.war["side"]), "def", "sided with the union")
	var fight: Button = null
	for b in s.find_children("*", "Button", true, false):
		if b.get_meta("war_fight", false):
			fight = b
	assert_true(fight != null and not fight.disabled, "fight button open here")
	fight.pressed.emit()
	s.toggle_party("crew_human_001")
	assert_eq(s.dispatch_selected(), GameState.OK, "war fleet sent")
	s.state.missions.set_outcome(0, MissionRules.OUTCOME_SUCCESS)
	s.now_override = t + 100000
	assert_eq(s.claim(0), GameState.OK, "claimed")
	var views := s.find_children("*", "FleetBattleView", true, false)
	assert_eq(views.size(), 1, "fleet battle show")
	assert_eq(int(s.state.war["wins"]), 1, "score counted")
	s.free()


func test_warp_tab_locked_until_act_3_then_warps() -> void:
	var s := _screen()
	s.state.resources["scrap"] = BigNum.from_float(100.0)
	s.state.build_module("prod", 0, 0)
	s._update_tutorial()
	assert_true(s.tab_locked("warp"), "warp tab locked before the act 3 boss")
	s.state.missions.add_story_flag(WarpRules.OPEN_FLAG)
	s._update_tutorial()
	assert_true(not s.tab_locked("warp"), "opens after the boss")
	s.open_page("warp")
	s.state.progress["cycle_earned"] = 40000
	s.ask_warp()
	assert_true(s.has_popup(), "asks first")
	assert_eq(s.do_warp(false), GameState.OK, "warped")
	assert_eq(int(s.state.progress["coords_total"]), 2, "coords +2")
	assert_true(not s.has_popup(), "popup closed")
	s.free()


func test_medal_shop_page_buys_with_medals() -> void:
	var s := _screen()
	s.state.medal_shop = JSON.parse_string(FileAccess.get_file_as_string("res://data/medal_shop.json"))
	var decos := {}
	for e in JSON.parse_string(FileAccess.get_file_as_string("res://data/decoration.json"))["decorations"]:
		decos[e["id"]] = e
	s.state.deco_defs = decos
	s.open_page("medals")
	assert_eq(s.buy_medal("medal_deco_flag", ""), GameState.ERR_COST, "no medals yet")
	s.state.add_medals(30)
	s.open_page("medals")
	assert_eq(s.buy_medal("medal_deco_flag", ""), GameState.OK, "bought")
	assert_eq(s.state.medals(), 10, "20 spent")
	assert_eq(s.buy_medal("medal_rep_cert", "union"), GameState.ERR_COST, "12 needed")
	s.free()
