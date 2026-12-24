# Role: Small UI helpers shared by the screens (labels, buttons, palette colors, text formatting)
# Usage: UiKit.set_palette("warm_ruin"); var b := UiKit.button(tr("ui.build"), func(): pass)
# Author: YeonJu / Version : 1.0
class_name UiKit
extends RefCounted

# Colors come from the current Palette set (docs/art_design.md 2-5, 2-6).
# Placeholder shapes only until pixel assets exist.

const GRADE_INDEX := [Palette.TEXT_DIM, Palette.OK, Palette.ACC_CMD, Palette.ACC_PROD, Palette.GLOW]  # art_design 2-6
const STYLE_INDEX := {"ruin": 9, "cozy": 12, "tech": 11, "neon": 9, "organic": 10, "void": 5}  # art_design 2-4
const CATEGORY_INDEX := {"production": Palette.ACC_PROD, "living": Palette.ACC_LIVE}
# Race marker colors (fixed until crew sprites exist).
const RACE_COLORS := {
	"human": Color("#e0b48a"), "android": Color("#9cc3d8"), "demon": Color("#d9534f"),
	"xeno": Color("#7fcf7a"), "cyborg": Color("#b8b49a"), "ether": Color("#b9a4f2"),
}

static var pal: Array = Palette.colors(Palette.DEFAULT_SET)


static func set_palette(set_name: String) -> void:
	pal = Palette.colors(set_name)


static func c(index: int) -> Color:
	return pal[index]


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
	l.custom_minimum_size = Vector2(40, 0)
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
	b.custom_minimum_size = Vector2(20, 0)
	return b


static func box(bg_index: int, border_index: int, margin: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = pal[bg_index]
	s.set_border_width_all(1)
	s.border_color = pal[border_index]
	s.set_content_margin_all(margin)
	return s


static func panel(bg_index: int = Palette.BG_MID) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(bg_index, Palette.OUTLINE, 3))
	return p


static func hrow() -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 3)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return h


static func vlist() -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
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
