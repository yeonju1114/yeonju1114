# Role: Crew and item card (card_design.md 2-3): grade frame, painted-look art window (or assets/cards file), flip
# Usage: var c := CardView.crew(def, look); c.set_card_size(Vector2(150, 222)); c.face_up = false; c.flip()
# Author: YeonJu / Version : 1.0
class_name CardView
extends Control

signal clicked(card: CardView)

const GRADE_COLS := [  # [outer, inner, accent] per grade 1-5 (card_design.md 2)
	[Color("#6b6f78"), Color("#3a3d44"), Color("#a8adb6")],
	[Color("#b8733a"), Color("#5a3320"), Color("#e0a068")],
	[Color("#5f7fa8"), Color("#263650"), Color("#a8c8f0")],
	[Color("#9a5fd8"), Color("#311a50"), Color("#e0b8ff")],
	[Color("#e0b040"), Color("#4a3410"), Color("#fff0b0")],
]
const RACE_SKY := {  # art window [top, bottom]
	"human": [Color("#e8a060"), Color("#3a2030")], "android": [Color("#7fb8d8"), Color("#1c2638")],
	"demon": [Color("#d8503c"), Color("#2a0c14")], "xeno": [Color("#6fd0a0"), Color("#102a28")],
	"cyborg": [Color("#c0a070"), Color("#2a2018")], "ether": [Color("#b49cf0"), Color("#1a1038")],
}
const ITEM_SKY := [Color("#8a8f98"), Color("#6cc36a"), Color("#4f8fe0"), Color("#a46be0"), Color("#e0b040")]
const ART_DIR := "res://assets/cards/%s/%s.png"
const FLIP_SEC := 0.28

var kind := "crew"        # "crew" or "item"
var def: Dictionary = {}
var look: Dictionary = {}
var face_up := true
var count := 0            # item count tag (0 = none)
var tag_text := ""        # corner tag, e.g. NEW or shards
var tag_color := Color("#ff6a5a")
var charge := false       # face-down high grade: glow and shake before the flip
var t := 0.0
var _art: ArtWindow
var _top: FrameTop
var _flipping := false


static func crew(crew_def: Dictionary, crew_look: Dictionary = {}) -> CardView:
	var c := CardView.new()
	c.kind = "crew"
	c.def = crew_def
	c.look = crew_look if not crew_look.is_empty() else CrewArt.look_for(crew_def)
	return c


static func item(item_def: Dictionary, n: int = 0) -> CardView:
	var c := CardView.new()
	c.kind = "item"
	c.def = item_def
	c.count = n
	return c


# File art if present (assets/cards), else null and the window paints code art.
static func art_texture(card_kind: String, id: String) -> Texture2D:
	if id.is_empty():
		return null
	var path := ART_DIR % [card_kind, id]
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	pivot_offset = size * 0.5


func grade() -> int:
	return clampi(int(def.get("grade", 1)), 1, 5)


func cols() -> Array:
	return GRADE_COLS[grade() - 1]


func set_card_size(s: Vector2) -> void:
	custom_minimum_size = s
	size = s
	pivot_offset = s * 0.5
	if _art != null:
		_layout_art()


func _ready() -> void:
	_art = ArtWindow.new()
	_art.card = self
	add_child(_art)
	_layout_art()
	_top = FrameTop.new()
	_top.card = self
	add_child(_top)
	_art.visible = face_up
	_top.visible = face_up
	_layout_art()
	resized.connect(_layout_art)


func _layout_art() -> void:
	pivot_offset = size * 0.5
	if _art != null:
		_art.position = Vector2(size.x * 0.07, size.y * 0.09)
		_art.size = Vector2(size.x * 0.86, size.y * 0.62)
	if _top != null:
		_top.size = size


func _process(delta: float) -> void:
	t += delta
	if charge and not face_up and not _flipping:
		rotation = sin(t * 38.0) * 0.025
	queue_redraw()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		clicked.emit(self)
		accept_event()


# Turn face up. animate false for tests and "skip".
func flip(animate: bool = true) -> void:
	if face_up or _flipping:
		return
	rotation = 0.0
	if not animate or not is_inside_tree():
		_show_face()
		return
	_flipping = true
	var tw := create_tween()
	tw.tween_property(self, "scale:x", 0.0, FLIP_SEC * 0.5)
	tw.tween_callback(_show_face)
	tw.tween_property(self, "scale:x", 1.0, FLIP_SEC * 0.5)
	tw.tween_callback(func() -> void: _flipping = false)


