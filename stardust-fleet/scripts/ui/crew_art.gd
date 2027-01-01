# Role: Crew character art drawn from parts (race body/head, role clothes, grade trim), used for room sprites and portraits
# Usage: CrewArt.draw_figure(canvas_item, feet_pos, scale, CrewArt.look_for(crew_def), time_sec)
# Author: YeonJu / Version : 1.0
class_name CrewArt
extends RefCounted

# Art direction v2.0 (docs/art_design.md section 5). All shapes are original to this game.
# Units: 1 unit = 1 px at the 64 px room cell (960x540 base). Origin = feet center, y up is negative.
# Figure height is about 46 units; the head is big on purpose (readable at small sizes).

const RACES := ["human", "android", "demon", "xeno", "cyborg", "ether"]
const ROLES := ["mining", "refining", "trade", "combat", "explore", "repair"]
const PARTS := 4  # head / eye / deco variants per race (crew.json portrait_parts 0..3)
const FIGURE_H := 50.0  # v3.3: a plain 5-head figure is 50 px tall at scale 1, head about 10 px (character_design.md 4-6)
const UNIT := FIGURE_H / (70.0 * CrewFigure.HEADS_K)  # px per CrewFigure unit (5 heads = 50 units)
const PORTRAIT_UNITS := 22.0   # head and shoulders shown in a portrait
const OUTLINE_W := 1.6

const OUTLINE := Color("#1b1517")
const BOOTS := Color("#2d2a33")
const SHADOW := Color(0, 0, 0, 0.28)
const WHITE := Color("#fbf7ee")

# Grade colors follow design.md 5-1: gray, green, blue, purple, gold.
const GRADE_COLORS := [Color("#9a9ea6"), Color("#6cc36a"), Color("#4f8fe0"), Color("#a46be0"), Color("#f2c24a")]

const ROLE_COLORS := {
	"mining": Color("#d98a3a"), "refining": Color("#3fa7a0"), "trade": Color("#6aa84f"),
	"combat": Color("#b8433a"), "explore": Color("#4a7fc1"), "repair": Color("#c9a83a"),
}
const ROLE_DEFAULT := Color("#8a8f99")

# Per race: 4 skin (body) tones chosen by portrait_parts.eye, 4 feature colors chosen by portrait_parts.head.
const SKIN := {
	"human": [Color("#f1c9a5"), Color("#d9a77c"), Color("#a8754f"), Color("#6e4a32")],
	"android": [Color("#d7dee6"), Color("#b8c4cf"), Color("#e8e2d0"), Color("#9aa7b5")],
	"demon": [Color("#c4473f"), Color("#8e3a5e"), Color("#6a4a8c"), Color("#a3343a")],
	"xeno": [Color("#7fcf7a"), Color("#5fb8a8"), Color("#b6d66a"), Color("#8a7fd6")],
	"cyborg": [Color("#f1c9a5"), Color("#d9a77c"), Color("#a8754f"), Color("#6e4a32")],
	"ether": [Color("#b9a4f2"), Color("#8fd3ff"), Color("#f2a4e0"), Color("#c8f2ff")],
}
const FEATURE := {
	"human": [Color("#3a2a20"), Color("#8a5a2b"), Color("#d8b25a"), Color("#b6462f")],   # hair
	"android": [Color("#5ff2ff"), Color("#ffd35f"), Color("#7dff9a"), Color("#ff7ad9")], # LED
	"demon": [Color("#2b1d1a"), Color("#e8d9b8"), Color("#3d2f4f"), Color("#5a2a1c")],   # horns
	"xeno": [Color("#4f9a4c"), Color("#3a857a"), Color("#86a646"), Color("#5f55a8")],    # tentacles / spots
	"cyborg": [Color("#2a2a2a"), Color("#6b4a2b"), Color("#c9c9c9"), Color("#2f4f6b")],  # hair
	"ether": [Color("#ffffff"), Color("#fff3a8"), Color("#ffd1f4"), Color("#c8fff4")],   # core glow
}
const METAL := Color("#8d969e")
const LENS := Color("#ff4a3d")
const DEMON_GLOW := Color("#ffd23f")
const CRACK := Color("#ff9a3c")
const SCARF := [Color("#e8d9b8"), Color("#d05a5a"), Color("#5a8ad0"), Color("#e0b040")]


# Normalized look from a crew.json entry. Unknown race falls back to human, parts wrap 0..3.
static func look_for(def: Dictionary) -> Dictionary:
	var parts: Dictionary = def.get("portrait_parts", {}) if def.get("portrait_parts") is Dictionary else {}
	var race := str(def.get("race", "human"))
	if not RACES.has(race):
		race = "human"
	return {
		"id": str(def.get("id", "")),
		"race": race,
		"grade": clampi(int(def.get("grade", 1)), 1, 5),
		"role": str(def.get("role", "")),
		"head": posmod(int(parts.get("head", 0)), PARTS),
		"eye": posmod(int(parts.get("eye", 0)), PARTS),
		"deco": posmod(int(parts.get("deco", 0)), PARTS),
		"identity": str(def.get("identity", "")),
		"body": def.get("body", {}) if def.get("body") is Dictionary else {},
		"look_slots": def.get("look_slots", {}) if def.get("look_slots") is Dictionary else {},
	}


# ------------------------------------------------------------------ v3 figure parameters (character_design.md 3-4, 4-5, 5)

# Hair style and personal marks for crew without a lead identity, picked by portrait_parts.head / deco.
const HAIR_STYLES := {
	"human": ["short", "bob", "tied", "long"], "cyborg": ["undercut", "short", "spiky", "low_bun"],
	"demon": ["short", "swept", "mohawk", "long"],
}
const DECO_MARKS := {
	"human": [[], ["goggles"], ["scarf"], ["backpack"]], "android": [[], ["scarf"], ["backpack"], ["goggles"]],
	"demon": [[], ["horn_ring"], ["broken_horn"], ["scarf"]], "xeno": [[], ["beads"], ["backpack"], ["scarf"]],
	"cyborg": [[], ["goggles"], ["backpack"], ["glasses"]], "ether": [[], [], [], []],
}
const EXPRESSIONS := ["calm", "grin", "tired", "fierce"]


