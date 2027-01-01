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


# ---------------------------------------------------------------- b. part merge tiers, gacha crew look lists
const TIER_COL := [Color("#9a9ea6"), Color("#6cc36a"), Color("#4f8fe0"), Color("#f2c24a")]


func _part_icon(kind: String, tier: int, c: Vector2) -> void:
	var col: Color = TIER_COL[tier]
	var metal := Color("#8d969e")
	match kind:
		"turret":
			draw_rect(Rect2(c + Vector2(-16, 4), Vector2(32, 12)), metal)
			var barrels: int = [1, 2, 1, 3][tier]
			for k in barrels:
				draw_rect(Rect2(c + Vector2(-4, -4 - k * 5), Vector2(30, 3)), metal.lightened(0.2))
			if tier >= 2:
				draw_line(c + Vector2(26, -8), c + Vector2(44, -8), Color(col, 0.9), 3)
			if tier == 3:
				draw_arc(c + Vector2(0, 0), 20, 0, TAU, 24, Color(col, 0.7), 2)
		"solar":
			var n: int = [1, 2, 3, 3][tier]
			for k in n:
				draw_rect(Rect2(c + Vector2(-30 + k * 21, -10), Vector2(18, 20)), Color("#2f5fa0"))
				draw_rect(Rect2(c + Vector2(-30 + k * 21, -10), Vector2(18, 20)), metal, false, 1)
			if tier == 3:
				draw_rect(Rect2(c + Vector2(-32, -12), Vector2(66, 24)), Color(col, 0.35))
		"engine":
			draw_rect(Rect2(c + Vector2(-10, -8), Vector2(20, 16)), metal)
			var flame: float = [8.0, 16.0, 26.0, 34.0][tier]
			draw_colored_polygon(PackedVector2Array([c + Vector2(-10, -6), c + Vector2(-10 - flame, 0), c + Vector2(-10, 6)]),
				Color("#ffb040") if tier < 2 else col)
		"cargo":
			var boxes: int = [1, 2, 4, 4][tier]
			for k in boxes:
				draw_rect(Rect2(c + Vector2(-28 + k * 14, -8), Vector2(12, 16)), Color("#a07850") if tier < 3 else col)
	draw_rect(Rect2(c - Vector2(36, 21), Vector2(72, 42)), col, false, 2)


