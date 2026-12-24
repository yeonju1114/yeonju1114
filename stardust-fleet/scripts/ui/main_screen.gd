# Role: Main screen (beta): resource bar, tabs for ship / crew / expedition / summon / shop, popups (docs/MODULE_SPECS.md section 9)
# Usage: root script of scenes/main.tscn; binds Game.state in _ready, or call bind(state) directly (tests)
# Author: YeonJu / Version : 1.0
extends Control

# Display and input only. Numbers and rules come from MainScreenModel / GameState.
# Text is shown through tr() keys (data/i18n/ko.json); placeholder colored rooms until pixel assets exist.

const BattleViewScript := preload("res://scripts/ui/battle_view.gd")

const REFRESH_SEC := 0.25
const SLOW_REFRESH_SEC := 1.0
const HINT_AFTER_SEC := 8.0
const VIEW_W := 640
const VIEW_H := 360
const MARGIN := 4
const TOP_H := 16
const TAB_H := 22
const STATUS_H := 14
const PANEL_W := 250
const MAX_CELL := 80
const TABS := ["ship", "crew", "mission", "summon", "shop"]

var state: GameState
var rng := RandomNumberGenerator.new()
var now_override := -1  # tests set a fixed clock
var tab := "ship"
var selected_cell := Vector2i(-1, -1)
var selected_instance := 0
var panel_mode := ""     # "" / "crew" (pick crew for the room) / "deco" (pick decoration for deco_spot)
var deco_spot := -1
var selected_queue := -1
var party: Array = []
var last_summon := {}
var status_key := ""

var _since_refresh := 0.0
var _since_slow := 0.0
var _since_status := 0.0
var _res_label: Label
var _right_label: Label
var _status_label: Label
var _tab_buttons := {}
var _roots := {}
var _grid: Control
var _ship_title: Label
var _ship_list: VBoxContainer
var _crew_list: VBoxContainer
var _queue_list: VBoxContainer
var _party_list: VBoxContainer
var _summon_box: VBoxContainer
var _shop_list: VBoxContainer
var _cell_buttons: Array = []
var _room_buttons: Array = []
var _build_buttons: Array = []
var _level_up_button: Button
var _mission_signature := ""
var _time_labels := {}  # active index -> Label (-1 = next mission timer)
var _overlay: Control
var _popups: Array = []  # [{title, lines}]
var _battle: Control


func _ready() -> void:
	rng.randomize()
	if state != null:
		return
	var game := get_node_or_null("/root/Game")
	if game != null and game.get("state") != null:
		bind(game.state)
		var summary = game.get("offline_summary")
		if summary is Dictionary and int(summary.get("seconds", 0)) >= 60:
			_queue_offline_popup(summary)
	else:
		push_error("MainScreen: Game autoload state not found")


func _process(delta: float) -> void:
	if state == null:
		return
	_since_refresh += delta
	_since_slow += delta
	_since_status += delta
	if _since_refresh >= REFRESH_SEC:
		_since_refresh = 0.0
		refresh()
	if _since_slow >= SLOW_REFRESH_SEC:
		_since_slow = 0.0
		slow_refresh()


func now() -> int:
	return now_override if now_override >= 0 else int(Time.get_unix_time_from_system())


func bind(p_state: GameState) -> void:
	state = p_state
	if _grid == null:
		_build_ui()
	show_tab(tab)
	refresh()


# Cheap update: resource bar, timers and enabled flags.
func refresh() -> void:
	var parts: PackedStringArray = []
	for row in MainScreenModel.resource_rows(state):
		if MissionRules.CURRENCY_IDS.has(row["id"]):
			continue
		parts.append("%s %s" % [tr("res." + str(row["id"])), row["text"]])
	for row in MainScreenModel.coin_rows(state):
		parts.append("%s %d" % [tr("res." + str(row["id"])), row["amount"]])
	_res_label.text = "  ".join(parts)
	_right_label.text = "%s +%d%%" % [tr("ui.ambience"), MainScreenModel.ambience_percent(state)]
	if tab == "ship":
		_refresh_ship_panel()
	elif tab == "mission":
		_refresh_mission_times()


# Once a second: mission queue, structural changes, Mochi hint.
func slow_refresh() -> void:
	if state.refresh_missions(now(), rng) > 0:
		say("msg.new_mission")
	if tab == "mission":
		if _mission_signature != _mission_sig():
			_rebuild_missions()
	elif tab == "summon":
		_rebuild_summon()
	elif tab == "crew":
		_rebuild_crew()
	if _since_status >= HINT_AFTER_SEC and _popups.is_empty() and _battle == null:
		_status_label.text = "%s %s" % [tr("ui.mochi"), tr(HintModel.hint_key(state, now()))]


func say(key: String, args: Array = []) -> void:
	status_key = key
	_since_status = 0.0
	var text := tr(key)
	if not args.is_empty():
		text = text % args
	_status_label.text = text


func say_code(code: int) -> int:
	say(MainScreenModel.error_key(code))
	return code


func show_tab(name: String) -> void:
	tab = name
	for t in TABS:
		_roots[t].visible = t == name
		_tab_buttons[t].button_pressed = t == name
	match name:
		"ship":
			_rebuild_grid()
			_rebuild_ship_panel()
		"crew":
			_rebuild_crew()
		"mission":
			_rebuild_missions()
		"summon":
			_rebuild_summon()
		"shop":
			_rebuild_shop()


