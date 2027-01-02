# Role: Expedition rules: queue limits, crew power, judgement, rewards and exp (docs/MODULE_SPECS.md section 12)
# Usage: var chance := MissionRules.success_chance(MissionRules.party_power(crew, "explore"), 10.0)
# Author: YeonJu / Version : 1.0
class_name MissionRules
extends RefCounted

# Static rules only; GameState dispatches and claims (judgement first, show later: design.md 4-2).
# BETA DEFAULT (docs/BETA.md): every value below is an initial proposal to tune.

const QUEUE_MAX := 3
const PARTY_MAX := 4
const SPAWN_SEC := 120
const CURRENT_CHAPTER_WEIGHT := 3  # queue picks missions of the current chapter more often
const GRADE_POWER := [10.0, 20.0, 40.0, 80.0, 160.0]
const LEVEL_POWER_PER_LEVEL := 0.02
const ROLE_MATCH := 1.5
const ROLE_FOR_TYPE := {
	"explore": "explore", "ruins": "explore", "defense": "combat", "boss": "combat",
	"escort": "trade", "rescue": "repair",
}
const CHANCE_BASE := 0.25
const CHANCE_PER_RATIO := 0.5
const CHANCE_MIN := 0.05
const CHANCE_MAX := 0.95
const GREAT_SHARE := 0.25   # part of the success chance that is a great success
const OUTCOME_GREAT := "great"
const OUTCOME_SUCCESS := "success"
const OUTCOME_FAIL := "fail"
const REWARD_MULT := {OUTCOME_GREAT: 1.5, OUTCOME_SUCCESS: 1.0, OUTCOME_FAIL: 0.2, "close": 0.8}
const EXP_MULT := {OUTCOME_GREAT: 1.5, OUTCOME_SUCCESS: 1.0, OUTCOME_FAIL: 0.5, "close": 1.0}
const CURRENCY_IDS := ["route_coin", "signal_coin", "war_medal", "dark_matter"]


# crew_def: crew.json entry (grade, role).
static func crew_power(crew_def: Dictionary, level: int, mission_type: String) -> float:
	var grade := clampi(int(crew_def.get("grade", 1)), 1, 5)
	var p: float = GRADE_POWER[grade - 1] * (1.0 + LEVEL_POWER_PER_LEVEL * float(maxi(level, 1) - 1))
	if str(crew_def.get("role", "")) == str(ROLE_FOR_TYPE.get(mission_type, "")):
		p *= ROLE_MATCH
	return p


# party: [{def: crew.json entry, level, gear (optional power bonus from equipment, 0.1 = +10%)}]
static func party_power(party: Array, mission_type: String) -> float:
	var total := 0.0
	for m in party:
		total += crew_power(m["def"], int(m["level"]), mission_type) * (1.0 + float(m.get("gear", 0.0)))
	return total


static func success_chance(power: float, difficulty: float) -> float:
	if difficulty <= 0.0:
		return CHANCE_MAX
	return clampf(CHANCE_BASE + CHANCE_PER_RATIO * power / difficulty, CHANCE_MIN, CHANCE_MAX)


# roll in [0, 1)
static func judge(chance: float, roll: float) -> String:
	if roll < chance * GREAT_SHARE:
		return OUTCOME_GREAT
	if roll < chance:
		return OUTCOME_SUCCESS
	return OUTCOME_FAIL


# {resources: {id: float}, currencies: {id: int}, story_flag: String}; story flag only on success.
static func rewards(mission_def: Dictionary, outcome: String) -> Dictionary:
	var mult: float = REWARD_MULT.get(outcome, 0.0)
	var res := {}
	var cur := {}
	var src: Dictionary = mission_def.get("rewards", {})
	for id in src:
		if id == "story_flag":
			continue
		if CURRENCY_IDS.has(id):
			var n := int(floor(float(src[id]) * mult))
			if n > 0:
				cur[str(id)] = n
		else:
			var v := float(src[id]) * mult
			if v > 0.0:
				res[str(id)] = v
	var flag := ""
	if outcome != OUTCOME_FAIL:
		flag = str(src.get("story_flag", ""))
	return {"resources": res, "currencies": cur, "story_flag": flag}


static func exp_gain(mission_def: Dictionary, outcome: String) -> int:
	return maxi(1, int(round(float(mission_def.get("difficulty", 1)) * float(EXP_MULT.get(outcome, 0.5)))))
