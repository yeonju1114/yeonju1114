# Role: Picks the next tip line for Mochi (ship AI) from the game state
# Usage: var key := HintModel.hint_key(state, now_unix)
# Author: YeonJu / Version : 1.0
class_name HintModel
extends RefCounted

# First matching rule wins; keys are UI text keys (hint.*).


static func hint_key(state: GameState, now_unix: int) -> String:
	var ids := state.layout.instance_ids()
	if ids.is_empty():
		return "hint.build_first"
	if not state.ready_missions(now_unix).is_empty():
		return "hint.mission_ready"
	var idle := 0
	for crew_id in state.crew_roster.ids():
		if state.crew_status(crew_id) == "idle":
			idle += 1
	if idle > 0 and not state.missions.queue.is_empty() and state.missions.active.is_empty():
		return "hint.send_mission"
	if idle > 0:
		return "hint.assign_crew"
	if _hull_full(state) and _can_grow(state):
		return "hint.build_hull"
	if MainScreenModel.summon_info(state)[Summon.NORMAL]["can"]:
		return "hint.summon"
	if not MainScreenModel.deco_choices(state).is_empty():
		return "hint.place_deco"
	var up := state.ship_upgrade_info()
	if up["error"] == GameState.OK:
		return "hint.upgrade_ready"
	if up["error"] == GameState.ERR_LOCKED_STORY:
		return "hint.boss"
	if state.abyss_open() and state.can_abyss(now_unix) == GameState.OK:
		return "hint.abyss"
	if state.ending_kind() != "":   # Mochi's lines after an ending: six per ending, changing every 10 min
		return "hint.end.%s.%d" % [state.ending_kind(), posmod(now_unix / 600, 6) + 1]
	return "hint.idle"


# Every built hull cell already has a room on it.
static func _hull_full(state: GameState) -> bool:
	for cell in state.layout.hull_cells():
		if MainScreenModel.cell_owner(state, cell.x, cell.y) == 0:
			return false
	return true


# Some frame cell can be built now and the player can pay for it.
static func _can_grow(state: GameState) -> bool:
	for row in state.layout.rows:
		for col in state.layout.cols:
			if MainScreenModel.hull_info(state, col, row)["error"] == GameState.OK:
				return true
	return false
