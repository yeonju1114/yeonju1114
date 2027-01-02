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
const SHIP_VIEW := Rect2(0, 32, 928, 598)
const SIDE_PANEL := Rect2(928, 32, 352, 598)
const DIALOGUE := Rect2(0, 630, 928, 32)
const COIN_STRIP := Rect2(928, 630, 352, 32)
const BOTTOM_MENU := Rect2(0, 662, 1280, 58)   # tab bar with icons and count tags (art_design.md 9-1)
const PAGE_RECT := Rect2(0, 32, 1280, 598)
const MENU_W := 160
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
const MENU_KEYS := ["ui.menu.crew", "ui.menu.galaxy", "ui.menu.summon", "ui.menu.voyage", "ui.menu.shipyard",
	"ui.menu.storage", "ui.menu.exterior", "ui.menu.warp"]
const MENU_PAGES := ["crew", "mission", "summon", "voyage", "shipyard", "storage", "exterior", "warp"]
const MENU_ICONS := ["crew", "mission", "summon", "voyage", "shipyard", "storage", "exterior", "warp"]
const PAGES := ["crew", "mission", "summon", "shop", "voyage", "shipyard", "storage", "exterior", "gear", "warp", "medals"]
const PAGE_TITLE_KEYS := {"crew": "ui.page.crew", "mission": "ui.page.galaxy", "summon": "ui.page.summon",
	"shop": "ui.page.shop", "voyage": "ui.page.voyage", "shipyard": "ui.page.shipyard", "storage": "ui.page.storage",
	"exterior": "ui.page.exterior", "gear": "ui.page.gear", "warp": "ui.page.warp", "medals": "ui.page.medals"}
const TEN_PULL := 10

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
var _summon_card_nodes: Array = []  # CardView in flip order
const KIND_KEYS := {"artillery": "ui.kind.artillery", "guard": "ui.kind.guard", "assault": "ui.kind.assault"}
const ROW_KEYS := {"front": "ui.row.front", "back": "ui.row.back"}
const NODE_KEYS := {"ore": "ui.node.ore", "gas": "ui.node.gas", "debris": "ui.node.debris", "station": "ui.node.station",
	"crystal": "ui.node.crystal"}
const REP_TIER_KEYS := {"hostile": "ui.rep_tier.hostile", "wary": "ui.rep_tier.wary", "neutral": "ui.rep_tier.neutral",
	"friendly": "ui.rep_tier.friendly", "ally": "ui.rep_tier.ally"}
var _galaxy_col: VBoxContainer
var galaxy_pick := ""      # system shown in the galaxy panel (galaxy_design.md 8)
var selected_node := ""    # node picked for a contest (galaxy_design.md 4)
var selected_siege := ""   # system picked for a star siege (galaxy_design.md 5)
var _ending: EndingView
var _ending_playing := ""   # ending kind being shown ("" none, "hidden" the secret scene)
var selected_abyss := false  # abyss lane floor picked (ending_endless_design.md 3-1)
var selected_war := false  # war fight picked (galaxy_design.md 6-3)
var galaxy_sector := ""
var _battle: Control
var _view_button: Button  # cutaway / exterior toggle on the ship view (ship_design.md 7)
var _encounter: NpcShipView   # voyage encounter strip (ship_design.md 10-4)
var _encounter_left := 0.0
var _encounter_ships: Array = []
var _name_edit: LineEdit
var crew_pick := ""          # crew shown on the crew page card
var summon_kind := Summon.NORMAL
var gear_slot := "weapon"    # slot listed on the gear page
var gear_preview := {}       # {slot: item id} tried on before equipping
var _voyages_seen := 0       # voyage count when the voyage page was last opened (tab count tag)
var _summon_cards := 0       # cards in the open summon result popup
var _tut: TutorialView       # first 30 minutes guide layer (onboarding_design.md)
var _tut_new := {}           # page -> true: tab just opened by the guide, shows a "new" tag until visited
var game_node: Node          # Game autoload (save signals); tests may set a stand-in
var _saved_label: Label      # "saved" for 1 s after a save that followed the player's clicks
var _saved_left := 0.0
var _quit_dialog: Control    # save failed on close: retry / quit anyway / go back
var _ending_asked := false   # ending choice popup shown this session


func _ready() -> void:
	get_window().min_size = Vector2i(VIEW_W / 2, VIEW_H / 2)  # canvas_items stretch: smaller windows shrink, keep text readable
	rng.randomize()
	if state != null:
		return
	var game := get_node_or_null("/root/Game")
	if game != null and game.get("state") != null:
		bind(game.state)
		attach_game(game)
		var summary = game.get("offline_summary")
		if summary is Dictionary and int(summary.get("seconds", 0)) >= 60:
			_queue_offline_popup(summary)
	else:
		push_error("MainScreen: Game autoload state not found")


func _process(delta: float) -> void:
	if state == null:
		return
	advance_encounter(delta)
	if _saved_left > 0.0:
		_saved_left -= delta
		_saved_label.visible = _saved_left > 0.0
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
	_update_tutorial()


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
	var arrived := state.update_travel(now())
	if not arrived.is_empty():
		say("msg.travel_arrived", [_system_name(arrived)])
		galaxy_pick = arrived
		selected_queue = -1
		party.clear()
	state.update_control(now())
	for ev in state.update_war(now()):
		_war_message(ev)
		if page == "mission":
			_rebuild_mission_page()
	for ev in state.update_nodes(now()):
		say("msg.node_held" if ev["held"] else "msg.node_lost", [_node_name(str(ev["node"]))])
		if page == "mission":
			_rebuild_mission_page()
	if state.refresh_missions(now(), rng) > 0 and arrived.is_empty():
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
	_refresh_badges()
	_refresh_tutorial()
	while not state.end_lines.is_empty():
		var ln: Dictionary = state.end_lines.pop_front()
		say("end.line.%s.%d" % [ln["kind"], int(ln["at"])])
	if state.ending_pending() and _popups.is_empty() and _battle == null and not _ending_asked:
		show_ending_choice()
	if _battle == null:
		_check_ending()
	if _since_status >= HINT_AFTER_SEC and _popups.is_empty() and _battle == null and not TutorialRules.active(state):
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
	_rect(BOTTOM_MENU, UiKit.c(Palette.BG_DEEP))
	_rect(Rect2(BOTTOM_MENU.position, Vector2(BOTTOM_MENU.size.x, 2)), UiKit.c(Palette.SELECT))
	var tab_box := StyleBoxFlat.new()
	tab_box.bg_color = UiKit.c(Palette.BG_DEEP)
	var tab_on := StyleBoxFlat.new()
	tab_on.bg_color = Color("#1d2648")
	for i in MENU_KEYS.size():
		var mb := UiFrame.TabButton.new()
		mb.focus_mode = Control.FOCUS_NONE
		mb.toggle_mode = true
		for st in ["normal", "hover", "focus", "disabled"]:
			mb.add_theme_stylebox_override(st, tab_box)
		for st in ["pressed", "hover_pressed"]:
			mb.add_theme_stylebox_override(st, tab_on)
		add_child(mb)
		mb.label_text = tr(MENU_KEYS[i])
		mb.icon_kind = MENU_ICONS[i]
		mb.set_meta("page", MENU_PAGES[i])
		mb.position = Vector2(i * MENU_W, BOTTOM_MENU.position.y + 2)
		mb.size = Vector2(MENU_W, BOTTOM_MENU.size.y - 2)
		mb.disabled = MENU_PAGES[i] == ""
		if mb.disabled:
			mb.tooltip_text = tr("ui.later")
		else:
			mb.pressed.connect(toggle_page.bind(MENU_PAGES[i]))
		_menu_buttons.append(mb)
	for p in PAGES:
		_build_page(p)
	_ending = EndingView.new()
	add_child(_ending)
	_ending.setup(_font(FONT_TITLE))
	_ending.finished.connect(_on_ending_done)
	_tut = TutorialView.new()
	add_child(_tut)
	_tut.setup()
	_tut.ok_pressed.connect(tutorial_ack)
	_tut.skip_pressed.connect(tutorial_skip)
	_saved_label = UiKit.label(tr("ui.saved"), Palette.SELECT)
	_saved_label.position = Vector2(COIN_STRIP.position.x + 8, COIN_STRIP.position.y - 28)
	_saved_label.visible = false
	add_child(_saved_label)
	_overlay = Control.new()
	_overlay.size = Vector2(VIEW_W, VIEW_H)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_overlay)
	say("hint.welcome")


func _build_side_panel() -> void:
	var panel := PanelContainer.new()
	panel.position = SIDE_PANEL.position
	panel.size = SIDE_PANEL.size
	panel.add_theme_stylebox_override("panel", UiKit.frame_box(Palette.BG_MID, 10))
	add_child(panel)
	var rv := UiFrame.Rivets.new()
	rv.position = SIDE_PANEL.position
	rv.size = SIDE_PANEL.size
	add_child(rv)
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
	var root := Control.new()
	root.position = PAGE_RECT.position
	root.size = PAGE_RECT.size
	root.visible = false
	add_child(root)
	_pages[name] = root
	var frame := PanelContainer.new()
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.add_theme_stylebox_override("panel", UiKit.frame_box(Palette.BG_MID, 12))
	root.add_child(frame)
	var rv := UiFrame.Rivets.new()
	root.add_child(rv)
	rv.set_anchors_preset(Control.PRESET_FULL_RECT)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	frame.add_child(box)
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
	if name == "crew" or name == "gear" or name == "summon":
		var body := UiKit.hrow()
		body.size_flags_vertical = Control.SIZE_EXPAND_FILL
		body.add_theme_constant_override("separation", 12)
		box.add_child(body)
		_page_lists[name] = body
	elif name == "mission":
		var cols := UiKit.hrow()
		cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
		box.add_child(cols)
		_galaxy_col = UiKit.vlist()
		_galaxy_col.custom_minimum_size = Vector2(470, 0)
		_galaxy_col.add_theme_constant_override("separation", 4)
		cols.add_child(_galaxy_col)
		cols.add_child(VSeparator.new())
		var left := UiKit.scroll_list()
		left[0].custom_minimum_size = Vector2(370, 0)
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
		"crew":
			_rebuild_crew_page()
		"gear":
			_rebuild_gear_page()
		"mission":
			_rebuild_mission_page()
		"summon":
			_rebuild_summon_page()
		"shop":
			_rebuild_shop_page()
		"voyage":
			_voyages_seen = int(state.progress.get("voyages", 0))
			_rebuild_voyage_page()
		"shipyard":
			_rebuild_shipyard_page()
		"storage":
			_rebuild_storage_page()
		"exterior":
			_rebuild_exterior_page()
		"warp":
			_rebuild_warp_page()
		"medals":
			_rebuild_medal_page()
	_refresh_badges()
	_tut_new.erase(name)
	_update_tutorial()


func close_page() -> void:
	page = ""
	for p in PAGES:
		_pages[p].visible = false
	for b in _menu_buttons:
		b.set_pressed_no_signal(false)
	_rebuild_grid()
	_rebuild_panel()
	_update_tutorial()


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
	if event is InputEventMouseButton and event.pressed and game_node != null:
		game_node.set("player_acted", true)  # a click is the player's own action: the next save shows "saved"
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
			"category": str(d.get("category", "")), "tint": UiKit.art_style_color(str(d.get("style", ""))),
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
		spr.look["ship"] = true  # room profile (art_design.md 10)
		spr.use_dot()  # in-ship dot sprite (card_design.md 4)
		spr.position = Vector2(2, 0)
		spr.set_meta("crew_id", crew[i])
		b.add_child(spr)
	if r["module_id"] == ShipZones.BRIDGE or r["module_id"] == ShipZones.BRIDGE_LARGE:
		var cap := CrewSprite.figure({}, b.size.x - 4, b.size.y - 10, 11, b.size.x * 0.6)
		cap.look = CrewArt.captain_look(state.captain_look())
		cap.look["ship"] = true
		cap.use_dot()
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
	if str(p["module_id"]) == LateRules.GARDEN_ID:
		_garden_rows()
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
	var parts: PackedStringArray = [str(state.missions.queue), str(state.next_mission_in(now()) > 0), state.current_system(),
		state.travel_target(), str(state.nodes.keys())]
	for r in MainScreenModel.active_rows(state, now()):
		parts.append("%s:%s" % [r["mission_id"], r["ready"]])
	return "|".join(parts)


func _rebuild_mission_page() -> void:
	var list: VBoxContainer = _page_lists["mission"]
	_mission_signature = _mission_sig()
	_time_labels.clear()
	UiKit.clear(list)
	var t := now()
	_rebuild_galaxy_col()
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
	if state.next_mission_in(t) > 0 and not state.traveling():
		var wl := UiKit.label(tr("ui.next_mission_in") % MainScreenModel.format_duration(state.next_mission_in(t)),
			Palette.TEXT_DIM)
		_time_labels[-1] = wl
		list.add_child(wl)
	if selected_queue >= state.missions.queue.size():
		selected_queue = -1
		party.clear()
	_rep_rows(list)
	_rebuild_party()


# ---------------------------------------------------------------- galaxy (galaxy_design.md 1-3, 8)

func _system_name(id: String) -> String:
	return tr(str(state.galaxy.get("systems", {}).get(id, {}).get("name_key", id)))


func _faction_name(id: String) -> String:
	return tr(str(state.faction_defs.get(id, {}).get("name_key", "ui.galaxy_no_owner")))


func _rep_text(faction: String) -> String:
	var v := state.rep(faction)
	return "%s %+d" % [tr(REP_TIER_KEYS[GalaxyRules.rep_tier(v)]), v]


