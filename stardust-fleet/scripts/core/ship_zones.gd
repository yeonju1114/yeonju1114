# Role: Soft zone bonuses inside the hull and the spots for the fixed bridge / engine room (ship_design.md 3-1, 3-2)
# Usage: ShipZones.bounds(layout.hull_cells()); ShipZones.room_zone(def, col, row, bounds) -> {production, cargo, ambience}
# Author: YeonJu / Version : 1.0
class_name ShipZones
extends RefCounted

# Zones are bonuses, never rules: any room may go anywhere. Numbers are initial (ship_design.md 3-1 "제안").
const ENGINE_ZONE_COLS := 3          # stern columns from the hull's first column (engine room + 2)
const FUEL_ZONE_BONUS := 0.10        # fuel rooms in the engine zone
const LOWER_FLOOR_BONUS := 0.05      # heavy machine rooms on the lower floor
const LOWER_FLOOR_ROOMS := ["module_scrap_yard", "module_mining_bay"]
const CARGO_BOTTOM_BONUS := 0.05     # cargo hold on the bottom row: cargo effect +5%
const CARGO_ROOM := "module_cargo_hold"
const UPPER_LIVING_AMBIENCE := 1.0   # living rooms with windows on the upper floor
const MIN_FLOOR_ROWS := 3            # upper / lower floors only count on a hull at least this tall
const BRIDGE := "module_bridge"
const BRIDGE_LARGE := "module_bridge_large"
const ENGINE_ROOM := "module_engine_room"
const ENGINE_INTERVAL_PER_LEVEL := 0.03  # voyage interval -3% per engine room level above 1


static func bounds(cells: Array) -> Rect2i:
	if cells.is_empty():
		return Rect2i()
	var lo: Vector2i = cells[0]
	var hi: Vector2i = cells[0]
	for c in cells:
		lo = Vector2i(mini(lo.x, c.x), mini(lo.y, c.y))
		hi = Vector2i(maxi(hi.x, c.x), maxi(hi.y, c.y))
	return Rect2i(lo, hi - lo + Vector2i.ONE)


# {production: 0.1 = +10%, cargo: same, ambience: points, zone: "engine" | "lower" | "upper" | "bottom" | ""}.
static func room_zone(def: Dictionary, col: int, row: int, b: Rect2i) -> Dictionary:
	var out := {"production": 0.0, "cargo": 0.0, "ambience": 0.0, "zone": ""}
	if b.size.x <= 0:
		return out
	var size: Dictionary = def.get("size", {})
	var h := int(size.get("h", 1))
	var mid := b.position.y + b.size.y / 2.0
	var id := str(def.get("id", ""))
	if str(def.get("main_resource", "")) == "fuel" and col < b.position.x + ENGINE_ZONE_COLS:
		out["production"] = FUEL_ZONE_BONUS
		out["zone"] = "engine"
	elif LOWER_FLOOR_ROOMS.has(id) and b.size.y >= MIN_FLOOR_ROWS and row >= mid:
		out["production"] = LOWER_FLOOR_BONUS
		out["zone"] = "lower"
	elif id == CARGO_ROOM and row + h - 1 == b.end.y - 1:
		out["cargo"] = CARGO_BOTTOM_BONUS
		out["zone"] = "bottom"
	elif str(def.get("category", "")) == "living" and b.size.y >= MIN_FLOOR_ROWS and row + h - 1 < mid:
		out["ambience"] = UPPER_LIVING_AMBIENCE
		out["zone"] = "upper"
	return out


static func is_fixed(def: Dictionary) -> bool:
	return bool(def.get("fixed", false))
