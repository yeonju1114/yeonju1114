# Role: Ship view art drawn in code: starfield, hull built from hull cells, frame cells, room interiors, decorations
# Usage: ShipArt.draw_hull(canvas_item, origin, layout, t); ShipArt.draw_room(canvas_item, rect, module_id, level, t)
# Author: YeonJu / Version : 1.0
class_name ShipArt
extends RefCounted

# Art direction v2.1 (docs/art_design.md section 6). Original shapes; colors come from the current
# Palette set through UiKit.c() so chapter palettes still recolor the ship.

const CELL := 64.0
const PLATE := 7.0      # hull plating thickness around built cells
const LINE := 1.6
const STAR_COUNT := 140


static func c(index: int) -> Color:
	return UiKit.art(index)


# ------------------------------------------------------------------ background

static func draw_starfield(ci: CanvasItem, rect: Rect2, t: float) -> void:
	ci.draw_rect(rect, c(Palette.VOID))
	var planet := c(Palette.ACC_LIVE).darkened(0.55)
	ci.draw_circle(rect.position + Vector2(rect.size.x * 0.12, rect.size.y * 0.92), 120.0, planet)
	ci.draw_circle(rect.position + Vector2(rect.size.x * 0.12 - 18, rect.size.y * 0.92 - 18), 96.0,
		planet.lightened(0.08))
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	for i in STAR_COUNT:
		var layer := 1 + i % 3
		var x0 := rng.randf() * rect.size.x
		var y := rng.randf() * rect.size.y
		var x := fposmod(x0 - t * 4.0 * layer, rect.size.x)
		var col := c(Palette.TEXT) if i % 7 != 0 else c(Palette.GLOW)
		col.a = 0.25 + 0.2 * layer + 0.15 * sin(t * 2.0 + i)
		ci.draw_rect(Rect2(rect.position + Vector2(x, y), Vector2.ONE * (0.8 + layer * 0.5)), col)


# ------------------------------------------------------------------ hull

# Hull silhouette from built cells: outline layer, plating, exterior highlights and rivets,
# then engines on the leftmost column, a nose on the rightmost column and a mast on the top row.
# look (optional): {paint: {hull, stripe, pattern, emblem}, parts: [{mount, effect}]} (design.md 3-7)
static func draw_hull(ci: CanvasItem, origin: Vector2, layout: ShipLayout, t: float, look: Dictionary = {}) -> void:
	var cells: Array = layout.hull_cells()
	if cells.is_empty():
		return
	var paint: Dictionary = look.get("paint", {})
	var st := str(look.get("style", "patch"))
	_set_hull_colors(int(paint.get("hull", 0)))
	if st != "patch" and int(paint.get("hull", 0)) <= 0:
		_hull_mid = ShipStyleArt.hull_color(st)
		_hull_light = _hull_mid.lightened(0.25)
		_hull_dark = _hull_mid.darkened(0.35)
	var has_cell := {}
	for cell in cells:
		has_cell[cell] = true
	var min_c := 999
	var max_c := -1
	var min_r := 999
	for cell in cells:
		min_c = mini(min_c, cell.x)
		max_c = maxi(max_c, cell.x)
		min_r = mini(min_r, cell.y)
	if st == "patch":
		_engines(ci, origin, cells, min_c, t)
		_nose(ci, origin, cells, max_c, paint)
	else:
		_style_ends(ci, origin, cells, min_c, max_c, st, look, t)
	for cell in cells:
		ci.draw_rect(_cell_rect(origin, cell).grow(PLATE + 2.0), c(Palette.OUTLINE))
	for cell in cells:
		ci.draw_rect(_cell_rect(origin, cell).grow(PLATE), _hull_mid)
	var stripe := Color(OutfitRules.STRIPE_COLORS[clampi(int(paint.get("stripe", 0)), 0, 5)])
	var pattern := int(paint.get("pattern", 0))
	for cell in cells:
		var r := _cell_rect(origin, cell).grow(PLATE)
		if not has_cell.has(cell + Vector2i(0, -1)):
			_plate_pattern(ci, Rect2(r.position, Vector2(r.size.x, PLATE)), pattern, stripe)
			ci.draw_line(r.position + Vector2(0, 2), Vector2(r.end.x, r.position.y + 2), _hull_light, 2.0)
			for k in 4:
				ci.draw_circle(r.position + Vector2(10 + k * 18, 4.5), 1.3, _hull_dark)
		if not has_cell.has(cell + Vector2i(0, 1)):
			_plate_pattern(ci, Rect2(Vector2(r.position.x, r.end.y - PLATE), Vector2(r.size.x, PLATE)), pattern, stripe)
			ci.draw_line(Vector2(r.position.x, r.end.y - 2), r.end - Vector2(0, 2), _hull_dark, 2.0)
			for k in 4:
				ci.draw_circle(Vector2(r.position.x + 10 + k * 18, r.end.y - 4.5), 1.3, _hull_dark)
	for cell in cells:
		draw_empty_deck(ci, _cell_rect(origin, cell))
	_mast(ci, origin, cells, min_r, t)


# Engines and bow in a race style (ship_design.md 1-4) for the cutaway view.
static func _style_ends(ci: CanvasItem, origin: Vector2, cells: Array, min_c: int, max_c: int, st: String, look: Dictionary,
		t: float) -> void:
	var top := 99999.0
	var bottom := -99999.0
	for cell in cells:
		var r := _cell_rect(origin, cell)
		if cell.x == min_c:
			ShipStyleArt.draw_engine(ci, Rect2(r.position.x - PLATE - 26.0, r.position.y + 10.0, 26.0, CELL - 20.0), st, CELL * 0.5,
				t, look)
		if cell.x == max_c:
			top = minf(top, r.position.y)
			bottom = maxf(bottom, r.end.y)
	var x := origin.x + (max_c + 1) * CELL + PLATE
	var h := bottom - top + PLATE * 2.0
	ShipStyleArt.draw_bow(ci, Rect2(x - 2.0, top - PLATE + h * 0.1, 18.0 + minf(h * 0.22, 60.0), h * 0.8), st, CELL * 0.4, look)


static func _cell_rect(origin: Vector2, cell: Vector2i) -> Rect2:
	return Rect2(origin + Vector2(cell.x, cell.y) * CELL, Vector2(CELL, CELL))


static func _engines(ci: CanvasItem, origin: Vector2, cells: Array, min_c: int, t: float) -> void:
	for cell in cells:
		if cell.x != min_c:
			continue
		var r := _cell_rect(origin, cell)
		var y := r.position.y + CELL * 0.5
		var x := r.position.x - PLATE
		var nozzle := PackedVector2Array([Vector2(x, y - 16), Vector2(x - 22, y - 22), Vector2(x - 22, y + 22),
			Vector2(x, y + 16)])
		var flame_len := 26.0 + 6.0 * sin(t * 13.0 + cell.y * 1.7) + 3.0 * sin(t * 31.0)
		var flame := PackedVector2Array([Vector2(x - 22, y - 15), Vector2(x - 22 - flame_len, y), Vector2(x - 22, y + 15)])
		ci.draw_colored_polygon(flame, Color(c(Palette.WARN), 0.85))
		var core := PackedVector2Array([Vector2(x - 22, y - 8), Vector2(x - 22 - flame_len * 0.6, y), Vector2(x - 22, y + 8)])
		ci.draw_colored_polygon(core, c(Palette.GLOW))
		ci.draw_colored_polygon(nozzle, c(Palette.HULL_DARK))
		ci.draw_polyline(_closed(nozzle), c(Palette.OUTLINE), LINE * 1.5, true)
		ci.draw_line(Vector2(x - 8, y - 18), Vector2(x - 8, y + 18), c(Palette.HULL_LIGHT), 2.0)


static func _nose(ci: CanvasItem, origin: Vector2, cells: Array, max_c: int, paint: Dictionary = {}) -> void:
	var top := 99999.0
	var bottom := -99999.0
	for cell in cells:
		if cell.x == max_c:
			var r := _cell_rect(origin, cell)
			top = minf(top, r.position.y)
			bottom = maxf(bottom, r.end.y)
	var x := origin.x + (max_c + 1) * CELL + PLATE
	var mid := (top + bottom) * 0.5
	var reach := 30.0 + (bottom - top) * 0.18
	var pts := PackedVector2Array([Vector2(x, top - PLATE), Vector2(x + reach * 0.6, top + (mid - top) * 0.25),
		Vector2(x + reach, mid), Vector2(x + reach * 0.6, bottom - (bottom - mid) * 0.25), Vector2(x, bottom + PLATE)])
	ci.draw_colored_polygon(pts, _hull_mid)
	ci.draw_polyline(_closed(pts), c(Palette.OUTLINE), LINE * 1.5, true)
	var stripe := Color(OutfitRules.STRIPE_COLORS[clampi(int(paint.get("stripe", 0)), 0, 5)])
	if int(paint.get("pattern", 0)) > 0:
		ci.draw_line(Vector2(x + 2, mid + 10), Vector2(x + reach * 0.75, mid + 6), stripe, 3.0)
	var emblem := int(paint.get("emblem", 0))
	if emblem > 0 and bottom - top >= 100.0:
		draw_emblem(ci, Vector2(x + reach * 0.32, mid + (bottom - mid) * 0.55), 9.0, emblem, stripe)
	var glass := PackedVector2Array([Vector2(x + 4, mid - 12), Vector2(x + reach * 0.55, mid - 6),
		Vector2(x + reach * 0.55, mid + 2), Vector2(x + 4, mid + 4)])
	ci.draw_colored_polygon(glass, c(Palette.ACC_CMD).lightened(0.2))
	ci.draw_line(Vector2(x + 8, mid - 9), Vector2(x + reach * 0.4, mid - 5), Color(1, 1, 1, 0.55), 2.0)
	ci.draw_polyline(_closed(glass), c(Palette.OUTLINE), LINE, true)


