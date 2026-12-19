# Role: Main screen (prototype): resource bar, ship grid, build/level-up panel (docs/MODULE_SPECS.md section 9)
# Usage: root script of scenes/main.tscn; binds Game.state in _ready, or call bind(state) directly (tests)
# Author: YeonJu / Version : 1.0
extends Control

# Display and input only. Numbers and rules come from MainScreenModel / GameState.
# Layout follows docs/art_design.md section 2-2; rooms are placeholder color blocks until sprites exist.

const REFRESH_SEC := 0.25
const VIEW_W := 480
const VIEW_H := 270
const CELL := 32
const TOP_BAR := Rect2(0, 0, 480, 16)
const SHIP_VIEW := Rect2(0, 16, 304, 222)
const SIDE_PANEL := Rect2(304, 16, 176, 222)
const DIALOGUE := Rect2(0, 238, 304, 16)
const BOTTOM_MENU := Rect2(0, 254, 480, 16)
const FONT_BODY := "res://assets/fonts/Galmuri9.ttf"
const FONT_TITLE := "res://assets/fonts/Galmuri11.ttf"
const FONT_BODY_SIZE := 10
const FONT_TITLE_SIZE := 12
const TAB_KEYS := ["ui.tab.room", "ui.tab.deco", "ui.tab.crew"]
const MENU_KEYS := ["ui.menu.expedition", "ui.menu.summon", "ui.menu.exterior", "ui.menu.story", "ui.menu.warp"]
const CATEGORY_COLOR := {"production": Palette.ACC_PROD, "living": Palette.ACC_LIVE}
const OTHER_CATEGORY_COLOR := Palette.ACC_CMD

var state: GameState
var selected_cell := Vector2i(-1, -1)
var selected_instance := 0
var status_key := ""

var _pal: Array = Palette.colors(Palette.DEFAULT_SET)
var _since_refresh := 0.0
var _resource_label: Label
var _ambience_label: Label
var _hull: Panel
var _grid: Control
var _panel_title: Label
var _panel_info: Label
var _panel_list: VBoxContainer
var _status_label: Label
var _cell_buttons: Array = []
var _room_buttons: Array = []
var _build_buttons: Array = []
var _tab_buttons: Array = []
var _menu_buttons: Array = []
var _level_up_button: Button


func _ready() -> void:
	get_window().min_size = Vector2i(VIEW_W, VIEW_H)  # integer scaling clips windows smaller than the base size
	if state != null:
		return
	var game := get_node_or_null("/root/Game")
	if game != null and game.get("state") != null:
		bind(game.state)
	else:
		push_error("MainScreen: Game autoload state not found")


func _process(delta: float) -> void:
	if state == null:
		return
	_since_refresh += delta
	if _since_refresh >= REFRESH_SEC:
		_since_refresh = 0.0
		refresh()


# Call while this node is inside the scene tree (theme fonts size the 16px strips).
func bind(p_state: GameState) -> void:
	state = p_state
	if _grid == null:
		_build_ui()
	_rebuild_grid()
	refresh()


# Resource bar and panel affordability (cheap; grid is rebuilt only on structure changes).
func refresh() -> void:
	var parts: PackedStringArray = []
	for row in MainScreenModel.resource_rows(state):
		parts.append("%s %s" % [tr("res." + str(row["id"])), row["text"]])
	_resource_label.text = "  ".join(parts)
	_ambience_label.text = "%s +%d%%" % [tr("ui.ambience"), MainScreenModel.ambience_percent(state)]
	_refresh_panel()


func select_cell(col: int, row: int) -> void:
	var owner := MainScreenModel.cell_owner(state, col, row)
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
	_rebuild_panel()


func build(module_id: String) -> int:
	if selected_cell.x < 0:
		return _set_status(ShipLayout.ERR_OUT_OF_GRID)
	var r := state.build_module(module_id, selected_cell.x, selected_cell.y)
	if r["error"] == GameState.OK:
		selected_instance = int(r["instance_id"])
		selected_cell = Vector2i(-1, -1)
		_rebuild_grid()
	_rebuild_panel()
	refresh()
	return _set_status(int(r["error"]))


func level_up_selected() -> int:
	var err := state.level_up(selected_instance)
	if err == GameState.OK:
		_rebuild_grid()
	_rebuild_panel()
	refresh()
	return _set_status(err)


func get_resource_text() -> String:
	return _resource_label.text


func get_cell_buttons() -> Array:
	return _cell_buttons


func get_room_buttons() -> Array:
	return _room_buttons


func get_build_buttons() -> Array:
	return _build_buttons


func get_level_up_button() -> Button:
	return _level_up_button


func get_tab_buttons() -> Array:
	return _tab_buttons


func get_menu_buttons() -> Array:
	return _menu_buttons


func get_status_rect() -> Rect2:
	return Rect2(_status_label.position, _status_label.size)


