# Role: Galaxy design v3.8 mockups: galaxy of 6 sectors, sector map, star system contest, fleet battle; design review only
# Usage: used by tools/art/galaxy_mock_sheet.gd (set sheet, add to tree, capture)
# Author: YeonJu / Version : 1.0
extends Control

const FCOL := {"union": Color("#8fa86a"), "colony": Color("#e07a6a"), "authority": Color("#4fb3ff"), "company": Color("#e0b030"),
	"rift": Color("#b49cf0"), "raven": Color("#d8503c"), "pirate": Color("#a08870"), "me": Color("#3fd0c0"), "none": Color("#5a6070")}
const GOLD := Color("#d4ac55")
const CREAM := Color("#f1e6c8")
const DIM := Color("#8d93ab")
const NAVY := Color("#0e1322")
const PANEL := Color("#151c31")

var sheet := "galaxy"
var T := {}
var npc := {}
var f9: Font
var f11: Font


func _ready() -> void:
	size = Vector2(1280, 720)
	T = JSON.parse_string(FileAccess.get_file_as_string("res://tools/art/galaxy_mock_text.json"))
	for e in JSON.parse_string(FileAccess.get_file_as_string("res://data/npc_ship.json"))["ships"]:
		npc[e["id"]] = e
	f9 = load("res://assets/fonts/Galmuri9.ttf")
	f11 = load("res://assets/fonts/Galmuri11.ttf")


func _txt(p: Vector2, s: String, sz: int, col: Color, align := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0, big := false) -> void:
	draw_string(f11 if big else f9, p, s, align, w, sz, col)


func _panel(r: Rect2) -> void:
	draw_rect(r, PANEL)
	draw_rect(r, GOLD, false, 2)
	draw_rect(r.grow(-5), Color("#6d5a2c"), false, 1)


func _star(c: Vector2, r: float, col: Color) -> void:
	for k in 5:
		draw_circle(c, r * (2.4 - k * 0.3), Color(col, 0.05 + k * 0.03))
	draw_circle(c, r, col)
	draw_circle(c - Vector2(r, r) * 0.3, r * 0.35, Color(1, 1, 1, 0.5))


func _bg() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), NAVY)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for k in 220:
		draw_circle(Vector2(rng.randf() * 1280, rng.randf() * 720), rng.randf_range(0.4, 1.3), Color(1, 1, 1, rng.randf_range(0.1, 0.6)))


func _draw() -> void:
	_bg()
	match sheet:
		"galaxy":
			_galaxy()
		"sector":
			_sector()
		"system":
			_system()
		"battle":
			_battle()