static func _mast(ci: CanvasItem, origin: Vector2, cells: Array, min_r: int, t: float) -> void:
	var top_cells: Array = []
	for cell in cells:
		if cell.y == min_r:
			top_cells.append(cell)
	if top_cells.is_empty():
		return
	var r := _cell_rect(origin, top_cells[0])
	var base := Vector2(r.position.x + 20, r.position.y - PLATE - 1)
	ci.draw_line(base, base + Vector2(0, -22), c(Palette.OUTLINE), 3.0)
	ci.draw_line(base, base + Vector2(0, -22), c(Palette.HULL_LIGHT), 1.4)
	var blink := c(Palette.WARN) if int(t * 1.5) % 2 == 0 else c(Palette.WARN).darkened(0.6)
	ci.draw_circle(base + Vector2(0, -24), 3.0, blink)
	if top_cells.size() >= 2:
		var d := _cell_rect(origin, top_cells[top_cells.size() - 1])
		var dish_c := Vector2(d.position.x + 40, d.position.y - PLATE - 8)
		var dish := PackedVector2Array([dish_c + Vector2(-12, -6), dish_c + Vector2(12, -6), dish_c + Vector2(6, 4),
			dish_c + Vector2(-6, 4)])
		ci.draw_colored_polygon(dish, c(Palette.HULL_LIGHT))
		ci.draw_polyline(_closed(dish), c(Palette.OUTLINE), LINE, true)
		ci.draw_line(dish_c + Vector2(0, 4), dish_c + Vector2(0, 9), c(Palette.OUTLINE), 2.0)


# ------------------------------------------------------------------ paint and exterior parts (design.md 3-7)

# draw_hull look from a ShipOutfit and ship_part.json defs.
static func outfit_look(outfit: ShipOutfit, part_defs: Dictionary) -> Dictionary:
	var parts: Array = []
	for i in outfit.parts.size():
		var def: Dictionary = part_defs.get(OutfitRules.part_base(outfit.parts[i]), {})
		var spot := int(outfit.part_spots[i]) if i < outfit.part_spots.size() else -1
		parts.append({"mount": str(def.get("mount", "")), "effect": str(def.get("effect", "")), "spot": spot,
			"tier": OutfitRules.part_tier(outfit.parts[i])})
	return {"paint": outfit.paint, "parts": parts, "style": outfit.style, "name": outfit.ship_name,
		"spots": outfit.part_spots.duplicate()}


static var _hull_mid := Color.WHITE
static var _hull_light := Color.WHITE
static var _hull_dark := Color.WHITE


static func _set_hull_colors(index: int) -> void:
	if index <= 0 or index >= OutfitRules.HULL_COLORS.size():
		_hull_mid = c(Palette.HULL_MID)
		_hull_light = c(Palette.HULL_LIGHT)
		_hull_dark = c(Palette.HULL_DARK)
		return
	_hull_mid = Color(OutfitRules.HULL_COLORS[index])
	_hull_light = _hull_mid.lightened(0.28)
	_hull_dark = _hull_mid.darkened(0.4)


static func _plate_pattern(ci: CanvasItem, band: Rect2, pattern: int, stripe: Color) -> void:
	match pattern:
		1:
			ci.draw_rect(Rect2(band.position + Vector2(0, band.size.y * 0.35), Vector2(band.size.x, 2.4)), stripe)
		2:
			ci.draw_rect(Rect2(band.position + Vector2(0, 1.5), Vector2(band.size.x, 1.6)), stripe)
			ci.draw_rect(Rect2(band.position + Vector2(0, band.size.y - 3.0), Vector2(band.size.x, 1.6)), stripe)
		3:
			ci.draw_rect(band, Color("#1d1a1c"))
			var k := 0.0
			while k < band.size.x:
				ci.draw_colored_polygon(PackedVector2Array([band.position + Vector2(k, band.size.y),
					band.position + Vector2(k + 5, 0), band.position + Vector2(k + 10, 0),
					band.position + Vector2(k + 5, band.size.y)]), stripe)
				k += 12.0


# Emblem shapes (index into OutfitRules.EMBLEMS), drawn around center with radius r.
static func draw_emblem(ci: CanvasItem, center: Vector2, r: float, index: int, col: Color) -> void:
	ci.draw_circle(center, r + 2.5, c(Palette.OUTLINE))
	ci.draw_circle(center, r + 1.0, col.darkened(0.55))
	match index:
		1:
			var pts := PackedVector2Array()
			for k in 10:
				var a := -PI * 0.5 + k * PI / 5.0
				pts.append(center + Vector2(cos(a), sin(a)) * (r * (0.95 if k % 2 == 0 else 0.42)))
			ci.draw_colored_polygon(pts, col)
		2:
			ci.draw_circle(center + Vector2(0, -r * 0.15), r * 0.62, col)
			ci.draw_rect(Rect2(center + Vector2(-r * 0.35, r * 0.2), Vector2(r * 0.7, r * 0.45)), col)
			ci.draw_circle(center + Vector2(-r * 0.25, -r * 0.2), r * 0.17, c(Palette.OUTLINE))
			ci.draw_circle(center + Vector2(r * 0.25, -r * 0.2), r * 0.17, c(Palette.OUTLINE))
		3:
			ci.draw_circle(center, r * 0.7, col)
			ci.draw_circle(center, r * 0.45, col.darkened(0.3))
			ci.draw_line(center + Vector2(0, -r * 0.35), center + Vector2(0, r * 0.35), col, 1.6)
		4:
			for side in [-1.0, 1.0]:
				ci.draw_colored_polygon(PackedVector2Array([center, center + Vector2(side * r * 0.95, -r * 0.55),
					center + Vector2(side * r * 0.8, -r * 0.1), center + Vector2(side * r * 0.6, r * 0.3)]), col)
			ci.draw_circle(center, r * 0.22, col.lightened(0.3))
		5:
			ci.draw_circle(center, r * 0.48, col)
			ci.draw_arc(center, r * 0.85, -0.35, PI - 0.35, 20, col, 1.4)
		6:
			for side in [-1.0, 1.0]:
				ci.draw_line(center + Vector2(-side * r * 0.7, r * 0.7), center + Vector2(side * r * 0.6, -r * 0.6), col, 2.2)
				ci.draw_line(center + Vector2(-side * r * 0.55, r * 0.25), center + Vector2(-side * r * 0.2, r * 0.6), col, 1.6)


const PART_SCALE := 1.6   # parts are drawn larger than the hull detail so they read at fit zoom


# Exterior part anchors in hull-local units: [{at, effect, up, rear}]. Top / bottom parts spread evenly
# along that edge; rear boosters strap on above and below the stern.
static func part_anchors(origin: Vector2, layout: ShipLayout, look: Dictionary) -> Array:
	var cells: Array = layout.hull_cells()
	var out: Array = []
	if cells.is_empty():
		return out
	var has_cell := {}
	var min_c := 999
	for cell in cells:
		has_cell[cell] = true
		min_c = mini(min_c, cell.x)
	var parts: Array = look.get("parts", [])
	for mount in ["top", "bottom"]:
		var mine: Array = []
		for p in parts:
			if str(p.get("mount", "")) == mount:
				mine.append(p)
		if mine.is_empty():
			continue
		var edge: Array = []
		for cell in cells:
			var other: Vector2i = cell + (Vector2i(0, -1) if mount == "top" else Vector2i(0, 1))
			if not has_cell.has(other):
				edge.append(cell)
		edge.sort_custom(func(a, b): return a.x < b.x or (a.x == b.x and a.y < b.y))
		for k in mine.size():
			var cell: Vector2i = edge[mini(int((k + 0.5) * edge.size() / mine.size()), edge.size() - 1)]
			var sp := int(mine[k].get("spot", -1))
			if sp >= 0 and sp < edge.size():
				cell = edge[sp]
			var r := _cell_rect(origin, cell)
			out.append({"at": Vector2(r.get_center().x, r.position.y - PLATE if mount == "top" else r.end.y + PLATE),
				"effect": str(mine[k].get("effect", "")), "up": mount == "top", "rear": false, "tier": int(mine[k].get("tier", 1))})
	var top := 99999.0
	var bottom := -99999.0
	for cell in cells:
		if cell.x == min_c:
			var r := _cell_rect(origin, cell)
			top = minf(top, r.position.y)
			bottom = maxf(bottom, r.end.y)
	var n := 0
	for p in parts:
		if str(p.get("mount", "")) == "rear":
			var above := n % 2 == 0
			var y := (top - PLATE - 10.0 - (n / 2) * 30.0) if above else (bottom + PLATE + 10.0 + (n / 2) * 30.0)
			out.append({"at": Vector2(origin.x + min_c * CELL + 44.0, y), "effect": "interval", "up": above, "rear": true,
				"tier": int(p.get("tier", 1))})
			n += 1
	return out


