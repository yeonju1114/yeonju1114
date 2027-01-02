# Role: Static rules for items, crew equipment, exterior parts, paint and support rooms (design.md 3-7)
# Usage: var fx := OutfitRules.part_effects(parts, part_defs); var drops := OutfitRules.roll_drops("raid", "success", rng)
# Author: YeonJu / Version : 1.0
class_name OutfitRules
extends RefCounted

# NEEDS CONFIRMATION: every value below is an initial proposal to tune in the beta.

const SLOTS := ["weapon", "armor", "tool"]
const PAINT_CHANNELS := ["hull", "stripe", "pattern", "emblem", "lights"]
# Colors for hull / stripe; index 0 of hull keeps the palette's own hull colors.
const HULL_COLORS := ["", "#3d5a80", "#5f6b3a", "#c9ccd1", "#9b2f2f", "#2b2d36", "#4d5a34", "#1b2036", "#7a1f2b"]  # 6-8 medal shop
const STRIPE_COLORS := ["#e0b040", "#e8e8e8", "#d0503c", "#4fb3d9", "#7dff9a", "#b07ae0"]
const PATTERNS := ["none", "stripe", "double", "hazard"]
const EMBLEMS := ["none", "star", "skull", "coin", "wing", "planet", "swords"]  # 6 medal shop
const PAINT_COUNT := {"hull": 9, "stripe": 6, "pattern": 4, "emblem": 7, "lights": 5}
const MEDAL_PAINTS := {"hull": [6, 7, 8], "emblem": [6]}   # only from the war medal shop (war_medal_design.md 2)
const PAINT_COST := {"hull": 200.0, "stripe": 100.0, "pattern": 150.0, "emblem": 300.0, "lights": 150.0}  # credits, once per option
const PAINT_RESOURCE := "credit"
const NAME_MAX := 16                # ship nameplate characters
const LIGHT_COLORS := ["#ffd27a", "#8fd8ff", "#9affc8", "#ff9a7a", "#e8dcff"]  # window lights, index 0 = warm default
const WEAR_USED_VOYAGES := 50       # voyages since the last repaint before the hull looks used
const REPAINT_COST := 100.0         # credits for "paint like new"

const PART_SLOTS_BASE := 1         # exterior part slots = base + ship tier
const INTERVAL_MIN := 0.5          # engines can halve the voyage interval at most
const GUARD_MAX := 0.8

# Support rooms (module.json): effect per room level, counted up to ROOM_LEVEL_CAP.
const ROOM_LEVEL_CAP := 5
const CARGO_HOLD_PER_LEVEL := 0.15   # voyage cargo +15% per level
const GUN_DECK_POWER := 20.0         # voyage power per level
const GUN_DECK_GUARD := 0.05         # pirate guard per level
const WORKSHOP_ID := "module_workshop"
const CARGO_HOLD_ID := "module_cargo_hold"
const GUN_DECK_ID := "module_gun_deck"

# Voyage material drops: role -> {item id: chance}. Great results drop 2, fail / empty / robbed none
# (robbed trade still keeps its fabric). Rolled on a separate seeded rng so voyage results do not change.
const DROPS := {
	"neutral": {"item_alloy_01": 0.5, "item_fabric_01": 0.2},
	"trade": {"item_fabric_01": 0.5, "item_circuit_01": 0.25},
	"raid": {"item_alloy_01": 0.6, "item_circuit_01": 0.4, "item_crystal_01": 0.1},
}


# v3.9-b part tiers (parts_props_design.md 1): two of the same part and tier + cost -> one of the next tier.
# A tier 2+ part is kept under "<part id>@<tier>" in items and parts; a plain id is tier 1 (old saves).
const TIER_MAX := 4
const TIER_MULT := [1.0, 1.8, 3.0, 4.5]
const TIER_COLORS := ["#9a9ea6", "#6cc36a", "#4f8fe0", "#f2c24a"]   # grey, green, blue, gold (card grades)
const MERGE_COST := {2: {"credit": 600, "item_alloy_01": 6, "item_circuit_01": 1},
	3: {"credit": 2400, "item_alloy_01": 12, "item_circuit_01": 4},
	4: {"credit": 9000, "item_circuit_01": 8, "item_crystal_01": 3}}
const MERGE_CHAPTER := {2: 2, 3: 4, 4: 5}   # tier -> act it opens; the workshop level must reach the tier too
const RATE_CAP := {"interval": 0.30, "production": 0.15, "salvage": 0.60}   # per part, after the tier multiplier


static func part_base(key: String) -> String:
	return key.get_slice("@", 0)


