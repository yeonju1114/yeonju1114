# Role: Auto battle show for an already judged expedition result (design.md 4-2: judgement first, show later)
# Usage: var v := BattleView.new(); add_child(v); v.finished.connect(cb); v.play(claim_result, state)
# Author: YeonJu / Version : 1.0
extends Control

# A viewer only: HP bars move toward an end state that matches the outcome.
# Skip and x2 speed are always available (design.md 4-2).

signal finished

const DURATION := 4.0
const HIT_EVERY := 0.35
const VIEW_W := 1280  # art_design.md 6-2 base
const VIEW_H := 720
const OFS := Vector2(160, 90)  # 960x540 stage centered in the 1280x720 view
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
	_build(tr(str(def.get("name_key", ""))), state, result.get("crew", []), NpcShips.for_mission(def))


func _build(title: String, state: GameState, crew: Array, enemy_id: String = NpcShips.FALLBACK) -> void:
	size = Vector2(VIEW_W, VIEW_H)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = UiKit.c(Palette.VOID)
	bg.size = Vector2(VIEW_W, VIEW_H)
	add_child(bg)
	var t := UiKit.label(title + " - " + tr("ui.battle"), Palette.SELECT)
	if _title_font != null:
		t.add_theme_font_override("font", _title_font)
		t.add_theme_font_size_override("font_size", 24)
	t.position = Vector2(20, 16)
	add_child(t)
	for i in crew.size():
		var cd: Dictionary = state.crew_defs.get(crew[i], {})
		var r := CrewSprite.figure(cd, 80, 120, hash(crew[i]), 40)
		r.look["mode"] = "sortie"  # helmets and drawn weapons in battle (character_design.md 5-3)
		r.look["gear"] = CrewArt.gear_look(state.outfit.equipped(crew[i]), state.item_defs)
		r.walk = false
		r.facing = 1
		r.art_scale = 2.0  # 5-head bodies are shorter (character_design.md 4-6)
		r.position = OFS + Vector2(120 + (i % 2) * 110, 80 + (i / 2) * 150)
		add_child(r)
		var n := UiKit.label(_ally_names[i])
		n.add_theme_color_override("font_color", UiKit.grade_color(int(cd.get("grade", 1))))
		n.position = Vector2(r.position.x, r.position.y + 122)
		add_child(n)
	# enemy: the mission's faction ship facing the crew (ship_design.md 10-4)
	var enemy_def: Dictionary = state.npc_defs.get(enemy_id, {})
	var enemy := NpcShipView.new()
	enemy.position = OFS + Vector2(560, 60)
	enemy.size = Vector2(360, 220)
	enemy.setup_ship(enemy_def, true)
	enemy.set_meta("npc_ship", enemy_id)
	add_child(enemy)
	var en := UiKit.label(tr(str(enemy_def.get("name_key", "ui.enemy"))), Palette.WARN)
	en.position = OFS + Vector2(640, 290)
	add_child(en)
	_ally_bar = _bar(OFS + Vector2(80, 400), UiKit.c(Palette.OK))
	_enemy_bar = _bar(OFS + Vector2(600, 400), UiKit.c(Palette.WARN))
	_log = UiKit.label("")
	_log.position = OFS + Vector2(80, 424)
	_log.size = Vector2(800, 56)
	_log.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_log)
	var row := UiKit.hrow()
	row.position = Vector2(VIEW_W - 272, VIEW_H - 44)
	add_child(row)
	for b in [UiKit.button(tr("ui.speed_x2"), _toggle_speed), UiKit.button(tr("ui.skip"), skip)]:
		b.custom_minimum_size = Vector2(124, 28)
		row.add_child(b)


const BAR_W := 280.0


# Background strip plus a fill rect whose width shows the HP ratio.
func _bar(pos: Vector2, color: Color) -> ColorRect:
	var back := ColorRect.new()
	back.position = pos - Vector2(2, 2)
	back.size = Vector2(BAR_W + 4, 16)
	back.color = UiKit.c(Palette.OUTLINE)
	add_child(back)
	var fill := ColorRect.new()
	fill.position = pos
	fill.size = Vector2(BAR_W, 12)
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