# Draws the exterior parts over a hull drawn at screen_origin with zoom (resets the transform afterwards).
static func draw_parts(ci: CanvasItem, screen_origin: Vector2, zoom: float, layout: ShipLayout, look: Dictionary,
		t: float) -> void:
	var k := 0
	for a in part_anchors(Vector2.ZERO, layout, look):
		ci.draw_set_transform(screen_origin + a["at"] * zoom, 0.0, Vector2.ONE * zoom * PART_SCALE)
		draw_part(ci, Vector2.ZERO, a["effect"], a["up"], t + k, int(a.get("tier", 1)))
		k += 1
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# One exterior part at its tier (parts_props_design.md 1-3): 2 = doubled, 3 = light accents, 4 = stardust glow.
static func draw_part(ci: CanvasItem, base: Vector2, effect: String, up: bool, t: float, tier: int = 1) -> void:
	var d := -1.0 if up else 1.0
	var glow := Color("#7fe6ff")
	if tier >= 4:
		var gc := base + (Vector2(-40, 0) if effect == "interval" else Vector2(0, d * 12))
		ci.draw_circle(gc, 28.0, Color(1.0, 0.8, 0.3, 0.2 + 0.05 * sin(t * 2.0)))
	if tier >= 2:
		match effect:
			"power":  # second barrel behind
				var a2 := -0.1 + 0.35 * sin(t * 0.7 + 0.6)
				var tip2 := base + Vector2(6, d * 6) + Vector2(cos(a2), d * absf(sin(a2)) + d * 0.3).normalized() * 20.0
				ci.draw_line(base + Vector2(6, d * 6), tip2, c(Palette.OUTLINE), 5.0)
				ci.draw_line(base + Vector2(6, d * 6), tip2, c(Palette.HULL_MID), 3.0)
			"production":  # second panel wing
				var pc2 := base + Vector2(0, d * 22)
				_poly(ci, PackedVector2Array([pc2 + Vector2(-18, -3), pc2 + Vector2(18, -5), pc2 + Vector2(18, 1), pc2 + Vector2(-18, 3)]),
					Color("#2f4f7a"))
				ci.draw_line(base + Vector2(0, d * 14), pc2, c(Palette.OUTLINE), 2.0)
			"cargo":  # second pod
				_box(ci, Rect2(base + Vector2(-16, d * 22 if d > 0 else -38), Vector2(32, 14)), Color("#8a6632"))
			"guard":  # second plate row
				for k in 2:
					_poly(ci, PackedVector2Array([base + Vector2(-18 + k * 17, d * 9), base + Vector2(-2 + k * 17, d * 9),
						base + Vector2(-4 + k * 17, d * 15), base + Vector2(-16 + k * 17, d * 15)]), c(Palette.HULL_DARK))
			"salvage":  # second claw arm
				var e2 := base + Vector2(10, d * 10)
				ci.draw_polyline(PackedVector2Array([base, e2, e2 + Vector2(10, d * 6)]), c(Palette.OUTLINE), 4.0)
			"interval":
				ci.draw_colored_polygon(PackedVector2Array([base + Vector2(-34, -11), base + Vector2(-80 - 8 * sin(t * 9.0), 0),
					base + Vector2(-34, 11)]), Color("#ffb060", 0.45))
	_draw_part_body(ci, base, effect, up, t)
	if tier >= 3:  # light accents: beam tip, glowing seams
		var acc := Color("#ffd870") if tier >= 4 else glow
		match effect:
			"power":
				ci.draw_circle(base + Vector2(0, d * 8), 3.0, acc)
				if tier >= 4:
					ci.draw_arc(base + Vector2(0, d * 8), 12.0, 0, TAU, 20, acc, 1.5)
			"interval":
				ci.draw_rect(Rect2(base + Vector2(-30, -2), Vector2(22, 4)), acc)
			_:
				ci.draw_line(base + Vector2(-16, d * 3), base + Vector2(16, d * 3), acc, 1.6)
	ci.draw_rect(Rect2(base + Vector2(-3, d * 1 - 1.5), Vector2(6, 3)), Color(OutfitRules.TIER_COLORS[clampi(tier, 1, 4) - 1]))


static func _draw_part_body(ci: CanvasItem, base: Vector2, effect: String, up: bool, t: float) -> void:
	var d := -1.0 if up else 1.0
	var metal := c(Palette.HULL_LIGHT)
	match effect:
		"power":  # turret: base ring, dome, barrel that sweeps slowly
			_poly(ci, PackedVector2Array([base + Vector2(-14, 0), base + Vector2(14, 0), base + Vector2(10, d * 6),
				base + Vector2(-10, d * 6)]), c(Palette.HULL_DARK))
			ci.draw_circle(base + Vector2(0, d * 8), 9.0, c(Palette.OUTLINE))
			ci.draw_circle(base + Vector2(0, d * 8), 7.5, metal)
			var a := -0.4 + 0.35 * sin(t * 0.7)
			var tip := base + Vector2(0, d * 8) + Vector2(cos(a), d * absf(sin(a)) + d * 0.3).normalized() * 22.0
			ci.draw_line(base + Vector2(0, d * 8), tip, c(Palette.OUTLINE), 5.0)
			ci.draw_line(base + Vector2(0, d * 8), tip, c(Palette.HULL_MID), 3.0)
			ci.draw_circle(base + Vector2(-2, d * 10), 1.6, c(Palette.WARN))
		"production":  # solar panel on a pole
			ci.draw_line(base, base + Vector2(0, d * 10), c(Palette.OUTLINE), 3.0)
			var pc := base + Vector2(0, d * 14)
			var panel := PackedVector2Array([pc + Vector2(-22, -4), pc + Vector2(22, -7), pc + Vector2(22, 1), pc + Vector2(-22, 4)])
			_poly(ci, panel, Color("#2f4f7a"))
			for k in range(1, 4):
				var x := -22.0 + k * 11.0
				ci.draw_line(pc + Vector2(x, -4 - k * 0.7), pc + Vector2(x, 4 - k * 0.7), Color("#7fb3e0"), 1.0)
			var glint := Color(1, 1, 1, 0.25 + 0.2 * sin(t * 1.5))
			ci.draw_line(pc + Vector2(-18, -2), pc + Vector2(-6, -3.5), glint, 2.0)
		"cargo":  # cargo pod hanging on clamps
			ci.draw_line(base + Vector2(-8, 0), base + Vector2(-8, d * 6), c(Palette.OUTLINE), 2.5)
			ci.draw_line(base + Vector2(8, 0), base + Vector2(8, d * 6), c(Palette.OUTLINE), 2.5)
			var pod := Rect2(base + Vector2(-22, d * 6 if d > 0 else -22), Vector2(44, 16))
			_box(ci, pod, Color("#a0763c"))
			for k in range(1, 4):
				ci.draw_line(pod.position + Vector2(k * 11, 2), pod.position + Vector2(k * 11, 14), Color("#6e4e26"), 1.4)
			ci.draw_rect(Rect2(pod.position + Vector2(3, 6), Vector2(6, 4)), c(Palette.WARN))
		"guard":  # thick armor plates
			for k in 3:
				var plate := PackedVector2Array([base + Vector2(-26 + k * 17, 0), base + Vector2(-10 + k * 17, 0),
					base + Vector2(-12 + k * 17, d * 9), base + Vector2(-24 + k * 17, d * 9)])
				_poly(ci, plate, c(Palette.HULL_DARK).lightened(0.1))
				ci.draw_circle(base + Vector2(-18 + k * 17, d * 4.5), 1.2, metal)
		"salvage":  # collector arm with a claw
			var elbow := base + Vector2(-14, d * 12)
			var hand := elbow + Vector2(18 + 4 * sin(t * 1.2), d * 8)
			ci.draw_polyline(PackedVector2Array([base, elbow, hand]), c(Palette.OUTLINE), 5.0)
			ci.draw_polyline(PackedVector2Array([base, elbow, hand]), Color("#c9a640"), 3.0)
			ci.draw_line(hand, hand + Vector2(-5, d * 7), c(Palette.OUTLINE), 2.5)
			ci.draw_line(hand, hand + Vector2(5, d * 7), c(Palette.OUTLINE), 2.5)
			ci.draw_circle(elbow, 2.5, metal)
		"interval":  # engine booster shown in a catalog
			_booster(ci, base, t)


