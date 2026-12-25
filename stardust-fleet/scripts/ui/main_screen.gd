# Role: Main screen (beta): ship grid, side panel tabs (room / decoration / crew), expedition / summon / shop pages, popups (docs/MODULE_SPECS.md section 9)
# Usage: root script of scenes/main.tscn; binds Game.state in _ready, or call bind(state) directly (tests)
# Author: YeonJu / Version : 1.0
extends Control

# Display and input only. Numbers and rules come from MainScreenModel / GameState.
# Layout: docs/art_design.md section 6-2 (v2.1 base 1280x720, same strips as v1.0 with a wider ship view).
# Ship, rooms and decorations are drawn by ShipArt (section 6-3), crew by CrewArt (section 5-3).

const BattleViewScript := preload("res://scripts/ui/battle_view.gd")

const REFRESH_SEC := 0.25
const SLOW_REFRESH_SEC := 1.0
const HINT_AFTER_SEC := 8.0
const VIEW_W := 1280
const VIEW_H := 720
const CELL := 64
const TOP_BAR := Rect2(0, 0, 1280, 32)
const SHIP_VIEW := Rect2(0, 32, 928, 624)
const SIDE_PANEL := Rect2(928, 32, 352, 624)
const DIALOGUE := Rect2(0, 656, 928, 32)
const COIN_STRIP := Rect2(928, 656, 352, 32)
const BOTTOM_MENU := Rect2(0, 688, 1280, 32)
const PAGE_RECT := Rect2(0, 32, 1280, 624)
const MENU_W := 173
const SHIP_MARGIN := Vector2(160, 120)  # room for engines, nose and mast around the frame
const ZOOM_MAX := 1.5
const ZOOM_MIN := 0.3
const FIT_MIN := 0.35
const ZOOM_STEP := 1.15
const FONT_BODY := "res://assets/fonts/Galmuri9.ttf"
const FONT_TITLE := "res://assets/fonts/Galmuri11.ttf"
const FONT_BODY_SIZE := 20  # Galmuri9 at 2x
const FONT_TITLE_SIZE := 24  # Galmuri11 at 2x
const PORTRAIT := 32
const TABS := ["room", "deco", "crew"]
const TAB_KEYS := ["ui.tab.room", "ui.tab.deco", "ui.tab.crew"]
const MENU_KEYS := ["ui.menu.expedition", "ui.menu.summon", "ui.menu.voyage", "ui.menu.shipyard", "ui.menu.storage",
	"ui.menu.exterior", "ui.menu.warp"]
const MENU_PAGES := ["mission", "summon", "voyage", "shipyard", "storage", "exterior", ""]  # "" = frame only
const PAGES := ["mission", "summon", "shop", "voyage", "shipyard", "storage", "exterior"]
const PAGE_TITLE_KEYS := {"mission": "ui.page.mission", "summon": "ui.page.summon", "shop": "ui.page.shop",
	"voyage": "ui.page.voyage", "shipyard": "ui.page.shipyard", "storage": "ui.page.storage",
	"exterior": "ui.page.exterior"}

var state: GameState
var rng := RandomNumberGenerator.new()
var now_override := -1  # tests set a fixed clock
var panel_tab := "room"
var page := ""            # "" = ship view; otherwise one of PAGES covers the ship view and panel
var selected_cell := Vector2i(-1, -1)
var selected_instance := 0
var deco_spot := 0
var selected_queue := -1
var party: Array = []
var last_summon := {}
var status_key := ""

var _since_refresh := 0.0
var _since_slow := 0.0
var _since_status := 0.0
var _palette_set := ""
var _resource_label: Label
var _ambience_label: Label
var _coin_label: Label
var _status_label: Label
var _ship_view: ShipView
var _ship_clip: Control
var cam_zoom := 1.0      # multiplier on the fit zoom (mouse wheel)
var cam_pan := Vector2.ZERO  # offset from the centered position (right drag)
var _dragging := false
var _voyage_timer: Label
var equip_crew := ""      # crew picked on the storage page
var _hull_button: Button
var _grid: Control
var _panel_title: Label
var _panel_info: Label
var _panel_list: VBoxContainer
var _tab_buttons: Array = []
var _menu_buttons: Array = []
var _pages := {}        # page name -> Control
var _page_lists := {}   # page name -> VBoxContainer (mission: left list)
var _party_list: VBoxContainer
var _cell_buttons: Array = []
var _room_buttons: Array = []
var _build_buttons: Array = []
var _level_up_button: Button
var _mission_signature := ""
var _time_labels := {}  # active index -> Label (-1 = next mission timer)
var _overlay: Control
var _popups: Array = []  # [{title, lines}]
var _battle: Control
var _view_button: Button  # cutaway / exterior toggle on the ship view (ship_design.md 7)
var _encounter: NpcShipView   # voyage encounter strip (ship_design.md 10-4)
var _encounter_left := 0.0
var _encounter_ships: Array = []
var _name_edit: LineEdit


func _ready() -> void:
	get_window().min_size = Vector2i(VIEW_W / 2, VIEW_H / 2)  # canvas_items stretch: smaller windows shrink, keep text readable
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
	advance_encounter(delta)
	_since_refresh += delta
	_since_slow += delta
	_since_status += delta
	if _since_refresh >= REFRESH_SEC:
		_since_refresh = 0.0
		refresh()
	if _since_slow >= SLOW_REFRESH_SEC:
		_since_slow = 0.0
		slow_refresh()


# F11 toggles fullscreen (1280x720 base: 1080p = 1.5x, 1440p = 2x, 4K = 3x).
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F11:
		var w := get_window()
		w.mode = Window.MODE_WINDOWED if w.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN


func now() -> int:
	return now_override if now_override >= 0 else int(Time.get_unix_time_from_system())


# Call while this node is inside the scene tree (theme fonts size the 16px strips).
func bind(p_state: GameState) -> void:
	state = p_state
	_palette_set = str(state.current_ship_class().get("palette_set", Palette.DEFAULT_SET))
	UiKit.set_palette(_palette_set)
	if _grid == null:
		_build_ui()
	_rebuild_grid()
	_rebuild_panel()
	refresh()


# Cheap update: resource bar, coins, timers and enabled flags.
func refresh() -> void:
	var parts: PackedStringArray = []
	for row in MainScreenModel.resource_rows(state):
		if MissionRules.CURRENCY_IDS.has(row["id"]):
			continue
		parts.append("%s %s" % [tr("res." + str(row["id"])), row["text"]])
	_resource_label.text = "  ".join(parts)
	_ambience_label.text = "%s +%d%%" % [tr("ui.ambience"), MainScreenModel.ambience_percent(state)]
	var coins: PackedStringArray = []
	for row in MainScreenModel.coin_rows(state):
		coins.append("%s %d" % [tr("res.short." + str(row["id"])), row["amount"]])
	_coin_label.text = "  ".join(coins)
	_coin_label.tooltip_text = tr("ui.coins_help")
	if page == "":
		_refresh_panel()
	elif page == "mission":
		_refresh_mission_times()


# Once a second: mission arrivals, structural changes, Mochi hint.
func slow_refresh() -> void:
	if state.refresh_missions(now(), rng) > 0:
		say("msg.new_mission")
	var voyages := state.update_voyages(now(), rng)
	if not voyages.is_empty():
		say("msg.voyage_done", [_voyage_line(voyages[voyages.size() - 1])])
		show_encounter(voyages[voyages.size() - 1])
		if page == "voyage":
			_rebuild_voyage_page()
		elif page == "shipyard":
			_rebuild_shipyard_page()
	if page == "voyage" and _voyage_timer != null:
		_voyage_timer.text = tr("ui.voyage_next") % MainScreenModel.format_duration(state.next_voyage_in(now()))
	if page == "mission" and _mission_signature != _mission_sig():
		_rebuild_mission_page()
	elif page == "summon":
		_rebuild_summon_page()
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


# ---------------------------------------------------------------- frame

func _build_ui() -> void:
	theme = _make_theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect(Rect2(0, 0, VIEW_W, VIEW_H), UiKit.c(Palette.VOID))
	_rect(TOP_BAR, UiKit.c(Palette.BG_DEEP))
	_resource_label = _label(Rect2(8, 0, 1080, 32))
	_ambience_label = _label(Rect2(1088, 0, 184, 32))
	_ambience_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_ambience_label.add_theme_color_override("font_color", UiKit.c(Palette.GLOW))
	_ship_clip = Control.new()  # camera window: the ship pans and zooms inside it (art_design.md 7-2)
	_ship_clip.position = SHIP_VIEW.position
	_ship_clip.size = SHIP_VIEW.size
	_ship_clip.clip_contents = true
	_ship_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ship_clip)
	_ship_view = ShipView.new()
	_ship_view.size = SHIP_VIEW.size
	_ship_clip.add_child(_ship_view)
	_grid = Control.new()
	_ship_clip.add_child(_grid)
	_view_button = UiKit.button(tr("ui.view.exterior"), toggle_exterior_view)
	_view_button.focus_mode = Control.FOCUS_NONE
	_view_button.position = SHIP_VIEW.position + Vector2(8, 8)
	_view_button.size = Vector2(150, 28)
	add_child(_view_button)
	_build_side_panel()
	_rect(DIALOGUE, UiKit.c(Palette.BG_DEEP))
	_status_label = _label(DIALOGUE)
	_status_label.position.x += 6
	_status_label.size.x -= 6
	_status_label.add_theme_color_override("font_color", UiKit.c(Palette.GLOW))
	_rect(COIN_STRIP, UiKit.c(Palette.BG_DEEP))
	_coin_label = _label(COIN_STRIP)
	_coin_label.mouse_filter = Control.MOUSE_FILTER_PASS
	_coin_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_coin_label.size.x -= 6
	_rect(BOTTOM_MENU, UiKit.c(Palette.BG_MID))
	for i in MENU_KEYS.size():
		var mb := Button.new()
		mb.focus_mode = Control.FOCUS_NONE
		mb.toggle_mode = true
		add_child(mb)
		mb.notification(NOTIFICATION_THEME_CHANGED)  # use the theme font before text and size
		mb.text = tr(MENU_KEYS[i])
		mb.position = Vector2(8 + i * (MENU_W + 8), BOTTOM_MENU.position.y + 2)
		mb.size = Vector2(MENU_W, 28)
		mb.disabled = MENU_PAGES[i] == ""
		if mb.disabled:
			mb.tooltip_text = tr("ui.later")
		else:
			mb.pressed.connect(toggle_page.bind(MENU_PAGES[i]))
		_menu_buttons.append(mb)
	for p in PAGES:
		_build_page(p)
	_overlay = Control.new()
	_overlay.size = Vector2(VIEW_W, VIEW_H)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_overlay)
	say("hint.welcome")


