# Role: Expedition mission progress (queue, missions under way, clear records, story flags), saved in save version 2 (docs/MODULE_SPECS.md section 10)
# Usage: var ml := MissionLog.new(); ml.start("mission_ch1_salvage", ["crew_human_001"], now, now + 60)
# Author: YeonJu / Version : 1.0
class_name MissionLog
extends RefCounted

# Data only: judgement, rewards and crew placement are done by the caller.
# A crew on a mission must also be placed on EXPEDITION in ShipLayout (exclusive rule);
# validate() checks this. Mission defs are not needed: end_unix is stored, so loading
# does not depend on mission.json.
# NEEDS CONFIRMATION: queue size (design.md: up to 3), crew per mission (up to 4) and the
# judgement formula are not enforced here; only the data shape is saved.

const OK := 0
const ERR_BAD_MISSION := 1   # empty id, no crew, end before start or bad outcome
const ERR_CREW_BUSY := 2     # crew already on another mission (or listed twice)
const ERR_NOT_OWNED := 3     # crew not in the roster
const ERR_NOT_ON_EXPEDITION := 4  # crew not placed on EXPEDITION in the layout
const ERR_NO_MISSION := 5

# "" = not judged yet; the others follow design.md 4-2 (great success / success / failure).
const OUTCOMES := ["", "great", "success", "fail", "close"]  # close = narrow fleet win (galaxy_design.md 6-2)

var queue: Array = []        # available mission ids, oldest first
var active: Array = []       # {mission_id, crew: Array, start_unix, end_unix, outcome}
var _cleared := {}           # mission_id -> clear count
var _story_flags := {}       # flag -> true


func add_to_queue(mission_id: String) -> int:
	if mission_id.is_empty():
		return ERR_BAD_MISSION
	queue.append(mission_id)
	return OK


# Records a mission under way. Does not touch the queue or the layout.
func start(mission_id: String, crew_ids: Array, start_unix: int, end_unix: int) -> int:
	var entry := {"mission_id": mission_id, "crew": crew_ids.duplicate(), "start_unix": start_unix,
		"end_unix": end_unix, "outcome": ""}
	var err := _check_entry(entry)
	if err != OK:
		return err
	var busy := busy_crew()
	for crew_id in crew_ids:
		if busy.has(crew_id):
			return ERR_CREW_BUSY
	active.append(entry)
	return OK


func set_outcome(index: int, outcome: String) -> int:
	if index < 0 or index >= active.size():
		return ERR_NO_MISSION
	if not OUTCOMES.has(outcome):
		return ERR_BAD_MISSION
	active[index]["outcome"] = outcome
	return OK


# Removes and returns the mission entry (empty if the index is wrong).
func finish(index: int) -> Dictionary:
	if index < 0 or index >= active.size():
		return {}
	var entry: Dictionary = active[index]
	active.remove_at(index)
	return entry


# crew_id -> index of the active mission it is on.
func busy_crew() -> Dictionary:
	var result := {}
	for i in active.size():
		for crew_id in active[i]["crew"]:
			result[crew_id] = i
	return result


func record_clear(mission_id: String) -> void:
	_cleared[mission_id] = clear_count(mission_id) + 1


func clear_count(mission_id: String) -> int:
	return int(_cleared.get(mission_id, 0))


func add_story_flag(flag: String) -> void:
	if not flag.is_empty():
		_story_flags[flag] = true


func has_story_flag(flag: String) -> bool:
	return _story_flags.has(flag)


# Cross-checks with the roster and layout. Crew on expedition without a mission are
# allowed (save version 1 could hold them).
func validate(roster: CrewRoster, layout: ShipLayout) -> int:
	var seen := {}
	for entry in active:
		var err := _check_entry(entry)
		if err != OK:
			return err
		for crew_id in entry["crew"]:
			if seen.has(crew_id):
				return ERR_CREW_BUSY
			seen[crew_id] = true
			if not roster.has(crew_id):
				return ERR_NOT_OWNED
			if layout.crew_location(crew_id) != ShipLayout.EXPEDITION:
				return ERR_NOT_ON_EXPEDITION
	return OK


static func _check_entry(entry: Dictionary) -> int:
	if str(entry["mission_id"]).is_empty() or entry["crew"].is_empty() \
			or int(entry["end_unix"]) < int(entry["start_unix"]) or not OUTCOMES.has(entry["outcome"]):
		return ERR_BAD_MISSION
	var seen := {}
	for crew_id in entry["crew"]:
		if str(crew_id).is_empty() or seen.has(crew_id):
			return ERR_BAD_MISSION
		seen[crew_id] = true
	return OK


func to_dict() -> Dictionary:
	var flags: Array = _story_flags.keys()
	flags.sort()
	return {"queue": queue.duplicate(), "active": active.duplicate(true), "cleared": _cleared.duplicate(),
		"story_flags": flags}


# Returns null on a missing section or a malformed entry (shape only; use validate() for rules).
static func from_dict(d) -> MissionLog:
	if not JsonCheck.is_dict(d):
		return null
	for key in ["queue", "active", "story_flags"]:
		if not JsonCheck.is_array(d.get(key)):
			return null
	if not JsonCheck.is_dict(d.get("cleared")):
		return null
	var ml := MissionLog.new()
	for mission_id in d["queue"]:
		if not JsonCheck.text(mission_id):
			return null
		ml.queue.append(str(mission_id))
	for e in d["active"]:
		if not JsonCheck.is_dict(e) or not JsonCheck.text(e.get("mission_id")) or not JsonCheck.is_array(e.get("crew")) \
				or not JsonCheck.whole(e.get("start_unix"), 0) or not JsonCheck.whole(e.get("end_unix"), 0) \
				or typeof(e.get("outcome")) != TYPE_STRING:
			return null
		var crew: Array = []
		for crew_id in e["crew"]:
			if not JsonCheck.text(crew_id):
				return null
			crew.append(str(crew_id))
		ml.active.append({"mission_id": str(e["mission_id"]), "crew": crew, "start_unix": int(e["start_unix"]),
			"end_unix": int(e["end_unix"]), "outcome": str(e["outcome"])})
	for mission_id in d["cleared"]:
		if not JsonCheck.text(mission_id) or not JsonCheck.whole(d["cleared"][mission_id], 1):
			return null
		ml._cleared[str(mission_id)] = int(d["cleared"][mission_id])
	for flag in d["story_flags"]:
		if not JsonCheck.text(flag):
			return null
		ml._story_flags[str(flag)] = true
	return ml