func _rebuild_galaxy_col() -> void:
	if _galaxy_col == null:
		return
	UiKit.clear(_galaxy_col)
	if state.galaxy.is_empty():
		return
	var here := state.current_system()
	if galaxy_pick.is_empty() or not state.galaxy["systems"].has(galaxy_pick):
		galaxy_pick = here
	if galaxy_sector.is_empty():
		galaxy_sector = str(state.galaxy["systems"].get(galaxy_pick, {}).get("sector", "sector_1"))
	var tabs := UiKit.hrow()
	tabs.add_theme_constant_override("separation", 4)
	var sectors: Array = state.galaxy["sectors"].keys()
	sectors.sort()
	for sid in sectors:
		var sd: Dictionary = state.galaxy["sectors"][sid]
		var b := UiKit.button("%d" % int(sd["chapter"]), set_galaxy_sector.bind(str(sid)), not state.sector_open(str(sid)))
		b.toggle_mode = true
		b.button_pressed = str(sid) == galaxy_sector
		b.tooltip_text = tr(str(sd["name_key"])) if state.sector_open(str(sid)) else tr("ui.galaxy_locked")
		b.custom_minimum_size = Vector2(44, 0)
		b.set_meta("sector", str(sid))
		tabs.add_child(b)
	var sl := UiKit.label(tr(str(state.galaxy["sectors"].get(galaxy_sector, {}).get("name_key", ""))), Palette.SELECT)
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tabs.add_child(sl)
	if state.voyage_log_open():
		var lb := UiKit.button(tr("ui.end_log"), show_voyage_log)
		lb.set_meta("voyage_log", true)
		tabs.add_child(lb)
	_galaxy_col.add_child(tabs)
	_war_rows()
	_abyss_row()
	var map := SectorMap.new()
	map.custom_minimum_size = Vector2(470, 240 if state.war_active(now()) else 300)  # room for the war banner
	map.setup(state, galaxy_sector, galaxy_pick)
	map.system_clicked.connect(pick_system)
	map.set_meta("sector_map", true)
	_galaxy_col.add_child(map)
	var d: Dictionary = state.galaxy["systems"].get(galaxy_pick, {})
	var head := UiKit.hrow()
	var nl := UiKit.label("%s  (%s)" % [_system_name(galaxy_pick), tr("star." + str(d.get("star", "")))], Palette.SELECT)
	nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(nl)
	if galaxy_pick == here and not state.traveling():
		head.add_child(UiKit.label(tr("ui.galaxy_here"), Palette.OK))
	_galaxy_col.add_child(head)
	var owner := state.system_owner(galaxy_pick)
	var ol := "%s: %s" % [tr("ui.galaxy_owner"), _faction_name(owner) if owner != "none" else tr("ui.galaxy_no_owner")]
	if owner != "none":
		ol += "  ·  " + _rep_text(owner)
	_galaxy_col.add_child(UiKit.label(ol, Palette.TEXT_DIM))
	_control_rows(owner)
	var key_ch := state.system_chapter(galaxy_pick)
	if state.key_system(key_ch) == galaxy_pick and mission_key_locked(key_ch):  # galaxy_extras_design.md 3
		var kl := UiKit.wrap_label(tr("ui.key_line") % [state.control_of(galaxy_pick), GalaxyRules.KEY_CONTROL], Palette.SELECT)
		kl.set_meta("key", galaxy_pick)
		_galaxy_col.add_child(kl)
	if state.traveling():
		_galaxy_col.add_child(UiKit.label(tr("ui.galaxy_traveling") % [_system_name(state.travel_target()),
			MainScreenModel.format_duration(state.travel_left(now()))], Palette.GLOW))
	elif galaxy_pick != here:
		var names: PackedStringArray = []
		for id in state.missions_at(galaxy_pick):
			names.append(tr(str(state.mission_defs[id].get("name_key", id))))
		if not names.is_empty():
			_galaxy_col.add_child(UiKit.wrap_label(tr("ui.galaxy_board_away") + ": " + ", ".join(names), Palette.TEXT_DIM))
		var tt := tr("ui.galaxy_travel_free") % MainScreenModel.format_duration(GalaxyRules.TRAVEL_SEC / 2) \
			if state.free_lane(galaxy_pick) else tr("ui.galaxy_travel") % [int(GalaxyRules.TRAVEL_FUEL),
			MainScreenModel.format_duration(GalaxyRules.TRAVEL_SEC)]
		var tb := UiKit.wide(UiKit.button(tt, travel_to.bind(galaxy_pick),
			state.can_travel(galaxy_pick) == GameState.ERR_TRAVEL))
		tb.set_meta("travel", galaxy_pick)
		_galaxy_col.add_child(UiKit.primary(tb) if state.can_travel(galaxy_pick) == GameState.OK else tb)
		if state.can_travel(galaxy_pick) == GameState.ERR_TRAVEL:
			_galaxy_col.add_child(UiKit.label(tr("ui.galaxy_lanes"), Palette.TEXT_DIM))
	_node_rows()


# Control bar, manager / pact line, siege and pact buttons (galaxy_design.md 5).
func _control_rows(owner: String) -> void:
	var ctl := state.control_of(galaxy_pick)
	var row := UiKit.hrow()
	var cl := UiKit.label(tr("ui.control_line") % [ctl, GalaxyRules.CONTROL_SIEGE_OPEN, GalaxyRules.CONTROL_MANAGER])
	cl.add_theme_color_override("font_color", Color("#3fd0c0"))
	cl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cl.set_meta("control", galaxy_pick)
	row.add_child(cl)
	var bar := ProgressBar.new()
	bar.max_value = GalaxyRules.CONTROL_MAX
	bar.value = ctl
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(150, 12)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(bar)
	_galaxy_col.add_child(row)
	var chapter := state.system_chapter(galaxy_pick)
	if state.is_manager(galaxy_pick) or state.has_pact(galaxy_pick):
		var pact := state.has_pact(galaxy_pick)
		var rate := _amount_text(GalaxyRules.toll_rate(chapter, pact))
		var text := (tr("ui.control_pact") % rate) if pact else (tr("ui.control_manager") % [
			int(round((GalaxyRules.MANAGER_NODE_MULT - 1.0) * 100.0)), rate])
		var ml := UiKit.label(text + "  ·  " + tr("ui.control_toll") % _amount_text(state.toll_stash(galaxy_pick, now())), Palette.OK)
		ml.set_meta("manager", galaxy_pick)
		_galaxy_col.add_child(ml)
		return
	if not GalaxyRules.FACTIONS.has(owner):
		if ctl > 0 or galaxy_pick == state.current_system():
			_galaxy_col.add_child(UiKit.label(tr("ui.control_free") % GalaxyRules.CONTROL_MANAGER, Palette.TEXT_DIM))
		return
	var btns := UiKit.hrow()
	var err := state.can_siege(galaxy_pick)
	var sb := UiKit.button(tr("ui.siege_button"), select_siege.bind(galaxy_pick), err != GameState.OK)
	sb.toggle_mode = true
	sb.button_pressed = selected_siege == galaxy_pick
	sb.set_meta("siege", galaxy_pick)
	sb.tooltip_text = tr("ui.siege_locked") % GalaxyRules.CONTROL_SIEGE_OPEN if err != GameState.OK else ""
	btns.add_child(UiKit.primary(sb) if err == GameState.OK else sb)
	if GalaxyRules.is_friendly(state.rep(owner)):
		var pb := UiKit.button(tr("ui.pact_button"), sign_pact.bind(galaxy_pick), state.can_pact(galaxy_pick) != GameState.OK)
		pb.set_meta("pact", galaxy_pick)
		btns.add_child(pb)
	if ctl < GalaxyRules.CONTROL_SIEGE_OPEN:
		var hl := UiKit.label(tr("ui.siege_locked") % GalaxyRules.CONTROL_SIEGE_OPEN, Palette.TEXT_DIM)
		btns.add_child(hl)
	_galaxy_col.add_child(btns)


# War banner over the map (galaxy_design.md 6-3): who fights where, my side, fights left.
func _war_rows() -> void:
	if not state.war_active(now()):
		return
	var w: Dictionary = state.war
	var sys := str(w["sys"])
	var left := MainScreenModel.format_duration(state.war_left(now()))
	var box := VBoxContainer.new()
	box.set_meta("war", sys)
	var counter := int(w["counter"]) == 1
	var head := UiKit.label((tr("ui.war_counter") % [_faction_name(str(w["atk"])), _system_name(sys), left]) if counter
		else (tr("ui.war_line") % [_faction_name(str(w["atk"])), _faction_name(str(w["def"])), _system_name(sys), left]))
	head.add_theme_color_override("font_color", Color("#ff7a5a"))
	box.add_child(head)
	var row := UiKit.hrow()
	if not counter and str(w["side"]) == "":
		for side in ["atk", "def"]:
			var b := UiKit.button(tr("ui.war_join") % _faction_name(str(w[side])), join_war.bind(side))
			b.set_meta("war_join", side)
			row.add_child(b)
		row.add_child(UiKit.label(tr("ui.war_join_help"), Palette.TEXT_DIM))
	else:
		var text := (tr("ui.war_hold") % [int(w["wins"]), GalaxyRules.WAR_FIGHTS]) if counter else (tr("ui.war_side") % [
			_faction_name(str(w[str(w["side"])])), int(w["wins"]), int(w["fights"]), GalaxyRules.WAR_FIGHTS])
		var sl := UiKit.label(text)
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(sl)
		var err := state.can_war_fight(now())
		var fb := UiKit.button(tr("ui.war_fight"), select_war, err != GameState.OK)
		fb.toggle_mode = true
		fb.button_pressed = selected_war
		fb.set_meta("war_fight", true)
		if err != GameState.OK and state.current_system() != sys:
			fb.tooltip_text = tr("ui.war_go_there") % _system_name(sys)
		row.add_child(UiKit.primary(fb) if err == GameState.OK else fb)
	var mb := UiKit.button(tr("ui.medal_shop_btn") % state.medals(), open_page.bind("medals"))
	mb.set_meta("medal_shop", true)
	row.add_child(mb)
	box.add_child(row)
	_galaxy_col.add_child(box)


func join_war(side: String) -> int:
	var err := state.join_war(side, now())
	if err != GameState.OK:
		return say_code(err)
	say("msg.war_joined", [_faction_name(str(state.war[side]))])
	_rebuild_mission_page()
	return GameState.OK


func select_war() -> void:
	selected_war = true
	selected_abyss = false
	selected_siege = ""
	selected_node = ""
	selected_queue = -1
	party.clear()
	_rebuild_mission_page()


func _war_message(ev: Dictionary) -> void:
	var sys := _system_name(str(ev["sys"]))
	if ev["kind"] == "start":
		if int(ev["counter"]) == 1:
			say("msg.war_counter_start", [_faction_name(str(ev["atk"])), sys])
		else:
			say("msg.war_start", [_faction_name(str(ev["atk"])), _faction_name(str(ev["def"])), sys])
		return
	if int(ev["counter"]) == 1:
		say("msg.war_held" if ev.get("held", false) else "msg.war_counter_lost", [sys])
	elif bool(ev.get("mine_won", false)):
		say("msg.war_won", [sys, int(ev.get("prize", 0.0))])
	else:
		say("msg.war_over", [_faction_name(str(ev["atk"] if ev.get("attacker_won", false) else ev["def"])), sys])
	if int(ev.get("medals", 0)) > 0:
		_queue_popup(tr("ui.war_end_title"), [_status_label.text, tr("ui.medal_gain") % int(ev["medals"])])


func _rebuild_war_party() -> void:
	var w: Dictionary = state.war
	if w.is_empty():
		return
	_party_list.add_child(UiKit.label(tr("ui.war_fight_title") % _system_name(str(w["sys"])), Palette.SELECT))
	_party_list.add_child(UiKit.wrap_label(tr("ui.war_help") % [GalaxyRules.WAR_FIGHTS, int(GalaxyRules.WAR_PER_WIN * 100.0)],
		Palette.TEXT_DIM))
	var pv := state.war_preview(party, now())
	if pv.is_empty():
		return
	_party_list.add_child(UiKit.label(tr("ui.fleet_line") % [int(pv["escorts"]), _faction_name(state.war_enemy()),
		tr(KIND_KEYS[str(pv["enemy_kind"])])], Palette.TEXT_DIM))
	_party_list.add_child(UiKit.label(tr("ui.fleet_power") % [int(pv["power"]), int(pv["crew_power"]), int(pv["escort_power"])]))
	_party_list.add_child(UiKit.label(tr("ui.power") % [int(pv["power"]), int(pv["difficulty"])]))
	_party_list.add_child(UiKit.label(tr("ui.chance") % int(round(float(pv["chance"]) * 100.0)),
		Palette.OK if float(pv["chance"]) >= 0.7 else Palette.GLOW))
	var err := state.can_war_fight(now())
	var go := UiKit.wide(UiKit.button(tr("ui.dispatch") + " (%d/%d) · %s" % [party.size(), MissionRules.PARTY_MAX,
		MainScreenModel.format_duration(int(pv["duration_sec"]))], dispatch_selected, party.is_empty() or err != GameState.OK))
	go.set_meta("dispatch", true)
	_party_list.add_child(go)
	if err != GameState.OK:
		_party_list.add_child(UiKit.label(tr(MainScreenModel.error_key(err)), Palette.GLOW))
	for c in MainScreenModel.party_candidates(state):
		var picked := party.has(c["crew_id"])
		var text := "%s%s %s Lv%d" % ["[v]" if picked else "[ ]", UiKit.stars(c["grade"]), tr(c["name_key"]), c["level"]]
		var b := UiKit.wide(UiKit.button(text, toggle_party.bind(c["crew_id"])))
		b.add_theme_color_override("font_color", UiKit.grade_color(c["grade"]))
		b.set_meta("crew_id", c["crew_id"])
		_party_list.add_child(b)


func select_siege(system_id: String) -> void:
	selected_siege = system_id
	selected_abyss = false
	selected_war = false
	selected_node = ""
	selected_queue = -1
	party.clear()
	_rebuild_mission_page()


func sign_pact(system_id: String) -> int:
	var err := state.sign_pact(system_id, now())
	if err != GameState.OK:
		return say_code(err)
	say("msg.pact_signed", [_faction_name(state.system_owner(system_id))])
	_rebuild_mission_page()
	return GameState.OK


