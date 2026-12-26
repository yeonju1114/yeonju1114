# Role: Ship exterior shapes for ship design v3.1: tier archetype blocks drawn in six race style shape languages
# Usage: ShipStyleArt.draw_ship(ci, origin, cell, tier, style, look, t) or ShipStyleArt.draw_bow / draw_engine for the cutaway
# Author: YeonJu / Version : 1.0
class_name ShipStyleArt
extends RefCounted

# Ported from the design sketch tools/art/ship_shape_canvas.gd (docs/ship_design.md 1-4, 2). Static drawing state
# (cell size, colors, silhouette) is set per ship by draw_ship.

const OUT := Color("#1c1418")
const SIL := Color("#1a1418")
# style: [hull, accent, window, glow]
const STYLES := {
	"patch": [Color("#8a5a3c"), Color("#6f7a5a"), Color("#ffd27a"), Color("#ffb347")],
	"white": [Color("#d8dde4"), Color("#9fb2c8"), Color("#8fd8ff"), Color("#4fb3ff")],
	"ember": [Color("#4a2228"), Color("#7a2a2a"), Color("#ff7a4a"), Color("#ff3a2a")],
	"coral": [Color("#3f8a78"), Color("#e07a6a"), Color("#fff0b0"), Color("#9affc8")],
	"works": [Color("#5a5f68"), Color("#e0b030"), Color("#ffe0a0"), Color("#ffcc33")],
	"vessel": [Color("#5a4a9a"), Color("#b49cf0"), Color("#e8dcff"), Color("#c070ff")],
}

static var sil := false
static var style := "patch"
static var u := 10.0
static var hull := Color.WHITE
static var accent := Color.WHITE
static var win := Color.WHITE
static var glow := Color.WHITE
static var seed_i := 0
static var t := 0.0


static func set_style(st: String, cell: float, look: Dictionary = {}, silhouette: bool = false) -> void:
	style = st if STYLES.has(st) else "patch"
	u = cell
	sil = silhouette
	var c: Array = STYLES[style]
	hull = c[0]
	accent = c[1]
	win = c[2]
	glow = c[3]
	var paint: Dictionary = look.get("paint", {})
	var hi := int(paint.get("hull", 0))
	if hi > 0 and hi < OutfitRules.HULL_COLORS.size():
		hull = Color(OutfitRules.HULL_COLORS[hi])
	var li := int(paint.get("lights", 0))
	if li > 0 and li < OutfitRules.LIGHT_COLORS.size():
		win = Color(OutfitRules.LIGHT_COLORS[li])


# Bounding box of a tier archetype in cells (room for engine flames on the left).
static func bbox(tier: int) -> Rect2:
	var r := Rect2()
	var first := true
	for b in ShipShape.blocks(tier):
		var br := Rect2(b[1], b[2], b[3], b[4]).abs()
		if b[0] == "ring_back" or b[0] == "ring_front":
			br = Rect2(b[1] - b[3], b[2] - b[4], b[3] * 2.0, b[4] * 2.0)
		if b[0] == "turret":
			br = Rect2(b[1] - 0.8, b[2] - 1.4, 1.6, 2.8)
		r = br if first else r.merge(br)
		first = false
	return r.grow_individual(1.6, 0.2, 0.2, 0.2)


# Whole archetype of a tier at org (archetype origin) with cell size `cell`.
static func draw_ship(ci: CanvasItem, org: Vector2, cell: float, tier: int, st: String, look: Dictionary = {}, time: float = 0.0,
		silhouette: bool = false) -> void:
	set_style(st, cell, look, silhouette)
	t = time
	var k := 0
	for b in ShipShape.blocks(tier):
		seed_i = tier * 31 + k * 7
		k += 1
		draw_block(ci, org, b)


# Fits the archetype into box (screen rect). Returns [archetype origin, cell size].
static func fit(box: Rect2, tier: int) -> Array:
	var bb := bbox(tier)
	var cell := minf(box.size.x / bb.size.x, box.size.y / bb.size.y)
	var org := box.position + (box.size - bb.size * cell) * 0.5 - bb.position * cell
	return [org, cell]


# Cutaway helpers: one bow / engine block in the current style.
static func draw_bow(ci: CanvasItem, r: Rect2, st: String, cell: float, look: Dictionary = {}) -> void:
	set_style(st, cell, look)
	seed_i = 3
	_bow(ci, r)


static func draw_engine(ci: CanvasItem, r: Rect2, st: String, cell: float, time: float, look: Dictionary = {}) -> void:
	set_style(st, cell, look)
	t = time
	seed_i = int(r.position.y)
	_engine(ci, r)


static func hull_color(st: String) -> Color:
	return STYLES.get(st, STYLES["patch"])[0]


# ------------------------------------------------------------------ style shape language

static func _h(i: int) -> float:
	var v := sin(float(i) * 12.9898 + 4.1) * 43758.5453
	return v - floorf(v)


static func _col(col: Color) -> Color:
	return SIL if sil else col


static func _fill(ci: CanvasItem, pts: PackedVector2Array, col: Color, line: float = 1.6) -> void:
	ci.draw_colored_polygon(pts, _col(col))
	if not sil:
		ci.draw_polyline(_closed(pts), OUT, line)


