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
	var out := {"start_system": str(data.get("start_system", "")), "sectors": {}, "systems": {}, "order": [], "nodes": {}}
	for s in data.get("sectors", []):
		out["sectors"][str(s["id"])] = s
	for s in data.get("systems", []):
		out["systems"][str(s["id"])] = s
		out["order"].append(str(s["id"]))
		var chapter := int(out["sectors"].get(str(s.get("sector", "")), {}).get("chapter", 1))
		for n in s.get("nodes", []):
			var d: Dictionary = (n as Dictionary).duplicate()
			d["system"] = str(s["id"])
			d["chapter"] = chapter
			out["nodes"][str(n["id"])] = d
	return out


# Mission def used to send crew at a node (kept in GameState.mission_defs so saves can claim it).
static func contest_mission(node: Dictionary, factions: Dictionary) -> Dictionary:
	var owner := str(node.get("owner", "none"))
	var ship := str(factions.get(owner, {}).get("ship", "stray")) if owner != "none" else "stray"
	var chapter := int(node.get("chapter", 1))
	return {"id": "mission_contest_" + str(node["id"]).trim_prefix("node_"), "name_key": "contest." + str(node["kind"]),
		"chapter": chapter, "type": "defense", "npc_ship": ship, "system": str(node["system"]), "contest": true,
		"node": str(node["id"]), "difficulty": node_difficulty(chapter, int(node.get("level", 1)), owner),
		"duration_sec": CONTEST_SEC_PER_ACT * chapter, "use_battle_view": true, "rewards": {}}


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


# ---------------------------------------------------------------- resource nodes (galaxy_design.md 4)

const NODE_KINDS := {  # resource or coin, amount per hour at level 1 in act 1 (economy_design.md 3: x10 of the first draft)
	"ore": {"res": "ore", "rate": 400.0}, "gas": {"res": "fuel", "rate": 80.0}, "debris": {"res": "scrap", "rate": 600.0},
	"station": {"res": "credit", "rate": 300.0}, "crystal": {"res": "route_coin", "rate": 1.0},
	"nebula": {"res": "dark_matter", "rate": 0.5},   # act 5 (late_acts_design.md 3-1)
}
# Power curve: typical party power at the end of each act over act 1 (economy_design.md 2-3). Replaces the old 1, 3, 5 .. 11.
const POWER_CURVE := [1.0, 2.7, 4.8, 9.0, 14.0, 26.0]
const NODE_CAP_SEC := 8 * 3600     # stash fills for 8 hours, then waits
const NODE_MAX_LEVEL := 3
const NODE_DIFF_PER_LEVEL := 20.0  # x act factor (1, 3, 5 ...), x0.6 when nobody holds it
const NODE_FREE_MULT := 0.6
const CONTEST_SEC_PER_ACT := 120
const RAID_EVERY_SEC := 6 * 3600
const RAID_CHANCE := 0.2
const RAID_THREAT_MULT := 0.8      # raid threat = the node's starting defence x 0.8
const GARRISON_PER_LEVEL := 12.0   # x act factor; upgrading the node raises it
const TAKE_REP := -5               # taking a node from a faction
const NODE_UPGRADE_COST := {"scrap": 300.0, "ore": 100.0}  # x level x act
const RAID_CATCH_UP := 40


static func act_factor(chapter: int) -> float:
	return float(POWER_CURVE[clampi(chapter, 1, POWER_CURVE.size()) - 1])


# Per hour; resources grow with the act's power curve, coins do not.
static func node_rate(kind: String, level: int, chapter: int = 1) -> float:
	var r := float(NODE_KINDS.get(kind, {}).get("rate", 0.0)) * float(maxi(level, 1))
	var res := str(NODE_KINDS.get(kind, {}).get("res", ""))
	return r if res.ends_with("_coin") or res == "dark_matter" else r * act_factor(chapter)


static func node_resource(kind: String) -> String:
	return str(NODE_KINDS.get(kind, {}).get("res", ""))


