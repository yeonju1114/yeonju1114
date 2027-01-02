# Role: Control that shows one crew member as a standing figure (room) or a portrait (lists), animated idle
# Usage: var s := CrewSprite.figure(crew_def, room_width, seed); room_tile.add_child(s)  /  CrewSprite.portrait(crew_def, 32)
# Author: YeonJu / Version : 1.0
class_name CrewSprite
extends Control

# Drawing lives in CrewArt; this node only keeps time, walks left and right inside its rect and redraws.
# Movement is cosmetic: no rule or save data depends on it (design.md 10: idle 2 frames + left/right walk).

const WALK_SPEED := 9.0   # units per second
const WAIT_MIN := 1.5
const WAIT_MAX := 4.0
const WALK_CYCLE := 9.0    # walk phase radians per second

var look: Dictionary = {}
var mode := "figure"      # "figure" or "portrait"
var dot := false          # in-ship dot sprite (card_design.md 4)
var art_scale := 1.0
var walk := true
var t := 0.0
var x := 0.0              # feet x inside the rect
var facing := 1
var moving := false        # true while walking (legs step, arms swing)
var _target := 0.0
var _wait := 0.0
var _rng := RandomNumberGenerator.new()


static func figure(def: Dictionary, width: float, height: float, seed_value: int, start_x: float = -1.0) -> CrewSprite:
	var s := CrewSprite.new()
	s.look = CrewArt.look_for(def)
	s.size = Vector2(width, height)
	s._rng.seed = seed_value
	s.t = s._rng.randf() * 3.0
	s.x = start_x if start_x >= 0.0 else width * 0.5
	s._target = s.x
	s._wait = s._rng.randf_range(WAIT_MIN, WAIT_MAX)
	s.facing = 1 if s._rng.randi() % 2 == 0 else -1
	return s


static func portrait(def: Dictionary, side: float) -> CrewSprite:
	var s := CrewSprite.new()
	s.look = CrewArt.look_for(def)
	s.mode = "portrait"
	s.walk = false
	s.custom_minimum_size = Vector2(side, side)
	s.size = Vector2(side, side)
	s.clip_contents = true
	return s


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


# Switch to the small pixel sprite used inside ship rooms.
func use_dot() -> void:
	dot = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func dot_frame() -> int:
	return 0 if not moving else 1 + int(t * 5.0) % 2


func _process(delta: float) -> void:
	t += delta
	if walk and mode == "figure":
		step(delta)
	queue_redraw()


# Walk toward a random spot, wait, repeat. Kept public so tests can drive it.
func step(delta: float) -> void:
	var margin := 14.0 * art_scale
	moving = absf(_target - x) >= 0.5
	if not moving:
		_wait -= delta
		if _wait <= 0.0:
			_target = _rng.randf_range(margin, maxf(margin, size.x - margin))
			_wait = _rng.randf_range(WAIT_MIN, WAIT_MAX)
		return
	var dir := signf(_target - x)
	facing = int(dir)
	x = clampf(x + dir * WALK_SPEED * art_scale * delta, margin, maxf(margin, size.x - margin))
	if signf(_target - x) != dir:
		x = _target


func _draw() -> void:
	if look.is_empty():
		return
	if dot:
		var tex := CrewDot.texture(look, dot_frame())
		var sz := CrewDot.size_px()
		var px := roundf(x)
		draw_set_transform(Vector2(px, 0), 0.0, Vector2(-1.0 if facing < 0 else 1.0, 1.0))
		draw_texture_rect(tex, Rect2(Vector2(-roundf(sz.x * 0.5), size.y - sz.y), sz), false)
		draw_set_transform(Vector2.ZERO)
		return
	if mode == "portrait":
		CrewArt.draw_portrait(self, Rect2(Vector2.ZERO, size), look, t)
	else:
		CrewArt.draw_figure(self, Vector2(x, size.y), art_scale, look, t, facing, t * WALK_CYCLE if moving else -1.0)