func _show_face() -> void:
	face_up = true
	charge = false
	rotation = 0.0
	if _art != null:
		_art.visible = true
		_top.visible = true
	queue_redraw()


# Race and role for crew; the main effect for gear (card_design.md 2).
func info_line() -> String:
	if kind == "crew":
		return "%s · %s" % [tr("race." + str(def.get("race", look.get("race", "")))), tr("role." + str(def.get("role", "")))]
	if float(def.get("power", 0.0)) > 0.0:
		return tr("ui.card_power") % int(round(float(def["power"]) * 100.0))
	if float(def.get("work", 0.0)) > 0.0:
		return tr("ui.card_work") % int(round(float(def["work"]) * 100.0))
	return tr("ui.card_material")


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	if not face_up:
		_draw_back(r)
		return
	var cc := cols()
	var g := grade()
	if g >= 4:
		for k in 4:
			draw_rect(r.grow(8.0 - k * 2.0), Color(cc[2], 0.06 + k * 0.05 + 0.03 * sin(t * 3.0)))
	draw_rect(r, cc[0])
	draw_rect(r.grow(-4), cc[1])


func _draw_back(r: Rect2) -> void:
	if charge:
		var glow: Color = GRADE_COLS[grade() - 1][2]
		for k in 4:
			draw_rect(r.grow(10.0 - k * 2.5), Color(glow, 0.08 + k * 0.06 + 0.06 * sin(t * 9.0)))
	draw_rect(r, Color("#151c31"))
	draw_rect(r, UiFrame.GOLD, false, 3)
	draw_rect(r.grow(-7), UiFrame.GOLD_DIM, false, 1)
	var c := r.get_center()
	var s := minf(size.x, size.y)
	for k in 4:
		draw_arc(c, s * (0.08 + k * 0.09), 0, TAU, 32, Color(0.83, 0.67, 0.33, 0.6 - k * 0.12), 2)
	draw_circle(c, s * 0.05, Color("#f2c75c"))


# Frame decorations over the art window: corners, name plate, stars, info line, tags.
class FrameTop extends Control:
	var card: CardView

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var s := size
		var g := card.grade()
		var cc := card.cols()
		var art := Rect2(s.x * 0.07, s.y * 0.09, s.x * 0.86, s.y * 0.62)
		draw_rect(art, cc[0], false, 3)
		for p in [Vector2(6, 6), Vector2(s.x - 6, 6), Vector2(6, s.y - 6), Vector2(s.x - 6, s.y - 6)]:
			_corner(p, g, cc)
		var big := s.x > 120.0
		var plate := Rect2(s.x * 0.05, s.y * 0.73, s.x * 0.9, s.y * 0.12)
		draw_rect(plate, Color(cc[1]).darkened(0.3))
		draw_rect(plate, cc[0], false, 2)
		var fs := int(clampf(s.x * 0.085, 11, 22))
		var name_key := str(card.def.get("name_key", card.def.get("id", "")))
		UiFrame.text(self, Vector2(plate.position.x, plate.get_center().y + fs * 0.38), tr(name_key), fs, UiFrame.CREAM,
			HORIZONTAL_ALIGNMENT_CENTER, plate.size.x)
		var st := s.x * 0.06
		for k in g:
			var c := Vector2(s.x * 0.5 + (k - (g - 1) * 0.5) * st * 1.3, s.y * 0.9)
			var pts := PackedVector2Array()
			for j in 10:
				var a := -PI / 2 + j * PI / 5
				pts.append(c + Vector2(cos(a), sin(a)) * (st * 0.55 if j % 2 == 0 else st * 0.24))
			draw_colored_polygon(pts, cc[2])
		if big:
			UiFrame.text(self, Vector2(s.x * 0.1, s.y * 0.068), tr("ui.card_grade_%d" % g), int(clampf(s.x * 0.06, 11, 15)), cc[2])
			UiFrame.text(self, Vector2(0, s.y * 0.975), card.info_line(), int(clampf(s.x * 0.065, 10, 15)), Color("#c9bda0"),
				HORIZONTAL_ALIGNMENT_CENTER, s.x)
		if card.count > 0:
			UiFrame.text(self, Vector2(art.position.x, art.end.y - 8), "x%d" % card.count, int(clampf(s.x * 0.1, 12, 24)),
				UiFrame.CREAM, HORIZONTAL_ALIGNMENT_RIGHT, art.size.x - 8)
		if card.tag_text != "":
			var tf := int(clampf(s.x * 0.08, 11, 16))
			var tw := UiFrame.font().get_string_size(card.tag_text, HORIZONTAL_ALIGNMENT_LEFT, -1, tf).x + 10.0
			var tr_rect := Rect2(Vector2(s.x - tw - 4, 4), Vector2(tw, tf + 6))
			draw_rect(tr_rect, card.tag_color.darkened(0.55))
			draw_rect(tr_rect, card.tag_color, false, 1)
			UiFrame.text(self, tr_rect.position + Vector2(5, tf + 1), card.tag_text, tf, card.tag_color.lightened(0.2))

	func _corner(p: Vector2, g: int, cc: Array) -> void:
		match g:
			1:
				draw_circle(p, 2.5, cc[2])
			2:
				draw_circle(p, 3.5, cc[2])
				draw_circle(p, 1.5, cc[1])
			3:
				draw_rect(Rect2(p - Vector2(4, 4), Vector2(8, 8)), cc[2])
			4:
				draw_colored_polygon(PackedVector2Array([p + Vector2(0, -6), p + Vector2(4, 0), p + Vector2(0, 6),
					p + Vector2(-4, 0)]), cc[2])
			_:
				var pts := PackedVector2Array()
				for j in 10:
					var a := -PI / 2 + j * PI / 5 + card.t * 0.8
					pts.append(p + Vector2(cos(a), sin(a)) * (7.0 if j % 2 == 0 else 3.0))
				draw_colored_polygon(pts, cc[2])


