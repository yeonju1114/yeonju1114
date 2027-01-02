# Role: Warp jump (light prestige, late_acts_design.md 1): route coordinates, production bonus, warp research table
# Usage: WarpRules.coords_for(earned); WarpRules.bonus(total); WarpRules.research_cost("long_sleep", level)
# Author: YeonJu / Version : 1.0
class_name WarpRules
extends RefCounted

const OPEN_FLAG := "ch3_clear"           # the warp tab opens once the act 3 gate boss is beaten
const EARN_DIVISOR := 10000.0            # coords = floor(sqrt(cycle earned / 10,000))
const EARN_WEIGHT := {"credit": 1.0, "scrap": 1.0, "ore": 2.0, "fuel": 3.0}   # credit-equivalent of what a cycle earned
const BONUS_K := 0.1                     # production x (1 + 0.1 x sqrt(total coords)) (design.md 8)
const CREW_KEEP_BASE := 0.5              # crew keep half their level ...
const RESEARCH_GROWTH := 1.6
# id -> {max, cost (level 1), per}: per = gain per level
const RESEARCH := {
	"fast_start": {"max": 5, "cost": 3, "scrap": 500.0, "ore": 200.0},
	"long_sleep": {"max": 5, "cost": 5, "per": 3600},
	"skill_keep": {"max": 5, "cost": 4, "per": 0.1},
	"node_memory": {"max": 5, "cost": 8, "per": 1},
	"voyage_speed": {"max": 5, "cost": 4, "per": 0.04},
	"mochi_auto": {"max": 1, "cost": 10, "per": 1},
}
const ORDER := ["fast_start", "long_sleep", "skill_keep", "node_memory", "voyage_speed", "mochi_auto"]


static func coords_for(earned: float) -> int:
	return int(floor(sqrt(maxf(earned, 0.0) / EARN_DIVISOR)))


static func bonus(total_coords: int) -> float:
	return 1.0 + BONUS_K * sqrt(float(maxi(total_coords, 0)))


# Coordinates for the next level of a research (level = levels owned now), or -1 at the top.
static func research_cost(id: String, level: int) -> int:
	var r: Dictionary = RESEARCH.get(id, {})
	if r.is_empty() or level >= int(r["max"]):
		return -1
	return int(round(float(r["cost"]) * pow(RESEARCH_GROWTH, level)))
