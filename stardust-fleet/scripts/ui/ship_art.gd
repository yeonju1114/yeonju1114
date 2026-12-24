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
	return UiKit.c(index)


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
static func draw_hull(ci: CanvasItem, origin: Vector2, layout: ShipLayout, t: float) -> void:
	var cells: Array = layout.hull_cells()
	if cells.is_empty():
		return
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
	_engines(ci, origin, cells, min_c, t)
	_nose(ci, origin, cells, max_c)
	for cell in cells:
		ci.draw_rect(_cell_rect(origin, cell).grow(PLATE + 2.0), c(Palette.OUTLINE))
	for cell in cells:
		ci.draw_rect(_cell_rect(origin, cell).grow(PLATE), c(Palette.HULL_MID))
	for cell in cells:
		var r := _cell_rect(origin, cell).grow(PLATE)
		if not has_cell.has(cell + Vector2i(0, -1)):
			ci.draw_line(r.position + Vector2(0, 2), Vector2(r.end.x, r.position.y + 2), c(Palette.HULL_LIGHT), 2.0)
			for k in 4:
				ci.draw_circle(r.position + Vector2(10 + k * 18, 4.5), 1.3, c(Palette.HULL_DARK))
		if not has_cell.has(cell + Vector2i(0, 1)):
			ci.draw_line(Vector2(r.position.x, r.end.y - 2), r.end - Vector2(0, 2), c(Palette.HULL_DARK), 2.0)
			for k in 4:
				ci.draw_circle(Vector2(r.position.x + 10 + k * 18, r.end.y - 4.5), 1.3, c(Palette.HULL_DARK))
	for cell in cells:
		draw_empty_deck(ci, _cell_rect(origin, cell))
	_mast(ci, origin, cells, min_r, t)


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


static func _nose(ci: CanvasItem, origin: Vector2, cells: Array, max_c: int) -> void:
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
	ci.draw_colored_polygon(pts, c(Palette.HULL_MID))
	ci.draw_polyline(_closed(pts), c(Palette.OUTLINE), LINE * 1.5, true)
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


static func _console(ci: CanvasItem, base: Vector2, t: float) -> void:
	_box(ci, Rect2(base.x - 10, base.y - 22, 20, 22), c(Palette.HULL_MID))
	_box(ci, Rect2(base.x - 7, base.y - 19, 14, 8), c(Palette.BG_DEEP))
	var on := c(Palette.OK) if int(t * 2.0) % 2 == 0 else c(Palette.ACC_CMD)
	ci.draw_line(Vector2(base.x - 5, base.y - 15), Vector2(base.x + 5, base.y - 15), on, 2.0)


# ------------------------------------------------------------------ decorations

# One decoration standing on the floor (feet = bottom center) or hanging from the ceiling (light, banner, art).
static func draw_deco(ci: CanvasItem, feet: Vector2, category: String, tint: Color, t: float) -> void:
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
