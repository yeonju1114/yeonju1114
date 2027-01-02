# Role: Full-screen ending scenes: common heart cut + three cuts per leaning, 6 s each, click to go on, skip any time
# Usage: var v := EndingView.new(); add_child(v); v.setup(font); v.play(["heart", "pioneer_1", ...], texts); v.finished.connect(f)
# Author: YeonJu / Version : 1.0
class_name EndingView
extends Control

signal finished(skipped: bool)

const SIZE := Vector2(1280, 720)
const NAVY := Color("#0a0e1c")
const GOLD := Color("#e0b040")
const CREAM := Color("#f2e8d0")
const DIM := Color("#8a8fa8")
const KIND_COLOR := {"common": Color("#b49cf0"), "pioneer": Color("#7fd88a"), "merchant": Color("#e0b040"),
	"guardian": Color("#4fb3ff"), "hidden": Color("#ffe8a8")}

var scenes: Array = []     # scene ids in order
var texts: Array = []      # one line per scene
var index := 0
var _left := 0.0
var _font: Font
var _text: Label
var _skip: Button
var _tex: Texture2D = null


func setup(font: Font) -> void:
	_font = font
	position = Vector2.ZERO
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_text = Label.new()
	_text.position = Vector2(80, SIZE.y - 120)
	_text.size = Vector2(SIZE.x - 160, 90)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.add_theme_font_override("font", font)
	_text.add_theme_font_size_override("font_size", 24)
	_text.add_theme_color_override("font_color", CREAM)
	add_child(_text)
	_skip = Button.new()
	_skip.position = Vector2(SIZE.x - 170, 20)
	_skip.size = Vector2(150, 40)
	_skip.add_theme_font_override("font", font)
	_skip.pressed.connect(skip)
	add_child(_skip)


func play(scene_ids: Array, lines: Array, skip_text: String) -> void:
	scenes = scene_ids
	texts = lines
	index = 0
	_skip.text = skip_text
	visible = true
	_show()


func playing() -> bool:
	return visible


func _show() -> void:
	_left = EndingRules.CUT_SEC
	_text.text = str(texts[index]) if index < texts.size() else ""
	var path := "res://assets/ending/%s.png" % str(scenes[index])
	_tex = load(path) as Texture2D if ResourceLoader.exists(path) else null   # real art replaces the code drawing
	queue_redraw()


func next() -> void:
	if not visible:
		return
	index += 1
	if index >= scenes.size():
		visible = false
		finished.emit(false)
		return
	_show()


func skip() -> void:
	if visible:
		visible = false
		finished.emit(true)


func _process(delta: float) -> void:
	if not visible:
		return
	_left -= delta
	if _left <= 0.0:
		next()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		next()
		accept_event()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), NAVY)
	if scenes.is_empty():
		return
	var id := str(scenes[index])
	if _tex != null:
		draw_texture_rect(_tex, Rect2(Vector2.ZERO, SIZE), false)
	else:
		draw_scene(self, id, Rect2(Vector2(0, 0), Vector2(SIZE.x, SIZE.y - 140)))
	draw_rect(Rect2(0, SIZE.y - 140, SIZE.x, 140), Color(0, 0, 0, 0.6))
	for k in scenes.size():
		draw_circle(Vector2(SIZE.x * 0.5 + (k - (scenes.size() - 1) * 0.5) * 22.0, SIZE.y - 24), 5.0, GOLD if k == index else DIM)


static func kind_of(id: String) -> String:
	if id == "heart":
		return "common"
	return id.get_slice("_", 0)