# ---------------------------------------------------------------- frame

func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = UiKit.BG_COLOR
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_res_label = _place(UiKit.label(""), Vector2(MARGIN, 2), Vector2(VIEW_W - 100, TOP_H))
	_res_label.clip_text = true
	_right_label = _place(UiKit.label("", UiKit.DIM_COLOR), Vector2(VIEW_W - 96, 2), Vector2(92, TOP_H))
	_right_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_right_label.clip_text = true
	var content_y := TOP_H + MARGIN
	var content_h := VIEW_H - content_y - STATUS_H - TAB_H - MARGIN * 2
	for t in TABS:
		var root := Control.new()
		root.position = Vector2(MARGIN, content_y)
		root.size = Vector2(VIEW_W - MARGIN * 2, content_h)
		add_child(root)
		_roots[t] = root
	_build_ship_tab(_roots["ship"])
	_crew_list = _single_list(_roots["crew"])
	_build_mission_tab(_roots["mission"])
	_summon_box = _single_list(_roots["summon"])
	_shop_list = _single_list(_roots["shop"])
	_status_label = _place(UiKit.label("", UiKit.SELECT_COLOR), Vector2(MARGIN, VIEW_H - TAB_H - STATUS_H - 2),
		Vector2(VIEW_W - MARGIN * 2, STATUS_H))
	_status_label.clip_text = true
	var bar := HBoxContainer.new()
	bar.position = Vector2(MARGIN, VIEW_H - TAB_H)
	bar.size = Vector2(VIEW_W - MARGIN * 2, TAB_H - 2)
	bar.add_theme_constant_override("separation", 2)
	add_child(bar)
	for t in TABS:
		var b := UiKit.button(tr("tab." + t), show_tab.bind(t))
		b.toggle_mode = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.add_child(b)
		_tab_buttons[t] = b
	_overlay = Control.new()
	_overlay.size = Vector2(VIEW_W, VIEW_H)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_overlay)
	say("hint.welcome")


func _place(c: Control, pos: Vector2, size_px: Vector2) -> Control:
	c.position = pos
	c.size = size_px
	add_child(c)
	return c


func _single_list(root: Control) -> VBoxContainer:
	var p := UiKit.panel()
	p.size = root.size
	root.add_child(p)
	var sl := UiKit.scroll_list()
	p.add_child(sl[0])
	return sl[1]


# ---------------------------------------------------------------- ship tab

func _build_ship_tab(root: Control) -> void:
	_grid = Control.new()
	_grid.position = Vector2(2, 2)
	_grid.size = Vector2(root.size.x - PANEL_W - MARGIN - 4, root.size.y - 4)
	root.add_child(_grid)
	var p := UiKit.panel()
	p.position = Vector2(root.size.x - PANEL_W, 0)
	p.size = Vector2(PANEL_W, root.size.y)
	root.add_child(p)
	var box := UiKit.vlist()
	p.add_child(box)
	_ship_title = UiKit.label("", UiKit.SELECT_COLOR)
	box.add_child(_ship_title)
	var sl := UiKit.scroll_list()
	box.add_child(sl[0])
	_ship_list = sl[1]


func _cell_size() -> int:
	var w := int(_grid.size.x) / maxi(1, state.layout.cols)
	var h := int(_grid.size.y) / maxi(1, state.layout.rows)
	return mini(MAX_CELL, mini(w, h))


func _rebuild_grid() -> void:
	UiKit.clear(_grid)
	_cell_buttons.clear()
	_room_buttons.clear()
	var cell := _cell_size()
	var hull := Panel.new()
	hull.position = Vector2(-2, -2)
	hull.size = Vector2(state.layout.cols * cell + 3, state.layout.rows * cell + 3)
	hull.add_theme_stylebox_override("panel", UiKit.box(Color(0.12, 0.1, 0.09), Color(0.5, 0.42, 0.3), 2))
	hull.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grid.add_child(hull)
	for row in state.layout.rows:
		for col in state.layout.cols:
			if MainScreenModel.cell_owner(state, col, row) != 0:
				continue
			var b := Button.new()
			b.focus_mode = Control.FOCUS_NONE
			b.position = Vector2(col * cell, row * cell)
			b.size = Vector2(cell - 1, cell - 1)
			b.text = "+"
			b.add_theme_color_override("font_color", UiKit.DIM_COLOR)
			var sel := selected_cell == Vector2i(col, row)
			b.add_theme_stylebox_override("normal", UiKit.box(UiKit.EMPTY_COLOR,
				UiKit.SELECT_COLOR if sel else UiKit.EMPTY_COLOR.lightened(0.15)))
			b.add_theme_stylebox_override("hover", UiKit.box(UiKit.EMPTY_COLOR.lightened(0.1), UiKit.SELECT_COLOR))
			b.pressed.connect(select_cell.bind(col, row))
			_grid.add_child(b)
			_cell_buttons.append(b)
	for r in MainScreenModel.rooms(state):
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.position = Vector2(r["col"] * cell, r["row"] * cell)
		b.size = Vector2(r["w"] * cell - 1, r["h"] * cell - 1)
		b.clip_text = true
		var crew_n: int = state.layout.room_crew(r["instance_id"]).size()
		var deco_n: int = state.layout.room_decorations(r["instance_id"]).size()
		b.text = "%s Lv%d\n%s %d  %s %d" % [tr(r["name_key"]), r["level"], tr("ui.crew_short"), crew_n,
			tr("ui.deco_short"), deco_n]
		var category: String = str(state.module_defs.get(r["module_id"], {}).get("category", ""))
		var color: Color = UiKit.CATEGORY_COLORS.get(category, UiKit.OTHER_COLOR)
		var sel: bool = selected_instance == r["instance_id"]
		b.add_theme_stylebox_override("normal", UiKit.box(color, UiKit.SELECT_COLOR if sel else color.lightened(0.25),
			2 if sel else 1))
		b.add_theme_stylebox_override("hover", UiKit.box(color.lightened(0.1), UiKit.SELECT_COLOR))
		b.pressed.connect(select_cell.bind(r["col"], r["row"]))
		_grid.add_child(b)
		_room_buttons.append(b)


