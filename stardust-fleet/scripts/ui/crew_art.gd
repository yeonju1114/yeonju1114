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
const FIGURE_H := 46.0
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
		"race": race,
		"grade": clampi(int(def.get("grade", 1)), 1, 5),
		"role": str(def.get("role", "")),
		"head": posmod(int(parts.get("head", 0)), PARTS),
		"eye": posmod(int(parts.get("eye", 0)), PARTS),
		"deco": posmod(int(parts.get("deco", 0)), PARTS),
	}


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

# Whole body standing on feet_pos. facing = 1 (right) or -1 (left).
static func draw_figure(ci: CanvasItem, feet_pos: Vector2, scale: float, look: Dictionary, t: float = 0.0,
		facing: int = 1) -> void:
	ci.draw_set_transform(feet_pos, 0.0, Vector2(scale * signf(facing if facing != 0 else 1), scale))
	_figure(ci, look, t)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# Head and shoulders inside rect, with grade frame (list rows, crew tab, summon result).
static func draw_portrait(ci: CanvasItem, rect: Rect2, look: Dictionary, t: float = 0.0, framed: bool = true) -> void:
	if framed:
		ci.draw_rect(rect, Color("#241c1f"))
		ci.draw_rect(rect.grow(-1), grade_color(look["grade"]).darkened(0.55))
	var s := rect.size.y / 38.0
	var feet := rect.position + Vector2(rect.size.x * 0.5, 56.0 * s)
	ci.draw_set_transform(feet, 0.0, Vector2(s, s))
	_figure(ci, look, t, true)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if framed:
		ci.draw_rect(rect, grade_color(look["grade"]), false, 2.0)


# Small thought bubble above a figure (needs / mood proposal, docs/art_design.md 5-5). kind: rest, happy, work, upset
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


# ------------------------------------------------------------------ figure parts

static func _figure(ci: CanvasItem, look: Dictionary, t: float, portrait: bool = false) -> void:
	var race: String = look["race"]
	var grade: int = look["grade"]
	var b := bob(look, t)
	var skin := skin_color(look)
	var clothes := role_color(look["role"])
	if grade >= 5 and not portrait:
		var aura := grade_color(5)
		aura.a = 0.16
		ci.draw_colored_polygon(_circle(Vector2(0, -26 + b), 27, 28), aura)
		aura.a = 0.14
		ci.draw_colored_polygon(_circle(Vector2(0, -30 + b), 19, 24), aura)
	if not portrait:
		ci.draw_colored_polygon(_ellipse(Vector2(0, 0), 12, 3), SHADOW)
	if race == "xeno":
		_xeno_tentacles(ci, look, b)
	if not portrait:
		_behind(ci, look, b, t)
	if grade >= 4 and not portrait:
		_fill(ci, PackedVector2Array([Vector2(-9, -26 + b), Vector2(9, -26 + b), Vector2(14, -3), Vector2(-14, -3)]),
			grade_color(grade).darkened(0.25))
	if not portrait:
		_feet(ci, race)
	_body(ci, look, b, skin, clothes, portrait)
	_head(ci, look, b, skin)
	if grade >= 5:
		_fill(ci, _star(Vector2(-5, (-22.0 if portrait else -18.0) + b), 3.2), grade_color(5))