static func _booster(ci: CanvasItem, at: Vector2, t: float) -> void:
	var body := Rect2(at + Vector2(-34, -9), Vector2(30, 18))
	var flame_len := 30.0 + 8.0 * sin(t * 11.0)
	ci.draw_colored_polygon(PackedVector2Array([at + Vector2(-34, -7), at + Vector2(-34 - flame_len, 0),
		at + Vector2(-34, 7)]), Color("#7fd4ff", 0.85))
	ci.draw_colored_polygon(PackedVector2Array([at + Vector2(-34, -3), at + Vector2(-34 - flame_len * 0.6, 0),
		at + Vector2(-34, 3)]), Color.WHITE)
	_box(ci, body, c(Palette.HULL_DARK))
	ci.draw_rect(Rect2(body.position + Vector2(4, 3), Vector2(22, 3)), c(Palette.HULL_LIGHT))
	ci.draw_line(at + Vector2(-4, 0), at + Vector2(4, 0), c(Palette.OUTLINE), 3.0)


# Built hull cell without a room: dark deck with wall panels and a floor strip.
static func draw_empty_deck(ci: CanvasItem, r: Rect2) -> void:
	ci.draw_rect(r, c(Palette.BG_MID))
	for k in range(1, 4):
		var x := r.position.x + r.size.x * k / 4.0
		ci.draw_line(Vector2(x, r.position.y + 4), Vector2(x, r.end.y - 10), Color(c(Palette.HULL_DARK), 0.7), 1.0)
	ci.draw_rect(Rect2(r.position.x, r.end.y - 8, r.size.x, 8), c(Palette.HULL_DARK))
	ci.draw_rect(r, c(Palette.OUTLINE), false, 1.0)


# Empty frame cell (no hull yet). buildable = touches the hull; pulse makes it noticeable.
static func draw_frame_cell(ci: CanvasItem, r: Rect2, buildable: bool, t: float) -> void:
	var col := c(Palette.HULL_LIGHT)
	col.a = 0.55 if buildable else 0.22
	var inner := r.grow(-4)
	var dash := 6.0
	for edge in [[inner.position, Vector2(inner.end.x, inner.position.y)], [Vector2(inner.end.x, inner.position.y), inner.end],
			[inner.end, Vector2(inner.position.x, inner.end.y)], [Vector2(inner.position.x, inner.end.y), inner.position]]:
		var a: Vector2 = edge[0]
		var b: Vector2 = edge[1]
		var n := int(a.distance_to(b) / (dash * 2))
		for k in n:
			var p0 := a.lerp(b, (k * 2.0 * dash) / a.distance_to(b))
			var p1 := a.lerp(b, ((k * 2.0 + 1.0) * dash) / a.distance_to(b))
			ci.draw_line(p0, p1, col, 1.5)
	ci.draw_line(inner.position, inner.end, Color(col, col.a * 0.4), 1.0)
	ci.draw_line(Vector2(inner.end.x, inner.position.y), Vector2(inner.position.x, inner.end.y), Color(col, col.a * 0.4), 1.0)
	if buildable:
		var g := c(Palette.SELECT)
		g.a = 0.7 + 0.25 * sin(t * 3.0)
		var m := r.get_center()
		ci.draw_line(m + Vector2(-8, 0), m + Vector2(8, 0), g, 3.0)
		ci.draw_line(m + Vector2(0, -8), m + Vector2(0, 8), g, 3.0)


# ------------------------------------------------------------------ rooms

# Interior of one room. rect is the room tile in local coordinates. Level adds ceiling lights (up to 4)
# and from level 3 a second machine detail, so upgrades are visible.
# Bridge: captain's seat, Mochi's console with a pulsing face, a big bow window and a framed photo (ship_design.md 3-2, 6-2).
static func _bridge(ci: CanvasItem, r: Rect2, floor_y: float, t: float) -> void:
	var win := Rect2(r.end.x - r.size.x * 0.45, r.position.y + 16, r.size.x * 0.4, r.size.y * 0.42)
	ci.draw_rect(win, Color("#0b1020"))
	for k in 5:
		ci.draw_circle(win.position + Vector2(fmod(k * 37.0 + t * 6.0, win.size.x), 8 + (k * 13) % int(win.size.y - 10)), 1.0,
			Color(1, 1, 1, 0.8))
	ci.draw_rect(win, c(Palette.OUTLINE), false, 2.0)
	var desk := Rect2(r.position.x + r.size.x * 0.12, floor_y - 30, r.size.x * 0.34, 30)
	ci.draw_rect(desk, c(Palette.HULL_MID))
	ci.draw_rect(desk, c(Palette.OUTLINE), false, 1.0)
	var face := desk.position + Vector2(desk.size.x * 0.5, -14)
	ci.draw_circle(face, 11, Color("#1d2a3a"))
	var glow := 0.6 + 0.4 * sin(t * 2.0)
	ci.draw_circle(face + Vector2(-4, -1), 2.0, Color(0.5, 0.9, 1.0, glow))
	ci.draw_circle(face + Vector2(4, -1), 2.0, Color(0.5, 0.9, 1.0, glow))
	ci.draw_arc(face + Vector2(0, 3), 4, 0.3, PI - 0.3, 6, Color(0.5, 0.9, 1.0, glow), 1.0)
	var seat := Vector2(r.position.x + r.size.x * 0.62, floor_y)
	ci.draw_rect(Rect2(seat + Vector2(-8, -26), Vector2(16, 22)), Color("#7a3a2a"))
	ci.draw_rect(Rect2(seat + Vector2(-10, -6), Vector2(20, 6)), c(Palette.HULL_LIGHT))
	var photo := Rect2(r.position.x + 10, r.position.y + 18, 14, 12)
	ci.draw_rect(photo, Color("#d9b26a"))
	ci.draw_rect(photo.grow(-2), Color("#4a6a8a"))


# Engine room: reactor drum that glows brighter with level, pipes to the stern.
static func _engine_room(ci: CanvasItem, r: Rect2, floor_y: float, level: int, t: float) -> void:
	var cx := r.get_center().x
	var drum := Rect2(cx - 14, r.position.y + 20, 28, floor_y - r.position.y - 24)
	ci.draw_rect(drum, c(Palette.HULL_MID))
	var hot := Color(1.0, 0.55 + 0.08 * level, 0.2, 0.5 + 0.25 * sin(t * 4.0))
	for k in level:
		ci.draw_rect(Rect2(drum.position.x + 4, drum.end.y - 10 - k * 12, drum.size.x - 8, 6), hot)
	ci.draw_rect(drum, c(Palette.OUTLINE), false, 1.5)
	ci.draw_line(Vector2(r.position.x, r.position.y + 30), Vector2(drum.position.x, r.position.y + 30), c(Palette.HULL_LIGHT), 3.0)
	ci.draw_line(Vector2(r.position.x, floor_y - 12), Vector2(drum.position.x, floor_y - 12), c(Palette.HULL_LIGHT), 3.0)


static func draw_room(ci: CanvasItem, r: Rect2, module_id: String, category: String, level: int, t: float) -> void:
	var wall := c(Palette.HULL_DARK)
	ci.draw_rect(r, wall)
	for k in range(1, int(r.size.x / 32.0)):
		var x := r.position.x + k * 32.0
		ci.draw_line(Vector2(x, r.position.y + 8), Vector2(x, r.end.y - 10), wall.darkened(0.25), 1.0)
	var band := c(UiKit.CATEGORY_INDEX.get(category, Palette.ACC_CMD))
	ci.draw_rect(Rect2(r.position + Vector2(2, 2), Vector2(r.size.x - 4, 6)), band)
	var lights := clampi(level, 1, 4)
	for k in lights:
		var lx := r.position.x + (k + 1) * r.size.x / (lights + 1)
		ci.draw_circle(Vector2(lx, r.position.y + 10), 2.5, c(Palette.GLOW))
		var glow := c(Palette.GLOW)
		glow.a = 0.08
		ci.draw_colored_polygon(PackedVector2Array([Vector2(lx - 3, r.position.y + 11), Vector2(lx + 3, r.position.y + 11),
			Vector2(lx + 14, r.end.y - 10), Vector2(lx - 14, r.end.y - 10)]), glow)
	var floor_y := r.end.y - 10
	match module_id:
		"module_scrap_yard":
			_scrap_yard(ci, r, floor_y, level, t)
		"module_mining_bay":
			_mining_bay(ci, r, floor_y, level, t)
		"module_refinery":
			_refinery(ci, r, floor_y, level, t)
		"module_trade_hub":
			_trade_hub(ci, r, floor_y, level, t)
		"module_crew_quarters":
			_quarters(ci, r, floor_y, level)
		"module_garden":
			_garden(ci, r, floor_y, level, t)
		"module_cargo_hold":
			_cargo_hold(ci, r, floor_y, level)
		"module_workshop":
			_workshop(ci, r, floor_y, level, t)
		"module_med_bay":
			_med_bay(ci, r, floor_y, t)
		"module_gun_deck":
			_gun_deck(ci, r, floor_y, level, t)
		"module_bridge", "module_bridge_large":
			_bridge(ci, r, floor_y, t)
		"module_engine_room":
			_engine_room(ci, r, floor_y, level, t)
		_:
			_console(ci, Vector2(r.end.x - 26, floor_y), t)
	ci.draw_rect(Rect2(r.position.x + 2, floor_y, r.size.x - 4, 8), c(Palette.HULL_MID))
	ci.draw_line(Vector2(r.position.x + 2, floor_y), Vector2(r.end.x - 2, floor_y), c(Palette.HULL_LIGHT), 1.5)