static func node_difficulty(chapter: int, level: int, owner: String) -> float:
	var d := NODE_DIFF_PER_LEVEL * float(level) * act_factor(chapter)
	return d * NODE_FREE_MULT if owner == "none" else d


static func garrison(chapter: int, level: int) -> float:
	return GARRISON_PER_LEVEL * float(level) * act_factor(chapter)


static func upgrade_cost(chapter: int, level: int) -> Dictionary:
	var out := {}
	for id in NODE_UPGRADE_COST:
		out[id] = float(NODE_UPGRADE_COST[id]) * float(level) * act_factor(chapter)
	return out


# Amount in the stash after held_sec (capped at NODE_CAP_SEC).
static func stash(kind: String, level: int, held_sec: int, chapter: int = 1, cap_sec: int = NODE_CAP_SEC) -> float:
	return node_rate(kind, level, chapter) * float(clampi(held_sec, 0, cap_sec)) / 3600.0


# ---------------------------------------------------------------- control and star siege (galaxy_design.md 5)

const CONTROL_MAX := 100
const CONTROL_SIEGE_OPEN := 30      # my control that opens the star siege
const CONTROL_MANAGER := 51         # my control that makes me the system manager
const CONTROL_GAIN := {"mission": 5, "node": 10, "hold": 3}  # mission win there, node taken there, raid held there
const CONTROL_SIEGE := {"great": 30, "success": 25, "close": 15, "fail": 0}
const CONTROL_DECAY_PER_DAY := 3    # back toward the owner; a manager never drops under CONTROL_MANAGER
const SIEGE_DIFF := 70.0            # x act factor (boss-sized fleet battle)
const SIEGE_SEC_PER_ACT := 300
const SIEGE_REP := -10              # the owner does not like it
const SIEGE_SHIPS := 4              # show only: the owner's flagship group
const MANAGER_NODE_MULT := 1.10     # my nodes in a managed system
# v3.9-a manager perks (galaxy_extras_design.md 1): decoration discount by the system's first owner's style
const STYLE_OF_FACTION := {"union": "ruin", "colony": "organic", "authority": "tech", "company": "neon", "rift": "void",
	"raven": "ruin", "pirate": "ruin"}
const MANAGER_DECO_OFF := 0.10
const PACT_DECO_OFF := 0.05
const MANAGER_DECO_CAP := 0.30
const DOCK_REPAIR_OFF := 0.25       # escort repair time and scrap while docked at a managed system
const KEY_CONTROL := 30             # act 2+ boss shows once its key system reaches this control (section 3)
# v3.9-a ending leanings (section 2): event -> [kind, points]
const END_KINDS := ["pioneer", "merchant", "guardian"]
const END_POINTS := {"siege_win": ["pioneer", 3], "new_sector": ["pioneer", 2], "free_node": ["pioneer", 1],
	"manager": ["pioneer", 5], "pact": ["merchant", 5], "trade_voyages": ["merchant", 1], "toll": ["merchant", 1],
	"friend_job": ["merchant", 1], "counter_held": ["guardian", 5], "raid_held": ["guardian", 1], "rescue": ["guardian", 1],
	"war_defended": ["guardian", 3]}
const END_LINES := [20, 50]         # Mochi says a line the first time a leaning passes these
const END_TIE := 5                  # top two this close: the player picks
const END_LOG_CHAPTER := 3          # voyage log button from act 3
const TRADE_VOYAGES_PER_POINT := 5
const TOLL_CREDITS_PER_POINT := 1000
const ENDLESS_NODE := 0.10          # after the ending: pioneer nodes +10%, merchant toll +20%, guardian garrison +30%
const ENDLESS_TOLL := 0.20
const ENDLESS_GARRISON := 0.30


# Kinds whose ending can be picked: the top one, or the top two when within END_TIE.
static func ending_choices(scores: Dictionary) -> Array:
	var kinds: Array = END_KINDS.duplicate()
	kinds.sort_custom(func(a, b) -> bool: return int(scores.get(a, 0)) > int(scores.get(b, 0)))
	var out: Array = [kinds[0]]
	if int(scores.get(kinds[0], 0)) - int(scores.get(kinds[1], 0)) <= END_TIE:
		out.append(kinds[1])
	return out