func _build_side_panel() -> void:
	var panel := PanelContainer.new()
	panel.position = SIDE_PANEL.position
	panel.size = SIDE_PANEL.size
	panel.add_theme_stylebox_override("panel", UiKit.box(Palette.BG_MID, Palette.OUTLINE, 8))
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 4)
	box.add_child(tabs)
	for i in TAB_KEYS.size():
		var tb := UiKit.button(tr(TAB_KEYS[i]), set_panel_tab.bind(TABS[i]))
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabs.add_child(tb)
		_tab_buttons.append(tb)
	_panel_title = Label.new()
	_panel_title.add_theme_font_override("font", _font(FONT_TITLE))
	_panel_title.add_theme_font_size_override("font_size", FONT_TITLE_SIZE)
	_panel_title.add_theme_color_override("font_color", UiKit.c(Palette.SELECT))
	_panel_title.clip_text = true
	box.add_child(_panel_title)
	_panel_info = Label.new()
	_panel_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_panel_info.custom_minimum_size = Vector2(80, 0)
	_panel_info.add_theme_color_override("font_color", UiKit.c(Palette.TEXT_DIM))
	box.add_child(_panel_info)
	var sl := UiKit.scroll_list()
	box.add_child(sl[0])
	_panel_list = sl[1]


func _build_page(name: String) -> void:
	var root := PanelContainer.new()
	root.position = PAGE_RECT.position
	root.size = PAGE_RECT.size
	root.add_theme_stylebox_override("panel", UiKit.box(Palette.BG_MID, Palette.OUTLINE, 8))
	root.visible = false
	add_child(root)
	_pages[name] = root
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	root.add_child(box)
	var head := UiKit.hrow()
	box.add_child(head)
	var title := Label.new()
	title.text = tr(PAGE_TITLE_KEYS[name])
	title.add_theme_font_override("font", _font(FONT_TITLE))
	title.add_theme_font_size_override("font_size", FONT_TITLE_SIZE)
	title.add_theme_color_override("font_color", UiKit.c(Palette.SELECT))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var close := UiKit.button(tr("ui.close"), close_page)
	close.custom_minimum_size = Vector2(120, 0)
	head.add_child(close)
	if name == "mission":
		var cols := UiKit.hrow()
		cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
		box.add_child(cols)
		var left := UiKit.scroll_list()
		left[0].custom_minimum_size = Vector2(552, 0)
		left[0].size_flags_horizontal = Control.SIZE_FILL
		cols.add_child(left[0])
		_page_lists[name] = left[1]
		cols.add_child(VSeparator.new())
		var right := UiKit.scroll_list()
		cols.add_child(right[0])
		_party_list = right[1]
	else:
		var sl := UiKit.scroll_list()
		box.add_child(sl[0])
		_page_lists[name] = sl[1]


func _make_theme() -> Theme:
	var t := Theme.new()
	t.default_font = _font(FONT_BODY)
	t.default_font_size = FONT_BODY_SIZE
	t.set_color("font_color", "Label", UiKit.c(Palette.TEXT))
	t.set_constant("line_spacing", "Label", 0)  # keep one line within a 32px strip
	t.set_stylebox("normal", "Label", StyleBoxEmpty.new())
	for state_name in ["normal", "hover", "focus"]:
		t.set_stylebox(state_name, "Button", _button_box(Palette.HULL_MID, Palette.OUTLINE))
	t.set_stylebox("pressed", "Button", _button_box(Palette.HULL_MID, Palette.SELECT))
	t.set_stylebox("hover_pressed", "Button", _button_box(Palette.HULL_MID, Palette.SELECT))
	t.set_stylebox("disabled", "Button", _button_box(Palette.HULL_DARK, Palette.OUTLINE))
	t.set_color("font_color", "Button", UiKit.c(Palette.TEXT))
	t.set_color("font_hover_color", "Button", UiKit.c(Palette.SELECT))
	t.set_color("font_pressed_color", "Button", UiKit.c(Palette.SELECT))
	t.set_color("font_hover_pressed_color", "Button", UiKit.c(Palette.SELECT))
	t.set_color("font_disabled_color", "Button", UiKit.c(Palette.TEXT_DIM))
	t.set_color("font_color", "TooltipLabel", UiKit.c(Palette.TEXT))
	t.set_stylebox("panel", "TooltipPanel", UiKit.box(Palette.BG_DEEP, Palette.HULL_LIGHT, 4))
	t.set_stylebox("separator", "HSeparator", UiKit.box(Palette.HULL_DARK, Palette.HULL_DARK))
	return t


# Pixel font without smoothing (shared FontFile resource).
func _font(path: String) -> FontFile:
	var f: FontFile = load(path)
	f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	f.hinting = TextServer.HINTING_NONE
	f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	return f


# 2px vertical padding keeps a 20px-font button within 28px.
func _button_box(bg_index: int, border_index: int) -> StyleBoxFlat:
	var s := UiKit.box(bg_index, border_index, 6)
	s.content_margin_top = 2
	s.content_margin_bottom = 2
	return s


func _rect(r: Rect2, color: Color) -> ColorRect:
	var cr := ColorRect.new()
	cr.position = r.position
	cr.size = r.size
	cr.color = color
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cr)
	return cr


func _label(r: Rect2) -> Label:
	var l := Label.new()
	l.clip_text = true
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(l)
	l.notification(NOTIFICATION_THEME_CHANGED)  # theme cache updates a frame later; refresh now so the 16px size holds
	l.position = r.position
	l.size = r.size
	return l


# ---------------------------------------------------------------- pages

func toggle_page(name: String) -> void:
	if page == name:
		close_page()
	else:
		open_page(name)


func open_page(name: String) -> void:
	page = name
	for p in PAGES:
		_pages[p].visible = p == name
	for i in _menu_buttons.size():
		_menu_buttons[i].set_pressed_no_signal(MENU_PAGES[i] == name)
	match name:
		"mission":
			_rebuild_mission_page()
		"summon":
			_rebuild_summon_page()
		"shop":
			_rebuild_shop_page()
		"voyage":
			_rebuild_voyage_page()
		"shipyard":
			_rebuild_shipyard_page()
		"storage":
			_rebuild_storage_page()
		"exterior":
			_rebuild_exterior_page()


func close_page() -> void:
	page = ""
	for p in PAGES:
		_pages[p].visible = false
	for b in _menu_buttons:
		b.set_pressed_no_signal(false)
	_rebuild_grid()
	_rebuild_panel()


# ---------------------------------------------------------------- ship view

# Ship zoom: small early frames are shown larger (up to ZOOM_MAX), the 12x5 flagship frame fits at 1.0.
func fit_zoom() -> float:
	var fit := minf((SHIP_VIEW.size.x - SHIP_MARGIN.x) / (state.layout.cols * CELL),
		(SHIP_VIEW.size.y - SHIP_MARGIN.y) / (state.layout.rows * CELL))
	return clampf(fit, FIT_MIN, ZOOM_MAX)


# Fit zoom (whole frame visible, small ships up to 1.5x) times the player's wheel zoom.
func grid_zoom() -> float:
	return clampf(fit_zoom() * cam_zoom, ZOOM_MIN, ZOOM_MAX * 1.5)


# Top-left of the ship grid, centered in SHIP_VIEW (whole pixels).
func grid_origin() -> Vector2:
	var z := grid_zoom()
	var w := state.layout.cols * CELL * z
	var h := state.layout.rows * CELL * z
	return SHIP_VIEW.position + Vector2(int(SHIP_VIEW.size.x - w) / 2, int(SHIP_VIEW.size.y - h) / 2) + cam_pan


# Moves and scales the ship without rebuilding the buttons.
func _apply_camera() -> void:
	var origin := grid_origin()
	_grid.position = origin - SHIP_VIEW.position
	_grid.scale = Vector2.ONE * grid_zoom()
	_ship_view.bind(state, origin - SHIP_VIEW.position, selected_cell, grid_zoom())


func reset_camera() -> void:
	cam_zoom = 1.0
	cam_pan = Vector2.ZERO
	_apply_camera()