# Painted-look code drawing of one scene inside r (no text); also used for the dex thumbnails.
# Logical canvas 260 wide; everything is placed in those units and scaled to r.
static func draw_scene(ci: CanvasItem, id: String, r: Rect2) -> void:
	var kind := kind_of(id)
	var col: Color = KIND_COLOR.get(kind, GOLD)
	var s := r.size.x / 260.0
	var o := r.position
	var h := r.size.y / s
	var P := func(x: float, y: float) -> Vector2: return o + Vector2(x, y) * s
	_nebula(ci, r, col)
	for k in 60:   # star field
		var p := o + Vector2(fmod(k * 97.3, r.size.x), fmod(k * 53.1, r.size.y))
		ci.draw_circle(p, (0.25 + 0.2 * float(k % 3)) * s, Color(1, 1, 1, 0.25 + 0.12 * float(k % 4)))
	match id:
		"heart", "hidden":
			var c: Vector2 = P.call(130, h * 0.45)
			for k in 8:
				ci.draw_circle(c, (60.0 - k * 7.0) * s, Color(col, 0.05 + k * 0.035))
			ci.draw_rect(Rect2(P.call(126, 0), Vector2(8, h) * s), Color(0.85, 0.92, 1.0, 0.35))
			ci.draw_rect(Rect2(P.call(128.5, 0), Vector2(3, h) * s), Color(1, 1, 1, 0.55))
			_mochi(ci, P.call(130, h * 0.42), 14.0 * s, col)
			if id == "hidden":
				for i in 9:
					var a := PI * 0.15 + i * PI * 0.7 / 8.0
					_ship(ci, c + Vector2(cos(a) * 95, sin(a) * 38 + 6) * s, 16.0 * s, Color("#6d7a90"), false)
			else:
				_crew(ci, P.call(40, h - 8), 26.0 * s, "nova", true)
				_crew(ci, P.call(62, h - 6), 24.0 * s, "sage", false)
				_crew(ci, P.call(218, h - 7), 25.0 * s, "raven", false)
		"pioneer_1":
			for i in 4:
				_gate(ci, P.call(70 + i * 46, 42 - i * 4), (20 - i * 2) * s, col, i < 3)
			_crew(ci, P.call(34, h - 6), 30.0 * s, "nova", true)
		"pioneer_2":
			var pts := [Vector2(14, 90), Vector2(60, 50), Vector2(104, 78), Vector2(150, 34), Vector2(196, 64), Vector2(244, 28)]
			for i in pts.size() - 1:
				ci.draw_line(P.call(pts[i].x, pts[i].y), P.call(pts[i + 1].x, pts[i + 1].y), Color(col, 0.35), 5.0 * s)
				ci.draw_line(P.call(pts[i].x, pts[i].y), P.call(pts[i + 1].x, pts[i + 1].y), col, 1.2 * s)
			for p in pts:
				ci.draw_circle(P.call(p.x, p.y), 3.2 * s, CREAM)
				ci.draw_circle(P.call(p.x, p.y), 6.0 * s, Color(col, 0.2))
			_crew(ci, P.call(226, h - 6), 28.0 * s, "sage", false)
		"pioneer_3":
			_gate(ci, P.call(206, h * 0.45), 34.0 * s, col, true)
			for i in 4:
				_ship(ci, P.call(30 + i * 22, h * 0.62 + i * 5), (12 - i) * s, Color("#6d7a90"), false)
			_ship(ci, P.call(140, h * 0.48), 30.0 * s, Color("#3d5a80"), true)
			_banner(ci, P.call(140, h * 0.48 - 11), 6.0 * s, Color("#c0392b"))
		"merchant_1":
			for i in 3:
				_station(ci, P.call(50 + i * 80, 44 + (i % 2) * 12), 18.0 * s, col)
			_crew(ci, P.call(30, h - 6), 28.0 * s, "nova", false)
			ci.draw_rect(Rect2(P.call(38, h - 24), Vector2(10, 7) * s), Color("#e8dcc0"))   # ledger
		"merchant_2":
			_station(ci, P.call(130, h * 0.42), 34.0 * s, col)
			var fc := [Color("#8fa86a"), Color("#e07a6a"), Color("#4fb3ff"), Color("#b49cf0"), Color("#e0b040")]
			for i in 5:
				var a := PI * 0.1 + i * PI * 0.8 / 4.0
				_ship(ci, P.call(130, h * 0.42) + Vector2(cos(a) * 78, sin(a) * 26 + 18) * s, 13.0 * s, fc[i], false)
			_crew(ci, P.call(228, h - 6), 26.0 * s, "sage", false)
		"merchant_3":
			ci.draw_rect(Rect2(P.call(0, h - 30), Vector2(260, 30) * s), Color("#2a2030"))
			var awn := [col, Color("#e07a6a"), Color("#4fb3ff"), Color("#7fd88a"), Color("#c0392b")]
			for i in 5:
				ci.draw_rect(Rect2(P.call(8 + i * 50, h - 62), Vector2(44, 34) * s), Color("#3a3040"))
				for k in 4:
					ci.draw_rect(Rect2(P.call(8 + i * 50 + k * 11, h - 68), Vector2(11, 8) * s), awn[i] if k % 2 == 0 else CREAM)
				ci.draw_circle(P.call(30 + i * 50, h - 74), 2.0 * s, Color("#ffd27a"))
			_crew(ci, P.call(60, h - 4), 22.0 * s, "nova", false)
			_crew(ci, P.call(140, h - 4), 22.0 * s, "sage", false)
			_crew(ci, P.call(232, h - 4), 22.0 * s, "raven", false)
		"guardian_1":
			for i in 3:
				var at: Vector2 = P.call(70 + i * 62, 44)
				_gate(ci, at, 20.0 * s, Color(col, 1.0 - i * 0.25), false)
				ci.draw_line(at + Vector2(-20, 0) * s, at + Vector2(20, 0) * s, Color("#ff7a5a") if i == 0 else DIM, 3.0 * s)
			_crew(ci, P.call(30, h - 6), 28.0 * s, "nova", true)
		"guardian_2":
			_ship(ci, P.call(130, h * 0.45), 34.0 * s, Color("#3d5a80"), true)
			for i in 6:
				var a := PI * 0.05 + i * PI * 0.9 / 5.0
				_ship(ci, P.call(130, h * 0.45) + Vector2(cos(a) * 92, sin(a) * 30 + 10) * s, 11.0 * s, Color("#8a8070"), false)
			_crew(ci, P.call(30, h - 6), 26.0 * s, "sage", false)
		"guardian_3":
			_gate(ci, P.call(220, h * 0.4), 30.0 * s, DIM, false)
			ci.draw_line(P.call(190, h * 0.4), P.call(250, h * 0.4), DIM, 4.0 * s)
			var lamp: Vector2 = P.call(110, h * 0.36)
			ci.draw_colored_polygon(PackedVector2Array([lamp, lamp + Vector2(-100, -50) * s, lamp + Vector2(-100, 10) * s]),
				Color(1, 0.88, 0.5, 0.12))
			for k in 4:
				ci.draw_circle(lamp, (6 + k * 6) * s, Color(1, 0.85, 0.4, 0.08))
			_ship(ci, P.call(120, h * 0.52), 36.0 * s, Color("#3d5a80"), true)
			ci.draw_rect(Rect2(lamp + Vector2(-2, 0) * s, Vector2(4, 12) * s), Color("#c9ccd1"))
			ci.draw_circle(lamp, 3.0 * s, Color("#ffd27a"))