# ---------------------------------------------------------------- 1. galaxy
func _galaxy() -> void:
	_txt(Vector2(30, 46), T["t_galaxy"], 22, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	var c := Vector2(640, 390)
	for k in 900:  # spiral arms
		var a := k * 0.035
		var r := 18.0 + k * 0.34
		for arm in 2:
			var p := c + Vector2(cos(a + arm * PI), sin(a + arm * PI) * 0.62) * r
			draw_circle(p, 1.2 + 2.0 * (1.0 - k / 900.0), Color(0.75, 0.7, 1.0, 0.05))
	draw_circle(c, 46, Color(1, 0.9, 0.7, 0.18))
	draw_circle(c, 22, Color(1, 0.95, 0.85, 0.5))
	var pos := [Vector2(250, 600), Vector2(470, 610), Vector2(860, 560), Vector2(1010, 330), Vector2(760, 180), Vector2(640, 390)]
	var owner := ["union", "raven", "authority", "colony", "rift", "none"]
	for i in 5:
		var a: Vector2 = pos[i]
		var b: Vector2 = pos[i + 1]
		draw_line(a, b, Color(GOLD, 0.6 if i < 1 else 0.25), 3)
		var g := a.lerp(b, 0.5)
		draw_arc(g, 11, 0, TAU, 20, GOLD if i < 2 else Color(GOLD, 0.4), 3)
		_txt(g + Vector2(-20, -16), T["gate"], 13, Color(GOLD, 0.8 if i < 2 else 0.4))
	for i in 6:
		var p: Vector2 = pos[i]
		var col: Color = FCOL[owner[i]]
		var open := i < 2
		draw_circle(p, 52, Color(col, 0.16 if open else 0.06))
		draw_arc(p, 52, 0, TAU, 48, Color(col, 0.9 if open else 0.3), 2)
		var rng := RandomNumberGenerator.new()
		rng.seed = i * 13 + 1
		for k in 6:
			var q := p + Vector2(rng.randf_range(-34, 34), rng.randf_range(-26, 26))
			_star(q, 3.0, Color(1, 0.9, 0.7, 1.0 if open else 0.3))
		var sec: Array = T["sectors"][i]
		_txt(p + Vector2(-80, 74), "%s  %s" % [sec[0], sec[1]], 17, CREAM if open else DIM, HORIZONTAL_ALIGNMENT_CENTER, 160, true)
		if not open:
			_txt(p + Vector2(-80, 94), T["locked"], 13, DIM, HORIZONTAL_ALIGNMENT_CENTER, 160)
	draw_circle(pos[1] + Vector2(30, -30), 7, FCOL["me"])
	_txt(pos[1] + Vector2(42, -26), T["here"], 14, FCOL["me"])
	var y := 110.0
	for f in ["union", "raven", "authority", "colony", "rift", "company", "pirate", "me"]:
		draw_rect(Rect2(40, y - 11, 14, 14), FCOL[f])
		_txt(Vector2(62, y), T["factions"][f], 15, CREAM)
		y += 26.0


# ---------------------------------------------------------------- 2. sector map
func _sector() -> void:
	_txt(Vector2(30, 46), T["t_sector"], 22, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	var pos := [Vector2(330, 330), Vector2(180, 200), Vector2(520, 170), Vector2(600, 400), Vector2(150, 480), Vector2(440, 560), Vector2(720, 600)]
	var owner := ["raven", "raven", "authority", "company", "pirate", "colony", "none"]
	var scol := [Color("#ff7050"), Color("#ffd070"), Color("#80b8ff"), Color("#e8f0ff"), Color("#ff7050"), Color("#ffd070"), Color("#202028")]
	var lanes := [[0, 1], [0, 2], [0, 3], [0, 4], [3, 5], [4, 5], [5, 6], [2, 3], [3, 6]]
	for l in lanes:
		draw_dashed_line(pos[l[0]], pos[l[1]], Color(0.6, 0.7, 0.9, 0.45), 2, 8)
	for i in pos.size():
		var p: Vector2 = pos[i]
		draw_arc(p, 30, 0, TAU, 40, FCOL[owner[i]], 4)
		if i == 6:
			draw_circle(p, 14, Color("#000000"))
			draw_arc(p, 18, 0, TAU, 40, Color("#b49cf0"), 2)
		else:
			_star(p, 10, scol[i])
		_txt(p + Vector2(-70, 52), T["systems"][i], 15, CREAM, HORIZONTAL_ALIGNMENT_CENTER, 140, true)
		_txt(p + Vector2(-70, 69), T["stars"][i], 12, DIM, HORIZONTAL_ALIGNMENT_CENTER, 140)
		for k in (i % 3) + 1:  # resource node pips
			draw_rect(Rect2(p + Vector2(22 + k * 9, -34), Vector2(7, 7)), Color("#e0b040"))
	draw_circle(pos[0], 40, Color(1, 1, 1, 0.0))
	draw_arc(pos[0], 40, 0, TAU, 40, Color(GOLD, 0.9), 2)
	var me: Vector2 = pos[0] + Vector2(-46, 14)
	draw_colored_polygon(PackedVector2Array([me + Vector2(10, 0), me + Vector2(-6, -6), me + Vector2(-6, 6)]), FCOL["me"])
	_txt(Vector2(40, 650), "- - -  " + T["legend_lane"], 14, DIM)
	_txt(Vector2(260, 650), "▶  " + T["legend_fleet"], 14, FCOL["me"])
	draw_rect(Rect2(420, 640, 10, 10), Color("#e0b040"))
	_txt(Vector2(438, 650), T["nodes_title"], 14, DIM)
	# right panel
	var r := Rect2(860, 80, 390, 600)
	_panel(r)
	_txt(r.position + Vector2(18, 34), T["panel_title"], 20, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	_txt(r.position + Vector2(18, 66), T["control"], 15, CREAM)
	var shares := [["raven", 0.55], ["me", 0.25], ["union", 0.20]]
	var x := r.position.x + 18
	for s in shares:
		var w: float = 350.0 * float(s[1])
		draw_rect(Rect2(x, r.position.y + 76, w, 16), FCOL[s[0]])
		x += w
	var ly := r.position.y + 112
	for s in shares:
		draw_rect(Rect2(r.position.x + 18, ly - 10, 10, 10), FCOL[s[0]])
		_txt(Vector2(r.position.x + 34, ly), "%s %d%%" % [T["factions"][s[0]], int(float(s[1]) * 100)], 13, CREAM)
		ly += 20
	ly += 14
	_txt(Vector2(r.position.x + 18, ly), T["nodes_title"], 16, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	ly += 10
	for n in T["nodes"]:
		draw_rect(Rect2(r.position.x + 16, ly, 358, 40), Color("#1d2540"))
		_txt(Vector2(r.position.x + 26, ly + 26), str(n[0]), 15, CREAM)
		_txt(Vector2(r.position.x + 150, ly + 26), str(n[1]), 14, Color("#7fd88a"))
		_txt(Vector2(r.position.x + 270, ly + 26), str(n[2]), 13, DIM, HORIZONTAL_ALIGNMENT_RIGHT, 96)
		ly += 46
	ly += 14
	_txt(Vector2(r.position.x + 18, ly), T["missions_title"], 16, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	ly += 10
	for m in T["missions"]:
		draw_rect(Rect2(r.position.x + 16, ly, 358, 48), Color("#1d2540"))
		_txt(Vector2(r.position.x + 26, ly + 20), str(m[0]), 14, GOLD)
		_txt(Vector2(r.position.x + 26, ly + 40), str(m[1]), 14, CREAM)
		_txt(Vector2(r.position.x + 270, ly + 30), str(m[2]), 13, DIM, HORIZONTAL_ALIGNMENT_RIGHT, 96)
		ly += 54


# ---------------------------------------------------------------- 3. star system
func _system() -> void:
	_txt(Vector2(30, 46), T["t_system"], 22, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	var c := Vector2(120, 330)
	_star(c, 70, Color("#ff7050"))
	for k in 3:
		draw_arc(c, 180 + k * 120, -0.75, 0.75, 64, Color(0.6, 0.7, 0.9, 0.25), 1)
	var nodes := [[Vector2(300, 210), 0, "raven"], [Vector2(330, 420), 1, "me"], [Vector2(470, 300), 2, "none"],
		[Vector2(590, 170), 3, "authority"], [Vector2(600, 470), 4, "raven"]]
	for n in nodes:
		var p: Vector2 = n[0]
		var kind: int = n[1]
		match kind:
			0:
				draw_circle(p, 26, Color("#7a5a4a"))
				for k in 5:
					draw_rect(Rect2(p + Vector2(-14 + k * 6, -6 + (k % 2) * 8), Vector2(4, 4)), Color("#e0b040"))
			1:
				for k in 5:
					draw_circle(p + Vector2(k * 9 - 18, sin(k) * 8), 16 - k, Color(0.5, 0.8, 0.9, 0.25))
			2:
				for k in 9:
					draw_rect(Rect2(p + Vector2(cos(k * 1.7) * 22, sin(k * 2.3) * 14), Vector2(6, 4)), Color("#8a8f98"))
			3:
				draw_colored_polygon(PackedVector2Array([p + Vector2(0, -24), p + Vector2(14, 0), p + Vector2(0, 24), p + Vector2(-14, 0)]),
					Color("#b49cf0"))
			4:
				draw_rect(Rect2(p - Vector2(26, 8), Vector2(52, 16)), Color("#5a6070"))
				draw_rect(Rect2(p - Vector2(4, 22), Vector2(8, 44)), Color("#7a8090"))
		var fc: Color = FCOL[n[2]]
		draw_line(p + Vector2(18, -30), p + Vector2(18, -52), CREAM, 2)
		draw_rect(Rect2(p + Vector2(19, -52), Vector2(18, 11)), fc)
		_txt(p + Vector2(-60, 46), T["node_kinds"][kind], 14, CREAM, HORIZONTAL_ALIGNMENT_CENTER, 120)
		_txt(p + Vector2(-60, 62), T["factions"][n[2]] if n[2] != "none" else "-", 12, fc, HORIZONTAL_ALIGNMENT_CENTER, 120)
	# raid: raven raiders flying to the ore node
	for k in 3:
		NpcShipArt.draw_fit(self, Rect2(Vector2(40 + k * 50, 560 + k * 18), Vector2(70, 34)), npc["raider"], 0.4)
	draw_dashed_line(Vector2(200, 580), Vector2(285, 245), Color("#d8503c"), 2, 6)
	var al := Rect2(30, 640, 690, 40)
	draw_rect(al, Color("#3a1418"))
	draw_rect(al, Color("#d8503c"), false, 2)
	_txt(al.position + Vector2(14, 27), "! " + T["raid"], 15, Color("#ffb0a0"))
	var r := Rect2(760, 80, 490, 600)
	_panel(r)
	_txt(r.position + Vector2(18, 34), T["flow_title"], 19, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	var y := r.position.y + 70
	for s in T["flow"]:
		draw_rect(Rect2(r.position.x + 16, y - 20, 458, 32), Color("#1d2540"))
		_txt(Vector2(r.position.x + 28, y), str(s), 15, CREAM)
		y += 40
	y += 10
	for s in T["rule_lines"]:
		_txt(Vector2(r.position.x + 22, y), "• " + str(s), 14, DIM, HORIZONTAL_ALIGNMENT_LEFT, 450)
		y += 30
	y += 10
	_txt(Vector2(r.position.x + 18, y), T["control"], 16, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	y += 12
	var x := r.position.x + 18
	for s in [["raven", 0.40], ["me", 0.51 - 0.0], ["union", 0.09]]:
		var w: float = 454.0 * float(s[1])
		draw_rect(Rect2(x, y, w, 18), FCOL[s[0]])
		x += w
	draw_line(Vector2(r.position.x + 18 + 454 * 0.51, y - 6), Vector2(r.position.x + 18 + 454 * 0.51, y + 26), CREAM, 2)
	_txt(Vector2(r.position.x + 18 + 454 * 0.51 + 6, y + 40), "51%", 13, CREAM)


# ---------------------------------------------------------------- 4. fleet battle
func _battle() -> void:
	_txt(Vector2(30, 46), T["t_battle"], 22, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	var ph: Array = T["phases"]
	for i in ph.size():
		var r := Rect2(30 + i * 250, 70, 230, 34)
		draw_rect(r, Color("#2a2a10") if i == 0 else Color("#1d2540"))
		draw_rect(r, GOLD if i == 0 else Color(GOLD, 0.35), false, 2)
		_txt(r.position + Vector2(0, 23), str(ph[i]), 16, CREAM if i == 0 else DIM, HORIZONTAL_ALIGNMENT_CENTER, 230)
	var stage := Rect2(30, 120, 760, 420)
	draw_rect(stage, Color("#0a0e1c"))
	draw_rect(stage, Color(GOLD, 0.4), false, 1)
	_txt(stage.position + Vector2(12, 24), T["my_fleet"], 16, FCOL["me"], HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	_txt(stage.position + Vector2(0, 24), T["enemy_fleet"], 16, FCOL["raven"], HORIZONTAL_ALIGNMENT_RIGHT, stage.size.x - 12, true)
	var mine := {"id": "mine", "style": "patch", "light": "trade", "banner": "#3fd0c0", "blocks": [["engine", 0, 0.9, 1.4, 1.8],
		["hull", 1.4, 0.5, 6.0, 2.6], ["tower", 4.0, -0.8, 1.6, 1.4], ["bow", 7.4, 0.5, 2.2, 2.6]]}
	var escort := {"id": "escort", "style": "patch", "light": "trade", "banner": "#3fd0c0", "blocks": [["engine", 0, 0.6, 1.0, 1.2],
		["hull", 1.0, 0.4, 3.0, 1.6], ["bow", 4.0, 0.4, 1.6, 1.6]]}
	NpcShipArt.draw_fit(self, Rect2(60, 300, 230, 110), mine, 0.3)
	NpcShipArt.draw_fit(self, Rect2(250, 200, 120, 60), escort, 0.3)
	NpcShipArt.draw_fit(self, Rect2(250, 440, 120, 60), escort, 0.3)
	NpcShipArt.draw_fit(self, Rect2(560, 280, 220, 130), npc["ashwing"], 0.3, true)
	for k in 3:
		NpcShipArt.draw_fit(self, Rect2(450, 180 + k * 120, 90, 46), npc["raider"], 0.3, true)
	_txt(Vector2(250, 530), T["front"], 13, DIM)
	_txt(Vector2(80, 530), T["back"], 13, DIM)
	for k in 4:  # cannon fire
		var a := Vector2(300 + k * 6, 230 + k * 70)
		var b := Vector2(470 + k * 4, 200 + k * 110)
		draw_line(a, b, Color("#ffd070", 0.8), 2)
		draw_circle(b, 6, Color("#ff9050", 0.7))
	_txt(Vector2(30, 570), T["skip"], 14, DIM)
	_txt(Vector2(30, 600), T["damage_note"], 15, CREAM)
	_txt(Vector2(30, 630), T["power"], 15, GOLD)
	# right column: counters + judge
	var r := Rect2(820, 120, 430, 290)
	_panel(r)
	_txt(r.position + Vector2(16, 30), T["counter_title"], 17, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	_txt(r.position + Vector2(16, 54), T["counter_note"], 13, DIM)
	var tri := [r.position + Vector2(215, 100), r.position + Vector2(330, 222), r.position + Vector2(100, 222)]
	var tc := [Color("#ffb050"), Color("#6fb0ff"), Color("#ff6a5a")]
	for i in 3:
		var a: Vector2 = tri[i]
		var b: Vector2 = tri[(i + 1) % 3]
		var m := a.lerp(b, 0.62)
		draw_line(a.lerp(b, 0.22), m, CREAM, 2)
		var d := (b - a).normalized()
		draw_colored_polygon(PackedVector2Array([m, m - d * 10 + d.orthogonal() * 6, m - d * 10 - d.orthogonal() * 6]), CREAM)
	for i in 3:
		draw_circle(tri[i], 22, tc[i])
		_txt(tri[i] + Vector2(-50, 42 if i > 0 else -28), T["counter"][i], 14, CREAM, HORIZONTAL_ALIGNMENT_CENTER, 100)
	var j := Rect2(820, 425, 430, 255)
	_panel(j)
	_txt(j.position + Vector2(16, 30), T["judge_title"], 17, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	var y := j.position.y + 60
	var jc := [Color("#f2c75c"), Color("#7fd88a"), Color("#8db0d8"), Color("#d86a5a")]
	for i in T["judge"].size():
		var e: Array = T["judge"][i]
		_txt(Vector2(j.position.x + 18, y + 14), str(e[0]), 15, CREAM)
		draw_rect(Rect2(j.position.x + 90, y, 280, 18), Color("#0b0f1d"))
		draw_rect(Rect2(j.position.x + 90, y, 280 * float(e[1]) / 0.45, 18), jc[i])
		_txt(Vector2(j.position.x + 380, y + 14), "%d%%" % int(round(float(e[1]) * 100)), 14, DIM)
		y += 34
	_txt(Vector2(j.position.x + 18, y + 26), "→ " + str(T["judge"][1][0]), 18, Color("#7fd88a"), HORIZONTAL_ALIGNMENT_LEFT, -1, true)
