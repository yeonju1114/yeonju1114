# Role: Module (room) production per second, v1.1 formula (docs/MODULE_SPECS.md section 2-2)
# Usage: var per_sec := ModuleProduction.calc_per_sec(base, module, crews, style_bonus, ambience_bonus)
# Author: YeonJu / Version : 1.0
class_name ModuleProduction
extends RefCounted

# NEEDS CONFIRMATION: all numbers are initial proposals, tune in prototype.
const GRADE_EFFICIENCY := {1: 0.05, 2: 0.10, 3: 0.20, 4: 0.40, 5: 0.80}
const ROLE_MATCH_FACTOR := 1.5
const ROLE_MISMATCH_FACTOR := 0.5
const LEVEL_BONUS_PER_LEVEL := 0.02
const LEVEL_BONUS_PER_MODULE_LEVEL := 0.25
const SYNERGY_MIN_SAME_RACE := 3
const SYNERGY_BONUS := 0.15


# module: {main_role: String, level: int, slots_by_level: Array}  (module.json fields + instance level)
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


# Levels below 1 are treated as level 1.
static func level_bonus(module_level: int) -> float:
	return 1.0 + LEVEL_BONUS_PER_MODULE_LEVEL * float(maxi(module_level, 1) - 1)


# Uses slots_by_level[level - 1]; levels beyond the table use the last entry.
static func slots_for_level(slots_by_level: Array, module_level: int) -> int:
	if slots_by_level.is_empty():
		return 0
	var idx: int = clampi(module_level - 1, 0, slots_by_level.size() - 1)
	return int(slots_by_level[idx])


# style_bonus / ambience_bonus are precomputed (and capped) by the Ambience module.
# Only the first `slots` crews are counted.
static func calc_multiplier(module: Dictionary, crews: Array, style_bonus: float = 0.0, ambience_bonus: float = 0.0) -> float:
	var module_level: int = int(module.get("level", 1))
	var slots: int = slots_for_level(module.get("slots_by_level", []), module_level)
	var active: Array = crews.slice(0, slots)
	var main_role: String = str(module.get("main_role", ""))
	var crew_sum := 0.0
	for c in active:
		crew_sum += crew_bonus(c, main_role)
	return level_bonus(module_level) * (1.0 + crew_sum) * (1.0 + style_bonus) \
		* race_synergy(active) * (1.0 + ambience_bonus)


static func calc_per_sec(base: BigNum, module: Dictionary, crews: Array, style_bonus: float = 0.0, ambience_bonus: float = 0.0) -> BigNum:
	return base.mul_float(calc_multiplier(module, crews, style_bonus, ambience_bonus))