class ArtWindow extends Control:
	var card: CardView
	var _tex: Texture2D
	var _tex_checked := false

	func _init() -> void:
		clip_contents = true
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 2.0 or h < 2.0:
			return
		if not _tex_checked:
			_tex_checked = true
			_tex = CardView.art_texture(card.kind, str(card.def.get("id", "")))
		if _tex != null:
			draw_texture_rect(_tex, Rect2(Vector2.ZERO, size), false)
		else:
			_paint(w, h)
		for k in 3:
			draw_rect(Rect2(Vector2.ZERO, size).grow(-k * 2.0), Color(0, 0, 0, 0.14), false, 2)

	# Painted-look code art: race sky, soft key light, stars, ground, rim-lit figure (card_design.md 3).
	func _paint(w: float, h: float) -> void:
		var top := Color("#5a6a90")
		var bot := Color("#141a2e")
		if card.kind == "crew":
			var sky: Array = CardView.RACE_SKY.get(str(card.look.get("race", "human")), [top, bot])
			top = sky[0]
			bot = sky[1]
		else:
			top = CardView.ITEM_SKY[clampi(int(card.def.get("grade", 1)), 1, 5) - 1]
			bot = Color("#10141f")
		draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(w, 0), Vector2(w, h), Vector2(0, h)]),
			PackedColorArray([top, top.darkened(0.2), bot, bot]))
		var light := Vector2(w * 0.72, h * 0.18)
		for k in 6:
			draw_circle(light, h * (0.55 - k * 0.08), Color(1, 0.95, 0.85, 0.035))
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(str(card.def.get("id", "")))
		for k in 16:
			var tw := 0.5 + 0.5 * sin(card.t * 2.0 + k)
			draw_circle(Vector2(rng.randf() * w, rng.randf() * h * 0.6), rng.randf_range(0.5, 1.3),
				Color(1, 1, 1, rng.randf_range(0.15, 0.5) * tw))
		draw_polygon(PackedVector2Array([Vector2(0, h * 0.84), Vector2(w, h * 0.8), Vector2(w, h), Vector2(0, h)]),
			PackedColorArray([Color(0, 0, 0, 0.45), Color(0, 0, 0, 0.45), Color(0, 0, 0, 0.8), Color(0, 0, 0, 0.8)]))
		if card.kind == "crew":
			var sc := h / 62.0
			var feet := Vector2(w * 0.5, h * 1.12)
			CrewArt.draw_figure(self, feet + Vector2(sc * 1.2, 0), sc, card.look, card.t)  # rim light pass
			draw_rect(Rect2(Vector2.ZERO, size), Color(top.lightened(0.3), 0.16))
			CrewArt.draw_figure(self, feet, sc, card.look, card.t)
			draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w * 0.35, 0), Vector2(0, h)]),
				PackedColorArray([Color(0, 0, 0, 0.18), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.0)]))
		else:
			var slot := str(card.def.get("slot", ""))
			var col: Color = top.lightened(0.25)
			UiFrame.rays(self, Vector2(w * 0.5, h * 0.48), h * 0.62, col, 0.1 + 0.03 * sin(card.t * 2.0))
			UiFrame.icon(self, slot if slot != "" else "material", Vector2(w * 0.5, h * 0.48), w * 0.24, col)
