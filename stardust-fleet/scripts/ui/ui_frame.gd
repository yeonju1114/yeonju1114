# Role: UI frame v3.5 drawing (brass-and-navy panels): rivets, porthole portraits, signal-lamp tags, stars, bars, icons, tab buttons
# Usage: UiFrame.badge(ci, top_right, text, color); add_child(UiFrame.Rivets.new()); UiFrame.Porthole.make(look, grade, bg)
# Author: YeonJu / Version : 1.0
class_name UiFrame
extends RefCounted

# art_design.md 9. Original shapes; only the mood (navy + thin gold) follows Ju's reference.
const GOLD := Color("#d4ac55")
const GOLD_DIM := Color("#6d5a2c")
const NAVY_DEEP := Color("#0c1124")
const ROW := Color("#1a2240")
const ROW_SEL := Color("#232f57")
const CREAM := Color("#f1e6c8")
const DIM := Color("#8d93ab")
const STATUS_COLORS := {"room": Color("#5fd08a"), "idle": Color("#f0a040"), "mission": Color("#5aa8ff"), "equipped": Color("#d4ac55")}
const FONT := "res://assets/fonts/Galmuri9.ttf"

static var _font: Font


static func font() -> Font:
	if _font == null:
		_font = load(FONT)
	return _font


static func text(ci: CanvasItem, p: Vector2, s: String, sz: int, col: Color, align := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0) -> void:
	ci.draw_string(font(), p, s, align, w, sz, col)


# Signal-lamp tag right-aligned at top_right: dark body, lit dot, word.
static func badge(ci: CanvasItem, top_right: Vector2, label: String, col: Color, sz: int = 16) -> float:
	var w := 30.0 + font().get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x + 10.0
	var r := Rect2(top_right - Vector2(w, 0), Vector2(w, sz + 8))
	ci.draw_rect(r, col.darkened(0.72))
	ci.draw_rect(r, col.darkened(0.2), false, 1)
	var dot := r.position + Vector2(13, r.size.y * 0.5)
	ci.draw_circle(dot, 6, Color(col, 0.25))
	ci.draw_circle(dot, 3.4, col)
	text(ci, r.position + Vector2(24, r.size.y * 0.5 + sz * 0.36), label, sz, col.lightened(0.2))
	return w


static func stars(ci: CanvasItem, p: Vector2, grade: int, s: float) -> void:
	var col := UiKit.grade_color(grade)
	for k in clampi(grade, 1, 5):
		var c := p + Vector2(s * 0.6 + k * s * 1.15, s * 0.55)
		var pts := PackedVector2Array()
		for j in 10:
			var a := -PI / 2 + j * PI / 5
			pts.append(c + Vector2(cos(a), sin(a)) * (s * 0.55 if j % 2 == 0 else s * 0.24))
		ci.draw_colored_polygon(pts, col)


static func bar(ci: CanvasItem, r: Rect2, v: float, col: Color) -> void:
	ci.draw_rect(r, Color("#0b0f1d"))
	ci.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(v, 0.0, 1.0), r.size.y)), col)
	ci.draw_rect(r, Color(1, 1, 1, 0.08), false, 1)


static func rays(ci: CanvasItem, c: Vector2, rad: float, col: Color, a: float) -> void:
	for k in 12:
		var t0 := k * TAU / 12.0
		ci.draw_colored_polygon(PackedVector2Array([c, c + Vector2(cos(t0 - 0.09), sin(t0 - 0.09)) * rad,
			c + Vector2(cos(t0 + 0.09), sin(t0 + 0.09)) * rad]), Color(col, a))
	ci.draw_circle(c, rad * 0.45, Color(col, a * 0.8))


# Inner gold line and four corner rivets inside rect r (the outer 2px gold border comes from the stylebox).
static func rivets(ci: CanvasItem, r: Rect2) -> void:
	ci.draw_rect(r.grow(-4), GOLD_DIM, false, 1)
	for p in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
		var q: Vector2 = p + (r.get_center() - p).sign() * 7.0
		ci.draw_circle(q, 2.2, GOLD)
		ci.draw_circle(q, 1.0, GOLD_DIM)


