# Role: Galaxy rules (galaxy_design.md 1-3): sectors and systems from galaxy.json, lanes, travel cost, faction reputation
# Usage: var g := GalaxyRules.build(galaxy_json); GalaxyRules.rep_tier(35) -> "friendly"
# Author: YeonJu / Version : 1.0
class_name GalaxyRules
extends RefCounted

# Static rules only; GameState keeps where the ship is and the reputation (save progress ints).
# BETA DEFAULT: every number is an initial proposal to tune.

const FACTIONS := ["union", "colony", "authority", "company", "rift", "raven", "pirate"]
const TRAVEL_SEC := 180          # one lane hop
const TRAVEL_FUEL := 5.0         # fuel per hop
const REP_MIN := -100
const REP_MAX := 100
const REP_SAVE_OFFSET := 101     # progress stores rep + 101 (0 = never changed, use faction start_rep)
const TIERS := [["hostile", -50], ["wary", -1], ["neutral", 29], ["friendly", 69], ["ally", 100]]  # upper bounds
const FRIEND_BONUS := 0.10       # requests from a friendly or allied giver pay +10%
const VOYAGE_REP := {  # per voyage, by role (design 3-6 notoriety goes with it)
	"trade": {"union": 1},
	"raid": {"union": -2, "authority": -1},
}


# {start_system, sectors: {id: def}, systems: {id: def}, order: [system ids in file order]}
static func build(data: Dictionary) -> Dictionary:
	var out := {"start_system": str(data.get("start_system", "")), "sectors": {}, "systems": {}, "order": []}
	for s in data.get("sectors", []):
		out["sectors"][str(s["id"])] = s
	for s in data.get("systems", []):
		out["systems"][str(s["id"])] = s
		out["order"].append(str(s["id"]))
	return out


static func rep_tier(value: int) -> String:
	for t in TIERS:
		if value <= int(t[1]):
			return str(t[0])
	return "ally"


static func is_friendly(value: int) -> bool:
	var t := rep_tier(value)
	return t == "friendly" or t == "ally"


static func neighbors(galaxy: Dictionary, system_id: String) -> Array:
	var d: Dictionary = galaxy.get("systems", {}).get(system_id, {})
	return (d.get("lanes", []) as Array).duplicate()


# Systems of one sector in file order.
static func systems_in(galaxy: Dictionary, sector_id: String) -> Array:
	var out: Array = []
	for id in galaxy.get("order", []):
		if str(galaxy["systems"][id].get("sector", "")) == sector_id:
			out.append(id)
	return out


static func voyage_rep(role: String, outcome: String) -> Dictionary:
	if role == "trade" and outcome != "success" and outcome != "great":
		return {}
	return (VOYAGE_REP.get(role, {}) as Dictionary).duplicate()
