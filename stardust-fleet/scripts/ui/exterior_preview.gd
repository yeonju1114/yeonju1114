# Role: Exterior page preview: the closed hull of the current ship drawn to fit the control
# Usage: var p := ExteriorPreview.new(); p.state = state; add_child(p)
# Author: YeonJu / Version : 1.0
class_name ExteriorPreview
extends Control

var state: GameState
var t := 0.0


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), UiKit.art(Palette.VOID))
	if state == null or size.x <= 0.0:
		return
	var tier := state.ship_tier()
	var fit := ShipArt.exterior_fit(Rect2(Vector2(12, 8), size - Vector2(24, 16)), state.layout, tier)
	var origin: Vector2 = fit[0]
	var zoom: float = fit[1]
	var look := ShipArt.outfit_look(state.outfit, state.part_defs)
	look["wear"] = state.wear_state()
	look["default_name"] = tr("ship.default_name")
	ShipArt.draw_exterior(self, origin, zoom, state.layout, tier, look, t)