# Parameters for CrewFigure.draw from a look (look_for + "gear" {slot: grade} + optional "mode" "work" | "sortie").
# Body: crew.json "body", else one of the race body variants (CrewFigure.RANGE31) chosen from the crew id, so the
# same crew always has the same body. Leads (crew.json "identity") get their v3.2 identity slots.
static func figure_params(look: Dictionary) -> Dictionary:
	var race: String = look.get("race", "human")
	var skin: Color = SKIN[race][int(look.get("eye", 0))]
	skin.a = 1.0
	var c := {"race": race, "grade": int(look.get("grade", 1)), "job": role_color(str(look.get("role", ""))), "skin": skin,
		"mode": "sortie" if str(look.get("mode", "")) == "sortie" else "work"}
	var head := int(look.get("head", 0))
	var deco := int(look.get("deco", 0))
	if HAIR_STYLES.has(race):
		c["hair_style"] = HAIR_STYLES[race][head]
		c["hair"] = FEATURE[race][head]
	c["marks"] = (DECO_MARKS[race][deco] as Array).duplicate()
	if race == "human" or race == "demon" or race == "cyborg":
		c["expr"] = EXPRESSIONS[(head + deco) % EXPRESSIONS.size()]
	var ls: Dictionary = look.get("look_slots", {})
	if not ls.is_empty() and not CrewFigure.HERO32.has(str(look.get("identity", ""))):  # v3.9-b gacha look slots
		c["hair_style"] = str(ls.get("hair", c.get("hair_style", "short")))
		c["hair"] = FEATURE[race][head] if race in ["human", "demon", "cyborg"] else Color("#d8d0c0")
		var mk := str(ls.get("mark", ""))
		if mk == "goggles":
			(c["marks"] as Array).append("goggles")
		elif mk != "":
			c["face_marks"] = [mk]
		if ls.has("prop"):
			c["prop"] = str(ls["prop"])
	var body: Dictionary = look.get("body", {})
	if body.is_empty():
		var variants: Array = CrewFigure.RANGE31[race]
		var key := str(look.get("id", ""))
		var pick := posmod(hash(key), variants.size()) if not key.is_empty() else (head + deco) % variants.size()
		body = variants[pick]
	for k in body:
		c[k] = body[k]
	var lead := str(look.get("identity", ""))
	if CrewFigure.HERO32.has(lead):
		var hero: Dictionary = CrewFigure.HERO32[lead]
		for k in hero:
			if k != "race" and k != "grade" and k != "gear":
				c[k] = hero[k]
		if CrewFigure.CAST31.has(lead):
			for k in CrewFigure.CAST31[lead]:
				c[k] = CrewFigure.CAST31[lead][k]
	var over: Dictionary = look.get("overrides", {})
	for k in over:
		c[k] = over[k]
	var gear: Dictionary = {}
	if CrewFigure.HERO32.has(lead):
		gear = (CrewFigure.HERO32[lead].get("gear", {}) as Dictionary).duplicate()
	var worn: Dictionary = look.get("gear", {})
	for slot in worn:
		gear[slot] = worn[slot]
	c["gear"] = gear
	if look.get("ship", false):
		c["ship"] = true
	return c


# Captain Nova: three choices each for hair, skin and coat; her lantern, grin and bandage stay (character_design.md 3-4).
const CAPTAIN_HAIR := [{"hair_style": "wild", "hair": Color("#e8743a")}, {"hair_style": "bob", "hair": Color("#2a1e1a")},
	{"hair_style": "tied", "hair": Color("#d8b25a")}]
const CAPTAIN_SKIN := [Color("#f1c9a5"), Color("#c98e64"), Color("#6e4a32")]
const CAPTAIN_COAT := [{"coat": Color("#2f7f7a"), "coat_trim": Color("#e8743a")},
	{"coat": Color("#7a2f3a"), "coat_trim": Color("#e0b040")}, {"coat": Color("#3a4a7a"), "coat_trim": Color("#8fd8ff")}]


# Look for the captain figure from GameState.captain_look() ({hair, skin, coat} indexes).
static func captain_look(pick: Dictionary) -> Dictionary:
	var look := look_for({"id": "captain_nova", "race": "human", "grade": 3, "identity": "nova"})
	var over: Dictionary = {}
	for k in CAPTAIN_HAIR[clampi(int(pick.get("hair", 0)), 0, 2)]:
		over[k] = CAPTAIN_HAIR[clampi(int(pick.get("hair", 0)), 0, 2)][k]
	over["skin"] = CAPTAIN_SKIN[clampi(int(pick.get("skin", 0)), 0, 2)]
	var coat: Dictionary = CAPTAIN_COAT[clampi(int(pick.get("coat", 0)), 0, 2)]
	for k in coat:
		over[k] = coat[k]
	look["overrides"] = over
	return look


# Standing height in px at scale 1.
static func figure_height(look: Dictionary) -> float:
	return CrewFigure.height_units(figure_params(look)) * UNIT


# {slot: grade} of equipped items (0 = empty) for drawing gear (design.md 3-7).
static func gear_look(equipped: Dictionary, item_defs: Dictionary) -> Dictionary:
	var out := {}
	for slot in equipped:
		out[slot] = clampi(int(item_defs.get(equipped[slot], {}).get("grade", 1)), 1, 4)
	return out


static func grade_color(grade: int) -> Color:
	return GRADE_COLORS[clampi(grade, 1, 5) - 1]


static func role_color(role: String) -> Color:
	return ROLE_COLORS.get(role, ROLE_DEFAULT)


static func skin_color(look: Dictionary) -> Color:
	var c: Color = SKIN[look["race"]][look["eye"]]
	if look["race"] == "ether":
		c.a = 0.62
	return c


static func feature_color(look: Dictionary) -> Color:
	return FEATURE[look["race"]][look["head"]]


# Idle bob in units: 2 frames (design.md 10: idle 2 frames). Ether floats instead.
static func bob(look: Dictionary, t: float) -> float:
	if look["race"] == "ether":
		return -3.0 + sin(t * 2.4) * 1.5
	return -1.0 if int(t * 2.0) % 2 == 1 else 0.0


# ------------------------------------------------------------------ public draw