func _node_name(id: String) -> String:
	var n: Dictionary = state.galaxy.get("nodes", {}).get(id, {})
	return "%s · %s" % [_system_name(str(n.get("system", ""))), tr(NODE_KEYS.get(str(n.get("kind", "")), "ui.none"))]


func _node_rows() -> void:
	var ids := state.nodes_at(galaxy_pick)
	var head := UiKit.hrow()
	var hl := UiKit.label(tr("ui.node_title") % [state.nodes.size(), state.node_cap()], Palette.SELECT)
	hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(hl)
	if not state.nodes.is_empty():
		var cb := UiKit.button(tr("ui.node_collect"), collect_all)
		cb.set_meta("node_collect", true)
		head.add_child(cb)
	_galaxy_col.add_child(head)
	for id in ids:
		var n: Dictionary = state.galaxy["nodes"][id]
		var kind := str(n["kind"])
		var lv := state.node_level(id)
		var owner := state.node_owner(id)
		var row := UiKit.hrow()
		var res := GalaxyRules.node_resource(kind)
		var rate := GalaxyRules.node_rate(kind, lv, int(n.get("chapter", 1)))
		var text := tr("ui.node_row") % [tr(NODE_KEYS.get(kind, "ui.none")), lv, tr("res." + res), ("%.2f" % rate) if rate < 1.0 else str(int(rate))]
		var l := UiKit.label(text)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.clip_text = true
		row.add_child(l)
		if owner == "me":
			var sl := UiKit.label(tr("ui.node_mine") % _amount_text(state.node_stash(id, now())))
			sl.add_theme_color_override("font_color", Color("#3fd0c0"))
			row.add_child(sl)
			var ub := UiKit.button(tr("ui.node_upgrade"), upgrade_node.bind(id), lv >= GalaxyRules.NODE_MAX_LEVEL)
			ub.tooltip_text = UiKit.reward_text(self, GalaxyRules.upgrade_cost(int(n["chapter"]), lv))
			ub.set_meta("node_upgrade", id)
			row.add_child(ub)
		else:
			var ol := UiKit.label(_faction_name(owner) if owner != "none" else tr("ui.galaxy_no_owner"), Palette.TEXT_DIM)
			row.add_child(ol)
			var err := state.can_contest(id)
			var b := UiKit.button(tr("ui.node_contest"), select_node.bind(id), err != GameState.OK)
			b.toggle_mode = true
			b.button_pressed = selected_node == id
			b.set_meta("node_contest", id)
			b.tooltip_text = tr(MainScreenModel.error_key(err)) if err != GameState.OK else ""
			row.add_child(b)
		_galaxy_col.add_child(row)


func _amount_text(v: float) -> String:
	return ("%.1f" % v) if v < 10.0 else str(int(v))


func select_node(id: String) -> void:
	selected_node = id
	selected_siege = ""
	selected_war = false
	selected_queue = -1
	party.clear()
	_rebuild_mission_page()


func upgrade_node(id: String) -> int:
	var err := state.upgrade_node(id)
	if err != GameState.OK:
		return say_code(err)
	say("msg.node_upgraded", [_node_name(id)])
	_rebuild_mission_page()
	refresh()
	return GameState.OK


func _rep_rows(list: VBoxContainer) -> void:
	if state.galaxy.is_empty():
		return
	list.add_child(HSeparator.new())
	list.add_child(UiKit.label(tr("ui.galaxy_rep"), Palette.SELECT))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	for f in GalaxyRules.FACTIONS:
		var l := UiKit.label("%s  %s" % [_faction_name(f), _rep_text(f)])
		l.add_theme_color_override("font_color", Color(state.faction_defs.get(f, {}).get("color", "#c0c0c0")))
		l.set_meta("rep", f)
		grid.add_child(l)
	list.add_child(grid)
	list.add_child(UiKit.label(tr("ui.galaxy_friend_bonus"), Palette.TEXT_DIM))


func pick_system(id: String) -> void:
	galaxy_pick = id
	_rebuild_galaxy_col()


func set_galaxy_sector(id: String) -> void:
	galaxy_sector = id
	var ids := GalaxyRules.systems_in(state.galaxy, id)
	if not ids.has(galaxy_pick) and not ids.is_empty():
		galaxy_pick = state.current_system() if ids.has(state.current_system()) else str(ids[0])
	_rebuild_galaxy_col()


func travel_to(id: String) -> int:
	var err := state.travel(id, now())
	if err != GameState.OK:
		return say_code(err)
	say("msg.travel_started")
	selected_queue = -1
	party.clear()
	_rebuild_mission_page()
	return GameState.OK


func _refresh_mission_times() -> void:
	var t := now()
	for a in MainScreenModel.active_rows(state, t):
		if _time_labels.has(a["index"]):
			_time_labels[a["index"]].text = MainScreenModel.format_duration(a["left_sec"])
	if _time_labels.has(-1):
		_time_labels[-1].text = tr("ui.next_mission_in") % MainScreenModel.format_duration(state.next_mission_in(t))


func select_mission(index: int) -> void:
	selected_queue = index
	selected_abyss = false
	selected_node = ""
	selected_siege = ""
	selected_war = false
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
	if selected_abyss:
		_rebuild_abyss_party()
		return
	if selected_war:
		_rebuild_war_party()
		return
	if not selected_siege.is_empty():
		_rebuild_siege_party()
		return
	if not selected_node.is_empty():
		_rebuild_contest_party()
		return
	if selected_queue < 0 or selected_queue >= state.missions.queue.size():
		_party_list.add_child(UiKit.wrap_label(tr("ui.pick_mission"), Palette.TEXT_DIM))
		return
	var q: Dictionary = MainScreenModel.queue_rows(state)[selected_queue]
	_party_list.add_child(UiKit.wrap_label(tr("desc." + str(q["mission_id"])), Palette.TEXT_DIM))
	_party_list.add_child(UiKit.wrap_label("%s %s" % [tr("ui.reward"), UiKit.reward_text(self, q["rewards"])]))
	_party_list.add_child(UiKit.wrap_label(tr("ui.good_role") % tr("role." + str(MissionRules.ROLE_FOR_TYPE.get(q["type"],
		""))), Palette.TEXT_DIM))
	var pv := state.mission_preview(selected_queue, party, now())
	if pv.has("escort_power"):  # act 3+ bosses are fleet battles
		_party_list.add_child(UiKit.label(tr("ui.fleet_power") % [int(pv["power"]), int(pv["crew_power"]), int(pv["escort_power"])],
			Palette.GLOW))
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


func _rebuild_siege_party() -> void:
	var owner := state.system_owner(selected_siege)
	_party_list.add_child(UiKit.label(tr("ui.siege_title") % _system_name(selected_siege), Palette.SELECT))
	_party_list.add_child(UiKit.wrap_label(tr("ui.siege_help") % [int(GalaxyRules.CONTROL_SIEGE["success"]),
		int(GalaxyRules.CONTROL_SIEGE["close"]), GalaxyRules.CONTROL_MANAGER], Palette.TEXT_DIM))
	var pv := state.siege_preview(selected_siege, party, now())
	if pv.is_empty():
		return
	_party_list.add_child(UiKit.label(tr("ui.fleet_line") % [int(pv["escorts"]), _faction_name(owner),
		tr(KIND_KEYS[str(pv["enemy_kind"])])], Palette.TEXT_DIM))
	_party_list.add_child(UiKit.label(tr("ui.fleet_power") % [int(pv["power"]), int(pv["crew_power"]), int(pv["escort_power"])]))
	_party_list.add_child(UiKit.label(tr("ui.power") % [int(pv["power"]), int(pv["difficulty"])]))
	_party_list.add_child(UiKit.label(tr("ui.chance") % int(round(float(pv["chance"]) * 100.0)),
		Palette.OK if float(pv["chance"]) >= 0.7 else Palette.GLOW))
	var err := state.can_siege(selected_siege)
	var go := UiKit.wide(UiKit.button(tr("ui.dispatch") + " (%d/%d) · %s" % [party.size(), MissionRules.PARTY_MAX,
		MainScreenModel.format_duration(int(pv["duration_sec"]))], dispatch_selected, party.is_empty() or err != GameState.OK))
	go.set_meta("dispatch", true)
	_party_list.add_child(go)
	if err != GameState.OK:
		_party_list.add_child(UiKit.label(tr(MainScreenModel.error_key(err)), Palette.GLOW))
	for c in MainScreenModel.party_candidates(state):
		var picked := party.has(c["crew_id"])
		var text := "%s%s %s Lv%d" % ["[v]" if picked else "[ ]", UiKit.stars(c["grade"]), tr(c["name_key"]), c["level"]]
		var b := UiKit.wide(UiKit.button(text, toggle_party.bind(c["crew_id"])))
		b.add_theme_color_override("font_color", UiKit.grade_color(c["grade"]))
		b.set_meta("crew_id", c["crew_id"])
		_party_list.add_child(b)
	_party_list.add_child(UiKit.wrap_label(tr("ui.control_help") % [int(GalaxyRules.CONTROL_GAIN["mission"]),
		int(GalaxyRules.CONTROL_GAIN["node"]), int(GalaxyRules.CONTROL_GAIN["hold"]), GalaxyRules.CONTROL_DECAY_PER_DAY,
		GalaxyRules.CONTROL_MANAGER], Palette.TEXT_DIM))


func _rebuild_contest_party() -> void:
	var n: Dictionary = state.galaxy["nodes"].get(selected_node, {})
	_party_list.add_child(UiKit.label(tr("ui.node_contest_title") % _node_name(selected_node), Palette.SELECT))
	_party_list.add_child(UiKit.wrap_label(tr("ui.node_contest_help"), Palette.TEXT_DIM))
	var pv := state.contest_preview(selected_node, party, now())
	if pv.is_empty():
		return
	var owner := str(n.get("owner", "none"))
	_party_list.add_child(UiKit.label(tr("ui.fleet_line") % [int(pv["escorts"]), _faction_name(owner) if owner != "none"
		else tr("ui.galaxy_no_owner"), tr(KIND_KEYS[str(pv["enemy_kind"])])], Palette.TEXT_DIM))
	_party_list.add_child(UiKit.label(tr("ui.fleet_power") % [int(pv["power"]), int(pv["crew_power"]), int(pv["escort_power"])]))
	_party_list.add_child(UiKit.label(tr("ui.power") % [int(pv["power"]), int(pv["difficulty"])]))
	_party_list.add_child(UiKit.label(tr("ui.chance") % int(round(float(pv["chance"]) * 100.0)),
		Palette.OK if float(pv["chance"]) >= 0.7 else Palette.GLOW))
	var err := state.can_contest(selected_node)
	var go := UiKit.wide(UiKit.button(tr("ui.dispatch") + " (%d/%d) · %s" % [party.size(), MissionRules.PARTY_MAX,
		MainScreenModel.format_duration(int(pv["duration_sec"]))], dispatch_selected, party.is_empty() or err != GameState.OK))
	go.set_meta("dispatch", true)
	_party_list.add_child(go)
	if err != GameState.OK:
		_party_list.add_child(UiKit.label(tr(MainScreenModel.error_key(err)), Palette.GLOW))
	for c in MainScreenModel.party_candidates(state):
		var picked := party.has(c["crew_id"])
		var text := "%s%s %s Lv%d" % ["[v]" if picked else "[ ]", UiKit.stars(c["grade"]), tr(c["name_key"]), c["level"]]
		var b := UiKit.wide(UiKit.button(text, toggle_party.bind(c["crew_id"])))
		b.add_theme_color_override("font_color", UiKit.grade_color(c["grade"]))
		b.set_meta("crew_id", c["crew_id"])
		_party_list.add_child(b)
	_party_list.add_child(UiKit.wrap_label(tr("ui.node_rules") % [GalaxyRules.NODE_CAP_SEC / 3600, int(GalaxyRules.RAID_EVERY_SEC / 3600)],
		Palette.TEXT_DIM))


func dispatch_selected() -> int:
	if selected_abyss:
		var ra := state.dispatch_abyss(party, now(), rng)
		if ra["error"] != GameState.OK:
			return say_code(int(ra["error"]))
		selected_abyss = false
		party.clear()
		say("msg.dispatched")
		_rebuild_mission_page()
		return GameState.OK
	if selected_war:
		var rw := state.dispatch_war(party, now(), rng)
		if rw["error"] != GameState.OK:
			return say_code(int(rw["error"]))
		selected_war = false
		party.clear()
		say("msg.dispatched")
		_rebuild_mission_page()
		return GameState.OK
	if not selected_siege.is_empty():
		var rs := state.dispatch_siege(selected_siege, party, now(), rng)
		if rs["error"] != GameState.OK:
			return say_code(int(rs["error"]))
		selected_siege = ""
		party.clear()
		say("msg.dispatched")
		_rebuild_mission_page()
		return GameState.OK
	if not selected_node.is_empty():
		var rc := state.dispatch_contest(selected_node, party, now(), rng)
		if rc["error"] != GameState.OK:
			return say_code(int(rc["error"]))
		selected_node = ""
		party.clear()
		say("msg.dispatched")
		_rebuild_mission_page()
		return GameState.OK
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
	var def: Dictionary = state.mission_defs.get(result.get("mission_id", ""), {})
	_battle = FleetBattleView.new() if def.get("contest", false) or def.get("fleet", false) else BattleViewScript.new()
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
	if not str(r.get("node", "")).is_empty():
		lines.append(tr("ui.node_taken") % _node_name(str(r["node"])))
	if not (r.get("damaged", []) as Array).is_empty():
		var names: PackedStringArray = []
		for i in r["damaged"]:
			names.append(_escort_name(int(i)))
		lines.append(tr("ui.fleet_damage_line") % ", ".join(names))
	elif bool(def.get("contest", false)) and not bool(def.get("siege", false)) and str(r["outcome"]) != MissionRules.OUTCOME_FAIL \
			and str(r.get("node", "")).is_empty():
		lines.append(tr("ui.err.node_cap"))
	if int(r.get("war", 0)) > 0:
		lines.append(tr("ui.war_gain") % int(r["war"]))
	if int(r.get("medals", 0)) > 0:
		lines.append(tr("ui.medal_gain") % int(r["medals"]))
	var ab: Dictionary = r.get("abyss", {})
	if not ab.is_empty():
		lines.append(tr("ui.abyss_clear") % [int(ab["floor"]), int(ab["coords"]), int(ab["dark_matter"])])
		if str(ab["deco"]) != "":
			lines.append(tr("ui.abyss_deco") % tr(str(state.deco_defs.get(str(ab["deco"]), {}).get("name_key", ""))))
	for sys in r.get("control", {}):
		lines.append(tr("ui.control_gain") % [_system_name(str(sys)), int(r["control"][sys])])
		if state.is_manager(str(sys)) and state.control_of(str(sys)) - int(r["control"][sys]) < GalaxyRules.CONTROL_MANAGER:
			lines.append(tr("msg.manager") % _system_name(str(sys)))
	for f in r.get("rep", {}):
		lines.append(tr("ui.galaxy_rep_gain") % [_faction_name(f), int(r["rep"][f])])
	_queue_popup(tr(str(def.get("name_key", r["mission_id"]))), lines)


