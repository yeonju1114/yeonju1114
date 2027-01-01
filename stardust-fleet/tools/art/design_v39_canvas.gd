# Role: Design v3.9 mockups (manager perks, ending leanings, key systems, ...); design review only
# Usage: used by tools/art/design_v39_sheet.gd (set sheet, add to tree, capture)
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

var sheet := "a_extras"
var ready_to_draw := false
var T := {}
var f9: Font
var f11: Font


func _ready() -> void:
	size = Vector2(1280, 720)
	T = JSON.parse_string(FileAccess.get_file_as_string("res://tools/art/design_v39_text.json"))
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
	rng.seed = 39
	for k in 160:
		draw_circle(Vector2(rng.randf() * 1280, rng.randf() * 720), rng.randf_range(0.4, 1.2), Color(1, 1, 1, rng.randf_range(0.1, 0.5)))


func _draw() -> void:
	if not ready_to_draw:
		return
	_bg()
	var S: Dictionary = T[sheet]
	_txt(Vector2(28, 44), str(S["title"]), 22, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	call("_sheet_" + sheet.substr(2), S)


# ---------------------------------------------------------------- a. manager perks, leanings, key systems
func _sheet_extras(S: Dictionary) -> void:
	# 1. system panel with manager perks
	var r := Rect2(24, 70, 400, 620)
	_panel(r, S["p1"])
	_txt(r.position + Vector2(16, 62), S["sys"], 16, CREAM, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	_txt(r.position + Vector2(16, 88), S["ctl"], 14, FCOL["me"])
	_bar(Rect2(r.position + Vector2(16, 96), Vector2(368, 12)), 0.62, FCOL["me"])
	var y := r.position.y + 140
	for line in S["perks"]:
		draw_rect(Rect2(r.position.x + 12, y - 20, 376, 30), ROW)
		_txt(Vector2(r.position.x + 24, y), "✔ " + str(line), 14, OKC)
		y += 36
	y += 16
	_txt(Vector2(r.position.x + 16, y), S["shop"], 16, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	y += 16
	for d in S["decos"]:
		var rr := Rect2(r.position.x + 12, y, 376, 52)
		draw_rect(rr, ROW)
		draw_rect(Rect2(rr.position + Vector2(8, 8), Vector2(36, 36)), Color(str(d[3])))
		_txt(rr.position + Vector2(54, 22), str(d[0]), 14, CREAM)
		_txt(rr.position + Vector2(54, 42), str(d[1]), 12, DIM)
		if str(d[2]) != "":
			var tag := Rect2(rr.position + Vector2(262, 8), Vector2(104, 20))
			draw_rect(tag, Color("#1f4a40"))
			_txt(tag.position + Vector2(6, 15), str(d[2]), 12, FCOL["me"])
			_txt(rr.position + Vector2(262, 44), str(d[4]), 13, DIM)
			draw_line(rr.position + Vector2(262, 39), rr.position + Vector2(300, 39), DIM, 1)
			_txt(rr.position + Vector2(306, 44), str(d[5]), 14, GOLD)
		else:
			_txt(rr.position + Vector2(306, 44), str(d[5]), 14, GOLD)
		y += 58
	# 2. voyage log
	r = Rect2(440, 70, 400, 620)
	_panel(r, S["p2"])
	y = r.position.y + 70
	for e in S["lean"]:
		_txt(Vector2(r.position.x + 16, y), str(e[0]), 16, Color(str(e[2])), HORIZONTAL_ALIGNMENT_LEFT, -1, true)
		_txt(Vector2(r.position.x + 16, y), "%d" % int(e[1]), 16, CREAM, HORIZONTAL_ALIGNMENT_RIGHT, 368)
		_bar(Rect2(r.position + Vector2(16, y - r.position.y + 10), Vector2(368, 14)), float(e[1]) / 80.0, Color(str(e[2])))
		y += 48
		for s in e[3]:
			_txt(Vector2(r.position.x + 26, y), "· " + str(s), 12, DIM)
			y += 20
		y += 18
	draw_rect(Rect2(r.position.x + 12, y, 376, 64), Color("#22203a"))
	_txt(Vector2(r.position.x + 24, y + 26), str(S["mochi"][0]), 14, FCOL["rift"])
	_txt(Vector2(r.position.x + 24, y + 48), str(S["mochi"][1]), 13, CREAM, HORIZONTAL_ALIGNMENT_LEFT, 360)
	# 3. key system on the sector map
	r = Rect2(856, 70, 400, 620)
	_panel(r, S["p3"])
	var pos := [Vector2(920, 230), Vector2(1010, 170), Vector2(1020, 320), Vector2(1110, 250), Vector2(1190, 380)]
	for l in [[0, 1], [0, 2], [1, 3], [2, 3], [3, 4]]:
		draw_dashed_line(pos[l[0]], pos[l[1]], Color(0.6, 0.7, 0.9, 0.45), 2, 7)
	var own := ["authority", "authority", "company", "none", "authority"]
	for i in pos.size():
		draw_arc(pos[i], 18, 0, TAU, 28, FCOL[own[i]], 3)
		_star(pos[i], 6, Color("#ffd070"))
	var key: Vector2 = pos[4]
	draw_arc(key, 26, 0, TAU, 36, GOLD, 2)
	_lock(key + Vector2(0, -36), GOLD)
	_txt(key + Vector2(-70, 44), S["key_tag"], 13, GOLD, HORIZONTAL_ALIGNMENT_CENTER, 140)
	_bar(Rect2(key + Vector2(-50, 52), Vector2(100, 8)), 0.4, GOLD)
	y = r.position.y + 390
	for s in S["key_lines"]:
		_txt(Vector2(r.position.x + 18, y), "• " + str(s), 14, CREAM, HORIZONTAL_ALIGNMENT_LEFT, 370)
		y += 28
	draw_rect(Rect2(r.position.x + 12, y + 8, 376, 40), Color("#2a2410"))
	draw_rect(Rect2(r.position.x + 12, y + 8, 376, 40), GOLD, false, 1)
	_txt(Vector2(r.position.x + 24, y + 34), str(S["boss_row"]), 14, GOLD)