# Simple original icons from shapes; s = half size.
static func icon(ci: CanvasItem, kind: String, c: Vector2, s: float, col: Color) -> void:
	var dark := col.darkened(0.45)
	match kind:
		"weapon":
			ci.draw_rect(Rect2(c + Vector2(-s, -s * 0.35), Vector2(s * 1.7, s * 0.5)), col)
			ci.draw_rect(Rect2(c + Vector2(s * 0.7, -s * 0.25), Vector2(s * 0.4, s * 0.3)), dark)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.6, s * 0.15), c + Vector2(-s * 0.15, s * 0.15),
				c + Vector2(-s * 0.35, s), c + Vector2(-s * 0.8, s)]), dark)
		"armor":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s, -s * 0.6), c + Vector2(-s * 0.35, -s), c + Vector2(0, -s * 0.7),
				c + Vector2(s * 0.35, -s), c + Vector2(s, -s * 0.6), c + Vector2(s * 0.7, s), c + Vector2(-s * 0.7, s)]), col)
			ci.draw_line(c + Vector2(0, -s * 0.6), c + Vector2(0, s), dark, 2)
		"tool", "shipyard":
			ci.draw_line(c + Vector2(-s * 0.7, s * 0.7), c + Vector2(s * 0.4, -s * 0.4), col, s * 0.35)
			ci.draw_arc(c + Vector2(s * 0.55, -s * 0.55), s * 0.4, PI * 0.9, PI * 2.6, 12, col, s * 0.25)
		"material":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s, s * 0.4), c + Vector2(s, s * 0.4), c + Vector2(s * 0.6, -s * 0.4),
				c + Vector2(-s * 0.6, -s * 0.4)]), Color("#c9ced8"))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.6, -s * 0.4), c + Vector2(s * 0.6, -s * 0.4),
				c + Vector2(s * 0.4, -s * 0.7), c + Vector2(-s * 0.4, -s * 0.7)]), Color("#eef1f6"))
		"resource":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s, s * 0.5), c + Vector2(-s * 0.5, -s * 0.7), c + Vector2(s * 0.4, -s * 0.8),
				c + Vector2(s, 0), c + Vector2(s * 0.5, s * 0.8)]), Color("#b07a4a"))
			ci.draw_circle(c + Vector2(-s * 0.1, -s * 0.1), s * 0.2, Color("#ffd27a"))
		"summon", "signal":
			ci.draw_circle(c + Vector2(0, s * 0.4), s * 0.22, col)
			for k in 3:
				ci.draw_arc(c + Vector2(0, s * 0.4), s * (0.5 + k * 0.35), -PI * 0.8, -PI * 0.2, 10, col, 2)
		"storage", "crate":
			ci.draw_rect(Rect2(c - Vector2(s, s * 0.8), Vector2(s * 2, s * 1.6)), col)
			ci.draw_rect(Rect2(c - Vector2(s, s * 0.8), Vector2(s * 2, s * 1.6)), dark, false, 2)
			ci.draw_line(c + Vector2(-s, -s * 0.8), c + Vector2(s, s * 0.8), dark, 2)
		"spark":
			for k in 4:
				var a := k * PI / 2
				ci.draw_colored_polygon(PackedVector2Array([c, c + Vector2(cos(a - 0.3), sin(a - 0.3)) * s * 0.4,
					c + Vector2(cos(a), sin(a)) * s * 1.2, c + Vector2(cos(a + 0.3), sin(a + 0.3)) * s * 0.4]), col)
		"crew":
			ci.draw_circle(c + Vector2(0, -s * 0.45), s * 0.45, col)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.8, s), c + Vector2(-s * 0.6, s * 0.1), c + Vector2(s * 0.6, s * 0.1),
				c + Vector2(s * 0.8, s)]), col)
		"mission":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s, -s * 0.7), c + Vector2(-s * 0.3, -s), c + Vector2(s * 0.3, -s * 0.7),
				c + Vector2(s, -s), c + Vector2(s, s * 0.7), c + Vector2(s * 0.3, s), c + Vector2(-s * 0.3, s * 0.7), c + Vector2(-s, s)]), col)
			ci.draw_circle(c + Vector2(s * 0.1, -s * 0.1), s * 0.22, dark)
		"voyage":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s, -s * 0.4), c + Vector2(s * 0.4, -s * 0.4), c + Vector2(s, 0),
				c + Vector2(s * 0.4, s * 0.4), c + Vector2(-s, s * 0.4)]), col)
			ci.draw_rect(Rect2(c + Vector2(-s * 1.3, -s * 0.25), Vector2(s * 0.3, s * 0.5)), dark)
		"exterior":
			ci.draw_rect(Rect2(c + Vector2(-s * 0.3, -s), Vector2(s * 0.6, s * 0.9)), col)
			ci.draw_rect(Rect2(c + Vector2(-s * 0.7, -s * 0.1), Vector2(s * 1.4, s * 1.1)), dark)
		"warp":
			ci.draw_arc(c, s, 0, TAU, 20, col, 2)
			ci.draw_arc(c, s * 0.55, 0.5, TAU - 0.5, 16, col, 2)
			ci.draw_circle(c, s * 0.18, col)
		_:
			ci.draw_circle(c, s * 0.5, col)