# Whole body standing on feet_pos. facing = 1 (right) or -1 (left). walk >= 0 is the walk cycle phase
# (radians); legs step and arms swing. -1 = standing (idle breathing only).
static func draw_figure(ci: CanvasItem, feet_pos: Vector2, scale: float, look: Dictionary, t: float = 0.0,
		facing: int = 1, walk: float = -1.0) -> void:
	var b := 0.0 if look.get("race", "") == "ether" or walk >= 0.0 else bob(look, t) * 0.6
	CrewFigure.draw(ci, feet_pos + Vector2(0, b * scale), scale * UNIT, figure_params(look), t, float(facing), walk)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# Head and shoulders inside rect, with grade frame (list rows, crew tab, summon result).
static func draw_portrait(ci: CanvasItem, rect: Rect2, look: Dictionary, t: float = 0.0, framed: bool = true) -> void:
	if framed:
		ci.draw_rect(rect, Color("#241c1f"))
		ci.draw_rect(rect.grow(-1), grade_color(look["grade"]).darkened(0.55))
	var p := figure_params(look)
	var s := rect.size.y / PORTRAIT_UNITS
	var feet := rect.position + Vector2(rect.size.x * 0.5, (CrewFigure.height_units(p) + 2.0) * s)
	CrewFigure.draw(ci, feet, s, p, t)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if framed:
		ci.draw_rect(rect, grade_color(look["grade"]), false, 2.0)


# Small thought bubble above a figure (needs / mood proposal, docs/art_design.md 5-7). kind: rest, happy, work, upset
static func draw_mood(ci: CanvasItem, pos: Vector2, scale: float, kind: String) -> void:
	ci.draw_set_transform(pos, 0.0, Vector2(scale, scale))
	_fill(ci, _ellipse(Vector2(0, -6), 8, 6.5), WHITE)
	_fill(ci, _circle(Vector2(-3, 2.5), 1.6, 10), WHITE)
	match kind:
		"rest":
			_line(ci, [Vector2(-3, -9), Vector2(2, -9), Vector2(-3, -4), Vector2(2, -4)], Color("#4f6fb0"), 1.4)
		"happy":
			_fill(ci, _heart(Vector2(0, -6), 3.2), Color("#e0506a"), false)
		"work":
			_fill(ci, _rrect(Rect2(-3.5, -9.5, 7, 7), 1.2), Color("#d98a3a"), false)
			_line(ci, [Vector2(-1.5, -6), Vector2(1.5, -6)], WHITE, 1.2)
		_:
			_line(ci, [Vector2(-3.5, -8.5), Vector2(3.5, -3.5)], Color("#c2412d"), 1.6)
			_line(ci, [Vector2(3.5, -8.5), Vector2(-3.5, -3.5)], Color("#c2412d"), 1.6)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ------------------------------------------------------------------ figure (v2.2 natural proportions)

# Body skeleton in units (feet at 0). About 5.5 heads tall: head center HEAD_Y, shoulders SHOULDER_Y,
# hips HIP_Y, knees KNEE_Y. The head is drawn with the v2.1 head code scaled by HEAD_SCALE.
const HEAD_SCALE := 0.44
const HEAD_Y := -41.5
const NECK_Y := -36.5
const SHOULDER_Y := -34.5
const WAIST_Y := -26.0
const HIP_Y := -21.5
const KNEE_Y := -11.0
const LIMB_OUT := 4.4      # outline width of arms and legs
const LIMB_IN := 3.0       # fill width
const PANTS := Color("#3a3b46")
const PORTRAIT_TOP := 49.0     # portrait shows y -49 .. -31 (head and shoulders)
const PORTRAIT_BOTTOM := 31.0
static var _outline_mult := 1.0


# Per race: [shoulder half width, waist half width, hip half width, hand y, limb fill width]
const BUILD := {
	"human": [6.6, 4.8, 5.4, -20.5, 3.0], "android": [7.2, 5.4, 5.6, -20.5, 3.0],
	"demon": [8.2, 5.2, 5.6, -20.0, 3.4], "xeno": [5.2, 5.0, 6.8, -17.5, 2.4],
	"cyborg": [6.8, 4.9, 5.4, -20.5, 3.0], "ether": [6.0, 4.0, 4.0, -21.0, 2.6],
}


static func _figure(ci: CanvasItem, look: Dictionary, t: float, pos: Vector2, sc: Vector2, portrait: bool,
		walk: float) -> void:
	ci.draw_set_transform(pos, 0.0, sc)
	var race: String = look["race"]
	var grade: int = look["grade"]
	var b := bob(look, t) * 0.5
	var skin := skin_color(look)
	var clothes := role_color(look["role"])
	var build: Array = BUILD[race]
	var sw: float = build[0]
	var step := sin(walk) if walk >= 0.0 else 0.0
	if grade >= 5 and not portrait:
		var aura := grade_color(5)
		aura.a = 0.14
		ci.draw_colored_polygon(_ellipse(Vector2(0, -24 + b), 17, 26, 28), aura)
	if not portrait:
		ci.draw_colored_polygon(_ellipse(Vector2(0, 0), 8, 2, 16), SHADOW)
		_behind(ci, look, b, t)
	if grade >= 4 and not portrait:
		_fill(ci, PackedVector2Array([Vector2(-sw + 0.5, SHOULDER_Y + b), Vector2(sw - 0.5, SHOULDER_Y + b),
			Vector2(sw + 2.5, -9), Vector2(0, -7.5), Vector2(-sw - 2.5, -9)]), grade_color(grade).darkened(0.25))
	if not portrait:
		_legs(ci, look, b, step, t)
	var gear: Dictionary = look.get("gear", {})
	if int(gear.get("armor", 0)) >= 4 and not portrait:
		ci.draw_colored_polygon(_ellipse(Vector2(0, -22 + b), 13, 25, 28), Color(0.5, 0.85, 1.0, 0.13 + 0.05 * sin(t * 2.5)))
	_torso(ci, look, b, skin, clothes, portrait)
	if int(gear.get("armor", 0)) > 0:
		_armor(ci, look, b, int(gear["armor"]), portrait)
	if not portrait:
		_arms(ci, look, b, step, skin, clothes)
		if int(gear.get("tool", 0)) > 0:
			_tool(ci, look, b, step, int(gear["tool"]), t)
		if int(gear.get("weapon", 0)) > 0:
			_weapon(ci, look, b, step, int(gear["weapon"]), t)
	# head in its own transform: the v2.1 head drawn at HEAD_SCALE around the head center
	var head_c := Vector2(0, HEAD_Y + b)
	ci.draw_set_transform(pos + head_c * sc, 0.0, sc * HEAD_SCALE)
	_outline_mult = 1.6
	if race == "xeno":
		_xeno_tentacles(ci, look)
	_head(ci, look, Vector2.ZERO, skin)
	_outline_mult = 1.0
	ci.draw_set_transform(pos, 0.0, sc)
	if grade >= 5 and not portrait:
		_fill(ci, _star(Vector2(-2.6, SHOULDER_Y + 4 + b), 1.8), grade_color(5))


