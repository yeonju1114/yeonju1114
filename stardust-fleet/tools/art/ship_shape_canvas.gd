# Role: Draws ship design v3.1 shape sketches: 8 tier archetypes x 6 style shape languages, frame masks, silhouette test
# Usage: created by tools/art/ship_shape_sheet.gd; set sheet = "tiers" | "styles" | "matrix" | "frame" | "readability"
# Author: YeonJu / Version : 1.0
extends Control

# Design sketch only (docs/ship_design.md v3.1). Captions live in tools/art/ship_shape_text.json (code stays ASCII).
# A ship = tier archetype (list of blocks in cell units) drawn through a style shape language.

const TEXT_PATH := "res://tools/art/ship_shape_text.json"
const BG := Color("#120f14")
const PANEL := Color("#241d22")
const TEXT := Color("#f2e3c6")
const DIM := Color("#a8977c")
const ACCENT := Color("#ffd77a")
const OUT := Color("#1c1418")
const SIL := Color("#1a1418")
const SIL_BG := Color("#d9ccb2")
const STYLE_KEYS := ["patch", "white", "ember", "coral", "works", "vessel"]
# style: [hull, accent, window, glow]
const STYLES := {
	"patch": [Color("#8a5a3c"), Color("#6f7a5a"), Color("#ffd27a"), Color("#ffb347")],
	"white": [Color("#d8dde4"), Color("#9fb2c8"), Color("#8fd8ff"), Color("#4fb3ff")],
	"ember": [Color("#4a2228"), Color("#7a2a2a"), Color("#ff7a4a"), Color("#ff3a2a")],
	"coral": [Color("#3f8a78"), Color("#e07a6a"), Color("#fff0b0"), Color("#9affc8")],
	"works": [Color("#5a5f68"), Color("#e0b030"), Color("#ffe0a0"), Color("#ffcc33")],
	"vessel": [Color("#5a4a9a"), Color("#b49cf0"), Color("#e8dcff"), Color("#c070ff")],
}
# Tier archetypes: [kind, x, y, w, h, (dir)] in cells. Draw order = list order. Bow faces right.
const ARCH := {
	1: [["engine", 0, 1.0, 1.4, 2.0], ["hull", 1.2, 0.6, 5.6, 2.8], ["bow", 6.8, 0.3, 2.8, 3.4], ["claw", 9.4, 0.9, 2.2, 2.2],
		["mast", 3.0, 0.6, 0, -1.3]],
	2: [["container", 0, 0.6, 2.6, 1.6], ["container", 2.7, 0.6, 2.6, 1.6], ["container", 0, 2.3, 2.6, 1.6],
		["container", 2.7, 2.3, 2.6, 1.6], ["cable", 5.3, 2.3, 2.5, 0], ["engine", 6.6, 0.0, 1.4, 1.2], ["engine", 6.6, 3.0, 1.4, 1.2],
		["hull", 7.8, 0.7, 5.0, 3.0], ["bow", 12.8, 0.7, 2.2, 3.0], ["tower", 9.2, -0.6, 2.2, 1.4]],
	3: [["engine", 0, 0.6, 2.4, 3.8], ["spine", 2.4, 2.2, 11.0, 0.6], ["container", 3.4, 0.4, 2.4, 1.7], ["container", 6.4, 0.4, 2.4, 1.7],
		["container", 9.4, 0.4, 2.4, 1.7], ["container", 4.9, 2.9, 2.4, 1.7], ["container", 7.9, 2.9, 2.4, 1.7],
		["hull", 13.2, 1.0, 2.6, 2.8], ["bow", 15.8, 1.0, 1.8, 2.8], ["mast", 14.4, 1.0, 0, -1.8]],
	4: [["engine", 0, 2.2, 1.6, 3.6], ["hull", 1.6, 2.0, 14.0, 4.0], ["bow", 15.6, 2.0, 3.0, 4.0], ["tower", 9.6, -0.8, 3.6, 2.9],
		["tower", 10.6, -2.1, 1.6, 1.4], ["turret", 4.0, 2.0, 0, 0, "up"], ["turret", 7.5, 6.0, 0, 0, "down"]],
	5: [["engine", 0, 2.2, 1.4, 2.4], ["wing", 2.0, -0.2, 8.0, 2.4, "up"], ["wing", 2.0, 4.4, 8.0, 2.4, "down"],
		["hull", 1.4, 2.0, 14.0, 2.6], ["bow", 15.4, 2.0, 6.0, 2.6], ["tower", 9.0, 1.1, 3.0, 1.0]],
	6: [["sail", 6.0, -3.2, 10.0, 1.6], ["mast", 11.0, 0.4, 0, -2.4], ["ring_back", 11.0, 3.7, 7.6, 1.6], ["engine", 0, 2.4, 1.6, 2.6],
		["hull", 1.6, 2.5, 5.0, 2.4], ["hull", 15.4, 2.5, 3.2, 2.4], ["dome", 6.0, 0.0, 10.0, 7.4], ["bow", 18.6, 2.5, 2.4, 2.4],
		["ring_front", 11.0, 3.7, 7.6, 1.6]],
	7: [["engine", 0, 0.3, 2.0, 2.4], ["engine", 1.6, 5.6, 2.0, 2.4], ["strut", 7.0, 3.0, 1.0, 2.4], ["strut", 15.0, 3.0, 1.0, 2.4],
		["hull", 2.0, 0.0, 18.0, 3.0], ["bow", 20.0, 0.0, 4.0, 3.0], ["hull", 3.6, 5.4, 16.0, 3.0], ["bow", 19.6, 5.4, 3.0, 3.0],
		["tower", 12.0, -1.7, 4.0, 1.9], ["pod", 9.0, 3.1, 5.0, 2.2]],
	8: [["ring_back", 16.0, 3.0, 17.5, 2.6], ["engine", 0, 4.6, 2.0, 4.0], ["hull", 2.0, 5.0, 27.0, 4.0], ["bow", 29.0, 5.0, 4.0, 4.0],
		["hull", 6.0, 3.0, 19.0, 2.1], ["hull", 10.0, 1.0, 11.0, 2.1], ["tower", 12.8, -2.2, 1.4, 3.3], ["tower", 16.2, -3.6, 1.8, 4.7],
		["tower", 19.2, -1.6, 1.3, 2.7], ["dome", 21.4, 0.0, 3.4, 2.6], ["hull", 12.0, 9.0, 9.0, 1.6], ["ring_front", 16.0, 3.0, 17.5, 2.6]],
}
const GRID := {1: [10, 4], 2: [14, 5], 3: [16, 5], 4: [18, 6], 5: [20, 6], 6: [22, 7], 7: [26, 8], 8: [30, 9]}
const ROOM_KINDS := ["hull", "dome", "pod"]
const BUILDS := [
	["..........", "..######..", "##########", "##########", ".........."],
	["...###....", "..#####...", "..######..", "..#######.", "...####..."],
	["######....", "######....", "##########", "....######", "....###..."],
]

