# Role: Ship grid layout state: room placement, decoration spots, crew assignment (docs/MODULE_SPECS.md section 3)
# Usage: var layout := ShipLayout.new(cols, rows, chapter); layout.place_module(def, col, row)
# Author: YeonJu / Version : 1.0
class_name ShipLayout
extends RefCounted

# Stateful container (exception to the static-calculation rule). Module defs are
# module.json entries passed in by the caller; this class never reads files.

const OK := 0
const ERR_OUT_OF_GRID := 1
const ERR_OVERLAP := 2
const ERR_LOCKED := 3
const ERR_SHRINK := 4
const ERR_BAD_SPOT := 5
const ERR_SPOT_TAKEN := 6
const ERR_SLOTS_FULL := 7
const ERR_CREW_BUSY := 8
const ERR_NO_MODULE := 9
const ERR_NO_HULL := 10       # room needs built hull cells under it
const ERR_HULL_EXISTS := 11
const ERR_NOT_ADJACENT := 12    # new hull must touch existing hull (4 directions)
const ERR_OUT_OF_SHAPE := 13    # frame cell outside the ship class silhouette (ship_design.md 3-3)

const EXPEDITION := 0  # crew location for expedition (instance ids start at 1)

var cols: int
var rows: int
var chapter: int
var _next_id: int = 1
var _modules := {}       # instance_id -> {id, col, row, level, def}
var _decorations := {}   # instance_id -> {spot_index: deco_id}
var _crew := {}          # crew_id -> instance_id or EXPEDITION (insertion order = slot order)
var _hull := {}          # Vector2i -> true: built hull cells (rooms sit only on hull; design.md 3-5)
var _mask := {}          # Vector2i -> true: frame cells inside the class silhouette (empty = whole grid; not saved)


# A new layout has every grid cell built as hull; call set_hull_rect() for a smaller start.
func _init(grid_cols: int, grid_rows: int, current_chapter: int) -> void:
	cols = grid_cols
	rows = grid_rows
	chapter = current_chapter
	set_hull_rect(0, 0, grid_cols, grid_rows)


# Replaces the hull with one rectangle (new game start hull). Clipped to the grid.
func set_hull_rect(col: int, row: int, w: int, h: int) -> void:
	_hull.clear()
	for r in range(maxi(row, 0), mini(row + h, rows)):
		for c in range(maxi(col, 0), mini(col + w, cols)):
			_hull[Vector2i(c, r)] = true


# Adds a rectangle of hull (bought ship class start hull) to the existing hull. Clipped to the grid.
func add_hull_rect(col: int, row: int, w: int, h: int) -> void:
	for r in range(maxi(row, 0), mini(row + h, rows)):
		for c in range(maxi(col, 0), mini(col + w, cols)):
			_hull[Vector2i(c, r)] = true


func is_hull(col: int, row: int) -> bool:
	return _hull.has(Vector2i(col, row))


func hull_count() -> int:
	return _hull.size()


# Sorted [Vector2i] (row, then col).
func hull_cells() -> Array:
	var cells: Array = _hull.keys()
	cells.sort_custom(func(a, b): return a.y < b.y or (a.y == b.y and a.x < b.x))
	return cells


func can_build_hull(col: int, row: int) -> int:
	if col < 0 or row < 0 or col >= cols or row >= rows:
		return ERR_OUT_OF_GRID
	if not in_shape(col, row):
		return ERR_OUT_OF_SHAPE
	if _hull.has(Vector2i(col, row)):
		return ERR_HULL_EXISTS
	if not _hull.is_empty():
		var touching := false
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if _hull.has(Vector2i(col, row) + d):
				touching = true
		if not touching:
			return ERR_NOT_ADJACENT
	return OK


# Frame cells new hull may use (ShipShape.mask). Built hull outside it stays (older saves).
func set_mask(m: Dictionary) -> void:
	_mask = m.duplicate()


func in_shape(col: int, row: int) -> bool:
	return _mask.is_empty() or _mask.has(Vector2i(col, row))


# Moves hull, rooms and their decorations / crew by (dx, dy). Fails if anything would leave the grid.
func shift(dx: int, dy: int) -> int:
	if dx == 0 and dy == 0:
		return OK
	for cell in _hull:
		var n: Vector2i = cell + Vector2i(dx, dy)
		if n.x < 0 or n.y < 0 or n.x >= cols or n.y >= rows:
			return ERR_OUT_OF_GRID
	for id in _modules:
		var m: Dictionary = _modules[id]
		var size := _size(m["def"])
		var c := int(m["col"]) + dx
		var r := int(m["row"]) + dy
		if c < 0 or r < 0 or c + size.x > cols or r + size.y > rows:
			return ERR_OUT_OF_GRID
	var moved := {}
	for cell in _hull:
		moved[cell + Vector2i(dx, dy)] = true
	_hull = moved
	for id in _modules:
		_modules[id]["col"] = int(_modules[id]["col"]) + dx
		_modules[id]["row"] = int(_modules[id]["row"]) + dy
	return OK