# Wheel zoom keeps the point under the mouse in place; pan is limited so part of the ship stays in view.
func zoom_camera(factor: float, at: Vector2) -> void:
	var old_z := grid_zoom()
	var old_origin := grid_origin()
	cam_zoom = clampf(cam_zoom * factor, ZOOM_MIN / fit_zoom(), ZOOM_MAX * 1.5 / fit_zoom())
	var new_z := grid_zoom()
	var want := at - (at - old_origin) * (new_z / old_z)
	cam_pan += want - grid_origin()
	pan_camera(Vector2.ZERO)


func pan_camera(delta: Vector2) -> void:
	cam_pan += delta
	var span := Vector2(state.layout.cols, state.layout.rows) * CELL * grid_zoom() * 0.5 + SHIP_VIEW.size * 0.3
	cam_pan = cam_pan.clamp(-span, span)
	_apply_camera()


func _input(event: InputEvent) -> void:
	if state == null or page != "" or not _popups.is_empty() or _battle != null:
		return
	var mouse := get_local_mouse_position()
	if event is InputEventMouseButton:
		if not SHIP_VIEW.has_point(mouse) and not _dragging:
			return
		if event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom_camera(ZOOM_STEP, mouse)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom_camera(1.0 / ZOOM_STEP, mouse)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_dragging = event.pressed
		elif event.pressed and event.button_index == MOUSE_BUTTON_MIDDLE:
			reset_camera()
	elif event is InputEventMouseMotion and _dragging:
		pan_camera(event.relative / maxf(get_viewport().get_final_transform().get_scale().x, 0.01))


func _rebuild_grid() -> void:
	for ch in _grid.get_children():
		_grid.remove_child(ch)
		ch.free()
	_cell_buttons.clear()
	_room_buttons.clear()
	_apply_camera()
	for row in state.layout.rows:
		for col in state.layout.cols:
			if MainScreenModel.cell_owner(state, col, row) != 0:
				continue
			if not state.layout.is_hull(col, row) and not state.layout.in_shape(col, row):
				continue  # outside the tier silhouette (ship_design.md 3-3)
			if _ship_view.exterior:
				continue
			var b := Button.new()
			b.focus_mode = Control.FOCUS_NONE
			b.position = Vector2(col * CELL, row * CELL)
			b.size = Vector2(CELL, CELL)
			var hull := state.layout.is_hull(col, row)
			var border := Palette.SELECT if selected_cell == Vector2i(col, row) and hull else -1
			_flat_styles(b, border)
			b.tooltip_text = tr("ui.empty_cell") if hull else tr("ui.hull_frame")
			b.set_meta("hull", hull)
			b.pressed.connect(select_cell.bind(col, row))
			_grid.add_child(b)
			_cell_buttons.append(b)
	if _ship_view.exterior:
		return
	for r in MainScreenModel.rooms(state):
		_grid.add_child(_room_tile(r))


# Room tile per art_design.md 2-3 at 2x: body, outline, 6px ceiling band in category color, 8px floor.
# Decorations sit at their spot x (style color, 8x8 until sprites); crew stand on the floor as CrewSprite figures.
func _room_tile(r: Dictionary) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.position = Vector2(r["col"] * CELL, r["row"] * CELL)
	b.size = Vector2(r["w"] * CELL, r["h"] * CELL)
	b.tooltip_text = "%s Lv%d" % [tr(r["name_key"]), r["level"]]
	_flat_styles(b, Palette.SELECT if selected_instance == r["instance_id"] else -1)
	var category: String = str(state.module_defs.get(r["module_id"], {}).get("category", ""))
	var decos: Array = []
	var spots := state.room_spots(r["instance_id"])
	for i in spots.size():
		var d: Dictionary = state.deco_defs.get(spots[i], {})
		decos.append({"x": float((i + 1) * b.size.x / (spots.size() + 1)), "empty": str(spots[i]).is_empty(),
			"category": str(d.get("category", "")), "tint": UiKit.style_color(str(d.get("style", ""))),
			"shape": str(d.get("shape", ""))})
	var view := RoomView.new()
	view.size = b.size
	view.setup(str(r["module_id"]), category, int(r["level"]), decos)
	b.add_child(view)
	var crew: Array = state.layout.room_crew(r["instance_id"])
	for i in crew.size():
		var spr := CrewSprite.figure(state.crew_defs.get(crew[i], {}), b.size.x - 4, b.size.y - 10, hash(crew[i]),
			(i + 1) * (b.size.x - 4) / (crew.size() + 1))
		spr.look["gear"] = CrewArt.gear_look(state.outfit.equipped(crew[i]), state.item_defs)
		spr.position = Vector2(2, 0)
		spr.set_meta("crew_id", crew[i])
		b.add_child(spr)
	if r["module_id"] == ShipZones.BRIDGE or r["module_id"] == ShipZones.BRIDGE_LARGE:
		var cap := CrewSprite.figure({}, b.size.x - 4, b.size.y - 10, 11, b.size.x * 0.6)
		cap.look = CrewArt.captain_look(state.captain_look())
		cap.position = Vector2(2, 0)
		cap.set_meta("captain", true)
		b.add_child(cap)
	b.pressed.connect(select_cell.bind(r["col"], r["row"]))
	_room_buttons.append(b)
	return b


# Transparent button over drawn art: border only when selected (border_index >= 0) or hovered.
func _flat_styles(b: Button, border_index: int) -> void:
	for s in ["normal", "focus", "pressed"]:
		if border_index >= 0:
			var box := StyleBoxFlat.new()
			box.draw_center = false
			box.set_border_width_all(2)
			box.border_color = UiKit.c(border_index)
			b.add_theme_stylebox_override(s, box)
		else:
			b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	var hover := StyleBoxFlat.new()
	hover.bg_color = Color(UiKit.c(Palette.SELECT), 0.12)
	hover.set_border_width_all(2)
	hover.border_color = UiKit.c(Palette.HULL_LIGHT)
	b.add_theme_stylebox_override("hover", hover)


func select_cell(col: int, row: int) -> void:
	var owner := MainScreenModel.cell_owner(state, col, row)
	if owner != 0:
		if owner != selected_instance:
			deco_spot = 0
		selected_instance = owner
		selected_cell = Vector2i(-1, -1)
	elif col >= 0 and row >= 0 and col < state.layout.cols and row < state.layout.rows:
		selected_instance = 0
		selected_cell = Vector2i(col, row)
		panel_tab = "room"
	else:
		selected_instance = 0
		selected_cell = Vector2i(-1, -1)
	_rebuild_grid()
	_rebuild_panel()


func clear_selection() -> void:
	selected_instance = 0
	selected_cell = Vector2i(-1, -1)
	_rebuild_grid()
	_rebuild_panel()


func set_panel_tab(name: String) -> void:
	panel_tab = name
	_rebuild_panel()


func _structure_changed(msg_key: String) -> void:
	_rebuild_grid()
	_rebuild_panel()
	refresh()
	say(msg_key)


func build(module_id: String) -> int:
	if selected_cell.x < 0:
		return say_code(ShipLayout.ERR_OUT_OF_GRID)
	var r := state.build_module(module_id, selected_cell.x, selected_cell.y)
	if r["error"] != GameState.OK:
		_rebuild_panel()
		return say_code(int(r["error"]))
	selected_instance = int(r["instance_id"])
	selected_cell = Vector2i(-1, -1)
	deco_spot = 0
	_structure_changed("msg.built")
	return GameState.OK


func build_hull_selected() -> int:
	if selected_cell.x < 0:
		return say_code(ShipLayout.ERR_OUT_OF_GRID)
	var err := state.build_hull(selected_cell.x, selected_cell.y)
	if err != GameState.OK:
		_rebuild_panel()
		return say_code(err)
	_structure_changed("msg.hull_built")
	return GameState.OK


func level_up_selected() -> int:
	var err := state.level_up(selected_instance)
	if err != GameState.OK:
		return say_code(err)
	_structure_changed("msg.level_up")
	return err


func demolish_selected() -> int:
	var err := state.demolish(selected_instance)
	if err != GameState.OK:
		return say_code(err)
	selected_instance = 0
	_structure_changed("msg.demolished")
	return err


func assign_to_selected(crew_id: String) -> int:
	var err := state.assign_crew(crew_id, selected_instance)
	if err != GameState.OK:
		return say_code(err)
	_structure_changed("msg.assigned")
	return err


func unassign(crew_id: String) -> int:
	var err := state.unassign_crew(crew_id)
	if err != GameState.OK:
		return say_code(err)
	_structure_changed("msg.unassigned")
	return err


func select_spot(spot: int) -> void:
	deco_spot = spot
	_rebuild_panel()


func place_deco_selected(deco_id: String) -> int:
	var err := state.place_decoration(selected_instance, deco_spot, deco_id)
	if err != GameState.OK:
		return say_code(err)
	var spots := state.room_spots(selected_instance)
	for i in spots.size():  # move on to the next empty spot
		if str(spots[i]).is_empty():
			deco_spot = i
			break
	_structure_changed("msg.deco_placed")
	return err


func remove_deco(spot: int) -> void:
	state.remove_decoration(selected_instance, spot)
	deco_spot = spot
	_structure_changed("msg.deco_removed")


func upgrade_ship() -> int:
	var err := state.upgrade_ship()
	if err != GameState.OK:
		return say_code(err)
	var set_name := str(state.current_ship_class().get("palette_set", Palette.DEFAULT_SET))
	if set_name != _palette_set:
		say("msg.palette_later")  # palette swap of the whole screen comes with the shader card
	selected_instance = 0
	selected_cell = Vector2i(-1, -1)
	cam_zoom = 1.0
	cam_pan = Vector2.ZERO
	_structure_changed("msg.ship_upgraded")
	_queue_popup(tr("popup.chapter_title") % state.layout.chapter, [tr("story.chapter%d" % state.layout.chapter)])
	return err