var sheet := "tiers"
var t := 0.7
var tx: Dictionary = {}
var font: Font
var font_small: Font
var sil := false
var style := "patch"
var u := 10.0
var hull := Color.WHITE
var accent := Color.WHITE
var win := Color.WHITE
var glow := Color.WHITE
var seed_i := 0


func _ready() -> void:
	font = load("res://assets/fonts/Galmuri11.ttf")
	font_small = load("res://assets/fonts/Galmuri9.ttf")
	tx = JSON.parse_string(FileAccess.get_file_as_string(TEXT_PATH))
	size = Vector2(960, 540)
	scale = Vector2.ONE * (get_viewport_rect().size.x / 960.0)
	queue_redraw()


func _text(pos: Vector2, s: String, color: Color = TEXT, px: int = 20, small: bool = false) -> void:
	draw_string(font_small if small else font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BG)
	for k in 90:
		draw_circle(Vector2(fmod(k * 137.3, 960.0), fmod(k * 71.9, 540.0)), 0.6 + (k % 3) * 0.3, Color(1, 1, 1, 0.22))
	match sheet:
		"tiers":
			_sheet_tiers()
		"styles":
			_sheet_styles()
		"matrix":
			_sheet_matrix()
		"frame":
			_sheet_frame()
		"readability":
			_sheet_readability()


# ------------------------------------------------------------------ ship assembly

func _bbox(tier: int) -> Rect2:
	var r := Rect2()
	var first := true
	for b in ARCH[tier]:
		var br := Rect2(b[1], b[2], b[3], b[4]).abs()
		if b[0] == "ring_back" or b[0] == "ring_front":
			br = Rect2(b[1] - b[3], b[2] - b[4], b[3] * 2.0, b[4] * 2.0)
		if b[0] == "turret":
			br = Rect2(b[1] - 0.8, b[2] - 1.4, 1.6, 2.8)
		r = br if first else r.merge(br)
		first = false
	return r.grow_individual(1.6, 0.2, 0.2, 0.2)  # room for flames on the left


# Draws a tier archetype fitted into box (screen rect). Returns the cell size used.
func ship_fit(box: Rect2, tier: int, st: String, silhouette: bool = false) -> float:
	var bb := _bbox(tier)
	var cell := minf(box.size.x / bb.size.x, box.size.y / bb.size.y)
	var org := box.position + (box.size - bb.size * cell) * 0.5 - bb.position * cell
	ship(org, cell, tier, st, silhouette)
	return cell


func ship(org: Vector2, cell: float, tier: int, st: String, silhouette: bool = false) -> void:
	u = cell
	style = st
	sil = silhouette
	var c: Array = STYLES[st]
	hull = c[0]
	accent = c[1]
	win = c[2]
	glow = c[3]
	var k := 0
	for b in ARCH[tier]:
		seed_i = tier * 31 + k * 7
		k += 1
		var r := Rect2(org + Vector2(b[1], b[2]) * u, Vector2(b[3], b[4]) * u)
		match str(b[0]):
			"hull":
				_body(r)
			"bow":
				_bow(r)
			"engine":
				_engine(r)
			"tower":
				_tower(r)
			"wing":
				_wing(r, b[5] == "up")
			"dome":
				_dome(r)
			"pod":
				_dome(r)
			"container":
				_container(r)
			"spine", "strut":
				_link(r)
			"cable":
				_cable(r)
			"claw":
				_claw(r)
			"mast":
				_mast(r)
			"sail":
				_sail(r)
			"turret":
				if not sil:
					draw_set_transform(r.position, 0.0, Vector2.ONE * u / 18.0)
					ShipArt.draw_part(self, Vector2.ZERO, "power", b[5] == "up", t)
					draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			"ring_back":
				_ring(org + Vector2(b[1], b[2]) * u, b[3] * u, b[4] * u, true)
			"ring_front":
				_ring(org + Vector2(b[1], b[2]) * u, b[3] * u, b[4] * u, false)


# ------------------------------------------------------------------ style shape language

func _h(i: int) -> float:
	var v := sin(float(i) * 12.9898 + 4.1) * 43758.5453
	return v - floorf(v)


func _col(col: Color) -> Color:
	return SIL if sil else col


func _fill(pts: PackedVector2Array, col: Color, line: float = 1.6) -> void:
	draw_colored_polygon(pts, _col(col))
	if not sil:
		draw_polyline(_closed(pts), OUT, line)


