# Role: Small UI helpers shared by the screens (labels, buttons, colors, text formatting)
# Usage: var b := UiKit.button(tr("ui.ok"), func(): print("pressed"))
# Author: YeonJu / Version : 1.0
class_name UiKit
extends RefCounted

# Placeholder look until pixel assets exist: flat colors only.

const GRADE_COLORS := [Color(0.62, 0.62, 0.66), Color(0.42, 0.78, 0.42), Color(0.38, 0.6, 0.95),
	Color(0.72, 0.45, 0.92), Color(0.98, 0.78, 0.3)]
const RACE_COLORS := {
	"human": Color(0.85, 0.7, 0.55), "android": Color(0.6, 0.75, 0.85), "demon": Color(0.85, 0.3, 0.3),
	"xeno": Color(0.45, 0.8, 0.5), "cyborg": Color(0.7, 0.7, 0.6), "ether": Color(0.7, 0.6, 0.95),
}
const CATEGORY_COLORS := {
	"production": Color(0.24, 0.42, 0.66),
	"living": Color(0.32, 0.56, 0.34),
}
const OTHER_COLOR := Color(0.45, 0.45, 0.5)
const EMPTY_COLOR := Color(0.1, 0.1, 0.14)
const SELECT_COLOR := Color(0.95, 0.8, 0.3)
const PANEL_COLOR := Color(0.08, 0.08, 0.12)
const BG_COLOR := Color(0.04, 0.04, 0.07)
const GOOD_COLOR := Color(0.5, 0.9, 0.5)
const BAD_COLOR := Color(0.95, 0.45, 0.4)
const DIM_COLOR := Color(0.6, 0.6, 0.66)


static func grade_color(grade: int) -> Color:
	return GRADE_COLORS[clampi(grade, 1, 5) - 1]


static func label(text: String, color: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	if color != Color.WHITE:
		l.add_theme_color_override("font_color", color)
	return l


static func wrap_label(text: String, color: Color = Color.WHITE) -> Label:
	var l := label(text, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
	return b


static func box(color: Color, border: Color, width: int = 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_border_width_all(width)
	s.border_color = border
	return s


static func panel(color: Color = PANEL_COLOR) -> PanelContainer:
	var p := PanelContainer.new()
	var s := box(color, color.lightened(0.2))
	s.set_content_margin_all(3)
	p.add_theme_stylebox_override("panel", s)
	return p


static func hrow() -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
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
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()


# "scrap 55 / ore 10" (translated) from {id: BigNum}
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
		var v = rewards[id]
		parts.append("%s %s" % [node.tr("res." + str(id)), str(int(round(float(v))))])
	return ", ".join(parts)


static func stars(grade: int) -> String:
	return "\u2605".repeat(clampi(grade, 1, 5))