# ---------------------------------------------------------------- side panel

func _rebuild_panel() -> void:
	UiKit.clear(_panel_list)
	_build_buttons.clear()
	_level_up_button = null
	_hull_button = null
	for i in _tab_buttons.size():
		_tab_buttons[i].add_theme_stylebox_override("normal",
			_button_box(Palette.HULL_MID, Palette.SELECT if TABS[i] == panel_tab else Palette.OUTLINE))
	_panel_info.text = ""
	match panel_tab:
		"deco":
			_panel_deco()
		"crew":
			_panel_crew()
		_:
			if selected_instance != 0 and not state.layout.get_module(selected_instance).is_empty():
				_panel_room()
			elif selected_cell.x >= 0 and not state.layout.is_hull(selected_cell.x, selected_cell.y):
				_panel_hull()
			elif selected_cell.x >= 0:
				_panel_build()
			else:
				_panel_ship()
	_refresh_panel()


func _add(node: Control) -> Control:
	_panel_list.add_child(node)
	return node


func _panel_ship() -> void:
	var cls := state.current_ship_class()
	_panel_title.text = "%s (%s)" % [tr(str(cls.get("name_key", ""))), tr("ui.chapter") % state.layout.chapter]
	_panel_info.text = "%s\n%s" % [tr("ui.select_hint"), tr("ui.camera_help")]
	_add(UiKit.label(tr("ui.hull_count") % [state.layout.hull_count(), state.layout.cols * state.layout.rows], Palette.TEXT_DIM))
	var info := state.ship_upgrade_info()
	_add(UiKit.label(tr("ui.ship_upgrade"), Palette.SELECT))
	if info["error"] == GameState.ERR_MAX_CHAPTER or info["next"].is_empty():
		_add(UiKit.wrap_label(tr("ui.err.max_chapter"), Palette.TEXT_DIM))
		return
	var nxt: Dictionary = info["next"]
	_add(UiKit.wrap_label(tr("ui.upgrade_to") % [tr(str(nxt.get("name_key", ""))), int(nxt.get("grid_cols", 0)),
		int(nxt.get("grid_rows", 0))]))
	var flag_ok := state.missions.has_story_flag(info["story_flag"])
	_add(UiKit.wrap_label("[%s] %s" % ["v" if flag_ok else " ", tr("ui.need_boss") % state.layout.chapter],
		Palette.OK if flag_ok else Palette.WARN))
	_add(UiKit.wrap_label("%s %s" % [tr("ui.cost"), UiKit.cost_text(self, info["cost"])]))
	_add(UiKit.button(tr("ui.upgrade"), upgrade_ship, info["error"] != GameState.OK))


func _panel_hull() -> void:
	_panel_title.text = tr("ui.hull_frame")
	_panel_info.text = tr("ui.hull_help")
	_hull_button = UiKit.wide(UiKit.button(tr("ui.build_hull"), build_hull_selected))
	_hull_button.set_meta("hull_build", true)
	_add(_hull_button)
	_add(UiKit.label(tr("ui.hull_count") % [state.layout.hull_count(), state.layout.cols * state.layout.rows], Palette.TEXT_DIM))


func _panel_build() -> void:
	_panel_title.text = tr("ui.build")
	for o in MainScreenModel.build_options(state, selected_cell.x, selected_cell.y):
		var def: Dictionary = state.module_defs.get(o["module_id"], {})
		var second := UiKit.cost_text(self, o["cost"])
		if o["error"] == ShipLayout.ERR_LOCKED:
			second = tr("ui.unlock_chapter") % int(def.get("unlock_chapter", 1))
		var b := UiKit.wide(UiKit.button("%s\n%s" % [tr(o["name_key"]), second], build.bind(o["module_id"]),
			o["error"] != GameState.OK))
		b.set_meta("module_id", o["module_id"])
		b.tooltip_text = "%s\n%s" % [tr("desc." + str(o["module_id"])), tr(MainScreenModel.error_key(o["error"]))]
		_add(b)
		_build_buttons.append(b)


func _panel_room() -> void:
	var p := MainScreenModel.room_panel(state, selected_instance)
	_panel_title.text = "%s Lv%d" % [tr(p["name_key"]), p["level"]]
	_panel_info.text = tr("desc." + str(p["module_id"]))
	var rate := state.room_rate(selected_instance)
	if not rate.is_empty():
		_add(UiKit.label("%s +%s/s" % [tr("res." + str(rate["resource"])), rate["rate"].format_rate()], Palette.OK))
	if not str(p["zone"]).is_empty():
		_add(UiKit.label(tr("zone." + str(p["zone"])), Palette.OK))
	_level_up_button = UiKit.wide(UiKit.button(tr("ui.level_up"), level_up_selected))
	_add(_level_up_button)
	var spots := state.room_spots(selected_instance)
	var placed := 0
	for s in spots:
		if not str(s).is_empty():
			placed += 1
	_add(UiKit.label("%s %d/%d   %s %d/%d" % [tr("ui.slots"), state.layout.room_crew(selected_instance).size(),
		int(p["slots"]), tr("ui.tab.deco"), placed, spots.size()], Palette.TEXT_DIM))
	_add(UiKit.wrap_label(tr("ui.room_help"), Palette.TEXT_DIM))
	_add(HSeparator.new())
	if not p["fixed"]:
		_add(UiKit.wide(UiKit.button(tr("ui.demolish"), demolish_selected)))


func _panel_deco() -> void:
	_panel_title.text = tr("ui.tab.deco")
	if selected_instance == 0 or state.layout.get_module(selected_instance).is_empty():
		_panel_info.text = tr("ui.pick_room_first")
	else:
		var p := MainScreenModel.room_panel(state, selected_instance)
		_panel_title.text = "%s - %s" % [tr(p["name_key"]), tr("ui.tab.deco")]
		var spots := state.room_spots(selected_instance)
		if spots.is_empty():
			_panel_info.text = tr("ui.no_spots")
		deco_spot = clampi(deco_spot, 0, maxi(spots.size() - 1, 0))
		for i in spots.size():
			var h := UiKit.hrow()
			var name := tr("ui.empty")
			if not str(spots[i]).is_empty():
				name = tr(str(state.deco_defs.get(spots[i], {}).get("name_key", spots[i])))
			var sb := UiKit.wide(UiKit.button("%s%d. %s" % [">" if i == deco_spot else " ", i + 1, name],
				select_spot.bind(i)))
			sb.set_meta("spot", i)
			h.add_child(sb)
			if not str(spots[i]).is_empty():
				h.add_child(UiKit.button(tr("ui.remove"), remove_deco.bind(i)))
			_add(h)
		if not spots.is_empty():
			_add(UiKit.label(tr("ui.pick_deco") % (deco_spot + 1), Palette.SELECT))
			var rows := MainScreenModel.deco_choices(state)
			if rows.is_empty():
				_add(UiKit.wrap_label(tr("ui.no_deco"), Palette.TEXT_DIM))
			for d in rows:
				var b := UiKit.wide(UiKit.button("%s x%d +%d" % [tr(d["name_key"]), d["available"], d["points"]],
					place_deco_selected.bind(d["deco_id"])))
				b.add_theme_color_override("font_color", UiKit.style_color(d["style"]))
				b.tooltip_text = "%s %s, %s +%d" % [tr("ui.style"), tr("style." + str(d["style"])), tr("ui.ambience"),
					d["points"]]
				b.set_meta("deco_id", d["deco_id"])
				_add(b)
	_add(HSeparator.new())
	_add(UiKit.wide(UiKit.button(tr("ui.open_shop"), open_page.bind("shop"))))


