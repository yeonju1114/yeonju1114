# Role: Ambience and style-preference bonuses from decorations (docs/MODULE_SPECS.md section 4)
# Usage: var bonus := Ambience.ambience_bonus(Ambience.ship_ambience(room_values))
# Author: YeonJu / Version : 1.0
class_name Ambience
extends RefCounted

# NEEDS CONFIRMATION: all numbers are initial proposals, tune in prototype.
const ROOM_CAP := 20.0
const AMBIENCE_PER_POINT := 0.005
const AMBIENCE_BONUS_CAP := 0.5
const STYLE_BONUS_PER_MATCH := 0.03
const STYLE_BONUS_CAP := 0.15
const RACE_STYLE := {
	"human": "cozy",
	"android": "tech",
	"demon": "neon",
	"xeno": "organic",
	"cyborg": "ruin",
	"ether": "void",
}


# min(ROOM_CAP, ambience_base + sum of decoration ambience_points)
static func room_ambience(ambience_base: float, deco_points: Array) -> float:
	var total: float = ambience_base
	for p in deco_points:
		total += float(p)
	return minf(ROOM_CAP, total)


# Sum over every room of the ship (non-production rooms included).
static func ship_ambience(room_values: Array) -> float:
	var total := 0.0
	for v in room_values:
		total += float(v)
	return total


# Ship-wide bonus, applied equally to every production room.
static func ambience_bonus(ship_value: float) -> float:
	return minf(AMBIENCE_BONUS_CAP, ship_value * AMBIENCE_PER_POINT)


# Per room. Each decoration counts once if any working crew prefers its style.
static func style_bonus(crew_races: Array, deco_styles: Array) -> float:
	var preferred := {}
	for race in crew_races:
		var style: String = str(RACE_STYLE.get(str(race), ""))
		if style != "":
			preferred[style] = true
	var matches := 0
	for s in deco_styles:
		if preferred.has(str(s)):
			matches += 1
	return minf(STYLE_BONUS_CAP, STYLE_BONUS_PER_MATCH * float(matches))