func _sheet_parts(S: Dictionary) -> void:
	# 1. merge window
	var r := Rect2(24, 70, 560, 620)
	_panel(r, S["p1"])
	var y := r.position.y + 60
	for row in S["stock"]:
		var rr := Rect2(r.position.x + 12, y, 200, 40)
		draw_rect(rr, ROW)
		_txt(rr.position + Vector2(10, 26), str(row[0]), 14, CREAM)
		if bool(row[1]):
			_txt(rr.position + Vector2(0, 26), S["can"], 12, OKC, HORIZONTAL_ALIGNMENT_RIGHT, 192)
		y += 46
	var a := Vector2(r.position.x + 236, r.position.y + 150)
	for k in 2:
		var slot := Rect2(a + Vector2(k * 90, 0), Vector2(80, 80))
		draw_rect(slot, Color("#0a0e1c"))
		_part_icon("turret", 0, slot.get_center())
	_txt(a + Vector2(176, 50), "→", 28, GOLD)
	var res := Rect2(a + Vector2(204, -10), Vector2(90, 100))
	draw_rect(res, Color("#0f2a20"))
	_part_icon("turret", 1, res.get_center())
	_txt(res.position + Vector2(0, 122), S["result"], 13, OKC, HORIZONTAL_ALIGNMENT_CENTER, 90)
	y = r.position.y + 310
	for s in S["compare"]:
		_txt(Vector2(r.position.x + 250, y), str(s), 14, CREAM)
		y += 24
	var btn := Rect2(r.position.x + 250, y + 10, 290, 40)
	draw_rect(btn, GOLD)
	_txt(btn.position + Vector2(0, 27), S["btn"], 16, NAVY, HORIZONTAL_ALIGNMENT_CENTER, 290, true)
	y = r.position.y + 470
	for s in S["rules"]:
		_txt(Vector2(r.position.x + 18, y), "• " + str(s), 13, DIM, HORIZONTAL_ALIGNMENT_LEFT, 530)
		y += 24
	# 2. tier looks
	r = Rect2(600, 70, 656, 290)
	_panel(r, S["p2"])
	var kinds := ["turret", "solar", "engine", "cargo"]
	for t in 4:
		_txt(Vector2(r.position.x + 150 + t * 124, r.position.y + 58), str(S["tiers"][t]), 13, TIER_COL[t], HORIZONTAL_ALIGNMENT_CENTER, 100)
	for i in kinds.size():
		var yy := r.position.y + 96 + i * 50
		_txt(Vector2(r.position.x + 18, yy + 6), str(S["kinds"][i]), 14, CREAM)
		for t in 4:
			_part_icon(kinds[i], t, Vector2(r.position.x + 200 + t * 124, yy))
	# 3. crew look lists
	r = Rect2(600, 372, 656, 318)
	_panel(r, S["p3"])
	y = r.position.y + 60
	for line in S["looks"]:
		_txt(Vector2(r.position.x + 18, y), str(line[0]), 14, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
		_txt(Vector2(r.position.x + 130, y), str(line[1]), 13, CREAM, HORIZONTAL_ALIGNMENT_LEFT, 510)
		y += 26
	_txt(Vector2(r.position.x + 18, y + 8), str(S["looks_note"]), 13, WARN, HORIZONTAL_ALIGNMENT_LEFT, 620)


# ---------------------------------------------------------------- c. economy: power curve vs boss threat, act pace
func _sheet_economy(S: Dictionary) -> void:
	var r := Rect2(24, 70, 760, 620)
	_panel(r, S["p1"])
	var base := Vector2(r.position.x + 80, r.position.y + 560)
	var h := 460.0
	var top := log(12000.0)
	var lo := log(40.0)
	for v in [50, 100, 300, 1000, 3000, 10000]:
		var y := base.y - h * (log(float(v)) - lo) / (top - lo)
		draw_line(Vector2(base.x - 6, y), Vector2(r.end.x - 20, y), Color(1, 1, 1, 0.08), 1)
		_txt(Vector2(r.position.x + 12, y + 5), str(v), 12, DIM, HORIZONTAL_ALIGNMENT_RIGHT, 56)
	var cols := [Color("#3fd0c0"), Color("#d8503c"), Color("#f2c24a")]
	var series := [S["party"], S["boss_now"], S["boss_new"]]
	for a in 6:
		var x := base.x + 30 + a * 108
		for k in 3:
			var v: float = float(series[k][a])
			var y := base.y - h * (log(v) - lo) / (top - lo)
			draw_rect(Rect2(x + k * 24, y, 20, base.y - y), cols[k])
		_txt(Vector2(x - 10, base.y + 24), "%d막" % (a + 1), 14, CREAM, HORIZONTAL_ALIGNMENT_CENTER, 90)
	for k in 3:
		draw_rect(Rect2(r.position.x + 90 + k * 210, r.position.y + 52, 14, 14), cols[k])
		_txt(Vector2(r.position.x + 110 + k * 210, r.position.y + 64), str(S["legend"][k]), 13, CREAM)
	_txt(Vector2(r.position.x + 18, r.end.y - 14), str(S["note1"]), 13, WARN)
	r = Rect2(800, 70, 456, 300)
	_panel(r, S["p2"])
	var y0 := r.position.y + 70
	var total := 0.0
	for e in S["pace"]:
		total += float(e[1])
	var x0 := r.position.x + 20
	var w := 416.0
	var acc := 0.0
	var pc := [Color("#8fa86a"), Color("#d8503c"), Color("#4fb3ff"), Color("#e07a6a"), Color("#b49cf0"), Color("#f2c24a")]
	for i in S["pace"].size():
		var e: Array = S["pace"][i]
		var ww := w * float(e[1]) / total
		draw_rect(Rect2(x0 + w * acc / total, y0, ww - 2, 34), pc[i])
		_txt(Vector2(x0 + w * acc / total, y0 + 24), str(i + 1), 13, NAVY, HORIZONTAL_ALIGNMENT_CENTER, ww)
		acc += float(e[1])
	var yy := y0 + 64
	for e in S["pace"]:
		_txt(Vector2(x0, yy), "%s  %s" % [e[0], e[2]], 13, CREAM)
		yy += 22
	r = Rect2(800, 384, 456, 306)
	_panel(r, S["p3"])
	yy = r.position.y + 62
	for e in S["fixes"]:
		_txt(Vector2(r.position.x + 18, yy), "• " + str(e), 13, CREAM, HORIZONTAL_ALIGNMENT_LEFT, 420)
		yy += 26


# ---------------------------------------------------------------- d. first 30 minutes: steps, pointer, tab unlocks
func _sheet_onboarding(S: Dictionary) -> void:
	var r := Rect2(24, 70, 380, 620)
	_panel(r, S["p1"])
	var y := r.position.y + 62
	for i in S["steps"].size():
		var e: Array = S["steps"][i]
		var done: bool = i < 3
		var cur: bool = i == 3
		var row := Rect2(r.position.x + 12, y - 20, 356, 50)
		draw_rect(row, Color("#2a2410") if cur else ROW)
		if cur:
			draw_rect(row, GOLD, false, 2)
		draw_circle(row.position + Vector2(18, 25), 10, OKC if done else (GOLD if cur else Color("#3a425c")))
		_txt(row.position + Vector2(8, 30), str(i + 1), 12, NAVY, HORIZONTAL_ALIGNMENT_CENTER, 20)
		_txt(row.position + Vector2(38, 22), str(e[1]), 14, DIM if done else CREAM)
		_txt(row.position + Vector2(38, 42), "%s · %s" % [e[0], e[2]], 12, DIM)
		y += 56
	# 2. mock screen
	r = Rect2(420, 70, 560, 620)
	_panel(r, S["p2"])
	var scr := Rect2(r.position + Vector2(16, 50), Vector2(528, 420))
	draw_rect(scr, Color("#0a0e1c"))
	for cx in 6:
		for cy in 3:
			var cell := Rect2(scr.position + Vector2(70 + cx * 66, 110 + cy * 66), Vector2(60, 60))
			draw_rect(cell, Color("#3a3028") if cx < 3 else Color("#1a1e2a"))
			draw_rect(cell, Color("#5a4a3a"), false, 1)
	draw_rect(Rect2(scr.position + Vector2(70, 110), Vector2(124, 60)), Color("#6a5a3a"))
	_txt(scr.position + Vector2(70, 146), S["room"], 13, CREAM, HORIZONTAL_ALIGNMENT_CENTER, 124)
	draw_rect(scr, Color(0, 0, 0, 0.35))
	var tgt := Rect2(scr.position + Vector2(268, 110), Vector2(60, 60))
	draw_rect(tgt, Color("#1a1e2a"))
	_txt(tgt.position + Vector2(0, 38), "+", 26, CREAM, HORIZONTAL_ALIGNMENT_CENTER, 60, true)
	draw_rect(tgt.grow(6), GOLD, false, 3)
	draw_colored_polygon(PackedVector2Array([tgt.get_center() + Vector2(0, -52), tgt.get_center() + Vector2(-12, -72),
		tgt.get_center() + Vector2(12, -72)]), GOLD)
	var bub := Rect2(scr.position + Vector2(14, 310), Vector2(360, 84))
	draw_rect(bub, Color("#22203a"))
	draw_rect(bub, FCOL["rift"], false, 2)
	draw_rect(Rect2(bub.position + Vector2(10, 14), Vector2(54, 44)), Color("#dff4ff"))
	_txt(bub.position + Vector2(10, 44), "^ ^", 18, Color("#2a6ad0"), HORIZONTAL_ALIGNMENT_CENTER, 54, true)
	_txt(bub.position + Vector2(76, 30), str(S["mochi"][0]), 14, CREAM)
	_txt(bub.position + Vector2(76, 54), str(S["mochi"][1]), 14, CREAM)
	var todo := Rect2(scr.end - Vector2(170, 410), Vector2(160, 30))
	draw_rect(todo, PANEL)
	draw_rect(todo, GOLD, false, 1)
	_txt(todo.position + Vector2(0, 21), str(S["todo"]), 13, GOLD, HORIZONTAL_ALIGNMENT_CENTER, 160)
	var tabs: Array = S["tabs"]
	var tw := 528.0 / tabs.size()
	for i in tabs.size():
		var t: Array = tabs[i]
		var tr_ := Rect2(Vector2(scr.position.x + i * tw, scr.end.y + 10), Vector2(tw - 4, 44))
		var open := bool(t[1])
		draw_rect(tr_, ROW if open else Color("#12162a"))
		_txt(tr_.position + Vector2(0, 28), str(t[0]), 12, CREAM if open else Color(DIM, 0.5), HORIZONTAL_ALIGNMENT_CENTER, tw - 4)
		if not open:
			_lock(tr_.position + Vector2(tw - 14, 12), Color(DIM, 0.6))
		if str(t[2]) != "":
			draw_rect(Rect2(tr_.position + Vector2(2, -8), Vector2(30, 14)), WARN)
			_txt(tr_.position + Vector2(2, 3), str(t[2]), 10, NAVY, HORIZONTAL_ALIGNMENT_CENTER, 30)
	y = r.position.y + 560
	for s in S["screen_notes"]:
		_txt(Vector2(r.position.x + 18, y), "• " + str(s), 13, DIM, HORIZONTAL_ALIGNMENT_LEFT, 530)
		y += 22
	# 3. tab unlocks
	r = Rect2(996, 70, 260, 620)
	_panel(r, S["p3"])
	y = r.position.y + 64
	for e in S["unlocks"]:
		_txt(Vector2(r.position.x + 16, y), str(e[0]), 14, GOLD)
		_txt(Vector2(r.position.x + 16, y + 20), str(e[1]), 13, CREAM, HORIZONTAL_ALIGNMENT_LEFT, 230)
		y += 52


# ---------------------------------------------------------------- e. Steam Auto-Cloud and the quit / start flow
func _box(r: Rect2, text: String, col: Color, fill := Color("#1d2540")) -> void:
	draw_rect(r, fill)
	draw_rect(r, col, false, 2)
	var lines := text.split("\n")
	var y := r.position.y + r.size.y * 0.5 - (lines.size() - 1) * 10.0 + 5.0
	for l in lines:
		_txt(Vector2(r.position.x, y), l, 13, CREAM, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
		y += 20.0


func _arrow(a: Vector2, b: Vector2, col: Color) -> void:
	draw_line(a, b, col, 2)
	var d := (b - a).normalized()
	var n := Vector2(-d.y, d.x)
	draw_colored_polygon(PackedVector2Array([b, b - d * 10 + n * 5, b - d * 10 - n * 5]), col)


func _sheet_save(S: Dictionary) -> void:
	var r := Rect2(24, 70, 600, 620)
	_panel(r, S["p1"])
	var cloud := Rect2(r.position + Vector2(200, 60), Vector2(200, 70))
	_box(cloud, str(S["cloud"]), FCOL["authority"], Color("#16304a"))
	var osx := [r.position.x + 20, r.position.x + 212, r.position.x + 404]
	for i in 3:
		var b := Rect2(Vector2(osx[i], r.position.y + 210), Vector2(176, 110))
		_box(b, str(S["os"][i]), GOLD)
		_arrow(b.position + Vector2(88, 0), cloud.get_center() + Vector2((i - 1) * 60, 36), Color(FCOL["authority"], 0.8))
	var y := r.position.y + 360
	for s in S["cloud_notes"]:
		_txt(Vector2(r.position.x + 18, y), "• " + str(s), 13, CREAM, HORIZONTAL_ALIGNMENT_LEFT, 570)
		y += 26
	r = Rect2(640, 70, 616, 330)
	_panel(r, S["p2"])
	var steps: Array = S["quit"]
	var bx := r.position.x + 16
	for i in steps.size():
		var b := Rect2(Vector2(bx + i * 150, r.position.y + 60), Vector2(134, 64))
		_box(b, str(steps[i]), GOLD)
		if i > 0:
			_arrow(Vector2(b.position.x - 14, b.get_center().y), Vector2(b.position.x - 2, b.get_center().y), GOLD)
	var fail := Rect2(Vector2(bx + 300, r.position.y + 170), Vector2(290, 120))
	draw_rect(fail, Color("#3a1418"))
	draw_rect(fail, WARN, false, 2)
	_txt(fail.position + Vector2(0, 30), str(S["fail"][0]), 14, CREAM, HORIZONTAL_ALIGNMENT_CENTER, 290)
	for k in 3:
		var bb := Rect2(fail.position + Vector2(10 + k * 92, 62), Vector2(86, 40))
		draw_rect(bb, ROW)
		draw_rect(bb, GOLD if k == 0 else DIM, false, 1)
		_txt(bb.position + Vector2(0, 26), str(S["fail"][k + 1]), 12, CREAM, HORIZONTAL_ALIGNMENT_CENTER, 86)
	_arrow(Vector2(bx + 367, r.position.y + 124), Vector2(bx + 367, r.position.y + 168), WARN)
	_txt(Vector2(bx + 374, r.position.y + 152), str(S["fail_tag"]), 12, WARN)
	var fy := r.position.y + 196
	for s in S["focus"]:
		_txt(Vector2(r.position.x + 18, fy), str(s), 13, DIM)
		fy += 24
	r = Rect2(640, 412, 616, 278)
	_panel(r, S["p3"])
	steps = S["start"]
	for i in steps.size():
		var b := Rect2(Vector2(r.position.x + 16 + i * 150, r.position.y + 62), Vector2(134, 74))
		_box(b, str(steps[i]), FCOL["me"])
		if i > 0:
			_arrow(Vector2(b.position.x - 14, b.get_center().y), Vector2(b.position.x - 2, b.get_center().y), FCOL["me"])
	y = r.position.y + 170
	for s in S["start_notes"]:
		_txt(Vector2(r.position.x + 18, y), "• " + str(s), 13, CREAM, HORIZONTAL_ALIGNMENT_LEFT, 590)
		y += 26
