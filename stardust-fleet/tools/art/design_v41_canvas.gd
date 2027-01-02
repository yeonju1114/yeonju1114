# Role: Design v4.1 crew roster mockups: cards from tools/art/design_v41_roster.json drawn with the game's CardView; review only
# Usage: used by tools/art/design_v41_sheet.gd (set sheet, add to tree, capture)
# Author: YeonJu / Version : 1.0
extends Control

const GOLD := Color("#d4ac55")
const CREAM := Color("#f1e6c8")
const DIM := Color("#8d93ab")
const NAVY := Color("#0e1322")
const ROW := Color("#1d2540")
const MYTH := Color("#9fe8ff")
const ROLE_KO := {"mining": "채굴", "refining": "정련", "trade": "교역", "combat": "전투", "explore": "탐사", "repair": "정비"}
const GRADE_TINT := [Color("#8a8f98"), Color("#c87a40"), Color("#5a8ac0"), Color("#b07ae0"), Color("#e0b040"), Color("#9fe8ff")]

var sheet := "a_grades"
var T := {}
var roster: Array = []
var f9: Font
var f11: Font
var _myth_cards: Array = []   # Rect2 of grade 6 cards, framed in _draw


func _ready() -> void:
	size = Vector2(1280, 720)
	T = JSON.parse_string(FileAccess.get_file_as_string("res://tools/art/design_v41_text.json"))
	roster = JSON.parse_string(FileAccess.get_file_as_string("res://tools/art/design_v41_roster.json"))
	f9 = load("res://assets/fonts/Galmuri9.ttf")
	f11 = load("res://assets/fonts/Galmuri11.ttf")
	match sheet:
		"a_grades":
			var pick := ["crew_human_002", "crew_human_003", "crew_human_005", "crew_human_007", "crew_human_009", "crew_human_010"]
			for i in 6:
				_card(_by_id(pick[i]), Rect2(34 + i * 206, 92, 170, 252))
		"b_heroes":
			var k := 0
			for e in roster:
				if int(e["grade"]) == 4:
					_card(e, Rect2(30 + (k % 5) * 250, 70 + (k / 5) * 322, 150, 222))
					k += 1
		"c_legends":
			var k := 0
			for e in roster:
				if int(e["grade"]) >= 5:
					_card(e, Rect2(24 + (k % 4) * 314, 64 + (k / 4) * 328, 150, 222))
					k += 1
		"d_common":
			for g in [1, 2, 3]:
				var k := 0
				for e in roster:
					if int(e["grade"]) == g:
						_card(e, Rect2(120 + k * 128, 46 + (g - 1) * 226, 112, 166))
						k += 1
	if not _myth_cards.is_empty():   # gate frame of myth cards, drawn over the card controls
		var ov := Overlay.new()
		ov.owner_canvas = self
		ov.size = size
		ov.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(ov)


func _by_id(id: String) -> Dictionary:
	for e in roster:
		if str(e["id"]) == id:
			return e
	return {}


# Game card for a roster entry (grade 6 uses the grade 5 frame plus the gate ring drawn over it).
func _card(e: Dictionary, r: Rect2) -> void:
	var def := {"id": e["id"], "name_key": e["name"], "race": e["race"], "grade": mini(int(e["grade"]), 5), "role": e["role"],
		"traits": e["traits"], "body": e["body"], "look_slots": {"hair": e["hair"], "mark": e["mark"], "prop": e["prop"]},
		"portrait_parts": {"base": e["race"], "head": hash(e["id"]) % 4, "eye": hash(e["name"]) % 4, "deco": 0}}
	var cv := CardView.crew(def)
	cv.set_card_size(r.size)
	cv.position = r.position
	add_child(cv)
	if int(e["grade"]) == 6:
		_myth_cards.append(r)


func _txt(p: Vector2, s: String, sz: int, col: Color, align := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0, big := false) -> void:
	draw_string(f11 if big else f9, p, s, align, w, sz, col)