static func _box(ci: CanvasItem, rect: Rect2, fill: Color) -> void:
	ci.draw_rect(rect, fill)
	ci.draw_rect(rect, c(Palette.OUTLINE), false, LINE)


static func _poly(ci: CanvasItem, pts: PackedVector2Array, fill: Color) -> void:
	ci.draw_colored_polygon(pts, fill)
	ci.draw_polyline(_closed(pts), c(Palette.OUTLINE), LINE, true)


static func _scrap_yard(ci: CanvasItem, r: Rect2, fy: float, level: int, t: float) -> void:
	var x := r.position.x
	_poly(ci, PackedVector2Array([Vector2(x + 6, fy), Vector2(x + 12, fy - 18), Vector2(x + 22, fy - 24),
		Vector2(x + 32, fy - 15), Vector2(x + 40, fy)]), c(Palette.HULL_LIGHT).darkened(0.1))
	_box(ci, Rect2(x + 14, fy - 14, 8, 6), c(Palette.ACC_PROD).darkened(0.2))
	ci.draw_line(Vector2(x + 24, fy - 20), Vector2(x + 30, fy - 8), c(Palette.HULL_DARK), 2.0)
	var belt := Rect2(x + 44, fy - 8, r.size.x - 58, 8)
	_box(ci, belt, c(Palette.HULL_MID).darkened(0.2))
	for k in 4:
		var bx := belt.position.x + fposmod(t * 14.0 + k * belt.size.x / 4.0, belt.size.x - 6)
		_box(ci, Rect2(bx, fy - 13, 6, 5), c(Palette.HULL_LIGHT))
	var hook_x := x + r.size.x * 0.62 + sin(t * 0.8) * 10.0
	ci.draw_line(Vector2(hook_x, r.position.y + 8), Vector2(hook_x, r.position.y + 24), c(Palette.OUTLINE), 1.5)
	_poly(ci, PackedVector2Array([Vector2(hook_x - 5, r.position.y + 24), Vector2(hook_x + 5, r.position.y + 24),
		Vector2(hook_x + 3, r.position.y + 30), Vector2(hook_x - 3, r.position.y + 30)]), c(Palette.ACC_PROD))
	if level >= 3:
		_box(ci, Rect2(r.end.x - 16, fy - 22, 10, 22), c(Palette.HULL_MID))
		ci.draw_circle(Vector2(r.end.x - 11, fy - 16), 2.0, c(Palette.OK))


static func _mining_bay(ci: CanvasItem, r: Rect2, fy: float, level: int, t: float) -> void:
	var x := r.end.x - 40
	_box(ci, Rect2(x, r.position.y + 12, 28, 18), c(Palette.HULL_MID))
	ci.draw_circle(Vector2(x + 7, r.position.y + 18), 2.2, c(Palette.WARN))
	var tip := Vector2(x + 14, fy - 2)
	var drill := PackedVector2Array([Vector2(x + 6, r.position.y + 30), Vector2(x + 22, r.position.y + 30), tip])
	_poly(ci, drill, c(Palette.HULL_LIGHT))
	var spin := fposmod(t * 30.0, 8.0)
	for k in 3:
		var yy := r.position.y + 32 + k * 6 + spin * 0.5
		if yy < fy - 6:
			ci.draw_line(Vector2(x + 8 + (yy - r.position.y - 30) * 0.4, yy), Vector2(x + 20 - (yy - r.position.y - 30) * 0.4, yy - 3),
				c(Palette.HULL_DARK), 1.5)
	var cart := Rect2(r.position.x + 10, fy - 12, 30, 10)
	_box(ci, cart, c(Palette.ACC_CMD).darkened(0.3))
	for k in 3:
		_poly(ci, PackedVector2Array([Vector2(cart.position.x + 3 + k * 9, cart.position.y),
			Vector2(cart.position.x + 7 + k * 9, cart.position.y - 7), Vector2(cart.position.x + 12 + k * 9, cart.position.y)]),
			c(Palette.ACC_CMD).lightened(0.25))
	if level >= 3:
		_console(ci, Vector2(r.position.x + 56, fy), t)


static func _refinery(ci: CanvasItem, r: Rect2, fy: float, level: int, t: float) -> void:
	for k in 2:
		var tx := r.position.x + 10 + k * 34
		var tank := Rect2(tx, fy - 38, 26, 38)
		_box(ci, tank, c(Palette.HULL_MID))
		var lvl := 0.45 + 0.2 * sin(t * 0.9 + k)
		ci.draw_rect(Rect2(tx + 4, fy - 4 - 28 * lvl, 18, 28 * lvl), c(Palette.ACC_PROD).lightened(0.15))
		ci.draw_rect(Rect2(tx + 4, fy - 32, 18, 28), c(Palette.OUTLINE), false, 1.0)
	ci.draw_line(Vector2(r.position.x + 36, fy - 30), Vector2(r.position.x + 44, fy - 30), c(Palette.HULL_LIGHT), 3.0)
	ci.draw_line(Vector2(r.position.x + 70, fy - 20), Vector2(r.end.x - 8, fy - 20), c(Palette.HULL_LIGHT), 3.0)
	if level >= 3:
		_console(ci, Vector2(r.end.x - 24, fy), t)


static func _trade_hub(ci: CanvasItem, r: Rect2, fy: float, level: int, t: float) -> void:
	var screen := Rect2(r.position.x + 12, r.position.y + 16, r.size.x * 0.5, 34)
	_box(ci, screen, c(Palette.BG_DEEP))
	var pts := PackedVector2Array()
	for k in 6:
		pts.append(screen.position + Vector2(6 + k * (screen.size.x - 12) / 5.0, 26 - 14 * absf(sin(k * 1.3 + t * 0.6))))
	ci.draw_polyline(pts, c(Palette.OK), 2.0, true)
	_box(ci, Rect2(r.position.x + 8, fy - 22, r.size.x * 0.55, 22), c(Palette.HULL_MID))
	ci.draw_line(Vector2(r.position.x + 8, fy - 22), Vector2(r.position.x + 8 + r.size.x * 0.55, fy - 22), c(Palette.GLOW), 2.0)
	for k in 3:
		_box(ci, Rect2(r.end.x - 34, fy - 14 - k * 14, 24, 13), c(Palette.ACC_LIVE).darkened(0.2 + k * 0.1))
	if level >= 3:
		ci.draw_circle(Vector2(r.end.x - 22, r.position.y + 26), 8.0, c(Palette.GLOW).darkened(0.2))


static func _quarters(ci: CanvasItem, r: Rect2, fy: float, level: int) -> void:
	var x := r.position.x + 6
	_box(ci, Rect2(x, fy - 12, 30, 6), c(Palette.HULL_MID))
	_box(ci, Rect2(x + 2, fy - 16, 10, 4), c(Palette.TEXT_DIM))
	_box(ci, Rect2(x + 12, fy - 15, 18, 4), c(Palette.ACC_LIVE))
	_box(ci, Rect2(x, fy - 34, 30, 6), c(Palette.HULL_MID))
	_box(ci, Rect2(x + 12, fy - 37, 18, 4), c(Palette.ACC_CMD))
	ci.draw_line(Vector2(x, fy - 34), Vector2(x, fy), c(Palette.OUTLINE), 2.0)
	_box(ci, Rect2(r.end.x - 20, r.position.y + 14, 14, 18), c(Palette.ACC_PROD).darkened(0.3))
	ci.draw_circle(Vector2(r.end.x - 13, r.position.y + 22), 3.0, c(Palette.GLOW))
	if level >= 2:
		ci.draw_circle(Vector2(r.end.x - 12, fy - 16), 4.0, c(Palette.GLOW))


static func _garden(ci: CanvasItem, r: Rect2, fy: float, level: int, t: float) -> void:
	for k in 3:
		var bed := Rect2(r.position.x + 8 + k * (r.size.x - 16) / 3.0, fy - 10, (r.size.x - 16) / 3.0 - 6, 10)
		_box(ci, bed, c(Palette.HULL_DARK).lightened(0.15))
		for p in 3:
			var px := bed.position.x + 6 + p * (bed.size.x - 12) / 2.0
			var h := 14.0 + 6.0 * sin(k + p * 2.0) + 2.0 * sin(t * 1.5 + p)
			ci.draw_line(Vector2(px, bed.position.y), Vector2(px, bed.position.y - h), c(Palette.ACC_LIVE).darkened(0.2), 2.0)
			_poly(ci, PackedVector2Array([Vector2(px, bed.position.y - h), Vector2(px + 6, bed.position.y - h - 4),
				Vector2(px + 2, bed.position.y - h + 3)]), c(Palette.ACC_LIVE))
			_poly(ci, PackedVector2Array([Vector2(px, bed.position.y - h + 4), Vector2(px - 6, bed.position.y - h),
				Vector2(px - 2, bed.position.y - h + 7)]), c(Palette.ACC_LIVE).lightened(0.15))
	for k in 3:
		var lx := r.position.x + 30 + k * (r.size.x - 60) / 2.0
		_box(ci, Rect2(lx - 10, r.position.y + 12, 20, 5), c(Palette.HULL_LIGHT))
	if level >= 3:
		_poly(ci, PackedVector2Array([Vector2(r.end.x - 30, fy - 10), Vector2(r.end.x - 18, fy - 50),
			Vector2(r.end.x - 6, fy - 10)]), c(Palette.ACC_LIVE).darkened(0.1))