func _panel_crew() -> void:
	_panel_title.text = tr("ui.tab.crew")
	var room_ok := selected_instance != 0 and not state.layout.get_module(selected_instance).is_empty()
	if room_ok:
		var p := MainScreenModel.room_panel(state, selected_instance)
		_panel_title.text = "%s - %s" % [tr(p["name_key"]), tr("ui.tab.crew")]
		var slots := int(p["slots"])
		if slots <= 0:
			_panel_info.text = tr("ui.no_slots")
		else:
			var working := MainScreenModel.room_crew_rows(state, selected_instance)
			_add(UiKit.label("%s %d/%d" % [tr("ui.slots"), working.size(), slots], Palette.SELECT))
			for c in working:
				var h := UiKit.hrow()
				h.add_child(_crew_icon(c["crew_id"]))
				var l := UiKit.label("%s Lv%d" % [tr(c["name_key"]), c["level"]])
				l.add_theme_color_override("font_color", UiKit.grade_color(c["grade"]))
				l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				l.clip_text = true
				h.add_child(l)
				var out := UiKit.button(tr("ui.remove"), unassign.bind(c["crew_id"]))
				out.set_meta("unassign", c["crew_id"])
				h.add_child(out)
				_add(h)
			_add(UiKit.label(tr("ui.pick_crew"), Palette.SELECT))
			var rows := MainScreenModel.assignable_crew(state, selected_instance)
			if rows.is_empty():
				_add(UiKit.wrap_label(tr("ui.no_crew_to_assign"), Palette.TEXT_DIM))
			for c in rows:
				var text := "%s %s Lv%d %s" % [UiKit.stars(c["grade"]), tr(c["name_key"]), c["level"],
					tr("role." + str(c["role"]))]
				if c["match"]:
					text += "*"
				var b := UiKit.wide(UiKit.button(text, assign_to_selected.bind(c["crew_id"]),
					working.size() >= slots and c["status"] != "room"))
				b.add_theme_color_override("font_color", UiKit.grade_color(c["grade"]))
				b.tooltip_text = "%s / %s%s" % [tr("race." + str(c["race"])), tr("status." + str(c["status"])),
					"\n" + tr("ui.role_match") if c["match"] else ""]
				b.set_meta("crew_id", c["crew_id"])
				var row := UiKit.hrow()
				row.add_child(_crew_icon(c["crew_id"]))
				row.add_child(b)
				_add(row)
			return
	if not room_ok:
		_panel_info.text = tr("ui.pick_room_for_crew")
	_add(UiKit.label(tr("ui.captain"), Palette.SELECT))
	var pick := state.captain_look()
	for slot in GameState.CAPTAIN_SLOTS:
		var cr := UiKit.hrow()
		var cl := UiKit.label(tr("captain." + slot), Palette.TEXT_DIM)
		cl.custom_minimum_size = Vector2(56, 0)
		cr.add_child(cl)
		for i in GameState.CAPTAIN_CHOICES:
			var cb := UiKit.button(tr("captain.%s.%d" % [slot, i]), choose_captain.bind(slot, i))
			cb.set_meta("captain", "%s:%d" % [slot, i])
			if int(pick[slot]) == i:
				cb.add_theme_color_override("font_color", UiKit.c(Palette.SELECT))
			cr.add_child(cb)
		_add(cr)
	_add(HSeparator.new())
	_add(UiKit.label(tr("ui.crew_count") % state.crew_roster.size(), Palette.SELECT))
	for c in MainScreenModel.crew_rows(state):
		var l := UiKit.label("%s %s Lv%d %s" % [UiKit.stars(c["grade"]), tr(c["name_key"]), c["level"],
			tr("status." + str(c["status"]))])
		l.add_theme_color_override("font_color", UiKit.grade_color(c["grade"]))
		l.clip_text = true
		l.tooltip_text = "%s / %s / %d/%d exp" % [tr("race." + str(c["race"])), tr("role." + str(c["role"])), c["exp"],
			c["exp_next"]]
		l.mouse_filter = Control.MOUSE_FILTER_PASS
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var row := UiKit.hrow()
		row.add_child(_crew_icon(c["crew_id"]))
		row.add_child(l)
		var ib := UiKit.button(tr("ui.crew_info"), show_crew_info.bind(c["crew_id"]))
		ib.set_meta("crew_info", c["crew_id"])
		row.add_child(ib)
		_add(row)


func choose_captain(slot: String, index: int) -> int:
	var err := state.set_captain_look(slot, index)
	if err != GameState.OK:
		return say_code(err)
	_rebuild_grid()
	_rebuild_panel()
	say("msg.captain_look")
	return GameState.OK


# Story card of one crew (character_design.md 3-2, 3-4): race, grade, role, background and look.
func show_crew_info(crew_id: String) -> void:
	var def: Dictionary = state.crew_defs.get(crew_id, {})
	var lines: Array = ["%s %s / %s / %s" % [UiKit.stars(int(def.get("grade", 1))), tr("race." + str(def.get("race", ""))),
		tr("role." + str(def.get("role", ""))), "Lv%d" % state.crew_roster.level(crew_id)]]
	var key := "bio." + crew_id
	if tr(key) != key:
		lines.append(tr(key))
		lines.append(tr("look." + crew_id))
	else:
		lines.append(tr("bio.default.%s" % str(def.get("race", "human"))))
	_queue_popup(tr(str(def.get("name_key", crew_id))), lines)


func _crew_icon(crew_id: String) -> CrewSprite:
	return CrewSprite.portrait(state.crew_defs.get(crew_id, {}), PORTRAIT)


# Text and enabled flags only (no node changes), safe every REFRESH_SEC.
func _refresh_panel() -> void:
	if panel_tab != "room":
		return
	if _hull_button != null and selected_cell.x >= 0:
		var h := MainScreenModel.hull_info(state, selected_cell.x, selected_cell.y)
		_hull_button.text = "%s (%s)" % [tr("ui.build_hull"), UiKit.cost_text(self, h["cost"])]
		_hull_button.disabled = h["error"] != GameState.OK
		_hull_button.tooltip_text = tr(MainScreenModel.error_key(h["error"]))
		return
	if selected_instance != 0 and _level_up_button != null:
		var p := MainScreenModel.room_panel(state, selected_instance)
		if p.is_empty():
			clear_selection()
			return
		_level_up_button.text = "%s (%s)" % [tr("ui.level_up"), UiKit.cost_text(self, p["level_up_cost"])]
		if p["error"] == GameState.ERR_FIXED_ROOM or p["error"] == GameState.ERR_MAX_LEVEL:
			_level_up_button.text = tr(MainScreenModel.error_key(p["error"]))
		_level_up_button.disabled = p["error"] != GameState.OK
	elif selected_cell.x >= 0:
		var by_id := {}
		for o in MainScreenModel.build_options(state, selected_cell.x, selected_cell.y):
			by_id[o["module_id"]] = o
		for b in _build_buttons:
			var o: Dictionary = by_id.get(b.get_meta("module_id"), {})
			b.disabled = o.is_empty() or o["error"] != GameState.OK


# ---------------------------------------------------------------- mission page

func _mission_sig() -> String:
	var parts: PackedStringArray = [str(state.missions.queue), str(state.next_mission_in(now()) > 0)]
	for r in MainScreenModel.active_rows(state, now()):
		parts.append("%s:%s" % [r["mission_id"], r["ready"]])
	return "|".join(parts)


func _rebuild_mission_page() -> void:
	var list: VBoxContainer = _page_lists["mission"]
	_mission_signature = _mission_sig()
	_time_labels.clear()
	UiKit.clear(list)
	var t := now()
	list.add_child(UiKit.label(tr("ui.active_missions"), Palette.SELECT))
	var active := MainScreenModel.active_rows(state, t)
	if active.is_empty():
		list.add_child(UiKit.label(tr("ui.none"), Palette.TEXT_DIM))
	for a in active:
		var h := UiKit.hrow()
		var l := UiKit.label(tr(a["name_key"]))
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.clip_text = true
		var names: PackedStringArray = []
		for crew_id in a["crew"]:
			names.append(tr(str(state.crew_defs.get(crew_id, {}).get("name_key", crew_id))))
		l.tooltip_text = ", ".join(names)
		l.mouse_filter = Control.MOUSE_FILTER_PASS
		h.add_child(l)
		if a["ready"]:
			var cb := UiKit.button(tr("ui.claim"), claim.bind(a["index"]))
			cb.set_meta("claim", a["index"])
			h.add_child(cb)
		else:
			var tl := UiKit.label(MainScreenModel.format_duration(a["left_sec"]), Palette.TEXT_DIM)
			_time_labels[a["index"]] = tl
			h.add_child(tl)
		list.add_child(h)
	list.add_child(HSeparator.new())
	list.add_child(UiKit.label(tr("ui.mission_board") % [state.missions.queue.size(), MissionRules.QUEUE_MAX],
		Palette.SELECT))
	var queue := MainScreenModel.queue_rows(state)
	if queue.is_empty():
		list.add_child(UiKit.label(tr("ui.no_mission"), Palette.TEXT_DIM))
	for q in queue:
		var text := "%s [%s] %d  %s" % [tr(q["name_key"]), tr("mtype." + str(q["type"])), int(q["difficulty"]),
			MainScreenModel.format_duration(q["duration_sec"])]
		var b := UiKit.wide(UiKit.button(text, select_mission.bind(q["index"])))
		b.toggle_mode = true
		b.button_pressed = q["index"] == selected_queue
		b.set_meta("queue_index", q["index"])
		list.add_child(b)
	if state.next_mission_in(t) > 0:
		var wl := UiKit.label(tr("ui.next_mission_in") % MainScreenModel.format_duration(state.next_mission_in(t)),
			Palette.TEXT_DIM)
		_time_labels[-1] = wl
		list.add_child(wl)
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
	_rebuild_mission_page()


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
		_party_list.add_child(UiKit.wrap_label(tr("ui.pick_mission"), Palette.TEXT_DIM))
		return
	var q: Dictionary = MainScreenModel.queue_rows(state)[selected_queue]
	_party_list.add_child(UiKit.wrap_label(tr("desc." + str(q["mission_id"])), Palette.TEXT_DIM))
	_party_list.add_child(UiKit.wrap_label("%s %s" % [tr("ui.reward"), UiKit.reward_text(self, q["rewards"])]))
	_party_list.add_child(UiKit.wrap_label(tr("ui.good_role") % tr("role." + str(MissionRules.ROLE_FOR_TYPE.get(q["type"],
		""))), Palette.TEXT_DIM))
	var pv := state.mission_preview(selected_queue, party)
	_party_list.add_child(UiKit.label(tr("ui.power") % [int(pv["power"]), int(pv["difficulty"])]))
	_party_list.add_child(UiKit.label(tr("ui.chance") % int(round(float(pv["chance"]) * 100.0)),
		Palette.OK if float(pv["chance"]) >= 0.7 else Palette.GLOW))
	var go := UiKit.wide(UiKit.button(tr("ui.dispatch") + " (%d/%d)" % [party.size(), MissionRules.PARTY_MAX],
		dispatch_selected, party.is_empty()))
	go.set_meta("dispatch", true)
	_party_list.add_child(go)
	for c in MainScreenModel.party_candidates(state):
		var picked := party.has(c["crew_id"])
		var text := "%s%s %s Lv%d" % ["[v]" if picked else "[ ]", UiKit.stars(c["grade"]), tr(c["name_key"]), c["level"]]
		var b := UiKit.wide(UiKit.button(text, toggle_party.bind(c["crew_id"])))
		b.add_theme_color_override("font_color", UiKit.grade_color(c["grade"]))
		b.tooltip_text = "%s / %s" % [tr("role." + str(c["role"])), tr("status." + str(c["status"]))]
		b.set_meta("crew_id", c["crew_id"])
		_party_list.add_child(b)
	_party_list.add_child(UiKit.wrap_label(tr("ui.dispatch_help"), Palette.TEXT_DIM))


