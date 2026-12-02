# Role: Colony production per second with crew efficiency (reference implementation)
# Usage: var per_sec := ColonyProduction.calc_per_sec(base, colony, crews)
# Author: YeonJu / Version : 1.0
class_name ColonyProduction
extends RefCounted

# NEEDS CONFIRMATION: all numbers are initial proposals, tune in prototype.
const GRADE_EFFICIENCY := {1: 0.05, 2: 0.10, 3: 0.20, 4: 0.40, 5: 0.80}
const ROLE_MATCH_FACTOR := 1.5
const ROLE_MISMATCH_FACTOR := 0.5
const LEVEL_BONUS_PER_LEVEL := 0.02
const SYNERGY_MIN_SAME_RACE := 3
const SYNERGY_BONUS := 0.15


# colony: {main_role: String, slots: int, race_affinity: Dictionary, facility_multiplier: float}
# crew:   {grade: int, race: String, role: String, level: int}
static func crew_bonus(crew: Dictionary, main_role: String) -> float:
	var grade: int = int(crew.get("grade", 1))
	var level: int = maxi(int(crew.get("level", 1)), 1)
	var base: float = float(GRADE_EFFICIENCY.get(grade, 0.0))
	var role_factor: float = ROLE_MATCH_FACTOR if crew.get("role", "") == main_role else ROLE_MISMATCH_FACTOR
	var level_factor: float = 1.0 + LEVEL_BONUS_PER_LEVEL * float(level - 1)
	return base * role_factor * level_factor


static func race_synergy(crews: Array) -> float:
	var counts := {}
	for c in crews:
		var race: String = str(c.get("race", ""))
		counts[race] = int(counts.get(race, 0)) + 1
	for race in counts:
		if int(counts[race]) >= SYNERGY_MIN_SAME_RACE:
			return 1.0 + SYNERGY_BONUS
	return 1.0


static func planet_affinity(colony: Dictionary, crews: Array) -> float:
	if crews.is_empty():
		return 1.0
	var affinity: Dictionary = colony.get("race_affinity", {})
	var total := 0.0
	for c in crews:
		total += float(affinity.get(str(c.get("race", "")), 1.0))
	return total / float(crews.size())


# Only the first `slots` crews are counted.
static func calc_multiplier(colony: Dictionary, crews: Array) -> float:
	var slots: int = int(colony.get("slots", 0))
	var active: Array = crews.slice(0, slots)
	var main_role: String = str(colony.get("main_role", ""))
	var crew_sum := 0.0
	for c in active:
		crew_sum += crew_bonus(c, main_role)
	var facility: float = float(colony.get("facility_multiplier", 1.0))
	return facility * (1.0 + crew_sum) * planet_affinity(colony, active) * race_synergy(active)


static func calc_per_sec(base: BigNum, colony: Dictionary, crews: Array) -> BigNum:
	return base.mul_float(calc_multiplier(colony, crews))