# ---------------------------------------------------------------- summon page

func set_summon_kind(kind: String) -> void:
	summon_kind = kind
	_rebuild_summon_page()


# Banner on the left; tabs, grade rates, pity bars and 1 / 10 pulls on the right (art_design.md 9-2 #2).
func _rebuild_summon_page() -> void:
	var body: HBoxContainer = _page_lists["summon"]
	UiKit.clear(body)
	var info := MainScreenModel.summon_info(state)
	var banner := UiFrame.SummonBanner.new()
	banner.custom_minimum_size = Vector2(780, 0)
	banner.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var feat := "crew_ether_001" if state.crew_defs.has("crew_ether_001") else ""
	if feat != "":
		banner.look = CrewArt.look_for(state.crew_defs[feat])
		for sid in ["crew_demon_001", "crew_xeno_001"]:
			if state.crew_defs.has(sid):
				banner.side.append(CrewArt.look_for(state.crew_defs[sid]))
	body.add_child(banner)
	var cap := UiKit.label(tr("ui.summon_banner"), Palette.TEXT)
	cap.position = Vector2(16, 12)
	banner.add_child(cap)
	var right := UiKit.vlist()
	right.add_theme_constant_override("separation", 6)
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(right)
	var tabs := UiKit.hrow()
	for kind in [Summon.NORMAL, Summon.ADVANCED]:
		var tb := UiKit.button(tr("summon." + kind), set_summon_kind.bind(kind))
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.set_meta("summon_kind", kind)
		if kind == summon_kind:
			UiKit.primary(tb)
		tabs.add_child(tb)
	right.add_child(tabs)
	right.add_child(UiKit.label(tr("ui.rates_title"), Palette.SELECT))
	var table: Array = Summon.RATES[summon_kind]
	for g in table.size():
		var v := float(table[g]) * 100.0
		var row := UiKit.hrow()
		var st := UiKit.label(UiKit.stars(g + 1))
		st.add_theme_color_override("font_color", UiKit.grade_color(g + 1))
		st.custom_minimum_size = Vector2(120, 0)
		row.add_child(st)
		var pb := ProgressBar.new()
		pb.show_percentage = false
		pb.max_value = 1.0
		pb.value = sqrt(v / 100.0)
		pb.custom_minimum_size = Vector2(150, 12)
		pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_bar_style(pb, UiKit.grade_color(g + 1))
		row.add_child(pb)
		var pl := UiKit.label("-" if v <= 0.0 else "%s%%" % str(snappedf(v, 0.1)), Palette.TEXT if v > 0.0 else Palette.TEXT_DIM)
		pl.custom_minimum_size = Vector2(80, 0)
		pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(pl)
		right.add_child(row)
	if TutorialRules.active(state) and int(state.progress.get("summons", 0)) == 0:
		right.add_child(UiKit.label(tr("ui.summon_first_guarantee"), Palette.SELECT))
	if summon_kind == Summon.ADVANCED and state.has_dm("dm_resonance"):
		right.add_child(UiKit.label(tr("ui.dm_resonance_note") % LateRules.RESONANCE_MULT, Palette.GLOW))
	if summon_kind == Summon.ADVANCED:
		right.add_child(UiKit.label(tr("ui.pity_title"), Palette.SELECT))
		var pity := [[tr("ui.pity_hero_bar"), Summon.PITY_HERO - int(info["pity_hero_left"]), Summon.PITY_HERO, 4],
			[tr("ui.pity_legend_bar"), Summon.PITY_LEGEND - int(info["pity_legend_left"]), Summon.PITY_LEGEND, 5]]
		for pr in pity:
			var row := UiKit.hrow()
			var l := UiKit.label(str(pr[0]))
			l.add_theme_color_override("font_color", UiKit.grade_color(pr[3]))
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(l)
			row.add_child(UiKit.label("%d / %d" % [pr[1], pr[2]]))
			right.add_child(row)
			var pb := ProgressBar.new()
			pb.show_percentage = false
			pb.max_value = float(pr[2])
			pb.value = float(pr[1])
			pb.custom_minimum_size = Vector2(0, 8)
			_bar_style(pb, UiKit.grade_color(pr[3]))
			right.add_child(pb)
	else:
		right.add_child(UiKit.wrap_label(tr("ui.pity_only_advanced"), Palette.TEXT_DIM))
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(spacer)
	right.add_child(UiKit.wrap_label(tr("ui.summon_help"), Palette.TEXT_DIM))
	var cost: Dictionary = Summon.COST[summon_kind]
	var pulls := UiKit.hrow()
	for count in [1, TEN_PULL]:
		var parts: PackedStringArray = []
		var ok := true
		for cur in cost:
			parts.append("%s %d" % [tr("res." + str(cur)), int(cost[cur]) * count])
			ok = ok and state.coin(cur) >= int(cost[cur]) * count
		var b := UiKit.button("%s\n%s" % [tr("ui.pull_one") if count == 1 else tr("ui.pull_ten"), ", ".join(parts)],
			do_summon.bind(summon_kind, count), not ok)
		b.set_meta("kind", summon_kind)
		b.set_meta("count", count)
		b.custom_minimum_size = Vector2(0, 64)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if count == TEN_PULL:
			UiKit.primary(b)
		pulls.add_child(b)
	right.add_child(pulls)


func _bar_style(pb: ProgressBar, col: Color) -> void:
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("#0b0f1d")
	var fg := StyleBoxFlat.new()
	fg.bg_color = col
	pb.add_theme_stylebox_override("background", bg)
	pb.add_theme_stylebox_override("fill", fg)


func do_summon(kind: String, count: int = 1) -> int:
	var r := state.summon_many(kind, count, rng)
	if r["error"] != GameState.OK:
		return say_code(int(r["error"]))
	var results: Array = r["results"]
	last_summon = results[results.size() - 1]
	say("msg.summoned")
	_rebuild_summon_page()
	refresh()
	_popups.append({"title": tr("ui.summon_result") if count == 1 else tr("ui.summon_ten_result"), "lines": [],
		"kind": "summon", "data": results})
	if _popups.size() == 1:
		_show_next_popup()
	return GameState.OK


func summon_result_count() -> int:
	return _summon_cards if has_popup() and str(_popups[0].get("kind", "")) == "summon" else 0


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
	_fleet_rows(list)


func _escort_name(index: int) -> String:
	if index < 0 or index >= state.fleet.size():
		return ""
	return tr(str(state.escort_defs.get(str(state.fleet[index]["id"]), {}).get("name_key", "")))


# Escorts in the shipyard (galaxy_design.md 6-1): owned ones with row and repair, then those for sale.
func _fleet_rows(list: VBoxContainer) -> void:
	if state.escort_defs.is_empty():
		return
	var t := now()
	list.add_child(HSeparator.new())
	list.add_child(UiKit.label(tr("ui.fleet_title") % [state.fleet.size(), state.escort_slots()], Palette.SELECT))
	list.add_child(UiKit.wrap_label(tr("ui.fleet_help"), Palette.TEXT_DIM))
	var mrow := UiKit.hrow()
	var msb := UiKit.button(tr("ui.medal_shop_btn") % state.medals(), open_page.bind("medals"))
	msb.set_meta("medal_shop", true)
	mrow.add_child(msb)
	mrow.add_child(UiKit.label(tr("ui.repair_kits") % int(state.progress.get("repair_kits", 0)), Palette.TEXT_DIM))
	list.add_child(mrow)
	if state.escort_slots() == 0:
		list.add_child(UiKit.label(tr("ui.fleet_none_slot"), Palette.GLOW))
	for i in state.fleet.size():
		var e: Dictionary = state.fleet[i]
		var d: Dictionary = state.escort_defs.get(str(e["id"]), {})
		var h := UiKit.hrow()
		var l := UiKit.label("%s [%s] %d · %s" % [tr(str(d.get("name_key", ""))), tr(KIND_KEYS.get(str(d.get("kind", "")), "ui.none")),
			int(d.get("power", 0)), tr(ROW_KEYS.get(str(e["row"]), "ui.row.front"))])
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		var status := tr("ui.fleet_ready")
		if str(e.get("out", "")) != "":
			status = tr("ui.fleet_out")
		elif int(e.get("repair", 0)) > t:
			status = tr("ui.fleet_damaged") % MainScreenModel.format_duration(int(e["repair"]) - t)
		h.add_child(UiKit.label(status, Palette.TEXT_DIM))
		var other := "back" if str(e["row"]) == "front" else "front"
		var rb := UiKit.button(tr("ui.fleet_row_toggle") % tr(ROW_KEYS[other]), set_escort_row.bind(i, other))
		rb.set_meta("escort_row", i)
		h.add_child(rb)
		if int(e.get("repair", 0)) > t and str(e.get("out", "")) == "":
			var cost := FleetRules.repair_cost(int(e["repair"]) - t)
			var fb := UiKit.button(tr("ui.fleet_repair") % _mixed_cost_text(cost), repair_escort.bind(i))
			fb.set_meta("escort_repair", i)
			h.add_child(fb)
			if int(state.progress.get("repair_kits", 0)) > 0:
				var kb := UiKit.button(tr("ui.use_kit"), use_repair_kit.bind(i))
				kb.set_meta("escort_kit", i)
				h.add_child(kb)
		list.add_child(h)
	var ids: Array = state.escort_defs.keys()
	ids.sort()
	for id in ids:
		var d: Dictionary = state.escort_defs[id]
		if int(d.get("chapter", 1)) > state.layout.chapter:
			continue
		var h := UiKit.hrow()
		var l := UiKit.label("%s [%s] %s %d" % [tr(str(d["name_key"])), tr(KIND_KEYS.get(str(d["kind"]), "ui.none")), tr("ui.stat_power"),
			int(d["power"])], Palette.TEXT_DIM)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		var b := UiKit.button(tr("ui.fleet_buy") % [tr(str(d["name_key"])), _mixed_cost_text(d["cost"])], buy_escort.bind(str(id)),
			state.fleet.size() >= state.escort_slots())
		b.custom_minimum_size = Vector2(280, 0)
		b.set_meta("escort_buy", str(id))
		h.add_child(b)
		list.add_child(h)


func buy_escort(id: String) -> int:
	var err := state.buy_escort(id)
	if err != GameState.OK:
		return say_code(err)
	say("msg.escort_bought", [tr(str(state.escort_defs[id]["name_key"]))])
	_rebuild_shipyard_page()
	refresh()
	return GameState.OK


func set_escort_row(index: int, row: String) -> int:
	var err := state.set_escort_row(index, row)
	if err == GameState.OK:
		_rebuild_shipyard_page()
	return err


func repair_escort(index: int) -> int:
	var err := state.repair_escort(index, now())
	if err != GameState.OK:
		return say_code(err)
	say("msg.escort_repaired", [_escort_name(index)])
	_rebuild_shipyard_page()
	refresh()
	return GameState.OK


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
	var base := OutfitRules.part_base(id)
	var def: Dictionary = state.item_defs.get(id, state.part_defs.get(base, {}))
	var name := tr(str(def.get("name_key", id)))
	return name if OutfitRules.part_tier(id) <= 1 else tr("ui.part_tier_name") % [name, OutfitRules.part_tier(id)]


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
	var gb := UiKit.primary(UiKit.button(tr("ui.gear_pick"), open_gear.bind("")))
	gb.set_meta("open_gear", true)
	list.add_child(gb)


func craft_item(item_id: String) -> int:
	var err := state.craft(item_id)
	if page == "gear":
		_rebuild_gear_page()
	else:
		_rebuild_storage_page()
	if err != GameState.OK:
		return say_code(err)
	say("msg.crafted")
	_queue_item_popup(item_id, 1, tr("ui.item_from_workshop"))
	return GameState.OK


func pick_equip_crew(crew_id: String) -> void:
	equip_crew = crew_id
	gear_preview = {}
	_rebuild_gear_page()


func equip_slot(slot: String, item_id: String) -> int:
	var err := state.equip_item(equip_crew, slot, item_id)
	gear_preview.erase(slot)
	_rebuild_gear_page()
	if err != GameState.OK:
		return say_code(err)
	_structure_changed("msg.equipped")
	return GameState.OK


func unequip_slot(slot: String) -> int:
	state.unequip_item(equip_crew, slot)
	_rebuild_gear_page()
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
				if (OutfitRules.MEDAL_PAINTS.get(ch, []) as Array).has(i):
					text += " (%s)" % tr("ui.medal_only")
				else:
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
		var mount := str(state.part_defs.get(OutfitRules.part_base(state.outfit.parts[i]), {}).get("mount", ""))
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
		var medal_part := str(def.get("source", "shop")) == "medal"
		var bb := UiKit.button(tr("ui.medal_only") if medal_part else "%s %s" % [tr("ui.buy"), _mixed_cost_text(state.part_cost(id))],
			buy_part.bind(id), medal_part)
		bb.set_meta("part_buy", id)
		bb.custom_minimum_size = Vector2(380, 0)
		h.add_child(bb)
		var mb := UiKit.button(tr("ui.mount"), mount_part.bind(id), state.outfit.available(id) < 1)
		mb.set_meta("part_mount", id)
		h.add_child(mb)
		list.add_child(h)
	_merge_rows(list)


