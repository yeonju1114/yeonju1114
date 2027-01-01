# Role: Fleet battle show for an already judged node contest (galaxy_design.md 6-2): bombard, close in, board
# Usage: var v := FleetBattleView.new(); add_child(v); v.finished.connect(cb); v.play(claim_result, state)
# Author: YeonJu / Version : 1.0
class_name FleetBattleView
extends Control

# A viewer only: the outcome was fixed at dispatch. Skip and x2 speed are always there (design.md 4-2).

signal finished

const PHASE_SEC := 3.0
const PHASES := 3
const VIEW_W := 1280
const VIEW_H := 720
const MY_FLAG := {"id": "my_flag", "style": "patch", "light": "trade", "banner": "#3fd0c0", "blocks": [["engine", 0, 0.9, 1.4, 1.8],
	["hull", 1.4, 0.5, 6.0, 2.6], ["tower", 4.0, -0.8, 1.6, 1.4], ["bow", 7.4, 0.5, 2.2, 2.6]]}
const END_MINE := {"great": 0.0, "success": 0.0, "close": 1.0, "fail": 99.0}  # how many of my ships end tilted

var outcome := "success"
var speed := 1.0
var elapsed := 0.0
var done := false
var title := ""
var mine: Array = []    # [{def (npc-style dict), row}]
var enemy: Array = []   # npc_ship defs
var siege := false      # star siege: the first enemy is the owner's flagship, drawn big
var damaged: Array = []  # indexes into mine (escorts only) that end damaged
var _font: Font
var _phase_labels: Array = []


func play(result: Dictionary, state: GameState, title_font: Font = null) -> void:
	_font = title_font
	outcome = str(result.get("outcome", "success"))
	var def: Dictionary = state.mission_defs.get(result.get("mission_id", ""), {})
	title = tr(str(def.get("name_key", ""))) + " - " + tr("ui.fleet_battle")
	mine = [{"def": MY_FLAG, "row": "back", "flag": true}]
	for i in result.get("escorts", []):
		var e: Dictionary = state.fleet[int(i)] if int(i) < state.fleet.size() else {}
		var ed: Dictionary = state.escort_defs.get(str(e.get("id", "")), {})
		if ed.is_empty():
			continue
		mine.append({"def": {"id": ed["id"], "style": "patch", "light": "trade", "banner": "#3fd0c0", "blocks": ed["blocks"]},
			"row": str(e.get("row", "front")), "index": int(i)})
	for i in result.get("damaged", []):
		damaged.append(int(i))
	var ship_id := str(def.get("npc_ship", NpcShips.FALLBACK))
	if def.get("war", false) and state.faction_defs.has(state.war_enemy()):
		ship_id = str(state.faction_defs[state.war_enemy()].get("ship", ship_id))
	siege = bool(def.get("siege", false))
	var count := GalaxyRules.SIEGE_SHIPS if siege else 3 if def.get("war", false) \
		else 1 + int(state.node_level(str(def.get("node", "")))) * FleetRules.ENEMY_SHIPS_PER_LEVEL
	for k in mini(count, 4):
		enemy.append(state.npc_defs.get(ship_id, state.npc_defs.get(NpcShips.FALLBACK, {})))
	_build()


func _build() -> void:
	size = Vector2(VIEW_W, VIEW_H)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var t := UiKit.label(title, Palette.SELECT)
	if _font != null:
		t.add_theme_font_override("font", _font)
		t.add_theme_font_size_override("font_size", 24)
	t.position = Vector2(20, 16)
	add_child(t)
	for i in PHASES:
		var l := UiKit.label(tr(["ui.fleet_phase_1", "ui.fleet_phase_2", "ui.fleet_phase_3"][i]))
		l.position = Vector2(40 + i * 250, 60)
		l.size = Vector2(230, 30)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(l)
		_phase_labels.append(l)
	var row := UiKit.hrow()
	row.position = Vector2(VIEW_W - 272, VIEW_H - 44)
	add_child(row)
	for b in [UiKit.button(tr("ui.speed_x2"), _toggle_speed), UiKit.button(tr("ui.skip"), skip)]:
		b.custom_minimum_size = Vector2(124, 28)
		row.add_child(b)


func phase() -> int:
	return clampi(int(elapsed / PHASE_SEC), 0, PHASES - 1)


func _toggle_speed() -> void:
	speed = 1.0 if speed > 1.0 else 2.0


func _process(delta: float) -> void:
	if done:
		return
	advance(delta * speed)


