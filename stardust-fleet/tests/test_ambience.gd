# Role: Unit tests for Ambience (formula in docs/MODULE_SPECS.md section 4)
# Usage: run via tests/run_tests.gd
# Author: YeonJu / Version : 1.0
extends TestBase


func test_room_ambience_basic() -> void:
	assert_near(Ambience.room_ambience(4, [2, 3]), 9.0)


func test_room_ambience_cap() -> void:
	assert_near(Ambience.room_ambience(8, [9, 9, 6]), 20.0)


func test_ship_ambience_sum() -> void:
	assert_near(Ambience.ship_ambience([9.0, 20.0, 0.0]), 29.0)


func test_ambience_bonus() -> void:
	assert_near(Ambience.ambience_bonus(29.0), 0.145, 0.0001, "normal")
	assert_near(Ambience.ambience_bonus(200.0), 0.5, 0.0001, "cap")


func test_style_bonus_mixed() -> void:
	assert_near(Ambience.style_bonus(["demon", "human"], ["neon", "cozy", "tech"]), 0.06)


func test_style_bonus_counts_each_decoration_once() -> void:
	assert_near(Ambience.style_bonus(["demon", "demon", "demon"], ["neon"]), 0.03)


func test_style_bonus_cap() -> void:
	var styles := ["neon", "neon", "neon", "neon", "neon", "neon"]
	assert_near(Ambience.style_bonus(["demon"], styles), 0.15)


func test_style_bonus_no_crew_or_unknown_race() -> void:
	assert_near(Ambience.style_bonus([], ["neon"]), 0.0, 0.0001, "no crew")
	assert_near(Ambience.style_bonus(["unknown"], ["neon"]), 0.0, 0.0001, "unknown race")
