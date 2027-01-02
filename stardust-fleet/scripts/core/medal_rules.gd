# Role: War medals and the medal shop (war_medal_design.md): how many medals, weekly reset, weekly rotation
# Usage: MedalRules.EARN["side_won"]; MedalRules.week_of(now_unix, bias_sec); MedalRules.rotation(week, pool)
# Author: YeonJu / Version : 1.0
class_name MedalRules
extends RefCounted

const CURRENCY := "war_medal"
const EARN := {"fight": 1, "great": 2, "side_won": 5, "counter_held": 8, "counter_lost": 1}
const WEEK_SEC := 604800
const MONDAY_SHIFT := 259200      # unix day 0 was a Thursday: +3 days puts week starts on Monday 00:00
const ROTATION_SLOTS := 2
const REP_CERT_FACTIONS := ["union", "colony", "authority", "company", "rift", "raven"]


# Week number (Monday 00:00 in the player's time zone; bias_sec = local offset from UTC).
static func week_of(now_unix: int, bias_sec: int) -> int:
	return int(floor(float(now_unix + bias_sec + MONDAY_SHIFT) / WEEK_SEC))


# Two weekly items from the pool, the same all week and different next week where the pool allows.
static func rotation(week: int, pool: Array) -> Array:
	var out: Array = []
	if pool.is_empty():
		return out
	var start := posmod(week * ROTATION_SLOTS, pool.size())
	for k in mini(ROTATION_SLOTS, pool.size()):
		out.append(pool[(start + k) % pool.size()])
	return out