# Cargo hold: stacked crates and a shelf rack; more crates with level.
static func _cargo_hold(ci: CanvasItem, r: Rect2, fy: float, level: int) -> void:
	var x0 := r.position.x + 10
	_box(ci, Rect2(x0, fy - 34, 4, 34), c(Palette.HULL_MID))
	_box(ci, Rect2(x0 + 34, fy - 34, 4, 34), c(Palette.HULL_MID))
	for k in 2:
		ci.draw_rect(Rect2(x0, fy - 18 - k * 14, 38, 3), c(Palette.HULL_LIGHT))
	var crates := clampi(level + 2, 3, 7)
	for k in crates:
		var col := Color("#a0763c") if k % 2 == 0 else Color("#7a8a5a")
		var cx := r.position.x + 58 + (k % 4) * 15
		var cy := fy - 12 - floorf(k / 4.0) * 12
		_box(ci, Rect2(cx, cy, 13, 12), col)
		ci.draw_line(Vector2(cx + 1, cy + 6), Vector2(cx + 12, cy + 6), col.darkened(0.3), 1.0)


# Workshop: workbench with a vice, tool wall and sparks while working.
static func _workshop(ci: CanvasItem, r: Rect2, fy: float, level: int, t: float) -> void:
	var wall := Rect2(r.position.x + 10, r.position.y + 14, 40, 22)
	_box(ci, wall, c(Palette.HULL_MID).darkened(0.2))
	for k in 4:
		var tx := wall.position.x + 6 + k * 9
		ci.draw_line(Vector2(tx, wall.position.y + 4), Vector2(tx, wall.position.y + 16), c(Palette.HULL_LIGHT), 2.0)
	_box(ci, Rect2(r.position.x + 56, fy - 16, 58, 6), Color("#8a6a48"))
	ci.draw_line(Vector2(r.position.x + 62, fy - 10), Vector2(r.position.x + 62, fy), c(Palette.OUTLINE), 2.0)
	ci.draw_line(Vector2(r.position.x + 108, fy - 10), Vector2(r.position.x + 108, fy), c(Palette.OUTLINE), 2.0)
	_box(ci, Rect2(r.position.x + 92, fy - 24, 12, 8), c(Palette.HULL_LIGHT))
	if int(t * 3.0) % 3 != 0:
		for k in 3 + mini(level, 3):
			var a := t * 9.0 + k * 1.7
			var p := Vector2(r.position.x + 98, fy - 25) + Vector2(cos(a) * (4 + k), -absf(sin(a)) * (5 + k))
			ci.draw_circle(p, 1.0, c(Palette.WARN))


# Med bay: bed, heart monitor and a cross sign.
static func _med_bay(ci: CanvasItem, r: Rect2, fy: float, t: float) -> void:
	_box(ci, Rect2(r.position.x + 6, fy - 12, 34, 7), Color("#e8e8e8"))
	_box(ci, Rect2(r.position.x + 6, fy - 16, 9, 5), Color("#c8d8e8"))
	ci.draw_line(Vector2(r.position.x + 8, fy - 5), Vector2(r.position.x + 8, fy), c(Palette.OUTLINE), 2.0)
	ci.draw_line(Vector2(r.position.x + 38, fy - 5), Vector2(r.position.x + 38, fy), c(Palette.OUTLINE), 2.0)
	var mon := Rect2(r.position.x + 44, r.position.y + 16, 16, 12)
	_box(ci, mon, c(Palette.BG_DEEP))
	var pts := PackedVector2Array()
	for k in 9:
		var x := mon.position.x + 1 + k * 1.75
		var beat := 4.0 if (k + int(t * 6.0)) % 9 == 4 else 0.0
		pts.append(Vector2(x, mon.position.y + 7 - beat))
	ci.draw_polyline(pts, c(Palette.OK), 1.0)
	ci.draw_rect(Rect2(r.position.x + 22, r.position.y + 14, 10, 3), Color("#d04040"))
	ci.draw_rect(Rect2(r.position.x + 25.5, r.position.y + 10.5, 3, 10), Color("#d04040"))


# Gun deck: ammo racks and a loader arm feeding shells; lamps blink red.
static func _gun_deck(ci: CanvasItem, r: Rect2, fy: float, level: int, t: float) -> void:
	for k in mini(level + 1, 4):
		var sx := r.position.x + 10 + k * 12
		_box(ci, Rect2(sx, fy - 20, 9, 20), c(Palette.HULL_MID))
		ci.draw_rect(Rect2(sx + 2, fy - 18, 5, 6), Color("#c9a640"))
		ci.draw_rect(Rect2(sx + 2, fy - 10, 5, 6), Color("#c9a640"))
	var arm_base := Vector2(r.end.x - 30, r.position.y + 12)
	var a := 0.6 + 0.4 * sin(t * 1.4)
	var hand := arm_base + Vector2(-cos(a) * 24, sin(a) * 26)
	ci.draw_polyline(PackedVector2Array([arm_base, arm_base + Vector2(-6, 14), hand]), c(Palette.OUTLINE), 4.0)
	ci.draw_polyline(PackedVector2Array([arm_base, arm_base + Vector2(-6, 14), hand]), c(Palette.HULL_LIGHT), 2.0)
	_box(ci, Rect2(hand + Vector2(-3, 0), Vector2(6, 10)), Color("#c9a640"))
	if int(t * 2.0) % 2 == 0:
		ci.draw_circle(Vector2(r.end.x - 10, r.position.y + 14), 2.5, c(Palette.WARN))


static func _console(ci: CanvasItem, base: Vector2, t: float) -> void:
	_box(ci, Rect2(base.x - 10, base.y - 22, 20, 22), c(Palette.HULL_MID))
	_box(ci, Rect2(base.x - 7, base.y - 19, 14, 8), c(Palette.BG_DEEP))
	var on := c(Palette.OK) if int(t * 2.0) % 2 == 0 else c(Palette.ACC_CMD)
	ci.draw_line(Vector2(base.x - 5, base.y - 15), Vector2(base.x + 5, base.y - 15), on, 2.0)


# ------------------------------------------------------------------ decorations

