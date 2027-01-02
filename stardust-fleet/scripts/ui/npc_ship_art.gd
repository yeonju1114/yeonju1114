# Role: Draws the faction ships around the player from npc_ship.json: blocks in a race style, running lights, pennant, beacon
# Usage: NpcShipArt.draw_fit(ci, box, ship_def, t, flip) -> drawn rect
# Author: YeonJu / Version : 1.0
class_name NpcShipArt
extends RefCounted

const MIN_SPAN := 13.0

# ship_design.md 10-2, 10-3. Same shape languages as the player's ships (ShipStyleArt), fixed per-faction layouts.
const LIGHT_COLORS := {"trade": Color("#7dff9a"), "neutral": Color("#f2f2f2"), "raid": Color("#ff4a3d"), "law": Color("#4fb3ff"),
	"company": Color("#ffcc33"), "sos": Color("#ff9a3c"), "none": Color(0, 0, 0, 0)}


# Fits the ship into box (bow right, or left when flip). Returns the drawn rect.
static func draw_fit(ci: CanvasItem, box: Rect2, d: Dictionary, t: float, flip: bool = false, sil: bool = false) -> Rect2:
	var blocks: Array = d.get("blocks", [])
	if blocks.is_empty():
		return Rect2()
	var bb := ShipStyleArt.blocks_bbox(blocks)
	# small boats stay small: span counts at least MIN_SPAN cells wide
	var cell := minf(box.size.x / maxf(bb.size.x, MIN_SPAN), box.size.y / maxf(bb.size.y, MIN_SPAN * 0.42))
	var org := box.position + (box.size - bb.size * cell) * 0.5 - bb.position * cell
	var mirror := Transform2D(Vector2(-1, 0), Vector2(0, 1), Vector2(box.get_center().x * 2.0, 0)) if flip else Transform2D.IDENTITY
	var tilts: Array = d.get("tilt", [])
	var dead: bool = d.get("dead", false)
	for k in blocks.size():
		var b: Array = blocks[k]
		var st: String = str(b[6]) if b.size() > 6 and str(b[6]) != "" else str(d.get("style", "patch"))
		ShipStyleArt.set_style(st, cell, {}, sil)
		ShipStyleArt.t = t
		ShipStyleArt.seed_i = int(b[1] * 7 + b[2] * 3)
		if dead and not sil:
			ShipStyleArt.hull = ShipStyleArt.hull.darkened(0.5)
			ShipStyleArt.accent = ShipStyleArt.accent.darkened(0.5)
			ShipStyleArt.win = Color("#1e2230")
			ShipStyleArt.glow = Color(0, 0, 0, 0)
		var tilt: float = float(tilts[k]) if k < tilts.size() else 0.0
		var o := org + Vector2(tilt * 6.0, tilt * 4.0) * cell
		var r := Rect2(o + Vector2(b[1], b[2]) * cell, Vector2(b[3], b[4]) * cell)
		if tilt != 0.0:
			var c := r.get_center()
			ci.draw_set_transform_matrix(mirror * Transform2D(tilt, c))
			ShipStyleArt.draw_block(ci, o, b, Rect2(r.position - c, r.size))
		else:
			ci.draw_set_transform_matrix(mirror)
			ShipStyleArt.draw_block(ci, o, b)
	var full := Rect2(org + bb.position * cell, bb.size * cell)
	ci.draw_set_transform_matrix(mirror)
	if not sil:
		_marks(ci, full, d, cell, t)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return full


static func _marks(ci: CanvasItem, r: Rect2, d: Dictionary, cell: float, t: float) -> void:
	if d.get("dead", false):
		for k in 3:
			var p := r.position + Vector2(r.size.x * (0.25 + k * 0.25), r.size.y * 0.5)
			ci.draw_polyline(PackedVector2Array([p, p + Vector2(cell * 0.3, cell * 0.5), p + Vector2(-cell * 0.1, cell * 0.9)]),
				Color("#0d0b10"), 1.5)
		return
	var light := str(d.get("light", "none"))
	var lc: Color = LIGHT_COLORS.get(light, LIGHT_COLORS["none"])
	var blink := 0.6 + 0.4 * sin(t * 6.0)
	if lc.a > 0.0:
		for p in [Vector2(r.end.x - cell * 0.6, r.get_center().y), Vector2(r.position.x + cell * 1.6, r.position.y + r.size.y * 0.35),
				Vector2(r.position.x + cell * 1.6, r.end.y - r.size.y * 0.35)]:
			ci.draw_circle(p, cell * 0.42, Color(lc, 0.22))
			ci.draw_circle(p, cell * 0.16, Color(lc, blink if light == "sos" else 1.0))
	if d.has("banner"):
		var top := Vector2(r.position.x + r.size.x * 0.42, r.position.y + cell * 0.1)
		ci.draw_line(top, top + Vector2(0, -cell * 1.2), Color("#2a2228"), 1.5)
		ci.draw_colored_polygon(PackedVector2Array([top + Vector2(0, -cell * 1.2), top + Vector2(cell * 0.9, -cell * 1.0),
			top + Vector2(0, -cell * 0.75)]), Color(str(d["banner"])))
	if d.get("beacon", false):
		var bc := Vector2(r.position.x + r.size.x * 0.48, r.position.y + cell * 0.2)
		ci.draw_circle(bc, cell * 0.7, Color(0.3, 0.7, 1.0, 0.25 * blink))
		ci.draw_circle(bc, cell * 0.22, Color("#4fb3ff") if int(t * 4.0) % 2 == 0 else Color("#ff4a3d"))