static func _torso(ci: CanvasItem, look: Dictionary, b: float, skin: Color, clothes: Color, portrait: bool) -> void:
	var race: String = look["race"]
	var grade: int = look["grade"]
	var build: Array = BUILD[race]
	var sw: float = build[0]
	var ww: float = build[1]
	var hw: float = build[2]
	var top := SHOULDER_Y + b
	# neck
	_fill(ci, _rrect(Rect2(-1.5, NECK_Y - 1 + b, 3, 3), 0.8), skin.darkened(0.12))
	var torso: PackedVector2Array
	if race == "android":
		torso = PackedVector2Array([Vector2(-sw, top), Vector2(sw, top), Vector2(sw - 0.5, top + 4), Vector2(ww, WAIST_Y + b),
			Vector2(hw, HIP_Y), Vector2(-hw, HIP_Y), Vector2(-ww, WAIST_Y + b), Vector2(-sw + 0.5, top + 4)])
	else:
		torso = PackedVector2Array([Vector2(-sw + 1.2, top - 0.6), Vector2(sw - 1.2, top - 0.6), Vector2(sw, top + 1.4),
			Vector2(sw - 0.6, top + 5), Vector2(ww, WAIST_Y + b), Vector2(hw, HIP_Y), Vector2(-hw, HIP_Y),
			Vector2(-ww, WAIST_Y + b), Vector2(-sw + 0.6, top + 5), Vector2(-sw, top + 1.4)])
	if portrait:  # cut the torso at the portrait's bottom edge
		for k in torso.size():
			torso[k].y = minf(torso[k].y, -PORTRAIT_BOTTOM)
	if race == "ether":
		var robe := clothes
		robe.a = 0.6
		_fill(ci, torso, robe)
		var core: Color = FEATURE["ether"][look["head"]]
		if not portrait:
			core.a = 0.4
			ci.draw_colored_polygon(_circle(Vector2(0, top + 6), 3.2, 14), core)
			core.a = 1.0
			ci.draw_colored_polygon(_circle(Vector2(0, top + 6), 1.5, 12), core)
	elif portrait:
		_shaded(ci, torso, clothes)
	else:
		_shaded(ci, torso, clothes)
		# jacket seam, pockets and belt
		_line(ci, [Vector2(0, top + 1), Vector2(0, WAIST_Y + b + 1)], clothes.darkened(0.25), 0.7)
		ci.draw_colored_polygon(_rrect(Rect2(-hw + 0.2, HIP_Y - 2.2, (hw - 0.2) * 2, 1.6), 0.3), clothes.darkened(0.4))
		ci.draw_colored_polygon(_rrect(Rect2(-1, HIP_Y - 2.3, 2, 1.8), 0.3), Color("#c9b27a"))
	if race == "android":
		_fill(ci, _rrect(Rect2(-sw - 1, top - 0.5, 3.4, 3), 1), skin)
		_fill(ci, _rrect(Rect2(sw - 2.4, top - 0.5, 3.4, 3), 1), skin)
		if not portrait:
			ci.draw_colored_polygon(_circle(Vector2(0, top + 5), 1.3, 10), feature_color(look))
			ci.draw_colored_polygon(_circle(Vector2(0, top + 5), 2.4, 12), Color(feature_color(look), 0.25))
	if race == "cyborg":
		_fill(ci, _rrect(Rect2(sw - 3, top - 0.5, 4, 3.4), 1), METAL)
		ci.draw_colored_polygon(_circle(Vector2(sw - 1, top + 1.2), 0.7, 8), LENS)
	if look["deco"] == 2:
		_fill(ci, _rrect(Rect2(-3.6, NECK_Y + b, 7.2, 2.4), 1.2), SCARF[look["head"]])
		if not portrait:
			_fill(ci, _rrect(Rect2(-3.4, NECK_Y + 1.8 + b, 1.8, 5), 0.9), SCARF[look["head"]])
	# grade: collar, shoulder pips (grade - 1), armband from grade 3, chest badge below 5
	_fill(ci, _rrect(Rect2(-3.4, NECK_Y + 0.8 + b, 6.8, 1.8), 0.8), grade_color(grade))
	for i in grade - 1:
		ci.draw_colored_polygon(_circle(Vector2(sw - 2.2 - i * 1.5, top + 1.4), 0.6, 8), grade_color(grade).lightened(0.3))
	if grade < 5 and race != "ether" and not portrait:
		ci.draw_colored_polygon(_circle(Vector2(-2.6, top + 4), 1.0, 10), clothes.lightened(0.45))


