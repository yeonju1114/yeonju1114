# Role: Unit tests for ColonyProduction (formula in docs/MODULE_SPECS.md)
# Usage: run via tests/run_tests.gd
# Author: YeonJu / Version : 1.0
extends TestBase


func _colony(slots: int = 3) -> Dictionary:
	return {"main_role": "mining", "slots": slots, "facility_multiplier": 1.0, "race_affinity": {}}


func _crew(grade: int, race: String, role: String, level: int = 1) -> Dictionary:
	return {"grade": grade, "race": race, "role": role, "level": level}


func test_no_crew_multiplier_is_one() -> void:
	assert_near(ColonyProduction.calc_multiplier(_colony(), []), 1.0)


func test_role_match() -> void:
	var m := ColonyProduction.calc_multiplier(_colony(), [_crew(3, "human", "mining")])
	assert_near(m, 1.3)


func test_role_mismatch() -> void:
	var m := ColonyProduction.calc_multiplier(_colony(), [_crew(3, "human", "refining")])
	assert_near(m, 1.1)


func test_level_bonus() -> void:
	var m := ColonyProduction.calc_multiplier(_colony(), [_crew(3, "human", "mining", 11)])
	assert_near(m, 1.36)


func test_race_synergy_three_same_race() -> void:
	var crews := [_crew(1, "human", "mining"), _crew(1, "human", "mining"), _crew(1, "human", "mining")]
	assert_near(ColonyProduction.calc_multiplier(_colony(), crews), 1.40875)


func test_slots_limit() -> void:
	var crews := [_crew(3, "human", "mining"), _crew(5, "human", "mining")]
	assert_near(ColonyProduction.calc_multiplier(_colony(1), crews), 1.3)


func test_planet_affinity_average() -> void:
	var colony := _colony()
	colony["race_affinity"] = {"demon": 1.2, "android": 0.9}
	var crews := [_crew(1, "demon", "mining"), _crew(1, "android", "mining")]
	assert_near(ColonyProduction.calc_multiplier(colony, crews), 1.2075)


func test_calc_per_sec() -> void:
	var r := ColonyProduction.calc_per_sec(BigNum.from_float(1000.0), _colony(), [_crew(3, "human", "mining")])
	assert_near(r.to_float(), 1300.0, 0.01)
