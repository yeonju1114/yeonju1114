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
	if MainScreenModel.summon_info(state)[Summon.NORMAL]["can"]:
		return "hint.summon"
	if not MainScreenModel.deco_choices(state).is_empty():
		return "hint.place_deco"
	var up := state.ship_upgrade_info()
	if up["error"] == GameState.OK:
		return "hint.upgrade_ready"
	if up["error"] == GameState.ERR_LOCKED_STORY:
		return "hint.boss"
	return "hint.idle"