func build_hull(col: int, row: int) -> int:
	var err := can_build_hull(col, row)
	if err == OK:
		_hull[Vector2i(col, row)] = true
	return err


static func _size(def: Dictionary) -> Vector2i:
	var s: Dictionary = def.get("size", {})
	return Vector2i(int(s.get("w", 1)), int(s.get("h", 1)))


func can_place(def: Dictionary, col: int, row: int) -> int:
	if int(def.get("unlock_chapter", 1)) > chapter:
		return ERR_LOCKED
	var size := _size(def)
	if col < 0 or row < 0 or col + size.x > cols or row + size.y > rows:
		return ERR_OUT_OF_GRID
	var rect := Rect2i(col, row, size.x, size.y)
	for m in _modules.values():
		var other := Rect2i(int(m["col"]), int(m["row"]), _size(m["def"]).x, _size(m["def"]).y)
		if rect.intersects(other):
			return ERR_OVERLAP
	if not _on_hull(rect):
		return ERR_NO_HULL
	return OK


func _on_hull(rect: Rect2i) -> bool:
	for r in range(rect.position.y, rect.end.y):
		for c in range(rect.position.x, rect.end.x):
			if not _hull.has(Vector2i(c, r)):
				return false
	return true


# Returns {error, instance_id}; instance_id is 0 on error.
func place_module(def: Dictionary, col: int, row: int) -> Dictionary:
	var err := can_place(def, col, row)
	if err != OK:
		return {"error": err, "instance_id": 0}
	var id := _next_id
	_next_id += 1
	_insert_module(id, def, col, row, 1)
	return {"error": OK, "instance_id": id}


func _insert_module(id: int, def: Dictionary, col: int, row: int, level: int) -> void:
	_modules[id] = {"id": str(def.get("id", "")), "col": col, "row": row, "level": level, "def": def}
	_decorations[id] = {}


# Frees the room's decorations (returned for the inventory) and its crew.
func remove_module(instance_id: int) -> Dictionary:
	if not _modules.has(instance_id):
		return {"error": ERR_NO_MODULE, "freed_decorations": []}
	var freed: Array = room_decorations(instance_id)
	for crew_id in room_crew(instance_id):
		_crew.erase(crew_id)
	_modules.erase(instance_id)
	_decorations.erase(instance_id)
	return {"error": OK, "freed_decorations": freed}


func get_module(instance_id: int) -> Dictionary:
	return _modules.get(instance_id, {})


# Placed module instance ids, ascending.
func instance_ids() -> Array:
	var ids: Array = _modules.keys()
	ids.sort()
	return ids

func set_module_level(instance_id: int, level: int) -> int:
	if not _modules.has(instance_id):
		return ERR_NO_MODULE
	_modules[instance_id]["level"] = maxi(level, 1)
	return OK


# Grid can only grow; existing room coordinates and hull are kept (new area is empty frame).
func resize_grid(new_cols: int, new_rows: int, new_chapter: int) -> int:
	if new_cols < cols or new_rows < rows:
		return ERR_SHRINK
	cols = new_cols
	rows = new_rows
	chapter = new_chapter
	return OK


# The same deco_id may sit in several spots; ownership is checked by the inventory.
func place_decoration(instance_id: int, spot_index: int, deco_id: String) -> int:
	if not _modules.has(instance_id):
		return ERR_NO_MODULE
	var spots: int = int(_modules[instance_id]["def"].get("deco_spots", 0))
	if spot_index < 0 or spot_index >= spots:
		return ERR_BAD_SPOT
	if _decorations[instance_id].has(spot_index):
		return ERR_SPOT_TAKEN
	_decorations[instance_id][spot_index] = deco_id
	return OK


# Returns the removed deco_id, or "" if the spot was empty.
func remove_decoration(instance_id: int, spot_index: int) -> String:
	if not _decorations.has(instance_id) or not _decorations[instance_id].has(spot_index):
		return ""
	var deco_id: String = _decorations[instance_id][spot_index]
	_decorations[instance_id].erase(spot_index)
	return deco_id


# Deco ids ordered by spot index.
func room_decorations(instance_id: int) -> Array:
	var result: Array = []
	if not _decorations.has(instance_id):
		return result
	var keys: Array = _decorations[instance_id].keys()
	keys.sort()
	for k in keys:
		result.append(_decorations[instance_id][k])
	return result


func assign_crew(crew_id: String, instance_id: int) -> int:
	if not _modules.has(instance_id):
		return ERR_NO_MODULE
	if _crew.has(crew_id):
		return ERR_CREW_BUSY
	var m: Dictionary = _modules[instance_id]
	var slots: int = ModuleProduction.slots_for_level(m["def"].get("slots_by_level", []), int(m["level"]))
	if room_crew(instance_id).size() >= slots:
		return ERR_SLOTS_FULL
	_crew[crew_id] = instance_id
	return OK