func _rounded(r: Rect2, rad: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	rad = minf(rad, minf(r.size.x, r.size.y) * 0.5)
	var cs := [[r.end.x - rad, r.position.y + rad, -PI * 0.5], [r.end.x - rad, r.end.y - rad, 0.0],
		[r.position.x + rad, r.end.y - rad, PI * 0.5], [r.position.x + rad, r.position.y + rad, PI]]
	for cc in cs:
		for q in 7:
			var a: float = cc[2] + q * PI * 0.5 / 6.0
			p.append(Vector2(cc[0], cc[1]) + Vector2(cos(a), sin(a)) * rad)
	return p


func _ellipse(c: Vector2, rx: float, ry: float, n: int = 28) -> PackedVector2Array:
	var p := PackedVector2Array()
	for q in n:
		var a := TAU * q / n
		p.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return p


func _windows(r: Rect2, step: float = 1.0) -> void:
	if sil or r.size.y < u * 1.2:
		return
	var rows := maxi(1, int(r.size.y / (u * 1.4)))
	for row in rows:
		var wy := r.position.y + (row + 0.55) * r.size.y / rows - u * 0.15
		var x := r.position.x + u * 0.8
		var i := 0
		while x < r.end.x - u * 0.8:
			if style == "white" or _h(seed_i + i + row * 13) > 0.3:
				if style == "coral":
					draw_circle(Vector2(x, wy + u * 0.15), u * 0.2, win)
				elif style == "ember":
					draw_colored_polygon(PackedVector2Array([Vector2(x, wy + u * 0.3), Vector2(x + u * 0.25, wy), Vector2(x + u * 0.5, wy + u * 0.3)]), win)
				else:
					draw_rect(Rect2(x, wy, u * 0.45, u * 0.3), win)
			x += u * step
			i += 1


# Main body block: the same rect becomes six very different shapes.
func _body(r: Rect2) -> void:
	match style:
		"patch":  # stepped, uneven top and bottom edges, bolted-on boxes
			var pts := PackedVector2Array()
			var n := maxi(2, int(r.size.x / (u * 1.8)))
			for k in n + 1:
				var x := r.position.x + r.size.x * k / n
				var dy := (_h(seed_i + k) - 0.5) * u * 0.7
				pts.append(Vector2(x, r.position.y + dy))
				if k < n:
					pts.append(Vector2(x + r.size.x / n, r.position.y + dy))
			for k in range(n, -1, -1):
				var x := r.position.x + r.size.x * k / n
				var dy := (_h(seed_i + k + 50) - 0.5) * u * 0.6
				pts.append(Vector2(x, r.end.y + dy))
				if k > 0:
					pts.append(Vector2(x - r.size.x / n, r.end.y + dy))
			if r.size.x > u * 4.0:
				var bx := r.position.x + r.size.x * (0.2 + _h(seed_i + 9) * 0.4)
				_fill(_rounded(Rect2(bx, r.position.y - u * 1.0, u * 2.2, u * 1.3), 1.0), hull.darkened(0.15))
			_fill(pts, hull)
			if not sil:
				for k in int(r.size.x / (u * 1.6)):
					var pr := Rect2(r.position.x + u * 0.4 + k * u * 1.6, r.position.y + r.size.y * (0.15 + _h(seed_i + k * 3) * 0.5), u * 1.3, u * 0.8)
					draw_rect(pr, accent if k % 2 == 0 else hull.lightened(0.15))
					for q in 3:
						draw_circle(pr.position + Vector2(u * 0.25 + q * u * 0.4, u * 0.15), 0.8, OUT)
				_windows(r, 0.9)
		"white":  # capsule, even panel lines, guide light strip
			_fill(_rounded(r, r.size.y * 0.48), hull)
			if not sil:
				var x := r.position.x + u * 2.0
				while x < r.end.x - u * 1.5:
					draw_line(Vector2(x, r.position.y + u * 0.3), Vector2(x, r.end.y - u * 0.3), accent, 1.0)
					x += u * 2.0
				draw_rect(Rect2(r.position.x + r.size.y * 0.4, r.end.y - u * 0.5, r.size.x - r.size.y * 0.8, u * 0.16), glow)
				_windows(r, 1.0)
		"ember":  # leaning blade, spikes along the edges, glowing cracks
			var lean := minf(r.size.y * 0.5, r.size.x * 0.25)
			var pts := PackedVector2Array([Vector2(r.position.x + lean, r.position.y), Vector2(r.end.x, r.position.y + r.size.y * 0.12),
				Vector2(r.end.x - lean * 0.4, r.end.y), Vector2(r.position.x, r.end.y - r.size.y * 0.1)])
			if true:
				var n := int(r.size.x / (u * 1.7))
				for k in n:
					var sx := r.position.x + lean + k * (r.size.x - lean) / maxf(1, n)
					_fill(PackedVector2Array([Vector2(sx, r.position.y + 2), Vector2(sx - u * 0.6, r.position.y - u * (0.6 + _h(seed_i + k) * 0.7)),
						Vector2(sx + u * 0.6, r.position.y + 2)]), hull.darkened(0.25), 1.0)
					if k % 2 == 0:
						_fill(PackedVector2Array([Vector2(sx - lean * 0.5, r.end.y - 2), Vector2(sx - lean * 0.5 - u * 0.5, r.end.y + u * 0.7),
							Vector2(sx - lean * 0.5 + u * 0.5, r.end.y - 2)]), hull.darkened(0.25), 1.0)
			_fill(pts, hull)
			if not sil:
				draw_polyline(PackedVector2Array([r.position + Vector2(lean + u * 0.6, u * 0.5), r.position + Vector2(lean + u * 1.4, r.size.y * 0.5),
					r.position + Vector2(lean + u * 1.0, r.size.y * 0.8)]), Color("#ff5a2a"), 1.4)
				_windows(Rect2(r.position + Vector2(lean, 0), r.size - Vector2(lean * 1.3, 0)), 1.3)
		"coral":  # lumpy chain of lobes, spots
			var n := maxi(1, int(r.size.x / (r.size.y * 0.8)))
			var lobes := []
			for k in n:
				var cx := r.position.x + r.size.x * (k + 0.5) / n
				var ry := r.size.y * (0.45 + _h(seed_i + k) * 0.12)
				lobes.append([Vector2(cx, r.get_center().y + (_h(seed_i + k + 7) - 0.5) * u * 0.5), r.size.x / n * 0.62, ry])
			if not sil:
				for l in lobes:
					draw_colored_polygon(_ellipse(l[0], l[1] + 1.6, l[2] + 1.6), OUT)
			for l in lobes:
				draw_colored_polygon(_ellipse(l[0], l[1], l[2]), _col(hull))
			if not sil:
				for k in n * 3:
					var l: Array = lobes[k % n]
					draw_circle(l[0] + Vector2((_h(seed_i + k * 5) - 0.5) * l[1], (_h(seed_i + k * 9) - 0.5) * l[2]), u * (0.2 + _h(k) * 0.25), accent)
				_windows(r.grow(-u * 0.4), 1.6)
		"works":  # open truss frame with plated modules hung in it
			if not sil:
				draw_rect(r, hull.darkened(0.55))
			var x := r.position.x
			var k := 0
			while x < r.end.x - 1:
				var w := minf(u * 2.0, r.end.x - x)
				if not sil:
					draw_line(Vector2(x, r.position.y), Vector2(x + w, r.end.y), hull.lightened(0.1), 1.6)
					draw_line(Vector2(x, r.end.y), Vector2(x + w, r.position.y), hull.lightened(0.1), 1.6)
				if _h(seed_i + k) > 0.35:
					var mr := Rect2(x + u * 0.15, r.position.y + u * 0.15, w - u * 0.3, r.size.y * (0.45 + _h(seed_i + k + 3) * 0.4))
					_fill(_rounded(mr, 1.0), hull, 1.2)
					if not sil:
						_windows(mr, 1.0)
				x += w
				k += 1
			if sil:
				draw_rect(r, SIL, false, u * 0.35)
				for q in int(r.size.x / (u * 2.0)) + 1:
					draw_line(r.position + Vector2(q * u * 2.0, 0), r.position + Vector2(q * u * 2.0, r.size.y), SIL, u * 0.25)
			else:
				draw_rect(r, OUT, false, 2.0)
				var yy := r.end.y - u * 0.35
				var xx := r.position.x
				while xx < r.end.x - u * 0.5:
					draw_colored_polygon(PackedVector2Array([Vector2(xx, r.end.y), Vector2(xx + u * 0.45, yy), Vector2(xx + u * 0.9, yy),
						Vector2(xx + u * 0.45, r.end.y)]), accent)
					xx += u * 0.9
		"vessel":  # floating translucent lens, glowing core, gap around it
			var rr := r.grow(-u * 0.25)
			var c := rr.get_center()
			if sil:
				draw_colored_polygon(_ellipse(c, rr.size.x * 0.5, rr.size.y * 0.5), SIL)
				return
			draw_colored_polygon(_ellipse(c, rr.size.x * 0.5, rr.size.y * 0.5), Color(hull, 0.72))
			draw_polyline(_closed(_ellipse(c, rr.size.x * 0.5, rr.size.y * 0.5)), accent, 1.6)
			draw_polyline(_closed(_ellipse(c, rr.size.x * 0.34, rr.size.y * 0.3)), Color(accent, 0.5), 1.0)
			draw_circle(c, minf(rr.size.y * 0.22, u * 0.9), Color(1, 0.92, 1, 0.85))
			for k in 6:
				draw_circle(c + Vector2((k - 2.5) * rr.size.x * 0.14, -rr.size.y * 0.18), u * 0.14, win)


func _bow(r: Rect2) -> void:
	var x0 := r.position.x
	var x1 := r.end.x
	var y0 := r.position.y
	var y1 := r.end.y
	var cy := r.get_center().y
	var h := r.size.y
	match style:
		"patch":  # blunt stepped prow with bumper
			_fill(PackedVector2Array([Vector2(x0, y0), Vector2(x0 + r.size.x * 0.55, y0 + h * 0.1), Vector2(x1, y0 + h * 0.3),
				Vector2(x1, y1 - h * 0.25), Vector2(x0 + r.size.x * 0.6, y1 - h * 0.05), Vector2(x0, y1)]), hull.lightened(0.05))
			if not sil:
				draw_rect(Rect2(x1 - u * 0.5, y0 + h * 0.3, u * 0.5, h * 0.45), accent)
		"white":  # smooth rounded nose
			var pts := PackedVector2Array([Vector2(x0, y0 + h * 0.02)])
			for q in 13:
				var a := -PI * 0.5 + q * PI / 12.0
				pts.append(Vector2(x0 + cos(a) * r.size.x, cy + sin(a) * h * 0.48))
			pts.append(Vector2(x0, y1 - h * 0.02))
			_fill(pts, hull)
			if not sil:
				draw_rect(Rect2(x0 + r.size.x * 0.25, cy - h * 0.18, r.size.x * 0.4, h * 0.14), win)
		"ember":  # hooked horn curling down
			_fill(PackedVector2Array([Vector2(x0, y0 + h * 0.12), Vector2(x0 + r.size.x * 0.5, y0 + h * 0.15), Vector2(x1 + r.size.x * 0.2, y0 + h * 0.45),
				Vector2(x1 + r.size.x * 0.35, y1 + h * 0.15), Vector2(x1 - r.size.x * 0.05, y0 + h * 0.7), Vector2(x0 + r.size.x * 0.45, y1 - h * 0.05),
				Vector2(x0 - r.size.x * 0.1, y1)]), hull.darkened(0.1))
			if not sil:
				draw_circle(Vector2(x0 + r.size.x * 0.55, y0 + h * 0.4), u * 0.25, glow)
		"coral":  # bulb with tendrils
			for q in 3:
				var a0 := Vector2(x0 + r.size.x * 0.7, cy + (q - 1) * h * 0.25)
				var pl := PackedVector2Array([a0, a0 + Vector2(u * 1.0, (q - 1) * u * 0.6 + u * 0.3), a0 + Vector2(u * 2.0, (q - 1) * u * 0.9)])
				draw_polyline(pl, _col(hull.darkened(0.2)), maxf(2.0, u * 0.3))
			if not sil:
				draw_colored_polygon(_ellipse(Vector2(x0 + r.size.x * 0.35, cy), r.size.x * 0.62 + 1.6, h * 0.52 + 1.6), OUT)
			draw_colored_polygon(_ellipse(Vector2(x0 + r.size.x * 0.35, cy), r.size.x * 0.62, h * 0.52), _col(hull.lightened(0.08)))
			if not sil:
				draw_circle(Vector2(x0 + r.size.x * 0.45, cy - h * 0.1), u * 0.35, glow)
		"works":  # flat bulldozer face, hazard stripes, push frame
			_fill(PackedVector2Array([Vector2(x0, y0), Vector2(x1 - r.size.x * 0.3, y0), Vector2(x1 - r.size.x * 0.3, y1), Vector2(x0, y1)]), hull)
			_fill(PackedVector2Array([Vector2(x1 - r.size.x * 0.3, y0 - h * 0.1), Vector2(x1, y0 - h * 0.05), Vector2(x1, y1 + h * 0.05),
				Vector2(x1 - r.size.x * 0.3, y1 + h * 0.1)]), accent)
			if not sil:
				var yy := y0
				while yy < y1:
					draw_line(Vector2(x1 - r.size.x * 0.3, yy), Vector2(x1, yy + h * 0.12), OUT, 2.0)
					yy += h * 0.2
		"vessel":  # crystal spike, detached by a light gap
			var pts := PackedVector2Array([Vector2(x0 + u * 0.4, cy - h * 0.35), Vector2(x0 + r.size.x * 0.6, y0), Vector2(x1 + r.size.x * 0.4, cy),
				Vector2(x0 + r.size.x * 0.6, y1), Vector2(x0 + u * 0.4, cy + h * 0.35)])
			if sil:
				draw_colored_polygon(pts, SIL)
			else:
				draw_colored_polygon(pts, Color(accent, 0.7))
				draw_polyline(_closed(pts), Color(1, 1, 1, 0.8), 1.2)
				draw_line(Vector2(x0 - u * 0.2, cy), Vector2(x0 + u * 0.4, cy), glow, 2.0)


func _engine(r: Rect2) -> void:
	var n := maxi(1, int(r.size.y / (u * 1.15)))
	for k in n:
		var cy := r.position.y + (k + 0.5) * r.size.y / n
		var eh := r.size.y / n * (0.75 if style != "patch" else 0.5 + _h(seed_i + k) * 0.45)
		var fl := u * (2.2 + 0.4 * sin(t * 9.0 + k))
		if not sil:
			var fc := glow
			draw_colored_polygon(PackedVector2Array([Vector2(r.position.x, cy - eh * 0.35), Vector2(r.position.x - fl, cy),
				Vector2(r.position.x, cy + eh * 0.35)]), Color(fc, 0.85))
			draw_colored_polygon(PackedVector2Array([Vector2(r.position.x, cy - eh * 0.15), Vector2(r.position.x - fl * 0.55, cy),
				Vector2(r.position.x, cy + eh * 0.15)]), Color(1, 1, 1, 0.9))
		var er := Rect2(r.position.x, cy - eh * 0.5, r.size.x, eh)
		match style:
			"white":
				_fill(_rounded(er, eh * 0.45), hull.darkened(0.15))
			"ember":
				_fill(PackedVector2Array([er.position, Vector2(er.end.x, er.position.y + eh * 0.2), Vector2(er.end.x, er.end.y - eh * 0.2),
					Vector2(er.position.x, er.end.y), Vector2(er.position.x + er.size.x * 0.3, cy)]), hull.darkened(0.3))
			"coral":
				if not sil:
					draw_colored_polygon(_ellipse(er.get_center(), er.size.x * 0.55 + 1.5, eh * 0.5 + 1.5), OUT)
				draw_colored_polygon(_ellipse(er.get_center(), er.size.x * 0.55, eh * 0.5), _col(hull.darkened(0.2)))
			"vessel":
				if sil:
					draw_colored_polygon(_ellipse(er.get_center(), er.size.x * 0.3, eh * 0.5), SIL)
				else:
					draw_polyline(_closed(_ellipse(er.get_center(), er.size.x * 0.3, eh * 0.5)), glow, 2.0)
			"works":
				_fill(PackedVector2Array([er.position, Vector2(er.end.x, er.position.y), er.end, Vector2(er.position.x, er.end.y)]), hull.darkened(0.3))
				if not sil:
					draw_rect(Rect2(er.position.x + er.size.x * 0.6, er.position.y, er.size.x * 0.15, eh), accent)
			_:
				_fill(PackedVector2Array([er.position, Vector2(er.end.x, er.position.y - eh * 0.1), Vector2(er.end.x, er.end.y + eh * 0.1),
					Vector2(er.position.x, er.end.y)]), hull.darkened(0.35))


func _tower(r: Rect2) -> void:
	match style:
		"patch":  # stacked offset boxes
			var hh := r.size.y / 2.0
			_fill(_rounded(Rect2(r.position.x, r.position.y + hh, r.size.x, hh + u * 0.2), 1.0), hull.lightened(0.05))
			_fill(_rounded(Rect2(r.position.x + r.size.x * 0.25, r.position.y, r.size.x * 0.6, hh + 1), 1.0), hull.darkened(0.1))
			if not sil:
				draw_rect(Rect2(r.position.x + r.size.x * 0.32, r.position.y + hh * 0.3, r.size.x * 0.45, hh * 0.3), win)
		"white":  # tapered smooth tower
			_fill(PackedVector2Array([Vector2(r.position.x, r.end.y + u * 0.2), Vector2(r.position.x + r.size.x * 0.2, r.position.y + r.size.y * 0.15),
				Vector2(r.position.x + r.size.x * 0.5, r.position.y), Vector2(r.end.x - r.size.x * 0.1, r.position.y + r.size.y * 0.15),
				Vector2(r.end.x, r.end.y + u * 0.2)]), hull.lightened(0.05))
			if not sil:
				draw_rect(Rect2(r.position.x + r.size.x * 0.25, r.position.y + r.size.y * 0.35, r.size.x * 0.55, u * 0.3), win)
		"ember":  # horned spire
			_fill(PackedVector2Array([Vector2(r.position.x, r.end.y + u * 0.2), Vector2(r.position.x + r.size.x * 0.3, r.position.y + r.size.y * 0.3),
				Vector2(r.position.x + r.size.x * 0.1, r.position.y - u * 0.8), Vector2(r.position.x + r.size.x * 0.5, r.position.y + r.size.y * 0.2),
				Vector2(r.end.x + r.size.x * 0.2, r.position.y - u * 0.5), Vector2(r.end.x - r.size.x * 0.2, r.position.y + r.size.y * 0.4),
				Vector2(r.end.x, r.end.y + u * 0.2)]), hull.darkened(0.1))
			if not sil:
				draw_circle(r.get_center(), u * 0.22, glow)
		"coral":  # mushroom stalk with cap
			_fill(PackedVector2Array([Vector2(r.position.x + r.size.x * 0.35, r.end.y + u * 0.2), Vector2(r.position.x + r.size.x * 0.4, r.position.y + r.size.y * 0.4),
				Vector2(r.end.x - r.size.x * 0.4, r.position.y + r.size.y * 0.4), Vector2(r.end.x - r.size.x * 0.35, r.end.y + u * 0.2)]), hull.darkened(0.1), 1.2)
			if not sil:
				draw_colored_polygon(_ellipse(Vector2(r.get_center().x, r.position.y + r.size.y * 0.35), r.size.x * 0.62 + 1.5, r.size.y * 0.35 + 1.5), OUT)
			draw_colored_polygon(_ellipse(Vector2(r.get_center().x, r.position.y + r.size.y * 0.35), r.size.x * 0.62, r.size.y * 0.35), _col(accent))
		"works":  # open gantry with a crane boom
			var c := _col(hull.lightened(0.15)) if not sil else SIL
			var w := maxf(2.0, u * 0.2)
			draw_line(Vector2(r.position.x, r.end.y), Vector2(r.position.x + r.size.x * 0.2, r.position.y), c, w)
			draw_line(Vector2(r.end.x, r.end.y), Vector2(r.end.x - r.size.x * 0.2, r.position.y), c, w)
			draw_line(Vector2(r.position.x + r.size.x * 0.2, r.position.y), Vector2(r.end.x + r.size.x * 0.6, r.position.y - u * 0.4), _col(accent), w * 1.2)
			for q in 3:
				var yy := r.end.y - (q + 1) * r.size.y / 4.0
				draw_line(Vector2(r.position.x + q * r.size.x * 0.06, yy), Vector2(r.end.x - q * r.size.x * 0.06, yy), c, w * 0.7)
			draw_line(Vector2(r.end.x + r.size.x * 0.6, r.position.y - u * 0.4), Vector2(r.end.x + r.size.x * 0.6, r.position.y + u * 0.8), c, 1.5)
			_fill(_rounded(Rect2(r.position.x + r.size.x * 0.25, r.position.y + r.size.y * 0.2, r.size.x * 0.5, r.size.y * 0.35), 1.0), hull, 1.2)
		"vessel":  # floating crystal above the body
			var cx := r.get_center().x
			var pts := PackedVector2Array([Vector2(cx, r.position.y - u * 0.6), Vector2(r.end.x, r.get_center().y - u * 0.3),
				Vector2(cx, r.end.y - u * 0.3), Vector2(r.position.x, r.get_center().y - u * 0.3)])
			if sil:
				draw_colored_polygon(pts, SIL)
			else:
				draw_colored_polygon(pts, Color(accent, 0.75))
				draw_polyline(_closed(pts), Color(1, 1, 1, 0.8), 1.2)
				draw_line(Vector2(cx, r.end.y - u * 0.3), Vector2(cx, r.end.y + u * 0.3), Color(glow, 0.6), 2.0)


func _wing(r: Rect2, up: bool) -> void:
	var base_y := r.end.y if up else r.position.y
	var tip_y := r.position.y if up else r.end.y
	var x0 := r.position.x
	var x1 := r.end.x
	var w := r.size.x
	var pts: PackedVector2Array
	match style:
		"patch":
			pts = PackedVector2Array([Vector2(x0 + w * 0.3, base_y), Vector2(x1, base_y), Vector2(x0 + w * 0.45, tip_y), Vector2(x0, tip_y)])
		"white":
			pts = PackedVector2Array([Vector2(x0 + w * 0.25, base_y), Vector2(x1, base_y)])
			for q in 9:
				var a := q / 8.0
				pts.append(Vector2(lerpf(x1, x0, a), lerpf(base_y, tip_y, sqrt(a))))
		"ember":  # bat wing with scalloped trailing edge
			pts = PackedVector2Array([Vector2(x1, base_y), Vector2(x0 + w * 0.15, tip_y)])
			for q in 4:
				var a := (q + 1) / 4.0
				pts.append(Vector2(x0 + w * 0.15 + w * 0.15 * a, lerpf(tip_y, base_y, a * 0.9)))
				if q < 3:
					pts.append(Vector2(x0 + w * 0.2 + w * 0.15 * a, lerpf(tip_y, base_y, a * 0.6)))
		"coral":  # fin membrane with ribs
			pts = PackedVector2Array([Vector2(x0 + w * 0.2, base_y), Vector2(x1 - w * 0.1, base_y)])
			for q in 9:
				var a := q / 8.0
				pts.append(Vector2(lerpf(x1 - w * 0.1, x0, a), lerpf(base_y, tip_y, sin(a * PI * 0.5)) + sin(a * 9.0) * u * 0.25))
		"works":  # radiator panel on a strut
			var pr := Rect2(x0 + w * 0.15, r.position.y + r.size.y * 0.15, w * 0.6, r.size.y * 0.55)
			if not up:
				pr.position.y = r.position.y + r.size.y * 0.3
			draw_line(Vector2(pr.get_center().x, base_y), Vector2(pr.get_center().x, pr.get_center().y), _col(hull.lightened(0.15)), maxf(2.0, u * 0.25))
			_fill(PackedVector2Array([pr.position, Vector2(pr.end.x, pr.position.y), pr.end, Vector2(pr.position.x, pr.end.y)]), Color("#3a4250"))
			if not sil:
				for q in 8:
					var xx := pr.position.x + (q + 0.5) * pr.size.x / 8.0
					draw_line(Vector2(xx, pr.position.y + 2), Vector2(xx, pr.end.y - 2), Color("#9aa8b8"), 1.0)
			return
		"vessel":  # detached light petal
			var c := Vector2(x0 + w * 0.5, lerpf(base_y, tip_y, 0.55))
			pts = _ellipse(c, w * 0.42, r.size.y * 0.32, 20)
			if sil:
				draw_colored_polygon(pts, SIL)
			else:
				draw_colored_polygon(pts, Color(accent, 0.45))
				draw_polyline(_closed(pts), Color(1, 1, 1, 0.6), 1.0)
			return
	_fill(pts, hull.darkened(0.2))
	if not sil and style == "coral":
		for q in 4:
			draw_line(Vector2(x1 - w * 0.15 - q * w * 0.18, base_y), Vector2(x0 + w * 0.2 + q * w * 0.1, lerpf(base_y, tip_y, 0.8)), accent, 1.0)


func _dome(r: Rect2) -> void:
	var c := r.get_center()
	var rx := r.size.x * 0.5
	var ry := r.size.y * 0.5
	var e := _ellipse(c, rx, ry, 40)
	if sil:
		draw_colored_polygon(e, SIL)
		return
	match style:
		"patch":
			draw_colored_polygon(e, hull)
			draw_colored_polygon(_ellipse(c + Vector2(0, -ry * 0.15), rx * 0.82, ry * 0.7, 32), Color("#9affc8", 0.35))
			for q in 5:
				var a := -PI * 0.9 + q * PI * 0.2
				draw_line(c, c + Vector2(cos(a) * rx * 0.82, sin(a) * ry * 0.85), Color(OUT, 0.8), 1.4)
			draw_circle(c + Vector2(-rx * 0.2, -ry * 0.2), minf(rx, ry) * 0.25, Color("#5fcf6a"))
		"white":
			draw_colored_polygon(e, hull)
			draw_rect(Rect2(c.x - rx * 0.8, c.y - ry * 0.1, rx * 1.6, ry * 0.15), win)
			draw_arc(c, minf(rx, ry) * 0.9, -2.6, -0.6, 16, Color(1, 1, 1, 0.6), 2.0)
		"ember":
			draw_colored_polygon(e, hull.darkened(0.1))
			draw_polyline(PackedVector2Array([c + Vector2(-rx * 0.5, -ry * 0.4), c + Vector2(-rx * 0.1, 0), c + Vector2(-rx * 0.3, ry * 0.4)]), glow, 1.6)
			draw_polyline(PackedVector2Array([c + Vector2(rx * 0.3, -ry * 0.5), c + Vector2(rx * 0.5, -ry * 0.05), c + Vector2(rx * 0.2, ry * 0.3)]), glow, 1.6)
		"coral":
			draw_colored_polygon(e, Color(hull, 0.85))
			for q in 6:
				draw_circle(c + Vector2((_h(q) - 0.5) * rx * 1.2, (_h(q + 9) - 0.5) * ry * 1.2), minf(rx, ry) * 0.12, Color("#9affc8"))
		"works":
			draw_colored_polygon(e, hull.darkened(0.4))
			for q in 5:
				draw_line(c + Vector2(-rx, (q - 2) * ry * 0.35), c + Vector2(rx, (q - 2) * ry * 0.35), hull.lightened(0.2), 1.2)
				draw_line(c + Vector2((q - 2) * rx * 0.35, -ry), c + Vector2((q - 2) * rx * 0.35, ry), hull.lightened(0.2), 1.2)
		"vessel":
			draw_colored_polygon(e, Color(hull, 0.6))
			draw_circle(c, minf(rx, ry) * 0.45, Color(1, 0.9, 1, 0.7))
			draw_polyline(_closed(_ellipse(c, rx * 0.7, ry * 0.7)), Color(accent, 0.6), 1.2)
	draw_polyline(_closed(e), OUT if style != "vessel" else accent, 2.0)


func _container(r: Rect2) -> void:
	var rr := r.grow(-u * 0.08)
	match style:
		"white":
			_fill(_rounded(rr, rr.size.y * 0.4), hull.darkened(0.08), 1.2)
		"coral":
			if not sil:
				draw_colored_polygon(_ellipse(rr.get_center(), rr.size.x * 0.5 + 1.2, rr.size.y * 0.5 + 1.2), OUT)
			draw_colored_polygon(_ellipse(rr.get_center(), rr.size.x * 0.5, rr.size.y * 0.5), _col(accent.darkened(0.1)))
		"vessel":
			var cpts := PackedVector2Array([Vector2(rr.get_center().x, rr.position.y), Vector2(rr.end.x, rr.get_center().y),
				Vector2(rr.get_center().x, rr.end.y), Vector2(rr.position.x, rr.get_center().y)])
			if sil:
				draw_colored_polygon(cpts, SIL)
			else:
				draw_colored_polygon(cpts, Color(accent, 0.6))
				draw_polyline(_closed(cpts), Color(1, 1, 1, 0.7), 1.0)
		"ember":
			_fill(PackedVector2Array([rr.position + Vector2(rr.size.x * 0.15, 0), Vector2(rr.end.x, rr.position.y), rr.end - Vector2(rr.size.x * 0.15, 0),
				Vector2(rr.position.x, rr.end.y)]), hull.darkened(0.15), 1.2)
		_:
			var cols := [Color("#a0763c"), Color("#7a8a5a"), Color("#5a7a9a")] if style == "patch" else [accent, Color("#c0503a"), Color("#4a7a9a")]
			_fill(PackedVector2Array([rr.position, Vector2(rr.end.x, rr.position.y), rr.end, Vector2(rr.position.x, rr.end.y)]), cols[seed_i % 3], 1.2)
			if not sil:
				for q in range(1, 4):
					draw_line(rr.position + Vector2(q * rr.size.x / 4.0, 2), rr.position + Vector2(q * rr.size.x / 4.0, rr.size.y - 2), Color(0, 0, 0, 0.3), 1.2)


func _link(r: Rect2) -> void:
	var a := Vector2(r.position.x, r.get_center().y) if r.size.x > r.size.y else Vector2(r.get_center().x, r.position.y)
	var b := Vector2(r.end.x, r.get_center().y) if r.size.x > r.size.y else Vector2(r.get_center().x, r.end.y)
	var th := minf(r.size.x, r.size.y)
	match style:
		"white":
			draw_line(a, b, _col(hull.darkened(0.1)), th)
		"coral":
			var pl := PackedVector2Array()
			for q in 13:
				var f := q / 12.0
				var n := (b - a).orthogonal().normalized()
				pl.append(a.lerp(b, f) + n * sin(f * TAU * 2.0) * th * 0.4)
			draw_polyline(pl, _col(hull.darkened(0.15)), th * 0.8)
		"vessel":
			draw_line(a, b, Color(glow, 0.55) if not sil else SIL, th * 0.6)
		"ember":
			draw_line(a, b, _col(hull.darkened(0.3)), th * 0.7)
			for q in int(a.distance_to(b) / (u * 0.8)):
				var p := a.lerp(b, (q + 0.5) * u * 0.8 / a.distance_to(b))
				var n := (b - a).orthogonal().normalized()
				draw_line(p - n * th, p + n * th, _col(hull.darkened(0.15)), maxf(1.5, u * 0.15))
		_:
			draw_line(a, b, _col(hull.darkened(0.3)), th)
			if not sil:
				var n := int(a.distance_to(b) / th)
				for q in n:
					var p0 := a.lerp(b, float(q) / n)
					var p1 := a.lerp(b, float(q + 1) / n)
					var off := (b - a).orthogonal().normalized() * th * 0.4
					draw_line(p0 - off, p1 + off, hull.lightened(0.15), 1.0)


func _cable(r: Rect2) -> void:
	var a := r.position
	var b := r.position + Vector2(r.size.x, 0)
	var pl := PackedVector2Array()
	for q in 9:
		var f := q / 8.0
		pl.append(a.lerp(b, f) + Vector2(0, sin(f * PI) * u * 0.4))
	draw_polyline(pl, SIL if sil else Color("#8a7a6a"), maxf(1.5, u * 0.15))


func _claw(r: Rect2) -> void:
	var cx := r.position.x
	var cy := r.get_center().y
	for side in [-1.0, 1.0]:
		var arm := PackedVector2Array([Vector2(cx - u * 0.2, cy), Vector2(cx + r.size.x * 0.6, cy + side * r.size.y * 0.5),
			Vector2(cx + r.size.x, cy + side * r.size.y * 0.1)])
		if not sil:
			draw_polyline(arm, OUT, u * 0.5)
		draw_polyline(arm, _col(Color("#c9a640")), u * 0.3)


func _mast(r: Rect2) -> void:
	var a := r.position
	var b := r.position + Vector2(0, r.size.y)
	draw_line(a, b, SIL if sil else OUT, maxf(1.5, u * 0.15))
	draw_circle(b, u * 0.22, _col(glow))


func _sail(r: Rect2) -> void:
	var pts := PackedVector2Array([r.position + Vector2(0, r.size.y * 0.3), Vector2(r.end.x, r.position.y), r.end - Vector2(0, r.size.y * 0.25),
		Vector2(r.position.x, r.end.y)])
	if sil:
		draw_colored_polygon(pts, SIL)
		return
	draw_colored_polygon(pts, Color(accent, 0.45) if style == "vessel" else Color("#2f4f7a"))
	draw_polyline(_closed(pts), OUT, 1.2)
	for q in range(1, 5):
		var x := r.position.x + q * r.size.x / 5.0
		draw_line(Vector2(x, r.position.y + r.size.y * (0.3 - q * 0.06)), Vector2(x, r.end.y - q * r.size.y * 0.05), Color("#7fb3e0"), 1.0)


func _ring(c: Vector2, rx: float, ry: float, back: bool) -> void:
	var col := SIL if sil else Color(glow, 0.8)
	var a0 := PI if back else 0.0
	var pl := PackedVector2Array()
	for q in 25:
		var a := a0 + q * PI / 24.0
		pl.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_polyline(pl, col, maxf(2.0, u * 0.3))


# ------------------------------------------------------------------ sheets

func _header(key: String) -> void:
	_text(Vector2(24, 34), tx[key + "_title"], ACCENT)
	_text(Vector2(24, 54), tx[key + "_sub"], DIM, 13, true)


func _sheet_tiers() -> void:
	_header("tiers")
	var info: Array = tx["tier_info"]
	for i in 8:
		var col := i % 4
		var row := i / 4
		var box := Rect2(16 + col * 236, 80 + row * 228, 228, 220)
		draw_rect(box, PANEL)
		ship_fit(Rect2(box.position + Vector2(10, 40), Vector2(208, 130)), i + 1, "patch")
		_text(box.position + Vector2(10, 22), "%d. %s" % [i + 1, info[i][0]], ACCENT, 15, true)
		_text(box.position + Vector2(10, 192), info[i][1], TEXT, 11, true)
		_text(box.position + Vector2(10, 208), info[i][2], DIM, 11, true)


func _sheet_styles() -> void:
	_header("styles")
	for i in STYLE_KEYS.size():
		var box := Rect2(16 + (i % 3) * 314, 78 + int(i / 3.0) * 226, 306, 218)
		draw_rect(box, PANEL)
		var k: String = STYLE_KEYS[i]
		ship_fit(Rect2(box.position + Vector2(14, 34), Vector2(278, 132)), 4, k)
		var info: Array = tx["style_info"][k]
		_text(box.position + Vector2(10, 22), info[0], ACCENT, 14, true)
		_text(box.position + Vector2(10, 188), info[1], TEXT, 11, true)
		_text(box.position + Vector2(10, 205), info[2], DIM, 11, true)


func _sheet_matrix() -> void:
	_header("matrix")
	var tiers := [1, 3, 5, 6, 7, 8]
	var names: Array = tx["style_short"]
	for j in STYLE_KEYS.size():
		_text(Vector2(98 + j * 142, 84), names[j], ACCENT, 12, true)
	for i in tiers.size():
		var y := 92 + i * 72
		_text(Vector2(18, y + 40), tx["tier_info"][tiers[i] - 1][0], DIM, 12, true)
		for j in STYLE_KEYS.size():
			var box := Rect2(92 + j * 142, y, 136, 68)
			draw_rect(box, PANEL)
			ship_fit(box.grow(-5), tiers[i], STYLE_KEYS[j])


func _sheet_frame() -> void:
	_header("frame")
	var tiers := [4, 6, 7, 8]
	for i in tiers.size():
		var box := Rect2(16 + (i % 2) * 300, 76 + int(i / 2.0) * 222, 292, 214)
		draw_rect(box, PANEL)
		_mask_view(Rect2(box.position + Vector2(10, 30), Vector2(272, 150)), tiers[i])
		_text(box.position + Vector2(10, 22), tx["tier_info"][tiers[i] - 1][0], ACCENT, 13, true)
	_text(Vector2(630, 98), tx["build_title"], ACCENT, 13, true)
	var notes: Array = tx["build_notes"]
	for i in BUILDS.size():
		var o := Vector2(668, 116 + i * 128)
		_build_view(o, 18.0, BUILDS[i])
		_text(Vector2(640, o.y + 112), notes[i], DIM, 11, true)
	_text(Vector2(24, 528), tx["frame_note"], DIM, 12, true)


# Interior grid mapped onto the archetype: cells whose center lies in a room block are buildable.
func _mask_view(box: Rect2, tier: int) -> void:
	var rooms := Rect2()
	var first := true
	for b in ARCH[tier]:
		if b[0] in ROOM_KINDS:
			var br := Rect2(b[1], b[2], b[3], b[4])
			rooms = br if first else rooms.merge(br)
			first = false
	var cell := ship_fit(box, tier, "patch")
	var bb := _bbox(tier)
	var org := box.position + (box.size - bb.size * cell) * 0.5 - bb.position * cell
	var g: Array = GRID[tier]
	var cw: float = rooms.size.x / float(g[0])
	var ch: float = rooms.size.y / float(g[1])
	var cnt := 0
	for r in g[1]:
		for c in g[0]:
			var cc := rooms.position + Vector2((c + 0.5) * cw, (r + 0.5) * ch)
			var inside := false
			for b in ARCH[tier]:
				if not (b[0] in ROOM_KINDS):
					continue
				var br := Rect2(b[1], b[2], b[3], b[4])
				if b[0] == "hull":
					inside = inside or br.has_point(cc)
				else:
					var d := (cc - br.get_center()) / (br.size * 0.5)
					inside = inside or d.length() <= 1.0
			var sr := Rect2(org + (rooms.position + Vector2(c * cw, r * ch)) * cell, Vector2(cw, ch) * cell).grow(-1.0)
			if inside:
				cnt += 1
				draw_rect(sr, Color(0.3, 0.85, 1.0, 0.28))
				draw_rect(sr, Color(0.6, 0.95, 1.0, 0.7), false, 1.0)
			else:
				draw_rect(sr, Color(1, 1, 1, 0.12), false, 1.0)
	_text(box.position + Vector2(0, box.size.y + 26), tx["mask_line"] % [g[0], g[1], cnt, int(100.0 * cnt / (g[0] * g[1]))], TEXT, 11, true)


# Player-built hull: shell follows the built cells; engine on the left edge, bow on the right edge.
func _build_view(o: Vector2, cs: float, rows: Array) -> void:
	u = cs
	style = "patch"
	sil = false
	hull = STYLES["patch"][0]
	accent = STYLES["patch"][1]
	win = STYLES["patch"][2]
	glow = STYLES["patch"][3]
	var nr := rows.size()
	var nc: int = rows[0].length()
	var on := func(r: int, c: int) -> bool:
		return r >= 0 and r < nr and c >= 0 and c < nc and rows[r][c] == "#"
	for r in nr:
		var first := -1
		var last := -1
		for c in nc:
			if on.call(r, c):
				if first < 0:
					first = c
				last = c
		if first < 0:
			continue
		seed_i = r * 5
		_engine(Rect2(o + Vector2(first * cs - cs * 0.6, r * cs + cs * 0.15), Vector2(cs * 0.6, cs * 0.7)))
		_fill(PackedVector2Array([o + Vector2((last + 1) * cs, r * cs), o + Vector2((last + 1) * cs + cs * 0.7, r * cs + cs * 0.5),
			o + Vector2((last + 1) * cs, r * cs + cs)]), hull.lightened(0.05), 1.2)
	for r in nr:
		for c in nc:
			if not on.call(r, c):
				continue
			var cr := Rect2(o + Vector2(c, r) * cs, Vector2(cs, cs))
			draw_rect(cr, hull if (r + c) % 3 else hull.lightened(0.1))
			if (r * 7 + c) % 4 == 0:
				draw_rect(Rect2(cr.position + Vector2(cs * 0.25, cs * 0.35), Vector2(cs * 0.4, cs * 0.25)), win)
	for r in nr:
		for c in nc:
			if not on.call(r, c):
				continue
			var p := o + Vector2(c, r) * cs
			if not on.call(r - 1, c):
				draw_line(p, p + Vector2(cs, 0), OUT, 2.0)
			if not on.call(r + 1, c):
				draw_line(p + Vector2(0, cs), p + Vector2(cs, cs), OUT, 2.0)
			if not on.call(r, c - 1):
				draw_line(p, p + Vector2(0, cs), OUT, 2.0)
			if not on.call(r, c + 1):
				draw_line(p + Vector2(cs, 0), p + Vector2(cs, cs), OUT, 2.0)


func _sheet_readability() -> void:
	_header("readability")
	draw_rect(Rect2(16, 72, 928, 210), SIL_BG)
	for i in 8:
		var box := Rect2(24 + (i % 4) * 230, 78 + int(i / 4.0) * 100, 222, 80)
		ship_fit(box, i + 1, "patch", true)
		_text(box.position + Vector2(2, 96), "%d" % (i + 1), Color("#5a4a3a"), 11, true)
	draw_rect(Rect2(16, 300, 928, 150), SIL_BG)
	for i in STYLE_KEYS.size():
		var box := Rect2(24 + i * 153, 312, 145, 110)
		ship_fit(box, 4, STYLE_KEYS[i], true)
		_text(Vector2(box.position.x + 4, 442), tx["style_short"][i], Color("#5a4a3a"), 11, true)
	var notes: Array = tx["read_notes"]
	for i in notes.size():
		_text(Vector2(24, 476 + i * 20), notes[i], DIM if i else TEXT, 12, true)


func _closed(p: PackedVector2Array) -> PackedVector2Array:
	var out := p.duplicate()
	out.append(p[0])
	return out
