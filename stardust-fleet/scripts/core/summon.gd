# Role: Summon rules: grade rates, pity, crew pick, duplicate shards (docs/MODULE_SPECS.md section 11)
# Usage: var grade := Summon.roll_grade(Summon.RATES[Summon.NORMAL], rng.randf())
# Author: YeonJu / Version : 1.0
class_name Summon
extends RefCounted

# Static rules only; GameState.summon() spends coins and updates the roster.
# BETA DEFAULT (docs/BETA.md): every value below is an initial proposal to tune.

const NORMAL := "normal"
const ADVANCED := "advanced"
const COST := {NORMAL: {"route_coin": 10}, ADVANCED: {"signal_coin": 5}}
# Grade 1..5 (design.md 5-1 for normal; advanced raises hero and above, no grade 1).
const RATES := {
	NORMAL: [0.55, 0.30, 0.11, 0.035, 0.005],
	ADVANCED: [0.0, 0.50, 0.35, 0.12, 0.03],
}
const PITY_HERO := 10    # advanced: the 10th pull in a row below hero becomes hero
const PITY_LEGEND := 50  # advanced: the 50th pull in a row without legend becomes legend
const SHARD_ID := "awakening_shard"   # shared currency in Inventory
const SHARDS_BY_GRADE := [1, 2, 5, 10, 25]


# Grade 1..5 for a roll in [0, 1).
static func roll_grade(rates: Array, roll: float) -> int:
	var acc := 0.0
	for i in rates.size():
		acc += float(rates[i])
		if roll < acc:
			return i + 1
	for i in range(rates.size() - 1, -1, -1):
		if float(rates[i]) > 0.0:
			return i + 1
	return 1


# since_hero / since_legend = advanced pulls already made without that grade.
static func apply_pity(grade: int, since_hero: int, since_legend: int) -> int:
	if grade < 5 and since_legend + 1 >= PITY_LEGEND:
		return 5
	if grade < 4 and since_hero + 1 >= PITY_HERO:
		return 4
	return grade


# [since_hero, since_legend] after a pull of the given grade.
static func next_pity(grade: int, since_hero: int, since_legend: int) -> Array:
	return [0 if grade >= 4 else since_hero + 1, 0 if grade >= 5 else since_legend + 1]


# Crew id of the grade (roll picks among ids sorted). If the data has none of that grade,
# the nearest lower grade is used, then higher. "" if crew_defs is empty.
# ether_mult > 1: ether crew weigh that much more within the grade (dark matter research "ether resonance").
static func pick_crew(crew_defs: Dictionary, grade: int, roll: float, ether_mult: float = 1.0) -> String:
	var order: Array = []
	for g in range(grade, 0, -1):
		order.append(g)
	for g in range(grade + 1, 6):
		order.append(g)
	for g in order:
		var pool: Array = []
		for id in crew_defs:
			if int(crew_defs[id].get("grade", 1)) == g:
				pool.append(str(id))
		if not pool.is_empty():
			pool.sort()
			if ether_mult == 1.0:
				return pool[clampi(int(roll * pool.size()), 0, pool.size() - 1)]
			var total := 0.0
			for id in pool:
				total += ether_mult if str(crew_defs[id].get("race", "")) == "ether" else 1.0
			var at := roll * total
			for id in pool:
				at -= ether_mult if str(crew_defs[id].get("race", "")) == "ether" else 1.0
				if at < 0.0:
					return id
			return pool[pool.size() - 1]
	return ""


static func shards_for(grade: int) -> int:
	return SHARDS_BY_GRADE[clampi(grade, 1, 5) - 1]
