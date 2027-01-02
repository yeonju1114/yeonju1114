# Role: First 30 minutes guide layer (onboarding_design.md 3): Mochi bubble, to-do list, gold ring that points, soft dim
# Usage: var v := TutorialView.new(); add_child(v); v.setup(); v.show_step(text, ok, done, total, list, target, dim)
# Author: YeonJu / Version : 1.0
class_name TutorialView
extends Control

signal ok_pressed
signal skip_pressed

const BUBBLE := Rect2(12, 500, 460, 124)
const DIM := Color(0, 0, 0, 0.35)

var target := Rect2()   # gold ring here (size 0 = none)
var dim := false        # darken everything but the target (clicks still pass)
var t := 0.0
var _text: Label
var _list: Label
var _ok: Button
var _todo: Button
var _skip: Button
var _panel: PanelContainer


func setup() -> void:
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel = PanelContainer.new()
	_panel.position = BUBBLE.position
	_panel.custom_minimum_size = Vector2(BUBBLE.size.x, 0)
	_panel.add_theme_stylebox_override("panel", UiKit.frame_box(Palette.BG_DEEP, 8))
	add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	_panel.add_child(box)
	_text = UiKit.label("", Palette.TEXT)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(BUBBLE.size.x - 20, 0)
	box.add_child(_text)
	_list = UiKit.label("", Palette.TEXT_DIM)
	_list.visible = false
	box.add_child(_list)
	var row := HBoxContainer.new()
	box.add_child(row)
	_ok = UiKit.button(tr("ui.tut_ok"), func() -> void: ok_pressed.emit())
	row.add_child(_ok)
	_todo = UiKit.button("", func() -> void:
		_list.visible = not _list.visible
		_place.call_deferred())
	row.add_child(_todo)
	_skip = UiKit.button(tr("ui.tut_skip"), func() -> void: skip_pressed.emit())
	row.add_child(_skip)


func show_step(text: String, ok: bool, done: int, total: int, list: String, p_target: Rect2, p_dim: bool) -> void:
	_text.text = "%s %s" % [tr("ui.mochi"), text]
	_ok.visible = ok
	_todo.text = tr("ui.tut_todo") % [done, total]
	_list.text = list
	target = p_target
	dim = p_dim
	queue_redraw()
	_place.call_deferred()


# The bubble keeps its bottom edge and grows upward when the to-do list opens.
func _place() -> void:
	_panel.reset_size()
	_panel.position = Vector2(BUBBLE.position.x, BUBBLE.end.y - _panel.get_combined_minimum_size().y)


func list_visible() -> bool:
	return _list.visible


func press_todo() -> void:
	_todo.pressed.emit()


func _process(delta: float) -> void:
	t += delta
	if target.size != Vector2.ZERO:
		queue_redraw()


func _draw() -> void:
	if target.size == Vector2.ZERO:
		return
	if dim:
		draw_rect(Rect2(0, 0, size.x, target.position.y), DIM)
		draw_rect(Rect2(0, target.end.y, size.x, size.y - target.end.y), DIM)
		draw_rect(Rect2(0, target.position.y, target.position.x, target.size.y), DIM)
		draw_rect(Rect2(target.end.x, target.position.y, size.x - target.end.x, target.size.y), DIM)
	var pulse := 2.0 + 2.0 * sin(t * 5.0)
	draw_rect(target.grow(pulse), UiFrame.GOLD, false, 3.0)
	var tip := Vector2(target.get_center().x, target.position.y - 6 - pulse)
	draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-10, -14), tip + Vector2(10, -14)]), UiFrame.GOLD)
