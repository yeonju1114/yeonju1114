# Role: Draws ship design v3.0 sketches: tier silhouettes, faction styles, interior zones, customizing layers (docs/ship_design.md)
# Usage: created by tools/art/ship_concept_sheet.gd; set sheet = "tiers" | "styles" | "zones" | "custom" before adding to the tree
# Author: YeonJu / Version : 1.0
extends Control

# Design sketch only: the game still draws ships with scripts/ui/ship_art.gd until the design is confirmed.
# Captions are Korean data in tools/art/ship_concept_text.json (code stays ASCII, docs/CODING_RULES.md).

const TEXT_PATH := "res://tools/art/ship_concept_text.json"
const BG := Color("#120f14")
const PANEL := Color("#241d22")
const TEXT := Color("#f2e3c6")
const DIM := Color("#a8977c")
const ACCENT := Color("#ffd77a")
const OUT := Color("#1c1418")
const FRAMES := [[10, 4], [14, 5], [16, 5], [18, 6], [20, 6], [22, 7], [26, 8], [30, 9]]
const ENGINES := [2, 2, 3, 3, 4, 4, 5, 6]
# style: [hull color, plate accent, window color, light color]
const STYLES := {
	"patch": [Color("#8a5a3c"), Color("#6f7a5a"), Color("#ffd27a"), Color("#ffb347")],
	"white": [Color("#d8dde4"), Color("#9fb2c8"), Color("#8fd8ff"), Color("#4fb3ff")],
	"ember": [Color("#4a2228"), Color("#7a2a2a"), Color("#ff7a4a"), Color("#ff3a2a")],
	"coral": [Color("#3f8a78"), Color("#e07a6a"), Color("#fff0b0"), Color("#9affc8")],
	"works": [Color("#5a5f68"), Color("#e0b030"), Color("#ffe0a0"), Color("#ffcc33")],
	"vessel": [Color("#5a4a9a"), Color("#b49cf0"), Color("#e8dcff"), Color("#c070ff")],
}

var sheet := "tiers"
var t := 0.7
var tx: Dictionary = {}
var font: Font
var font_small: Font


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
		var p := Vector2(fmod(k * 137.3, 960.0), fmod(k * 71.9, 540.0))
		draw_circle(p, 0.6 + (k % 3) * 0.3, Color(1, 1, 1, 0.25))
	match sheet:
		"tiers":
			_sheet_tiers()
		"styles":
			_sheet_styles()
		"zones":
			_sheet_zones()
		"custom":
			_sheet_custom()


# ------------------------------------------------------------------ ship exterior

