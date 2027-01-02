# Role: Ending scenes, ending dex and the endless abyss lane (ending_endless_design.md)
# Usage: EndingRules.scene_ids("pioneer"); EndingRules.abyss_difficulty(3); EndingRules.abyss_reward(10)
# Author: YeonJu / Version : 1.0
class_name EndingRules
extends RefCounted

const CUT_SEC := 6.0
const HIDDEN_BIT := 8                 # endings_seen: bits 1/2/4 = pioneer/merchant/guardian, 8 = hidden scene given
const HIDDEN_DECO := "deco_core_01"   # star-dust core shard, for seeing all three endings
const ABYSS_SYSTEM := "sys_stardust_heart"
const ABYSS_BASE := 4650.0            # act 6 boss threat
const ABYSS_GROWTH := 1.25
const ABYSS_GAP_SEC := 3600
const ABYSS_GAP_NAV_SEC := 2400       # dark matter research "abyss navigation"
const ABYSS_SEC := 540
const ABYSS_DECO_EVERY := 10
const ABYSS_DECOS := ["deco_abyss_01", "deco_abyss_02", "deco_abyss_03", "deco_abyss_04", "deco_abyss_05", "deco_abyss_06"]


static func bit(kind: String) -> int:
	var i := GalaxyRules.END_KINDS.find(kind)
	return 1 << i if i >= 0 else 0


# Scenes of one ending: the common heart cut, then the three cuts of the leaning.
static func scene_ids(kind: String) -> Array:
	return ["heart", kind + "_1", kind + "_2", kind + "_3"]


static func abyss_difficulty(floor: int) -> float:
	return ABYSS_BASE * pow(ABYSS_GROWTH, maxi(floor, 1) - 1)


# Floor cleared: route coords, dark matter 2-5, and a rare decoration every 10th floor.
static func abyss_reward(floor: int) -> Dictionary:
	var deco := ""
	if floor % ABYSS_DECO_EVERY == 0:
		deco = str(ABYSS_DECOS[(floor / ABYSS_DECO_EVERY - 1) % ABYSS_DECOS.size()])
	return {"coords": 1 + floor / 3, "dark_matter": 2 + floor % 4, "deco": deco}


static func abyss_mission(floor: int) -> Dictionary:
	return {"id": "mission_abyss_%d" % floor, "name_key": "mission.abyss", "chapter": 6, "type": "boss", "npc_ship": "ashwing",
		"system": ABYSS_SYSTEM, "contest": true, "fleet": true, "abyss": floor, "node": "",
		"difficulty": abyss_difficulty(floor), "duration_sec": ABYSS_SEC, "use_battle_view": true, "rewards": {}}
