# Role: Ship tier archetypes (block lists), frame masks and race style rules (docs/ship_design.md v3.1)
# Usage: ShipShape.blocks(tier); ShipShape.mask(tier, cols, rows); ShipShape.fit_offset(mask, cells, cols, rows); ShipShape.style_for_race("android")
# Author: YeonJu / Version : 1.0
class_name ShipShape
extends RefCounted

# Blocks: [kind, x, y, w, h, (dir)] in archetype cells, bow faces right, drawn in list order.
# Room kinds (hull, dome, pod) define where rooms can be built; the rest is exterior only.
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
const ROOM_KINDS := ["hull", "dome", "pod"]
const MASK_GROW := 0.5  # cells: a frame cell is buildable when its center is within half a cell of a room block
const STYLES := ["patch", "white", "ember", "coral", "works", "vessel"]
const RACE_STYLE := {"human": "patch", "android": "white", "demon": "ember", "xeno": "coral", "cyborg": "works", "ether": "vessel"}
const BASE_STYLE := "patch"


static func blocks(tier: int) -> Array:
	return ARCH.get(clampi(tier, 1, 8), ARCH[1])


# Bounding box of the room blocks (archetype cells): the frame grid maps onto it.
static func room_box(tier: int) -> Rect2:
	var box := Rect2()
	var first := true
	for b in blocks(tier):
		if b[0] in ROOM_KINDS:
			var r := Rect2(b[1], b[2], b[3], b[4])
			box = r if first else box.merge(r)
			first = false
	return box


# Buildable frame cells {Vector2i: true} for a cols x rows grid of this tier (docs/ship_design.md 3-3).
static func mask(tier: int, cols: int, rows: int) -> Dictionary:
	var out := {}
	if cols <= 0 or rows <= 0:
		return out
	var box := room_box(tier)
	var cw := box.size.x / cols
	var ch := box.size.y / rows
	for r in rows:
		for c in cols:
			var p := box.position + Vector2((c + 0.5) * cw, (r + 0.5) * ch)
			for b in blocks(tier):
				if not (b[0] in ROOM_KINDS):
					continue
				var br := Rect2(b[1], b[2], b[3], b[4])
				var inside := false
				if b[0] == "hull":
					inside = br.grow_individual(MASK_GROW * cw, MASK_GROW * ch, MASK_GROW * cw, MASK_GROW * ch).has_point(p)
				else:
					var d := (p - br.get_center()) / (br.size * 0.5 + Vector2(MASK_GROW * cw, MASK_GROW * ch))
					inside = d.length_squared() <= 1.0
				if inside:
					out[Vector2i(c, r)] = true
					break
	return out


# Shift (dx, dy) that puts the most of cells inside mask while staying in the grid; ties keep the smallest move.
static func fit_offset(m: Dictionary, cells: Array, cols: int, rows: int) -> Vector2i:
	if cells.is_empty() or m.is_empty():
		return Vector2i.ZERO
	var lo := Vector2i(999, 999)
	var hi := Vector2i(-999, -999)
	for c in cells:
		lo = Vector2i(mini(lo.x, c.x), mini(lo.y, c.y))
		hi = Vector2i(maxi(hi.x, c.x), maxi(hi.y, c.y))
	var best := Vector2i.ZERO
	var best_n := -1
	var best_move := 1 << 30
	for dy in range(-lo.y, rows - hi.y):
		for dx in range(-lo.x, cols - hi.x):
			var n := 0
			for c in cells:
				if m.has(c + Vector2i(dx, dy)):
					n += 1
			var move := absi(dx) + absi(dy)
			if n > best_n or (n == best_n and move < best_move):
				best = Vector2i(dx, dy)
				best_n = n
				best_move = move
	return best


static func style_for_race(race: String) -> String:
	return RACE_STYLE.get(race, "")


# Styles the player may pick: the base style plus one per race among the owned crew.
static func unlocked_styles(races: Array) -> Array:
	var out: Array = [BASE_STYLE]
	for s in STYLES:
		if s == BASE_STYLE:
			continue
		for race in races:
			if RACE_STYLE.get(race, "") == s:
				out.append(s)
				break
	return out
