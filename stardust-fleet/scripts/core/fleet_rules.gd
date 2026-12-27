# Role: Fleet rules (galaxy_design.md 6): escort slots per ship tier, counters, rows, fleet power, 4-step fleet judgement
# Usage: FleetRules.fleet_power(crew_power, [{def, row}], "assault"); FleetRules.judge(chance, roll)
# Author: YeonJu / Version : 1.0
class_name FleetRules
extends RefCounted

# Static rules only; GameState keeps the owned escorts (save field "fleet"). Ships are never lost: damage + repair.
# BETA DEFAULT: every number is an initial proposal to tune.

const KINDS := ["artillery", "guard", "assault"]
const BEATS := {"artillery": "guard", "guard": "assault", "assault": "artillery"}
const COUNTER_UP := 1.25
const COUNTER_DOWN := 0.8
const ROW_BONUS := 1.10
const BEST_ROW := {"artillery": "back", "guard": "front", "assault": "front"}
const SLOTS_BY_TIER := [0, 1, 1, 2, 2, 3, 3, 4]   # ship tier 1..8
const FACTION_KIND := {"union": "guard", "colony": "guard", "authority": "guard", "company": "artillery", "rift": "artillery",
	"raven": "assault", "pirate": "assault", "none": "assault"}
const CLOSE_SHARE := 0.75        # success rolls past 75% of the chance are a close win
const OUTCOME_CLOSE := "close"
const REPAIR_COST_PER_MIN := 5.0  # scrap per minute left
const ENEMY_SHIPS_PER_LEVEL := 1  # show only: enemy ships = 1 + node level


static func slots(tier: int) -> int:
	return SLOTS_BY_TIER[clampi(tier, 1, SLOTS_BY_TIER.size()) - 1]


static func faction_kind(faction: String) -> String:
	return str(FACTION_KIND.get(faction, "assault"))


static func counter_mult(kind: String, enemy_kind: String) -> float:
	if BEATS.get(kind, "") == enemy_kind:
		return COUNTER_UP
	if BEATS.get(enemy_kind, "") == kind:
		return COUNTER_DOWN
	return 1.0


static func escort_power(def: Dictionary, row: String, enemy_kind: String) -> float:
	var kind := str(def.get("kind", ""))
	var p := float(def.get("power", 0.0)) * counter_mult(kind, enemy_kind)
	if BEST_ROW.get(kind, "") == row:
		p *= ROW_BONUS
	return p


# escorts: [{def: escort.json entry, row: "front" | "back"}]
static func escorts_power(escorts: Array, enemy_kind: String) -> float:
	var total := 0.0
	for e in escorts:
		total += escort_power(e["def"], str(e.get("row", "front")), enemy_kind)
	return total


# Same chance split as MissionRules.judge, with the top of the success band read as a close win.
static func judge(chance: float, roll: float) -> String:
	var o := MissionRules.judge(chance, roll)
	if o == MissionRules.OUTCOME_SUCCESS and roll >= chance * CLOSE_SHARE:
		return OUTCOME_CLOSE
	return o


# How many of the sent escorts come back damaged.
static func damaged_count(outcome: String, sent: int) -> int:
	match outcome:
		OUTCOME_CLOSE:
			return mini(1, sent)
		MissionRules.OUTCOME_FAIL:
			return sent
	return 0


static func repair_cost(seconds_left: int) -> Dictionary:
	return {"scrap": ceil(float(maxi(seconds_left, 0)) / 60.0) * REPAIR_COST_PER_MIN}