# Workshop merge (parts_props_design.md 1-4): owned stacks, tier 2+ mount buttons, "can merge" tag and the merge button.
func _merge_rows(list: VBoxContainer) -> void:
	list.add_child(UiKit.label(tr("ui.merge_title") % state.workshop_level(), Palette.SELECT))
	var any := false
	for st in state.part_stacks():
		any = true
		var key := str(st["key"])
		var tier := int(st["tier"])
		var def: Dictionary = state.part_defs[str(st["base"])]
		var h := UiKit.hrow()
		var nl := UiKit.label("%s x%d" % [_item_name(key), int(st["free"])])
		nl.add_theme_color_override("font_color", Color(OutfitRules.TIER_COLORS[tier - 1]))
		nl.custom_minimum_size = Vector2(300, 0)
		h.add_child(nl)
		var v := OutfitRules.part_value(def, tier)
		var info := tr("part.fx." + str(def["effect"])) % (int(v) if v >= 1.0 else int(round(v * 100.0)))
		if tier < OutfitRules.TIER_MAX:
			var nv := OutfitRules.part_value(def, tier + 1)
			info += "  →  " + tr("part.fx." + str(def["effect"])) % (int(nv) if nv >= 1.0 else int(round(nv * 100.0)))
		var il := UiKit.label(info, Palette.TEXT_DIM)
		il.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(il)
		var err := state.can_merge_part(key)
		if tier < OutfitRules.TIER_MAX:
			var mg := UiKit.button(tr("ui.merge") % [tier + 1, _mixed_cost_text(OutfitRules.MERGE_COST[tier + 1])],
				merge_part.bind(key), err != GameState.OK)
			mg.set_meta("part_merge", key)
			mg.custom_minimum_size = Vector2(380, 0)
			mg.tooltip_text = tr("ui.merge_rule") % [int(OutfitRules.MERGE_CHAPTER[tier + 1]), tier + 1]
			h.add_child(UiKit.primary(mg) if err == GameState.OK else mg)
		if tier >= 2:
			var mb := UiKit.button(tr("ui.mount"), mount_part.bind(key), int(st["free"]) < 1)
			mb.set_meta("part_mount", key)
			h.add_child(mb)
		list.add_child(h)
	if not any:
		list.add_child(UiKit.label(tr("ui.merge_none"), Palette.TEXT_DIM))


func merge_part(key: String) -> int:
	var err := state.merge_part(key)
	_rebuild_exterior_page()
	if err != GameState.OK:
		return say_code(err)
	say("msg.part_merged", [_item_name(OutfitRules.part_key(OutfitRules.part_base(key), OutfitRules.part_tier(key) + 1))])
	return GameState.OK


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
		var off := state.deco_discount(str(d["style"]))
		if d["source"] == "shop" and off > 0.0:  # managed-system discount (galaxy_extras_design.md 1)
			var tag := UiKit.label(tr("ui.deco_off") % [int(round(off * 100.0)), int(state.deco_base_price(str(d["deco_id"])))],
				Palette.OK)
			tag.set_meta("deco_off", d["deco_id"])
			h.add_child(tag)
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


# Framed popup (art_design.md 9-1): title row, body by kind, wide gold confirm bar.
func _show_next_popup() -> void:
	var p: Dictionary = _popups[0]
	var kind := str(p.get("kind", "text"))
	var shade := ColorRect.new()
	shade.set_meta("popup", true)
	shade.color = Color(0.01, 0.02, 0.05, 0.72)
	shade.size = Vector2(VIEW_W, VIEW_H)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay.add_child(shade)
	var w := 760.0 if kind == "summon" and (p["data"] as Array).size() > 1 else 560.0
	var holder := Control.new()
	holder.position = Vector2((VIEW_W - w) / 2.0, 70 if kind == "summon" else 110)
	shade.add_child(holder)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiKit.frame_box(Palette.BG_MID, 16))
	panel.custom_minimum_size = Vector2(w, 0)
	holder.add_child(panel)
	var box := UiKit.vlist()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	var head := UiKit.hrow()
	var title := UiKit.label(p["title"], Palette.SELECT)
	title.add_theme_font_override("font", _font(FONT_TITLE))
	title.add_theme_font_size_override("font_size", FONT_TITLE_SIZE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var x := UiKit.button("X", close_popup)
	x.custom_minimum_size = Vector2(36, 0)
	head.add_child(x)
	box.add_child(head)
	box.add_child(HSeparator.new())
	_summon_cards = 0
	match kind:
		"summon":
			_popup_summon(box, p["data"])
		"item":
			_popup_item(box, p["data"])
		"collect":
			_popup_collect(box, p["data"])
		"ending":
			_popup_ending(box, p["lines"])
		"warp":
			_popup_warp(box, p["lines"])
		"voyage_log":
			_popup_voyage_log(box, p["lines"])
		_:
			for line in p["lines"]:
				box.add_child(UiKit.wrap_label(str(line)))
	var ok := UiKit.primary(UiKit.button(tr("ui.confirm"), close_popup))
	ok.custom_minimum_size = Vector2(0, 46)
	box.add_child(ok)
	var rv := UiFrame.Rivets.new()
	holder.add_child(rv)
	panel.resized.connect(func() -> void: rv.size = panel.size)
	rv.size = panel.get_combined_minimum_size()


func _popup_summon(box: VBoxContainer, results: Array) -> void:
	_summon_cards = results.size()
	_summon_card_nodes = []
	var single := results.size() == 1
	var card_size := Vector2(216, 320) if single else Vector2(124, 184)
	var grid := GridContainer.new()
	grid.columns = 1 if single else 5
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(grid)
	var new_count := 0
	for idx in summon_flip_order(results):
		var r: Dictionary = results[idx]
		var card := CardView.crew(state.crew_defs.get(r["crew_id"], {}))
		card.set_card_size(card_size)
		card.face_up = false
		card.charge = int(r["grade"]) >= 4
		if r["duplicate"]:
			card.tag_text = tr("ui.summon_piece") % int(r["shards"])
			card.tag_color = UiFrame.DIM
		else:
			card.tag_text = tr("ui.summon_new")
			new_count += 1
		card.set_meta("summon_card", r["crew_id"])
		card.clicked.connect(_on_summon_card)
		grid.add_child(card)
		_summon_card_nodes.append(card)
	var hint := UiKit.label(tr("ui.summon_tap_hint"), Palette.TEXT_DIM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(hint)
	var fa := UiKit.button(tr("ui.summon_flip_all"), summon_flip_all)
	fa.set_meta("flip_all", true)
	fa.custom_minimum_size = Vector2(0, 40)
	box.add_child(fa)
	if not single:
		box.add_child(UiKit.label(tr("ui.summon_ten_note") % new_count, Palette.TEXT_DIM))


# Lowest grade first so the best card is turned last (card_design.md 5). Stable for equal grades.
static func summon_flip_order(results: Array) -> Array:
	var idx: Array = range(results.size())
	idx.sort_custom(func(a: int, b: int) -> bool:
		var ga := int(results[a]["grade"])
		var gb := int(results[b]["grade"])
		return ga < gb or (ga == gb and a < b))
	return idx


func _on_summon_card(card: CardView) -> void:
	if not card.face_up:
		card.flip()
	else:
		show_card_detail(card)


# Turns every face-down card, low grade first. animate false turns them at once (tests, skip).
func summon_flip_all(animate: bool = true) -> void:
	var k := 0
	for c in _summon_card_nodes:
		var card := c as CardView
		if card == null or not is_instance_valid(card) or card.face_up:
			continue
		if animate and is_inside_tree():
			get_tree().create_timer(0.12 * k).timeout.connect(card.flip)
		else:
			card.flip(false)
		k += 1


func summon_face_up_count() -> int:
	var n := 0
	for c in _summon_card_nodes:
		if is_instance_valid(c) and (c as CardView).face_up:
			n += 1
	return n


func summon_card_grades() -> Array:
	var out: Array = []
	for c in _summon_card_nodes:
		if is_instance_valid(c):
			out.append((c as CardView).grade())
	return out


# Large card over everything; a tap closes it (card_design.md 5-7).
func show_card_detail(card: CardView) -> void:
	var shade := ColorRect.new()
	shade.set_meta("popup", true)
	shade.set_meta("card_detail", true)
	shade.color = Color(0.0, 0.0, 0.02, 0.9)
	shade.size = Vector2(VIEW_W, VIEW_H)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay.add_child(shade)
	var big := CardView.crew(card.def, card.look) if card.kind == "crew" else CardView.item(card.def, card.count)
	big.set_card_size(Vector2(300, 444))
	big.position = Vector2((VIEW_W - 300) / 2.0, 96)
	big.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.add_child(big)
	var l := UiKit.label(tr("ui.card_tap_close"), Palette.TEXT_DIM)
	l.position = Vector2((VIEW_W - 300) / 2.0, 552)
	l.size = Vector2(300, 24)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shade.add_child(l)
	shade.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			close_card_detail())


func close_card_detail() -> void:
	for ch in _overlay.get_children():
		if ch.has_meta("card_detail"):
			_overlay.remove_child(ch)
			ch.queue_free()


func has_card_detail() -> bool:
	for ch in _overlay.get_children():
		if ch.has_meta("card_detail"):
			return true
	return false


# data: {id, count, from}
func _popup_item(box: VBoxContainer, d: Dictionary) -> void:
	if str(d.get("from", "")) != "":
		box.add_child(UiKit.label(str(d["from"]), Palette.TEXT_DIM))
	var card := CardView.item(state.item_defs.get(str(d["id"]), {}), int(d["count"]))
	card.set_card_size(Vector2(170, 252))
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card.set_meta("item_card", str(d["id"]))
	card.clicked.connect(show_card_detail)
	box.add_child(card)
	var note := UiKit.label(tr("ui.item_into_storage") % int(d["count"]), Palette.TEXT_DIM)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(note)


# data: {id: BigNum or int}
func _popup_collect(box: VBoxContainer, gains: Dictionary) -> void:
	if gains.is_empty():
		box.add_child(UiKit.label(tr("ui.collect_none"), Palette.TEXT_DIM))
	var cards := HFlowContainer.new()
	cards.add_theme_constant_override("h_separation", 8)
	cards.add_theme_constant_override("v_separation", 8)
	for id in gains:
		if not state.item_defs.has(id):
			continue
		var v0 = gains[id]
		var card := CardView.item(state.item_defs[id], int(v0.to_float()) if v0 is BigNum else int(v0))
		card.set_card_size(Vector2(80, 118))
		card.set_meta("item_card", str(id))
		card.clicked.connect(show_card_detail)
		cards.add_child(card)
	if cards.get_child_count() > 0:
		box.add_child(cards)
	for id in gains:
		if state.item_defs.has(id):
			continue
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", UiKit.box(Palette.HULL_MID, Palette.HULL_MID, 6))
		var h := UiKit.hrow()
		row.add_child(h)
		var is_item: bool = state.item_defs.has(id)
		var nl := UiKit.label(_item_name(id) if is_item else tr("res." + str(id)))
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(nl)
		var v = gains[id]
		h.add_child(UiKit.label("+" + (v.format() if v is BigNum else str(int(v))), Palette.OK))
		box.add_child(row)


func _queue_item_popup(item_id: String, count: int, from: String) -> void:
	_popups.append({"title": tr("ui.item_get"), "lines": [], "kind": "item",
		"data": {"id": item_id, "count": count, "from": from}})
	if _popups.size() == 1:
		_show_next_popup()


func collect_all() -> int:
	var gains := state.collect_all(now())
	_popups.append({"title": tr("ui.collect_title"), "lines": [], "kind": "collect", "data": gains})
	if _popups.size() == 1:
		_show_next_popup()
	refresh()
	if page == "crew":
		_rebuild_crew_page()
	return GameState.OK


# Framed item icon with count and name (item acquired popup, gear rows).
class ItemTile extends Control:
	var item: Dictionary = {}
	var count := 0
	var item_name := ""

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), UiFrame.NAVY_DEEP)
		var g := int(item.get("grade", 1))
		draw_rect(Rect2(Vector2.ZERO, size), UiKit.grade_color(g), false, 2)
		UiFrame.rivets(self, Rect2(Vector2.ZERO, size))
		var kind := str(item.get("slot", "material"))
		var small := size.x < 100.0
		UiFrame.icon(self, kind if kind != "" else "material", Vector2(size.x * 0.5, size.y * (0.42 if small else 0.34)),
			size.x * (0.22 if small else 0.17), UiKit.grade_color(g))
		if small:
			UiFrame.text(self, Vector2(0, size.y - 6), "x%d" % count, 14, UiFrame.DIM, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 6)
			return
		UiFrame.text(self, Vector2(0, size.y * 0.72), "x%d" % count, 24, UiFrame.CREAM, HORIZONTAL_ALIGNMENT_CENTER, size.x)
		UiFrame.text(self, Vector2(0, size.y * 0.9), item_name, 16, UiFrame.DIM, HORIZONTAL_ALIGNMENT_CENTER, size.x)


# ---------------------------------------------------------------- crew page (art_design.md 9-2 #1)