static func _rounded(r: Rect2, rad: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	rad = minf(rad, minf(r.size.x, r.size.y) * 0.5)
	var cs := [[r.end.x - rad, r.position.y + rad, -PI * 0.5], [r.end.x - rad, r.end.y - rad, 0.0],
		[r.position.x + rad, r.end.y - rad, PI * 0.5], [r.position.x + rad, r.position.y + rad, PI]]
	for cc in cs:
		for q in 7:
			var a: float = cc[2] + q * PI * 0.5 / 6.0
			p.append(Vector2(cc[0], cc[1]) + Vector2(cos(a), sin(a)) * rad)
	return p


static func _ellipse(c: Vector2, rx: float, ry: float, n: int = 28) -> PackedVector2Array:
	var p := PackedVector2Array()
	for q in n:
		var a := TAU * q / n
		p.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return p


static func _windows(ci: CanvasItem, r: Rect2, step: float = 1.0) -> void:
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
					ci.draw_circle(Vector2(x, wy + u * 0.15), u * 0.2, win)
				elif style == "ember":
					ci.draw_colored_polygon(PackedVector2Array([Vector2(x, wy + u * 0.3), Vector2(x + u * 0.25, wy), Vector2(x + u * 0.5, wy + u * 0.3)]), win)
				else:
					ci.draw_rect(Rect2(x, wy, u * 0.45, u * 0.3), win)
			x += u * step
			i += 1


# Main body block: the same rect becomes six very different shapes.
static func _body(ci: CanvasItem, r: Rect2) -> void:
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
				_fill(ci, _rounded(Rect2(bx, r.position.y - u * 1.0, u * 2.2, u * 1.3), 1.0), hull.darkened(0.15))
			_fill(ci, pts, hull)
			if not sil:
				for k in int(r.size.x / (u * 1.6)):
					var pr := Rect2(r.position.x + u * 0.4 + k * u * 1.6, r.position.y + r.size.y * (0.15 + _h(seed_i + k * 3) * 0.5), u * 1.3, u * 0.8)
					ci.draw_rect(pr, accent if k % 2 == 0 else hull.lightened(0.15))
					for q in 3:
						ci.draw_circle(pr.position + Vector2(u * 0.25 + q * u * 0.4, u * 0.15), 0.8, OUT)
				_windows(ci, r, 0.9)
		"white":  # capsule, even panel lines, guide light strip
			_fill(ci, _rounded(r, r.size.y * 0.48), hull)
			if not sil:
				var x := r.position.x + u * 2.0
				while x < r.end.x - u * 1.5:
					ci.draw_line(Vector2(x, r.position.y + u * 0.3), Vector2(x, r.end.y - u * 0.3), accent, 1.0)
					x += u * 2.0
				ci.draw_rect(Rect2(r.position.x + r.size.y * 0.4, r.end.y - u * 0.5, r.size.x - r.size.y * 0.8, u * 0.16), glow)
				_windows(ci, r, 1.0)
		"ember":  # leaning blade, spikes along the edges, glowing cracks
			var lean := minf(r.size.y * 0.5, r.size.x * 0.25)
			var pts := PackedVector2Array([Vector2(r.position.x + lean, r.position.y), Vector2(r.end.x, r.position.y + r.size.y * 0.12),
				Vector2(r.end.x - lean * 0.4, r.end.y), Vector2(r.position.x, r.end.y - r.size.y * 0.1)])
			if true:
				var n := int(r.size.x / (u * 1.7))
				for k in n:
					var sx := r.position.x + lean + k * (r.size.x - lean) / maxf(1, n)
					_fill(ci, PackedVector2Array([Vector2(sx, r.position.y + 2), Vector2(sx - u * 0.6, r.position.y - u * (0.6 + _h(seed_i + k) * 0.7)),
						Vector2(sx + u * 0.6, r.position.y + 2)]), hull.darkened(0.25), 1.0)
					if k % 2 == 0:
						_fill(ci, PackedVector2Array([Vector2(sx - lean * 0.5, r.end.y - 2), Vector2(sx - lean * 0.5 - u * 0.5, r.end.y + u * 0.7),
							Vector2(sx - lean * 0.5 + u * 0.5, r.end.y - 2)]), hull.darkened(0.25), 1.0)
			_fill(ci, pts, hull)
			if not sil:
				ci.draw_polyline(PackedVector2Array([r.position + Vector2(lean + u * 0.6, u * 0.5), r.position + Vector2(lean + u * 1.4, r.size.y * 0.5),
					r.position + Vector2(lean + u * 1.0, r.size.y * 0.8)]), Color("#ff5a2a"), 1.4)
				_windows(ci, Rect2(r.position + Vector2(lean, 0), r.size - Vector2(lean * 1.3, 0)), 1.3)
		"coral":  # lumpy chain of lobes, spots
			var n := maxi(1, int(r.size.x / (r.size.y * 0.8)))
			var lobes := []
			for k in n:
				var cx := r.position.x + r.size.x * (k + 0.5) / n
				var ry := r.size.y * (0.45 + _h(seed_i + k) * 0.12)
				lobes.append([Vector2(cx, r.get_center().y + (_h(seed_i + k + 7) - 0.5) * u * 0.5), r.size.x / n * 0.62, ry])
			if not sil:
				for l in lobes:
					ci.draw_colored_polygon(_ellipse(l[0], l[1] + 1.6, l[2] + 1.6), OUT)
			for l in lobes:
				ci.draw_colored_polygon(_ellipse(l[0], l[1], l[2]), _col(hull))
			if not sil:
				for k in n * 3:
					var l: Array = lobes[k % n]
					ci.draw_circle(l[0] + Vector2((_h(seed_i + k * 5) - 0.5) * l[1], (_h(seed_i + k * 9) - 0.5) * l[2]), u * (0.2 + _h(k) * 0.25), accent)
				_windows(ci, r.grow(-u * 0.4), 1.6)
		"works":  # open truss frame with plated modules hung in it
			if not sil:
				ci.draw_rect(r, hull.darkened(0.55))
			var x := r.position.x
			var k := 0
			while x < r.end.x - 1:
				var w := minf(u * 2.0, r.end.x - x)
				if not sil:
					ci.draw_line(Vector2(x, r.position.y), Vector2(x + w, r.end.y), hull.lightened(0.1), 1.6)
					ci.draw_line(Vector2(x, r.end.y), Vector2(x + w, r.position.y), hull.lightened(0.1), 1.6)
				if _h(seed_i + k) > 0.35:
					var mr := Rect2(x + u * 0.15, r.position.y + u * 0.15, w - u * 0.3, r.size.y * (0.45 + _h(seed_i + k + 3) * 0.4))
					_fill(ci, _rounded(mr, 1.0), hull, 1.2)
					if not sil:
						_windows(ci, mr, 1.0)
				x += w
				k += 1
			if sil:
				ci.draw_rect(r, SIL, false, u * 0.35)
				for q in int(r.size.x / (u * 2.0)) + 1:
					ci.draw_line(r.position + Vector2(q * u * 2.0, 0), r.position + Vector2(q * u * 2.0, r.size.y), SIL, u * 0.25)
			else:
				ci.draw_rect(r, OUT, false, 2.0)
				var yy := r.end.y - u * 0.35
				var xx := r.position.x
				while xx < r.end.x - u * 0.5:
					ci.draw_colored_polygon(PackedVector2Array([Vector2(xx, r.end.y), Vector2(xx + u * 0.45, yy), Vector2(xx + u * 0.9, yy),
						Vector2(xx + u * 0.45, r.end.y)]), accent)
					xx += u * 0.9
		"vessel":  # floating translucent lens, glowing core, gap around it
			var rr := r.grow(-u * 0.25)
			var c := rr.get_center()
			if sil:
				ci.draw_colored_polygon(_ellipse(c, rr.size.x * 0.5, rr.size.y * 0.5), SIL)
				return
			ci.draw_colored_polygon(_ellipse(c, rr.size.x * 0.5, rr.size.y * 0.5), Color(hull, 0.72))
			ci.draw_polyline(_closed(_ellipse(c, rr.size.x * 0.5, rr.size.y * 0.5)), accent, 1.6)
			ci.draw_polyline(_closed(_ellipse(c, rr.size.x * 0.34, rr.size.y * 0.3)), Color(accent, 0.5), 1.0)
			ci.draw_circle(c, minf(rr.size.y * 0.22, u * 0.9), Color(1, 0.92, 1, 0.85))
			for k in 6:
				ci.draw_circle(c + Vector2((k - 2.5) * rr.size.x * 0.14, -rr.size.y * 0.18), u * 0.14, win)


static func _bow(ci: CanvasItem, r: Rect2) -> void:
	var x0 := r.position.x
	var x1 := r.end.x
	var y0 := r.position.y
	var y1 := r.end.y
	var cy := r.get_center().y
	var h := r.size.y
	match style:
		"patch":  # blunt stepped prow with bumper
			_fill(ci, PackedVector2Array([Vector2(x0, y0), Vector2(x0 + r.size.x * 0.55, y0 + h * 0.1), Vector2(x1, y0 + h * 0.3),
				Vector2(x1, y1 - h * 0.25), Vector2(x0 + r.size.x * 0.6, y1 - h * 0.05), Vector2(x0, y1)]), hull.lightened(0.05))
			if not sil:
				ci.draw_rect(Rect2(x1 - u * 0.5, y0 + h * 0.3, u * 0.5, h * 0.45), accent)
		"white":  # smooth rounded nose
			var pts := PackedVector2Array([Vector2(x0, y0 + h * 0.02)])
			for q in 13:
				var a := -PI * 0.5 + q * PI / 12.0
				pts.append(Vector2(x0 + cos(a) * r.size.x, cy + sin(a) * h * 0.48))
			pts.append(Vector2(x0, y1 - h * 0.02))
			_fill(ci, pts, hull)
			if not sil:
				ci.draw_rect(Rect2(x0 + r.size.x * 0.25, cy - h * 0.18, r.size.x * 0.4, h * 0.14), win)
		"ember":  # hooked horn curling down
			_fill(ci, PackedVector2Array([Vector2(x0, y0 + h * 0.12), Vector2(x0 + r.size.x * 0.5, y0 + h * 0.15), Vector2(x1 + r.size.x * 0.2, y0 + h * 0.45),
				Vector2(x1 + r.size.x * 0.35, y1 + h * 0.15), Vector2(x1 - r.size.x * 0.05, y0 + h * 0.7), Vector2(x0 + r.size.x * 0.45, y1 - h * 0.05),
				Vector2(x0 - r.size.x * 0.1, y1)]), hull.darkened(0.1))
			if not sil:
				ci.draw_circle(Vector2(x0 + r.size.x * 0.55, y0 + h * 0.4), u * 0.25, glow)
		"coral":  # bulb with tendrils
			for q in 3:
				var a0 := Vector2(x0 + r.size.x * 0.7, cy + (q - 1) * h * 0.25)
				var pl := PackedVector2Array([a0, a0 + Vector2(u * 1.0, (q - 1) * u * 0.6 + u * 0.3), a0 + Vector2(u * 2.0, (q - 1) * u * 0.9)])
				ci.draw_polyline(pl, _col(hull.darkened(0.2)), maxf(2.0, u * 0.3))
			if not sil:
				ci.draw_colored_polygon(_ellipse(Vector2(x0 + r.size.x * 0.35, cy), r.size.x * 0.62 + 1.6, h * 0.52 + 1.6), OUT)
			ci.draw_colored_polygon(_ellipse(Vector2(x0 + r.size.x * 0.35, cy), r.size.x * 0.62, h * 0.52), _col(hull.lightened(0.08)))
			if not sil:
				ci.draw_circle(Vector2(x0 + r.size.x * 0.45, cy - h * 0.1), u * 0.35, glow)
		"works":  # flat bulldozer face, hazard stripes, push frame
			_fill(ci, PackedVector2Array([Vector2(x0, y0), Vector2(x1 - r.size.x * 0.3, y0), Vector2(x1 - r.size.x * 0.3, y1), Vector2(x0, y1)]), hull)
			_fill(ci, PackedVector2Array([Vector2(x1 - r.size.x * 0.3, y0 - h * 0.1), Vector2(x1, y0 - h * 0.05), Vector2(x1, y1 + h * 0.05),
				Vector2(x1 - r.size.x * 0.3, y1 + h * 0.1)]), accent)
			if not sil:
				var yy := y0
				while yy < y1:
					ci.draw_line(Vector2(x1 - r.size.x * 0.3, yy), Vector2(x1, yy + h * 0.12), OUT, 2.0)
					yy += h * 0.2
		"vessel":  # crystal spike, detached by a light gap
			var pts := PackedVector2Array([Vector2(x0 + u * 0.4, cy - h * 0.35), Vector2(x0 + r.size.x * 0.6, y0), Vector2(x1 + r.size.x * 0.4, cy),
				Vector2(x0 + r.size.x * 0.6, y1), Vector2(x0 + u * 0.4, cy + h * 0.35)])
			if sil:
				ci.draw_colored_polygon(pts, SIL)
			else:
				ci.draw_colored_polygon(pts, Color(accent, 0.7))
				ci.draw_polyline(_closed(pts), Color(1, 1, 1, 0.8), 1.2)
				ci.draw_line(Vector2(x0 - u * 0.2, cy), Vector2(x0 + u * 0.4, cy), glow, 2.0)


static func _engine(ci: CanvasItem, r: Rect2) -> void:
	var n := maxi(1, int(r.size.y / (u * 1.15)))
	for k in n:
		var cy := r.position.y + (k + 0.5) * r.size.y / n
		var eh := r.size.y / n * (0.75 if style != "patch" else 0.5 + _h(seed_i + k) * 0.45)
		var fl := u * (2.2 + 0.4 * sin(t * 9.0 + k))
		if not sil:
			var fc := glow
			ci.draw_colored_polygon(PackedVector2Array([Vector2(r.position.x, cy - eh * 0.35), Vector2(r.position.x - fl, cy),
				Vector2(r.position.x, cy + eh * 0.35)]), Color(fc, 0.85))
			ci.draw_colored_polygon(PackedVector2Array([Vector2(r.position.x, cy - eh * 0.15), Vector2(r.position.x - fl * 0.55, cy),
				Vector2(r.position.x, cy + eh * 0.15)]), Color(1, 1, 1, 0.9))
		var er := Rect2(r.position.x, cy - eh * 0.5, r.size.x, eh)
		match style:
			"white":
				_fill(ci, _rounded(er, eh * 0.45), hull.darkened(0.15))
			"ember":
				_fill(ci, PackedVector2Array([er.position, Vector2(er.end.x, er.position.y + eh * 0.2), Vector2(er.end.x, er.end.y - eh * 0.2),
					Vector2(er.position.x, er.end.y), Vector2(er.position.x + er.size.x * 0.3, cy)]), hull.darkened(0.3))
			"coral":
				if not sil:
					ci.draw_colored_polygon(_ellipse(er.get_center(), er.size.x * 0.55 + 1.5, eh * 0.5 + 1.5), OUT)
				ci.draw_colored_polygon(_ellipse(er.get_center(), er.size.x * 0.55, eh * 0.5), _col(hull.darkened(0.2)))
			"vessel":
				if sil:
					ci.draw_colored_polygon(_ellipse(er.get_center(), er.size.x * 0.3, eh * 0.5), SIL)
				else:
					ci.draw_polyline(_closed(_ellipse(er.get_center(), er.size.x * 0.3, eh * 0.5)), glow, 2.0)
			"works":
				_fill(ci, PackedVector2Array([er.position, Vector2(er.end.x, er.position.y), er.end, Vector2(er.position.x, er.end.y)]), hull.darkened(0.3))
				if not sil:
					ci.draw_rect(Rect2(er.position.x + er.size.x * 0.6, er.position.y, er.size.x * 0.15, eh), accent)
			_:
				_fill(ci, PackedVector2Array([er.position, Vector2(er.end.x, er.position.y - eh * 0.1), Vector2(er.end.x, er.end.y + eh * 0.1),
					Vector2(er.position.x, er.end.y)]), hull.darkened(0.35))


static func _tower(ci: CanvasItem, r: Rect2) -> void:
	match style:
		"patch":  # stacked offset boxes
			var hh := r.size.y / 2.0
			_fill(ci, _rounded(Rect2(r.position.x, r.position.y + hh, r.size.x, hh + u * 0.2), 1.0), hull.lightened(0.05))
			_fill(ci, _rounded(Rect2(r.position.x + r.size.x * 0.25, r.position.y, r.size.x * 0.6, hh + 1), 1.0), hull.darkened(0.1))
			if not sil:
				ci.draw_rect(Rect2(r.position.x + r.size.x * 0.32, r.position.y + hh * 0.3, r.size.x * 0.45, hh * 0.3), win)
		"white":  # tapered smooth tower
			_fill(ci, PackedVector2Array([Vector2(r.position.x, r.end.y + u * 0.2), Vector2(r.position.x + r.size.x * 0.2, r.position.y + r.size.y * 0.15),
				Vector2(r.position.x + r.size.x * 0.5, r.position.y), Vector2(r.end.x - r.size.x * 0.1, r.position.y + r.size.y * 0.15),
				Vector2(r.end.x, r.end.y + u * 0.2)]), hull.lightened(0.05))
			if not sil:
				ci.draw_rect(Rect2(r.position.x + r.size.x * 0.25, r.position.y + r.size.y * 0.35, r.size.x * 0.55, u * 0.3), win)
		"ember":  # horned spire
			_fill(ci, PackedVector2Array([Vector2(r.position.x, r.end.y + u * 0.2), Vector2(r.position.x + r.size.x * 0.3, r.position.y + r.size.y * 0.3),
				Vector2(r.position.x + r.size.x * 0.1, r.position.y - u * 0.8), Vector2(r.position.x + r.size.x * 0.5, r.position.y + r.size.y * 0.2),
				Vector2(r.end.x + r.size.x * 0.2, r.position.y - u * 0.5), Vector2(r.end.x - r.size.x * 0.2, r.position.y + r.size.y * 0.4),
				Vector2(r.end.x, r.end.y + u * 0.2)]), hull.darkened(0.1))
			if not sil:
				ci.draw_circle(r.get_center(), u * 0.22, glow)
		"coral":  # mushroom stalk with cap
			_fill(ci, PackedVector2Array([Vector2(r.position.x + r.size.x * 0.35, r.end.y + u * 0.2), Vector2(r.position.x + r.size.x * 0.4, r.position.y + r.size.y * 0.4),
				Vector2(r.end.x - r.size.x * 0.4, r.position.y + r.size.y * 0.4), Vector2(r.end.x - r.size.x * 0.35, r.end.y + u * 0.2)]), hull.darkened(0.1), 1.2)
			if not sil:
				ci.draw_colored_polygon(_ellipse(Vector2(r.get_center().x, r.position.y + r.size.y * 0.35), r.size.x * 0.62 + 1.5, r.size.y * 0.35 + 1.5), OUT)
			ci.draw_colored_polygon(_ellipse(Vector2(r.get_center().x, r.position.y + r.size.y * 0.35), r.size.x * 0.62, r.size.y * 0.35), _col(accent))
		"works":  # open gantry with a crane boom
			var c := _col(hull.lightened(0.15)) if not sil else SIL
			var w := maxf(2.0, u * 0.2)
			ci.draw_line(Vector2(r.position.x, r.end.y), Vector2(r.position.x + r.size.x * 0.2, r.position.y), c, w)
			ci.draw_line(Vector2(r.end.x, r.end.y), Vector2(r.end.x - r.size.x * 0.2, r.position.y), c, w)
			ci.draw_line(Vector2(r.position.x + r.size.x * 0.2, r.position.y), Vector2(r.end.x + r.size.x * 0.6, r.position.y - u * 0.4), _col(accent), w * 1.2)
			for q in 3:
				var yy := r.end.y - (q + 1) * r.size.y / 4.0
				ci.draw_line(Vector2(r.position.x + q * r.size.x * 0.06, yy), Vector2(r.end.x - q * r.size.x * 0.06, yy), c, w * 0.7)
			ci.draw_line(Vector2(r.end.x + r.size.x * 0.6, r.position.y - u * 0.4), Vector2(r.end.x + r.size.x * 0.6, r.position.y + u * 0.8), c, 1.5)
			_fill(ci, _rounded(Rect2(r.position.x + r.size.x * 0.25, r.position.y + r.size.y * 0.2, r.size.x * 0.5, r.size.y * 0.35), 1.0), hull, 1.2)
		"vessel":  # floating crystal above the body
			var cx := r.get_center().x
			var pts := PackedVector2Array([Vector2(cx, r.position.y - u * 0.6), Vector2(r.end.x, r.get_center().y - u * 0.3),
				Vector2(cx, r.end.y - u * 0.3), Vector2(r.position.x, r.get_center().y - u * 0.3)])
			if sil:
				ci.draw_colored_polygon(pts, SIL)
			else:
				ci.draw_colored_polygon(pts, Color(accent, 0.75))
				ci.draw_polyline(_closed(pts), Color(1, 1, 1, 0.8), 1.2)
				ci.draw_line(Vector2(cx, r.end.y - u * 0.3), Vector2(cx, r.end.y + u * 0.3), Color(glow, 0.6), 2.0)


static func _wing(ci: CanvasItem, r: Rect2, up: bool) -> void:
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
			ci.draw_line(Vector2(pr.get_center().x, base_y), Vector2(pr.get_center().x, pr.get_center().y), _col(hull.lightened(0.15)), maxf(2.0, u * 0.25))
			_fill(ci, PackedVector2Array([pr.position, Vector2(pr.end.x, pr.position.y), pr.end, Vector2(pr.position.x, pr.end.y)]), Color("#3a4250"))
			if not sil:
				for q in 8:
					var xx := pr.position.x + (q + 0.5) * pr.size.x / 8.0
					ci.draw_line(Vector2(xx, pr.position.y + 2), Vector2(xx, pr.end.y - 2), Color("#9aa8b8"), 1.0)
			return
		"vessel":  # detached light petal
			var c := Vector2(x0 + w * 0.5, lerpf(base_y, tip_y, 0.55))
			pts = _ellipse(c, w * 0.42, r.size.y * 0.32, 20)
			if sil:
				ci.draw_colored_polygon(pts, SIL)
			else:
				ci.draw_colored_polygon(pts, Color(accent, 0.45))
				ci.draw_polyline(_closed(pts), Color(1, 1, 1, 0.6), 1.0)
			return
	_fill(ci, pts, hull.darkened(0.2))
	if not sil and style == "coral":
		for q in 4:
			ci.draw_line(Vector2(x1 - w * 0.15 - q * w * 0.18, base_y), Vector2(x0 + w * 0.2 + q * w * 0.1, lerpf(base_y, tip_y, 0.8)), accent, 1.0)


static func _dome(ci: CanvasItem, r: Rect2) -> void:
	var c := r.get_center()
	var rx := r.size.x * 0.5
	var ry := r.size.y * 0.5
	var e := _ellipse(c, rx, ry, 40)
	if sil:
		ci.draw_colored_polygon(e, SIL)
		return
	match style:
		"patch":
			ci.draw_colored_polygon(e, hull)
			ci.draw_colored_polygon(_ellipse(c + Vector2(0, -ry * 0.15), rx * 0.82, ry * 0.7, 32), Color("#9affc8", 0.35))
			for q in 5:
				var a := -PI * 0.9 + q * PI * 0.2
				ci.draw_line(c, c + Vector2(cos(a) * rx * 0.82, sin(a) * ry * 0.85), Color(OUT, 0.8), 1.4)
			ci.draw_circle(c + Vector2(-rx * 0.2, -ry * 0.2), minf(rx, ry) * 0.25, Color("#5fcf6a"))
		"white":
			ci.draw_colored_polygon(e, hull)
			ci.draw_rect(Rect2(c.x - rx * 0.8, c.y - ry * 0.1, rx * 1.6, ry * 0.15), win)
			ci.draw_arc(c, minf(rx, ry) * 0.9, -2.6, -0.6, 16, Color(1, 1, 1, 0.6), 2.0)
		"ember":
			ci.draw_colored_polygon(e, hull.darkened(0.1))
			ci.draw_polyline(PackedVector2Array([c + Vector2(-rx * 0.5, -ry * 0.4), c + Vector2(-rx * 0.1, 0), c + Vector2(-rx * 0.3, ry * 0.4)]), glow, 1.6)
			ci.draw_polyline(PackedVector2Array([c + Vector2(rx * 0.3, -ry * 0.5), c + Vector2(rx * 0.5, -ry * 0.05), c + Vector2(rx * 0.2, ry * 0.3)]), glow, 1.6)
		"coral":
			ci.draw_colored_polygon(e, Color(hull, 0.85))
			for q in 6:
				ci.draw_circle(c + Vector2((_h(q) - 0.5) * rx * 1.2, (_h(q + 9) - 0.5) * ry * 1.2), minf(rx, ry) * 0.12, Color("#9affc8"))
		"works":
			ci.draw_colored_polygon(e, hull.darkened(0.4))
			for q in 5:
				ci.draw_line(c + Vector2(-rx, (q - 2) * ry * 0.35), c + Vector2(rx, (q - 2) * ry * 0.35), hull.lightened(0.2), 1.2)
				ci.draw_line(c + Vector2((q - 2) * rx * 0.35, -ry), c + Vector2((q - 2) * rx * 0.35, ry), hull.lightened(0.2), 1.2)
		"vessel":
			ci.draw_colored_polygon(e, Color(hull, 0.6))
			ci.draw_circle(c, minf(rx, ry) * 0.45, Color(1, 0.9, 1, 0.7))
			ci.draw_polyline(_closed(_ellipse(c, rx * 0.7, ry * 0.7)), Color(accent, 0.6), 1.2)
	ci.draw_polyline(_closed(e), OUT if style != "vessel" else accent, 2.0)


static func _container(ci: CanvasItem, r: Rect2) -> void:
	var rr := r.grow(-u * 0.08)
	match style:
		"white":
			_fill(ci, _rounded(rr, rr.size.y * 0.4), hull.darkened(0.08), 1.2)
		"coral":
			if not sil:
				ci.draw_colored_polygon(_ellipse(rr.get_center(), rr.size.x * 0.5 + 1.2, rr.size.y * 0.5 + 1.2), OUT)
			ci.draw_colored_polygon(_ellipse(rr.get_center(), rr.size.x * 0.5, rr.size.y * 0.5), _col(accent.darkened(0.1)))
		"vessel":
			var cpts := PackedVector2Array([Vector2(rr.get_center().x, rr.position.y), Vector2(rr.end.x, rr.get_center().y),
				Vector2(rr.get_center().x, rr.end.y), Vector2(rr.position.x, rr.get_center().y)])
			if sil:
				ci.draw_colored_polygon(cpts, SIL)
			else:
				ci.draw_colored_polygon(cpts, Color(accent, 0.6))
				ci.draw_polyline(_closed(cpts), Color(1, 1, 1, 0.7), 1.0)
		"ember":
			_fill(ci, PackedVector2Array([rr.position + Vector2(rr.size.x * 0.15, 0), Vector2(rr.end.x, rr.position.y), rr.end - Vector2(rr.size.x * 0.15, 0),
				Vector2(rr.position.x, rr.end.y)]), hull.darkened(0.15), 1.2)
		_:
			var cols := [Color("#a0763c"), Color("#7a8a5a"), Color("#5a7a9a")] if style == "patch" else [accent, Color("#c0503a"), Color("#4a7a9a")]
			_fill(ci, PackedVector2Array([rr.position, Vector2(rr.end.x, rr.position.y), rr.end, Vector2(rr.position.x, rr.end.y)]), cols[seed_i % 3], 1.2)
			if not sil:
				for q in range(1, 4):
					ci.draw_line(rr.position + Vector2(q * rr.size.x / 4.0, 2), rr.position + Vector2(q * rr.size.x / 4.0, rr.size.y - 2), Color(0, 0, 0, 0.3), 1.2)


static func _link(ci: CanvasItem, r: Rect2) -> void:
	var a := Vector2(r.position.x, r.get_center().y) if r.size.x > r.size.y else Vector2(r.get_center().x, r.position.y)
	var b := Vector2(r.end.x, r.get_center().y) if r.size.x > r.size.y else Vector2(r.get_center().x, r.end.y)
	var th := minf(r.size.x, r.size.y)
	match style:
		"white":
			ci.draw_line(a, b, _col(hull.darkened(0.1)), th)
		"coral":
			var pl := PackedVector2Array()
			for q in 13:
				var f := q / 12.0
				var n := (b - a).orthogonal().normalized()
				pl.append(a.lerp(b, f) + n * sin(f * TAU * 2.0) * th * 0.4)
			ci.draw_polyline(pl, _col(hull.darkened(0.15)), th * 0.8)
		"vessel":
			ci.draw_line(a, b, Color(glow, 0.55) if not sil else SIL, th * 0.6)
		"ember":
			ci.draw_line(a, b, _col(hull.darkened(0.3)), th * 0.7)
			for q in int(a.distance_to(b) / (u * 0.8)):
				var p := a.lerp(b, (q + 0.5) * u * 0.8 / a.distance_to(b))
				var n := (b - a).orthogonal().normalized()
				ci.draw_line(p - n * th, p + n * th, _col(hull.darkened(0.15)), maxf(1.5, u * 0.15))
		_:
			ci.draw_line(a, b, _col(hull.darkened(0.3)), th)
			if not sil:
				var n := int(a.distance_to(b) / th)
				for q in n:
					var p0 := a.lerp(b, float(q) / n)
					var p1 := a.lerp(b, float(q + 1) / n)
					var off := (b - a).orthogonal().normalized() * th * 0.4
					ci.draw_line(p0 - off, p1 + off, hull.lightened(0.15), 1.0)


static func _cable(ci: CanvasItem, r: Rect2) -> void:
	var a := r.position
	var b := r.position + Vector2(r.size.x, 0)
	var pl := PackedVector2Array()
	for q in 9:
		var f := q / 8.0
		pl.append(a.lerp(b, f) + Vector2(0, sin(f * PI) * u * 0.4))
	ci.draw_polyline(pl, SIL if sil else Color("#8a7a6a"), maxf(1.5, u * 0.15))


static func _claw(ci: CanvasItem, r: Rect2) -> void:
	var cx := r.position.x
	var cy := r.get_center().y
	for side in [-1.0, 1.0]:
		var arm := PackedVector2Array([Vector2(cx - u * 0.2, cy), Vector2(cx + r.size.x * 0.6, cy + side * r.size.y * 0.5),
			Vector2(cx + r.size.x, cy + side * r.size.y * 0.1)])
		if not sil:
			ci.draw_polyline(arm, OUT, u * 0.5)
		ci.draw_polyline(arm, _col(Color("#c9a640")), u * 0.3)


static func _mast(ci: CanvasItem, r: Rect2) -> void:
	var a := r.position
	var b := r.position + Vector2(0, r.size.y)
	ci.draw_line(a, b, SIL if sil else OUT, maxf(1.5, u * 0.15))
	ci.draw_circle(b, u * 0.22, _col(glow))


static func _sail(ci: CanvasItem, r: Rect2) -> void:
	var pts := PackedVector2Array([r.position + Vector2(0, r.size.y * 0.3), Vector2(r.end.x, r.position.y), r.end - Vector2(0, r.size.y * 0.25),
		Vector2(r.position.x, r.end.y)])
	if sil:
		ci.draw_colored_polygon(pts, SIL)
		return
	ci.draw_colored_polygon(pts, Color(accent, 0.45) if style == "vessel" else Color("#2f4f7a"))
	ci.draw_polyline(_closed(pts), OUT, 1.2)
	for q in range(1, 5):
		var x := r.position.x + q * r.size.x / 5.0
		ci.draw_line(Vector2(x, r.position.y + r.size.y * (0.3 - q * 0.06)), Vector2(x, r.end.y - q * r.size.y * 0.05), Color("#7fb3e0"), 1.0)


static func _ring(ci: CanvasItem, c: Vector2, rx: float, ry: float, back: bool) -> void:
	var col := SIL if sil else Color(glow, 0.8)
	var a0 := PI if back else 0.0
	var pl := PackedVector2Array()
	for q in 25:
		var a := a0 + q * PI / 24.0
		pl.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	ci.draw_polyline(pl, col, maxf(2.0, u * 0.3))



static func _closed(p: PackedVector2Array) -> PackedVector2Array:
	var out := p.duplicate()
	out.append(p[0])
	return out


# One block [kind, x, y, w, h, (dir)] at archetype origin org in the current style (set_style first).
static func draw_block(ci: CanvasItem, org: Vector2, b: Array, r_override: Rect2 = Rect2()) -> void:
	var r := Rect2(org + Vector2(b[1], b[2]) * u, Vector2(b[3], b[4]) * u)
	if r_override.size != Vector2.ZERO:
		r = r_override
	var up: bool = b.size() > 5 and b[5] == "up"
	match str(b[0]):
		"hull":
			_body(ci, r)
		"bow":
			_bow(ci, r)
		"engine":
			_engine(ci, r)
		"tower":
			_tower(ci, r)
		"wing":
			_wing(ci, r, up)
		"dome", "pod":
			_dome(ci, r)
		"container":
			_container(ci, r)
		"spine", "strut":
			_link(ci, r)
		"cable":
			_cable(ci, r)
		"claw":
			_claw(ci, r)
		"mast":
			_mast(ci, r)
		"sail":
			_sail(ci, r)
		"turret":
			if not sil:
				ci.draw_set_transform(r.position, 0.0, Vector2.ONE * u / 18.0)
				ShipArt.draw_part(ci, Vector2.ZERO, "power", up, t)
				ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"ring_back":
			_ring(ci, org + Vector2(b[1], b[2]) * u, b[3] * u, b[4] * u, true)
		"ring_front":
			_ring(ci, org + Vector2(b[1], b[2]) * u, b[3] * u, b[4] * u, false)


# Bounding box of any block list in cells (room for engine flames on the left).
static func blocks_bbox(blocks: Array) -> Rect2:
	var r := Rect2()
	var first := true
	for b in blocks:
		var br := Rect2(b[1], b[2], b[3], b[4]).abs()
		if b[0] == "ring_back" or b[0] == "ring_front":
			br = Rect2(b[1] - b[3], b[2] - b[4], b[3] * 2.0, b[4] * 2.0)
		if b[0] == "turret":
			br = Rect2(b[1] - 0.8, b[2] - 1.4, 1.6, 2.8)
		r = br if first else r.merge(br)
		first = false
	return r.grow_individual(2.2, 1.6, 0.4, 0.3)  # flames left, pennant/beacon on top