static func part_tier(key: String) -> int:
	return clampi(int(key.get_slice("@", 1)), 1, TIER_MAX) if key.contains("@") else 1


static func part_key(base: String, tier: int) -> String:
	return base if tier <= 1 else "%s@%d" % [base, tier]


# Effect of one part at its tier (rate effects capped).
static func part_value(def: Dictionary, tier: int) -> float:
	var v := float(def.get("value", 0.0)) * float(TIER_MULT[clampi(tier, 1, TIER_MAX) - 1])
	var key := str(def.get("effect", ""))
	return minf(v, float(RATE_CAP[key])) if RATE_CAP.has(key) else v


static func part_slots(ship_tier: int) -> int:
	return PART_SLOTS_BASE + maxi(ship_tier, 1)


# Sum of exterior part effects: {interval, cargo, power, guard, production, salvage}.
static func part_effects(parts: Array, part_defs: Dictionary) -> Dictionary:
	var fx := {"interval": 0.0, "cargo": 0.0, "power": 0.0, "guard": 0.0, "production": 0.0, "salvage": 0.0,
		"war_guard": 0.0, "war_medal": 0.0}
	for part_id in parts:
		var def: Dictionary = part_defs.get(part_base(str(part_id)), {})
		var key := str(def.get("effect", ""))
		if fx.has(key):
			fx[key] += part_value(def, part_tier(str(part_id)))
	return fx


# Support room effects from [{id: module id, level}] (only built rooms are passed in).
static func room_effects(rooms: Array) -> Dictionary:
	var fx := {"cargo": 0.0, "power": 0.0, "guard": 0.0, "workshop": 0}
	for r in rooms:
		var lv := mini(int(r.get("level", 1)), ROOM_LEVEL_CAP)
		match str(r.get("id", "")):
			CARGO_HOLD_ID:
				fx["cargo"] += CARGO_HOLD_PER_LEVEL * lv
			GUN_DECK_ID:
				fx["power"] += GUN_DECK_POWER * lv
				fx["guard"] += GUN_DECK_GUARD * lv
			WORKSHOP_ID:
				fx["workshop"] = maxi(int(fx["workshop"]), int(r.get("level", 1)))
	return fx


# Applies part + room effects to a VoyageRules context (returns a copy).
static func apply_to_voyage(ctx: Dictionary, parts_fx: Dictionary, rooms_fx: Dictionary) -> Dictionary:
	var out := ctx.duplicate()
	out["cargo"] = float(ctx["cargo"]) * (1.0 + float(parts_fx["cargo"]) + float(rooms_fx["cargo"]))
	out["power"] = float(ctx["power"]) + float(parts_fx["power"]) + float(rooms_fx["power"])
	out["guard"] = minf(float(parts_fx["guard"]) + float(rooms_fx["guard"]), GUARD_MAX)
	out["salvage"] = 1.0 + float(parts_fx["salvage"])
	return out


static func voyage_interval(base_sec: int, parts_fx: Dictionary) -> int:
	return int(round(float(base_sec) * maxf(1.0 - float(parts_fx["interval"]), INTERVAL_MIN)))


# Equipment bonus of one crew: {power, work} from its equipped item ids.
static func gear_bonus(equipped: Dictionary, item_defs: Dictionary) -> Dictionary:
	var out := {"power": 0.0, "work": 0.0}
	for slot in equipped:
		var def: Dictionary = item_defs.get(equipped[slot], {})
		out["power"] += float(def.get("power", 0.0))
		out["work"] += float(def.get("work", 0.0))
	return out


# {item id: count}; outcome decides the count (great 2, success 1, other 0 except a robbed trade).
static func roll_drops(role: String, outcome: String, rng: RandomNumberGenerator) -> Dictionary:
	var count := 0
	match outcome:
		"great":
			count = 2
		"success", "robbed":
			count = 1
	var out := {}
	if count == 0:
		return out
	var table: Dictionary = DROPS.get(role, {})
	var ids: Array = table.keys()
	ids.sort()
	for id in ids:
		if rng.randf() < float(table[id]):
			out[id] = count
	return out


static func paint_cost(channel: String) -> float:
	return float(PAINT_COST.get(channel, 0.0))


# Cosmetic wear: "new", "used" (WEAR_USED_VOYAGES since the last repaint) or "patched" (a failed or robbed voyage since).
static func wear_state(voyages: int, wear_base: int, patches: int) -> String:
	if patches > 0:
		return "patched"
	if voyages - wear_base >= WEAR_USED_VOYAGES:
		return "used"
	return "new"