func _rebuild_crew_page() -> void:
	var body: HBoxContainer = _page_lists["crew"]
	UiKit.clear(body)
	var rows := MainScreenModel.crew_rows(state)
	if crew_pick.is_empty() or not state.crew_roster.has(crew_pick):
		crew_pick = str(rows[0]["crew_id"]) if not rows.is_empty() else ""
	var left := UiKit.vlist()
	left.add_theme_constant_override("separation", 6)
	left.custom_minimum_size = Vector2(800, 0)
	left.size_flags_horizontal = Control.SIZE_FILL
	body.add_child(left)
	left.add_child(UiKit.label(tr("ui.crew_count") % state.crew_roster.size(), Palette.SELECT))
	var sl := UiKit.scroll_list()
	sl[1].add_theme_constant_override("separation", 6)
	left.add_child(sl[0])
	for c in rows:
		var r := UiFrame.CrewRow.new()
		var def: Dictionary = state.crew_defs.get(c["crew_id"], {})
		r.look = CrewArt.look_for(def)
		r.look["gear"] = CrewArt.gear_look(state.outfit.equipped(c["crew_id"]), state.item_defs)
		r.grade = int(c["grade"])
		r.crew_name = tr(c["name_key"])
		r.role_text = tr("role." + str(c["role"]))
		r.role_color = CrewArt.role_color(str(c["role"]))
		r.level = int(c["level"])
		r.status_text = tr("status." + str(c["status"]))
		r.status_color = UiFrame.STATUS_COLORS.get(str(c["status"]), UiFrame.GOLD)
		r.detail = _crew_doing(c)
		r.exp_ratio = float(c["exp"]) / maxf(float(c["exp_next"]), 1.0)
		r.picked = c["crew_id"] == crew_pick
		r.setup()
		r.set_meta("crew_row", c["crew_id"])
		r.pressed.connect(pick_crew.bind(c["crew_id"]))
		sl[1].add_child(r)
	var bottom := UiKit.hrow()
	var tally := _tally_text()
	var cb := UiKit.button(tr("ui.collect_all") + ("\n" + tally if tally != "" else ""), collect_all)
	cb.set_meta("collect_all", true)
	cb.custom_minimum_size = Vector2(0, 54)
	cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(cb)
	var rb := UiKit.primary(UiKit.button(tr("ui.recruit"), open_page.bind("summon")))
	rb.set_meta("recruit", true)
	rb.custom_minimum_size = Vector2(0, 54)
	rb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(rb)
	left.add_child(bottom)
	body.add_child(_crew_card())


func _crew_doing(c: Dictionary) -> String:
	match str(c["status"]):
		"room":
			var m := state.layout.get_module(int(c["location"]))
			return tr("ui.crew_doing_room") % tr(str(m["def"].get("name_key", ""))) if not m.is_empty() else ""
		"mission":
			return tr("ui.crew_doing_mission")
	return tr("ui.crew_doing_idle")


func _tally_text() -> String:
	var parts: PackedStringArray = []
	for id in state.gain_tally:
		var v = state.gain_tally[id]
		if v is BigNum and not v.is_zero() and parts.size() < 3:
			parts.append("%s +%s" % [tr("res." + str(id)), v.format()])
	return "  ".join(parts)


func _crew_card() -> Control:
	var card := UiKit.vlist()
	card.add_theme_constant_override("separation", 6)
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if crew_pick.is_empty():
		return card
	var def: Dictionary = state.crew_defs.get(crew_pick, {})
	var g := int(def.get("grade", 1))
	var head := UiKit.hrow()
	var nl := UiKit.label("%s  %s" % [tr(str(def.get("name_key", crew_pick))), UiKit.stars(g)])
	nl.add_theme_color_override("font_color", UiKit.grade_color(g))
	nl.add_theme_font_override("font", _font(FONT_TITLE))
	nl.add_theme_font_size_override("font_size", FONT_TITLE_SIZE)
	nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(nl)
	head.add_child(UiKit.label(tr("status." + state.crew_status(crew_pick)), Palette.OK))
	card.add_child(head)
	var look := CrewArt.look_for(def)
	look["gear"] = CrewArt.gear_look(state.outfit.equipped(crew_pick), state.item_defs)
	var cv := CardView.crew(def, look)
	cv.set_card_size(Vector2(156, 230))
	cv.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cv.set_meta("crew_card", crew_pick)
	cv.clicked.connect(show_card_detail)
	card.add_child(cv)
	var bonus := OutfitRules.gear_bonus(state.outfit.equipped(crew_pick), state.item_defs)
	var lvl := state.crew_roster.level(crew_pick)
	var stats := [[tr("ui.stat_power"), str(int(round(state.crew_card_power(crew_pick))))],
		[tr("ui.stat_work"), "+%d%%" % int(round(float(bonus["work"]) * 100.0))],
		[tr("ui.stat_level"), "Lv.%d  %d / %d" % [lvl, state.crew_roster.get_exp(crew_pick), CrewRoster.exp_to_next(lvl)]]]
	for st in stats:
		var row := UiKit.hrow()
		var l := UiKit.label(st[0], Palette.TEXT_DIM)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		row.add_child(UiKit.label(st[1]))
		card.add_child(row)
	var worn := state.outfit.equipped(crew_pick)
	var slots := UiKit.hrow()
	for slot in OutfitRules.SLOTS:
		var id := str(worn.get(slot, ""))
		var sl := UiKit.label("%s\n%s" % [tr("slot." + slot), _item_name(id) if id != "" else tr("ui.empty_slot")],
			Palette.TEXT if id != "" else Palette.TEXT_DIM)
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sl.clip_text = true
		slots.add_child(sl)
	card.add_child(slots)
	var btns := UiKit.hrow()
	var ib := UiKit.button(tr("ui.crew_info"), show_crew_info.bind(crew_pick))
	ib.set_meta("crew_info", crew_pick)
	ib.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ib.custom_minimum_size = Vector2(0, 54)
	btns.add_child(ib)
	var gb := UiKit.primary(UiKit.button(tr("ui.gear_pick"), open_gear.bind(crew_pick)))
	gb.set_meta("open_gear", crew_pick)
	gb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gb.custom_minimum_size = Vector2(0, 54)
	btns.add_child(gb)
	card.add_child(btns)
	return card


func pick_crew(crew_id: String) -> void:
	crew_pick = crew_id
	_rebuild_crew_page()


# ---------------------------------------------------------------- gear page (art_design.md 9-2 #5)

func open_gear(crew_id: String) -> void:
	if crew_id != "":
		equip_crew = crew_id
	gear_preview = {}
	open_page("gear")


func _rebuild_gear_page() -> void:
	if page != "gear":
		return
	var body: HBoxContainer = _page_lists["gear"]
	UiKit.clear(body)
	var ids: Array = state.crew_roster.ids()
	if equip_crew.is_empty() or not state.crew_roster.has(equip_crew):
		equip_crew = ids[0] if not ids.is_empty() else ""
	if equip_crew.is_empty():
		return
	var left := UiKit.vlist()
	left.add_theme_constant_override("separation", 6)
	left.custom_minimum_size = Vector2(500, 0)
	body.add_child(left)
	var strip := UiKit.hrow()
	for crew_id in ids:
		var def: Dictionary = state.crew_defs.get(crew_id, {})
		var b := Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(64, 64)
		b.tooltip_text = tr(str(def.get("name_key", crew_id)))
		b.set_meta("equip_crew", crew_id)
		b.pressed.connect(pick_equip_crew.bind(crew_id))
		var port := UiFrame.Porthole.make(CrewArt.look_for(def), int(def.get("grade", 1)), UiKit.c(Palette.BG_MID), 62,
			crew_id == equip_crew)
		b.add_child(port)
		strip.add_child(b)
	var sc := ScrollContainer.new()
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size = Vector2(0, 78)
	sc.add_child(strip)
	left.add_child(sc)
	var mid := UiKit.hrow()
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(mid)
	var slot_col := UiKit.vlist()
	slot_col.custom_minimum_size = Vector2(120, 0)
	mid.add_child(slot_col)
	var worn := state.outfit.equipped(equip_crew)
	var look_now := worn.duplicate()
	for slot in gear_preview:
		look_now[slot] = gear_preview[slot]
	for slot in OutfitRules.SLOTS:
		var id := str(look_now.get(slot, ""))
		var sb := UiKit.button("%s\n%s" % [tr("slot." + slot), UiKit.stars(int(state.item_defs.get(id, {}).get("grade", 1))) if id != "" else "-"],
			set_gear_slot.bind(slot))
		sb.set_meta("gear_slot", slot)
		sb.custom_minimum_size = Vector2(0, 90)
		if slot == gear_slot:
			sb.add_theme_color_override("font_color", UiKit.c(Palette.SELECT))
		slot_col.add_child(sb)
	var stage := UiFrame.Stage.new()
	var def0: Dictionary = state.crew_defs.get(equip_crew, {})
	stage.look = CrewArt.look_for(def0)
	stage.look["gear"] = CrewArt.gear_look(look_now, state.item_defs)
	stage.art_scale = 4.6
	stage.ray_color = UiKit.grade_color(int(def0.get("grade", 1)))
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.add_child(stage)
	var name_l := UiKit.label("%s  Lv.%d" % [tr(str(def0.get("name_key", equip_crew))), state.crew_roster.level(equip_crew)])
	name_l.position = Vector2(10, 6)
	stage.add_child(name_l)
	var now_p := int(round(state.crew_card_power(equip_crew)))
	var new_p := int(round(gear_preview_power()))
	var pw := UiKit.hrow()
	var pl := UiKit.label(tr("ui.gear_power_change") % [now_p, new_p])
	pl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pw.add_child(pl)
	var dp := new_p - now_p
	pw.add_child(UiKit.label(("+%d" % dp) if dp > 0 else str(dp), Palette.OK if dp > 0 else (Palette.WARN if dp < 0 else Palette.TEXT_DIM)))
	left.add_child(pw)
	var best := UiKit.button(tr("ui.gear_best"), equip_best_gear)
	best.set_meta("gear_best", true)
	left.add_child(best)
	# right: items of the picked slot
	var right := UiKit.vlist()
	right.add_theme_constant_override("separation", 6)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(right)
	var cur := str(worn.get(gear_slot, ""))
	var cur_def: Dictionary = state.item_defs.get(cur, {})
	var ws := state.workshop_level()
	var sl := UiKit.scroll_list()
	sl[1].add_theme_constant_override("separation", 6)
	right.add_child(sl[0])
	for id in state.item_defs:
		var d: Dictionary = state.item_defs[id]
		if str(d.get("kind", "")) != "equipment" or str(d.get("slot", "")) != gear_slot:
			continue
		var row := Button.new()
		row.focus_mode = Control.FOCUS_NONE
		row.custom_minimum_size = Vector2(0, 78)
		var picked: bool = gear_preview.get(gear_slot, "") == id
		var rs := UiKit.box(Palette.HULL_DARK, Palette.OUTLINE, 6)
		if picked:
			rs.bg_color = UiFrame.ROW_SEL
			rs.border_color = UiKit.c(Palette.SELECT)
		for st in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
			row.add_theme_stylebox_override(st, rs)
		row.set_meta("preview_item", id)
		row.pressed.connect(preview_item.bind(id))
		var h := UiKit.hrow()
		h.set_anchors_preset(Control.PRESET_FULL_RECT)
		h.offset_left = 8
		h.offset_right = -8
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(h)
		var tile := ItemTile.new()
		tile.item = d
		tile.count = state.outfit.owned(id)
		tile.custom_minimum_size = Vector2(62, 62)
		tile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(tile)
		var nm := UiKit.label("%s\n%s" % [_item_name(id), UiKit.stars(int(d["grade"]))])
		nm.add_theme_color_override("font_color", UiKit.grade_color(int(d["grade"])))
		nm.custom_minimum_size = Vector2(220, 0)
		h.add_child(nm)
		var dv := float(d.get("power", 0.0)) + float(d.get("work", 0.0)) - float(cur_def.get("power", 0.0)) - float(cur_def.get("work", 0.0))
		var diff := "=" if absf(dv) < 0.001 else ("\u25b2 +%d%%" % int(round(dv * 100.0)) if dv > 0.0 else "\u25bc %d%%" % int(round(dv * 100.0)))
		var ef := UiKit.label("%s\n%s" % [_gear_effect(d), diff], Palette.OK if dv > 0.001 else (Palette.WARN if dv < -0.001 else Palette.TEXT_DIM))
		ef.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(ef)
		h.add_child(UiKit.label("%s %d" % [tr("ui.owned"), state.outfit.owned(id)], Palette.TEXT_DIM))
		var act: Button
		if id == cur:
			act = UiKit.button(tr("ui.unequip"), unequip_slot.bind(gear_slot))
			act.set_meta("unequip_slot", gear_slot)
			h.add_child(UiKit.label(tr("ui.equipped_tag"), Palette.SELECT))
		elif state.outfit.available(id) > 0:
			act = UiKit.button(tr("ui.equip"), equip_slot.bind(gear_slot, id))
			act.set_meta("equip_item", id)
			if picked:
				UiKit.primary(act)
		else:
			var need := int(d["craft"]["workshop_level"])
			act = UiKit.button(tr("ui.craft"), craft_item.bind(id), ws < need)
			act.tooltip_text = "%s\n%s" % [_mixed_cost_text(state.craft_cost(id)), tr("ui.need_workshop") % need]
			act.set_meta("craft_item", id)
		act.custom_minimum_size = Vector2(110, 46)
		act.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(act)
		sl[1].add_child(row)
	var apply := UiKit.primary(UiKit.button(tr("ui.gear_apply"), apply_gear_preview, gear_preview.is_empty()))
	apply.set_meta("apply_preview", true)
	apply.custom_minimum_size = Vector2(0, 50)
	right.add_child(apply)


func set_gear_slot(slot: String) -> void:
	gear_slot = slot
	_rebuild_gear_page()


func preview_item(item_id: String) -> void:
	var slot := str(state.item_defs.get(item_id, {}).get("slot", ""))
	if slot == "":
		return
	gear_preview[slot] = item_id
	_rebuild_gear_page()


func gear_preview_power() -> float:
	return state.crew_card_power(equip_crew, gear_preview)


func apply_gear_preview() -> int:
	var err := GameState.OK
	for slot in gear_preview.duplicate():
		err = state.equip_item(equip_crew, slot, gear_preview[slot])
		if err != GameState.OK:
			break
	gear_preview = {}
	_rebuild_gear_page()
	if err != GameState.OK:
		return say_code(err)
	_structure_changed("msg.equipped")
	return GameState.OK


func equip_best_gear() -> int:
	var err := state.equip_best(equip_crew)
	gear_preview = {}
	_rebuild_gear_page()
	if err != GameState.OK:
		return say_code(err)
	_structure_changed("msg.equipped")
	return GameState.OK