func select_cell(col: int, row: int) -> void:
	var owner := MainScreenModel.cell_owner(state, col, row)
	panel_mode = ""
	if owner != 0:
		selected_instance = owner
		selected_cell = Vector2i(-1, -1)
	elif col >= 0 and row >= 0 and col < state.layout.cols and row < state.layout.rows:
		selected_instance = 0
		selected_cell = Vector2i(col, row)
	else:
		selected_instance = 0
		selected_cell = Vector2i(-1, -1)
	_rebuild_grid()
	_rebuild_ship_panel()


func clear_selection() -> void:
	selected_instance = 0
	selected_cell = Vector2i(-1, -1)
	panel_mode = ""
	_rebuild_grid()
	_rebuild_ship_panel()


func build(module_id: String) -> int:
	if selected_cell.x < 0:
		return say_code(ShipLayout.ERR_OUT_OF_GRID)
	var r := state.build_module(module_id, selected_cell.x, selected_cell.y)
	if r["error"] == GameState.OK:
		selected_instance = int(r["instance_id"])
		selected_cell = Vector2i(-1, -1)
		_rebuild_grid()
		_rebuild_ship_panel()
		refresh()
		say("msg.built")
		return GameState.OK
	_rebuild_ship_panel()
	return say_code(int(r["error"]))


func level_up_selected() -> int:
	var err := state.level_up(selected_instance)
	if err == GameState.OK:
		_rebuild_grid()
		_rebuild_ship_panel()
		refresh()
		say("msg.level_up")
		return err
	return say_code(err)


func assign_to_selected(crew_id: String) -> int:
	var err := state.assign_crew(crew_id, selected_instance)
	if err == GameState.OK:
		panel_mode = ""
		_rebuild_grid()
		_rebuild_ship_panel()
		say("msg.assigned")
		return err
	return say_code(err)


func unassign(crew_id: String) -> int:
	var err := state.unassign_crew(crew_id)
	if tab == "ship":
		_rebuild_grid()
		_rebuild_ship_panel()
	elif tab == "crew":
		_rebuild_crew()
	return say_code(err) if err != GameState.OK else err


func place_deco_selected(deco_id: String) -> int:
	var err := state.place_decoration(selected_instance, deco_spot, deco_id)
	if err == GameState.OK:
		panel_mode = ""
		_rebuild_grid()
		_rebuild_ship_panel()
		say("msg.deco_placed")
		return err
	return say_code(err)


func remove_deco_selected(spot: int) -> void:
	state.remove_decoration(selected_instance, spot)
	_rebuild_grid()
	_rebuild_ship_panel()


func demolish_selected() -> int:
	var err := state.demolish(selected_instance)
	if err == GameState.OK:
		clear_selection()
		say("msg.demolished")
		return err
	return say_code(err)


func upgrade_ship() -> int:
	var err := state.upgrade_ship()
	if err == GameState.OK:
		clear_selection()
		say("msg.ship_upgraded")
		_queue_popup(tr("popup.chapter_title") % state.layout.chapter, [tr("story.chapter%d" % state.layout.chapter)])
		return err
	return say_code(err)


func set_panel_mode(mode: String, spot: int = -1) -> void:
	panel_mode = mode
	deco_spot = spot
	_rebuild_ship_panel()


func _rebuild_ship_panel() -> void:
	UiKit.clear(_ship_list)
	_build_buttons.clear()
	_level_up_button = null
	if selected_instance != 0 and not state.layout.get_module(selected_instance).is_empty():
		match panel_mode:
			"crew":
				_panel_pick_crew()
			"deco":
				_panel_pick_deco()
			_:
				_panel_room()
	elif selected_cell.x >= 0:
		_panel_build()
	else:
		_panel_ship()
	_refresh_ship_panel()