static func _legs(ci: CanvasItem, look: Dictionary, b: float, step: float, t: float) -> void:
	var race: String = look["race"]
	var build: Array = BUILD[race]
	var w: float = build[4]
	if race == "ether":
		var col := skin_color(look)
		var sway := sin(t * 2.4) * 2.0
		_fill(ci, PackedVector2Array([Vector2(-4.5, HIP_Y), Vector2(4.5, HIP_Y), Vector2(1.5 + sway, -6),
			Vector2(sway, -1.5), Vector2(-1.2 + sway, -6)]), col, false)
		var ring := Color(FEATURE["ether"][look["head"]], 0.6)
		_line(ci, _closed(_ellipse(Vector2(0, -16 + b), 9, 2.4, 24)), ring, 0.9)
		return
	var leg_col := PANTS if race != "android" else skin_color(look).darkened(0.1)
	if race == "xeno":
		leg_col = skin_color(look).darkened(0.15)
	for side in [-1.0, 1.0]:
		var lift: float = maxf(0.0, step * side) * 2.2
		var hip := Vector2(side * 2.6, HIP_Y)
		var knee := Vector2(side * 2.9, KNEE_Y - lift * 0.6)
		var ankle := Vector2(side * 2.8, -2.2 - lift)
		_line(ci, [hip, knee, ankle], OUTLINE, w + 1.4)
		_line(ci, [hip, knee, ankle], leg_col, w)
		if race == "android":
			ci.draw_colored_polygon(_circle(knee, 1.2, 8), METAL.darkened(0.2))
		var foot := Rect2(ankle.x - 2.0 + side * 0.6, ankle.y - 0.6, 4.2, 2.8)
		match race:
			"xeno":
				_fill(ci, _ellipse(foot.get_center() + Vector2(side * 0.5, 0.3), 2.6, 1.3, 10), leg_col.darkened(0.15))
			"android":
				_fill(ci, _rrect(foot, 0.6), METAL)
			_:
				_fill(ci, _rrect(foot, 1.0), BOOTS)


static func _arms(ci: CanvasItem, look: Dictionary, b: float, step: float, skin: Color, clothes: Color) -> void:
	var race: String = look["race"]
	var build: Array = BUILD[race]
	var sw: float = build[0]
	var hand_y: float = build[3]
	var w: float = build[4] * 0.92
	for side in [-1.0, 1.0]:
		var swing: float = -step * side * 1.6
		var shoulder := Vector2(side * (sw - 0.8), SHOULDER_Y + 1.2 + b)
		var elbow := Vector2(side * (sw + 0.6), WAIST_Y - 0.5 + b + swing * 0.3)
		var hand := Vector2(side * (sw + 0.2) + swing * 0.4, hand_y + b + absf(swing) * 0.2)
		var sleeve := clothes.darkened(0.08)
		var hand_col := skin
		var arm_w := w
		if race == "android":
			sleeve = skin.darkened(0.05)
		if race == "cyborg" and side > 0.0:
			sleeve = METAL
			hand_col = METAL
			arm_w = w + 1.0
		if race == "ether":
			sleeve = Color(clothes, 0.55)
		_line(ci, [shoulder, elbow, hand], OUTLINE, arm_w + 1.4)
		_line(ci, [shoulder, elbow, hand], sleeve, arm_w)
		if race == "android":
			ci.draw_colored_polygon(_circle(elbow, 1.1, 8), METAL.darkened(0.2))
		if race == "cyborg" and side > 0.0:
			_fill(ci, _circle(hand, 2.2, 12), METAL)
			_line(ci, [hand + Vector2(-1, 1.5), hand + Vector2(-1.4, 3.2)], OUTLINE, 0.9)
			_line(ci, [hand + Vector2(1, 1.5), hand + Vector2(1.4, 3.2)], OUTLINE, 0.9)
		else:
			_fill(ci, _circle(hand, 1.5, 10), hand_col)
	if look["grade"] >= 3 and race != "ether":
		var arm := Vector2(-(sw + 0.1), SHOULDER_Y + 4.2 + b)
		ci.draw_colored_polygon(_rrect(Rect2(arm.x - 1.6, arm.y - 0.8, 3.2, 1.6), 0.3), grade_color(look["grade"]))


# ------------------------------------------------------------------ gear (design.md 3-7)

const ARMOR_COLORS := [Color("#b89a6a"), Color("#5a6470"), Color("#7a8494"), Color("#8ad0ff")]


static func _hand(look: Dictionary, b: float, step: float, side: float) -> Vector2:
	var build: Array = BUILD[look["race"]]
	var swing: float = -step * side * 1.6
	return Vector2(side * (float(build[0]) + 0.2) + swing * 0.4, float(build[3]) + b + absf(swing) * 0.2)


# Armor over the torso: pads (1), plated vest (2), frame with pauldrons (3), shield emitter plate (4).
static func _armor(ci: CanvasItem, look: Dictionary, b: float, grade: int, portrait: bool) -> void:
	var build: Array = BUILD[look["race"]]
	var sw: float = build[0]
	var ww: float = build[1]
	var col: Color = ARMOR_COLORS[grade - 1]
	var top := SHOULDER_Y + b
	for side in [-1.0, 1.0]:
		var pad := Rect2(side * (sw - 1.0) - 2.2, top - 1.0, 4.4, 3.0 + grade * 0.5)
		_fill(ci, _rrect(pad, 1.2), col)
	if grade >= 2:
		var bottom := minf(WAIST_Y + b + 1.0, -PORTRAIT_BOTTOM) if portrait else WAIST_Y + b + 1.0
		var vest := PackedVector2Array([Vector2(-sw + 1.8, top + 2), Vector2(sw - 1.8, top + 2),
			Vector2(ww - 0.4, bottom), Vector2(-ww + 0.4, bottom)])
		_shaded(ci, vest, col)
		if not portrait:
			_line(ci, [Vector2(-ww + 1, top + 7), Vector2(ww - 1, top + 7)], col.darkened(0.35), 0.6)
	if grade >= 3 and not portrait:
		for side in [-1.0, 1.0]:
			_line(ci, [Vector2(side * 2.8, HIP_Y + 1), Vector2(side * 3.0, KNEE_Y)], col.lightened(0.15), 1.2)
	if grade >= 4:
		ci.draw_colored_polygon(_circle(Vector2(0, top + 4), 1.4, 10), Color("#bff0ff"))


