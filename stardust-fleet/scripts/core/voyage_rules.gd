# Role: Voyage rules: the ship's standing role (neutral / trade / raid) resolved every voyage (docs/design.md section 3-6)
# Usage: var r := VoyageRules.resolve("raid", VoyageRules.context(...), rng)
# Author: YeonJu / Version : 1.0
class_name VoyageRules
extends RefCounted

# Static rules only; GameState keeps the clock, applies results and saves the role.
# BETA DEFAULT (docs/BETA.md): every value below is an initial proposal to tune. NEEDS CONFIRMATION.

const NEUTRAL := "neutral"
const TRADE := "trade"
const RAID := "raid"
const ROLES := [NEUTRAL, TRADE, RAID]   # saved as index (progress.voyage_role)
const VOYAGE_SEC := 90                  # one voyage per 90 s, offline time counts
const MAX_CATCH_UP := 40                # voyages resolved at most after a long absence
const CARGO_PER_HULL := 10.0            # cargo capacity per built hull cell
const POWER_PER_HULL := 2.0             # hull adds to raid power (armor, guns)

# neutral: salvage and survey; safe, small yield, lowers notoriety.
const NEUTRAL_YIELD := {"scrap": 0.6, "ore": 0.2, "credit": 0.1}
const NEUTRAL_COIN_CHANCE := 0.3

# trade: sells stock from the hold for credits.
const SELL_SHARE := 0.5                 # sells up to half of each good in stock, limited by cargo
const PRICE := {"scrap": 0.5, "ore": 1.2, "fuel": 3.0}
const TRADE_CREW_BONUS := 0.10          # per onboard trade-role crew
const TRADE_HUB_BONUS := 0.15           # per trade hub room
const NOTORIETY_PRICE_CUT := 0.02       # per notoriety point
const PRICE_CUT_MAX := 0.5
const PIRATE_CHANCE := 0.10             # pirates may attack a trader
const PIRATE_LOSS := 0.3                # share of trade income lost when beaten

# raid: attacks a convoy; risky, big haul, raises notoriety.
const RAID_YIELD := {"scrap": 1.5, "ore": 0.6, "fuel": 0.15, "credit": 0.4}
const THREAT_BASE := 30.0
const THREAT_PER_CHAPTER := 0.5         # threat x (1 + 0.5 x (chapter - 1))
const NOTORIETY_MAX := 20

const OUTCOME_GREAT := "great"
const OUTCOME_SUCCESS := "success"
const OUTCOME_FAIL := "fail"
const OUTCOME_EMPTY := "empty"          # trader had nothing to sell
const OUTCOME_ROBBED := "robbed"        # trader met pirates and lost part of the income


static func role_index(role: String) -> int:
	return maxi(ROLES.find(role), 0)


static func role_at(index: int) -> String:
	return ROLES[clampi(index, 0, ROLES.size() - 1)]


static func cargo(hull_cells: int) -> float:
	return float(maxi(hull_cells, 0)) * CARGO_PER_HULL


static func raid_threat(chapter: int) -> float:
	return THREAT_BASE * (1.0 + THREAT_PER_CHAPTER * float(maxi(chapter, 1) - 1))


# ctx: {cargo, power, chapter, notoriety, trade_crew, trade_hubs, stock: {id: float}}
# Optional (OutfitRules.apply_to_voyage): guard (pirate chance cut), salvage (neutral yield multiplier).
static func context(hull_cells: int, crew_power: float, chapter: int, notoriety: int, trade_crew: int,
		trade_hubs: int, stock: Dictionary) -> Dictionary:
	return {"cargo": cargo(hull_cells), "power": crew_power + POWER_PER_HULL * float(hull_cells), "chapter": chapter,
		"notoriety": notoriety, "trade_crew": trade_crew, "trade_hubs": trade_hubs, "stock": stock}


# {role, outcome, gain: {id: float}, spend: {id: float}, notoriety_delta: int, chance}
static func resolve(role: String, ctx: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	match role:
		TRADE:
			return _trade(ctx, rng)
		RAID:
			return _raid(ctx, rng)
	return _neutral(ctx, rng)


static func _result(role: String, outcome: String) -> Dictionary:
	return {"role": role, "outcome": outcome, "gain": {}, "spend": {}, "notoriety_delta": 0, "chance": 1.0}


static func _neutral(ctx: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var r := _result(NEUTRAL, OUTCOME_SUCCESS)
	for id in NEUTRAL_YIELD:
		r["gain"][id] = float(ctx["cargo"]) * NEUTRAL_YIELD[id] * float(ctx.get("salvage", 1.0))
	if rng.randf() < NEUTRAL_COIN_CHANCE:
		r["gain"]["route_coin"] = 1.0
	r["notoriety_delta"] = -1 if int(ctx["notoriety"]) > 0 else 0
	return r


static func price_factor(ctx: Dictionary) -> float:
	var bonus := 1.0 + TRADE_CREW_BONUS * float(ctx["trade_crew"]) + TRADE_HUB_BONUS * float(ctx["trade_hubs"])
	var cut := minf(NOTORIETY_PRICE_CUT * float(ctx["notoriety"]), PRICE_CUT_MAX)
	return bonus * (1.0 - cut)


static func _trade(ctx: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var r := _result(TRADE, OUTCOME_SUCCESS)
	var room := float(ctx["cargo"])
	var income := 0.0
	for id in PRICE:
		var have := float(ctx["stock"].get(id, 0.0))
		var sell := floorf(minf(have * SELL_SHARE, room))
		if sell <= 0.0:
			continue
		r["spend"][id] = sell
		room -= sell
		income += sell * PRICE[id]
	if income <= 0.0:
		r["outcome"] = OUTCOME_EMPTY
		return r
	income *= price_factor(ctx)
	r["chance"] = MissionRules.success_chance(float(ctx["power"]), raid_threat(int(ctx["chapter"])))
	if rng.randf() < PIRATE_CHANCE * (1.0 - float(ctx.get("guard", 0.0))) and rng.randf() >= r["chance"]:
		r["outcome"] = OUTCOME_ROBBED
		income *= 1.0 - PIRATE_LOSS
	r["gain"]["credit"] = income
	return r


static func _raid(ctx: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var chance := MissionRules.success_chance(float(ctx["power"]), raid_threat(int(ctx["chapter"])))
	var roll := rng.randf()
	var outcome := OUTCOME_FAIL
	if roll < chance * MissionRules.GREAT_SHARE:
		outcome = OUTCOME_GREAT
	elif roll < chance:
		outcome = OUTCOME_SUCCESS
	var r := _result(RAID, outcome)
	r["chance"] = chance
	var mult: float = MissionRules.REWARD_MULT[outcome]
	for id in RAID_YIELD:
		r["gain"][id] = float(ctx["cargo"]) * RAID_YIELD[id] * mult
	r["notoriety_delta"] = 1 if int(ctx["notoriety"]) < NOTORIETY_MAX else 0
	return r
