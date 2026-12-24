# Role: Auto battle show for an already judged expedition result (design.md 4-2: judgement first, show later)
# Usage: var v := BattleView.new(); add_child(v); v.finished.connect(cb); v.play(claim_result, state)
# Author: YeonJu / Version : 1.0
extends Control

# A viewer only: HP bars move toward an end state that matches the outcome.
# Skip and x2 speed are always available (design.md 4-2).

signal finished

const DURATION := 4.0
const HIT_EVERY := 0.35
const VIEW_W := 640
const VIEW_H := 360
# End HP ratios per outcome: [ally, enemy]
const END_HP := {"great": [0.8, 0.0], "success": [0.4, 0.0], "fail": [0.0, 0.45]}

var outcome := "success"
var speed := 1.0
var elapsed := 0.0
var done := false

var _ally_bar: ProgressBar
var _enemy_bar: ProgressBar
var _log: Label
var _since_hit := 0.0
var _rng := RandomNumberGenerator.new()
var _ally_names: Array = []


func play(result: Dictionary, state: GameState) -> void:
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
	bg.color = Color(0.02, 0.02, 0.05, 1.0)
	bg.size = Vector2(VIEW_W, VIEW_H)
	add_child(bg)
	var t := UiKit.label(title + "  -  " + tr("ui.battle"), UiKit.SELECT_COLOR)
	t.position = Vector2(12, 10)
	add_child(t)
	for i in crew.size():
		var c: Dictionary = state.crew_defs.get(crew[i], {})
		var r := ColorRect.new()
		r.color = UiKit.RACE_COLORS.get(str(c.get("race", "")), UiKit.OTHER_COLOR)
		r.position = Vector2(90 + (i % 2) * 40, 90 + (i / 2) * 44)
		r.size = Vector2(24, 30)
		add_child(r)
		var n := UiKit.label(_ally_names[i], UiKit.grade_color(int(c.get("grade", 1))))
		n.position = Vector2(r.position.x - 12, r.position.y + 32)
		add_child(n)
	var enemy := ColorRect.new()
	enemy.color = Color(0.55, 0.2, 0.25)
	enemy.position = Vector2(450, 80)
	enemy.size = Vector2(80, 80)
	add_child(enemy)
	var en := UiKit.label(tr("ui.enemy"), UiKit.BAD_COLOR)
	en.position = Vector2(462, 164)
	add_child(en)
	_ally_bar = _bar(Vector2(60, 200), UiKit.GOOD_COLOR)
	_enemy_bar = _bar(Vector2(400, 200), UiKit.BAD_COLOR)
	_log = UiKit.label("", Color.WHITE)
	_log.position = Vector2(60, 230)
	_log.size = Vector2(520, 60)
	_log.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_log)
	var row := UiKit.hrow()
	row.position = Vector2(VIEW_W - 170, VIEW_H - 30)
	add_child(row)
	for b in [UiKit.button(tr("ui.speed_x2"), _toggle_speed), UiKit.button(tr("ui.skip"), skip)]:
		b.custom_minimum_size = Vector2(76, 20)
		row.add_child(b)


func _bar(pos: Vector2, color: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.position = pos
	b.size = Vector2(180, 10)
	b.max_value = 1.0
	b.step = 0.001
	b.value = 1.0
	b.show_percentage = false
	b.add_theme_stylebox_override("fill", UiKit.box(color, color))
	b.add_theme_stylebox_override("background", UiKit.box(Color(0.15, 0.15, 0.2), Color(0.3, 0.3, 0.35)))
	add_child(b)
	return b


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
	_ally_bar.value = lerpf(1.0, end[0], k)
	_enemy_bar.value = lerpf(1.0, end[1], k)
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
