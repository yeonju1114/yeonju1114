# Role: First 30 minutes guide (onboarding_design.md): Mochi's 10 steps from data/tutorial.json, rewards, open tabs
# Usage: TutorialRules.advance(state) each second; TutorialRules.page_open(state, "summon") for the bottom menu
# Author: YeonJu / Version : 1.0
class_name TutorialRules
extends RefCounted

const OFF := 0        # old saves and tests: no guide, every tab open
const DONE := 11
const SKIPPED := 99
const FIRST_SUMMON_MIN_GRADE := 2   # the first summon during the guide is at least 2 stars (shown with the rates)


static func step(g: GameState) -> int:
	return int(g.progress.get("tutorial_step", OFF))


static func count(g: GameState) -> int:
	return g.tutorial_steps.size()


static func active(g: GameState) -> bool:
	var s := step(g)
	return s >= 1 and s <= count(g)


static func current(g: GameState) -> Dictionary:
	return g.tutorial_steps[step(g) - 1] if active(g) else {}


static func start(g: GameState) -> void:
	g.progress["tutorial_step"] = 1 if count(g) > 0 else OFF


static func skip(g: GameState) -> void:
	g.progress["tutorial_step"] = SKIPPED


# Tabs open from the steps reached so far; every tab once the guide is done, skipped or off.
static func page_open(g: GameState, page: String) -> bool:
	if not active(g):
		return true
	for i in step(g):
		if (g.tutorial_steps[i]["unlock_tabs"] as Array).has(page):
			return true
	return false


# Tabs the step `s` (1-based) opens, for the "new" tag.
static func opens(g: GameState, s: int) -> Array:
	if s < 1 or s > count(g):
		return []
	return g.tutorial_steps[s - 1]["unlock_tabs"]


static func is_done(g: GameState, cond: String) -> bool:
	var parts := cond.split(":")
	match parts[0]:
		"room_built":
			for id in g.layout.instance_ids():
				if str(g.layout.get_module(id)["id"]) == parts[1]:
					return true
			return false
		"room_level":
			for id in g.layout.instance_ids():
				if int(g.layout.get_module(id)["level"]) >= int(parts[1]):
					return true
			return false
		"crew_assigned":
			for c in g.layout.assigned_crew():
				if int(g.layout.assigned_crew()[c]) != ShipLayout.EXPEDITION:
					return true
			return false
		"mission_sent":
			return not g.missions.active.is_empty() or g._total_clears() > 0
		"mission_cleared":
			return g._total_clears() > 0
		"deco_placed":
			for id in g.layout.instance_ids():
				for d in g.layout.room_decorations(id):
					if str(d) != "":
						return true
			return false
		"summon_count":
			return int(g.progress.get("summons", 0)) > 0
		"story":
			return g.missions.has_story_flag(parts[1])
	return false   # "ready": waits for the player's ack


# Moves past every finished step. ack = the player pressed OK on the greeting. Returns the steps finished now.
static func advance(g: GameState, ack: bool = false) -> Array:
	var out: Array = []
	while active(g):
		var st: Dictionary = current(g)
		var cond := str(st["done_when"])
		if not (is_done(g, cond) or (ack and cond == "ready")):
			break
		ack = false
		_pay(g, st["reward"])
		out.append(st)
		g.progress["tutorial_step"] = step(g) + 1 if step(g) < count(g) else DONE
	return out


static func _pay(g: GameState, reward: Dictionary) -> void:
	for id in reward:
		if MissionRules.CURRENCY_IDS.has(id):
			g.inventory.add_currency(str(id), int(reward[id]))
		else:
			g.resources[id] = g.get_amount(str(id)).add(BigNum.from_float(float(reward[id])))
