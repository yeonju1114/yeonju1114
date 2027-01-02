# Role: Design v4.0 mockups (ending and endless, war medals, warp, garden, dark matter); design review only
# Usage: used by tools/art/design_v40_sheet.gd (set sheet, add to tree, capture)
# Author: YeonJu / Version : 1.0
extends Control

const FCOL := {"union": Color("#8fa86a"), "colony": Color("#e07a6a"), "authority": Color("#4fb3ff"), "company": Color("#e0b030"),
	"rift": Color("#b49cf0"), "raven": Color("#d8503c"), "pirate": Color("#a08870"), "me": Color("#3fd0c0"), "none": Color("#5a6070")}
const GOLD := Color("#d4ac55")
const CREAM := Color("#f1e6c8")
const DIM := Color("#8d93ab")
const NAVY := Color("#0e1322")
const PANEL := Color("#151c31")
const ROW := Color("#1d2540")
const OKC := Color("#7fd88a")
const WARN := Color("#ff7a5a")

var sheet := "a_ending"
var ready_to_draw := false
var T := {}
var f9: Font
var f11: Font


func _ready() -> void:
	size = Vector2(1280, 720)
	T = JSON.parse_string(FileAccess.get_file_as_string("res://tools/art/design_v40_text.json"))
	f9 = load("res://assets/fonts/Galmuri9.ttf")
	f11 = load("res://assets/fonts/Galmuri11.ttf")
	ready_to_draw = T.has(sheet)


func _txt(p: Vector2, s: String, sz: int, col: Color, align := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0, big := false) -> void:
	draw_string(f11 if big else f9, p, s, align, w, sz, col)


func _panel(r: Rect2, title := "") -> void:
	draw_rect(r, PANEL)
	draw_rect(r, GOLD, false, 2)
	draw_rect(r.grow(-5), Color("#6d5a2c"), false, 1)
	if not title.is_empty():
		_txt(r.position + Vector2(16, 30), title, 18, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1, true)


func _bar(r: Rect2, k: float, col: Color) -> void:
	draw_rect(r, Color("#0a0e1c"))
	draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(k, 0.0, 1.0), r.size.y)), col)
	draw_rect(r, Color(CREAM, 0.3), false, 1)


func _star(c: Vector2, r: float, col: Color) -> void:
	for k in 4:
		draw_circle(c, r * (2.2 - k * 0.3), Color(col, 0.05 + k * 0.04))
	draw_circle(c, r, col)


func _lock(c: Vector2, col: Color) -> void:
	draw_arc(c + Vector2(0, -6), 6, PI, TAU, 12, col, 2)
	draw_rect(Rect2(c + Vector2(-8, -6), Vector2(16, 12)), col)


func _bg() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), NAVY)
	var rng := RandomNumberGenerator.new()
	rng.seed = 40
	for k in 160:
		draw_circle(Vector2(rng.randf() * 1280, rng.randf() * 720), rng.randf_range(0.4, 1.2), Color(1, 1, 1, rng.randf_range(0.1, 0.5)))