# Weapon in the front hand: pistol (1), rifle (2), plasma cutter (3), lance (4).
static func _weapon(ci: CanvasItem, look: Dictionary, b: float, step: float, grade: int, t: float) -> void:
	var h := _hand(look, b, step, 1.0)
	match grade:
		1:
			_fill(ci, _rrect(Rect2(h.x - 0.5, h.y - 1.6, 4.2, 1.8), 0.4), Color("#6b6f78"))
			_fill(ci, _rrect(Rect2(h.x - 0.2, h.y - 0.2, 1.4, 2.4), 0.3), Color("#4a3a2a"))
		2:
			_line(ci, [h + Vector2(-4, 2.5), h + Vector2(6, -5)], OUTLINE, 2.6)
			_line(ci, [h + Vector2(-4, 2.5), h + Vector2(6, -5)], Color("#5a6470"), 1.6)
			ci.draw_colored_polygon(_circle(h + Vector2(5.2, -4.4), 0.6, 8), Color("#7dff9a"))
		3:
			_line(ci, [h + Vector2(-1, 1), h + Vector2(2, -2)], OUTLINE, 2.4)
			var blade := Color("#ff7a3c", 0.75 + 0.2 * sin(t * 8.0))
			_line(ci, [h + Vector2(2, -2), h + Vector2(7, -7)], blade, 1.6)
		4:
			_line(ci, [h + Vector2(0, 9), h + Vector2(0, -24)], OUTLINE, 2.0)
			_line(ci, [h + Vector2(0, 9), h + Vector2(0, -24)], Color("#c9b27a"), 1.0)
			ci.draw_colored_polygon(PackedVector2Array([h + Vector2(-1.6, -24), h + Vector2(0, -29), h + Vector2(1.6, -24)]),
				Color("#bff0ff"))
			ci.draw_colored_polygon(_circle(h + Vector2(0, -26), 2.8, 12), Color(0.75, 0.94, 1.0, 0.3 + 0.15 * sin(t * 3.0)))


# Tool: wrench on the belt (1), scanner in the back hand (2), trade pad (3), drone over the shoulder (4).
static func _tool(ci: CanvasItem, look: Dictionary, b: float, step: float, grade: int, t: float) -> void:
	var build: Array = BUILD[look["race"]]
	match grade:
		1:
			var at := Vector2(-float(build[2]) + 0.6, HIP_Y - 1.4)
			_line(ci, [at, at + Vector2(-0.6, 4)], Color("#9aa0a8"), 1.0)
			_line(ci, [at + Vector2(-1.2, 0), at + Vector2(0.6, 0)], Color("#9aa0a8"), 1.0)
		2, 3:
			var h := _hand(look, b, step, -1.0)
			var r := Rect2(h.x - 2.4, h.y - 3.2, 3.4, 4.4) if grade == 2 else Rect2(h.x - 3.0, h.y - 4.4, 4.6, 5.6)
			_fill(ci, _rrect(r, 0.6), Color("#3a3e48"))
			var glow := Color("#7dff9a") if grade == 2 else Color("#e0b040")
			ci.draw_rect(Rect2(r.position + Vector2(0.7, 0.7), r.size - Vector2(1.4, 2.0)), Color(glow, 0.8))
		4:
			var d := Vector2(-float(build[0]) - 6.0, SHOULDER_Y - 6.0 + sin(t * 2.2) * 1.5)
			_fill(ci, _ellipse(d, 2.6, 1.6, 12), Color("#9aa0a8"))
			_line(ci, [d + Vector2(-3.4, -1.6), d + Vector2(3.4, -1.6)], OUTLINE, 0.7)
			var blink := Color("#ff6a5a") if int(t * 2.0) % 2 == 0 else Color("#7dff9a")
			ci.draw_colored_polygon(_circle(d + Vector2(0, 0.4), 0.6, 8), blink)


# Parts behind the body: human backpack, demon tail.
static func _behind(ci: CanvasItem, look: Dictionary, b: float, t: float) -> void:
	var build: Array = BUILD[look["race"]]
	var sw: float = build[0]
	match look["race"]:
		"human":
			_fill(ci, _rrect(Rect2(-sw - 1.6, SHOULDER_Y + 1 + b, 3.6, 9), 1.2), Color("#6b6f78"))
			ci.draw_colored_polygon(_circle(Vector2(-sw - 0.2, SHOULDER_Y + 3 + b), 0.7, 8), Color("#7dff9a"))
		"demon":
			var sway := sin(t * 2.0) * 1.2
			var tail := [Vector2(2, HIP_Y + 1), Vector2(8, -14), Vector2(11 + sway, -9), Vector2(12 + sway, -15)]
			_line(ci, tail, OUTLINE, 2.8)
			_line(ci, tail, skin_color(look).darkened(0.1), 1.6)
			var tip: Vector2 = tail[3]
			_fill(ci, PackedVector2Array([tip + Vector2(-1.8, 0.6), tip + Vector2(0, -3), tip + Vector2(1.8, 0.6)]),
				skin_color(look).darkened(0.1))


# Body and head fill with a darker lower-right side (one shade step, light from the upper left).
static func _shaded(ci: CanvasItem, pts: PackedVector2Array, color: Color) -> void:
	ci.draw_colored_polygon(pts, color.darkened(0.2))
	var cen := Vector2.ZERO
	for p in pts:
		cen += p
	cen /= pts.size()
	var lit := PackedVector2Array()
	for p in pts:
		lit.append(cen + (p - cen) * 0.88 + Vector2(-1.4, -1.0))
	ci.draw_colored_polygon(lit, color)
	_line(ci, _closed(pts), OUTLINE, OUTLINE_W * _outline_mult)


# Small mouths give each race a face: human varies with deco, demon fangs, xeno "o", cyborg flat.
static func _mouth(ci: CanvasItem, look: Dictionary, c: Vector2) -> void:
	var ink := Color("#2a201c")
	match look["race"]:
		"human":
			match look["deco"]:
				1:
					_line(ci, [c + Vector2(-2, 5), c + Vector2(2, 5)], ink, 1.2)
				2:
					ci.draw_colored_polygon(_ellipse(c + Vector2(0, 5.5), 1.6, 1.3, 10), ink)
				_:
					_line(ci, [c + Vector2(-2.5, 4.5), c + Vector2(0, 6), c + Vector2(2.5, 4.5)], ink, 1.2)
			for s in [-1.0, 1.0]:
				_line(ci, [c + Vector2(4 * s - 2, -4), c + Vector2(4 * s + 2, -4.3)], feature_color(look).darkened(0.2), 1.2)
		"demon":
			_line(ci, [c + Vector2(-4, 4.5), c + Vector2(4, 4.5)], Color("#2b1010"), 1.4)
			for s in [-1.0, 1.0]:
				ci.draw_colored_polygon(PackedVector2Array([c + Vector2(2.6 * s - 1, 4.6), c + Vector2(2.6 * s + 1, 4.6),
					c + Vector2(2.6 * s, 7)]), WHITE)
			for s in [-1.0, 1.0]:
				_line(ci, [c + Vector2(2 * s, -3), c + Vector2(7 * s, -5.5)], Color("#2b1010"), 1.6)
		"xeno":
			ci.draw_colored_polygon(_ellipse(c + Vector2(0, 6), 1.8, 2.2, 10), Color("#1b3a1a"))
		"cyborg":
			_line(ci, [c + Vector2(-1, 5), c + Vector2(4, 5)], ink, 1.3)