static func _body(ci: CanvasItem, look: Dictionary, b: float, skin: Color, clothes: Color, portrait: bool) -> void:
	var race: String = look["race"]
	var grade: int = look["grade"]
	var top := -28.0 + b
	var bottom := -18.0 if portrait else -3.0
	var body := _body_shape(race, top, bottom)
	if race == "ether":
		var robe := clothes
		robe.a = 0.55
		if portrait:
			_fill(ci, _rrect(Rect2(-9, top + 3, 18, bottom - top - 3), 2), robe)
		else:
			_fill(ci, PackedVector2Array([Vector2(-9, top + 3), Vector2(9, top + 3), Vector2(6, -1), Vector2(0, 2),
				Vector2(-6, -1)]), robe)
		var core: Color = FEATURE["ether"][look["head"]]
		var core_y := (-22.0 if portrait else -17.0) + b
		core.a = 0.35
		ci.draw_colored_polygon(_circle(Vector2(0, core_y), 3.0 if portrait else 7.0, 16), core)
		core.a = 1.0
		ci.draw_colored_polygon(_circle(Vector2(0, core_y), 1.8 if portrait else 3.5, 14), core)
		for i in (0 if portrait else 3):
			var p := Color(FEATURE["ether"][look["head"]])
			p.a = 0.8
			ci.draw_colored_polygon(_circle(Vector2(-5 + i * 5, 3 + (i % 2) * 2), 1.0, 8), p)
	else:
		_shaded(ci, body, clothes)
		if not portrait:
			var half := 12.0 if race == "xeno" else (11.0 if race == "demon" else 10.0)
			ci.draw_colored_polygon(_rrect(Rect2(-half, -11 + b * 0.5, half * 2, 3), 0.5), clothes.darkened(0.3))
		if race == "android":
			_fill(ci, _rrect(Rect2(-13, top + 1, 7, 6), 2), skin)
			_fill(ci, _rrect(Rect2(6, top + 1, 7, 6), 2), skin)
			if not portrait:
				ci.draw_colored_polygon(_circle(Vector2(0, top + 10), 2.6, 12), feature_color(look))
				ci.draw_colored_polygon(_circle(Vector2(0, top + 10), 4.5, 14), Color(feature_color(look), 0.25))
		if race == "cyborg" and not portrait:
			ci.draw_colored_polygon(_rrect(Rect2(3, top + 4, 6, 10), 2), METAL)
			ci.draw_colored_polygon(_circle(Vector2(6, top + 7), 1.2, 8), LENS)
	if portrait:
		_fill(ci, _rrect(Rect2(-7, top - 1, 14, 4), 1.5), grade_color(grade))
		for i in grade - 1:
			ci.draw_colored_polygon(_circle(Vector2(3.5 + i * 3.2, top + 6), 1.2, 8), grade_color(grade).lightened(0.3))
		return
	# hands (mitten nubs)
	var reach := 13.5 if race in ["demon", "xeno"] else 11.5
	var hand := skin
	if race == "android":
		hand = skin.darkened(0.15)
	_fill(ci, _circle(Vector2(-reach, -13 + b), 3.2, 12), hand)
	if race == "cyborg":
		_fill(ci, _rrect(Rect2(9, top + 2, 7, 12), 2.5), METAL)
		_fill(ci, _circle(Vector2(13, -12 + b), 4.6, 14), METAL)
		_line(ci, [Vector2(11, -9 + b), Vector2(10, -5 + b)], OUTLINE, 1.8)
		_line(ci, [Vector2(15, -9 + b), Vector2(16, -5 + b)], OUTLINE, 1.8)
		ci.draw_colored_polygon(_circle(Vector2(12.5, top + 5), 1.2, 8), LENS)
	else:
		_fill(ci, _circle(Vector2(reach, -13 + b), 3.2, 12), hand)
	if look["deco"] == 2:
		_fill(ci, _rrect(Rect2(-9, top - 1, 18, 5), 2.5), SCARF[look["head"]])
		_fill(ci, _rrect(Rect2(-8, top + 2, 4, 9), 2), SCARF[look["head"]])
	# collar in grade color, shoulder pips = grade - 1
	_fill(ci, _rrect(Rect2(-7, top - 1, 14, 4), 1.5), grade_color(grade))
	for i in grade - 1:
		ci.draw_colored_polygon(_circle(Vector2(3.5 + i * 3.2, top + 6), 1.2, 8), grade_color(grade).lightened(0.3))
	if grade >= 3 and race != "ether":
		ci.draw_colored_polygon(_rrect(Rect2(-10, top + 8, 3, 4), 0.5), grade_color(grade))
	if grade < 5:
		ci.draw_colored_polygon(_circle(Vector2(-5, -18 + b), 2.2, 10), clothes.lightened(0.45))