func dispatch_selected() -> int:
	var r := state.dispatch(selected_queue, party, now(), rng)
	if r["error"] != GameState.OK:
		return say_code(int(r["error"]))
	selected_queue = -1
	party.clear()
	say("msg.dispatched")
	_rebuild_mission_page()
	return GameState.OK


func claim(index: int) -> int:
	var r := state.claim_mission(index, now())
	if r["error"] != GameState.OK:
		return say_code(int(r["error"]))
	if r["battle"]:
		_play_battle(r)
	else:
		_queue_result_popup(r)
	_rebuild_mission_page()
	refresh()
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
	_battle.play(result, state, _font(FONT_TITLE))


func _on_battle_finished(result: Dictionary) -> void:
	if _battle != null:
		_battle.queue_free()
		_battle = null
	_queue_result_popup(result)


func _queue_result_popup(r: Dictionary) -> void:
	var def: Dictionary = state.mission_defs.get(r["mission_id"], {})
	var lines: Array = [tr("outcome." + str(r["outcome"]))]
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


# ---------------------------------------------------------------- summon page

func _rebuild_summon_page() -> void:
	var list: VBoxContainer = _page_lists["summon"]
	UiKit.clear(list)
	var info := MainScreenModel.summon_info(state)
	list.add_child(UiKit.wrap_label(tr("ui.summon_help"), Palette.TEXT_DIM))
	for kind in [Summon.NORMAL, Summon.ADVANCED]:
		var cost: Dictionary = info[kind]["cost"]
		var cost_parts: PackedStringArray = []
		for cur in cost:
			cost_parts.append("%s %d" % [tr("res." + str(cur)), int(cost[cur])])
		var b := UiKit.button("%s (%s)" % [tr("summon." + kind), ", ".join(cost_parts)], do_summon.bind(kind),
			not info[kind]["can"])
		b.set_meta("kind", kind)
		var h := UiKit.hrow()
		b.custom_minimum_size = Vector2(340, 0)
		h.add_child(b)
		var rates: PackedStringArray = []
		var table: Array = Summon.RATES[kind]
		for g in table.size():
			if float(table[g]) > 0.0:
				rates.append("%d:%s%%" % [g + 1, str(snappedf(float(table[g]) * 100.0, 0.1))])
		var rl := UiKit.label(" ".join(rates), Palette.TEXT_DIM)
		rl.clip_text = true
		rl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(rl)
		list.add_child(h)
	list.add_child(UiKit.label(tr("ui.pity") % [info["pity_hero_left"], info["pity_legend_left"]], Palette.TEXT_DIM))
	list.add_child(HSeparator.new())
	if not last_summon.is_empty():
		var def: Dictionary = state.crew_defs.get(last_summon["crew_id"], {})
		list.add_child(UiKit.label(tr("ui.signal_received"), Palette.GLOW))
		list.add_child(CrewSprite.portrait(def, PORTRAIT * 3))
		var name_l := UiKit.label("%s %s  (%s / %s)" % [UiKit.stars(last_summon["grade"]),
			tr(str(def.get("name_key", last_summon["crew_id"]))), tr("race." + str(def.get("race", ""))),
			tr("role." + str(def.get("role", "")))])
		name_l.add_theme_color_override("font_color", UiKit.grade_color(last_summon["grade"]))
		list.add_child(name_l)
		list.add_child(UiKit.wrap_label(tr("racedesc." + str(def.get("race", ""))), Palette.TEXT_DIM))
		if last_summon["duplicate"]:
			list.add_child(UiKit.label(tr("ui.duplicate") % last_summon["shards"], Palette.TEXT_DIM))


func do_summon(kind: String) -> int:
	var r := state.summon(kind, rng)
	if r["error"] != GameState.OK:
		return say_code(int(r["error"]))
	last_summon = r
	say("msg.summoned")
	_rebuild_summon_page()
	refresh()
	return GameState.OK


# ---------------------------------------------------------------- voyage page (design.md 3-6)

func _rebuild_voyage_page() -> void:
	var list: VBoxContainer = _page_lists["voyage"]
	UiKit.clear(list)
	list.add_child(UiKit.wrap_label(tr("ui.voyage_help"), Palette.TEXT_DIM))
	var current := state.voyage_role()
	for role in VoyageRules.ROLES:
		var h := UiKit.hrow()
		var b := UiKit.button("%s %s" % [tr("voyage.role." + role), tr("ui.current") if role == current else ""],
			choose_voyage_role.bind(role))
		b.custom_minimum_size = Vector2(300, 0)
		b.set_meta("voyage_role", role)
		if role == current:
			b.add_theme_color_override("font_color", UiKit.c(Palette.SELECT))
		h.add_child(b)
		h.add_child(UiKit.wrap_label(tr("voyage.desc." + role), Palette.TEXT_DIM))
		list.add_child(h)
	list.add_child(HSeparator.new())
	var ctx := state.voyage_context()
	list.add_child(UiKit.label(tr("ui.voyage_stats") % [int(ctx["cargo"]), int(ctx["power"]), int(ctx["notoriety"])]))
	var chance := MissionRules.success_chance(float(ctx["power"]), VoyageRules.raid_threat(int(ctx["chapter"])))
	list.add_child(UiKit.label("%s   %s" % [tr("ui.voyage_chance") % int(round(chance * 100.0)),
		tr("ui.voyage_price") % str(snappedf(VoyageRules.price_factor(ctx), 0.01))], Palette.TEXT_DIM))
	var eb := UiKit.button(tr("ui.encounter_on") if state.show_encounters() else tr("ui.encounter_off"), toggle_encounters)
	eb.set_meta("encounter_toggle", true)
	list.add_child(eb)
	_voyage_timer = UiKit.label(tr("ui.voyage_next") % MainScreenModel.format_duration(state.next_voyage_in(now())),
		Palette.GLOW)
	list.add_child(_voyage_timer)
	list.add_child(HSeparator.new())
	list.add_child(UiKit.label(tr("ui.voyage_log"), Palette.SELECT))
	if state.voyage_log.is_empty():
		list.add_child(UiKit.label(tr("ui.voyage_none"), Palette.TEXT_DIM))
	for r in state.voyage_log:
		list.add_child(UiKit.label(_voyage_line(r), Palette.OK if r["outcome"] in ["great", "success"] else Palette.WARN))


func _voyage_line(r: Dictionary) -> String:
	var parts: PackedStringArray = []
	for id in r["gain"]:
		if float(r["gain"][id]) >= 1.0:
			parts.append("%s +%d" % [tr("res." + str(id)), int(r["gain"][id])])
	for id in r["spend"]:
		parts.append("%s -%d" % [tr("res." + str(id)), int(r["spend"][id])])
	for id in r.get("items", {}):
		parts.append("%s +%d" % [_item_name(str(id)), int(r["items"][id])])
	return "%s: %s  %s" % [tr("voyage.role." + str(r["role"])), tr("voyage.out.%s.%s" % [r["role"], r["outcome"]]),
		", ".join(parts)]


func choose_voyage_role(role: String) -> int:
	var err := state.set_voyage_role(role)
	if err != GameState.OK:
		return say_code(err)
	say("msg.role_set")
	_rebuild_voyage_page()
	return GameState.OK


# ---------------------------------------------------------------- shipyard page (design.md 3-5)

func _rebuild_shipyard_page() -> void:
	var list: VBoxContainer = _page_lists["shipyard"]
	UiKit.clear(list)
	var cur := state.current_ship_class()
	list.add_child(UiKit.label(tr("ui.owned_ship") % [tr(str(cur.get("name_key", ""))), state.ship_tier()], Palette.SELECT))
	list.add_child(UiKit.wrap_label(tr("ui.shipyard_help"), Palette.TEXT_DIM))
	for row in state.shipyard_rows():
		var c: Dictionary = row["class"]
		var start: Dictionary = c.get("start_hull", {})
		var h := UiKit.hrow()
		var name_l := UiKit.label("%d. %s" % [GameState.class_tier(c), tr(str(c.get("name_key", "")))])
		name_l.custom_minimum_size = Vector2(260, 0)
		h.add_child(name_l)
		var spec := UiKit.label(tr("ui.ship_spec") % [int(c["grid_cols"]), int(c["grid_rows"]), int(start.get("cols", 0)),
			int(start.get("rows", 0))], Palette.TEXT_DIM)
		spec.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(spec)
		var b := UiKit.button("%s %s" % [tr("ui.buy_ship"), UiKit.cost_text(self, row["price"])],
			buy_ship.bind(GameState.class_tier(c)), row["error"] != GameState.OK)
		b.custom_minimum_size = Vector2(280, 0)
		b.tooltip_text = tr(MainScreenModel.error_key(row["error"]))
		b.set_meta("ship_tier", GameState.class_tier(c))
		h.add_child(b)
		list.add_child(h)


