# Role: Owned crew and their level / experience, saved in save version 2 (docs/MODULE_SPECS.md section 10)
# Usage: var roster := CrewRoster.new(); roster.add("crew_human_001"); roster.level("crew_human_001")
# Author: YeonJu / Version : 1.0
class_name CrewRoster
extends RefCounted

# Stateful container. Crew definitions (data/crew.json) are not needed here: an owned
# crew id with no definition is kept and skipped by production (GameState).

const START_LEVEL := 1
const MAX_LEVEL := 50  # design.md section 4-1 (initial proposal)
# BETA DEFAULT (docs/BETA.md): exp needed for level L -> L+1 = EXP_PER_LEVEL * L.
# exp is the progress inside the current level (0 at MAX_LEVEL).
const EXP_PER_LEVEL := 20
# Duplicates are refused here; Summon turns them into awakening shards (Inventory currency).

var _crew := {}  # crew_id -> {level, exp}


# Returns false if the crew is already owned.
func add(crew_id: String) -> bool:
	if crew_id.is_empty() or _crew.has(crew_id):
		return false
	_crew[crew_id] = {"level": START_LEVEL, "exp": 0}
	return true


func has(crew_id: String) -> bool:
	return _crew.has(crew_id)


# START_LEVEL for crew that is not owned.
func level(crew_id: String) -> int:
	return int(_crew[crew_id]["level"]) if _crew.has(crew_id) else START_LEVEL


func get_exp(crew_id: String) -> int:
	return int(_crew[crew_id]["exp"]) if _crew.has(crew_id) else 0


static func exp_to_next(current_level: int) -> int:
	return EXP_PER_LEVEL * maxi(current_level, START_LEVEL)


# Adds exp and levels up as far as it goes. Returns the number of levels gained (0 if not owned).
func add_exp(crew_id: String, amount: int) -> int:
	if not _crew.has(crew_id) or amount <= 0:
		return 0
	var lv: int = int(_crew[crew_id]["level"])
	var ex: int = int(_crew[crew_id]["exp"]) + amount
	var gained := 0
	while lv < MAX_LEVEL and ex >= exp_to_next(lv):
		ex -= exp_to_next(lv)
		lv += 1
		gained += 1
	if lv >= MAX_LEVEL:
		ex = 0
	_crew[crew_id] = {"level": lv, "exp": ex}
	return gained


# Level is clamped to [START_LEVEL, MAX_LEVEL], exp to >= 0. Returns false if not owned.
func set_progress(crew_id: String, new_level: int, new_exp: int) -> bool:
	if not _crew.has(crew_id):
		return false
	_crew[crew_id] = {"level": clampi(new_level, START_LEVEL, MAX_LEVEL), "exp": maxi(new_exp, 0)}
	return true


# Owned crew ids, sorted.
func ids() -> Array:
	var result: Array = _crew.keys()
	result.sort()
	return result


func size() -> int:
	return _crew.size()


# True if every crew placed in the layout (rooms or expedition) is owned.
func covers_layout(layout: ShipLayout) -> bool:
	for crew_id in layout.assigned_crew():
		if not _crew.has(crew_id):
			return false
	return true


func to_dict() -> Dictionary:
	var crew: Array = []
	for crew_id in ids():
		crew.append({"crew_id": crew_id, "level": _crew[crew_id]["level"], "exp": _crew[crew_id]["exp"]})
	return {"crew": crew}


# Returns null on a malformed entry, a duplicate id or a level outside [1, MAX_LEVEL].
static func from_dict(d) -> CrewRoster:
	if not JsonCheck.is_dict(d) or not JsonCheck.is_array(d.get("crew")):
		return null
	var roster := CrewRoster.new()
	for e in d["crew"]:
		if not JsonCheck.is_dict(e) or not JsonCheck.text(e.get("crew_id")) \
				or not JsonCheck.whole(e.get("level"), START_LEVEL, MAX_LEVEL) or not JsonCheck.whole(e.get("exp"), 0):
			return null
		var crew_id: String = e["crew_id"]
		if roster._crew.has(crew_id):
			return null
		roster._crew[crew_id] = {"level": int(e["level"]), "exp": int(e["exp"])}
	return roster


# Save version 1 had no roster: every crew placed in the layout becomes owned at START_LEVEL.
static func from_layout(layout: ShipLayout) -> CrewRoster:
	var roster := CrewRoster.new()
	for crew_id in layout.assigned_crew():
		roster.add(crew_id)
	return roster