# One decoration standing on the floor (feet = bottom center) or hanging from the ceiling (light, banner, art).
# shape (decoration.json, v2.3) picks the drawing; without it the category's generic shape is used.
static func draw_deco(ci: CanvasItem, feet: Vector2, category: String, tint: Color, t: float, shape: String = "") -> void:
	var wood := Color("#8a6a48")
	match shape:
		"sofa":
			_box(ci, Rect2(feet + Vector2(-14, -9), Vector2(28, 9)), tint.darkened(0.1))
			_box(ci, Rect2(feet + Vector2(-14, -17), Vector2(28, 8)), tint)
			_box(ci, Rect2(feet + Vector2(-17, -12), Vector2(5, 12)), tint.darkened(0.2))
			_box(ci, Rect2(feet + Vector2(12, -12), Vector2(5, 12)), tint.darkened(0.2))
		"chair":
			_box(ci, Rect2(feet + Vector2(-6, -9), Vector2(12, 3)), c(Palette.HULL_LIGHT))
			_box(ci, Rect2(feet + Vector2(4, -20), Vector2(3, 14)), c(Palette.HULL_LIGHT))
			ci.draw_line(feet + Vector2(-5, -6), feet + Vector2(-5, 0), c(Palette.OUTLINE), 2.0)
			ci.draw_line(feet + Vector2(5, -6), feet + Vector2(5, 0), c(Palette.OUTLINE), 2.0)
		"bed":
			_box(ci, Rect2(feet + Vector2(-15, -9), Vector2(30, 7)), Color("#e0e0e8"))
			_box(ci, Rect2(feet + Vector2(-15, -14), Vector2(8, 5)), Color("#f4f4f4"))
			_box(ci, Rect2(feet + Vector2(-5, -11), Vector2(20, 4)), tint)
			ci.draw_line(feet + Vector2(-14, -2), feet + Vector2(-14, 0), c(Palette.OUTLINE), 2.0)
			ci.draw_line(feet + Vector2(14, -2), feet + Vector2(14, 0), c(Palette.OUTLINE), 2.0)
		"rug":
			_poly(ci, PackedVector2Array([feet + Vector2(-16, 0), feet + Vector2(16, 0), feet + Vector2(13, -3),
				feet + Vector2(-13, -3)]), tint)
			ci.draw_line(feet + Vector2(-10, -1.5), feet + Vector2(10, -1.5), tint.lightened(0.4), 1.0)
		"table":
			_box(ci, Rect2(feet + Vector2(-13, -12), Vector2(26, 3)), wood)
			ci.draw_line(feet + Vector2(-10, -9), feet + Vector2(-10, 0), c(Palette.OUTLINE), 2.0)
			ci.draw_line(feet + Vector2(10, -9), feet + Vector2(10, 0), c(Palette.OUTLINE), 2.0)
			ci.draw_circle(feet + Vector2(-4, -14), 2.0, Color("#e8e8e8"))
			_box(ci, Rect2(feet + Vector2(3, -17), Vector2(4, 5)), tint)
		"shelf":
			_box(ci, Rect2(feet + Vector2(-10, -30), Vector2(20, 30)), wood.darkened(0.2))
			for k in 3:
				var y := -27.0 + k * 9.0
				for b in 4:
					ci.draw_rect(Rect2(feet + Vector2(-8 + b * 4, y), Vector2(3, 7)),
						[tint, Color("#d0503c"), Color("#4fb3d9"), Color("#e0b040")][(b + k) % 4])
				ci.draw_line(feet + Vector2(-10, y + 7.5), feet + Vector2(10, y + 7.5), c(Palette.OUTLINE), 1.0)
		"locker":
			for k in 2:
				var lr := Rect2(feet + Vector2(-11 + k * 11, -28), Vector2(10, 28))
				_box(ci, lr, c(Palette.HULL_MID).lightened(0.1))
				for v in 3:
					ci.draw_line(lr.position + Vector2(2, 3 + v * 2), lr.position + Vector2(8, 3 + v * 2), c(Palette.HULL_DARK), 1.0)
				ci.draw_rect(Rect2(lr.position + Vector2(7, 14), Vector2(1.6, 4)), tint)
		"crates":
			_box(ci, Rect2(feet + Vector2(-14, -12), Vector2(14, 12)), Color("#a0763c"))
			_box(ci, Rect2(feet + Vector2(0, -10), Vector2(12, 10)), Color("#7a8a5a"))
			_box(ci, Rect2(feet + Vector2(-9, -22), Vector2(12, 10)), Color("#a0763c").lightened(0.1))
		"workbench":
			_box(ci, Rect2(feet + Vector2(-15, -14), Vector2(30, 4)), wood)
			ci.draw_line(feet + Vector2(-13, -10), feet + Vector2(-13, 0), c(Palette.OUTLINE), 2.0)
			ci.draw_line(feet + Vector2(13, -10), feet + Vector2(13, 0), c(Palette.OUTLINE), 2.0)
			_box(ci, Rect2(feet + Vector2(-11, -19), Vector2(8, 5)), c(Palette.HULL_LIGHT))
			ci.draw_line(feet + Vector2(2, -15), feet + Vector2(10, -19), tint, 2.0)
		"coffee":
			_box(ci, Rect2(feet + Vector2(-7, -20), Vector2(14, 20)), c(Palette.HULL_DARK).lightened(0.1))
			_box(ci, Rect2(feet + Vector2(-4, -9), Vector2(8, 4)), tint)
			var steam := Color(1, 1, 1, 0.35)
			for k in 2:
				var sx := -2.0 + k * 4.0 + sin(t * 2.0 + k) * 1.2
				ci.draw_line(feet + Vector2(sx, -12), feet + Vector2(sx + 1, -17 - k), steam, 1.2)
			ci.draw_circle(feet + Vector2(3, -16), 1.3, c(Palette.OK))
		"arcade":
			_poly(ci, PackedVector2Array([feet + Vector2(-9, 0), feet + Vector2(9, 0), feet + Vector2(9, -30),
				feet + Vector2(-9, -30)]), Color("#5a3aa0"))
			var scr := Color.from_hsv(fmod(t * 0.3, 1.0), 0.6, 1.0)
			ci.draw_rect(Rect2(feet + Vector2(-6, -27), Vector2(12, 9)), scr)
			ci.draw_circle(feet + Vector2(-3, -13), 1.6, c(Palette.WARN))
			ci.draw_circle(feet + Vector2(3, -13), 1.6, c(Palette.OK))
		"aquarium":
			_box(ci, Rect2(feet + Vector2(-14, -8), Vector2(28, 8)), wood.darkened(0.2))
			ci.draw_rect(Rect2(feet + Vector2(-13, -24), Vector2(26, 16)), Color("#4fb3d9", 0.55))
			ci.draw_rect(Rect2(feet + Vector2(-13, -24), Vector2(26, 16)), c(Palette.OUTLINE), false, LINE)
			var fx := 8.0 * sin(t * 0.9)
			ci.draw_colored_polygon(PackedVector2Array([feet + Vector2(fx - 3, -16), feet + Vector2(fx + 2, -18),
				feet + Vector2(fx + 2, -14)]), Color("#ff9a3c"))
			ci.draw_line(feet + Vector2(-8, -9), feet + Vector2(-8, -15), Color("#3f9a4a"), 1.5)
		"weights":
			ci.draw_line(feet + Vector2(-12, -14), feet + Vector2(12, -14), c(Palette.HULL_LIGHT), 2.0)
			_box(ci, Rect2(feet + Vector2(-14, -19), Vector2(4, 10)), c(Palette.OUTLINE).lightened(0.2))
			_box(ci, Rect2(feet + Vector2(10, -19), Vector2(4, 10)), c(Palette.OUTLINE).lightened(0.2))
			_box(ci, Rect2(feet + Vector2(-10, -6), Vector2(20, 6)), tint)
		"statue":
			_box(ci, Rect2(feet + Vector2(-8, -6), Vector2(16, 6)), c(Palette.HULL_LIGHT))
			_poly(ci, PackedVector2Array([feet + Vector2(-4, -6), feet + Vector2(4, -6), feet + Vector2(2, -26),
				feet + Vector2(-2, -26)]), Color("#b0a8d8"))
			ci.draw_circle(feet + Vector2(0, -29), 3.5, Color("#b0a8d8"))
			var halo := Color(tint, 0.3 + 0.15 * sin(t * 2.0))
			ci.draw_circle(feet + Vector2(0, -29), 7.0, halo)
		"tree":
			_poly(ci, PackedVector2Array([feet + Vector2(-7, 0), feet + Vector2(-8, -10), feet + Vector2(8, -10),
				feet + Vector2(7, 0)]), Color("#a0763c"))
			ci.draw_line(feet + Vector2(0, -10), feet + Vector2(0, -24), Color("#6e4e26"), 3.0)
			for k in 3:
				ci.draw_circle(feet + Vector2(-6 + k * 6, -28 - (k % 2) * 4 + sin(t + k) * 0.6), 7.0, tint.darkened(0.1 * k))
		"hydro":
			_box(ci, Rect2(feet + Vector2(-14, -26), Vector2(28, 26)), c(Palette.HULL_DARK))
			for k in 2:
				var y := -20.0 + k * 11.0
				ci.draw_rect(Rect2(feet + Vector2(-12, y + 4), Vector2(24, 2)), Color("#4fb3d9"))
				for p in 4:
					ci.draw_circle(feet + Vector2(-9 + p * 6, y + 2), 2.4, Color("#5fcf6a"))
			ci.draw_rect(Rect2(feet + Vector2(-14, -27), Vector2(28, 2)), Color("#c070ff", 0.7))
		"chandelier":
			ci.draw_line(feet, feet + Vector2(0, 6), c(Palette.OUTLINE), 1.5)
			ci.draw_line(feet + Vector2(-12, 10), feet + Vector2(12, 10), tint, 2.0)
			for k in 3:
				var lx := -10.0 + k * 10.0
				ci.draw_circle(feet + Vector2(lx, 13), 2.4, c(Palette.GLOW))
			var glow := Color(tint, 0.15 + 0.05 * sin(t * 2.0))
			ci.draw_circle(feet + Vector2(0, 14), 16.0, glow)
		"clock":
			ci.draw_circle(feet + Vector2(0, 10), 8.0, c(Palette.OUTLINE))
			ci.draw_circle(feet + Vector2(0, 10), 6.6, Color("#f0e6d0"))
			var a := t * 0.5
			ci.draw_line(feet + Vector2(0, 10), feet + Vector2(0, 10) + Vector2(sin(a), -cos(a)) * 5.0, c(Palette.OUTLINE), 1.2)
			ci.draw_line(feet + Vector2(0, 10), feet + Vector2(3, 10), c(Palette.OUTLINE), 1.6)
		"screen":
			_box(ci, Rect2(feet + Vector2(-14, 2), Vector2(28, 16)), c(Palette.BG_DEEP))
			for k in 4:
				var h := 3.0 + 3.0 * absf(sin(t * 0.8 + k))
				ci.draw_rect(Rect2(feet + Vector2(-11 + k * 6, 16 - h), Vector2(4, h)), tint)
		"hologram":
			ci.draw_rect(Rect2(feet + Vector2(-6, 2), Vector2(12, 3)), c(Palette.HULL_LIGHT))
			var hc := Color(tint, 0.55 + 0.2 * sin(t * 3.0))
			ci.draw_colored_polygon(PackedVector2Array([feet + Vector2(0, 7), feet + Vector2(7, 13), feet + Vector2(0, 19),
				feet + Vector2(-7, 13)]), hc)
		_:
			_generic_deco(ci, feet, category, tint, t)