static func _nebula(ci: CanvasItem, r: Rect2, col: Color) -> void:
	var s := r.size.x / 260.0
	for k in 5:
		var c := r.position + Vector2(fmod(k * 71.0 + 20.0, 260.0), fmod(k * 37.0 + 15.0, r.size.y / s)) * s
		for j in 4:
			ci.draw_circle(c, (50.0 - j * 10.0) * s, Color(col.darkened(0.5), 0.03 + j * 0.012))


static func _gate(ci: CanvasItem, at: Vector2, rad: float, col: Color, on: bool) -> void:
	if on:
		for k in 3:
			ci.draw_circle(at, rad * (0.9 - k * 0.25), Color(col, 0.08 + k * 0.05))
	ci.draw_arc(at, rad, 0, TAU, 40, Color("#2a2f3a"), rad * 0.28)
	ci.draw_arc(at, rad, 0, TAU, 40, col if on else Color(col, 0.35), rad * 0.1)
	for k in 8:
		var a := k * TAU / 8.0
		ci.draw_circle(at + Vector2(cos(a), sin(a)) * rad, rad * 0.07, CREAM if on else DIM)


# Side-view ship pointing right, length w.
static func _ship(ci: CanvasItem, at: Vector2, w: float, hull: Color, lit: bool) -> void:
	var hh := w * 0.28
	ci.draw_colored_polygon(PackedVector2Array([at + Vector2(-w * 0.5, -hh * 0.5), at + Vector2(w * 0.3, -hh * 0.5),
		at + Vector2(w * 0.5, 0), at + Vector2(w * 0.3, hh * 0.5), at + Vector2(-w * 0.5, hh * 0.5)]), hull)
	ci.draw_rect(Rect2(at + Vector2(-w * 0.35, -hh * 0.95), Vector2(w * 0.35, hh * 0.5)), hull.darkened(0.2))
	ci.draw_circle(at + Vector2(-w * 0.55, 0), hh * 0.35, Color(1, 0.7, 0.3, 0.8))
	ci.draw_circle(at + Vector2(-w * 0.62, 0), hh * 0.5, Color(1, 0.6, 0.2, 0.25))
	if lit:
		for k in 5:
			ci.draw_rect(Rect2(at + Vector2(-w * 0.4 + k * w * 0.14, -hh * 0.15), Vector2(w * 0.06, hh * 0.25)), Color("#ffd27a"))


