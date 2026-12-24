# Role: Unit tests for MissionRules (docs/MODULE_SPECS.md section 12)
# Usage: run via tests/run_tests.gd
# Author: YeonJu / Version : 1.0
extends TestBase


func test_crew_power() -> void:
	var miner := {"grade": 1, "role": "mining"}
	var scout := {"grade": 3, "role": "explore"}
	assert_near(MissionRules.crew_power(miner, 1, "explore"), 10.0, 0.0001, "grade 1, no match")
	assert_near(MissionRules.crew_power(scout, 1, "explore"), 60.0, 0.0001, "grade 3 x1.5 match")
	assert_near(MissionRules.crew_power(miner, 11, "rescue"), 12.0, 0.0001, "level 11 = +20%")
	var party := [{"def": miner, "level": 1}, {"def": scout, "level": 1}]
	assert_near(MissionRules.party_power(party, "explore"), 70.0, 0.0001, "sum")


func test_success_chance_clamped() -> void:
	assert_near(MissionRules.success_chance(10.0, 10.0), 0.75, 0.0001, "ratio 1")
	assert_near(MissionRules.success_chance(0.0, 10.0), 0.25, 0.0001, "no power")
	assert_near(MissionRules.success_chance(100.0, 10.0), 0.95, 0.0001, "max")
	assert_near(MissionRules.success_chance(10.0, 0.0), 0.95, 0.0001, "zero difficulty")


func test_judge() -> void:
	assert_eq(MissionRules.judge(0.8, 0.1), "great", "inside great share")
	assert_eq(MissionRules.judge(0.8, 0.5), "success", "success")
	assert_eq(MissionRules.judge(0.8, 0.8), "fail", "fail")


func test_rewards_by_outcome() -> void:
	var def := {"difficulty": 10, "rewards": {"scrap": 200, "route_coin": 3, "story_flag": "ch1_clear"}}
	var s := MissionRules.rewards(def, "success")
	assert_near(s["resources"]["scrap"], 200.0, 0.0001, "scrap")
	assert_eq(s["currencies"]["route_coin"], 3, "coins")
	assert_eq(s["story_flag"], "ch1_clear", "flag on success")
	var g := MissionRules.rewards(def, "great")
	assert_near(g["resources"]["scrap"], 300.0, 0.0001, "great x1.5")
	assert_eq(g["currencies"]["route_coin"], 4, "floor 4.5")
	var f := MissionRules.rewards(def, "fail")
	assert_near(f["resources"]["scrap"], 40.0, 0.0001, "fail 20%")
	assert_true(not f["currencies"].has("route_coin"), "0.6 coin floors to none")
	assert_eq(f["story_flag"], "", "no flag on fail")


func test_exp_gain() -> void:
	var def := {"difficulty": 10}
	assert_eq(MissionRules.exp_gain(def, "success"), 10, "success")
	assert_eq(MissionRules.exp_gain(def, "great"), 15, "great")
	assert_eq(MissionRules.exp_gain(def, "fail"), 5, "fail")
	assert_eq(MissionRules.exp_gain({"difficulty": 1}, "fail"), 1, "at least 1")
