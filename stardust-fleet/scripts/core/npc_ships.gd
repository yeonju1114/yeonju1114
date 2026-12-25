# Role: Rules for the ships around the player: which faction ships a voyage or mission meets (ship_design.md 10)
# Usage: NpcShips.for_voyage(voyage_result, notoriety, rng) -> [ship ids]; NpcShips.for_mission(mission_def) -> ship id
# Author: YeonJu / Version : 1.0
class_name NpcShips
extends RefCounted

# Show only: results are judged first (design.md 4-2); these picks never change a reward.
const LINEUP := ["trader_barge", "pilgrim", "patrol", "collector", "lantern", "raider", "stray", "stray_boss", "ashwing", "derelict",
	"refugee"]
const LIGHTS := ["trade", "neutral", "law", "company", "raid", "sos", "none"]
const BLOCK_KINDS := ["hull", "bow", "engine", "tower", "wing", "dome", "pod", "container", "spine", "strut", "cable", "claw", "mast",
	"sail", "turret", "ring_back", "ring_front"]
const PATROL_NOTORIETY := 8      # traders this notorious get a beacon patrol on their tail (show only, ship_design 9 Q15)
const LANTERN_CHANCE := 0.05     # rare light lantern on a neutral voyage
const RAID_BARGE_CHANCE := 0.7   # raid target: union barge, else a company collector
const SCENE_SEC := 2.5           # encounter scene length on the ship view
const FALLBACK := "stray"


static func for_voyage(result: Dictionary, notoriety: int, rng: RandomNumberGenerator) -> Array:
	var role := str(result.get("role", VoyageRules.NEUTRAL))
	var outcome := str(result.get("outcome", ""))
	match role:
		VoyageRules.TRADE:
			if outcome == VoyageRules.OUTCOME_EMPTY:
				return []
			if outcome == VoyageRules.OUTCOME_ROBBED:
				return ["raider", "raider", "raider"]
			return ["trader_barge", "patrol"] if notoriety >= PATROL_NOTORIETY else ["trader_barge"]
		VoyageRules.RAID:
			return ["trader_barge" if rng.randf() < RAID_BARGE_CHANCE else "collector"]
	if rng.randf() < LANTERN_CHANCE:
		return ["lantern"]
	return ["pilgrim" if rng.randf() < 0.5 else "collector"]


# Caption key for an encounter scene.
static func caption_key(result: Dictionary, ships: Array) -> String:
	if ships.is_empty():
		return ""
	match str(result.get("role", "")):
		VoyageRules.TRADE:
			if str(result.get("outcome", "")) == VoyageRules.OUTCOME_ROBBED:
				return "encounter.robbed"
			return "encounter.trade_patrol" if ships.has("patrol") else "encounter.trade"
		VoyageRules.RAID:
			return "encounter.raid"
	return "encounter.neutral." + str(ships[0])


static func for_mission(mission_def: Dictionary) -> String:
	return str(mission_def.get("npc_ship", FALLBACK))