# Race silhouette of the torso (top/bottom in units): android boxy, demon broad, xeno pear-shaped.
static func _body_shape(race: String, top: float, bottom: float) -> PackedVector2Array:
	match race:
		"android":
			return _rrect(Rect2(-10, top, 20, bottom - top), 2.5)
		"demon":
			return _rrect(Rect2(-11, top, 22, bottom - top), 5)
		"xeno":
			return PackedVector2Array([Vector2(-7, top), Vector2(7, top), Vector2(12, bottom - 6), Vector2(10, bottom),
				Vector2(-10, bottom), Vector2(-12, bottom - 6)])
	return _rrect(Rect2(-10, top, 20, bottom - top), 6)


static func _feet(ci: CanvasItem, race: String) -> void:
	match race:
		"ether":
			return
		"xeno":
			for x in [-7.0, 0.0, 7.0]:
				_fill(ci, _ellipse(Vector2(x, -2), 3.2, 2.4, 10), skin_color({"race": "xeno", "eye": 0}).darkened(0.25))
		"android":
			_fill(ci, _rrect(Rect2(-10, -4, 8, 4), 1), METAL)
			_fill(ci, _rrect(Rect2(2, -4, 8, 4), 1), METAL)
		_:
			_fill(ci, _rrect(Rect2(-9, -5, 7, 5), 2), BOOTS)
			_fill(ci, _rrect(Rect2(2, -5, 7, 5), 2), BOOTS)


# Parts behind the body: human backpack, demon tail, ether wisp tail and orbit ring.
static func _behind(ci: CanvasItem, look: Dictionary, b: float, t: float) -> void:
	match look["race"]:
		"human":
			_fill(ci, _rrect(Rect2(-14, -25 + b, 7, 13), 2), Color("#6b6f78"))
			ci.draw_colored_polygon(_circle(Vector2(-11, -22 + b), 1.1, 8), Color("#7dff9a"))
		"demon":
			var sway := sin(t * 2.0) * 1.5
			var tail := [Vector2(6, -8 + b), Vector2(14, -6), Vector2(19 + sway, -11), Vector2(18 + sway, -18)]
			_line(ci, tail, OUTLINE, 4.2)
			_line(ci, tail, skin_color(look).darkened(0.1), 2.4)
			var tip: Vector2 = tail[3]
			_fill(ci, PackedVector2Array([tip + Vector2(-3, 1), tip + Vector2(0, -5), tip + Vector2(3, 1)]),
				skin_color(look).darkened(0.1))
		"ether":
			var col := skin_color(look)
			var sway := sin(t * 2.4) * 2.5
			_fill(ci, PackedVector2Array([Vector2(-7, -10 + b), Vector2(7, -10 + b), Vector2(2 + sway, 4),
				Vector2(sway, 7)]), col, false)
			var ring := Color(FEATURE["ether"][look["head"]], 0.6)
			_line(ci, _closed(_ellipse(Vector2(0, -16 + b), 15, 4, 24)), ring, 1.2)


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
	_line(ci, _closed(pts), OUTLINE, OUTLINE_W)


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


static func _head(ci: CanvasItem, look: Dictionary, b: float, skin: Color) -> void:
	var race: String = look["race"]
	var v: int = look["head"]
	var feat := feature_color(look)
	var c := Vector2(0, -38 + b)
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


static func _xeno_tentacles(ci: CanvasItem, look: Dictionary, b: float) -> void:
	var col := feature_color(look)
	var count: int = 2 + int(look["head"]) % 2
	for i in count:
		var x0: float = -7.0 + i * (14.0 / maxf(1.0, count - 1))
		var sway := sin(float(i) * 1.7 + b) * 2.0
		var pts: Array = [Vector2(x0, -34 + b), Vector2(x0 * 1.3 + sway, -26 + b), Vector2(x0 * 1.2 - sway, -18 + b)]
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
		_line(ci, _closed(pts), OUTLINE, OUTLINE_W)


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