static func _head(ci: CanvasItem, look: Dictionary, c: Vector2, skin: Color) -> void:
	var race: String = look["race"]
	var v: int = look["head"]
	var feat := feature_color(look)
	if race == "demon":
		_demon_horns(ci, c, v, feat)
	if race == "android":
		_android_parts(ci, c, v, feat, skin)
	if race == "ether":
		var glow := feat
		glow.a = 0.12
		ci.draw_colored_polygon(_circle(c, 13, 24), glow)
	match race:
		"android":
			_shaded(ci, _rrect(Rect2(c.x - 10, c.y - 10, 20, 19), 5), skin)
			_line(ci, [c + Vector2(-10, 3), c + Vector2(10, 3)], skin.darkened(0.25), 1.0)
		"xeno":
			_shaded(ci, _xeno_head(c), skin)
			for p in [Vector2(-6, -5), Vector2(6, -6), Vector2(-7, 3)]:
				ci.draw_colored_polygon(_circle(c + p, 1.6, 8), feat)
		_:
			_shaded(ci, _circle(c, 10.5, 28), skin)
	match race:
		"human":
			_hair(ci, c, v, feat)
		"cyborg":
			_hair(ci, c, v if v != 3 else 0, feat)
			_fill(ci, PackedVector2Array([c + Vector2(-10.5, -2), c + Vector2(-1, -4), c + Vector2(0, 5), c + Vector2(-8, 7)]),
				METAL)
		"ether":
			for k in 3:
				var p: Color = FEATURE["ether"][v]
				p.a = 0.9
				ci.draw_colored_polygon(_circle(c + Vector2(-9 + k * 9, -13 - (k % 2) * 3), 1.2, 8), p)
	_eyes(ci, look, c)
	_mouth(ci, look, c)
	_deco(ci, look, c)


static func _hair(ci: CanvasItem, c: Vector2, v: int, color: Color) -> void:
	match v:
		0:  # short crop
			_fill(ci, _arc_cap(c, 11.2, 190, 350, -3), color)
		1:  # side swept, longer on one side
			_fill(ci, PackedVector2Array([c + Vector2(-11, 2), c + Vector2(-11, -4), c + Vector2(-5, -10.5), c + Vector2(4, -11),
				c + Vector2(10.5, -5), c + Vector2(11, -1), c + Vector2(2, -6), c + Vector2(-6, -4), c + Vector2(-8, 4)]), color)
		2:  # top bun
			_fill(ci, _circle(c + Vector2(0, -12), 4.2, 14), color)
			_fill(ci, _arc_cap(c, 11.2, 195, 345, -4), color)
		_:  # space helmet (design.md 5-2 keyword)
			var glass := Color("#bfe6ff")
			glass.a = 0.28
			_fill(ci, _arc_cap(c, 10.2, 200, 340, -5), color)
			ci.draw_colored_polygon(_circle(c, 14, 28), glass)
			_line(ci, _closed(_circle(c, 14, 28)), Color("#e6f4ff"), 1.4)
			_fill(ci, _rrect(Rect2(c.x - 12, c.y + 10, 24, 4), 2), Color("#c8ccd4"))


static func _demon_horns(ci: CanvasItem, c: Vector2, v: int, color: Color) -> void:
	for side in [-1, 1]:
		if v == 3 and side == 1:  # one broken horn
			_fill(ci, PackedVector2Array([c + Vector2(4, -8), c + Vector2(9, -7), c + Vector2(8, -12)]), color)
			continue
		var s := float(side)
		var pts: PackedVector2Array
		match v:
			0:
				pts = [c + Vector2(3 * s, -8), c + Vector2(8 * s, -6), c + Vector2(7 * s, -16)]
			1:
				pts = [c + Vector2(2 * s, -9), c + Vector2(8 * s, -6), c + Vector2(15 * s, -19), c + Vector2(9 * s, -13)]
			_:
				pts = [c + Vector2(5 * s, -8), c + Vector2(11 * s, -4), c + Vector2(15 * s, -9), c + Vector2(13 * s, -14),
					c + Vector2(9 * s, -12)]
		_fill(ci, pts, color)


static func _android_parts(ci: CanvasItem, c: Vector2, v: int, led: Color, shell: Color) -> void:
	match v:
		1:
			_line(ci, [c + Vector2(4, -9), c + Vector2(6, -17)], OUTLINE, 1.4)
			_fill(ci, _circle(c + Vector2(6, -18), 2.2, 10), led)
		2:
			_fill(ci, _rrect(Rect2(c.x - 13, c.y - 4, 4, 8), 1.5), shell.darkened(0.2))
			_fill(ci, _rrect(Rect2(c.x + 9, c.y - 4, 4, 8), 1.5), shell.darkened(0.2))
		3:
			_fill(ci, PackedVector2Array([c + Vector2(-3, -9), c + Vector2(3, -9), c + Vector2(0, -16)]), led.darkened(0.2))


static func _xeno_head(c: Vector2) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 28:
		var a := TAU * i / 28.0
		var r := 10.5 + maxf(0.0, -sin(a)) * 2.5  # taller crown
		pts.append(c + Vector2(cos(a) * 11.5, sin(a) * r))
	return pts


# Head-local (drawn inside the head transform): strands from the back of the head down to the shoulders.
static func _xeno_tentacles(ci: CanvasItem, look: Dictionary) -> void:
	var col := feature_color(look)
	var count: int = 2 + int(look["head"]) % 2
	for i in count:
		var x0: float = -7.0 + i * (14.0 / maxf(1.0, count - 1))
		var sway := sin(float(i) * 1.7) * 2.0
		var pts: Array = [Vector2(x0, 4), Vector2(x0 * 1.4 + sway, 12), Vector2(x0 * 1.3 - sway, 20)]
		_line(ci, pts, OUTLINE, 5.0)
		_line(ci, pts, col, 3.2)