func _panel_ship() -> void:
	var cls := state.current_ship_class()
	_ship_title.text = "%s (%s)" % [tr(str(cls.get("name_key", ""))), tr("ui.chapter") % state.layout.chapter]
	_ship_list.add_child(UiKit.wrap_label(tr("ui.select_hint"), UiKit.DIM_COLOR))
	var info := state.ship_upgrade_info()
	_ship_list.add_child(HSeparator.new())
	_ship_list.add_child(UiKit.label(tr("ui.ship_upgrade"), UiKit.SELECT_COLOR))
	if info["error"] == GameState.ERR_MAX_CHAPTER or info["next"].is_empty():
		_ship_list.add_child(UiKit.wrap_label(tr("ui.err.max_chapter"), UiKit.DIM_COLOR))
		return
	var nxt: Dictionary = info["next"]
	_ship_list.add_child(UiKit.wrap_label(tr("ui.upgrade_to") % [tr(str(nxt.get("name_key", ""))),
		int(nxt.get("grid_cols", 0)), int(nxt.get("grid_rows", 0))]))
	var flag_ok := state.missions.has_story_flag(info["story_flag"])
	_ship_list.add_child(UiKit.label("[%s] %s" % ["v" if flag_ok else " ", tr("ui.need_boss") % state.layout.chapter],
		UiKit.GOOD_COLOR if flag_ok else UiKit.BAD_COLOR))
	_ship_list.add_child(UiKit.label("%s %s" % [tr("ui.cost"), UiKit.cost_text(self, info["cost"])]))
	_ship_list.add_child(UiKit.button(tr("ui.upgrade"), upgrade_ship, info["error"] != GameState.OK))


func _panel_build() -> void:
	_ship_title.text = tr("ui.build")
	for o in MainScreenModel.build_options(state, selected_cell.x, selected_cell.y):
		var def: Dictionary = state.module_defs.get(o["module_id"], {})
		var text := "%s\n%s" % [tr(o["name_key"]), UiKit.cost_text(self, o["cost"])]
		if o["error"] == ShipLayout.ERR_LOCKED:
			text = "%s\n%s" % [tr(o["name_key"]), tr("ui.unlock_chapter") % int(def.get("unlock_chapter", 1))]
		var b := UiKit.button(text, build.bind(o["module_id"]), o["error"] != GameState.OK)
		b.set_meta("module_id", o["module_id"])
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.tooltip_text = "%s\n%s" % [tr("desc." + str(o["module_id"])), tr(MainScreenModel.error_key(o["error"]))]
		_ship_list.add_child(b)
		_build_buttons.append(b)


func _panel_room() -> void:
	var p := MainScreenModel.room_panel(state, selected_instance)
	_ship_title.text = "%s Lv%d" % [tr(p["name_key"]), p["level"]]
	_ship_list.add_child(UiKit.wrap_label(tr("desc." + str(p["module_id"])), UiKit.DIM_COLOR))
	var rate := state.room_rate(selected_instance)
	if not rate.is_empty():
		_ship_list.add_child(UiKit.label("%s +%s/s" % [tr("res." + str(rate["resource"])), rate["rate"].format_rate()],
			UiKit.GOOD_COLOR))
	_level_up_button = UiKit.button("", level_up_selected)
	_ship_list.add_child(_level_up_button)
	var slots := int(p["slots"])
	if slots > 0:
		var working := MainScreenModel.room_crew_rows(state, selected_instance)
		_ship_list.add_child(UiKit.label("%s %d/%d" % [tr("ui.slots"), working.size(), slots], UiKit.SELECT_COLOR))
		for c in working:
			var h := UiKit.hrow()
			h.add_child(UiKit.label("%s Lv%d" % [tr(c["name_key"]), c["level"]], UiKit.grade_color(c["grade"])))
			h.add_child(UiKit.button(tr("ui.remove"), unassign.bind(c["crew_id"])))
			_ship_list.add_child(h)
		if working.size() < slots:
			_ship_list.add_child(UiKit.button(tr("ui.add_crew"), set_panel_mode.bind("crew", -1)))
	var spots := state.room_spots(selected_instance)
	if not spots.is_empty():
		_ship_list.add_child(UiKit.label(tr("ui.deco_spots"), UiKit.SELECT_COLOR))
		for i in spots.size():
			var h := UiKit.hrow()
			if str(spots[i]).is_empty():
				h.add_child(UiKit.label("%d. %s" % [i + 1, tr("ui.empty")], UiKit.DIM_COLOR))
				h.add_child(UiKit.button(tr("ui.place"), set_panel_mode.bind("deco", i)))
			else:
				var def: Dictionary = state.deco_defs.get(spots[i], {})
				h.add_child(UiKit.label("%d. %s" % [i + 1, tr(str(def.get("name_key", spots[i])))]))
				h.add_child(UiKit.button(tr("ui.change"), set_panel_mode.bind("deco", i)))
				h.add_child(UiKit.button(tr("ui.remove"), remove_deco_selected.bind(i)))
			_ship_list.add_child(h)
	_ship_list.add_child(HSeparator.new())
	_ship_list.add_child(UiKit.button(tr("ui.demolish"), demolish_selected))


