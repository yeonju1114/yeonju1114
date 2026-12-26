# Role: Draws one room interior and its decorations under the room tile's crew sprites
# Usage: var v := RoomView.new(); v.setup(module_id, category, level, spots_with_category_and_tint); tile.add_child(v)
# Author: YeonJu / Version : 1.0
class_name RoomView
extends Control

var module_id := ""
var category := ""
var level := 1
var decos: Array = []   # [{x, category, tint, empty, shape}] in local x, one per decoration spot
var t := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(p_module_id: String, p_category: String, p_level: int, p_decos: Array) -> void:
	module_id = p_module_id
	category = p_category
	level = p_level
	decos = p_decos


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	ShipArt.draw_room(self, r, module_id, category, level, t)
	var floor_y := size.y - 10.0
	for d in decos:
		if d["empty"]:
			draw_rect(Rect2(d["x"] - 2, floor_y - 3, 4, 3), UiKit.art(Palette.HULL_LIGHT))
		elif ShipArt.hangs(d["category"]):
			ShipArt.draw_deco(self, Vector2(d["x"], 8), d["category"], d["tint"], t, str(d.get("shape", "")))
		else:
			ShipArt.draw_deco(self, Vector2(d["x"], floor_y), d["category"], d["tint"], t, str(d.get("shape", "")))