# Closed hull seen from the side. pos = top-left of the frame box, u = pixels per cell.
# o: {tier (1-8), style, paint (Color, optional), stripe (Color), emblem (bool), name (String), parts: [[mount, effect, x 0..1]],
#     wear ("new" | "used" | "patched"), lights (Color)}
func ship(pos: Vector2, u: float, o: Dictionary) -> void:
	var tier: int = o.get("tier", 1)
	var fr: Array = FRAMES[tier - 1]
	var w: float = fr[0] * u
	var h: float = fr[1] * u
	var st: Array = STYLES[o.get("style", "patch")]
	var hull: Color = o.get("paint", st[0])
	var accent: Color = st[1]
	var win: Color = o.get("lights", st[2])
	var glow: Color = st[3]
	var style: String = o.get("style", "patch")
	var top := pos.y + h * 0.18
	var bot := pos.y + h * 0.95
	var x0 := pos.x
	var x1 := pos.x + w
	var mid := (top + bot) * 0.5
	# engines (behind)
	var n: int = ENGINES[tier - 1]
	for k in n:
		var ey := top + (k + 0.5) * (bot - top) / n
		var eh := minf((bot - top) / n * 0.7, u * 1.2)
		var fl := u * (2.0 + 0.4 * sin(t * 9.0 + k))
		draw_colored_polygon(PackedVector2Array([Vector2(x0 - u * 0.9, ey - eh * 0.4), Vector2(x0 - u * 0.9 - fl, ey),
			Vector2(x0 - u * 0.9, ey + eh * 0.4)]), Color(glow, 0.85))
		draw_colored_polygon(PackedVector2Array([Vector2(x0 - u * 0.9, ey - eh * 0.18), Vector2(x0 - u * 0.9 - fl * 0.6, ey),
			Vector2(x0 - u * 0.9, ey + eh * 0.18)]), Color(1, 1, 1, 0.9))
		_box(Rect2(x0 - u * 0.95, ey - eh * 0.5, u * 1.0, eh), hull.darkened(0.35))
	# tier features behind the hull
	if tier >= 5:  # fins
		_poly([Vector2(x0 + w * 0.1, top), Vector2(x0 + w * 0.02, top - u * 1.6), Vector2(x0 + w * 0.3, top)], hull.darkened(0.2))
		_poly([Vector2(x0 + w * 0.1, bot), Vector2(x0 + w * 0.02, bot + u * 1.4), Vector2(x0 + w * 0.3, bot)], hull.darkened(0.2))
	if tier >= 6:  # solar sail
		var sx := x0 + w * 0.42
		draw_line(Vector2(sx, top), Vector2(sx, top - u * 2.4), OUT, 2.0)
		_poly([Vector2(sx - u * 2.6, top - u * 2.2), Vector2(sx + u * 2.6, top - u * 2.6), Vector2(sx + u * 2.6, top - u * 1.8),
			Vector2(sx - u * 2.6, top - u * 1.4)], Color("#2f4f7a"))
	# hull body
	var nose := _nose_pts(tier, x1, top, bot, u)
	var body := PackedVector2Array([Vector2(x0, top + u * 0.4), Vector2(x0 + u * 0.4, top)])
	body.append_array(nose)
	body.append_array(PackedVector2Array([Vector2(x0 + u * 0.4, bot), Vector2(x0, bot - u * 0.4)]))
	if style == "vessel":
		draw_colored_polygon(body, Color(hull, 0.75))
	else:
		draw_colored_polygon(body, hull)
	_plates(style, x0, x1, top, bot, u, hull, accent, tier)
	# stripe
	if o.has("stripe"):
		draw_rect(Rect2(x0 + u * 0.2, mid + u * 0.6, w - u * 0.4, u * 0.35), o["stripe"])
	# windows
	var rows := maxi(1, int((bot - top) / (u * 1.6)))
	for r in rows:
		var wy := top + (r + 0.6) * (bot - top) / (rows + 0.4)
		var k := 0.0
		while k < w - u * 2.0:
			if style == "white" or int(k / u) % 3 != 2:
				draw_rect(Rect2(x0 + u * 1.2 + k, wy, u * 0.45, u * 0.3), win)
			k += u * (1.0 if style == "white" else 0.9)
	if tier >= 7:  # second deck line
		draw_line(Vector2(x0 + u, mid), Vector2(x1 - u, mid), hull.darkened(0.4), 2.0)
	draw_polyline(_closed(body), OUT, 2.0)
	# tier features in front
	if tier == 2 or tier >= 4 and tier != 5:
		var cn := 2 + tier
		for k in mini(cn, int(w / (u * 2.2))):
			_box(Rect2(x0 + u * 1.5 + k * u * 2.1, bot, u * 1.9, u * 0.9), [Color("#a0763c"), Color("#7a8a5a"), Color("#5a7a9a")][k % 3])
	if tier >= 3:  # mast
		draw_line(Vector2(x0 + u * 2, top), Vector2(x0 + u * 2, top - u * 1.5), OUT, 2.0)
		draw_circle(Vector2(x0 + u * 2, top - u * 1.6), u * 0.18, glow)
	if tier >= 4:  # bridge tower
		var bx := x1 - w * 0.22
		_poly([Vector2(bx - u * 1.6, top), Vector2(bx - u * 1.1, top - u * 1.3), Vector2(bx + u * 1.4, top - u * 1.3),
			Vector2(bx + u * 2.0, top)], hull.lightened(0.1))
		draw_rect(Rect2(bx - u * 0.8, top - u * 1.05, u * 2.4, u * 0.4), win)
	if tier >= 6:  # dome
		var dc := Vector2(x0 + w * 0.6, top)
		draw_arc(dc, u * 1.6, PI, TAU, 16, OUT, 3.0)
		draw_colored_polygon(_half_disc(dc, u * 1.5), Color("#9affc8", 0.35))
		draw_circle(dc + Vector2(-u * 0.4, -u * 0.5), u * 0.35, Color("#5fcf6a"))
	if tier >= 8:  # superstructure skyline and ring
		for k in 6:
			var bw := u * (1.0 + (k % 2) * 0.6)
			var bh := u * (1.2 + (k * 37 % 5) * 0.45)
			var bx2 := x0 + w * 0.22 + k * u * 1.7
			_box(Rect2(bx2, top - bh, bw, bh), hull.lightened(0.05))
			draw_rect(Rect2(bx2 + bw * 0.3, top - bh + u * 0.3, bw * 0.3, u * 0.25), win)
		draw_arc(Vector2(x0 + w * 0.5, mid), w * 0.56, -0.25, 0.25, 12, Color(glow, 0.6), 2.0)
		draw_arc(Vector2(x0 + w * 0.5, mid), w * 0.56, PI - 0.25, PI + 0.25, 12, Color(glow, 0.6), 2.0)
	if tier == 1:  # salvage claw at the nose
		var cx := x1 + u * 0.8
		for side in [-1.0, 1.0]:
			var arm := PackedVector2Array([Vector2(cx - u * 0.2, mid), Vector2(cx + u * 1.4, mid + side * u * 1.1), Vector2(cx + u * 2.4, mid + side * u * 0.2)])
			draw_polyline(arm, OUT, 5.0)
			draw_polyline(arm, Color("#c9a640"), 3.0)
	# wear
	match o.get("wear", "new"):
		"used":
			for k in 5:
				draw_circle(Vector2(x0 + w * (0.15 + k * 0.17), top + (bot - top) * (0.3 + (k % 2) * 0.4)), u * 0.7, Color(0, 0, 0, 0.18))
		"patched":
			for k in 4:
				var pr := Rect2(x0 + w * (0.18 + k * 0.19), top + (bot - top) * (0.25 + (k % 2) * 0.35), u * 1.3, u * 0.9)
				_box(pr, [Color("#6f7a5a"), Color("#9a6a3a"), Color("#5a6a7a"), Color("#8a8a7a")][k])
				for r in 4:
					draw_circle(pr.position + Vector2(u * 0.2 + r * u * 0.3, u * 0.15), 0.8, OUT)
	# markings
	if o.get("emblem", false):
		_emblem(Vector2(x1 - w * 0.08, mid + u * 0.2), u * 0.55)
	if o.has("name"):
		_box(Rect2(x1 - w * 0.34, bot - u * 0.75, u * 3.6, u * 0.55), Color("#2a2226"))
		draw_string(font_small, Vector2(x1 - w * 0.34 + u * 0.2, bot - u * 0.3), o["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, int(u * 0.5), ACCENT)
	if o.get("nose_art", false):
		draw_circle(Vector2(x1 - u * 0.2, mid - u * 0.6), u * 0.45, Color("#ffd23f"))
		draw_circle(Vector2(x1 + u * 0.05, mid - u * 0.75), u * 0.4, hull)
	# parts on hardpoints
	for p in o.get("parts", []):
		var px: float = x0 + w * float(p[2])
		var up: bool = p[0] == "top"
		var base := Vector2(px, top if up else bot + (u * 0.9 if tier == 2 or tier >= 4 else 0.0))
		if p[0] == "rear":
			base = Vector2(x0 + u * 0.8, top - u * 0.4)
		draw_set_transform(base, 0.0, Vector2.ONE * u / 18.0)
		ShipArt.draw_part(self, Vector2.ZERO, str(p[1]), up or p[0] == "rear", t)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _nose_pts(tier: int, x1: float, top: float, bot: float, u: float) -> PackedVector2Array:
	var mid := (top + bot) * 0.5
	if tier <= 2:
		return PackedVector2Array([Vector2(x1 - u * 0.4, top), Vector2(x1 + u * 0.6, top + u * 0.6), Vector2(x1 + u * 0.8, mid),
			Vector2(x1 + u * 0.6, bot - u * 0.6), Vector2(x1 - u * 0.4, bot)])
	if tier <= 4:
		return PackedVector2Array([Vector2(x1 - u, top), Vector2(x1 + u * 1.2, top + (mid - top) * 0.5), Vector2(x1 + u * 1.8, mid),
			Vector2(x1 + u * 1.2, bot - (bot - mid) * 0.5), Vector2(x1 - u, bot)])
	if tier <= 6:
		return PackedVector2Array([Vector2(x1 - u * 1.5, top), Vector2(x1 + u * 3.0, mid - u * 0.3), Vector2(x1 + u * 3.0, mid + u * 0.3),
			Vector2(x1 - u * 1.5, bot)])
	return PackedVector2Array([Vector2(x1 - u * 2.0, top), Vector2(x1 + u * 1.5, mid - u * 0.6), Vector2(x1 + u * 4.5, mid),
		Vector2(x1 + u * 1.5, mid + u * 0.6), Vector2(x1 - u * 2.0, bot)])


func _plates(style: String, x0: float, x1: float, top: float, bot: float, u: float, hull: Color, accent: Color, tier: int) -> void:
	match style:
		"patch":
			for k in 7:
				var r := Rect2(x0 + (x1 - x0) * (0.08 + k * 0.12), top + (bot - top) * (0.15 + (k * 3 % 5) * 0.14), u * 1.4, u * 0.9)
				draw_rect(r, accent if k % 2 == 0 else hull.lightened(0.15))
				for q in 3:
					draw_circle(r.position + Vector2(u * 0.25 + q * u * 0.45, u * 0.15), 0.8, OUT)
		"white":
			var k := x0 + u * 2.0
			while k < x1 - u:
				draw_line(Vector2(k, top + 2), Vector2(k, bot - 2), accent, 1.0)
				k += u * 2.0
			draw_rect(Rect2(x0 + u, bot - u * 0.45, x1 - x0 - u * 2, u * 0.18), Color("#4fb3ff"))
		"ember":
			for k in int((x1 - x0) / (u * 1.6)):
				var sx := x0 + u + k * u * 1.6
				_poly([Vector2(sx, top), Vector2(sx + u * 0.4, top - u * 0.7), Vector2(sx + u * 0.8, top)], hull.darkened(0.2))
				_poly([Vector2(sx, bot), Vector2(sx + u * 0.4, bot + u * 0.6), Vector2(sx + u * 0.8, bot)], hull.darkened(0.2))
			draw_polyline(PackedVector2Array([Vector2(x0 + u * 2, top + u), Vector2(x0 + u * 3, top + u * 1.8), Vector2(x0 + u * 2.6, top + u * 2.6),
				Vector2(x0 + u * 3.8, bot - u)]), Color("#ff5a2a"), 1.4)
		"coral":
			for k in 9:
				var c := Vector2(x0 + (x1 - x0) * (0.08 + k * 0.1), top + (bot - top) * (0.2 + (k * 7 % 5) * 0.15))
				draw_circle(c, u * (0.3 + (k % 3) * 0.12), accent)
			for k in int((x1 - x0) / (u * 2.0)):
				draw_arc(Vector2(x0 + u * 1.5 + k * u * 2, top), u * 0.6, PI, TAU, 8, hull.lightened(0.2), 2.0)
		"works":
			var k := x0
			while k < x1 - u:
				draw_colored_polygon(PackedVector2Array([Vector2(k, bot), Vector2(k + u * 0.5, bot - u * 0.5), Vector2(k + u, bot - u * 0.5),
					Vector2(k + u * 0.5, bot)]), accent)
				k += u
			draw_polyline(PackedVector2Array([Vector2(x0 + (x1 - x0) * 0.55, top), Vector2(x0 + (x1 - x0) * 0.62, top - u * 1.6),
				Vector2(x0 + (x1 - x0) * 0.75, top - u * 1.2), Vector2(x0 + (x1 - x0) * 0.75, top - u * 0.4)]), accent, 2.0)
		"vessel":
			for k in 3:
				var c := Vector2(x0 + (x1 - x0) * 0.5, (top + bot) * 0.5)
				var ring := PackedVector2Array()
				for q in 41:
					var a := TAU * q / 40.0
					ring.append(c + Vector2(cos(a) * (x1 - x0) * (0.18 + k * 0.1), sin(a) * (bot - top) * (0.3 + k * 0.1)))
				draw_polyline(ring, Color(accent, 0.45), 1.2)
			draw_circle(Vector2(x0 + (x1 - x0) * 0.5, (top + bot) * 0.5), u * 0.8, Color(1, 0.9, 1, 0.8))


func _emblem(p: Vector2, r: float) -> void:
	draw_circle(p, r + 1.2, OUT)
	draw_circle(p, r, Color("#3d5a80"))
	var pts := PackedVector2Array()
	for k in 10:
		var a := -PI * 0.5 + k * PI / 5.0
		pts.append(p + Vector2(cos(a), sin(a)) * (r * (0.85 if k % 2 == 0 else 0.38)))
	draw_colored_polygon(pts, Color("#e0b040"))


# ------------------------------------------------------------------ sheets

func _sheet_tiers() -> void:
	_text(Vector2(24, 34), tx["tiers_title"], ACCENT)
	_text(Vector2(24, 54), tx["tiers_sub"], DIM, 13, true)
	var info: Array = tx["tier_info"]
	for i in 8:
		var col := i / 4
		var row := i % 4
		var u := 10.0
		var base := Vector2(70 + col * 470, 96 + row * 112)
		ship(base, u, {"tier": i + 1, "style": "patch", "emblem": true})
		_text(base + Vector2(-50, -14), "%d. %s" % [i + 1, info[i][0]], ACCENT, 14, true)
		_text(base + Vector2(70, -14), info[i][1], DIM, 11, true)


func _sheet_styles() -> void:
	_text(Vector2(24, 34), tx["styles_title"], ACCENT)
	_text(Vector2(24, 54), tx["styles_sub"], DIM, 13, true)
	var keys := ["patch", "white", "ember", "coral", "works", "vessel"]
	for i in keys.size():
		var base := Vector2(70 + (i % 2) * 470, 110 + int(i / 2.0) * 145)
		draw_rect(Rect2(base - Vector2(56, 36), Vector2(450, 136)), PANEL)
		ship(base, 12.0, {"tier": 4, "style": keys[i], "emblem": i == 0})
		var info: Array = tx["style_info"][keys[i]]
		_text(base + Vector2(-46, -18), info[0], ACCENT, 15, true)
		_text(base + Vector2(-46, 92), info[1], DIM, 11, true)


func _sheet_zones() -> void:
	_text(Vector2(24, 34), tx["zones_title"], ACCENT)
	_text(Vector2(24, 54), tx["zones_sub"], DIM, 13, true)
	var u := 34.0
	var o := Vector2(110, 140)
	var cols := 20
	var rows := 6
	var hull := Rect2(o, Vector2(14 * u, 5 * u))
	draw_rect(hull.grow(8), Color("#1c1418"))
	draw_rect(hull.grow(6), Color("#6b4a36"))
	# zone fills
	var zones := [
		[Rect2(o + Vector2(12 * u, 0), Vector2(2 * u, 2 * u)), Color("#4fb3d9"), "bridge"],
		[Rect2(o, Vector2(u, 2 * u)), Color("#d0503c"), "engine"],
		[Rect2(o + Vector2(u, 2 * u), Vector2(11 * u, 2 * u)), Color("#d98a3a"), "production"],
		[Rect2(o + Vector2(u, 0), Vector2(11 * u, 2 * u)), Color("#6cc36a"), "living"],
		[Rect2(o + Vector2(0, 4 * u), Vector2(14 * u, u)), Color("#c9a640"), "cargo"],
	]
	for z in zones:
		draw_rect(z[0], Color(z[1], 0.28))
		draw_rect(z[0], z[1], false, 2.0)
		var lp: Vector2 = z[0].position + Vector2(6, 20)
		if z[2] == "engine":
			lp = z[0].position + Vector2(-96, 20)
		elif z[2] == "bridge":
			lp = z[0].position + Vector2(4, z[0].size.y + 18)
		_text(lp, tx["zone_names"][z[2]], z[1].lightened(0.3), 13, true)
	for r in rows - 1:
		draw_line(o + Vector2(0, r * u), o + Vector2(14 * u, r * u), Color(1, 1, 1, 0.08), 1.0)
	# ladder
	draw_rect(Rect2(o + Vector2(7 * u, 0), Vector2(u, 4 * u)), Color(1, 1, 1, 0.08))
	for k in 12:
		draw_line(o + Vector2(7 * u + 8, k * u / 3.0 + 6), o + Vector2(8 * u - 8, k * u / 3.0 + 6), Color("#a8977c"), 1.0)
	_text(o + Vector2(7 * u + 2, 4 * u - 6), tx["zone_names"]["ladder"], DIM, 11, true)
	# empty frame to the right
	for r in rows:
		for c in range(14, cols):
			draw_rect(Rect2(o + Vector2(c * u, r * u), Vector2(u, u)).grow(-3), Color(1, 1, 1, 0.12), false, 1.0)
	_text(o + Vector2(14.3 * u, 6 * u + 18), tx["zone_names"]["frame"], DIM, 11, true)
	# hardpoints
	for k in 6:
		var hp := o + Vector2((k * 2 + 1.5) * u, -8)
		draw_circle(hp, 5, Color("#ffd23f"))
		draw_circle(hp, 2, OUT)
	for k in 5:
		var hp := o + Vector2((k * 2.5 + 2) * u, 5 * u + 8)
		draw_circle(hp, 5, Color("#ffd23f"))
		draw_circle(hp, 2, OUT)
	_text(o + Vector2(0, -20), tx["zone_names"]["hardpoint"], ACCENT, 12, true)
	var notes: Array = tx["zone_notes"]
	for i in notes.size():
		_text(Vector2(110, 380 + i * 22), notes[i], DIM if i > 0 else TEXT, 13, true)


func _sheet_custom() -> void:
	_text(Vector2(24, 34), tx["custom_title"], ACCENT)
	_text(Vector2(24, 54), tx["custom_sub"], DIM, 13, true)
	var steps: Array = tx["custom_steps"]
	var looks := [
		{"tier": 3, "style": "patch"},
		{"tier": 3, "style": "patch", "paint": Color("#3d5a80"), "stripe": Color("#e0b040")},
		{"tier": 3, "style": "patch", "paint": Color("#3d5a80"), "stripe": Color("#e0b040"), "emblem": true, "name": "STARDUST", "nose_art": true},
		{"tier": 3, "style": "patch", "paint": Color("#3d5a80"), "stripe": Color("#e0b040"), "emblem": true, "name": "STARDUST", "nose_art": true,
			"parts": [["top", "power", 0.35], ["top", "production", 0.7], ["bottom", "cargo", 0.4], ["rear", "interval", 0.0]]},
		{"tier": 3, "style": "patch", "paint": Color("#3d5a80"), "stripe": Color("#e0b040"), "emblem": true, "name": "STARDUST", "nose_art": true,
			"parts": [["top", "power", 0.35], ["top", "production", 0.7], ["bottom", "cargo", 0.4], ["rear", "interval", 0.0]], "lights": Color("#9affc8")},
	]
	for i in looks.size():
		var base := Vector2(60 + (i % 3) * 310, 110 + int(i / 3.0) * 150)
		_text(base + Vector2(-30, -26), steps[i], ACCENT, 13, true)
		ship(base, 11.0, looks[i])
	var wear: Array = tx["wear_steps"]
	var wears := ["new", "used", "patched"]
	_text(Vector2(680, 252), tx["wear_title"], TEXT, 13, true)
	for i in 3:
		var base := Vector2(700, 290 + i * 80)
		ship(base, 7.0, {"tier": 3, "style": "patch", "wear": wears[i]})
		_text(base + Vector2(130, 20), wear[i], DIM, 11, true)
	_text(Vector2(40, 470), tx["custom_note1"], DIM, 12, true)
	_text(Vector2(40, 490), tx["custom_note2"], DIM, 12, true)


# ------------------------------------------------------------------ shapes

func _poly(pts, fill: Color) -> void:
	var p := PackedVector2Array(pts)
	draw_colored_polygon(p, fill)
	draw_polyline(_closed(p), OUT, 1.2)


func _box(r: Rect2, fill: Color) -> void:
	draw_rect(r, fill)
	draw_rect(r, OUT, false, 1.0)


func _half_disc(c: Vector2, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in 13:
		var a := PI + PI * k / 12.0
		out.append(c + Vector2(cos(a), sin(a)) * r)
	return out


func _closed(p: PackedVector2Array) -> PackedVector2Array:
	var out := p.duplicate()
	out.append(p[0])
	return out