func _panel_pick_crew() -> void:
	_ship_title.text = tr("ui.pick_crew")
	_ship_list.add_child(UiKit.button(tr("ui.back"), set_panel_mode.bind("", -1)))
	var rows := MainScreenModel.assignable_crew(state, selected_instance)
	if rows.is_empty():
		_ship_list.add_child(UiKit.wrap_label(tr("ui.no_crew_to_assign"), UiKit.DIM_COLOR))
	for c in rows:
		var text := "%s %s Lv%d %s" % [UiKit.stars(c["grade"]), tr(c["name_key"]), c["level"], tr("role." + str(c["role"]))]
		if c["match"]:
			text += " [%s]" % tr("ui.role_match")
		if c["status"] == "room":
			text += " (%s)" % tr("status.room")
		var b := UiKit.button(text, assign_to_selected.bind(c["crew_id"]))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_color_override("font_color", UiKit.grade_color(c["grade"]))
		b.set_meta("crew_id", c["crew_id"])
		_ship_list.add_child(b)


func _panel_pick_deco() -> void:
	_ship_title.text = tr("ui.pick_deco") % (deco_spot + 1)
	_ship_list.add_child(UiKit.button(tr("ui.back"), set_panel_mode.bind("", -1)))
	var rows := MainScreenModel.deco_choices(state)
	if rows.is_empty():
		_ship_list.add_child(UiKit.wrap_label(tr("ui.no_deco"), UiKit.DIM_COLOR))
	for d in rows:
		var b := UiKit.button("%s x%d (%s, %s +%d)" % [tr(d["name_key"]), d["available"], tr("style." + str(d["style"])),
			tr("ui.ambience"), d["points"]], place_deco_selected.bind(d["deco_id"]))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.set_meta("deco_id", d["deco_id"])
		_ship_list.add_child(b)


# Text and enabled flags only (no node changes), safe every REFRESH_SEC.
func _refresh_ship_panel() -> void:
	if selected_instance != 0 and panel_mode == "" and _level_up_button != null:
		var p := MainScreenModel.room_panel(state, selected_instance)
		if p.is_empty():
			clear_selection()
			return
		_level_up_button.text = "%s (%s)" % [tr("ui.level_up"), UiKit.cost_text(self, p["level_up_cost"])]
		_level_up_button.disabled = p["error"] != GameState.OK
	elif selected_cell.x >= 0:
		var by_id := {}
		for o in MainScreenModel.build_options(state, selected_cell.x, selected_cell.y):
			by_id[o["module_id"]] = o
		for b in _build_buttons:
			var o: Dictionary = by_id.get(b.get_meta("module_id"), {})
			b.disabled = o.is_empty() or o["error"] != GameState.OK


func get_resource_text() -> String:
	return _res_label.text


func get_status_text() -> String:
	return _status_label.text


func get_cell_buttons() -> Array:
	return _cell_buttons


func get_room_buttons() -> Array:
	return _room_buttons


func get_build_buttons() -> Array:
	return _build_buttons


func get_level_up_button() -> Button:
	return _level_up_button


# Every button inside the given tab root (or the whole screen for "").
func buttons_in(tab_name: String = "") -> Array:
	var result: Array = []
	_collect_buttons(_roots[tab_name] if tab_name != "" else self, result)
	return result


func _collect_buttons(node: Node, out: Array) -> void:
	for c in node.get_children():
		if c.is_queued_for_deletion():
			continue
		if c is Button:
			out.append(c)
		_collect_buttons(c, out)


# ---------------------------------------------------------------- crew tab

func _rebuild_crew() -> void:
	UiKit.clear(_crew_list)
	var rows := MainScreenModel.crew_rows(state)
	_crew_list.add_child(UiKit.label(tr("ui.crew_count") % rows.size(), UiKit.SELECT_COLOR))
	for c in rows:
		var h := UiKit.hrow()
		var dot := ColorRect.new()
		dot.color = UiKit.RACE_COLORS.get(c["race"], UiKit.OTHER_COLOR)
		dot.custom_minimum_size = Vector2(10, 10)
		h.add_child(dot)
		var name_l := UiKit.label("%s %s" % [UiKit.stars(c["grade"]), tr(c["name_key"])], UiKit.grade_color(c["grade"]))
		name_l.custom_minimum_size = Vector2(150, 0)
		h.add_child(name_l)
		var info := UiKit.label("%s / %s / Lv%d (%d/%d)" % [tr("race." + str(c["race"])), tr("role." + str(c["role"])),
			c["level"], c["exp"], c["exp_next"]])
		info.custom_minimum_size = Vector2(230, 0)
		h.add_child(info)
		var where := tr("status." + str(c["status"]))
		if c["status"] == "room":
			var m := state.layout.get_module(int(c["location"]))
			if not m.is_empty():
				where = tr(str(m["def"].get("name_key", "")))
		h.add_child(UiKit.label(where, UiKit.DIM_COLOR))
		if c["status"] == "room":
			h.add_child(UiKit.button(tr("ui.remove"), unassign.bind(c["crew_id"])))
		_crew_list.add_child(h)
	_crew_list.add_child(UiKit.wrap_label(tr("ui.crew_help"), UiKit.DIM_COLOR))


# ---------------------------------------------------------------- mission tab