# Top-left of the ship grid, centered in SHIP_VIEW (whole pixels).
func grid_origin() -> Vector2:
	var w := state.layout.cols * CELL
	var h := state.layout.rows * CELL
	return SHIP_VIEW.position + Vector2(int(SHIP_VIEW.size.x - w) / 2, int(SHIP_VIEW.size.y - h) / 2)


func _set_status(code: int) -> int:
	status_key = MainScreenModel.error_key(code)
	_status_label.text = tr(status_key)
	return code


func _build_ui() -> void:
	theme = _make_theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect(Rect2(0, 0, VIEW_W, VIEW_H), _pal[Palette.VOID])
	_rect(TOP_BAR, _pal[Palette.BG_DEEP])
	_resource_label = _label(Rect2(4, 0, 360, 16))
	_ambience_label = _label(Rect2(368, 0, 108, 16))
	_ambience_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_ambience_label.add_theme_color_override("font_color", _pal[Palette.GLOW])
	_hull = Panel.new()
	_hull.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hull.add_theme_stylebox_override("panel", _box(Palette.HULL_MID, Palette.OUTLINE))
	add_child(_hull)
	_grid = Control.new()
	add_child(_grid)
	var panel := PanelContainer.new()
	panel.position = SIDE_PANEL.position
	panel.size = SIDE_PANEL.size
	panel.add_theme_stylebox_override("panel", _box(Palette.BG_MID, Palette.OUTLINE, 4))
	add_child(panel)
	var box := VBoxContainer.new()
	panel.add_child(box)
	var tabs := HBoxContainer.new()
	box.add_child(tabs)
	for i in TAB_KEYS.size():
		var tb := Button.new()
		tb.text = tr(TAB_KEYS[i])
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.disabled = i != 0  # deco and crew tabs are frames until their cards
		if i == 0:
			tb.add_theme_stylebox_override("normal", _box(Palette.HULL_MID, Palette.SELECT, 2))
		tabs.add_child(tb)
		_tab_buttons.append(tb)
	_panel_title = Label.new()
	_panel_title.add_theme_font_override("font", _font(FONT_TITLE))
	_panel_title.add_theme_font_size_override("font_size", FONT_TITLE_SIZE)
	box.add_child(_panel_title)
	_panel_info = Label.new()
	_panel_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_panel_info.add_theme_color_override("font_color", _pal[Palette.TEXT_DIM])
	box.add_child(_panel_info)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(scroll)
	_panel_list = VBoxContainer.new()
	_panel_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_panel_list)
	_rect(DIALOGUE, _pal[Palette.BG_DEEP])
	_status_label = _label(DIALOGUE)
	_rect(BOTTOM_MENU, _pal[Palette.BG_MID])
	for i in MENU_KEYS.size():
		var mb := Button.new()
		mb.disabled = true  # bottom menu is a frame until its cards
		add_child(mb)
		mb.notification(NOTIFICATION_THEME_CHANGED)  # use the 10px theme font before text and size
		mb.text = tr(MENU_KEYS[i])
		mb.position = Vector2(4 + i * 95, BOTTOM_MENU.position.y + 1)
		mb.size = Vector2(92, 14)
		_menu_buttons.append(mb)
	_rebuild_panel()


func _make_theme() -> Theme:
	var t := Theme.new()
	t.default_font = _font(FONT_BODY)
	t.default_font_size = FONT_BODY_SIZE
	t.set_color("font_color", "Label", _pal[Palette.TEXT])
	t.set_constant("line_spacing", "Label", 0)  # keep one line within a 16px strip
	t.set_stylebox("normal", "Label", StyleBoxEmpty.new())
	for state_name in ["normal", "hover", "pressed", "focus"]:
		t.set_stylebox(state_name, "Button", _button_box(Palette.HULL_MID))
	t.set_stylebox("disabled", "Button", _button_box(Palette.HULL_DARK))
	t.set_color("font_color", "Button", _pal[Palette.TEXT])
	t.set_color("font_hover_color", "Button", _pal[Palette.SELECT])
	t.set_color("font_disabled_color", "Button", _pal[Palette.TEXT_DIM])
	return t


# Pixel font without smoothing (shared FontFile resource).
func _font(path: String) -> FontFile:
	var f: FontFile = load(path)
	f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	f.hinting = TextServer.HINTING_NONE
	f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	return f


func _rect(r: Rect2, color: Color) -> ColorRect:
	var c := ColorRect.new()
	c.position = r.position
	c.size = r.size
	c.color = color
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	return c


func _label(r: Rect2) -> Label:
	var l := Label.new()
	l.clip_text = true
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(l)
	l.notification(NOTIFICATION_THEME_CHANGED)  # theme cache updates a frame later; refresh now so the 16px size holds
	l.position = r.position
	l.size = r.size
	return l