# Draws rivets over a panel; add as the last child of a plain Control sized like the panel.
class Rivets extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		UiFrame.rivets(self, Rect2(Vector2.ZERO, size))


# Round porthole portrait (grade ring, four bolts); clipped so the figure under the head stays inside.
class Porthole extends Control:
	var look: Dictionary = {}
	var grade := 1
	var bg := Color("#1a2240")
	var picked := false

	static func make(p_look: Dictionary, p_grade: int, p_bg: Color, diameter: float, p_picked: bool = false) -> Porthole:
		var p := Porthole.new()
		p.look = p_look
		p.grade = p_grade
		p.bg = p_bg
		p.picked = p_picked
		p.custom_minimum_size = Vector2(diameter, diameter)
		p.size = Vector2(diameter, diameter)
		return p

	func _init() -> void:
		clip_contents = true
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size * 0.5
		var rad := minf(size.x, size.y) * 0.5 - 5.0
		draw_rect(Rect2(Vector2.ZERO, size), bg)
		draw_circle(c, rad, UiFrame.NAVY_DEEP)
		CrewArt.draw_portrait(self, Rect2(c - Vector2(rad, rad), Vector2(rad, rad) * 2.0), look, 0.2, false)
		var outer := (rad + 5.0) * 1.45
		var w := outer - rad
		draw_arc(c, rad + w * 0.5, 0, TAU, 64, bg, w + 1.0)
		draw_arc(c, rad, 0, TAU, 48, UiKit.grade_color(grade), 3)
		draw_arc(c, rad + 3, 0, TAU, 48, UiFrame.GOLD if picked else UiFrame.GOLD_DIM, 2 if picked else 1)
		for k in 4:
			var a := PI / 4 + k * PI / 2
			draw_circle(c + Vector2(cos(a), sin(a)) * (rad - 1), 2.0, UiFrame.GOLD)


