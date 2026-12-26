# Role: Draws the ship view background: starfield, hull from built cells, empty frame cells (buttons sit on top)
# Usage: var v := ShipView.new(); v.position = SHIP_VIEW.position; v.size = SHIP_VIEW.size; v.bind(state, grid_origin_local)
# Author: YeonJu / Version : 1.0
class_name ShipView
extends Control

var state: GameState
var grid_origin := Vector2.ZERO   # local to this control
var selected := Vector2i(-1, -1)
var zoom := 1.0
var t := 0.0
var exterior := false   # closed hull view (ship_design.md 7)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


func bind(p_state: GameState, origin: Vector2, p_selected: Vector2i, p_zoom: float = 1.0) -> void:
	state = p_state
	grid_origin = origin
	selected = p_selected
	zoom = p_zoom
	queue_redraw()


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	ShipArt.draw_starfield(self, Rect2(Vector2.ZERO, size), t)
	if state == null:
		return
	if exterior:
		var fit := ShipArt.exterior_fit(Rect2(Vector2(40, 60), size - Vector2(80, 120)), state.layout, state.ship_tier())
		ShipArt.draw_exterior(self, fit[0], fit[1], state.layout, state.ship_tier(), exterior_look(), t)
		return
	draw_set_transform(grid_origin, 0.0, Vector2.ONE * zoom)
	var frame: Array = []
	for row in state.layout.rows:
		for col in state.layout.cols:
			if not state.layout.is_hull(col, row) and state.layout.in_shape(col, row):
				var r := Rect2(Vector2(col, row) * ShipArt.CELL, Vector2.ONE * ShipArt.CELL)
				var can := state.layout.can_build_hull(col, row) == ShipLayout.OK
				ShipArt.draw_frame_cell(self, r, false, t)
				frame.append([r, can, Vector2i(col, row)])
	var look := exterior_look()
	ShipArt.draw_hull(self, Vector2.ZERO, state.layout, t, look)
	for f in frame:
		if f[1]:
			ShipArt.draw_frame_cell(self, f[0], true, t)
		if selected == f[2]:
			draw_rect(f[0].grow(-2), UiKit.art(Palette.SELECT), false, 2.0)
	ShipArt.draw_parts(self, grid_origin, zoom, state.layout, look, t)


func exterior_look() -> Dictionary:
	var look := ShipArt.outfit_look(state.outfit, state.part_defs)
	look["wear"] = state.wear_state()
	look["default_name"] = tr("ship.default_name")
	return look