# ---------------------------------------------------------------- bottom tab count tags

func menu_badge(page_name: String) -> int:
	match page_name:
		"crew":
			var n := 0
			for id in state.crew_roster.ids():
				if state.crew_status(id) == "idle":
					n += 1
			return n
		"mission":
			var ready := 0
			for r in MainScreenModel.active_rows(state, now()):
				if r["ready"]:
					ready += 1
			return ready
		"voyage":
			return maxi(int(state.progress.get("voyages", 0)) - _voyages_seen, 0) if page != "voyage" else 0
	return 0


func _refresh_badges() -> void:
	for b in _menu_buttons:
		var n := menu_badge(str(b.get_meta("page", "")))
		var txt := "" if n <= 0 else ("99+" if n > 99 else str(n))
		if b.badge_text != txt:
			b.badge_text = txt
			b.queue_redraw()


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


# ---------------------------------------------------------------- first 30 minutes guide (onboarding_design.md)

# Once a second: finished steps pay their reward and open the next tabs.
func _refresh_tutorial() -> void:
	_after_tutorial_steps(TutorialRules.advance(state))


func tutorial_ack() -> void:
	_after_tutorial_steps(TutorialRules.advance(state, true))


func tutorial_skip() -> void:
	TutorialRules.skip(state)
	_tut_new.clear()
	say("ui.tut_skipped")
	_update_tutorial()


func _after_tutorial_steps(done: Array) -> void:
	if done.is_empty():
		return
	for st in done:
		var reward := _reward_text(st["reward"])
		say("ui.tut_good", [reward] if reward != "" else [tr("ui.tut_next")])
	if TutorialRules.active(state):
		for p in TutorialRules.opens(state, TutorialRules.step(state)):
			_tut_new[p] = true
	elif TutorialRules.step(state) == TutorialRules.DONE:
		say("ui.tut_done")
	_update_tutorial()


func _reward_text(reward: Dictionary) -> String:
	var parts: PackedStringArray = []
	for id in reward:
		parts.append("%s +%d" % [tr("res." + str(id)), int(reward[id])])
	return " ".join(parts)


# Tab locks, "new" tags, Mochi bubble and the gold ring on the tab to press.
func _update_tutorial() -> void:
	if _tut == null:
		return
	for b in _menu_buttons:
		var pg := str(b.get_meta("page", ""))
		if pg == "":
			continue
		var warp_lk := pg == "warp" and not state.warp_open()
		var lk := not TutorialRules.page_open(state, pg) or warp_lk
		var nt := tr("ui.tut_new") if _tut_new.has(pg) else ""
		if b.locked != lk or b.new_text != nt:
			b.locked = lk
			b.disabled = lk
			b.tooltip_text = (tr("ui.warp_locked") if warp_lk else tr("ui.tut_locked")) if lk else ""
			b.new_text = nt
			b.queue_redraw()
	var on := TutorialRules.active(state)
	_tut.visible = on
	if not on:
		return
	var st := TutorialRules.current(state)
	var cur := TutorialRules.step(state)
	var lines: PackedStringArray = []
	for i in TutorialRules.count(state):
		var s: Dictionary = state.tutorial_steps[i]
		var mark := "v" if i < cur - 1 else (">" if i == cur - 1 else "-")
		var reward := _reward_text(s["reward"])
		lines.append("%s %s%s" % [mark, tr(str(s["text_key"]) + ".title"), "" if reward == "" else "  (" + reward + ")"])
	var target := Rect2()
	var tgt := str(st["target"])
	var idx := MENU_PAGES.find(tgt)
	if idx >= 0 and page != tgt:
		target = Rect2(_menu_buttons[idx].position, _menu_buttons[idx].size)
	_tut.show_step(tr(str(st["text_key"])), str(st["done_when"]) == "ready", cur - 1, TutorialRules.count(state),
		"\n".join(lines), target, page == "" and target.size != Vector2.ZERO)


func get_tutorial_view() -> TutorialView:
	return _tut


func tab_locked(pg: String) -> bool:
	var idx := MENU_PAGES.find(pg)
	return idx >= 0 and _menu_buttons[idx].locked


# ---------------------------------------------------------------- saving (save_cloud_design.md 4)

func attach_game(game: Node) -> void:
	game_node = game
	if game.has_signal("saved_after_action") and not game.saved_after_action.is_connected(show_saved):
		game.saved_after_action.connect(show_saved)
		game.quit_save_failed.connect(show_quit_save_failed)


func show_saved() -> void:
	_saved_left = 1.0
	_saved_label.visible = true


func saved_visible() -> bool:
	return _saved_label.visible


# Close button pressed but the save failed: retry, quit anyway (progress since the last save is lost) or go back.
func show_quit_save_failed(_error: int = 0) -> void:
	if _quit_dialog != null:
		return
	var shade := ColorRect.new()
	shade.color = Color(0.01, 0.02, 0.05, 0.72)
	shade.size = Vector2(VIEW_W, VIEW_H)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)
	_quit_dialog = shade
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiKit.frame_box(Palette.BG_MID, 16))
	panel.custom_minimum_size = Vector2(560, 0)
	panel.position = Vector2((VIEW_W - 560) / 2.0, 220)
	shade.add_child(panel)
	var box := UiKit.vlist()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	box.add_child(UiKit.label(tr("ui.quit_fail_title"), Palette.SELECT))
	box.add_child(UiKit.wrap_label(tr("ui.quit_fail_body")))
	var row := UiKit.hrow()
	row.add_child(UiKit.primary(UiKit.button(tr("ui.quit_retry"), quit_dialog_choose.bind("retry"))))
	row.add_child(UiKit.button(tr("ui.quit_anyway"), quit_dialog_choose.bind("quit")))
	row.add_child(UiKit.button(tr("ui.quit_back"), quit_dialog_choose.bind("back")))
	box.add_child(row)


func quit_dialog_open() -> bool:
	return _quit_dialog != null


func quit_dialog_choose(choice: String) -> void:
	if _quit_dialog != null:
		_quit_dialog.queue_free()
		_quit_dialog = null
	match choice:
		"retry":
			if game_node != null:
				game_node.call("try_quit")   # fails again -> this dialog comes back
		"quit":
			get_tree().quit()


# ---------------------------------------------------------------- voyage log and ending (galaxy_extras_design.md 2)

func mission_key_locked(chapter: int) -> bool:
	for id in state.mission_defs:
		var d: Dictionary = state.mission_defs[id]
		if str(d.get("type", "")) == "boss" and int(d.get("chapter", 0)) == chapter:
			return state.boss_locked(d)
	return false


func voyage_log_lines() -> Array:
	var lines: Array = []
	var top := 1
	for k in GalaxyRules.END_KINDS:
		top = maxi(top, state.end_score(k))
	for k in GalaxyRules.END_KINDS:
		var n := state.end_score(k)
		lines.append("%s  %s  %d" % [tr("end.kind." + k), "|".repeat(int(round(20.0 * n / top))) if n > 0 else "-", n])
	var lean := state.leaning()
	lines.append(tr("ui.end_log_lean") % tr("end.kind." + lean) if lean != "" else tr("ui.end_log_none"))
	lines.append(tr("ui.end_log_help"))
	return lines


func show_voyage_log() -> void:
	_popups.append({"title": tr("ui.end_log"), "lines": voyage_log_lines(), "kind": "voyage_log"})
	if _popups.size() == 1:
		_show_next_popup()


# Act 6 boss beaten with two close leanings: the player picks (a clear leaning is set when the boss is claimed).
func show_ending_choice() -> void:
	_ending_asked = true
	var lines: Array = [tr("ui.ending_pick")]
	for k in state.ending_choices():
		lines.append("%s (%d): %s" % [tr("end.kind." + str(k)), state.end_score(str(k)), tr("end.bonus." + str(k))])
	_popups.append({"title": tr("ui.ending_title"), "lines": lines, "kind": "ending"})
	if _popups.size() == 1:
		_show_next_popup()


func _popup_ending(box: VBoxContainer, lines: Array) -> void:
	for line in lines:
		box.add_child(UiKit.wrap_label(str(line)))
	var row := UiKit.hrow()
	for k in state.ending_choices():
		var b := UiKit.primary(UiKit.button(tr("end.kind." + str(k)), pick_ending.bind(str(k))))
		b.set_meta("ending", str(k))
		row.add_child(b)
	box.add_child(row)


func pick_ending(kind: String) -> int:
	var err := state.choose_ending(kind)
	if err == GameState.OK:
		close_popup()
		_check_ending()   # the scenes, then the ending popup
	return err


# ---------------------------------------------------------------- warp (late_acts_design.md 1)

func _rebuild_warp_page() -> void:
	var list: VBoxContainer = _page_lists["warp"]
	UiKit.clear(list)
	list.add_child(UiKit.wrap_label(tr("ui.warp_help"), Palette.TEXT_DIM))
	var earned := int(state.progress.get("cycle_earned", 0))
	list.add_child(UiKit.label(tr("ui.warp_cycle") % [BigNum.from_float(float(earned)).format(), state.warp_preview()], Palette.SELECT))
	list.add_child(UiKit.label(tr("ui.warp_coords") % [int(state.progress.get("route_coords", 0)),
		int(state.progress.get("coords_total", 0)), state.warp_bonus()], Palette.GLOW))
	list.add_child(UiKit.wrap_label(tr("ui.warp_reset")))
	list.add_child(UiKit.wrap_label(tr("ui.warp_keep"), Palette.TEXT_DIM))
	var wb := UiKit.primary(UiKit.button(tr("ui.warp_go") % state.warp_preview(), ask_warp, not state.warp_open()))
	wb.set_meta("warp_go", true)
	list.add_child(wb)
	list.add_child(HSeparator.new())
	list.add_child(UiKit.label(tr("ui.warp_research"), Palette.SELECT))
	for id in WarpRules.ORDER:
		var lv := state.warp_research(id)
		var mx := int(WarpRules.RESEARCH[id]["max"])
		var h := UiKit.hrow()
		var nl := UiKit.label("%s  %d/%d" % [tr("warp.r." + id), lv, mx])
		nl.custom_minimum_size = Vector2(260, 0)
		h.add_child(nl)
		var info := UiKit.label(tr("warp.r." + id + ".fx"), Palette.TEXT_DIM)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(info)
		var cost := WarpRules.research_cost(id, lv)
		var b := UiKit.button(tr("ui.warp_max") if cost < 0 else tr("ui.warp_buy") % cost, buy_warp_research.bind(id),
			cost < 0 or int(state.progress.get("route_coords", 0)) < cost)
		b.custom_minimum_size = Vector2(200, 0)
		b.set_meta("warp_research", id)
		h.add_child(b)
		list.add_child(h)
	_dm_rows(list)


func buy_warp_research(id: String) -> int:
	var err := state.buy_warp_research(id)
	if err == GameState.OK:
		say("ui.warp_bought", [tr("warp.r." + id)])
	_rebuild_warp_page()
	return err


func ask_warp() -> void:
	_popups.append({"title": tr("ui.page.warp"), "lines": [tr("ui.warp_ask") % state.warp_preview(), tr("ui.warp_reset")],
		"kind": "warp"})
	if _popups.size() == 1:
		_show_next_popup()


func _popup_warp(box: VBoxContainer, lines: Array) -> void:
	for line in lines:
		box.add_child(UiKit.wrap_label(str(line)))
	var row := UiKit.hrow()
	var a := UiKit.primary(UiKit.button(tr("ui.warp_now"), do_warp.bind(false)))
	a.set_meta("warp_now", false)
	row.add_child(a)
	var b := UiKit.button(tr("ui.warp_new_log"), do_warp.bind(true))
	b.set_meta("warp_now", true)
	b.tooltip_text = tr("ui.warp_new_log_help")
	row.add_child(b)
	box.add_child(row)


func do_warp(new_journal: bool) -> int:
	var r := state.warp(now(), new_journal)
	if int(r["error"]) == GameState.OK:
		close_popup()
		say("ui.warp_done", [int(r["coords"])])
		_rebuild_grid()
		_rebuild_panel()
		if page == "warp":
			_rebuild_warp_page()
	return int(r["error"])


# ---------------------------------------------------------------- war medal shop (war_medal_design.md 2-3)

const MEDAL_CATS := ["deco", "paint", "util", "part", "weekly"]


func _rebuild_medal_page() -> void:
	var list: VBoxContainer = _page_lists["medals"]
	UiKit.clear(list)
	var t := now()
	var items := state.medal_items(t)
	list.add_child(UiKit.label(tr("ui.medal_held") % [state.medals(), int(state.progress.get("medals_total", 0))], Palette.GLOW))
	list.add_child(UiKit.wrap_label(tr("ui.medal_help"), Palette.TEXT_DIM))
	for cat in MEDAL_CATS:
		list.add_child(UiKit.label(tr("medalcat." + cat), Palette.SELECT))
		for it in items:
			if str(it["cat"]) == cat:
				list.add_child(_medal_row(it))