func _rebuild_grid() -> void:
	for c in _grid.get_children():
		_grid.remove_child(c)
		c.free()
	_cell_buttons.clear()
	_room_buttons.clear()
	var origin := grid_origin()
	_grid.position = origin
	var w := state.layout.cols * CELL
	var h := state.layout.rows * CELL
	_hull.position = origin - Vector2(14, 8)
	_hull.size = Vector2(w + 28, h + 16)
	for row in state.layout.rows:
		for col in state.layout.cols:
			if MainScreenModel.cell_owner(state, col, row) != 0:
				continue
			var b := Button.new()
			b.position = Vector2(col * CELL, row * CELL)
			b.size = Vector2(CELL, CELL)
			var border := Palette.SELECT if selected_cell == Vector2i(col, row) else Palette.BG_MID
			for s in ["normal", "hover", "pressed", "focus"]:
				b.add_theme_stylebox_override(s, _box(Palette.BG_DEEP, border))
			b.pressed.connect(select_cell.bind(col, row))
			_grid.add_child(b)
			_cell_buttons.append(b)
	for r in MainScreenModel.rooms(state):
		_grid.add_child(_room_tile(r))


# Room tile per art_design.md 2-3: body, 1px outline, 3px ceiling band in category color, 4px floor.
func _room_tile(r: Dictionary) -> Button:
	var b := Button.new()
	b.position = Vector2(r["col"] * CELL, r["row"] * CELL)
	b.size = Vector2(r["w"] * CELL, r["h"] * CELL)
	b.tooltip_text = "%s Lv%d" % [tr(r["name_key"]), r["level"]]
	var border := Palette.SELECT if selected_instance == r["instance_id"] else Palette.OUTLINE
	for s in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(s, _box(Palette.HULL_DARK, border))
	var category: String = str(state.module_defs.get(r["module_id"], {}).get("category", ""))
	var band := ColorRect.new()
	band.position = Vector2(1, 1)
	band.size = Vector2(b.size.x - 2, 3)
	band.color = _pal[CATEGORY_COLOR.get(category, OTHER_CATEGORY_COLOR)]
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(band)
	var floor_rect := ColorRect.new()
	floor_rect.position = Vector2(1, b.size.y - 5)
	floor_rect.size = Vector2(b.size.x - 2, 4)
	floor_rect.color = _pal[Palette.HULL_MID]
	floor_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(floor_rect)
	b.pressed.connect(select_cell.bind(r["col"], r["row"]))
	_room_buttons.append(b)
	return b


# 1px vertical padding keeps a 10px-font button within 14px.
func _button_box(bg_index: int) -> StyleBoxFlat:
	var s := _box(bg_index, Palette.OUTLINE, 3)
	s.content_margin_top = 1
	s.content_margin_bottom = 1
	return s


func _box(bg_index: int, border_index: int, margin: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = _pal[bg_index]
	s.set_border_width_all(1)
	s.border_color = _pal[border_index]
	s.set_content_margin_all(margin)
	return s


func _cost_text(cost: Dictionary) -> String:
	var parts: PackedStringArray = []
	for id in cost:
		parts.append("%s %s" % [tr("res." + str(id)), cost[id].format()])
	return " / ".join(parts)


func _rebuild_panel() -> void:
	for c in _panel_list.get_children():
		_panel_list.remove_child(c)
		c.free()
	_build_buttons.clear()
	_level_up_button = null
	if selected_instance != 0:
		_level_up_button = Button.new()
		_level_up_button.text = tr("ui.level_up")
		_level_up_button.pressed.connect(level_up_selected)
		_panel_list.add_child(_level_up_button)
	elif selected_cell.x >= 0:
		for o in MainScreenModel.build_options(state, selected_cell.x, selected_cell.y):
			var b := Button.new()
			b.set_meta("module_id", o["module_id"])
			b.text = "%s\n%s" % [tr(o["name_key"]), _cost_text(o["cost"])]
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			b.tooltip_text = tr(MainScreenModel.error_key(o["error"]))
			b.disabled = o["error"] != GameState.OK
			b.pressed.connect(build.bind(o["module_id"]))
			_panel_list.add_child(b)
			_build_buttons.append(b)
	_refresh_panel()


# Updates texts and enabled flags without recreating buttons (safe to call every REFRESH_SEC).
func _refresh_panel() -> void:
	if selected_instance != 0:
		var p := MainScreenModel.room_panel(state, selected_instance)
		if p.is_empty():
			selected_instance = 0
			_rebuild_panel()
			return
		_panel_title.text = "%s Lv%d" % [tr(p["name_key"]), p["level"]]
		_panel_info.text = "%s %d\n%s %s" % [tr("ui.slots"), p["slots"], tr("ui.cost"), _cost_text(p["level_up_cost"])]
		if _level_up_button != null:
			_level_up_button.disabled = p["error"] != GameState.OK
	elif selected_cell.x >= 0:
		_panel_title.text = tr("ui.build")
		_panel_info.text = ""
		var by_id := {}
		for o in MainScreenModel.build_options(state, selected_cell.x, selected_cell.y):
			by_id[o["module_id"]] = o
		for b in _build_buttons:
			var o: Dictionary = by_id.get(b.get_meta("module_id"), {})
			b.disabled = o.is_empty() or o["error"] != GameState.OK
	else:
		_panel_title.text = tr("ui.select_hint")
		_panel_info.text = ""