# Bottom tab: icon, name and a red count tag (art_design.md 9-1).
class TabButton extends Button:
	var icon_kind := ""
	var label_text := ""
	var badge_text := ""
	var locked := false   # first 30 minutes guide: not open yet (onboarding_design.md 2)
	var new_text := ""    # gold "new" tag the first time a tab opens

	func _draw() -> void:
		var on := button_pressed
		var col: Color = UiFrame.GOLD if on else (UiFrame.DIM.darkened(0.4) if disabled else UiFrame.DIM)
		if on:
			draw_rect(Rect2(10, 0, size.x - 20, 3), UiFrame.GOLD)
		UiFrame.icon(self, icon_kind, Vector2(size.x * 0.5, 20), 10, col)
		UiFrame.text(self, Vector2(0, size.y - 8), label_text, 16, UiFrame.CREAM if on else col, HORIZONTAL_ALIGNMENT_CENTER, size.x)
		if badge_text != "":
			var bw := 10.0 + UiFrame.font().get_string_size(badge_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
			var bp := Vector2(size.x * 0.5 + 12, 4)
			draw_rect(Rect2(bp, Vector2(bw, 17)), Color("#e0403a"))
			UiFrame.text(self, Vector2(bp.x, bp.y + 14), badge_text, 14, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, bw)
		if new_text != "":
			var nw := 10.0 + UiFrame.font().get_string_size(new_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
			draw_rect(Rect2(Vector2(6, 4), Vector2(nw, 17)), UiFrame.GOLD)
			UiFrame.text(self, Vector2(6, 18), new_text, 14, Color("#1a1f38"), HORIZONTAL_ALIGNMENT_CENTER, nw)
		if locked:  # small padlock
			var lp := Vector2(size.x * 0.5 + 14, 8)
			draw_arc(lp + Vector2(5, 6), 4.0, PI, TAU, 8, col, 2.0)
			draw_rect(Rect2(lp + Vector2(0, 6), Vector2(10, 8)), col)


# One crew list row: porthole, name, role, stars, Lv, status tag, what they do, exp bar.
class CrewRow extends Button:
	var look: Dictionary = {}
	var grade := 1
	var crew_name := ""
	var role_text := ""
	var role_color := Color.WHITE
	var level := 1
	var status_text := ""
	var status_color := Color.WHITE
	var detail := ""
	var exp_ratio := 0.0
	var picked := false
	var _port: Porthole

	func setup() -> void:
		custom_minimum_size = Vector2(0, 68)
		text = ""
		var sb := StyleBoxFlat.new()
		sb.bg_color = UiFrame.ROW_SEL if picked else UiFrame.ROW
		sb.set_border_width_all(2 if picked else 1)
		sb.border_color = UiFrame.GOLD if picked else UiFrame.GOLD_DIM.darkened(0.3)
		for st in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
			add_theme_stylebox_override(st, sb)
		_port = Porthole.make(look, grade, sb.bg_color, 64, picked)
		_port.position = Vector2(4, 2)
		add_child(_port)

	func _draw() -> void:
		UiFrame.text(self, Vector2(76, 24), crew_name, 20, UiFrame.CREAM)
		UiFrame.text(self, Vector2(76, 44), role_text, 16, role_color)
		UiFrame.stars(self, Vector2(76, 50), grade, 11)
		UiFrame.text(self, Vector2(84 + 13 * grade, 62), "Lv.%d" % level, 16, UiFrame.DIM)
		UiFrame.badge(self, Vector2(size.x - 12, 8), status_text, status_color, 16)
		UiFrame.text(self, Vector2(size.x - 412, 54), detail, 16, Color("#e8cf8e"), HORIZONTAL_ALIGNMENT_RIGHT, 400)
		UiFrame.bar(self, Rect2(size.x - 212, 60, 200, 4), exp_ratio, Color("#5fd08a"))


# Dark stage with a standing figure (crew card, gear page, summon result). gear may preview other equipment.
class Stage extends Control:
	var look: Dictionary = {}
	var art_scale := 4.0
	var ray_color := Color(0, 0, 0, 0)
	var t := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), UiFrame.NAVY_DEEP)
		draw_rect(Rect2(0, size.y - 30, size.x, 30), Color("#1d2440"))
		if ray_color.a > 0.0:
			UiFrame.rays(self, size * 0.5, minf(size.x, size.y) * 0.55, ray_color, 0.12)
		if not look.is_empty():
			CrewArt.draw_figure(self, Vector2(size.x * 0.5, size.y - 20), art_scale, look, t)
		draw_rect(Rect2(Vector2.ZERO, size), UiFrame.GOLD_DIM, false, 1)


# Summon banner: stars, signal tower and waves, a featured crew in light (original drawing).
class SummonBanner extends Control:
	var look: Dictionary = {}
	var side: Array = []   # looks drawn smaller on both sides
	var t := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("#0b1020"))
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		for k in 120:
			var p := Vector2(rng.randf() * size.x, rng.randf() * size.y)
			var tw := 0.5 + 0.5 * sin(t * 2.0 + k)
			draw_circle(p, rng.randf_range(0.6, 1.6), Color(1, 1, 1, rng.randf_range(0.15, 0.6) * (0.6 + 0.4 * tw)))
		var base := Vector2(80, size.y - 20)
		draw_colored_polygon(PackedVector2Array([base + Vector2(-30, 0), base + Vector2(30, 0), base + Vector2(5, -200), base + Vector2(-5, -200)]),
			Color("#2a3150"))
		for k in 6:
			var yy := base.y - 26 - k * 30
			var w := 26.0 - k * 4.0
			draw_line(Vector2(base.x - w, yy), Vector2(base.x + w, yy - 18), Color("#3d4670"), 2)
		var top := base + Vector2(0, -208)
		draw_circle(top, 8, Color("#ff7a3d"))
		draw_circle(top, 18, Color(1.0, 0.5, 0.2, 0.18 + 0.1 * sin(t * 4.0)))
		for k in 5:
			var ph := fmod(t * 0.4 + k * 0.2, 1.0)
			draw_arc(top, 30 + ph * 230, -0.7, 0.7, 24, Color(0.5, 0.85, 1.0, 0.35 * (1.0 - ph)), 2)
		var c := Vector2(size.x * 0.56, size.y - 30)
		UiFrame.rays(self, c + Vector2(0, -150), 200, Color("#ffb347"), 0.1)
		for i in side.size():
			var sx := c.x + (-170.0 if i == 0 else 170.0)
			CrewArt.draw_figure(self, Vector2(sx, c.y), 3.0, side[i], t * 0.7, 1 if i == 0 else -1)
		if not look.is_empty():
			CrewArt.draw_figure(self, c, 4.6, look, t)