func assign_expedition(crew_id: String) -> int:
	if _crew.has(crew_id):
		return ERR_CREW_BUSY
	_crew[crew_id] = EXPEDITION
	return OK


func unassign_crew(crew_id: String) -> void:
	_crew.erase(crew_id)


# crew_id -> instance_id (EXPEDITION = 0) for every placed crew, in assignment order.
func assigned_crew() -> Dictionary:
	return _crew.duplicate()


# instance_id, EXPEDITION, or -1 if the crew is not placed.
func crew_location(crew_id: String) -> int:
	return int(_crew.get(crew_id, -1))


# Crew ids in assignment order (production counts the first `slots`).
func room_crew(instance_id: int) -> Array:
	var result: Array = []
	for crew_id in _crew:
		if int(_crew[crew_id]) == instance_id:
			result.append(crew_id)
	return result


# Re-checks placement rules on loaded data (save corruption / migration bugs).
# Unlock chapter is not re-checked: rooms built earlier stay valid.
func validate() -> int:
	for cell in _hull:
		if cell.x < 0 or cell.y < 0 or cell.x >= cols or cell.y >= rows:
			return ERR_OUT_OF_GRID
	var ids: Array = _modules.keys()
	ids.sort()
	var rects: Array[Rect2i] = []
	for id in ids:
		var m: Dictionary = _modules[id]
		var size := _size(m["def"])
		var rect := Rect2i(int(m["col"]), int(m["row"]), size.x, size.y)
		if rect.position.x < 0 or rect.position.y < 0 or rect.end.x > cols or rect.end.y > rows:
			return ERR_OUT_OF_GRID
		if not _on_hull(rect):
			return ERR_NO_HULL
		for other in rects:
			if rect.intersects(other):
				return ERR_OVERLAP
		rects.append(rect)
		var spots: int = int(m["def"].get("deco_spots", 0))
		for s in _decorations[id]:
			if int(s) < 0 or int(s) >= spots:
				return ERR_BAD_SPOT
	for crew_id in _crew:
		var inst: int = int(_crew[crew_id])
		if inst != EXPEDITION and not _modules.has(inst):
			return ERR_NO_MODULE
	for id in ids:
		var m: Dictionary = _modules[id]
		var slots: int = ModuleProduction.slots_for_level(m["def"].get("slots_by_level", []), int(m["level"]))
		if room_crew(id).size() > slots:
			return ERR_SLOTS_FULL
	return OK


# Save tuples (MODULE_SPECS section 3). Crew on expedition are stored with instance 0.
func to_dict() -> Dictionary:
	var ids: Array = _modules.keys()
	ids.sort()
	var modules: Array = []
	var decorations: Array = []
	for id in ids:
		var m: Dictionary = _modules[id]
		modules.append({"instance": id, "id": m["id"], "col": m["col"], "row": m["row"], "level": m["level"]})
		var spots: Array = _decorations[id].keys()
		spots.sort()
		for s in spots:
			decorations.append({"instance": id, "spot": s, "deco_id": _decorations[id][s]})
	var crew: Array = []
	for crew_id in _crew:
		crew.append({"crew_id": crew_id, "instance": _crew[crew_id]})
	var hull: Array = []
	for cell in hull_cells():
		hull.append([cell.x, cell.y])
	return {"cols": cols, "rows": rows, "chapter": chapter, "next_id": _next_id,
		"modules": modules, "decorations": decorations, "crew": crew, "hull": hull}


# defs: module id -> module.json entry. Returns null if a saved module id is unknown.
# Numbers are converted with int() because JSON parsing yields floats.
static func from_dict(d: Dictionary, defs: Dictionary) -> ShipLayout:
	var layout := ShipLayout.new(int(d.get("cols", 0)), int(d.get("rows", 0)), int(d.get("chapter", 1)))
	layout._next_id = int(d.get("next_id", 1))
	if d.get("hull") is Array:  # saves before hull building keep the full grid (set by _init)
		layout._hull.clear()
		for cell in d["hull"]:
			if cell is Array and cell.size() == 2:
				layout._hull[Vector2i(int(cell[0]), int(cell[1]))] = true
	for m in d.get("modules", []):
		var module_id: String = str(m.get("id", ""))
		if not defs.has(module_id):
			return null
		layout._insert_module(int(m["instance"]), defs[module_id], int(m["col"]), int(m["row"]), int(m["level"]))
	for e in d.get("decorations", []):
		var inst: int = int(e["instance"])
		if layout._decorations.has(inst):
			layout._decorations[inst][int(e["spot"])] = str(e["deco_id"])
	for c in d.get("crew", []):
		layout._crew[str(c["crew_id"])] = int(c["instance"])
	return layout