func _draw() -> void:
	if not ready_to_draw:
		return
	_bg()
	var S: Dictionary = T[sheet]
	_txt(Vector2(28, 44), str(S["title"]), 22, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	call("_sheet_" + sheet.substr(2), S)


# ---------------------------------------------------------------- a. ending scenes and the abyss lane
func _sheet_ending(S: Dictionary) -> void:
	var fl: Array = S["flow"]
	for i in fl.size():
		var r := Rect2(24 + i * 208, 62, 190, 36)
		draw_rect(r, ROW)
		draw_rect(r, GOLD if i == 3 else Color(GOLD, 0.4), false, 1)
		_txt(r.position + Vector2(0, 24), str(fl[i]), 13, CREAM, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
		if i < fl.size() - 1:
			_txt(Vector2(r.end.x + 2, r.position.y + 24), ">", 14, GOLD)
	# common cut
	var hr := Rect2(24, 112, 820, 150)
	_panel(hr, S["heart"])
	var hc := Vector2(170, 200)
	for k in 5:
		draw_circle(hc, 60.0 - k * 10.0, Color(0.5, 0.35, 0.9, 0.08 + k * 0.05))
	draw_rect(Rect2(hc.x - 6, hr.position.y + 40, 12, 110), Color(0.8, 0.9, 1.0, 0.6))
	draw_rect(Rect2(Vector2(300, 170), Vector2(34, 26)), Color("#2a2f3a"))
	draw_arc(Vector2(311, 184), 4, PI, TAU, 6, Color("#4fe0ff"), 2)
	draw_arc(Vector2(323, 184), 4, PI, TAU, 6, Color("#4fe0ff"), 2)
	_txt(Vector2(360, 190), S["heart_line"], 13, CREAM, HORIZONTAL_ALIGNMENT_LEFT, 470)
	_txt(Vector2(hr.end.x - 110, hr.position.y + 30), S["skip"], 13, DIM)
	# three endings x three cuts
	var y := 276.0
	var ri := 0
	for row in S["rows"]:
		var col := Color(str(row[1]))
		_txt(Vector2(24, y + 16), str(row[0]), 15, col, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
		for k in 3:
			var cr := Rect2(24 + k * 276, y + 24, 262, 110)
			draw_rect(cr, Color("#0a0e1c"))
			draw_rect(cr, Color(col, 0.6), false, 1)
			_cut(cr, ri, k, col)
			draw_rect(Rect2(cr.position.x, cr.end.y - 22, cr.size.x, 22), Color(0, 0, 0, 0.55))
			_txt(cr.position + Vector2(8, cr.size.y - 6), str(row[2][k]), 12, CREAM)
		y += 142
		ri += 1
	# ending dex
	var dr := Rect2(864, 112, 392, 250)
	_panel(dr, S["dex"])
	var x := dr.position.x + 16
	for it in S["dex_items"]:
		var sr := Rect2(x, dr.position.y + 50, 116, 120)
		draw_rect(sr, ROW)
		var c2 := Color(str(it[2]))
		if it[3]:
			draw_rect(sr.grow(-8), Color(c2, 0.35))
			_star(sr.get_center(), 6, c2)
		else:
			draw_rect(sr.grow(-8), Color("#0a0e1c"))
			_txt(sr.get_center() + Vector2(-8, 8), "?", 26, DIM, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
		_txt(Vector2(sr.position.x, sr.end.y + 20), str(it[0]), 14, c2, HORIZONTAL_ALIGNMENT_CENTER, sr.size.x, true)
		_txt(Vector2(sr.position.x, sr.end.y + 38), str(it[1]), 10, DIM, HORIZONTAL_ALIGNMENT_CENTER, sr.size.x)
		x += 124
	_txt(Vector2(dr.position.x + 16, dr.end.y - 10), S["dex_note"], 12, GOLD)
	# abyss lane
	var ar := Rect2(864, 376, 392, 322)
	_panel(ar, S["abyss"])
	var yy := ar.position.y + 58
	for r2 in S["abyss_rows"]:
		draw_rect(Rect2(ar.position.x + 12, yy - 20, 368, 32), ROW)
		_txt(Vector2(ar.position.x + 24, yy), str(r2[0]), 14, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
		_txt(Vector2(ar.position.x + 84, yy), str(r2[1]), 13, WARN)
		_txt(Vector2(ar.position.x + 200, yy), str(r2[2]), 12, OKC)
		yy += 38
	yy += 8
	for n in S["abyss_note"]:
		_txt(Vector2(ar.position.x + 20, yy), "· " + str(n), 12, CREAM)
		yy += 22


# Small code-drawn thumbnail per ending cut.
func _cut(r: Rect2, row: int, k: int, col: Color) -> void:
	var c := r.get_center() + Vector2(0, -10)
	match row:
		0:
			if k == 0:
				for i in 4:
					draw_arc(r.position + Vector2(40 + i * 60, 50), 18, 0, TAU, 20, col if i < 3 else Color(col, 0.3), 3)
			elif k == 1:
				var pts := [Vector2(20, 70), Vector2(70, 30), Vector2(130, 60), Vector2(190, 25), Vector2(240, 55)]
				for i in pts.size() - 1:
					draw_line(r.position + pts[i], r.position + pts[i + 1], col, 2)
				for p in pts:
					_star(r.position + p, 3, CREAM)
			else:
				draw_arc(c + Vector2(70, 0), 30, 0, TAU, 24, col, 3)
				draw_rect(Rect2(c + Vector2(-20, -6), Vector2(60, 12)), Color("#3d5a80"))
				for i in 3:
					draw_rect(Rect2(c + Vector2(-50 - i * 24, 6 + i * 6), Vector2(18, 6)), Color("#6d7a90"))
		1:
			if k == 0:
				for i in 3:
					draw_rect(Rect2(r.position + Vector2(30 + i * 80, 50), Vector2(40, 24)), Color("#5a6070"))
					draw_rect(Rect2(r.position + Vector2(48 + i * 80, 26), Vector2(14, 10)), col)
					draw_line(r.position + Vector2(48 + i * 80, 26), r.position + Vector2(48 + i * 80, 50), CREAM, 1)
			elif k == 1:
				draw_rect(Rect2(c + Vector2(-30, -16), Vector2(60, 32)), Color("#5a6070"))
				var fc := [Color("#8fa86a"), Color("#e07a6a"), Color("#4fb3ff"), Color("#b49cf0")]
				for i in 4:
					draw_rect(Rect2(c + Vector2(-110 + i * 60 + (30 if i >= 2 else 0), 24), Vector2(22, 8)), fc[i])
			else:
				for i in 5:
					draw_rect(Rect2(r.position + Vector2(14 + i * 48, 40), Vector2(40, 40)), Color("#2a2030"))
					draw_rect(Rect2(r.position + Vector2(18 + i * 48, 30), Vector2(32, 8)), [col, Color("#e07a6a"), Color("#4fb3ff"), col, Color("#7fd88a")][i])
		2:
			if k == 0:
				for i in 3:
					draw_arc(r.position + Vector2(50 + i * 80, 50), 18, 0, TAU, 20, Color(col, 0.9 - i * 0.3), 3)
					draw_line(r.position + Vector2(32 + i * 80, 50), r.position + Vector2(68 + i * 80, 50), WARN if i == 0 else DIM, 3)
			elif k == 1:
				draw_rect(Rect2(c + Vector2(-40, -8), Vector2(80, 16)), Color("#3d5a80"))
				for i in 4:
					draw_rect(Rect2(c + Vector2(-100 + i * 52, 22), Vector2(24, 7)), Color("#8a8070"))
			else:
				draw_rect(Rect2(c + Vector2(-50, -10), Vector2(100, 22)), Color("#3d5a80"))
				for i in 5:
					draw_rect(Rect2(c + Vector2(-42 + i * 18, -4), Vector2(8, 6)), Color("#ffd27a"))
				for k2 in 3:
					draw_circle(c + Vector2(0, -30), 10 + k2 * 10, Color(1, 0.85, 0.4, 0.08))


# ---------------------------------------------------------------- b. war medals and the medal shop
func _sheet_medals(S: Dictionary) -> void:
	var r := Rect2(24, 70, 820, 628)
	_panel(r, S["shop"])
	_medal(r.end - Vector2(210, r.size.y - 22), 10)
	_txt(Vector2(r.end.x - 190, r.position.y + 30), S["have"], 16, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	var tabs: Array = S["tabs"]
	for i in tabs.size():
		var tr_ := Rect2(r.position.x + 16 + i * 120, r.position.y + 48, 112, 30)
		draw_rect(tr_, Color("#1d2648") if i == 0 else ROW)
		draw_rect(tr_, GOLD if i == 0 else Color(GOLD, 0.3), false, 1)
		_txt(tr_.position + Vector2(0, 21), str(tabs[i]), 13, CREAM if i == 0 else DIM, HORIZONTAL_ALIGNMENT_CENTER, tr_.size.x)
	var y := r.position.y + 96
	for it in S["items"]:
		var rr := Rect2(r.position.x + 12, y, 796, 56)
		draw_rect(rr, ROW)
		draw_rect(Rect2(rr.position + Vector2(8, 8), Vector2(40, 40)), Color(str(it[4])))
		_txt(rr.position + Vector2(60, 24), str(it[0]), 15, CREAM, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
		_txt(rr.position + Vector2(60, 46), str(it[1]), 12, DIM)
		if str(it[3]) != "":
			_txt(rr.position + Vector2(460, 36), str(it[3]), 12, OKC if not str(it[3]).contains("5/5") else WARN)
		_medal(rr.position + Vector2(610, 28), 8)
		_txt(rr.position + Vector2(624, 34), str(it[2]), 15, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
		var done := str(it[3]).contains("5/5")
		var b := Rect2(rr.position + Vector2(690, 12), Vector2(96, 32))
		draw_rect(b, Color("#3a3020") if done else GOLD)
		_txt(b.position + Vector2(0, 22), S["sold"] if done else S["buy"], 13, DIM if done else NAVY, HORIZONTAL_ALIGNMENT_CENTER, b.size.x)
		y += 62
	_txt(Vector2(r.position.x + 16, r.end.y - 14), S["weekly"], 12, DIM)
	# earn table
	var er := Rect2(864, 70, 392, 300)
	_panel(er, S["earn"])
	var yy := er.position.y + 64
	for e in S["earn_rows"]:
		draw_rect(Rect2(er.position.x + 12, yy - 20, 368, 30), ROW)
		_txt(Vector2(er.position.x + 24, yy), str(e[0]), 13, CREAM)
		_medal(Vector2(er.end.x - 60, yy - 5), 7)
		_txt(Vector2(er.end.x - 48, yy), str(e[1]), 14, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
		yy += 36
	_txt(Vector2(er.position.x + 16, er.end.y - 16), S["pace"], 11, DIM, HORIZONTAL_ALIGNMENT_LEFT, 360)
	# war result popup
	var pr := Rect2(864, 390, 392, 250)
	_panel(pr, S["result"])
	yy = pr.position.y + 68
	for l in S["result_lines"]:
		_txt(Vector2(pr.position.x + 20, yy), str(l), 13, CREAM)
		yy += 28
	_medal(Vector2(pr.position.x + 40, yy + 30), 14)
	_txt(Vector2(pr.position.x + 64, yy + 38), S["result_medal"], 20, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1, true)


func _medal(c: Vector2, rad: float) -> void:
	draw_colored_polygon(PackedVector2Array([c + Vector2(-rad * 0.6, -rad * 1.6), c + Vector2(0, -rad * 0.6), c + Vector2(rad * 0.6, -rad * 1.6)]), Color("#d8503c"))
	draw_circle(c, rad, Color("#8a6a2a"))
	draw_circle(c, rad * 0.8, GOLD)
	_star(c, rad * 0.3, CREAM)


# ---------------------------------------------------------------- c. warp, garden, dark matter
func _sheet_late(S: Dictionary) -> void:
	var r := Rect2(24, 70, 470, 628)
	_panel(r, S["p1"])
	_txt(r.position + Vector2(16, 64), S["coords"], 17, Color("#7fe6ff"), HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	_txt(r.position + Vector2(16, 88), S["bonus"], 13, OKC)
	for side in 2:
		var x := r.position.x + 16 + side * 226
		var key := "reset" if side == 0 else "keep"
		_txt(Vector2(x, r.position.y + 124), S[key], 15, WARN if side == 0 else OKC, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
		var y := r.position.y + 150
		for it in S[key + "_items"]:
			draw_rect(Rect2(x, y - 17, 214, 24), ROW)
			_txt(Vector2(x + 8, y), str(it), 12, CREAM)
			y += 28
	var wb := Rect2(r.position.x + 16, r.position.y + 340, 438, 40)
	draw_rect(wb, Color("#2a4f7a"))
	draw_rect(wb, Color("#7fe6ff"), false, 2)
	_txt(wb.position + Vector2(0, 27), S["warp_btn"], 16, CREAM, HORIZONTAL_ALIGNMENT_CENTER, wb.size.x, true)
	_txt(r.position + Vector2(16, 416), S["research"], 15, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	var items: Array = S["res_items"]
	for i in items.size():
		var cr := Rect2(r.position.x + 16 + (i % 3) * 148, r.position.y + 430 + int(i / 3) * 90, 138, 80)
		draw_rect(cr, ROW)
		draw_rect(cr, Color(GOLD, 0.4), false, 1)
		_txt(cr.position + Vector2(0, 30), str(items[i][0]), 13, CREAM, HORIZONTAL_ALIGNMENT_CENTER, cr.size.x)
		_txt(cr.position + Vector2(0, 58), str(items[i][1]), 14, GOLD, HORIZONTAL_ALIGNMENT_CENTER, cr.size.x, true)
	# garden room
	var gr := Rect2(510, 70, 360, 628)
	_panel(gr, S["p2"])
	var room := Rect2(gr.position.x + 20, gr.position.y + 56, 320, 250)
	draw_rect(room, Color("#2d2a22"))
	draw_rect(Rect2(room.position.x, room.position.y, room.size.x, 30), Color(0.6, 0.9, 1.0, 0.15))
	draw_rect(Rect2(room.position.x, room.end.y - 20, room.size.x, 20), Color("#4a3a28"))
	var bx := room.position.x + 20
	for b in S["beds"]:
		var k: float = float(b[2])
		draw_rect(Rect2(bx, room.end.y - 46, 80, 26), Color("#5a3a22"))
		var stem := 20.0 + 50.0 * k
		draw_line(Vector2(bx + 40, room.end.y - 46), Vector2(bx + 40, room.end.y - 46 - stem), Color("#5fa85a"), 3)
		for s2 in [-1, 1]:
			draw_circle(Vector2(bx + 40 + s2 * 8, room.end.y - 46 - stem * 0.6), 5 + 4 * k, Color("#6fc06a"))
		if k >= 0.99:
			_star(Vector2(bx + 40, room.end.y - 46 - stem), 6, Color("#ffd27a"))
		bx += 100
	draw_rect(Rect2(room.position.x + 200, room.position.y + 60, 90, 10), Color("#8a6a40"))
	draw_circle(Vector2(room.position.x + 230, room.position.y + 48), 8, Color("#f1c9a5"))
	draw_rect(Rect2(room.position.x + 222, room.position.y + 56, 16, 18), Color("#5a8ad0"))
	var y2 := room.end.y + 34
	for b in S["beds"]:
		draw_rect(Rect2(gr.position.x + 16, y2 - 20, 328, 30), ROW)
		_txt(Vector2(gr.position.x + 26, y2), str(b[0]), 13, CREAM, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
		_txt(Vector2(gr.position.x + 140, y2), str(b[1]), 12, OKC)
		y2 += 36
	_txt(Vector2(gr.position.x + 16, y2 + 14), S["rest"], 12, CREAM, HORIZONTAL_ALIGNMENT_LEFT, 330)
	_txt(Vector2(gr.position.x + 16, y2 + 40), S["garden_lv"], 12, DIM)
	# dark matter research
	var dr := Rect2(886, 70, 370, 628)
	_panel(dr, S["p3"])
	_txt(dr.position + Vector2(16, 62), S["dm"], 15, Color("#b49cf0"), HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	var y3 := dr.position.y + 96
	for it in S["dm_items"]:
		var rr := Rect2(dr.position.x + 12, y3 - 22, 346, 52)
		draw_rect(rr, ROW)
		draw_rect(rr, Color("#b49cf0") if it[3] else Color(GOLD, 0.25), false, 1)
		_txt(rr.position + Vector2(12, 22), str(it[0]), 13, CREAM, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
		_txt(rr.position + Vector2(12, 42), str(it[1]), 11, DIM)
		draw_circle(rr.position + Vector2(300, 26), 7, Color("#2a1e40"))
		draw_circle(rr.position + Vector2(300, 26), 4, Color("#b49cf0"))
		_txt(rr.position + Vector2(312, 31), "OK" if it[3] else str(it[2]), 12, OKC if it[3] else CREAM)
		y3 += 58
	for l in S["dm_src"]:
		_txt(Vector2(dr.position.x + 16, y3 + 6), str(l), 11, DIM)
		y3 += 20
