# Role: Small UI helpers shared by the screens (labels, buttons, palette colors, text formatting)
# Usage: UiKit.set_palette("warm_ruin"); var b := UiKit.button(tr("ui.build"), func(): pass)
# Author: YeonJu / Version : 1.0
class_name UiKit
extends RefCounted

# Colors come from the current Palette set (docs/art_design.md 2-5, 2-6).
# Placeholder shapes for rooms and decorations; crew use CrewArt (art_design.md section 5).
# Sizes are at the v2.0 base 960x540 (v1.0 sizes x2).

const GRADE_INDEX := [Palette.TEXT_DIM, Palette.OK, Palette.ACC_CMD, Palette.ACC_PROD, Palette.GLOW]  # art_design 2-6
const STYLE_INDEX := {"ruin": 9, "cozy": 12, "tech": 11, "neon": 9, "organic": 10, "void": 5}  # art_design 2-4
const CATEGORY_INDEX := {"production": Palette.ACC_PROD, "living": Palette.ACC_LIVE}

const UI_SET := "ui_navy"   # UI frame v3.5 (art_design.md 9-3 #3): panels stay navy, only ship art swaps palette
const GOLD_FILL := Color("#d9b45e")
const GOLD_EDGE := Color("#9c7a2c")
const INK := Color("#1b1406")

static var pal: Array = Palette.colors(UI_SET)
static var art_pal: Array = Palette.colors(Palette.DEFAULT_SET)


# Chapter palette for the ship, rooms and decorations (UI colors do not change).
static func set_palette(set_name: String) -> void:
	art_pal = Palette.colors(set_name)


# UI color (fixed navy set).
static func c(index: int) -> Color:
	return pal[index]


# Ship / room art color (current chapter palette).
static func art(index: int) -> Color:
	return art_pal[index]


static func art_style_color(style: String) -> Color:
	return art_pal[STYLE_INDEX.get(style, Palette.TEXT_DIM)]


# Main action of a screen: gold fill, dark text (one per screen).
static func primary(b: Button) -> Button:
	for st in ["normal", "hover", "focus", "pressed", "hover_pressed"]:
		var s := StyleBoxFlat.new()
		s.bg_color = GOLD_FILL.lightened(0.08) if st == "hover" else GOLD_FILL
		s.border_width_bottom = 4
		s.border_color = GOLD_EDGE
		s.set_content_margin_all(6)
		s.content_margin_top = 2
		s.content_margin_bottom = 2
		b.add_theme_stylebox_override(st, s)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(k, INK)
	return b


# Gold-framed panel box (art_design.md 9-1).
static func frame_box(bg_index: int = Palette.BG_MID, margin: int = 8) -> StyleBoxFlat:
	var s := box(bg_index, Palette.SELECT, margin)
	return s


static func grade_color(grade: int) -> Color:
	return pal[GRADE_INDEX[clampi(grade, 1, 5) - 1]]


static func style_color(style: String) -> Color:
	return pal[STYLE_INDEX.get(style, Palette.TEXT_DIM)]


static func label(text: String, color_index: int = Palette.TEXT) -> Label:
	var l := Label.new()
	l.text = text
	if color_index != Palette.TEXT:
		l.add_theme_color_override("font_color", pal[color_index])
	return l


static func wrap_label(text: String, color_index: int = Palette.TEXT) -> Label:
	var l := label(text, color_index)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.custom_minimum_size = Vector2(80, 0)
	return l


static func button(text: String, on_pressed: Callable, disabled: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	b.disabled = disabled
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(on_pressed)
	return b


# Full-width list button whose long text is cut with "..." instead of widening the panel.
static func wide(b: Button) -> Button:
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(40, 0)
	return b


static func box(bg_index: int, border_index: int, margin: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = pal[bg_index]
	s.set_border_width_all(2)
	s.border_color = pal[border_index]
	s.set_content_margin_all(margin)
	return s


static func panel(bg_index: int = Palette.BG_MID) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(bg_index, Palette.SELECT, 6))
	return p


static func hrow() -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return h


static func vlist() -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return v


# ScrollContainer holding a VBox; returns [scroll, vbox].
static func scroll_list() -> Array:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := vlist()
	s.add_child(v)
	return [s, v]


static func clear(node: Node) -> void:
	for ch in node.get_children():
		node.remove_child(ch)
		ch.queue_free()


# Translated "scrap 55 / ore 10" from {id: BigNum}
static func cost_text(node: Node, cost: Dictionary) -> String:
	var parts: PackedStringArray = []
	for id in cost:
		parts.append("%s %s" % [node.tr("res." + str(id)), cost[id].format()])
	return " / ".join(parts)


# Rewards dict of mission.json (or MissionRules.rewards sections) as text.
static func reward_text(node: Node, rewards: Dictionary) -> String:
	var parts: PackedStringArray = []
	for id in rewards:
		if id == "story_flag":
			continue
		parts.append("%s %s" % [node.tr("res." + str(id)), str(int(round(float(rewards[id]))))])
	return ", ".join(parts)


static func stars(grade: int) -> String:
	return "\u2605".repeat(clampi(grade, 1, 5))