func _wrap(p: Vector2, s: String, sz: int, col: Color, w: float, lines := 3) -> void:
	draw_multiline_string(f9, p, s, HORIZONTAL_ALIGNMENT_LEFT, w, sz, lines, col)


func _swatch(p: Vector2, cols: Array) -> void:
	for i in cols.size():
		draw_rect(Rect2(p + Vector2(i * 16, 0), Vector2(14, 10)), Color(str(cols[i])))


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), NAVY)
	var S: Dictionary = T[sheet]
	_txt(Vector2(24, 38), str(S["title"]), 22, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	match sheet:
		"a_grades":
			_txt(Vector2(24, 66), str(T["a_grades"]["note"]), 14, DIM)
			var cols: Array = S["cols"]
			for i in cols.size():
				var x: float = 34.0 + i * 206
				var y: float = 366.0
				draw_rect(Rect2(x - 6, y - 14, 182, 330), ROW)
				draw_rect(Rect2(x - 6, y - 14, 182, 4), GRADE_TINT[i])
				for j in cols[i].size():
					var big: bool = j == 0
					_txt(Vector2(x, y + 14 + j * 50), str(S["rows"][j]), 11, DIM)
					_wrap(Vector2(x, y + 32 + j * 50), str(cols[i][j]), 15 if big else 13, GRADE_TINT[i] if big else CREAM, 170, 2)
		"b_heroes":
			var k := 0
			for e in roster:
				if int(e["grade"]) != 4:
					continue
				var x: float = 30.0 + (k % 5) * 250
				var y: float = 70.0 + (k / 5) * 322 + 236
				_swatch(Vector2(x + 160, y - 110), e["colors"])
				_wrap(Vector2(x, y + 12), "%s: %s" % [S["sil"], e["sil"]], 12, CREAM, 236, 2)
				_wrap(Vector2(x, y + 44), "%s: %s" % [S["prop"], e["new_prop"]], 12, Color("#b07ae0"), 236, 1)
				var pc := Color(str(e["colors"][1]))
				if pc.get_luminance() < 0.3:
					pc = Color(str(e["colors"][0])).lightened(0.2)
				_draw_prop(Vector2(x + 188, y - 146), str(e["new_prop"]), pc)
				k += 1
		"c_legends":
			var k := 0
			for e in roster:
				if int(e["grade"]) < 5:
					continue
				var x: float = 24.0 + (k % 4) * 314
				var y: float = 64.0
				y += (k / 4) * 328
				var myth: bool = int(e["grade"]) == 6
				var tint: Color = MYTH if myth else GOLD
				_txt(Vector2(x + 158, y + 18), "%s %s" % ["★6" if myth else "★5", e["name"]], 17, tint, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
				_swatch(Vector2(x + 158, y + 28), e["colors"])
				_wrap(Vector2(x + 158, y + 56), str(e["bio"]), 12, CREAM, 140, 7)
				_wrap(Vector2(x + 158, y + 160), str(e["sil"]), 12, DIM, 140, 3)
				_txt(Vector2(x + 158, y + 214), str(e["new_prop"]), 12, Color("#b07ae0"), HORIZONTAL_ALIGNMENT_LEFT, 140)
				if myth:
					_wrap(Vector2(x, y + 246), "%s: %s" % [S["get"], e["get"]], 12, MYTH, 290, 2)
				k += 1
		"d_common":
			for g in [1, 2, 3]:
				var y: float = 46.0 + (g - 1) * 226
				_txt(Vector2(24, y + 20), str(S["g%d" % g]), 15, GRADE_TINT[g - 1], HORIZONTAL_ALIGNMENT_LEFT, -1, true)
				var k := 0
				for e in roster:
					if int(e["grade"]) != g:
						continue
					var x: float = 120.0 + k * 128
					_txt(Vector2(x, y + 182), str(ROLE_KO.get(str(e["role"]), "")), 12, GRADE_TINT[g - 1], HORIZONTAL_ALIGNMENT_CENTER, 112)
					_wrap(Vector2(x, y + 198), str(e["bio"]), 10, DIM, 112, 2)
					k += 1


# Small code-drawn icon for a hero's new story prop (shape by keyword; placeholder for real art).
func _draw_prop(c: Vector2, name: String, col: Color) -> void:
	draw_circle(c, 26, Color(0, 0, 0, 0.35))
	draw_arc(c, 26, 0, TAU, 24, Color(col, 0.8), 1.5)
	var dark := col.darkened(0.4)
	if name.contains("갈고리"):
		draw_arc(c + Vector2(0, 4), 10, 0, PI * 1.3, 12, col, 3)
		draw_line(c + Vector2(10, 4), c + Vector2(10, -16), col, 3)
	elif name.contains("장부"):
		draw_rect(Rect2(c - Vector2(12, 14), Vector2(24, 28)), dark)
		draw_rect(Rect2(c - Vector2(12, 14), Vector2(5, 28)), col)
	elif name.contains("열쇠"):
		draw_circle(c + Vector2(-8, 0), 7, col)
		draw_line(c + Vector2(-2, 0), c + Vector2(16, 0), col, 3)
		draw_line(c + Vector2(12, 0), c + Vector2(12, 7), col, 3)
	elif name.contains("가면"):
		draw_circle(c, 14, CREAM)
		draw_arc(c + Vector2(0, 3), 7, 0, PI, 10, dark, 2)
		draw_circle(c + Vector2(-5, -4), 2, dark)
		draw_circle(c + Vector2(5, -4), 2, dark)
	elif name.contains("조개"):
		for i in 5:
			draw_line(c + Vector2(0, 12), c + Vector2(-14 + i * 7, -8), col, 2)
		draw_arc(c + Vector2(0, 12), 16, PI * 1.15, PI * 1.85, 12, col, 2)
	elif name.contains("창"):
		draw_line(c + Vector2(-16, 16), c + Vector2(14, -14), dark, 3)
		draw_colored_polygon(PackedVector2Array([c + Vector2(14, -14), c + Vector2(8, -18), c + Vector2(18, -22)]), col)
	elif name.contains("블레이드"):
		draw_colored_polygon(PackedVector2Array([c + Vector2(-14, 12), c + Vector2(12, -16), c + Vector2(16, -12), c + Vector2(-10, 16)]), col)
	elif name.contains("증류병"):
		draw_circle(c + Vector2(0, 6), 10, Color(col, 0.7))
		draw_rect(Rect2(c + Vector2(-3, -16), Vector2(6, 14)), col)
	elif name.contains("종"):
		draw_colored_polygon(PackedVector2Array([c + Vector2(-12, 10), c + Vector2(-8, -10), c + Vector2(8, -10), c + Vector2(12, 10)]), col)
		draw_circle(c + Vector2(0, 13), 3, CREAM)
	else:
		draw_rect(Rect2(c + Vector2(-14, -2), Vector2(22, 8)), dark)
		draw_rect(Rect2(c + Vector2(6, -10), Vector2(8, 24)), col)


class Overlay extends Control:
	var owner_canvas: Control

	func _draw() -> void:
		owner_canvas.draw_myth_on(self)


func draw_myth_on(ci: CanvasItem) -> void:
	for r in _myth_cards:
		var rr: Rect2 = r
		ci.draw_rect(rr.grow(4), MYTH, false, 3.0)
		ci.draw_rect(rr.grow(8), Color(MYTH, 0.35), false, 2.0)
		for c in [rr.position, Vector2(rr.end.x, rr.position.y), Vector2(rr.position.x, rr.end.y), rr.end]:
			ci.draw_arc(c, 12, 0, TAU, 20, MYTH, 2.0)
			ci.draw_circle(c, 4, CREAM)
		ci.draw_arc(Vector2(rr.get_center().x, rr.position.y + rr.size.y * 0.32), rr.size.x * 0.42, PI * 1.05, PI * 1.95, 24,
			Color(MYTH, 0.8), 2.0)