func advance(dt: float) -> void:
	elapsed += dt
	for i in _phase_labels.size():
		(_phase_labels[i] as Label).add_theme_color_override("font_color", UiKit.c(Palette.SELECT) if i == phase()
			else UiKit.c(Palette.TEXT_DIM))
	queue_redraw()
	if elapsed >= PHASE_SEC * PHASES:
		_finish()


func skip() -> void:
	advance(PHASE_SEC * PHASES)


func _finish() -> void:
	if done:
		return
	done = true
	queue_redraw()
	finished.emit()


func _slot(side: int, i: int, n: int, row: String) -> Rect2:
	var k := clampf(elapsed / (PHASE_SEC * PHASES), 0.0, 1.0)
	var approach := clampf((elapsed - PHASE_SEC) / PHASE_SEC, 0.0, 1.0) * 120.0
	var x := 120.0 if row == "back" else 300.0
	if side > 0:
		x = VIEW_W - x - 200.0
	x += approach * (1 if side < 0 else -1)
	var y := 140.0 + (float(i) + 0.5) * (440.0 / float(maxi(n, 1))) - 50.0
	var w := 220.0 if i == 0 and (side < 0 or siege) else 150.0
	if side > 0 and w > 200.0:
		x -= 70.0
	return Rect2(Vector2(x, y + sin(k * 6.0 + i) * 4.0), Vector2(w, 90 if w > 200 else 64))


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), UiKit.c(Palette.VOID))
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for k in 120:
		draw_circle(Vector2(rng.randf() * VIEW_W, rng.randf() * VIEW_H), rng.randf_range(0.4, 1.2), Color(1, 1, 1, 0.4))
	var p := phase()
	var win := outcome != "fail"
	var end := done or elapsed >= PHASE_SEC * (PHASES - 1)
	var my_rects: Array = []
	for i in mine.size():
		var r := _slot(-1, i, mine.size(), str(mine[i]["row"]))
		my_rects.append(r)
		var hurt := end and ((not win) or damaged.has(int(mine[i].get("index", -1))))
		NpcShipArt.draw_fit(self, r, mine[i]["def"], elapsed, false, false)
		if hurt:
			draw_rect(r.grow(-r.size.y * 0.3), Color(1, 0.4, 0.2, 0.25 + 0.15 * sin(elapsed * 9.0)))
	var en_rects: Array = []
	for i in enemy.size():
		var r := _slot(1, i, enemy.size(), "front")
		en_rects.append(r)
		var dead := end and win
		NpcShipArt.draw_fit(self, r, enemy[i], elapsed, true, false)
		if dead:
			draw_rect(r, Color(0, 0, 0, 0.45))
	if p == 0 or p == 1:  # bombard: shots from every ship, heavier from the back row
		for i in my_rects.size():
			var a: Rect2 = my_rects[i]
			var b: Rect2 = en_rects[i % maxi(en_rects.size(), 1)] if not en_rects.is_empty() else a
			var f := fmod(elapsed * 1.7 + i * 0.37, 1.0)
			var from := a.get_center() + Vector2(a.size.x * 0.4, 0)
			var to := b.get_center()
			draw_line(from, from.lerp(to, f), Color("#ffd070", 0.9), 2)
			draw_circle(from.lerp(to, f), 4, Color("#ffb050"))
		for i in en_rects.size():
			var a: Rect2 = en_rects[i]
			var b: Rect2 = my_rects[i % my_rects.size()]
			var f := fmod(elapsed * 1.4 + i * 0.53, 1.0)
			draw_line(a.get_center(), a.get_center().lerp(b.get_center(), f), Color("#ff6a5a", 0.7), 2)
	if p == 2 and not done:  # boarding flashes
		for i in 6:
			var c: Vector2 = (en_rects[i % maxi(en_rects.size(), 1)] as Rect2).get_center() if win and not en_rects.is_empty() \
				else (my_rects[i % my_rects.size()] as Rect2).get_center()
			draw_circle(c + Vector2(sin(elapsed * 5 + i) * 30, cos(elapsed * 4 + i) * 20), 8, Color(1, 0.9, 0.6, 0.5))
	if done:
		var text := tr("outcome." + outcome)
		draw_rect(Rect2(0, 600, VIEW_W, 50), Color(0, 0, 0, 0.6))
		draw_string(UiFrame.font(), Vector2(0, 634), text, HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 24, UiFrame.CREAM)
