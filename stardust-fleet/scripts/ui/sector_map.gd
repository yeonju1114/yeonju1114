# Role: Sector map on the galaxy page (galaxy_design.md 1, 8): systems, lanes, owner rings, where the ship is
# Usage: var m := SectorMap.new(); m.setup(state, "sector_1", picked_id); m.system_clicked.connect(on_pick)
# Author: YeonJu / Version : 1.0
class_name SectorMap
extends Control

signal system_clicked(system_id: String)

const STAR_COLS := {"red_dwarf": Color("#ff7050"), "yellow": Color("#ffd070"), "blue_giant": Color("#80b8ff"),
	"neutron": Color("#e8f0ff"), "black_hole": Color("#202028"), "rift": Color("#b49cf0")}
const PAD := 34.0
const HIT := 26.0
const ME := Color("#3fd0c0")

var state: GameState
var sector := ""
var picked := ""
var t := 0.0


func setup(game: GameState, sector_id: String, picked_id: String) -> void:
	state = game
	sector = sector_id
	picked = picked_id
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func point(system_id: String) -> Vector2:
	var d: Dictionary = state.galaxy["systems"].get(system_id, {})
	var p: Array = d.get("pos", [0.5, 0.5])
	return Vector2(PAD + float(p[0]) * (size.x - PAD * 2.0), PAD + float(p[1]) * (size.y - PAD * 2.0))