func buy_ship(tier: int) -> int:
	var err := state.buy_ship(tier)
	if err != GameState.OK:
		_rebuild_shipyard_page()
		return say_code(err)
	cam_zoom = 1.0
	cam_pan = Vector2.ZERO
	_rebuild_shipyard_page()
	_structure_changed("msg.ship_bought")
	return GameState.OK


# ---------------------------------------------------------------- storage page (design.md 3-7)

func _mixed_cost_text(cost: Dictionary) -> String:
	var parts: PackedStringArray = []
	for id in cost:
		var key := ("item." + str(id).trim_prefix("item_").replace("_", ".")) if str(id).begins_with("item_") \
			else "res." + str(id)
		parts.append("%s %d" % [tr(key), int(cost[id])])
	return " / ".join(parts)


func _item_name(id: String) -> String:
	var def: Dictionary = state.item_defs.get(id, state.part_defs.get(id, {}))
	return tr(str(def.get("name_key", id)))


func _gear_effect(def: Dictionary) -> String:
	if float(def.get("power", 0.0)) > 0.0:
		return tr("ui.gear_power") % int(round(float(def["power"]) * 100.0))
	return tr("ui.gear_work") % int(round(float(def.get("work", 0.0)) * 100.0))


func _rebuild_storage_page() -> void:
	var list: VBoxContainer = _page_lists["storage"]
	UiKit.clear(list)
	list.add_child(UiKit.wrap_label(tr("ui.storage_help"), Palette.TEXT_DIM))
	var mats: PackedStringArray = []
	for id in state.item_defs:
		if str(state.item_defs[id].get("kind", "")) == "material":
			mats.append("%s %d" % [_item_name(id), state.outfit.owned(id)])
	list.add_child(UiKit.label(tr("ui.materials") % "  ".join(mats), Palette.SELECT))
	var ws := state.workshop_level()
	list.add_child(UiKit.label(tr("ui.workshop_level") % ws if ws > 0 else tr("ui.no_workshop"),
		Palette.GLOW if ws > 0 else Palette.WARN))
	for id in state.item_defs:
		var def: Dictionary = state.item_defs[id]
		if str(def.get("kind", "")) != "equipment":
			continue
		var h := UiKit.hrow()
		var name_l := UiKit.label("%s %s [%s]" % [UiKit.stars(int(def["grade"])), _item_name(id), tr("slot." + str(def["slot"]))])
		name_l.add_theme_color_override("font_color", UiKit.grade_color(int(def["grade"])))
		name_l.custom_minimum_size = Vector2(330, 0)
		h.add_child(name_l)
		var info := UiKit.label("%s  %s %d" % [_gear_effect(def), tr("ui.owned"), state.outfit.owned(id)], Palette.TEXT_DIM)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(info)
		var need := int(def["craft"]["workshop_level"])
		var b := UiKit.button("%s %s" % [tr("ui.craft"), _mixed_cost_text(state.craft_cost(id))], craft_item.bind(id),
			ws < need)
		b.tooltip_text = tr("ui.need_workshop") % need
		b.custom_minimum_size = Vector2(420, 0)
		b.set_meta("craft_item", id)
		h.add_child(b)
		list.add_child(h)
	list.add_child(HSeparator.new())
	list.add_child(UiKit.label(tr("ui.equip_title"), Palette.SELECT))
	var ids: Array = state.crew_roster.ids()
	if equip_crew.is_empty() or not state.crew_roster.has(equip_crew):
		equip_crew = ids[0] if not ids.is_empty() else ""
	var crew_row := UiKit.hrow()
	for crew_id in ids:
		var cb := UiKit.button(tr(str(state.crew_defs.get(crew_id, {}).get("name_key", crew_id))), pick_equip_crew.bind(crew_id))
		cb.set_meta("equip_crew", crew_id)
		if crew_id == equip_crew:
			cb.add_theme_color_override("font_color", UiKit.c(Palette.SELECT))
		crew_row.add_child(cb)
	list.add_child(crew_row)
	if equip_crew.is_empty():
		return
	var worn := state.outfit.equipped(equip_crew)
	for slot in OutfitRules.SLOTS:
		var h := UiKit.hrow()
		var cur := str(worn.get(slot, ""))
		var l := UiKit.label("%s: %s" % [tr("slot." + slot), _item_name(cur) if cur != "" else tr("ui.empty_slot")])
		l.custom_minimum_size = Vector2(330, 0)
		h.add_child(l)
		if cur != "":
			var ub := UiKit.button(tr("ui.unequip"), unequip_slot.bind(slot))
			ub.set_meta("unequip_slot", slot)
			h.add_child(ub)
		for id in state.item_defs:
			var def: Dictionary = state.item_defs[id]
			if str(def.get("slot", "")) == slot and id != cur and state.outfit.available(id) > 0:
				var eb := UiKit.button("%s %s" % [tr("ui.equip"), _item_name(id)], equip_slot.bind(slot, id))
				eb.set_meta("equip_item", id)
				h.add_child(eb)
		list.add_child(h)


func craft_item(item_id: String) -> int:
	var err := state.craft(item_id)
	_rebuild_storage_page()
	if err != GameState.OK:
		return say_code(err)
	say("msg.crafted")
	return GameState.OK


func pick_equip_crew(crew_id: String) -> void:
	equip_crew = crew_id
	_rebuild_storage_page()


func equip_slot(slot: String, item_id: String) -> int:
	var err := state.equip_item(equip_crew, slot, item_id)
	_rebuild_storage_page()
	if err != GameState.OK:
		return say_code(err)
	_structure_changed("msg.equipped")
	return GameState.OK


func unequip_slot(slot: String) -> int:
	state.unequip_item(equip_crew, slot)
	_rebuild_storage_page()
	_structure_changed("msg.unequipped")
	return GameState.OK


# ---------------------------------------------------------------- exterior page (design.md 3-7)

# Cutaway (rooms) <-> closed hull (exterior) on the ship view.
func toggle_exterior_view() -> void:
	set_exterior_view(not _ship_view.exterior)


func set_exterior_view(on: bool) -> void:
	_ship_view.exterior = on
	_view_button.text = tr("ui.view.cutaway") if on else tr("ui.view.exterior")
	_ship_view.queue_redraw()
	_rebuild_grid()


func _rebuild_exterior_page() -> void:
	var list: VBoxContainer = _page_lists["exterior"]
	UiKit.clear(list)
	var preview := ExteriorPreview.new()
	preview.state = state
	preview.custom_minimum_size = Vector2(0, 190)
	list.add_child(preview)
	list.add_child(UiKit.wrap_label(tr("ui.exterior_help"), Palette.TEXT_DIM))
	var sh := UiKit.hrow()
	var sl := UiKit.label(tr("ui.ship_style"), Palette.SELECT)
	sl.custom_minimum_size = Vector2(120, 0)
	sh.add_child(sl)
	var styles := state.available_styles()
	for st in ShipShape.STYLES:
		var sb := UiKit.button(tr("ship_style." + st), choose_style.bind(st), not styles.has(st))
		sb.set_meta("style", st)
		if not styles.has(st):
			sb.tooltip_text = tr("ship_style.%s.hint" % st)
		if state.outfit.style == st:
			sb.add_theme_color_override("font_color", UiKit.c(Palette.SELECT))
		sh.add_child(sb)
	list.add_child(sh)
	var nh := UiKit.hrow()
	var nl := UiKit.label(tr("ui.ship_name"), Palette.SELECT)
	nl.custom_minimum_size = Vector2(120, 0)
	nh.add_child(nl)
	_name_edit = LineEdit.new()
	_name_edit.max_length = OutfitRules.NAME_MAX
	_name_edit.placeholder_text = tr("ship.default_name")
	_name_edit.text = state.outfit.ship_name
	_name_edit.custom_minimum_size = Vector2(320, 0)
	_name_edit.text_submitted.connect(func(tx: String) -> void: rename_ship(tx))
	nh.add_child(_name_edit)
	nh.add_child(UiKit.button(tr("ui.rename"), func() -> void: rename_ship(_name_edit.text)))
	var wear := state.wear_state()
	nh.add_child(UiKit.label("  %s: %s" % [tr("ui.wear"), tr("wear." + wear)], Palette.TEXT_DIM))
	var rb := UiKit.button("%s (%s %d)" % [tr("ui.repaint"), tr("res.credit"), int(OutfitRules.REPAINT_COST)], repaint_ship,
		wear == "new")
	rb.set_meta("repaint", true)
	nh.add_child(rb)
	list.add_child(nh)
	for ch in OutfitRules.PAINT_CHANNELS:
		var h := UiKit.hrow()
		var l := UiKit.label(tr("paint." + ch), Palette.SELECT)
		l.custom_minimum_size = Vector2(120, 0)
		h.add_child(l)
		for i in int(OutfitRules.PAINT_COUNT[ch]):
			var text := tr("paint.%s.%d" % [ch, i])
			if not state.outfit.is_unlocked(ch, i):
				text += " (%s %d)" % [tr("res.credit"), int(OutfitRules.paint_cost(ch))]
			var b := UiKit.button(text, choose_paint.bind(ch, i))
			b.set_meta("paint", "%s:%d" % [ch, i])
			if int(state.outfit.paint[ch]) == i:
				b.add_theme_color_override("font_color", UiKit.c(Palette.SELECT))
			h.add_child(b)
		list.add_child(h)
	list.add_child(HSeparator.new())
	list.add_child(UiKit.label(tr("ui.part_slots") % [state.outfit.parts.size(), state.part_slot_count()], Palette.SELECT))
	var mounted := UiKit.hrow()
	for i in state.outfit.parts.size():
		var b := UiKit.button("%s %s" % [_item_name(state.outfit.parts[i]), tr("ui.unmount")], unmount_part.bind(i))
		b.set_meta("part_slot", i)
		mounted.add_child(b)
		var mount := str(state.part_defs.get(state.outfit.parts[i], {}).get("mount", ""))
		var spots := state.hardpoints(mount)
		if spots.size() > 1:
			var cur := int(state.outfit.part_spots[i]) if i < state.outfit.part_spots.size() else -1
			var nb := UiKit.button(tr("ui.part_spot") % [str(cur + 1) if cur >= 0 else tr("ui.auto"), spots.size()],
				move_part.bind(i, (cur + 1) % spots.size()))
			nb.set_meta("part_spot", i)
			mounted.add_child(nb)
	if state.outfit.parts.is_empty():
		mounted.add_child(UiKit.label(tr("ui.no_parts"), Palette.TEXT_DIM))
	list.add_child(mounted)
	for id in state.part_defs:
		var def: Dictionary = state.part_defs[id]
		var h := UiKit.hrow()
		var name_l := UiKit.label("%s [%s]" % [_item_name(id), tr("mount." + str(def["mount"]))])
		name_l.custom_minimum_size = Vector2(260, 0)
		h.add_child(name_l)
		var v := float(def["value"])
		var info := UiKit.label("%s  %s %d" % [tr("part.fx." + str(def["effect"])) % (int(v) if v >= 1.0 else int(round(v * 100.0))),
			tr("ui.owned"), state.outfit.available(id)], Palette.TEXT_DIM)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(info)
		var bb := UiKit.button("%s %s" % [tr("ui.buy"), _mixed_cost_text(state.part_cost(id))], buy_part.bind(id))
		bb.set_meta("part_buy", id)
		bb.custom_minimum_size = Vector2(380, 0)
		h.add_child(bb)
		var mb := UiKit.button(tr("ui.mount"), mount_part.bind(id), state.outfit.available(id) < 1)
		mb.set_meta("part_mount", id)
		h.add_child(mb)
		list.add_child(h)


