# Role: Developer screenshot run: shows each tab and saves PNGs, then quits (no effect in normal play)
# Usage: godot --path . -- --shot-dir=/tmp/shots   (with a display; add --save-dir=user://shot/ to keep the real save)
# Author: YeonJu / Version : 1.0
extends Node

const STEP_SEC := 0.6

var out_dir := ""
var _steps: Array = []
var _wait := 1.5


var demo := false  # --shot-demo: build a few rooms first so the shots show a played ship


func _ready() -> void:
	_steps = [["ship", Vector2i(-1, -1)], ["ship", Vector2i(0, 0)], ["crew", null], ["mission", null],
		["summon", null], ["shop", null], ["battle", null]]


# Plays a few early moves on the (throwaway) shot save.
func _setup_demo(screen: Node) -> void:
	var g: GameState = screen.state
	g.resources["scrap"] = BigNum.from_float(400.0)
	g.build_module("module_scrap_yard", 0, 0)
	g.build_module("module_crew_quarters", 2, 0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	g.summon(Summon.NORMAL, rng)
	g.summon(Summon.NORMAL, rng)
	var yard: int = g.layout.instance_ids()[0]
	g.assign_crew("crew_human_001", yard)
	g.place_decoration(g.layout.instance_ids()[1], 0, "deco_plant_01")
	screen.select_mission(0)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	var screen := get_tree().current_scene
	if screen == null or not screen.has_method("show_tab"):
		return
	if _steps.is_empty():
		get_tree().quit()
		return
	if demo:
		demo = false
		_setup_demo(screen)
	var step: Array = _steps.pop_front()
	if step[0] == "battle":
		var r := {"mission_id": "mission_ch1_patrol", "outcome": "success", "crew": screen.state.crew_roster.ids()}
		screen._play_battle(r)
		_wait = 99.0
		await get_tree().create_timer(1.2).timeout
		_wait = 0.0
	else:
		screen.show_tab(step[0])
	if step[0] == "ship" and step[1] != null and step[1].x >= 0:
		screen.select_cell(step[1].x, step[1].y)
	if step[0] == "mission" and screen.selected_queue < 0 and not screen.state.missions.queue.is_empty():
		screen.select_mission(0)
		if not screen.state.crew_roster.ids().is_empty():
			screen.toggle_party(screen.state.crew_roster.ids()[0])
	_wait = STEP_SEC
	await get_tree().process_frame
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	var name := "%02d_%s.png" % [7 - _steps.size(), step[0]]
	img.save_png(out_dir.path_join(name))
	print("SHOT ", out_dir.path_join(name))
