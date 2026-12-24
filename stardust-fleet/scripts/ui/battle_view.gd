# Role: Auto battle show for an already judged expedition result (design.md 4-2: judgement first, show later)
# Usage: var v := BattleView.new(); add_child(v); v.finished.connect(cb); v.play(claim_result, state)
# Author: YeonJu / Version : 1.0
extends Control

# A viewer only: HP bars move toward an end state that matches the outcome.
# Skip and x2 speed are always available (design.md 4-2).

signal finished

const DURATION := 4.0
const HIT_EVERY := 0.35
const VIEW_W := 480
const VIEW_H := 270
# End HP ratios per outcome: [ally, enemy]
const END_HP := {"great": [0.8, 0.0], "success": [0.4, 0.0], "fail": [0.0, 0.45]}

var outcome := "success"
var speed := 1.0
var elapsed := 0.0
var done := false

var _ally_bar: ColorRect
var _enemy_bar: ColorRect
var _log: Label
var _since_hit := 0.0
var _rng := RandomNumberGenerator.new()
var _ally_names: Array = []
var _title_font: Font


func play(result: Dictionary, state: GameState, title_font: Font = null) -> void:
	_title_font = title_font
	outcome = str(result.get("outcome", "success"))
	_rng.randomize()
	for crew_id in result.get("crew", []):
		_ally_names.append(tr(str(state.crew_defs.get(crew_id, {}).get("name_key", crew_id))))
	var def: Dictionary = state.mission_defs.get(result.get("mission_id", ""), {})
	_build(tr(str(def.get("name_key", ""))), state, result.get("crew", []))


func _build(title: String, state: GameState, crew: Array) -> void:
	size = Vector2(VIEW_W, VIEW_H)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = UiKit.c(Palette.VOID)
	bg.size = Vector2(VIEW_W, VIEW_H)
	add_child(bg)
	var t := UiKit.label(title + " - " + tr("ui.battle"), Palette.SELECT)
	if _title_font != null:
		t.add_theme_font_override("font", _title_font)
		t.add_theme_font_size_override("font_size", 12)
	t.position = Vector2(10, 8)
	add_child(t)
	for i in crew.size():
		var cd: Dictionary = state.crew_defs.get(crew[i], {})
		var r := ColorRect.new()
		r.color = UiKit.RACE_COLORS.get(str(cd.get("race", "")), UiKit.c(Palette.TEXT))
		r.position = Vector2(70 + (i % 2) * 44, 62 + (i / 2) * 40)
		r.size = Vector2(16, 24)
		add_child(r)
		var n := UiKit.label(_ally_names[i])
		n.add_theme_color_override("font_color", UiKit.grade_color(int(cd.get("grade", 1))))
		n.position = Vector2(r.position.x - 10, r.position.y + 25)
		add_child(n)
	var enemy := ColorRect.new()
	enemy.color = UiKit.c(Palette.WARN).darkened(0.3)
	enemy.position = Vector2(340, 56)
	enemy.size = Vector2(60, 60)
	add_child(enemy)
	var en := UiKit.label(tr("ui.enemy"), Palette.WARN)
	en.position = Vector2(346, 118)
	add_child(en)
	_ally_bar = _bar(Vector2(40, 150), UiKit.c(Palette.OK))
	_enemy_bar = _bar(Vector2(300, 150), UiKit.c(Palette.WARN))
	_log = UiKit.label("")
	_log.position = Vector2(40, 166)
	_log.size = Vector2(400, 40)
	_log.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_log)
	var row := UiKit.hrow()
	row.position = Vector2(VIEW_W - 136, VIEW_H - 22)
	add_child(row)
	for b in [UiKit.button(tr("ui.speed_x2"), _toggle_speed), UiKit.button(tr("ui.skip"), skip)]:
		b.custom_minimum_size = Vector2(62, 14)
		row.add_child(b)


const BAR_W := 140.0


# Background strip plus a fill rect whose width shows the HP ratio.
func _bar(pos: Vector2, color: Color) -> ColorRect:
	var back := ColorRect.new()
	back.position = pos - Vector2(1, 1)
	back.size = Vector2(BAR_W + 2, 8)
	back.color = UiKit.c(Palette.OUTLINE)
	add_child(back)
	var fill := ColorRect.new()
	fill.position = pos
	fill.size = Vector2(BAR_W, 6)
	fill.color = color
	add_child(fill)
	return fill


func _toggle_speed() -> void:
	speed = 1.0 if speed > 1.0 else 2.0


func _process(delta: float) -> void:
	if done or _ally_bar == null:
		return
	advance(delta * speed)


# Moves the show forward by dt seconds (tests call this directly).
func advance(dt: float) -> void:
	elapsed += dt
	var k := clampf(elapsed / DURATION, 0.0, 1.0)
	var end: Array = END_HP.get(outcome, END_HP["success"])
	_ally_bar.size.x = BAR_W * lerpf(1.0, end[0], k)
	_enemy_bar.size.x = BAR_W * lerpf(1.0, end[1], k)
	_since_hit += dt
	if _since_hit >= HIT_EVERY and k < 1.0:
		_since_hit = 0.0
		if _ally_names.is_empty() or _rng.randf() < 0.5:
			_log.text = tr("battle.enemy_hit") % _rng.randi_range(3, 12)
		else:
			_log.text = tr("battle.ally_hit") % [_ally_names[_rng.randi_range(0, _ally_names.size() - 1)],
				_rng.randi_range(5, 20)]
	if k >= 1.0:
		_finish()


func skip() -> void:
	advance(DURATION)


func _finish() -> void:
	if done:
		return
	done = true
	_log.text = tr("outcome." + outcome)
	finished.emit()
