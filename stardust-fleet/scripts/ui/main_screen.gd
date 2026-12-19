# Role: Main screen (prototype): resource bar, ship grid, build/level-up panel (docs/MODULE_SPECS.md section 9)
# Usage: root script of scenes/main.tscn; binds Game.state in _ready, or call bind(state) directly (tests)
# Author: YeonJu / Version : 1.0
extends Control

# Display and input only. Numbers and rules come from MainScreenModel / GameState.
# Text is shown through tr() keys; placeholder colored rooms until pixel assets exist.

const REFRESH_SEC := 0.25
const VIEW_W := 480
const VIEW_H := 270
const MARGIN := 4
const TOP_H := 14
const STATUS_H := 14
const PANEL_W := 168
const MAX_CELL := 48
const FONT_SIZE := 8
const CATEGORY_COLORS := {
	"production": Color(0.24, 0.42, 0.66),
	"living": Color(0.32, 0.56, 0.34),
}
const OTHER_COLOR := Color(0.45, 0.45, 0.5)
const EMPTY_COLOR := Color(0.1, 0.1, 0.14)
const SELECT_COLOR := Color(0.95, 0.8, 0.3)

var state: GameState
var selected_cell := Vector2i(-1, -1)
var selected_instance := 0
var status_key := ""

var _since_refresh := 0.0
var _resource_label: Label
var _ambience_label: Label
var _grid: Control
var _panel_title: Label
var _panel_info: Label
var _panel_list: VBoxContainer
var _status_label: Label
var _cell_buttons: Array = []
var _room_buttons: Array = []
var _build_buttons: Array = []
var _level_up_button: Button


func _ready() -> void:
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


func _set_status(code: int) -> int:
	status_key = MainScreenModel.error_key(code)
	_status_label.text = tr(status_key)
	return code


func _build_ui() -> void:
	var t := Theme.new()
	t.default_font_size = FONT_SIZE
	theme = t
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.04, 0.07)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_resource_label = _label(Vector2(MARGIN, 2), Vector2(VIEW_W - PANEL_W - MARGIN * 2, TOP_H))
	_ambience_label = _label(Vector2(VIEW_W - PANEL_W, 2), Vector2(PANEL_W - MARGIN, TOP_H))
	_grid = Control.new()
	_grid.position = Vector2(MARGIN, TOP_H + MARGIN)
	_grid.size = Vector2(VIEW_W - PANEL_W - MARGIN * 3, VIEW_H - TOP_H - STATUS_H - MARGIN * 3)
	add_child(_grid)
	var panel := PanelContainer.new()
	panel.position = Vector2(VIEW_W - PANEL_W, TOP_H + MARGIN)
	panel.size = Vector2(PANEL_W - MARGIN, _grid.size.y)
	add_child(panel)
	var box := VBoxContainer.new()
	panel.add_child(box)
	_panel_title = Label.new()
	box.add_child(_panel_title)
	_panel_info = Label.new()
	_panel_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_panel_info)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(scroll)
	_panel_list = VBoxContainer.new()
	_panel_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_panel_list)
	_status_label = _label(Vector2(MARGIN, VIEW_H - STATUS_H - 2), Vector2(VIEW_W - MARGIN * 2, STATUS_H))
	_rebuild_panel()


func _label(pos: Vector2, size_px: Vector2) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = size_px
	l.clip_text = true
	add_child(l)
	return l


func _cell_size() -> int:
	var w := int(_grid.size.x) / maxi(1, state.layout.cols)
	var h := int(_grid.size.y) / maxi(1, state.layout.rows)
	return mini(MAX_CELL, mini(w, h))


func _rebuild_grid() -> void:
	for c in _grid.get_children():
		_grid.remove_child(c)
		c.free()
	_cell_buttons.clear()
	_room_buttons.clear()
	var cell := _cell_size()
	for row in state.layout.rows:
		for col in state.layout.cols:
			if MainScreenModel.cell_owner(state, col, row) != 0:
				continue
			var b := Button.new()
			b.position = Vector2(col * cell, row * cell)
			b.size = Vector2(cell - 1, cell - 1)
			b.add_theme_stylebox_override("normal", _box(EMPTY_COLOR, selected_cell == Vector2i(col, row)))
			b.pressed.connect(select_cell.bind(col, row))
			_grid.add_child(b)
			_cell_buttons.append(b)
	for r in MainScreenModel.rooms(state):
		var b := Button.new()
		b.position = Vector2(r["col"] * cell, r["row"] * cell)
		b.size = Vector2(r["w"] * cell - 1, r["h"] * cell - 1)
		b.clip_text = true
		b.text = "%s\nLv%d" % [tr(r["name_key"]), r["level"]]
		var category: String = str(state.module_defs.get(r["module_id"], {}).get("category", ""))
		b.add_theme_stylebox_override("normal",
			_box(CATEGORY_COLORS.get(category, OTHER_COLOR), selected_instance == r["instance_id"]))
		b.pressed.connect(select_cell.bind(r["col"], r["row"]))
		_grid.add_child(b)
		_room_buttons.append(b)


func _box(color: Color, selected: bool) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_border_width_all(1)
	s.border_color = SELECT_COLOR if selected else color.lightened(0.25)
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