# System under a local point, or "".
func system_at(local: Vector2) -> String:
	for id in GalaxyRules.systems_in(state.galaxy, sector):
		if point(id).distance_to(local) <= HIT:
			return id
	return ""


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var id := system_at(e.position)
		if not id.is_empty():
			system_clicked.emit(id)
			accept_event()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#0a0e1c"))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(sector)
	for k in 70:
		draw_circle(Vector2(rng.randf() * size.x, rng.randf() * size.y), rng.randf_range(0.4, 1.1), Color(1, 1, 1, rng.randf_range(0.1, 0.5)))
	if state == null or state.galaxy.is_empty():
		return
	var open := state.sector_open(sector)
	var ids := GalaxyRules.systems_in(state.galaxy, sector)
	var font := UiFrame.font()
	for id in ids:  # lanes (once per pair), gate lanes to other sectors go to the edge
		for to in GalaxyRules.neighbors(state.galaxy, id):
			if ids.has(to):
				if str(id) < str(to):
					draw_dashed_line(point(id), point(to), Color(0.6, 0.7, 0.9, 0.4 if open else 0.15), 2, 7)
			else:
				var a := point(id)
				var other: Dictionary = state.galaxy["systems"].get(to, {})
				var out_dir := Vector2(1, 0) if int(str(other.get("sector", "sector_0")).trim_prefix("sector_")) > \
					int(sector.trim_prefix("sector_")) else Vector2(-1, 0)
				var b := Vector2(size.x - 6 if out_dir.x > 0 else 6, a.y)
				draw_dashed_line(a, b, Color(UiFrame.GOLD, 0.6), 2, 5)
				draw_arc(b - out_dir * 12, 8, 0, TAU, 16, UiFrame.GOLD, 2)
				var sname := tr(str(state.galaxy["sectors"].get(other.get("sector", ""), {}).get("name_key", "")))
				if out_dir.x > 0:
					draw_string(font, Vector2(0, a.y + 26), sname, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 6, 12, UiFrame.GOLD)
				else:
					draw_string(font, Vector2(6, a.y + 26), sname, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UiFrame.GOLD)
	for id in ids:
		var d: Dictionary = state.galaxy["systems"][id]
		var p := point(id)
		var owner := state.system_owner(id)
		var ring: Color = Color(state.faction_defs.get(owner, {}).get("color", "#5a6070"))
		var a := 1.0 if open else 0.35
		draw_arc(p, 18, 0, TAU, 32, Color(ring, a), 3)
		var sc: Color = STAR_COLS.get(str(d.get("star", "yellow")), Color.WHITE)
		if str(d.get("star", "")) == "black_hole":
			draw_circle(p, 9, Color.BLACK)
			draw_arc(p, 12, t, t + 4.5, 20, Color("#b49cf0", a), 2)
		else:
			for k in 3:
				draw_circle(p, 13.0 - k * 3.0, Color(sc, (0.12 + k * 0.1) * a))
			draw_circle(p, 6, Color(sc, a))
		if id == picked:
			draw_arc(p, 24, 0, TAU, 40, UiFrame.GOLD, 2)
		if state.is_manager(id):  # galaxy_design.md 5: my colour on the map
			draw_arc(p, 14, 0, TAU, 28, Color(ME, a), 3)
			draw_colored_polygon(PackedVector2Array([p + Vector2(-18, -30), p + Vector2(-8, -26), p + Vector2(-18, -22)]), ME)
			draw_line(p + Vector2(-18, -30), p + Vector2(-18, -16), ME, 2)
		elif state.has_pact(id):
			draw_dashed_line(p + Vector2(-16, -26), p + Vector2(16, -26), Color(ME, a), 2, 3)
		if not state.war.is_empty() and str(state.war["sys"]) == id:  # galaxy_design.md 6-3: war marker
			var wc := Color("#ff5a4a", a)
			draw_line(p + Vector2(10, -30), p + Vector2(22, -18), wc, 3)
			draw_line(p + Vector2(22, -30), p + Vector2(10, -18), wc, 3)
		if state.key_system(state.system_chapter(id)) == id and _boss_locked(id):  # galaxy_extras_design.md 3: key lock
			var lc := Color(UiFrame.GOLD, a)
			draw_arc(p + Vector2(-22, -26), 4.0, PI, TAU, 8, lc, 2.0)
			draw_rect(Rect2(p + Vector2(-27, -26), Vector2(10, 8)), lc)
		var ctl := state.control_of(id)
		if ctl > 0:
			draw_string(font, p + Vector2(-60, 48), "%d%%" % ctl, HORIZONTAL_ALIGNMENT_CENTER, 120, 12, Color(ME, a))
		var n := state.missions_at(id).size()
		for k in mini(n, 3):
			draw_rect(Rect2(p + Vector2(14 + k * 7, -24), Vector2(5, 5)), Color("#e0b040", a))
		draw_string(font, p + Vector2(-60, 34), tr(str(d.get("name_key", id))), HORIZONTAL_ALIGNMENT_CENTER, 120, 14,
			Color(UiFrame.CREAM, a))
	if not open:
		draw_string(font, Vector2(0, size.y * 0.5), tr("ui.galaxy_locked"), HORIZONTAL_ALIGNMENT_CENTER, size.x, 18, UiFrame.CREAM)
		return
	var here := state.current_system()
	if ids.has(here):
		var hp := point(here) + Vector2(-30, 0)
		if state.traveling() and ids.has(state.travel_target()):
			var total := float(GalaxyRules.TRAVEL_SEC)
			var left := float(int(state.progress.get("arrive_unix", 0)) - Time.get_unix_time_from_system())
			var k := clampf(1.0 - left / total, 0.0, 1.0)
			hp = point(here).lerp(point(state.travel_target()), k)
			draw_line(point(here), point(state.travel_target()), Color(ME, 0.6), 2)
		var dir := Vector2(1, 0)
		draw_colored_polygon(PackedVector2Array([hp + dir * 9, hp - dir * 6 + Vector2(0, -6), hp - dir * 6 + Vector2(0, 6)]), ME)


func _boss_locked(system_id: String) -> bool:
	for mid in state.mission_defs:
		var d: Dictionary = state.mission_defs[mid]
		if str(d.get("type", "")) == "boss" and str(d.get("system", "")) == system_id:
			return state.boss_locked(d)
	return false
