# Role: Control that draws one faction ship (battle enemy) or an encounter strip (player ship meets faction ships)
# Usage: var v := NpcShipView.new(); v.setup_ship(def, flip) or v.setup_encounter(state, defs, caption); add_child(v)
# Author: YeonJu / Version : 1.0
class_name NpcShipView
extends Control

var ships: Array = []      # ship defs (npc_ship.json entries)
var flip := false
var player_tier := 0       # > 0: draw the player's ship on the left (encounter strip)
var player_style := "patch"
var player_look := {}
var caption := ""
var t := 0.0
var _font: Font


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup_ship(def: Dictionary, p_flip: bool = true) -> void:
	ships = [def]
	flip = p_flip


func setup_encounter(state: GameState, defs: Array, text: String) -> void:
	ships = defs
	flip = true
	player_tier = state.ship_tier()
	player_style = state.outfit.style
	player_look = ShipArt.outfit_look(state.outfit, state.part_defs)
	caption = text


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	if player_tier > 0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.03, 0.06, 0.86))
		draw_rect(Rect2(Vector2.ZERO, size), UiKit.c(Palette.OUTLINE), false, 2.0)
		var left := Rect2(16, 26, size.x * 0.36, size.y - 40)
		var fit := ShipStyleArt.fit(left, player_tier)
		ShipStyleArt.draw_ship(self, fit[0], fit[1], player_tier, player_style, player_look, t)
	var area := Rect2(size.x * 0.44, 22, size.x * 0.54, size.y - 34) if player_tier > 0 else Rect2(Vector2.ZERO, size)
	var n := ships.size()
	for i in n:
		var box := area
		if n > 1:
			var w := area.size.x * (0.55 if n == 2 else 0.42)
			var h := area.size.y / n * 1.4 if n > 2 else area.size.y * 0.62
			box = Rect2(area.position + Vector2((area.size.x - w) * i / (n - 1), (area.size.y - h) * i / (n - 1)), Vector2(w, h))
		NpcShipArt.draw_fit(self, box, ships[i], t + i * 0.7, flip)
	if not caption.is_empty():
		if _font == null:
			_font = load("res://assets/fonts/Galmuri9.ttf")
		draw_string(_font, Vector2(14, 20), caption, HORIZONTAL_ALIGNMENT_LEFT, size.x - 28, 18, UiKit.c(Palette.GLOW))