func _build_mission_tab(root: Control) -> void:
	var left := UiKit.panel()
	left.size = Vector2(root.size.x - PANEL_W - MARGIN, root.size.y)
	root.add_child(left)
	var sl := UiKit.scroll_list()
	left.add_child(sl[0])
	_queue_list = sl[1]
	var right := UiKit.panel()
	right.position = Vector2(root.size.x - PANEL_W, 0)
	right.size = Vector2(PANEL_W, root.size.y)
	root.add_child(right)
	var sr := UiKit.scroll_list()
	right.add_child(sr[0])
	_party_list = sr[1]


func _mission_sig() -> String:
	var parts: PackedStringArray = [str(state.missions.queue), str(state.next_mission_in(now()) > 0)]
	for r in MainScreenModel.active_rows(state, now()):
		parts.append("%s:%s" % [r["mission_id"], r["ready"]])
	return "|".join(parts)


func _rebuild_missions() -> void:
	_mission_signature = _mission_sig()
	_time_labels.clear()
	UiKit.clear(_queue_list)
	var t := now()
	_queue_list.add_child(UiKit.label(tr("ui.active_missions"), UiKit.SELECT_COLOR))
	var active := MainScreenModel.active_rows(state, t)
	if active.is_empty():
		_queue_list.add_child(UiKit.label(tr("ui.none"), UiKit.DIM_COLOR))
	for a in active:
		var h := UiKit.hrow()
		var names: PackedStringArray = []
		for crew_id in a["crew"]:
			names.append(tr(str(state.crew_defs.get(crew_id, {}).get("name_key", crew_id))))
		var l := UiKit.label("%s (%s)" % [tr(a["name_key"]), ", ".join(names)])
		l.custom_minimum_size = Vector2(250, 0)
		l.clip_text = true
		h.add_child(l)
		if a["ready"]:
			h.add_child(UiKit.button(tr("ui.claim"), claim.bind(a["index"])))
		else:
			var tl := UiKit.label(MainScreenModel.format_duration(a["left_sec"]), UiKit.DIM_COLOR)
			_time_labels[a["index"]] = tl
			h.add_child(tl)
		_queue_list.add_child(h)
	_queue_list.add_child(HSeparator.new())
	_queue_list.add_child(UiKit.label(tr("ui.mission_board") % [state.missions.queue.size(), MissionRules.QUEUE_MAX],
		UiKit.SELECT_COLOR))
	var queue := MainScreenModel.queue_rows(state)
	if queue.is_empty():
		_queue_list.add_child(UiKit.label(tr("ui.no_mission"), UiKit.DIM_COLOR))
	for q in queue:
		var text := "%s  [%s] %s %d  %s" % [tr(q["name_key"]), tr("mtype." + str(q["type"])), tr("ui.difficulty"),
			int(q["difficulty"]), MainScreenModel.format_duration(q["duration_sec"])]
		var b := UiKit.button(text, select_mission.bind(q["index"]))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.toggle_mode = true
		b.button_pressed = q["index"] == selected_queue
		b.set_meta("queue_index", q["index"])
		_queue_list.add_child(b)
	if state.next_mission_in(t) > 0:
		var wl := UiKit.label(tr("ui.next_mission_in") % MainScreenModel.format_duration(state.next_mission_in(t)),
			UiKit.DIM_COLOR)
		_time_labels[-1] = wl
		_queue_list.add_child(wl)
	if selected_queue >= state.missions.queue.size():
		selected_queue = -1
		party.clear()
	_rebuild_party()


func _refresh_mission_times() -> void:
	var t := now()
	for a in MainScreenModel.active_rows(state, t):
		if _time_labels.has(a["index"]):
			_time_labels[a["index"]].text = MainScreenModel.format_duration(a["left_sec"])
	if _time_labels.has(-1):
		_time_labels[-1].text = tr("ui.next_mission_in") % MainScreenModel.format_duration(state.next_mission_in(t))


func select_mission(index: int) -> void:
	selected_queue = index
	party.clear()
	_rebuild_missions()


func toggle_party(crew_id: String) -> void:
	if party.has(crew_id):
		party.erase(crew_id)
	elif party.size() < MissionRules.PARTY_MAX:
		party.append(crew_id)
	else:
		say_code(GameState.ERR_PARTY_SIZE)
	_rebuild_party()


