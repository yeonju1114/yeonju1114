# Role: Unit tests for Summon rules (docs/MODULE_SPECS.md section 11)
# Usage: run via tests/run_tests.gd
# Author: YeonJu / Version : 1.0
extends TestBase


func test_rates_sum_to_one() -> void:
	for kind in Summon.RATES:
		var total := 0.0
		for r in Summon.RATES[kind]:
			total += float(r)
		assert_near(total, 1.0, 0.000001, kind)


func test_roll_grade_boundaries() -> void:
	var n: Array = Summon.RATES[Summon.NORMAL]
	assert_eq(Summon.roll_grade(n, 0.0), 1, "lowest")
	assert_eq(Summon.roll_grade(n, 0.5499), 1, "grade 1 edge")
	assert_eq(Summon.roll_grade(n, 0.55), 2, "grade 2")
	assert_eq(Summon.roll_grade(n, 0.96), 3, "grade 3")
	assert_eq(Summon.roll_grade(n, 0.99), 4, "grade 4")
	assert_eq(Summon.roll_grade(n, 0.9999), 5, "grade 5")
	assert_eq(Summon.roll_grade(Summon.RATES[Summon.ADVANCED], 0.0), 2, "advanced has no grade 1")


func test_pity() -> void:
	assert_eq(Summon.apply_pity(2, 8, 8), 2, "no pity yet")
	assert_eq(Summon.apply_pity(2, 9, 9), 4, "10th pull below hero")
	assert_eq(Summon.apply_pity(4, 9, 9), 4, "already hero")
	assert_eq(Summon.apply_pity(3, 3, 49), 5, "50th pull without legend")
	assert_eq(Summon.next_pity(3, 4, 4), [5, 5], "counts up")
	assert_eq(Summon.next_pity(4, 4, 4), [0, 5], "hero resets hero pity")
	assert_eq(Summon.next_pity(5, 4, 4), [0, 0], "legend resets both")


func test_pick_crew_falls_back() -> void:
	var defs := {"a1": {"grade": 1}, "b1": {"grade": 1}, "c3": {"grade": 3}}
	assert_eq(Summon.pick_crew(defs, 1, 0.0), "a1", "first")
	assert_eq(Summon.pick_crew(defs, 1, 0.99), "b1", "last")
	assert_eq(Summon.pick_crew(defs, 2, 0.0), "a1", "no grade 2 -> lower")
	assert_eq(Summon.pick_crew(defs, 5, 0.5), "c3", "no grade 5 or 4 -> 3")
	assert_eq(Summon.pick_crew({"x": {"grade": 4}}, 1, 0.5), "x", "only higher")
	assert_eq(Summon.pick_crew({}, 1, 0.5), "", "empty")


func test_shards() -> void:
	assert_eq(Summon.shards_for(1), 1, "grade 1")
	assert_eq(Summon.shards_for(5), 25, "grade 5")