static func _station(ci: CanvasItem, at: Vector2, w: float, col: Color) -> void:
	ci.draw_rect(Rect2(at - Vector2(w * 0.9, w * 0.12), Vector2(w * 1.8, w * 0.24)), Color("#5a6070"))
	ci.draw_circle(at, w * 0.42, Color("#4a5060"))
	ci.draw_circle(at, w * 0.3, Color("#6a7080"))
	for k in 6:
		ci.draw_circle(at + Vector2(-w * 0.75 + k * w * 0.3, 0), w * 0.05, Color("#ffd27a"))
	_banner(ci, at + Vector2(0, -w * 0.42), w * 0.35, col)


static func _banner(ci: CanvasItem, at: Vector2, size: float, col: Color) -> void:
	ci.draw_line(at, at + Vector2(0, -size * 2.2), CREAM, maxf(size * 0.12, 1.0))
	ci.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -size * 2.2), at + Vector2(size * 1.4, -size * 1.8),
		at + Vector2(0, -size * 1.3)]), col)


static func _mochi(ci: CanvasItem, at: Vector2, w: float, col: Color) -> void:
	var face := Rect2(at - Vector2(w, w * 0.75), Vector2(w * 2, w * 1.5))
	ci.draw_rect(face.grow(w * 0.12), Color("#11141c"))
	ci.draw_rect(face, Color("#2a2f3a"))
	ci.draw_rect(face, col, false, maxf(w * 0.08, 1.0))
	ci.draw_arc(at + Vector2(-w * 0.45, 0), w * 0.22, PI, TAU, 10, Color("#4fe0ff"), maxf(w * 0.1, 1.0))
	ci.draw_arc(at + Vector2(w * 0.45, 0), w * 0.22, PI, TAU, 10, Color("#4fe0ff"), maxf(w * 0.1, 1.0))
	ci.draw_arc(at + Vector2(0, w * 0.25), w * 0.2, 0, PI, 10, Color("#4fe0ff"), maxf(w * 0.08, 1.0))


# Back-view silhouette of a lead standing at `feet`, height hgt: nova (teal coat, orange hair, lantern),
# sage (cream apron), raven (dark torn coat, red banner).
static func _crew(ci: CanvasItem, feet: Vector2, hgt: float, who: String, lantern: bool) -> void:
	var u := hgt / 5.0   # 5-head figure
	var coat := {"nova": Color("#2a7f86"), "sage": Color("#8fa86a"), "raven": Color("#2b2d36")}.get(who, Color("#5a6070")) as Color
	var hair := {"nova": Color("#e07a3a"), "sage": Color("#5a4030"), "raven": Color("#15151a")}.get(who, Color.BLACK) as Color
	ci.draw_rect(Rect2(feet + Vector2(-u * 0.55, -u * 1.5), Vector2(u * 0.4, u * 1.5)), coat.darkened(0.35))
	ci.draw_rect(Rect2(feet + Vector2(u * 0.15, -u * 1.5), Vector2(u * 0.4, u * 1.5)), coat.darkened(0.35))
	ci.draw_colored_polygon(PackedVector2Array([feet + Vector2(-u * 0.75, -u * 1.2), feet + Vector2(u * 0.75, -u * 1.2),
		feet + Vector2(u * 0.55, -u * 3.9), feet + Vector2(-u * 0.55, -u * 3.9)]), coat)
	if who == "sage":
		ci.draw_rect(Rect2(feet + Vector2(-u * 0.4, -u * 3.2), Vector2(u * 0.8, u * 1.9)), Color("#e8dcc0"))
	if who == "raven":
		for k in 3:
			ci.draw_colored_polygon(PackedVector2Array([feet + Vector2(-u * 0.75 + k * u * 0.5, -u * 1.2),
				feet + Vector2(-u * 0.5 + k * u * 0.5, -u * 0.8), feet + Vector2(-u * 0.25 + k * u * 0.5, -u * 1.2)]), coat)
		_banner(ci, feet + Vector2(u * 1.1, -u * 1.0), u * 0.9, Color("#c0392b"))
	ci.draw_circle(feet + Vector2(0, -u * 4.45), u * 0.62, Color("#e8c4a0"))
	ci.draw_circle(feet + Vector2(0, -u * 4.6), u * 0.62, hair)
	if lantern:
		var lp := feet + Vector2(u * 1.1, -u * 3.0)
		ci.draw_line(feet + Vector2(u * 0.6, -u * 3.6), lp, Color("#c9ccd1"), maxf(u * 0.08, 1.0))
		for k in 3:
			ci.draw_circle(lp, u * (0.5 + k * 0.5), Color(1, 0.85, 0.4, 0.12))
		ci.draw_rect(Rect2(lp - Vector2(u * 0.22, u * 0.3), Vector2(u * 0.44, u * 0.6)), Color("#ffd27a"))