func _medal_row(it: Dictionary) -> Control:
	var h := UiKit.hrow()
	var nl := UiKit.label(tr(str(it["name_key"])))
	nl.custom_minimum_size = Vector2(240, 0)
	h.add_child(nl)
	var g: Dictionary = it["grant"]
	var fx := ""
	if g.has("deco"):
		var d: Dictionary = state.deco_defs.get(str(g["deco"]), {})
		fx = tr("ui.medal_fx_deco") % [tr("style." + str(d.get("style", ""))), int(d.get("ambience_points", 0))]
	else:
		fx = tr("medal.fx." + str(it["id"]))
	var lim := str(it["limit"])
	if lim == "weekly":
		fx += "  " + tr("ui.medal_week_left") % [state.medal_bought(it), int(it.get("n", 1))]
	elif lim == "once" and state.medal_bought(it) > 0:
		fx += "  " + tr("ui.medal_owned")
	if state.layout.chapter < int(it.get("chapter", 1)):
		fx += "  " + tr("ui.medal_act") % int(it["chapter"])
	var fl := UiKit.label(fx, Palette.TEXT_DIM)
	fl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(fl)
	var err := state.can_buy_medal(it)
	if g.has("rep"):   # reputation certificate: one button per faction on its own line
		var box := UiKit.vlist()
		h.add_child(UiKit.label(tr("ui.medal_buy") % int(it["price"]), Palette.TEXT_DIM))
		box.add_child(h)
		var fr := UiKit.hrow()
		for f in MedalRules.REP_CERT_FACTIONS:
			var fb := UiKit.button(_faction_name(str(f)), buy_medal.bind(str(it["id"]), str(f)), err != GameState.OK)
			fb.set_meta("medal_buy", "%s:%s" % [it["id"], f])
			fr.add_child(fb)
		box.add_child(fr)
		return box
	var b := UiKit.button(tr("ui.medal_buy") % int(it["price"]), buy_medal.bind(str(it["id"]), ""), err != GameState.OK)
	b.custom_minimum_size = Vector2(150, 0)
	b.set_meta("medal_buy", str(it["id"]))
	h.add_child(b)
	return h


func buy_medal(item_id: String, target: String) -> int:
	var err := state.buy_medal_item(item_id, now(), target)
	if err != GameState.OK:
		return say_code(err)
	say("ui.medal_bought")
	_rebuild_medal_page()
	refresh()
	return GameState.OK


func use_repair_kit(index: int) -> int:
	var err := state.use_repair_kit(index, now())
	if err != GameState.OK:
		return say_code(err)
	say("msg.escort_repaired", [_escort_name(index)])
	_rebuild_shipyard_page()
	refresh()
	return GameState.OK


# ---------------------------------------------------------------- garden panel (late_acts_design.md 2)

func _garden_rows() -> void:
	_add(HSeparator.new())
	if not state.garden_open():
		_add(UiKit.wrap_label(tr("ui.garden_locked") % LateRules.GARDEN_CHAPTER, Palette.TEXT_DIM))
		return
	var seeds: PackedStringArray = []
	for pl in LateRules.PLANTS:
		seeds.append("%s %d" % [tr("seed." + str(pl)), state.coin(LateRules.SEED_PREFIX + str(pl))])
	_add(UiKit.label(tr("ui.garden_seeds") % "  ".join(seeds), Palette.SELECT))
	_add(UiKit.wrap_label(tr("ui.garden_help"), Palette.TEXT_DIM))
	var t := now()
	var beds := state.garden_beds(selected_instance, t)
	for k in beds.size():
		var b: Dictionary = beds[k]
		var h := UiKit.hrow()
		if str(b["plant"]) == "":
			h.add_child(UiKit.label("%d. %s" % [k + 1, tr("ui.garden_empty")], Palette.TEXT_DIM))
			for pl in LateRules.PLANTS:
				var pb := UiKit.button(tr("seed." + str(pl)), plant_bed.bind(k, str(pl)),
					state.coin(LateRules.SEED_PREFIX + str(pl)) <= 0)
				pb.set_meta("plant", "%d:%s" % [k, pl])
				h.add_child(pb)
		else:
			var left := int(b["planted"]) + LateRules.grow_sec(int(state.layout.get_module(selected_instance)["level"])) - t
			var st := tr("ui.garden_ripe") if bool(b["ripe"]) else tr("ui.garden_growing") % MainScreenModel.format_duration(left)
			var nl := UiKit.label("%d. %s  %s" % [k + 1, tr("plant." + str(b["plant"])), st], Palette.OK if bool(b["ripe"]) else Palette.TEXT)
			nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			h.add_child(nl)
			if bool(b["ripe"]):
				var hb := UiKit.button(tr("ui.garden_pull") if str(b["plant"]) == "star" else tr("ui.garden_harvest"), harvest_bed.bind(k))
				hb.set_meta("harvest", k)
				h.add_child(hb)
		_add(h)
	var buffs: PackedStringArray = []
	if int(state.progress.get("tomato_buff", 0)) > 0:
		buffs.append(tr("ui.garden_tomato_buff") % int(state.progress["tomato_buff"]))
	if int(state.progress.get("herb_charges", 0)) > 0:
		buffs.append(tr("ui.garden_herb_left") % int(state.progress["herb_charges"]))
	if not buffs.is_empty():
		_add(UiKit.wrap_label("  ".join(buffs), Palette.GLOW))


func plant_bed(bed: int, plant_id: String) -> int:
	var err := state.plant(selected_instance, bed, plant_id, now())
	if err != GameState.OK:
		return say_code(err)
	say("ui.garden_planted", [tr("plant." + plant_id)])
	_rebuild_panel()
	return GameState.OK


func harvest_bed(bed: int) -> int:
	var r := state.harvest_bed(selected_instance, bed, now())
	if int(r["error"]) != GameState.OK:
		return say_code(int(r["error"]))
	say("garden.got." + str(r["plant"]))
	_rebuild_panel()
	refresh()
	return GameState.OK


# ---------------------------------------------------------------- dark matter (late_acts_design.md 3), on the warp page

func _dm_rows(list: VBoxContainer) -> void:
	list.add_child(HSeparator.new())
	list.add_child(UiKit.label(tr("ui.dm_title") % state.dark_matter(), Palette.SELECT))
	if not state.dm_open():
		list.add_child(UiKit.wrap_label(tr("ui.dm_locked") % LateRules.DM_CHAPTER, Palette.TEXT_DIM))
		return
	list.add_child(UiKit.wrap_label(tr("ui.dm_help"), Palette.TEXT_DIM))
	for id in LateRules.DM_ORDER:
		var h := UiKit.hrow()
		var nl := UiKit.label(tr("dm.r." + id))
		nl.custom_minimum_size = Vector2(220, 0)
		h.add_child(nl)
		var fl := UiKit.label(tr("dm.r." + id + ".fx"), Palette.TEXT_DIM)
		fl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(fl)
		var done := state.has_dm(id)
		var cost := int(LateRules.DM_RESEARCH[id])
		var b := UiKit.button(tr("ui.warp_max") if done else tr("ui.dm_buy") % cost, buy_dm.bind(id),
			done or state.dark_matter() < cost)
		b.custom_minimum_size = Vector2(170, 0)
		b.set_meta("dm_research", id)
		h.add_child(b)
		list.add_child(h)
	if state.has_dm("dm_rare_shop"):
		list.add_child(UiKit.label(tr("ui.dm_rare_title"), Palette.SELECT))
		for id in state.rare_deco_ids():
			var d: Dictionary = state.deco_defs[id]
			var h := UiKit.hrow()
			var nl := UiKit.label("%s  %s +%d  %s %d" % [tr(str(d["name_key"])), tr("ui.ambience"), int(d["ambience_points"]),
				tr("ui.owned"), state.inventory.owned_decoration(id)])
			nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			h.add_child(nl)
			var b := UiKit.button(tr("ui.dm_rare_buy") % [int(d.get("price_credit", 0)), LateRules.RARE_DECO_DM],
				buy_rare_deco.bind(id))
			b.set_meta("rare_deco", id)
			h.add_child(b)
			list.add_child(h)


func buy_dm(id: String) -> int:
	var err := state.buy_dm_research(id)
	if err != GameState.OK:
		return say_code(err)
	say("ui.dm_bought", [tr("dm.r." + id)])
	_rebuild_warp_page()
	return GameState.OK


func buy_rare_deco(id: String) -> int:
	var err := state.buy_rare_deco(id)
	if err != GameState.OK:
		return say_code(err)
	say("ui.medal_bought")
	_rebuild_warp_page()
	refresh()
	return GameState.OK


# ---------------------------------------------------------------- ending scenes, dex, abyss lane (ending_endless_design.md)

func _scene_lines(ids: Array) -> Array:
	var out: Array = []
	for id in ids:
		out.append(tr("end.scene." + str(id)))
	return out


func play_ending(kind: String) -> void:
	var ids := EndingRules.scene_ids(kind) if kind != "hidden" else ["hidden"]
	_ending_playing = kind
	_ending.play(ids, _scene_lines(ids), tr("ui.ending_skip"))


func ending_playing() -> bool:
	return _ending != null and _ending.playing()


func _on_ending_done(_skipped: bool) -> void:
	var kind := _ending_playing
	_ending_playing = ""
	if kind == "hidden" or kind == "":
		return
	var hidden_new := state.mark_ending_seen(kind)
	_queue_popup(tr("end.title." + kind), [tr("end.text." + kind), tr("end.bonus." + kind), tr("ui.ending_after")])
	if hidden_new:
		play_ending("hidden")
		say("ui.ending_hidden")


# Called from refresh: an ending reached (boss claimed or picked) plays once, after any open popup.
func _check_ending() -> void:
	if _ending == null or ending_playing() or not _popups.is_empty() or not state.ending_unseen():
		return
	play_ending(state.ending_kind())


func _popup_voyage_log(box: VBoxContainer, lines: Array) -> void:
	for line in lines:
		box.add_child(UiKit.wrap_label(str(line)))
	box.add_child(HSeparator.new())
	box.add_child(UiKit.label(tr("ui.dex_title"), Palette.SELECT))
	var row := UiKit.hrow()
	for k in GalaxyRules.END_KINDS:
		var seen := state.ending_seen(str(k))
		var cell := UiKit.vlist()
		var thumb := DexThumb.new()
		thumb.scene_id = str(k) + "_3" if seen else ""
		thumb.custom_minimum_size = Vector2(180, 100)
		cell.add_child(thumb)
		cell.add_child(UiKit.label(tr("end.kind." + str(k)) if seen else "???", Palette.SELECT if seen else Palette.TEXT_DIM))
		if seen:
			var b := UiKit.button(tr("ui.dex_replay"), replay_ending.bind(str(k)))
			b.set_meta("replay", str(k))
			cell.add_child(b)
		else:
			cell.add_child(UiKit.wrap_label(tr("ui.dex_how") % tr("end.kind." + str(k)), Palette.TEXT_DIM))
		row.add_child(cell)
	box.add_child(row)
	if state.hidden_seen():
		var hb := UiKit.button(tr("ui.dex_hidden"), replay_ending.bind("hidden"))
		hb.set_meta("replay", "hidden")
		box.add_child(hb)
	box.add_child(UiKit.label(tr("ui.dex_abyss") % int(state.progress.get("abyss_floor", 0)), Palette.GLOW))


func replay_ending(kind: String) -> void:
	close_popup()
	var ids := EndingRules.scene_ids(kind) if kind != "hidden" else ["hidden"]
	_ending_playing = ""   # replays change nothing
	_ending.play(ids, _scene_lines(ids), tr("ui.ending_skip"))


class DexThumb extends Control:
	var scene_id := ""

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("#0a0e1c"))
		if scene_id != "":
			EndingView.draw_scene(self, scene_id, Rect2(Vector2.ZERO, size))
		else:
			draw_rect(Rect2(Vector2.ZERO, size).grow(-10), Color("#1a1f30"))
		draw_rect(Rect2(Vector2.ZERO, size), Color("#e0b040"), false, 1.0)


func _abyss_row() -> void:
	if not state.abyss_open():
		return
	var t := now()
	var f := state.abyss_next_floor()
	var row := UiKit.hrow()
	var l := UiKit.label(tr("ui.abyss_line") % [f, int(EndingRules.abyss_difficulty(f)), int(state.progress.get("abyss_floor", 0))],
		Palette.GLOW)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	var err := state.can_abyss(t)
	var b := UiKit.button(tr("ui.abyss_go") if err == GameState.OK else (tr("ui.abyss_wait") % MainScreenModel.format_duration(state.abyss_wait(t))
		if state.abyss_wait(t) > 0 else tr("ui.abyss_running")), select_abyss, err != GameState.OK)
	b.toggle_mode = true
	b.button_pressed = selected_abyss
	b.set_meta("abyss", true)
	row.add_child(UiKit.primary(b) if err == GameState.OK else b)
	_galaxy_col.add_child(row)


func select_abyss() -> void:
	selected_abyss = true
	selected_war = false
	selected_siege = ""
	selected_node = ""
	selected_queue = -1
	party.clear()
	_rebuild_mission_page()


func _rebuild_abyss_party() -> void:
	var f := state.abyss_next_floor()
	_party_list.add_child(UiKit.label(tr("ui.abyss_title") % f, Palette.SELECT))
	var rw := EndingRules.abyss_reward(f)
	_party_list.add_child(UiKit.wrap_label(tr("ui.abyss_help") % [int(rw["coords"]), int(rw["dark_matter"])], Palette.TEXT_DIM))
	var pv := state.abyss_preview(party, now())
	_party_list.add_child(UiKit.label(tr("ui.fleet_power") % [int(pv["power"]), int(pv["crew_power"]), int(pv["escort_power"])]))
	_party_list.add_child(UiKit.label(tr("ui.power") % [int(pv["power"]), int(pv["difficulty"])]))
	_party_list.add_child(UiKit.label(tr("ui.chance") % int(round(float(pv["chance"]) * 100.0)),
		Palette.OK if float(pv["chance"]) >= 0.7 else Palette.GLOW))
	var err := state.can_abyss(now())
	var go := UiKit.wide(UiKit.button(tr("ui.dispatch") + " (%d/%d) · %s" % [party.size(), MissionRules.PARTY_MAX,
		MainScreenModel.format_duration(int(pv["duration_sec"]))], dispatch_selected, party.is_empty() or err != GameState.OK))
	go.set_meta("dispatch", true)
	_party_list.add_child(go)
	for c in MainScreenModel.party_candidates(state):
		var picked := party.has(c["crew_id"])
		var text := "%s%s %s Lv%d" % ["[v]" if picked else "[ ]", UiKit.stars(c["grade"]), tr(c["name_key"]), c["level"]]
		var b := UiKit.wide(UiKit.button(text, toggle_party.bind(c["crew_id"])))
		b.add_theme_color_override("font_color", UiKit.grade_color(c["grade"]))
		b.set_meta("crew_id", c["crew_id"])
		_party_list.add_child(b)