static func _eyes(ci: CanvasItem, look: Dictionary, c: Vector2) -> void:
	var race: String = look["race"]
	var style: int = look["deco"] if race == "human" else look["eye"]
	match race:
		"android":
			_fill(ci, _rrect(Rect2(c.x - 7, c.y - 4, 14, 5), 2), Color("#1d2530"))
			_line(ci, [c + Vector2(-5, -1.5), c + Vector2(5, -1.5)], feature_color(look), 1.6)
		"demon":
			for s in [-1.0, 1.0]:
				_fill(ci, PackedVector2Array([c + Vector2(2 * s, -1), c + Vector2(6 * s, -3), c + Vector2(6 * s, 0)]),
					DEMON_GLOW, false)
		"xeno":
			for p in [Vector2(-4.5, 0), Vector2(4.5, 0), Vector2(0, -5)]:
				ci.draw_colored_polygon(_circle(c + p, 2.1, 12), Color("#141414"))
				ci.draw_colored_polygon(_circle(c + p + Vector2(0.7, -0.7), 0.7, 6), WHITE)
		"cyborg":
			ci.draw_colored_polygon(_circle(c + Vector2(4, 0), 1.5, 10), Color("#231c1a"))
			ci.draw_colored_polygon(_circle(c + Vector2(-5, 0), 2.6, 12), Color("#2b2b2b"))
			ci.draw_colored_polygon(_circle(c + Vector2(-5, 0), 1.5, 10), LENS)
		"ether":
			for s in [-1.0, 1.0]:
				ci.draw_colored_polygon(_ellipse(c + Vector2(4 * s, 0), 1.6, 2.4), WHITE)
		_:
			if style == 1:  # calm, closed lines
				for s in [-1.0, 1.0]:
					_line(ci, [c + Vector2(4 * s - 1.8, 0.5), c + Vector2(4 * s + 1.8, 0.5)], Color("#2a201c"), 1.3)
			else:
				for s in [-1.0, 1.0]:
					ci.draw_colored_polygon(_ellipse(c + Vector2(4 * s, 0), 1.5, 2.0), Color("#2a201c"))
					if style == 2:
						ci.draw_colored_polygon(_circle(c + Vector2(4 * s + 0.5, -0.8), 0.55, 6), WHITE)
	if race in ["human", "cyborg", "xeno"]:
		var blush := Color("#ff8a8a")
		blush.a = 0.35
		for s in [-1.0, 1.0]:
			ci.draw_colored_polygon(_ellipse(c + Vector2(6.5 * s, 4), 2.0, 1.1), blush)
	if race == "demon" and look["deco"] != 0:
		_line(ci, [c + Vector2(-8, 2), c + Vector2(-6, 5), c + Vector2(-7.5, 7)], CRACK, 1.0)


static func _deco(ci: CanvasItem, look: Dictionary, c: Vector2) -> void:
	match look["deco"]:
		1:  # goggles on the forehead
			if look["race"] == "android":
				return
			_line(ci, [c + Vector2(-10.5, -6), c + Vector2(10.5, -6)], Color("#4a3a30"), 2.0)
			for s in [-1.0, 1.0]:
				_fill(ci, _circle(c + Vector2(4.2 * s, -6), 2.8, 12), Color("#9fd8e8"))
		3:  # headset
			_line(ci, [c + Vector2(10, -2), c + Vector2(11, 4), c + Vector2(6, 7)], Color("#3b3b44"), 1.4)
			_fill(ci, _rrect(Rect2(c.x + 9, c.y - 4, 4, 6), 1.5), Color("#3b3b44"))
			ci.draw_colored_polygon(_circle(c + Vector2(6, 7), 1.2, 8), Color("#7dff9a"))


# ------------------------------------------------------------------ shape helpers

static func _fill(ci: CanvasItem, pts: PackedVector2Array, color: Color, outline: bool = true) -> void:
	ci.draw_colored_polygon(pts, color)
	if outline:
		_line(ci, _closed(pts), OUTLINE, OUTLINE_W * _outline_mult)


static func _line(ci: CanvasItem, pts, color: Color, width: float) -> void:
	ci.draw_polyline(PackedVector2Array(pts), color, width, true)


static func _closed(pts: PackedVector2Array) -> PackedVector2Array:
	var out := pts.duplicate()
	out.append(pts[0])
	return out


static func _circle(c: Vector2, r: float, n: int = 20) -> PackedVector2Array:
	return _ellipse(c, r, r, n)


static func _ellipse(c: Vector2, rx: float, ry: float, n: int = 20) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


static func _rrect(r: Rect2, radius: float, seg: int = 4) -> PackedVector2Array:
	var rad := minf(radius, minf(r.size.x, r.size.y) * 0.5)
	var pts := PackedVector2Array()
	var corners := [r.position + Vector2(r.size.x - rad, rad), r.position + Vector2(r.size.x - rad, r.size.y - rad),
		r.position + Vector2(rad, r.size.y - rad), r.position + Vector2(rad, rad)]
	var start := [-PI / 2, 0.0, PI / 2, PI]
	for k in 4:
		for i in seg + 1:
			var a: float = start[k] + (PI / 2) * i / seg
			pts.append(corners[k] + Vector2(cos(a), sin(a)) * rad)
	return pts


# Top cap of a circle between two angles (degrees, 180 = left, 270 = top) closed by a fringe line at y offset.
static func _arc_cap(c: Vector2, r: float, from_deg: float, to_deg: float, fringe_y: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 13:
		var a := deg_to_rad(lerpf(from_deg, to_deg, i / 12.0))
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	pts.append(c + Vector2(r * 0.55, fringe_y))
	pts.append(c + Vector2(0, fringe_y - 1.5))
	pts.append(c + Vector2(-r * 0.55, fringe_y))
	return pts


static func _star(c: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI / 2 + TAU * i / 10.0
		pts.append(c + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.45))
	return pts


static func _heart(c: Vector2, s: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		var x := 16.0 * pow(sin(a), 3)
		var y := -(13.0 * cos(a) - 5.0 * cos(2 * a) - 2.0 * cos(3 * a) - cos(4 * a))
		pts.append(c + Vector2(x, y) * (s / 16.0))
	return pts
