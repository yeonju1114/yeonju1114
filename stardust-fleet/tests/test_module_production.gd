# Role: Unit tests for ModuleProduction (formula in docs/MODULE_SPECS.md section 2-2)
# Usage: run via tests/run_tests.gd
# Author: YeonJu / Version : 1.0
extends TestBase


func _module(level: int = 1, slots_by_level: Array = [3]) -> Dictionary:
	return {"main_role": "mining", "level": level, "slots_by_level": slots_by_level}


func _crew(grade: int, race: String, role: String, level: int = 1) -> Dictionary:
	return {"grade": grade, "race": race, "role": role, "level": level}


func test_no_crew_multiplier_is_one() -> void:
	assert_near(ModuleProduction.calc_multiplier(_module(), []), 1.0)


func test_module_level_bonus() -> void:
	assert_near(ModuleProduction.calc_multiplier(_module(3), []), 1.5)


func test_level_below_one_clamped() -> void:
	assert_near(ModuleProduction.level_bonus(0), 1.0)
	assert_near(ModuleProduction.calc_multiplier(_module(0), []), 1.0)


func test_role_match() -> void:
	var m := ModuleProduction.calc_multiplier(_module(), [_crew(3, "human", "mining")])
	assert_near(m, 1.3)


func test_role_mismatch() -> void:
	var m := ModuleProduction.calc_multiplier(_module(), [_crew(3, "human", "refining")])
	assert_near(m, 1.1)


func test_crew_level_bonus() -> void:
	var m := ModuleProduction.calc_multiplier(_module(), [_crew(3, "human", "mining", 11)])
	assert_near(m, 1.36)


func test_race_synergy_three_same_race() -> void:
	var crews := [_crew(1, "human", "mining"), _crew(1, "human", "mining"), _crew(1, "human", "mining")]
	assert_near(ModuleProduction.calc_multiplier(_module(), crews), 1.40875)


func test_slots_limit() -> void:
	var crews := [_crew(3, "human", "mining"), _crew(5, "human", "mining")]
	assert_near(ModuleProduction.calc_multiplier(_module(1, [1]), crews), 1.3)


func test_slots_for_level() -> void:
	assert_eq(ModuleProduction.slots_for_level([2, 3, 4, 5], 2), 3, "level 2")
	assert_eq(ModuleProduction.slots_for_level([2, 3, 4, 5], 9), 5, "level beyond table uses last")


func test_style_bonus() -> void:
	var m := ModuleProduction.calc_multiplier(_module(), [_crew(3, "human", "mining")], 0.09)
	assert_near(m, 1.417)


func test_ambience_bonus() -> void:
	var m := ModuleProduction.calc_multiplier(_module(), [_crew(3, "human", "mining")], 0.0, 0.5)
	assert_near(m, 1.95)


func test_combined() -> void:
	var m := ModuleProduction.calc_multiplier(_module(2), [_crew(3, "human", "mining")], 0.06, 0.1)
	assert_near(m, 1.89475)


func test_calc_per_sec() -> void:
	var r := ModuleProduction.calc_per_sec(BigNum.from_float(1000.0), _module(), [_crew(3, "human", "mining")])
	assert_near(r.to_float(), 1300.0, 0.01)
