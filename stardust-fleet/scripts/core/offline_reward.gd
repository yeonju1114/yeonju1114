# Role: Offline reward calculation with time cap and clock-rollback guard
# Usage: var gain := OfflineReward.calc(per_sec, saved_unix, now_unix)
# Author: YeonJu / Version : 1.0
class_name OfflineReward
extends RefCounted

# NEEDS CONFIRMATION: initial proposals, tune in prototype.
const MAX_OFFLINE_SEC := 28800  # 8 hours
const OFFLINE_EFFICIENCY := 0.5


# Clock rolled back or equal -> 0 (anti-cheat guard).
static func effective_seconds(saved_unix: int, now_unix: int, max_sec: int = MAX_OFFLINE_SEC) -> int:
	if now_unix <= saved_unix:
		return 0
	return mini(now_unix - saved_unix, max_sec)


static func calc(per_sec: BigNum, saved_unix: int, now_unix: int, efficiency: float = OFFLINE_EFFICIENCY,
		max_sec: int = MAX_OFFLINE_SEC) -> BigNum:
	var secs: int = effective_seconds(saved_unix, now_unix, max_sec)
	if secs == 0:
		return BigNum.from_float(0.0)
	return per_sec.mul_float(float(secs) * efficiency)