func _rebuild_party() -> void:
	UiKit.clear(_party_list)
	if selected_queue < 0 or selected_queue >= state.missions.queue.size():
		_party_list.add_child(UiKit.wrap_label(tr("ui.pick_mission"), UiKit.DIM_COLOR))
		return
	var q: Dictionary = MainScreenModel.queue_rows(state)[selected_queue]
	_party_list.add_child(UiKit.label(tr(q["name_key"]), UiKit.SELECT_COLOR))
	_party_list.add_child(UiKit.wrap_label(tr("desc." + str(q["mission_id"])), UiKit.DIM_COLOR))
	_party_list.add_child(UiKit.wrap_label("%s %s" % [tr("ui.reward"), UiKit.reward_text(self, q["rewards"])]))
	_party_list.add_child(UiKit.label(tr("ui.good_role") % tr("role." + str(MissionRules.ROLE_FOR_TYPE.get(q["type"], ""))),
		UiKit.DIM_COLOR))
	var pv := state.mission_preview(selected_queue, party)
	_party_list.add_child(UiKit.label(tr("ui.party") % [party.size(), MissionRules.PARTY_MAX]))
	_party_list.add_child(UiKit.label(tr("ui.power") % [int(pv["power"]), int(pv["difficulty"])]))
	_party_list.add_child(UiKit.label(tr("ui.chance") % int(round(float(pv["chance"]) * 100.0)),
		UiKit.GOOD_COLOR if float(pv["chance"]) >= 0.7 else UiKit.SELECT_COLOR))
	_party_list.add_child(UiKit.button(tr("ui.dispatch"), dispatch_selected, party.is_empty()))
	_party_list.add_child(HSeparator.new())
	for c in MainScreenModel.party_candidates(state):
		var picked := party.has(c["crew_id"])
		var text := "%s %s %s Lv%d %s" % ["[v]" if picked else "[ ]", UiKit.stars(c["grade"]), tr(c["name_key"]),
			c["level"], tr("role." + str(c["role"]))]
		if c["status"] == "room":
			text += " (%s)" % tr("status.room")
		var b := UiKit.button(text, toggle_party.bind(c["crew_id"]))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_color_override("font_color", UiKit.grade_color(c["grade"]))
		b.set_meta("crew_id", c["crew_id"])
		_party_list.add_child(b)
	_party_list.add_child(UiKit.wrap_label(tr("ui.dispatch_help"), UiKit.DIM_COLOR))


func dispatch_selected() -> int:
	var r := state.dispatch(selected_queue, party, now(), rng)
	if r["error"] != GameState.OK:
		return say_code(int(r["error"]))
	selected_queue = -1
	party.clear()
	say("msg.dispatched")
	_rebuild_missions()
	return GameState.OK


func claim(index: int) -> int:
	var r := state.claim_mission(index, now())
	if r["error"] != GameState.OK:
		return say_code(int(r["error"]))
	if r["battle"]:
		_play_battle(r)
	else:
		_queue_result_popup(r)
	_rebuild_missions()
	return GameState.OK


func is_battle_playing() -> bool:
	return _battle != null


func skip_battle() -> void:
	if _battle != null:
		_battle.skip()


func _play_battle(result: Dictionary) -> void:
	if _battle != null:
		_battle.queue_free()
	_battle = BattleViewScript.new()
	_overlay.add_child(_battle)
	_battle.finished.connect(_on_battle_finished.bind(result))
	_battle.play(result, state)


func _on_battle_finished(result: Dictionary) -> void:
	if _battle != null:
		_battle.queue_free()
		_battle = null
	_queue_result_popup(result)


func _queue_result_popup(r: Dictionary) -> void:
	var def: Dictionary = state.mission_defs.get(r["mission_id"], {})
	var lines: Array = []
	lines.append(tr("outcome." + str(r["outcome"])))
	var rw: Dictionary = r["rewards"]
	var parts: PackedStringArray = []
	for text in [UiKit.reward_text(self, rw["resources"]), UiKit.reward_text(self, rw["currencies"])]:
		if not text.is_empty():
			parts.append(text)
	lines.append("%s %s" % [tr("ui.reward"), ", ".join(parts) if not parts.is_empty() else tr("ui.none")])
	lines.append(tr("ui.exp_gain") % r["exp"])
	for crew_id in r["level_ups"]:
		if int(r["level_ups"][crew_id]) > 0:
			lines.append(tr("ui.level_up_crew") % [tr(str(state.crew_defs.get(crew_id, {}).get("name_key", crew_id))),
				state.crew_roster.level(crew_id)])
	if not str(rw["story_flag"]).is_empty():
		lines.append(tr("story." + str(rw["story_flag"])))
	_queue_popup(tr(str(def.get("name_key", r["mission_id"]))), lines)


# ---------------------------------------------------------------- summon tab

func _rebuild_summon() -> void:
	UiKit.clear(_summon_box)
	var info := MainScreenModel.summon_info(state)
	_summon_box.add_child(UiKit.label(tr("ui.summon_title"), UiKit.SELECT_COLOR))
	_summon_box.add_child(UiKit.wrap_label(tr("ui.summon_help"), UiKit.DIM_COLOR))
	for kind in [Summon.NORMAL, Summon.ADVANCED]:
		var h := UiKit.hrow()
		var cost: Dictionary = info[kind]["cost"]
		var cost_parts: PackedStringArray = []
		for cur in cost:
			cost_parts.append("%s %d" % [tr("res." + str(cur)), int(cost[cur])])
		var b := UiKit.button("%s (%s)" % [tr("summon." + kind), ", ".join(cost_parts)], do_summon.bind(kind),
			not info[kind]["can"])
		b.custom_minimum_size = Vector2(200, 0)
		b.set_meta("kind", kind)
		h.add_child(b)
		_summon_box.add_child(h)
		var rates: PackedStringArray = []
		var table: Array = Summon.RATES[kind]
		for g in table.size():
			if float(table[g]) > 0.0:
				rates.append("%s %s%%" % [UiKit.stars(g + 1), str(snappedf(float(table[g]) * 100.0, 0.1))])
		_summon_box.add_child(UiKit.label("    " + "  ".join(rates), UiKit.DIM_COLOR))
	_summon_box.add_child(UiKit.label(tr("ui.pity") % [info["pity_hero_left"], info["pity_legend_left"]], UiKit.DIM_COLOR))
	_summon_box.add_child(HSeparator.new())
	if not last_summon.is_empty():
		var def: Dictionary = state.crew_defs.get(last_summon["crew_id"], {})
		_summon_box.add_child(UiKit.label(tr("ui.signal_received"), UiKit.SELECT_COLOR))
		_summon_box.add_child(UiKit.label("%s %s  (%s / %s)" % [UiKit.stars(last_summon["grade"]),
			tr(str(def.get("name_key", last_summon["crew_id"]))), tr("race." + str(def.get("race", ""))),
			tr("role." + str(def.get("role", "")))], UiKit.grade_color(last_summon["grade"])))
		_summon_box.add_child(UiKit.wrap_label(tr("racedesc." + str(def.get("race", ""))), UiKit.DIM_COLOR))
		if last_summon["duplicate"]:
			_summon_box.add_child(UiKit.label(tr("ui.duplicate") % last_summon["shards"], UiKit.DIM_COLOR))