static func _generic_deco(ci: CanvasItem, feet: Vector2, category: String, tint: Color, t: float) -> void:
	match category:
		"plant":
			_poly(ci, PackedVector2Array([feet + Vector2(-6, 0), feet + Vector2(-7, -9), feet + Vector2(7, -9),
				feet + Vector2(6, 0)]), c(Palette.ACC_PROD).darkened(0.25))
			for k in 3:
				var a := -0.9 + k * 0.9 + 0.08 * sin(t * 1.3 + k)
				var tip := feet + Vector2(sin(a) * 12, -9 - cos(a) * 14)
				_poly(ci, PackedVector2Array([feet + Vector2(0, -9), tip + Vector2(-3, 2), tip, tip + Vector2(3, 2)]), tint)
		"furniture":
			_box(ci, Rect2(feet + Vector2(-9, -10), Vector2(18, 10)), tint.darkened(0.15))
			_box(ci, Rect2(feet + Vector2(-9, -18), Vector2(5, 8)), tint)
		"light":
			ci.draw_line(feet, feet + Vector2(0, 8), c(Palette.OUTLINE), 1.5)
			_poly(ci, PackedVector2Array([feet + Vector2(-7, 14), feet + Vector2(-3, 8), feet + Vector2(3, 8),
				feet + Vector2(7, 14)]), tint)
			var glow := c(Palette.GLOW)
			glow.a = 0.18 + 0.05 * sin(t * 3.0)
			ci.draw_circle(feet + Vector2(0, 16), 10.0, glow)
		"banner":
			ci.draw_line(feet + Vector2(-8, 0), feet + Vector2(8, 0), c(Palette.OUTLINE), 2.0)
			_poly(ci, PackedVector2Array([feet + Vector2(-6, 0), feet + Vector2(6, 0), feet + Vector2(6, 18),
				feet + Vector2(0, 14), feet + Vector2(-6, 18)]), tint)
		_:  # art
			_box(ci, Rect2(feet + Vector2(-8, 2), Vector2(16, 12)), c(Palette.HULL_LIGHT))
			_box(ci, Rect2(feet + Vector2(-5, 5), Vector2(10, 6)), tint)


static func hangs(category: String) -> bool:
	return category in ["light", "banner", "art"]


static func _closed(pts: PackedVector2Array) -> PackedVector2Array:
	var out := pts.duplicate()
	out.append(pts[0])
	return out



# ------------------------------------------------------------------ exterior view (ship_design.md 2, 5, 6, 7)

static var _font: Font


# [origin, zoom] that fit the whole closed hull of a tier into area (screen rect), for draw_exterior.
static func exterior_fit(area: Rect2, layout: ShipLayout, tier: int) -> Array:
	var box := ShipShape.room_box(tier)
	var bb := ShipStyleArt.bbox(tier)
	var grid := Vector2(layout.cols, layout.rows) * CELL
	var unit := grid.x / box.size.x  # draw_exterior maps room_box onto the grid width
	var need := bb.size * unit
	var zoom := minf(area.size.x / need.x, area.size.y / maxf(need.y, grid.y))
	var y := area.position.y + (area.size.y - grid.y * zoom) * 0.5
	var bb_left := area.position.x + (area.size.x - need.x * zoom) * 0.5
	var x := bb_left + (box.position.x - bb.position.x) * unit * zoom
	return [Vector2(x, y), zoom]


# Closed hull: the tier archetype in its race style laid over the frame grid, with paint, emblem, nameplate,
# wear marks and exterior parts. look: outfit_look() plus {"wear": "new" | "used" | "patched", "default_name": text}.
# Draws in screen units (origin = grid top-left on screen, zoom = grid zoom); call with no canvas transform set.
static func draw_exterior(ci: CanvasItem, origin: Vector2, zoom: float, layout: ShipLayout, tier: int, look: Dictionary,
		t: float) -> void:
	var box := ShipShape.room_box(tier)
	var cell := CELL * zoom * layout.cols / box.size.x
	var org := Vector2(origin.x - box.position.x * cell,
		origin.y + (layout.rows * CELL * zoom - box.size.y * cell) * 0.5 - box.position.y * cell)
	var st := str(look.get("style", "patch"))
	ShipStyleArt.draw_ship(ci, org, cell, tier, st, look, t)
	var paint: Dictionary = look.get("paint", {})
	var stripe := Color(OutfitRules.STRIPE_COLORS[clampi(int(paint.get("stripe", 0)), 0, 5)])
	var main := Rect2()
	var bow := Rect2()
	for b in ShipShape.blocks(tier):
		var r := Rect2(org + Vector2(b[1], b[2]) * cell, Vector2(b[3], b[4]) * cell)
		if b[0] == "hull":
			if r.size.x > main.size.x:
				main = r
			if int(paint.get("pattern", 0)) > 0:
				ci.draw_rect(Rect2(r.position.x + cell * 0.3, r.position.y + r.size.y * 0.62, r.size.x - cell * 0.6, cell * 0.22), stripe)
		elif b[0] == "bow" and bow.size.x == 0.0:
			bow = r
	_wear_marks(ci, main, cell, str(look.get("wear", "new")))
	var emblem := int(paint.get("emblem", 0))
	if emblem > 0 and bow.size.x > 0.0:
		draw_emblem(ci, Vector2(bow.position.x + bow.size.x * 0.3, bow.get_center().y + bow.size.y * 0.1), cell * 0.38, emblem, stripe)
	var name := str(look.get("name", ""))
	if name.is_empty():
		name = str(look.get("default_name", ""))
	if not name.is_empty() and main.size.x > 0.0:
		if _font == null:
			_font = load("res://assets/fonts/Galmuri9.ttf")
		var fs := int(clampf(cell * 0.38, 9.0, 22.0))
		var w := _font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 12.0
		var plate := Rect2(main.end.x - w - cell * 0.4, main.end.y - fs - 12.0, w, fs + 6.0)
		ci.draw_rect(plate, Color("#2a2226"))
		ci.draw_rect(plate, c(Palette.OUTLINE), false, 1.0)
		ci.draw_string(_font, plate.position + Vector2(6, fs), name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#ffd77a"))
	_exterior_parts(ci, org, cell, tier, layout, origin, zoom, look, t)


static func _wear_marks(ci: CanvasItem, r: Rect2, cell: float, wear: String) -> void:
	if r.size.x <= 0.0:
		return
	match wear:
		"used":
			for k in 6:
				var p := Vector2(r.position.x + r.size.x * (0.1 + k * 0.15), r.position.y + r.size.y * (0.25 + (k % 2) * 0.45))
				ci.draw_circle(p, cell * 0.45, Color(0, 0, 0, 0.18))
				ci.draw_line(p + Vector2(-cell * 0.3, 0), p + Vector2(cell * 0.3, -cell * 0.1), Color(1, 1, 1, 0.15), 1.0)
		"patched":
			var cols := [Color("#6f7a5a"), Color("#9a6a3a"), Color("#5a6a7a"), Color("#8a8a7a")]
			for k in 4:
				var pr := Rect2(r.position.x + r.size.x * (0.15 + k * 0.2), r.position.y + r.size.y * (0.2 + (k % 2) * 0.35),
					cell * 0.9, cell * 0.6)
				ci.draw_rect(pr, cols[k])
				ci.draw_rect(pr, c(Palette.OUTLINE), false, 1.0)
				for q in 4:
					ci.draw_circle(pr.position + Vector2(cell * 0.12 + q * cell * 0.22, cell * 0.1), 1.0, c(Palette.OUTLINE))


# Parts on the silhouette edge above / below the hardpoint column (same spot rules as the cutaway).
static func _exterior_parts(ci: CanvasItem, org: Vector2, cell: float, tier: int, layout: ShipLayout, origin: Vector2,
		zoom: float, look: Dictionary, t: float) -> void:
	var cut := part_anchors(Vector2.ZERO, layout, look)
	for a in cut:
		var x: float = origin.x + a["at"].x * zoom
		var top := 99999.0
		var bottom := -99999.0
		var stern := 99999.0
		for b in ShipShape.blocks(tier):
			if not (b[0] in ShipShape.ROOM_KINDS):
				continue
			var r := Rect2(org + Vector2(b[1], b[2]) * cell, Vector2(b[3], b[4]) * cell)
			stern = minf(stern, r.position.x)
			if x >= r.position.x and x <= r.end.x:
				top = minf(top, r.position.y)
				bottom = maxf(bottom, r.end.y)
		if top > 99998.0:
			continue
		var at := Vector2(x, top if a["up"] else bottom)
		if a["rear"]:
			at = Vector2(stern + cell * 0.6, (top - cell * 0.5) if a["up"] else (bottom + cell * 0.5))
		ci.draw_set_transform(at, 0.0, Vector2.ONE * PART_SCALE * zoom)
		draw_part(ci, Vector2.ZERO, a["effect"], a["up"] or a["rear"], t, int(a.get("tier", 1)))
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
