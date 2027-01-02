# Role: Act 4 garden (plants, rest spot) and act 5 dark matter (nebula nodes, research) rules (late_acts_design.md 2-3)
# Usage: LateRules.beds(level); LateRules.grow_sec(level); LateRules.DM_RESEARCH["dm_anchor"]
# Author: YeonJu / Version : 1.0
class_name LateRules
extends RefCounted

const GARDEN_ID := "module_garden"
const GARDEN_CHAPTER := 4
const PLANTS := ["herb", "star", "tomato"]
const SEED_PREFIX := "seed_"           # inventory coin ids: seed_herb, seed_star, seed_tomato
const BEDS_BY_LEVEL := [3, 4, 5, 5]
const GROW_HOURS := [6, 5, 4, 4]
const START_SEEDS := 2                 # of each, the first time a garden is built in act 4+
const STAR_AMBIENCE := 3.0
const STAR_MAX := 3                    # per garden room
const HERB_REPAIR_SEC := 1800
const TOMATO_CHANCE := 0.03
const REST_EXP_MULT := 1.2             # crew resting in the garden: work exp x1.2

const DM := "dark_matter"
const DM_CHAPTER := 5
const RUINS_DM := [1, 3]               # act 5-6 ruins mission success: 1-3
const ETHER_RACE := "ether"
# id -> cost in dark matter; each once, any order (late_acts_design.md 3-2)
const DM_RESEARCH := {"dm_large": 10, "dm_anchor": 15, "dm_vault": 20, "dm_alloy": 12, "dm_resonance": 25,
	"dm_rare_shop": 8, "dm_abyss": 30}
const DM_ORDER := ["dm_rare_shop", "dm_large", "dm_alloy", "dm_anchor", "dm_vault", "dm_resonance", "dm_abyss"]
const VAULT_CAP_SEC := 12 * 3600
const RESONANCE_MULT := 1.5
const RARE_DECO_DM := 3                # dark matter per rare void decoration, plus credits


static func beds(level: int) -> int:
	return int(BEDS_BY_LEVEL[clampi(level, 1, BEDS_BY_LEVEL.size()) - 1])


static func grow_sec(level: int) -> int:
	return int(GROW_HOURS[clampi(level, 1, GROW_HOURS.size()) - 1]) * 3600


# Seed a mission or voyage gives in act 4+: one of the three, picked from a stable key.
static func seed_for(key: String) -> String:
	return SEED_PREFIX + str(PLANTS[posmod(hash(key), PLANTS.size())])