const TOLL_PER_HOUR := 200.0        # credits x act factor, stored up to NODE_CAP_SEC like a node
const PACT_TOLL_SHARE := 0.5        # alliance pact: half the toll, the owner keeps the system
const PACT_REP := 10


static func siege_mission(system: Dictionary, chapter: int, factions: Dictionary) -> Dictionary:
	var owner := str(system.get("owner", "none"))
	return {"id": "mission_siege_" + str(system["id"]).trim_prefix("sys_"), "name_key": "siege.title", "chapter": chapter,
		"type": "boss", "npc_ship": str(factions.get(owner, {}).get("ship", "stray")), "system": str(system["id"]),
		"contest": true, "siege": true, "node": "", "difficulty": SIEGE_DIFF * act_factor(chapter),
		"duration_sec": SIEGE_SEC_PER_ACT * chapter, "use_battle_view": true, "rewards": {}}


# Control after some whole days of drift (pact systems do not drift; the caller skips them).
static func control_decay(pct: int, days: int) -> int:
	var floor_pct := CONTROL_MANAGER if pct >= CONTROL_MANAGER else 0
	return maxi(pct - CONTROL_DECAY_PER_DAY * maxi(days, 0), floor_pct)


static func toll_rate(chapter: int, pact: bool) -> float:
	return TOLL_PER_HOUR * act_factor(chapter) * (PACT_TOLL_SHARE if pact else 1.0)


static func toll(chapter: int, pact: bool, held_sec: int) -> float:
	return toll_rate(chapter, pact) * float(clampi(held_sec, 0, NODE_CAP_SEC)) / 3600.0


# ---------------------------------------------------------------- faction wars (galaxy_design.md 6-3)

const WAR_SEC := 86400               # a war lasts 24 hours
const WAR_GAP_MIN := 2 * 86400       # next war starts 2 .. 3 days after the last one started
const WAR_GAP_MAX := 3 * 86400
const WAR_FIRST_DELAY := 86400       # first war a day after the galaxy clock starts
const WAR_FIGHTS := 3                # fights the player can send per war (a counter war is held by winning all 3)
const WAR_DIFF := 40.0               # x act factor
const WAR_FIGHT_SEC := 180           # x chapter
const WAR_BASE_ATTACKER := 0.45      # chance the attacker wins when the player stays out
const WAR_PER_WIN := 0.15            # each fight the player wins moves it toward their side
const WAR_FIGHT_REP := 3             # rep with my side per fight won
const WAR_END_REP := 10              # my side won: +10 with it, -10 with the other
const WAR_PRIZE := 200.0             # credits x act factor when my side wins
const WAR_JOIN_CONTROL := 10         # my control there when my side wins
const WAR_LOST_CONTROL := -15        # the attacker took it and I was not with them
const COUNTER_CHANCE := 0.5          # a new war hits one of my managed systems this often (when I manage any)
const COUNTER_LOST_PCT := 40         # control left after a lost counter war (no longer manager)


static func war_mission(chapter: int) -> Dictionary:
	return {"id": "mission_war_ch%d" % chapter, "name_key": "war.fight", "chapter": chapter, "type": "defense",
		"npc_ship": "raider", "system": "", "contest": true, "war": true, "node": "",
		"difficulty": WAR_DIFF * act_factor(chapter), "duration_sec": WAR_FIGHT_SEC * chapter, "use_battle_view": true,
		"rewards": {}}


static func war_gap(seed_value: int) -> int:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	return r.randi_range(WAR_GAP_MIN, WAR_GAP_MAX)


# Chance the attacker wins, given the player's side ("", "atk", "def") and fights won.
static func attacker_chance(side: String, wins: int) -> float:
	var p := WAR_BASE_ATTACKER
	if side == "atk":
		p += WAR_PER_WIN * float(wins)
	elif side == "def":
		p -= WAR_PER_WIN * float(wins)
	return clampf(p, 0.05, 0.95)