func do_summon(kind: String) -> int:
	var r := state.summon(kind, rng)
	if r["error"] != GameState.OK:
		return say_code(int(r["error"]))
	last_summon = r
	say("msg.summoned")
	_rebuild_summon()
	return GameState.OK


# ---------------------------------------------------------------- shop tab

func _rebuild_shop() -> void:
	UiKit.clear(_shop_list)
	_shop_list.add_child(UiKit.label(tr("ui.shop_title"), UiKit.SELECT_COLOR))
	_shop_list.add_child(UiKit.wrap_label(tr("ui.shop_help"), UiKit.DIM_COLOR))
	for d in MainScreenModel.shop_rows(state):
		var h := UiKit.hrow()
		var name_l := UiKit.label("%s %s" % [UiKit.stars(d["grade"]), tr(d["name_key"])], UiKit.grade_color(d["grade"]))
		name_l.custom_minimum_size = Vector2(170, 0)
		h.add_child(name_l)
		var info := UiKit.label("%s / %s +%d / %s %d (%s %d)" % [tr("style." + str(d["style"])), tr("ui.ambience"),
			d["points"], tr("ui.owned"), d["owned"], tr("ui.unplaced"), maxi(d["available"], 0)], UiKit.DIM_COLOR)
		info.custom_minimum_size = Vector2(260, 0)
		h.add_child(info)
		if d["source"] == "shop":
			var b := UiKit.button("%s %s" % [tr("ui.buy"), UiKit.cost_text(self, d["price"])], buy.bind(d["deco_id"]),
				d["error"] != GameState.OK)
			b.set_meta("deco_id", d["deco_id"])
			h.add_child(b)
		else:
			h.add_child(UiKit.label(tr("source." + str(d["source"])), UiKit.DIM_COLOR))
		_shop_list.add_child(h)


func buy(deco_id: String) -> int:
	var err := state.buy_decoration(deco_id)
	_rebuild_shop()
	refresh()
	if err == GameState.OK:
		say("msg.bought")
		return err
	return say_code(err)


# ---------------------------------------------------------------- popups

func _queue_offline_popup(summary: Dictionary) -> void:
	var lines: Array = [tr("ui.offline_time") % MainScreenModel.format_duration(int(summary["seconds"]))]
	var gained: Dictionary = summary.get("gained", {})
	var parts: PackedStringArray = []
	for id in gained:
		if not gained[id].is_zero():
			parts.append("%s +%s" % [tr("res." + str(id)), gained[id].format()])
	lines.append(tr("ui.offline_gain") % (", ".join(parts) if not parts.is_empty() else tr("ui.none")))
	if int(summary.get("ready_missions", 0)) > 0:
		lines.append(tr("ui.offline_missions") % int(summary["ready_missions"]))
	_queue_popup(tr("popup.offline_title"), lines)


func _queue_popup(title: String, lines: Array) -> void:
	_popups.append({"title": title, "lines": lines})
	if _popups.size() == 1:
		_show_next_popup()


func has_popup() -> bool:
	return not _popups.is_empty()


func popup_title() -> String:
	return str(_popups[0]["title"]) if not _popups.is_empty() else ""


func close_popup() -> void:
	for c in _overlay.get_children():
		if c.has_meta("popup"):
			_overlay.remove_child(c)
			c.queue_free()
	if not _popups.is_empty():
		_popups.pop_front()
	if not _popups.is_empty():
		_show_next_popup()


func _show_next_popup() -> void:
	var p: Dictionary = _popups[0]
	var shade := ColorRect.new()
	shade.set_meta("popup", true)
	shade.color = Color(0, 0, 0, 0.6)
	shade.size = Vector2(VIEW_W, VIEW_H)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay.add_child(shade)
	var panel := UiKit.panel(Color(0.1, 0.1, 0.16))
	panel.position = Vector2(VIEW_W / 2 - 170, 70)
	panel.custom_minimum_size = Vector2(340, 0)
	shade.add_child(panel)
	var box := UiKit.vlist()
	panel.add_child(box)
	box.add_child(UiKit.label(p["title"], UiKit.SELECT_COLOR))
	for line in p["lines"]:
		box.add_child(UiKit.wrap_label(str(line)))
	box.add_child(UiKit.button(tr("ui.ok"), close_popup))