func choose_style(style: String) -> int:
	var err := state.set_ship_style(style)
	_rebuild_exterior_page()
	_ship_view.queue_redraw()
	if err != GameState.OK:
		return say_code(err)
	say("msg.style_set")
	return GameState.OK


func rename_ship(text: String) -> int:
	var err := state.set_ship_name(text)
	_rebuild_exterior_page()
	if err != GameState.OK:
		return say_code(err)
	say("msg.ship_named")
	return GameState.OK


func repaint_ship() -> int:
	var err := state.repaint()
	_rebuild_exterior_page()
	_ship_view.queue_redraw()
	if err != GameState.OK:
		return say_code(err)
	say("msg.repainted")
	return GameState.OK


func move_part(index: int, spot: int) -> int:
	var err := state.set_part_spot(index, spot)
	_rebuild_exterior_page()
	_ship_view.queue_redraw()
	if err != GameState.OK:
		return say_code(err)
	say("msg.part_moved")
	return GameState.OK


func choose_paint(channel: String, index: int) -> int:
	var err := state.set_paint(channel, index)
	_rebuild_exterior_page()
	if err != GameState.OK:
		return say_code(err)
	say("msg.paint_set")
	return GameState.OK


func buy_part(part_id: String) -> int:
	var err := state.buy_part(part_id)
	_rebuild_exterior_page()
	if err != GameState.OK:
		return say_code(err)
	say("msg.part_bought")
	return GameState.OK


func mount_part(part_id: String) -> int:
	var err := state.mount_part(part_id)
	_rebuild_exterior_page()
	if err != GameState.OK:
		return say_code(err)
	say("msg.part_mounted")
	return GameState.OK


func unmount_part(index: int) -> int:
	var err := state.unmount_part(index)
	_rebuild_exterior_page()
	if err != GameState.OK:
		return say_code(err)
	say("msg.part_unmounted")
	return GameState.OK


# ---------------------------------------------------------------- shop page

func _rebuild_shop_page() -> void:
	var list: VBoxContainer = _page_lists["shop"]
	UiKit.clear(list)
	list.add_child(UiKit.wrap_label(tr("ui.shop_help"), Palette.TEXT_DIM))
	for d in MainScreenModel.shop_rows(state):
		var h := UiKit.hrow()
		var name_l := UiKit.label("%s %s" % [UiKit.stars(d["grade"]), tr(d["name_key"])])
		name_l.add_theme_color_override("font_color", UiKit.grade_color(d["grade"]))
		name_l.custom_minimum_size = Vector2(300, 0)
		name_l.clip_text = true
		h.add_child(name_l)
		var info := UiKit.label("%s +%d  %s %d/%d" % [tr("style." + str(d["style"])), d["points"], tr("ui.owned"),
			maxi(d["available"], 0), d["owned"]])
		info.add_theme_color_override("font_color", UiKit.style_color(d["style"]))
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.clip_text = true
		h.add_child(info)
		if d["source"] == "shop":
			var b := UiKit.button("%s %s" % [tr("ui.buy"), UiKit.cost_text(self, d["price"])], buy.bind(d["deco_id"]),
				d["error"] != GameState.OK)
			b.custom_minimum_size = Vector2(192, 0)
			b.set_meta("deco_id", d["deco_id"])
			h.add_child(b)
		else:
			var src := UiKit.label(tr("source." + str(d["source"])), Palette.TEXT_DIM)
			src.custom_minimum_size = Vector2(192, 0)
			h.add_child(src)
		list.add_child(h)


func buy(deco_id: String) -> int:
	var err := state.buy_decoration(deco_id)
	_rebuild_shop_page()
	refresh()
	if err != GameState.OK:
		return say_code(err)
	say("msg.bought")
	return err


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
	for ch in _overlay.get_children():
		if ch.has_meta("popup"):
			_overlay.remove_child(ch)
			ch.queue_free()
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
	var panel := UiKit.panel(Palette.BG_DEEP)
	panel.position = Vector2(VIEW_W / 2 - 280, 100)
	panel.custom_minimum_size = Vector2(560, 0)
	panel.size = Vector2(560, 0)
	shade.add_child(panel)
	var box := UiKit.vlist()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	var title := UiKit.label(p["title"], Palette.SELECT)
	title.add_theme_font_override("font", _font(FONT_TITLE))
	title.add_theme_font_size_override("font_size", FONT_TITLE_SIZE)
	box.add_child(title)
	for line in p["lines"]:
		box.add_child(UiKit.wrap_label(str(line)))
	box.add_child(UiKit.button(tr("ui.confirm"), close_popup))


# ---------------------------------------------------------------- test hooks

func get_resource_text() -> String:
	return _resource_label.text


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


func get_tab_buttons() -> Array:
	return _tab_buttons


func get_menu_buttons() -> Array:
	return _menu_buttons


func get_status_rect() -> Rect2:
	return Rect2(_status_label.position - Vector2(6, 0), _status_label.size + Vector2(6, 0))


# Buttons in the side panel ("panel") or in a page.
func buttons_in(area: String) -> Array:
	var result: Array = []
	_collect_buttons(_panel_list if area == "panel" else _pages[area], result)
	return result


func _collect_buttons(node: Node, out: Array) -> void:
	for ch in node.get_children():
		if ch.is_queued_for_deletion():
			continue
		if ch is Button:
			out.append(ch)
		_collect_buttons(ch, out)


# ---------------------------------------------------------------- voyage encounter scene (ship_design.md 10-4)

# Short strip over the bottom of the ship view: our ship meets the faction ships of the last voyage. Show only.
func show_encounter(result: Dictionary) -> void:
	_close_encounter()
	if not state.show_encounters() or state.npc_defs.is_empty():
		return
	var ids := NpcShips.for_voyage(result, int(state.progress.get("notoriety", 0)), rng)
	var defs: Array = []
	for id in ids:
		if state.npc_defs.has(id):
			defs.append(state.npc_defs[id])
	if defs.is_empty():
		return
	_encounter_ships = ids
	_encounter = NpcShipView.new()
	_encounter.position = SHIP_VIEW.position + Vector2(8, SHIP_VIEW.size.y - 168)
	_encounter.size = Vector2(SHIP_VIEW.size.x - 16, 160)
	_encounter.setup_encounter(state, defs, tr(NpcShips.caption_key(result, ids)))
	_encounter.set_meta("encounter", true)
	_overlay.add_child(_encounter)
	_encounter_left = NpcShips.SCENE_SEC


func advance_encounter(dt: float) -> void:
	if _encounter == null:
		return
	_encounter_left -= dt
	if _encounter_left <= 0.0:
		_close_encounter()


func _close_encounter() -> void:
	if _encounter != null:
		_overlay.remove_child(_encounter)
		_encounter.queue_free()
		_encounter = null
	_encounter_ships = []


func is_encounter_showing() -> bool:
	return _encounter != null


func encounter_ships() -> Array:
	return _encounter_ships


func toggle_encounters() -> void:
	state.set_show_encounters(not state.show_encounters())
	if not state.show_encounters():
		_close_encounter()
	_rebuild_voyage_page()
