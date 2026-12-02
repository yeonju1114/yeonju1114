# Role: Unit tests for OfflineReward
# Usage: run via tests/run_tests.gd
# Author: YeonJu / Version : 1.0
extends TestBase


func test_clock_rollback_is_zero() -> void:
	assert_eq(OfflineReward.effective_seconds(100, 50), 0)
	assert_eq(OfflineReward.effective_seconds(100, 100), 0)


func test_normal_elapsed() -> void:
	assert_eq(OfflineReward.effective_seconds(0, 3600), 3600)


func test_cap_applies() -> void:
	assert_eq(OfflineReward.effective_seconds(0, 100000), OfflineReward.MAX_OFFLINE_SEC)


func test_reward_amount() -> void:
	var r := OfflineReward.calc(BigNum.from_float(10.0), 0, 3600)
	assert_near(r.to_float(), 18000.0, 0.01)


func test_reward_zero_on_rollback() -> void:
	var r := OfflineReward.calc(BigNum.from_float(10.0), 500, 100)
	assert_true(r.is_zero())
