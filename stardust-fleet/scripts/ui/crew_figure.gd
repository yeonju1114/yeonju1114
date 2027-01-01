# Role: Crew figures on the 7-head body (character design v3.0-v3.2): body variety, race builds, gear layers, work and sortie outfits, lead identities
# Usage: CrewFigure.draw(ci, feet_pos, scale, params, t, walk) where params come from CrewArt.figure_params(look)
# Author: YeonJu / Version : 1.0
class_name CrewFigure
extends RefCounted

# Ported from the design sketch tools/art/concept_canvas.gd (docs/character_design.md 4, 4-5, 5, 3-4).
# Units: one head H = 10 units; a 7-head human is 70 units tall, feet at y = 0.

# v3.3 (character_design.md 4-6): body values stay in design heads (7H scale); drawing shortens the body to the
# 5-head base while the head keeps its size, and narrows widths so short bodies do not read as boxes.
const HEADS_K := 5.0 / 7.0
const WIDTH_K := 0.86
# Ship profile (Ju 2026-12-26, art_design.md 10): figures inside rooms are small, so the head is a bit bigger
# (4 heads), shoulders narrower and the pose straight and even; cards, summon and battle keep 5 heads.
const SHIP_HEADS_K := 4.6 / 7.0
const SHIP_SHOULDER_K := 0.84
const SHIP_HEAD_SCALE := 1.2  # head drawn 20% bigger: with the shorter body about 4 heads tall

static var t := 0.0
static var walk_step := 0.0   # -1 .. 1 walk swing (0 = standing)
static var _font: Font


static func _small_font() -> Font:
	if _font == null:
		_font = load("res://assets/fonts/Galmuri9.ttf")
	return _font

const OUT := Color("#1c1418")
const PANTS := Color("#3a3b46")
const BOOTS := Color("#2a2426")
const STEEL := Color("#8a93a3")
const GEAR_GRADE := [Color("#9a9ea6"), Color("#6cc36a"), Color("#4f8fe0"), Color("#a46be0")]

# Per race: [height in H, shoulder half width, hip half width, hand reach in H (from top), limb width]
const BUILD := {
	"human": [7.0, 10.0, 7.5, 3.9, 4.0], "android": [7.2, 11.0, 7.5, 3.9, 4.2],
	"demon": [7.4, 12.0, 8.0, 3.9, 4.6], "xeno": [7.6, 8.5, 9.0, 4.8, 3.2],
	"cyborg": [7.0, 10.0, 7.5, 3.9, 4.0], "ether": [7.0, 9.0, 6.0, 3.9, 3.4],
}
const RACE_SKIN := {
	"human": Color("#e8b48c"), "android": Color("#dfe3ea"), "demon": Color("#c8483f"),
	"xeno": Color("#6fbf8a"), "cyborg": Color("#d9a07a"), "ether": Color("#b49cf0"),
}


# Whole figure with feet at feet (screen), scale per unit, facing 1 / -1, walk phase in radians (-1 = standing).
static func draw(ci: CanvasItem, feet: Vector2, scale: float, c: Dictionary, time: float = 0.0, facing: float = 1.0,
		walk: float = -1.0) -> void:
	t = time
	walk_step = sin(walk) if walk >= 0.0 else 0.0
	figure(ci, feet, scale, c, facing)
	walk_step = 0.0


# Top of the head in units above the feet (for name tags, mood bubbles and portraits).
static func height_units(c: Dictionary) -> float:
	var race: String = c.get("race", "human")
	var extra := 2.0 if c.get("ship", false) else 0.0  # bigger ship head reaches a little higher
	return (float(c.get("h", BUILD[race][0])) * 10.0 * _heads_k(c) + extra) * float(c.get("size", 1.0)) + (3.0 if race == "ether" else 0.0)


static func _heads_k(c: Dictionary) -> float:
	return SHIP_HEADS_K if c.get("ship", false) else HEADS_K


# Straight, even pose for the ship profile: no sideways lean, softer slouch, feet at shoulder width, small belly.
static func ship_body(c: Dictionary) -> Dictionary:
	var out := c.duplicate()
	out["lean"] = 0.0
	out["slouch"] = clampf(float(c.get("slouch", 0.0)) * 0.4, -0.5, 0.5)
	out["stance"] = 1.0
	out["belly"] = float(c.get("belly", 0.0)) * 0.5
	return out


static func figure(ci: CanvasItem, pos: Vector2, s: float, c: Dictionary, facing: float = 1.0) -> void:
	var ship_mode: bool = c.get("ship", false)
	if ship_mode:
		c = ship_body(c)
	var race: String = c.get("race", "human")
	var b: Array = BUILD[race]
	var total: float = float(c.get("h", b[0])) * 10.0 * _heads_k(c)
	var top := -total
	var chin := top + 10.0
	var y := func(h: float) -> float: return chin + (h - 1.0) / 6.0 * (0.0 - chin)
	var sw: float = b[1] * float(c.get("sw_k", 1.0)) * WIDTH_K * (SHIP_SHOULDER_K if ship_mode else 1.0)
	var hw: float = b[2] * float(c.get("hw_k", 1.0)) * WIDTH_K
	var lw: float = b[4] * float(c.get("lw_k", 1.0)) * (0.5 + 0.5 * WIDTH_K)
	var hx: float = c.get("lean", 0.0)  # shifts head and shoulders sideways (3/4 lean)
	var slouch: float = c.get("slouch", 0.0)  # + head sinks, shoulders drop and round; - chest out, head up
	sw *= 1.0 - maxf(slouch, 0.0) * 0.035 + maxf(-slouch, 0.0) * 0.03
	var belly: float = c.get("belly", 0.0)
	var stance: float = c.get("stance", 1.0)
	var skin: Color = c.get("skin", RACE_SKIN[race])
	var job: Color = c.get("job", Color("#d98a3a"))
	var gear: Dictionary = c.get("gear", {})
	var armor := int(gear.get("armor", 0))
	var weapon := int(gear.get("weapon", 0))
	var tool := int(gear.get("tool", 0))
	var sortie: bool = c.get("mode", "work") == "sortie"
	var marks: Array = c.get("marks", [])
	var lift := 3.0 if race == "ether" else 0.0
	s *= float(c.get("size", 1.0))
	ci.draw_set_transform(pos + Vector2(0, -lift * s), 0.0, Vector2(s * signf(facing if facing != 0.0 else 1.0), s))
	var shoulder_y: float = y.call(1.3) + slouch * 0.8
	var chest_y: float = y.call(2.0)
	var waist_y: float = y.call(2.8)
	var crotch_y: float = y.call(3.6)
	var knee_y: float = y.call(5.0)
	var hand_y: float = y.call(float(b[3]))
	var mech_r: bool = race == "cyborg" and not c.get("mech_left", false)
	var mech_l: bool = race == "cyborg" and c.get("mech_left", false)
	# shadow and aura
	ci.draw_colored_polygon(_ellipse(Vector2(0, lift), 12, 2.5), Color(0, 0, 0, 0.35))
	if armor >= 4 and sortie:
		ci.draw_colored_polygon(_ellipse(Vector2(0, top * 0.5), sw + 9, -top * 0.56), Color(0.55, 0.85, 1.0, 0.16))
	# --- back layer
	if marks.has("cape"):
		_poly(ci, [Vector2(-sw + hx, shoulder_y), Vector2(sw + hx, shoulder_y), Vector2(sw + 6, knee_y + 4), Vector2(0, knee_y + 8),
			Vector2(-sw - 6, knee_y + 4)], Color("#2b2430"))
	if marks.has("backpack"):
		if ship_mode:  # centered behind the back so both sides peek out evenly
			_rect(ci, Rect2(-sw - 2, shoulder_y + 2, sw * 2 + 4, 15), Color("#6b6f78"))
		else:
			_rect(ci, Rect2(-sw - 5 + hx, shoulder_y + 2, 9, 16), Color("#6b6f78"))
	if race == "demon":
		var tail := PackedVector2Array([Vector2(3, crotch_y), Vector2(14, crotch_y + 8), Vector2(18, crotch_y + 2), Vector2(22, crotch_y - 4)])
		ci.draw_polyline(tail, OUT, 3.4)
		ci.draw_polyline(tail, skin.darkened(0.1), 2.0)
		ci.draw_colored_polygon(PackedVector2Array([Vector2(20, crotch_y - 3), Vector2(23, crotch_y - 9), Vector2(25, crotch_y - 2)]), skin.darkened(0.1))
	if (weapon >= 3 and not sortie) or marks.has("greatsword") or (ship_mode and weapon > 0):
		var a := Vector2(-sw + 2, shoulder_y - 8) if not ship_mode else Vector2(0, shoulder_y - 9)
		var e := Vector2(sw - 2, crotch_y + 6) if not ship_mode else Vector2(0, crotch_y + 2)
		ci.draw_line(a, e, OUT, 3.6)
		ci.draw_line(a, e, STEEL if weapon != 4 else Color("#c9b27a"), 2.0)
	# --- legs
	if race == "ether":
		var col := skin
		col.a = 0.75
		ci.draw_colored_polygon(PackedVector2Array([Vector2(-hw, crotch_y - 2), Vector2(hw, crotch_y - 2), Vector2(2, -6),
			Vector2(0, 0), Vector2(-2, -6)]), col)
		_ring(ci, Vector2(0, knee_y), 13, 3, Color(skin.lightened(0.3), 0.7))
	else:
		var leg_col: Color = c.get("pants", PANTS)
		if race == "android":
			leg_col = skin.darkened(0.08)
		elif race == "xeno":
			leg_col = skin.darkened(0.15)
		for side in [-1.0, 1.0]:
			var hip := Vector2(side * hw * 0.45, crotch_y - 2)
			var knee := Vector2(side * hw * 0.42, knee_y)
			var swing: float = walk_step * 5.0 * side
			var ankle := Vector2(side * hw * 0.4 * stance + swing, -2.5 - maxf(swing, 0.0) * 0.4)
			knee.x += swing * 0.5
			var leg_mech: bool = mech_l and side < 0.0
			_limb(ci, [hip, knee, ankle], STEEL if leg_mech else leg_col, lw + 1.2)
			_rect(ci, Rect2(ankle.x - 3 + side, -3.5, 6, 3.5), STEEL.darkened(0.2) if race == "android" else c.get("boots", BOOTS))
			if race == "android" or leg_mech:
				ci.draw_circle(knee, 1.6, STEEL.darkened(0.3))
			if armor >= 2 and race != "ether":
				_rect(ci, Rect2(knee.x - 2.6, knee.y + 2, 5.2, 9), _armor_col(armor, race))
				ci.draw_line(Vector2(knee.x - 2.6, knee.y + 11), Vector2(knee.x + 2.6, knee.y + 11), GEAR_GRADE[armor - 1], 1.2)
			if armor >= 3 and race != "ether":
				ci.draw_line(hip + Vector2(side * 3.2, 0), ankle + Vector2(side * 3.2, -2), STEEL.lightened(0.2), 1.2)
				ci.draw_circle(knee + Vector2(side * 3.2, 0), 1.4, STEEL)
	# --- v3.2 costume: coat body behind the torso
	if c.has("coat"):
		_coat_back(ci, c, sw, hw, hx, belly, shoulder_y, crotch_y, knee_y)
	if c.has("robe"):
		var rb: Color = c["robe"]
		var rp := PackedVector2Array([Vector2(-sw * 0.8 + hx * 0.5, waist_y), Vector2(sw * 0.8 + hx * 0.5, waist_y)])
		for k in 9:
			var f := k / 8.0
			rp.append(Vector2(lerpf(sw * 1.3, -sw * 1.3, f), -6.0 + sin(f * 14.0 + t * 3.0) * 1.6))
		ci.draw_colored_polygon(rp, Color(rb, 0.7))
	# --- neck, then torso
	if race != "ether":
		_rect(ci, Rect2(-1.8 + hx, chin - 1.5 + slouch * 1.1, 3.6, shoulder_y - chin + 2.5), skin.darkened(0.12) if race != "android" else STEEL)
	var torso := PackedVector2Array([Vector2(-sw + 1.5 + hx, shoulder_y), Vector2(sw - 1.5 + hx, shoulder_y), Vector2(sw + hx, shoulder_y + 3),
		Vector2(sw * 0.72 + belly + hx * 0.5, waist_y), Vector2(hw + belly * 0.5, crotch_y), Vector2(-hw - belly * 0.5, crotch_y),
		Vector2(-sw * 0.72 - belly + hx * 0.5, waist_y), Vector2(-sw + hx, shoulder_y + 3)])
	if race == "ether":
		var robe := job
		robe.a = 0.55
		ci.draw_colored_polygon(torso, robe)
		ci.draw_polyline(_closed(torso), OUT, 1.2)
		ci.draw_circle(Vector2(0, chest_y), 3.6, Color(1, 0.95, 1, 0.35))
		ci.draw_circle(Vector2(0, chest_y), 1.8, Color(1, 1, 1, 0.9))
	else:
		_poly(ci, torso, job if race != "android" else skin)
		ci.draw_colored_polygon(PackedVector2Array([Vector2(sw * 0.2, shoulder_y + 2), Vector2(sw, shoulder_y + 3),
			Vector2(sw * 0.72, waist_y), Vector2(hw, crotch_y), Vector2(hw * 0.3, crotch_y)]), Color(0, 0, 0, 0.14))
		_rect(ci, Rect2(-hw * 0.95, waist_y + 4, hw * 1.9, 2.4), Color("#3a2c22"))
		if race == "android":
			_rect(ci, Rect2(-4, shoulder_y + 6, 8, 3), job)
			ci.draw_circle(Vector2(0, chest_y + 2), 1.4, Color("#7dff9a"))
		if c.get("grade", 1) > 1:
			ci.draw_line(Vector2(-4, shoulder_y + 0.5), Vector2(4, shoulder_y + 0.5), CrewArt.grade_color(int(c["grade"])), 2.0)
	_costume_front(ci, c, sw, hw, hx, belly, shoulder_y, chest_y, waist_y, crotch_y, knee_y, chin)
	# --- armor (layer 3)
	if race == "ether" and armor > 0:
		for k in armor * 2:
			var a := t * 0.8 + k * TAU / (armor * 2)
			var p := Vector2(cos(a) * (sw + 7), chest_y + 6 + sin(a) * 9)
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -3), p + Vector2(2, 0), p + Vector2(0, 3), p + Vector2(-2, 0)]),
				Color(0.75, 0.9, 1.0, 0.85))
	elif armor > 0:
		var ac := _armor_col(armor, race)
		var band: Color = GEAR_GRADE[armor - 1]
		if armor >= 2:
			var vest := PackedVector2Array([Vector2(-sw + 3 + hx, shoulder_y + 2), Vector2(sw - 3 + hx, shoulder_y + 2),
				Vector2(sw * 0.7 + belly + hx * 0.5, waist_y + 3), Vector2(-sw * 0.7 - belly + hx * 0.5, waist_y + 3)])
			_poly(ci, vest, ac)
			ci.draw_line(Vector2(-sw * 0.7, waist_y + 3), Vector2(sw * 0.7, waist_y + 3), band, 1.4)
			if race == "android":
				for k in 4:
					ci.draw_circle(Vector2(-sw + 4.5 + k * (sw * 2 - 9) / 3.0, shoulder_y + 4), 0.8, OUT)
			if _set_complete(gear):
				_emblem(ci, Vector2(0, chest_y + 3), 3.2)
		for side in [-1.0, 1.0]:
			if (mech_r and side > 0.0) or (mech_l and side < 0.0):
				continue
			var pad_w := 7.0 + (2.0 if race == "demon" else 0.0) + (1.5 if armor >= 3 else 0.0)
			ci.draw_colored_polygon(_ellipse(Vector2(side * (sw - 1) + hx, shoulder_y + 1), pad_w * 0.6, 3.6), OUT)
			ci.draw_colored_polygon(_ellipse(Vector2(side * (sw - 1) + hx, shoulder_y + 1), pad_w * 0.6 - 1.0, 2.6), ac)
			ci.draw_line(Vector2(side * (sw - 1) - 3 + hx, shoulder_y + 3.4), Vector2(side * (sw - 1) + 3 + hx, shoulder_y + 3.4), band, 1.0)
	# --- arms
	var reach: float = 0.0 if race != "xeno" else 6.0
	for side in [-1.0, 1.0]:
		var shoulder := Vector2(side * (sw - 1.5) + hx, shoulder_y + 2)
		var elbow := Vector2(side * (sw + 1.5) + hx * 0.7 + side * belly * 0.6, waist_y - 1)
		var hand := Vector2(side * (sw + 0.5) + hx * 0.5 + side * belly * 0.6 - walk_step * 3.0 * side, hand_y + reach * 0.3)
		elbow.x -= walk_step * 1.5 * side
		var is_mech: bool = (mech_r and side > 0.0) or (mech_l and side < 0.0)
		if is_mech:
			var big := 3.0 if c.get("mech_left", false) == false else 1.0
			_limb(ci, [shoulder, elbow, hand], STEEL, lw + 1.2 + big)
			ci.draw_circle(elbow, 2.4, STEEL.darkened(0.3))
			if weapon > 0 and sortie and race == "cyborg" and side > 0.0:
				_rect(ci, Rect2(hand.x - 3, hand.y - 2, 6, 7), Color("#5a6470"))
				ci.draw_line(hand + Vector2(0, 5), hand + Vector2(0, 13), Color("#ff7a3c") if weapon >= 3 else OUT, 2.4)
			else:
				ci.draw_colored_polygon(_circle(hand, 3.0 + big * 0.4), STEEL.darkened(0.1))
		else:
			var sleeve := job.darkened(0.06) if race != "android" else skin.darkened(0.04)
			if race == "ether":
				sleeve = Color(job, 0.5)
			if c.get("rolled", false):
				_limb(ci, [shoulder, elbow], sleeve, lw + 0.6)
				_limb(ci, [elbow, hand], skin, lw)
				ci.draw_circle(elbow, (lw + 0.6) * 0.62, sleeve.darkened(0.1))
			elif c.has("coat"):
				_limb(ci, [shoulder, elbow, hand], Color(c["coat"]).darkened(0.05), lw + 1.2)
				ci.draw_circle(hand + Vector2(0, -1.6), (lw + 1.2) * 0.62, Color(c.get("coat_trim", c["coat"])))
			else:
				_limb(ci, [shoulder, elbow, hand], sleeve, lw + 0.4)
			if c.get("bandage", false):
				for q in 3:
					var bp: Vector2 = elbow.lerp(hand, 0.25 + q * 0.22)
					ci.draw_line(bp + Vector2(-lw * 0.6, -0.4), bp + Vector2(lw * 0.6, 0.6), Color("#efe6d6"), 1.4)
			if race == "android":
				ci.draw_circle(elbow, 1.5, STEEL.darkened(0.3))
			if armor >= 3 and race != "ether":
				ci.draw_line(shoulder + Vector2(side * 2.6, 1), hand + Vector2(side * 2.4, -2), STEEL.lightened(0.2), 1.2)
			if race == "xeno" and armor >= 1:
				_rect(ci, Rect2(elbow.x - 2.4, elbow.y + 2, 4.8, (hand.y - elbow.y) * 0.6), _armor_col(armor, race))
			var glove := armor >= 1 and race != "ether"
			ci.draw_colored_polygon(_circle(hand, 2.2), OUT)
			ci.draw_colored_polygon(_circle(hand, 1.6), Color("#3a3036") if glove else skin)
	# --- head (layer 4)
	var head_c := Vector2(hx * 1.3, top + 5 + slouch * 1.3)
	if ship_mode:
		var fx := signf(facing if facing != 0.0 else 1.0)
		ci.draw_set_transform(pos + Vector2(0, -lift * s) + Vector2(head_c.x * fx, head_c.y - 1.0) * s, 0.0,
			Vector2(s * fx, s) * SHIP_HEAD_SCALE)
		_head(ci, Vector2.ZERO, race, skin, c, sortie and armor >= 3)
		ci.draw_set_transform(pos + Vector2(0, -lift * s), 0.0, Vector2(s * fx, s))
	else:
		_head(ci, head_c, race, skin, c, sortie and armor >= 3)
	# --- hand items (layer 5)
	var rhand := Vector2(sw + 0.5 + hx * 0.5 + belly * 0.6, hand_y + reach * 0.3)
	var lhand := Vector2(-sw - 0.5 + hx * 0.5 - belly * 0.6, hand_y + reach * 0.3)
	if weapon > 0 and not (race == "cyborg" and sortie) and not ship_mode:  # in the ship the weapon hangs on the back
		if sortie or weapon <= 2:
			_weapon(ci, rhand, weapon, sortie, race)
	if tool > 0:
		_tool(ci, lhand, Vector2(-hw, waist_y + 5), Vector2(-sw - 8, shoulder_y - 10), tool)
	if c.has("prop"):
		_prop(ci, str(c["prop"]), lhand, rhand, Vector2(-sw + hx, shoulder_y))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _armor_col(armor: int, race: String) -> Color:
	var cols := [Color("#b89a6a"), Color("#5a6470"), Color("#6f7a8c"), Color("#7a86a0")]
	var col: Color = cols[clampi(armor, 1, 4) - 1]
	return col.lightened(0.15) if race == "android" else col


static func _set_complete(gear: Dictionary) -> bool:
	var g := int(gear.get("armor", 0))
	return g > 0 and int(gear.get("weapon", 0)) == g and int(gear.get("tool", 0)) == g


static func _emblem(ci: CanvasItem, p: Vector2, r: float) -> void:
	ci.draw_circle(p, r + 0.8, OUT)
	ci.draw_circle(p, r, Color("#3d5a80"))
	var pts := PackedVector2Array()
	for k in 10:
		var a := -PI * 0.5 + k * PI / 5.0
		pts.append(p + Vector2(cos(a), sin(a)) * (r * (0.85 if k % 2 == 0 else 0.38)))
	ci.draw_colored_polygon(pts, Color("#e0b040"))


static func _head(ci: CanvasItem, c: Vector2, race: String, skin: Color, d: Dictionary, helmet: bool) -> void:
	var hair: Color = d.get("hair", Color("#4a3426"))
	var style: String = d.get("hair_style", "short")
	var marks: Array = d.get("marks", [])
	var eye := Color("#1c1418")
	# hair behind
	if (style == "long" or style == "swept") and not helmet:
		_poly(ci, [c + Vector2(-4.6, -2), c + Vector2(4.6, -2), c + Vector2(5, 9), c + Vector2(-5, 9)], hair)
	if race == "xeno":
		for k in 4:
			var a := -0.5 + k * 0.33
			var tip := c + Vector2(sin(a) * 9 - 2, 7 + cos(a) * 3 + k)
			ci.draw_line(c + Vector2(-1 + k, 2), tip, OUT, 2.6)
			ci.draw_line(c + Vector2(-1 + k, 2), tip, skin.darkened(0.2), 1.6)
			if marks.has("beads"):
				ci.draw_circle(tip, 1.2, [Color("#ffd23f"), Color("#4fb3d9"), Color("#e0506a"), Color("#ffffff")][k])
	# face
	var face := _ellipse(c, 4.0 if race != "android" else 4.4, 5.0)
	if race == "ether":
		ci.draw_colored_polygon(face, Color(skin, 0.85))
		ci.draw_polyline(_closed(face), OUT, 1.0)
	else:
		_poly(ci, face, skin)
	match race:
		"android":
			_rect(ci, Rect2(c.x - 3.4, c.y - 1.2, 6.8, 2.2), Color("#2a2f3a"))
			if d.get("screen", "") == "happy":
				ci.draw_arc(c + Vector2(-1.6, 0.6), 0.9, PI, TAU, 6, Color("#4fe0ff"), 0.8)
				ci.draw_arc(c + Vector2(1.6, 0.6), 0.9, PI, TAU, 6, Color("#4fe0ff"), 0.8)
			else:
				ci.draw_line(c + Vector2(-2.6, -0.1), c + Vector2(2.6, -0.1), Color("#4fe0ff"), 1.0)
			ci.draw_line(c + Vector2(0, -5), c + Vector2(0, -8), OUT, 0.8)
			ci.draw_circle(c + Vector2(0, -8.4), 0.8, Color("#ff6a5a"))
		"xeno":
			for p in [Vector2(-1.8, -1), Vector2(1.8, -1), Vector2(0, -3)]:
				ci.draw_circle(c + p, 0.95, eye)
		"ether":
			ci.draw_circle(c + Vector2(-1.6, -0.6), 0.9, Color.WHITE)
			ci.draw_circle(c + Vector2(1.6, -0.6), 0.9, Color.WHITE)
		_:
			if d.has("expr"):
				_face(ci, c, race, d)
			else:
				ci.draw_circle(c + Vector2(-1.6, -0.4), 0.7, Color("#ff3a2a") if race == "demon" else eye)
				ci.draw_circle(c + Vector2(1.6, -0.4), 0.7, Color("#ff3a2a") if race == "demon" else eye)
				ci.draw_line(c + Vector2(-1, 2.4), c + Vector2(1, 2.4), OUT, 0.6)
			if race == "cyborg":
				_rect(ci, Rect2(c.x + 0.4, c.y - 3, 3.6, 4.2), STEEL)
				ci.draw_circle(c + Vector2(1.8, -0.6), 0.9, Color("#ff5a4a"))
	# hair front / hood
	if not helmet and race in ["human", "cyborg", "demon"]:
		match style:
			"short", "long":
				_poly(ci, [c + Vector2(-4.2, -1.5), c + Vector2(-3.6, -4.8), c + Vector2(0, -6), c + Vector2(3.6, -4.8),
					c + Vector2(4.2, -1.5), c + Vector2(1.5, -3.4), c + Vector2(-1.8, -3.2)], hair)
			"bob":
				_poly(ci, [c + Vector2(-4.6, 2.5), c + Vector2(-4.2, -4.4), c + Vector2(0, -6), c + Vector2(4.2, -4.4),
					c + Vector2(4.6, 2.5), c + Vector2(3.2, -2.6), c + Vector2(-3.2, -2.6)], hair)
			"tied":
				_poly(ci, [c + Vector2(-4.2, -1.5), c + Vector2(-3.6, -4.8), c + Vector2(0, -6), c + Vector2(3.6, -4.8),
					c + Vector2(4.2, -1.5), c + Vector2(1.5, -3.4), c + Vector2(-1.8, -3.2)], hair)
				ci.draw_circle(c + Vector2(-4.6, -3.6), 1.6, hair)
			"wild", "spiky", "mohawk", "undercut", "buns", "low_bun", "swept":
				_hair_v32(ci, c, style, hair)
			"crop_tail", "slick", "braid":
				_hair_v39(ci, c, style, hair)
			"gray":
				_poly(ci, [c + Vector2(-4.3, 0), c + Vector2(-3.8, -4.6), c + Vector2(0, -5.8), c + Vector2(3.8, -4.6),
					c + Vector2(4.3, 0), c + Vector2(3, -3.6), c + Vector2(-3, -3.6)], Color("#b8b4ae"))
	if race == "demon":
		for side in [-1.0, 1.0]:
			var broken: bool = marks.has("broken_horn") and side > 0.0
			var tip := c + Vector2(side * 6.5, -9.5 if not broken else -6.5)
			_poly(ci, [c + Vector2(side * 2.2, -4.2), tip, c + Vector2(side * 4, -3.2)], Color("#3a2a2a"))
			if marks.has("horn_ring") and side < 0.0:
				ci.draw_circle(c + Vector2(-4.6, -6.6), 1.2, Color("#c9b27a"))
	# helmet (sortie, armor >= 3)
	if helmet:
		if race == "android":
			_rect(ci, Rect2(c.x - 4.6, c.y - 2.0, 9.2, 3.2), Color("#2a2f3a"))
			ci.draw_line(c + Vector2(-3.8, -0.4), c + Vector2(3.8, -0.4), Color("#4fe0ff"), 1.4)
		elif race == "ether":
			_ring(ci, c, 7.5, 2.2, Color(0.8, 0.9, 1.0, 0.8))
		else:
			var hc := Color("#6f7a8c")
			var dome := _ellipse(c + Vector2(0, -1), 5.4, 5.8)
			_poly(ci, dome, hc)
			_rect(ci, Rect2(c.x - 4.2, c.y - 1.6, 8.4, 3.2), Color("#4fb3d9", 0.85))
			if race == "cyborg":
				_rect(ci, Rect2(c.x - 4.6, c.y - 6.4, 4.6, 9), hc.darkened(0.1))
			if race == "demon":
				for side in [-1.0, 1.0]:
					_poly(ci, [c + Vector2(side * 3, -5.4), c + Vector2(side * 7, -10), c + Vector2(side * 4.6, -4.6)], Color("#3a2a2a"))
	if not helmet:
		_race_hair_v39(ci, c, race, str(d.get("hair_style", "")), d)
	_marks_v39(ci, c, race, d)
	# personal marks on top
	if marks.has("goggles") and not helmet:
		_rect(ci, Rect2(c.x - 4, c.y - 4.8, 8, 1.8), Color("#3a3036"))
		ci.draw_circle(c + Vector2(-1.8, -3.9), 1.1, Color("#ffd23f"))
		ci.draw_circle(c + Vector2(1.8, -3.9), 1.1, Color("#ffd23f"))
	if marks.has("scarf"):
		var sc: Color = d.get("scarf_col", Color("#d0402f"))
		if d.get("scarf_long", false):
			var tail := PackedVector2Array([c + Vector2(3, 6.5), c + Vector2(9, 7 + sin(t * 4.0)), c + Vector2(15, 5 + sin(t * 4.0 + 1.0) * 2.0),
				c + Vector2(15.5, 8 + sin(t * 4.0 + 1.0) * 2.0), c + Vector2(9, 10), c + Vector2(3, 9)])
			_poly(ci, tail, sc)
		_poly(ci, [c + Vector2(-4.4, 5), c + Vector2(4.4, 5), c + Vector2(4, 7.4), c + Vector2(-4, 7.4)], sc)
		_poly(ci, [c + Vector2(2, 7), c + Vector2(4.2, 7), c + Vector2(5.4, 13), c + Vector2(3.2, 13)], sc)
	if marks.has("weld_mask") and not helmet:
		_rect(ci, Rect2(c.x - 4.2, c.y - 7.6, 8.4, 3), Color("#4a4f58"))
		_rect(ci, Rect2(c.x - 2.4, c.y - 7, 4.8, 1.4), Color("#2a5a3a"))
	if marks.has("star_pin"):
		_emblem(ci, c + Vector2(-2.5, 10.5), 1.3)
	if marks.has("glasses") and not helmet:
		ci.draw_arc(c + Vector2(-1.6, -0.4), 1.2, 0, TAU, 10, OUT, 0.6)
		ci.draw_arc(c + Vector2(1.6, -0.4), 1.2, 0, TAU, 10, OUT, 0.6)
	if race == "ether":
		for k in int(d.get("rings", 1)):
			_ring(ci, c + Vector2(0, 14 + k * 7), 9 + k * 1.5, 2.2, Color(1, 1, 1, 0.45))


static func _weapon(ci: CanvasItem, h: Vector2, grade: int, sortie: bool, race: String) -> void:
	var big := 1.3 if race == "demon" else 1.0
	match grade:
		1:
			_rect(ci, Rect2(h.x - 1, h.y - 3, 6 * big, 2.6), Color("#5a5f68"))
			_rect(ci, Rect2(h.x - 0.4, h.y - 0.6, 2, 3.4), Color("#4a3a2a"))
		2:
			var a := h + Vector2(-5, 4)
			var e := h + Vector2(9, -9) * big
			ci.draw_line(a, e, OUT, 3.4)
			ci.draw_line(a, e, Color("#5a6470"), 2.0)
			ci.draw_circle(e, 1.0, Color("#7dff9a"))
		3:
			ci.draw_line(h + Vector2(-1, 2), h + Vector2(2, -2), OUT, 3.0)
			ci.draw_line(h + Vector2(2, -2), h + Vector2(9, -11) * big, Color("#ff7a3c", 0.9), 2.4)
			ci.draw_line(h + Vector2(2, -2), h + Vector2(9, -11) * big, Color("#ffe0a0"), 0.8)
		4:
			ci.draw_line(h + Vector2(0, 14), h + Vector2(0, -40) * big, OUT, 2.8)
			ci.draw_line(h + Vector2(0, 14), h + Vector2(0, -40) * big, Color("#c9b27a"), 1.4)
			_poly(ci, [h + Vector2(-2.4, -40 * big), h + Vector2(0, -48 * big), h + Vector2(2.4, -40 * big)], Color("#bff0ff"))
			ci.draw_circle(h + Vector2(0, -43 * big), 4.0, Color(0.75, 0.94, 1.0, 0.3))
	ci.draw_circle(h + Vector2(0, 1.6), 0.9, GEAR_GRADE[clampi(grade, 1, 4) - 1])


static func _tool(ci: CanvasItem, hand: Vector2, belt: Vector2, shoulder: Vector2, grade: int) -> void:
	match grade:
		1:
			ci.draw_line(belt, belt + Vector2(-1, 6), Color("#9aa0a8"), 1.6)
			ci.draw_line(belt + Vector2(-2, 0), belt + Vector2(1, 0), Color("#9aa0a8"), 1.6)
		2:
			_rect(ci, Rect2(hand.x - 3.5, hand.y - 5, 5, 6.5), Color("#3a3e48"))
			_rect(ci, Rect2(hand.x - 2.7, hand.y - 4.2, 3.4, 3.6), Color("#7dff9a", 0.85))
		3:
			_rect(ci, Rect2(hand.x - 1.5, hand.y - 13, 5.5, 7), Color("#3a3e48"))
			_rect(ci, Rect2(hand.x - 0.7, hand.y - 12.2, 3.9, 4.6), Color("#e0b040", 0.85))
		4:
			var d := shoulder + Vector2(0, sin(t * 2.2) * 1.5)
			ci.draw_colored_polygon(_ellipse(d, 4.2, 2.4), OUT)
			ci.draw_colored_polygon(_ellipse(d, 3.4, 1.7), Color("#9aa0a8"))
			ci.draw_line(d + Vector2(-5.5, -2.4), d + Vector2(5.5, -2.4), OUT, 1.0)
			ci.draw_circle(d + Vector2(0, 0.4), 0.9, Color("#7dff9a"))


# Moch: the ship AI avatar (no body): a floating orb with a face screen and memory rings.
static func mochi(ci: CanvasItem, pos: Vector2, s: float, rings: int) -> void:
	ci.draw_set_transform(pos, 0.0, Vector2.ONE * s)
	ci.draw_colored_polygon(_ellipse(Vector2(0, 0), 10, 2.5), Color(0, 0, 0, 0.3))
	var c := Vector2(0, -38 + sin(t * 2.0) * 2.0)
	ci.draw_circle(c, 18.0, Color(0.5, 0.9, 1.0, 0.12))
	ci.draw_circle(c, 12.5, OUT)
	ci.draw_circle(c, 11.5, Color("#e8eef4"))
	_rect(ci, Rect2(c.x - 8, c.y - 5, 16, 9), Color("#20303c"))
	ci.draw_arc(c + Vector2(-3.5, 0), 1.8, PI, TAU, 8, Color("#7df0ff"), 1.2)
	ci.draw_arc(c + Vector2(3.5, 0), 1.8, PI, TAU, 8, Color("#7df0ff"), 1.2)
	ci.draw_arc(c + Vector2(0, 2.2), 2.0, 0.2, PI - 0.2, 8, Color("#7df0ff"), 1.0)
	for k in rings:
		var r := 16.0 + k * 4.0
		ci.draw_arc(c, r, -0.4 + t * (0.6 + k * 0.2), 2.4 + t * (0.6 + k * 0.2), 24, Color(0.5, 0.9, 1.0, 0.7), 1.2)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ------------------------------------------------------------------ sheets


static func _poly(ci: CanvasItem, pts, fill: Color) -> void:
	var p := PackedVector2Array(pts)
	ci.draw_colored_polygon(p, fill)
	ci.draw_polyline(_closed(p), OUT, 1.0)


static func _rect(ci: CanvasItem, r: Rect2, fill: Color) -> void:
	ci.draw_rect(r, fill)
	ci.draw_rect(r, OUT, false, 0.8)


static func _limb(ci: CanvasItem, pts: Array, col: Color, w: float) -> void:
	var p := PackedVector2Array(pts)
	ci.draw_polyline(p, OUT, w + 1.6)
	ci.draw_polyline(p, col, w)


static func _ring(ci: CanvasItem, c: Vector2, rx: float, ry: float, col: Color) -> void:
	ci.draw_polyline(_closed(_ellipse(c, rx, ry)), col, 1.0)


static func _ellipse(c: Vector2, rx: float, ry: float, n: int = 20) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in n:
		var a := TAU * k / n
		out.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return out


static func _circle(c: Vector2, r: float) -> PackedVector2Array:
	return _ellipse(c, r, r, 14)


static func _closed(p: PackedVector2Array) -> PackedVector2Array:
	var out := p.duplicate()
	out.append(p[0])
	return out


# ------------------------------------------------------------------ v3.1 body variety (docs/character_design.md §4-5)

const FRAMES31 := [
	{"h": 7.2, "sw_k": 0.85, "hw_k": 0.9, "lw_k": 0.8},
	{},
	{"sw_k": 1.18, "hw_k": 0.95, "lw_k": 1.18},
	{"h": 6.6, "size": 0.95, "sw_k": 1.2, "hw_k": 1.15, "lw_k": 1.3, "belly": 1.0, "stance": 1.2},
	{"h": 7.2, "size": 1.1, "sw_k": 1.35, "hw_k": 1.3, "lw_k": 1.45, "belly": 3.0, "stance": 1.3},
	{"h": 7.8, "size": 1.03, "sw_k": 0.88, "hw_k": 0.85, "lw_k": 0.85},
]
const POSTURES31 := [{}, {"slouch": 4.0, "lean": 2.5}, {"slouch": -2.5, "sw_k": 1.08}, {"lean": 4.0, "slouch": 1.5, "stance": 1.6},
	{"lean": -2.0, "stance": 0.7}]
const RANGE31 := {
	"human": [{"h": 6.6, "size": 0.95, "sw_k": 0.9}, {}, {"h": 7.2, "size": 1.1, "sw_k": 1.35, "hw_k": 1.3, "lw_k": 1.45, "belly": 3.0, "stance": 1.3}],
	"android": [{"h": 7.4, "sw_k": 0.82, "hw_k": 0.85, "lw_k": 0.8}, {}, {"h": 6.8, "sw_k": 1.35, "hw_k": 1.2, "lw_k": 1.45, "stance": 1.3}],
	"demon": [{"h": 7.8, "sw_k": 0.92, "lw_k": 0.85}, {"size": 1.12, "sw_k": 1.3, "hw_k": 1.2, "lw_k": 1.4, "stance": 1.3}, {"h": 7.2, "slouch": 3.5, "lean": 2.0}],
	"xeno": [{}, {"h": 6.8, "belly": 3.0, "hw_k": 1.2, "lw_k": 1.2}, {"h": 8.0, "size": 1.05, "sw_k": 0.9}],
	"cyborg": [{}, {"size": 1.08, "sw_k": 1.3, "hw_k": 1.2, "lw_k": 1.4, "stance": 1.3}, {"slouch": 3.0, "lean": 1.5, "mech_left": true, "h": 6.8}],
	"ether": [{"size": 0.85}, {}, {"size": 1.15, "h": 7.4}],
}
const CAST31 := {
	"nova": {"sw_k": 1.08, "lw_k": 1.08},
	"sage": {"h": 6.7, "size": 0.95, "slouch": 3.5, "lean": 2.0, "sw_k": 0.9, "lw_k": 0.85},
	"raven": {"h": 7.9, "size": 1.05, "slouch": -2.5, "sw_k": 0.95},
	"noa": {"h": 6.6, "size": 0.95, "sw_k": 1.2, "hw_k": 1.15, "lw_k": 1.3, "belly": 1.0, "stance": 1.2},
	"unit7": {"h": 6.8, "sw_k": 1.35, "hw_k": 1.2, "lw_k": 1.45, "stance": 1.3},
	"bael": {"size": 1.12, "sw_k": 1.32, "hw_k": 1.2, "lw_k": 1.45, "belly": 1.5, "stance": 1.35},
	"curie": {"h": 8.0, "size": 1.03, "lean": 3.0, "slouch": 1.5, "sw_k": 0.85},
	"steel": {"size": 1.1, "sw_k": 1.3, "hw_k": 1.25, "lw_k": 1.4, "belly": 3.0, "stance": 1.3},
	"lumen": {"size": 0.85},
}
const CAST_IDS := ["nova", "mochi", "sage", "raven", "noa", "unit7", "bael", "curie", "steel", "lumen"]


static func _coat_back(ci: CanvasItem, c: Dictionary, sw: float, hw: float, hx: float, belly: float, sy: float, cy: float, ky: float) -> void:
	var col: Color = c["coat"]
	var hem := maxf(ky + float(c.get("coat_len", 6.0)) * HEADS_K, sy + 8.0)
	var fl := float(c.get("coat_flare", 4.0))
	var pts := PackedVector2Array([Vector2(-sw + hx, sy + 1), Vector2(sw + hx, sy + 1), Vector2(sw * 0.95 + belly + fl, hem)])
	var n := 7
	for k in range(1, n + 1):  # k = 0 would repeat the corner above (bad triangulation)
		var f := float(k) / n
		var x := lerpf(sw * 0.95 + belly + fl, -sw * 0.95 - belly - fl, f)
		var yy := hem
		if c.get("coat_jag", false) and k % 2 == 1:
			yy -= 4.0
		pts.append(Vector2(x, yy + sin(f * 6.0 + t * 2.0) * 0.6))
	_poly(ci, pts, col)
	if c.has("coat_trim"):
		ci.draw_line(Vector2(-sw * 0.95 - belly - fl, hem), Vector2(sw * 0.95 + belly + fl, hem), Color(c["coat_trim"]), 1.4)


static func _costume_front(ci: CanvasItem, c: Dictionary, sw: float, hw: float, hx: float, belly: float, sy: float, chy: float, wy: float, cy: float,
		ky: float, chin: float) -> void:
	if c.has("coat"):  # open lapels over the shirt
		var col: Color = c["coat"]
		for side in [-1.0, 1.0]:
			_poly(ci, [Vector2(side * sw + hx, sy + 1), Vector2(side * sw * 0.25 + hx, sy + 1), Vector2(side * hw * 0.35 + hx * 0.5, cy + 2),
				Vector2(side * (sw * 0.95 + belly + 1.0), cy + 6)], col.lightened(0.04))
		if c.has("coat_trim"):
			ci.draw_line(Vector2(-sw * 0.25 + hx, sy + 1), Vector2(-hw * 0.35 + hx * 0.5, cy + 2), Color(c["coat_trim"]), 1.0)
			ci.draw_line(Vector2(sw * 0.25 + hx, sy + 1), Vector2(hw * 0.35 + hx * 0.5, cy + 2), Color(c["coat_trim"]), 1.0)
	if c.has("apron"):
		_poly(ci, [Vector2(-hw * 0.8 + hx * 0.5, chy), Vector2(hw * 0.8 + hx * 0.5, chy), Vector2(hw * 1.05 + belly, ky - 1),
			Vector2(-hw * 1.05 - belly, ky - 1)], Color(c["apron"]))
		ci.draw_line(Vector2(-hw * 0.8 + hx * 0.5, chy), Vector2(-2 + hx, chin + 4), OUT, 0.8)
		ci.draw_line(Vector2(hw * 0.8 + hx * 0.5, chy), Vector2(2 + hx, chin + 4), OUT, 0.8)
		_rect(ci, Rect2(-3 + hx * 0.5, wy + 2, 6, 4), Color(c["apron"]).darkened(0.15))
	if c.has("sash"):
		var sc: Color = c["sash"]
		ci.draw_colored_polygon(PackedVector2Array([Vector2(-sw + 1 + hx, sy + 1), Vector2(-sw + 5 + hx, sy + 1), Vector2(hw + 1, cy - 1),
			Vector2(hw - 3, cy)]), sc)
	if c.has("stripes"):  # hazard stripes on the chest
		for k in 4:
			var x0 := -sw * 0.6 + k * sw * 0.32 + hx
			ci.draw_colored_polygon(PackedVector2Array([Vector2(x0, wy - 1), Vector2(x0 + 2, wy - 4), Vector2(x0 + 4, wy - 4), Vector2(x0 + 2, wy - 1)]),
				Color(c["stripes"]))
	if c.has("patches"):
		for k in int(c["patches"]):
			var pp := Vector2((-0.5 + _hh(k) ) * sw * 1.2 + hx, lerpf(chy, cy - 3, _hh(k + 5)))
			_rect(ci, Rect2(pp, Vector2(3.2, 2.6)), [Color("#c9a640"), Color("#6f7a5a"), Color("#5a7a9a")][k % 3])
	if c.has("pouches"):
		for k in int(c["pouches"]):
			var px := lerpf(-hw * 0.95, hw * 0.95 - 3, float(k) / maxf(1, int(c["pouches"]) - 1))
			_rect(ci, Rect2(px, wy + 5, 3.2, 3.4), Color("#8a6a3a"))
	if c.has("number"):
		ci.draw_string(_small_font(), Vector2(-3.5 + hx, chy + 3.5), str(c["number"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 5, Color("#d0402f"))
	if c.has("collar"):
		var cc: Color = c["collar"]
		var hgt := float(c.get("collar_h", 4.0))
		for side in [-1.0, 1.0]:
			_poly(ci, [Vector2(side * 1.8 + hx, sy + 2), Vector2(side * (sw * 0.55) + hx, sy + 1), Vector2(side * (sw * 0.5 + 1.5) + hx, chin - hgt + 3),
				Vector2(side * 3.2 + hx, chin + 2)], cc)
	if c.has("pack_big"):
		pass


static func _hh(i: int) -> float:
	var v := sin(float(i) * 12.9898 + 1.3) * 43758.5453
	return v - floorf(v)


static func _hair_v32(ci: CanvasItem, c: Vector2, style: String, hair: Color) -> void:
	match style:
		"wild":  # big spiky mess
			var pts := PackedVector2Array([c + Vector2(-4.6, 0)])
			for k in 9:
				var a := PI + k * PI / 8.0
				var r := 6.2 + (2.4 if k % 2 == 0 else 0.0)
				pts.append(c + Vector2(cos(a) * r, sin(a) * r - 1.2))
			pts.append(c + Vector2(4.6, 0))
			pts.append(c + Vector2(2.6, -3.0))
			pts.append(c + Vector2(-0.5, -2.2))
			pts.append(c + Vector2(-3.0, -3.2))
			_poly(ci, pts, hair)
		"spiky":
			_poly(ci, [c + Vector2(-4.2, -1), c + Vector2(-5.6, -5), c + Vector2(-2.6, -5.2), c + Vector2(-1.6, -8.4), c + Vector2(0.8, -5.8),
				c + Vector2(3.2, -8), c + Vector2(3.6, -5), c + Vector2(5.8, -4.2), c + Vector2(4.2, -1), c + Vector2(0, -3.4)], hair)
		"mohawk":
			_poly(ci, [c + Vector2(-1.4, -4.6), c + Vector2(-2, -9), c + Vector2(0, -11), c + Vector2(2, -9.5), c + Vector2(1.6, -4.6)], hair)
			ci.draw_line(c + Vector2(-3.8, -3.2), c + Vector2(-4.2, 0), hair.darkened(0.3), 1.0)
			ci.draw_line(c + Vector2(3.8, -3.2), c + Vector2(4.2, 0), hair.darkened(0.3), 1.0)
		"undercut":
			_poly(ci, [c + Vector2(-4.2, -2.2), c + Vector2(-3.4, -5.4), c + Vector2(1, -6.6), c + Vector2(6, -5), c + Vector2(4.4, -2.6),
				c + Vector2(0.6, -3.8)], hair)
			ci.draw_line(c + Vector2(-4.1, -2.2), c + Vector2(-4.1, 0.5), hair.darkened(0.45), 1.2)
		"buns":
			_poly(ci, [c + Vector2(-4.2, -1.5), c + Vector2(-3.6, -4.8), c + Vector2(0, -6), c + Vector2(3.6, -4.8),
				c + Vector2(4.2, -1.5), c + Vector2(1.5, -3.4), c + Vector2(-1.8, -3.2)], hair)
			ci.draw_circle(c + Vector2(-3.6, -6.2), 2.3, OUT)
			ci.draw_circle(c + Vector2(-3.6, -6.2), 1.8, hair)
			ci.draw_circle(c + Vector2(3.6, -6.2), 2.3, OUT)
			ci.draw_circle(c + Vector2(3.6, -6.2), 1.8, hair)
		"low_bun":
			_poly(ci, [c + Vector2(-4.3, 0), c + Vector2(-3.8, -4.6), c + Vector2(0, -5.8), c + Vector2(3.8, -4.6),
				c + Vector2(4.3, 0), c + Vector2(3, -3.6), c + Vector2(-3, -3.6)], hair)
			ci.draw_circle(c + Vector2(-4.8, 1.4), 2.0, OUT)
			ci.draw_circle(c + Vector2(-4.8, 1.4), 1.5, hair)
			ci.draw_line(c + Vector2(-6, 0.4), c + Vector2(-3.4, 2.6), Color("#c9a640"), 0.8)
		"swept":  # long hair swept to one side, covering one eye
			_poly(ci, [c + Vector2(-4.4, 1), c + Vector2(-4, -4.6), c + Vector2(0, -6), c + Vector2(4.4, -4.2), c + Vector2(4.6, 3),
				c + Vector2(2.4, 1.6), c + Vector2(1.2, -2.8), c + Vector2(-2.6, -3.4)], hair)


static func _face(ci: CanvasItem, c: Vector2, race: String, d: Dictionary) -> void:
	var eye := Color("#ff3a2a") if race == "demon" else Color("#1c1418")
	var expr: String = d.get("expr", "calm")
	var fm: Array = d.get("face_marks", [])
	var brow := Color(d.get("hair", Color("#4a3426"))).darkened(0.2)
	for side in [-1.0, 1.0]:
		var ec := c + Vector2(side * 1.6, -0.4)
		if side < 0 and fm.has("eyepatch"):
			continue
		if side > 0 and fm.has("hair_eye"):
			continue
		match expr:
			"calm", "tired":
				ci.draw_arc(ec, 0.8, 0.2, PI - 0.2, 6, eye, 0.6)
			_:
				ci.draw_circle(ec, 0.85, eye)
				ci.draw_circle(ec + Vector2(-0.25, -0.3), 0.28, Color(1, 1, 1, 0.9))
		match expr:
			"frown", "fierce":
				ci.draw_line(ec + Vector2(-side * 1.1, -1.8), ec + Vector2(side * 1.0, -1.1), brow, 0.7)
			"tired":
				ci.draw_line(ec + Vector2(-1.0, -1.2), ec + Vector2(1.0, -1.6 if side < 0 else -1.6), brow, 0.6)
			_:
				ci.draw_line(ec + Vector2(-1.0, -1.6), ec + Vector2(1.0, -1.7), brow, 0.6)
	match expr:
		"grin":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-1.6, 1.9), c + Vector2(1.6, 1.9), c + Vector2(0.8, 3.0), c + Vector2(-0.8, 3.0)]), OUT)
			ci.draw_line(c + Vector2(-1.2, 2.1), c + Vector2(1.2, 2.1), Color.WHITE, 0.5)
		"smile", "calm":
			ci.draw_arc(c + Vector2(0, 1.6), 1.1, 0.4, PI - 0.4, 6, OUT, 0.6)
		"smirk":
			ci.draw_line(c + Vector2(-1.0, 2.5), c + Vector2(1.2, 2.0), OUT, 0.6)
		"frown", "fierce":
			ci.draw_arc(c + Vector2(0, 3.2), 1.0, PI + 0.5, TAU - 0.5, 6, OUT, 0.6)
			if expr == "fierce":
				ci.draw_line(c + Vector2(0.9, 2.3), c + Vector2(1.1, 3.0), Color.WHITE, 0.5)
		_:
			ci.draw_line(c + Vector2(-1, 2.4), c + Vector2(1, 2.4), OUT, 0.6)
	if fm.has("freckles"):
		for k in 3:
			ci.draw_circle(c + Vector2(-2.4 + k * 0.5, 0.9 + (k % 2) * 0.3), 0.22, Color("#a0603a"))
			ci.draw_circle(c + Vector2(1.6 + k * 0.5, 0.9 + (k % 2) * 0.3), 0.22, Color("#a0603a"))
	if fm.has("bandage_cheek"):
		_rect(ci, Rect2(c.x + 2.0, c.y + 1.2, 1.8, 0.9), Color("#efe6d6"))
		ci.draw_line(c + Vector2(2.9, 1.2), c + Vector2(2.9, 2.1), Color("#c9b8a0"), 0.3)
	if fm.has("scar_eye"):
		ci.draw_line(c + Vector2(-2.6, -2.8), c + Vector2(-0.8, 1.4), Color("#7a2a2a"), 0.6)
	if fm.has("eyepatch"):
		ci.draw_colored_polygon(_ellipse(c + Vector2(-1.6, -0.4), 1.4, 1.2), Color("#1c1418"))
		ci.draw_line(c + Vector2(-4, -2.6), c + Vector2(4, -3.4), Color("#1c1418"), 0.5)
	if fm.has("paint"):
		ci.draw_line(c + Vector2(-3.6, 0.4), c + Vector2(3.6, 0.4), Color(d.get("paint_col", Color("#ffd23f")), 0.85), 0.7)
	if fm.has("blush"):
		ci.draw_circle(c + Vector2(-2.6, 1.2), 0.6, Color(1, 0.4, 0.4, 0.35))
		ci.draw_circle(c + Vector2(2.6, 1.2), 0.6, Color(1, 0.4, 0.4, 0.35))


# ---- v3.9-b gacha look slots (parts_props_design.md 2): hair 12, face marks 10, props 15 (original shapes)

static func _hair_v39(ci: CanvasItem, c: Vector2, style: String, hair: Color) -> void:
	match style:
		"crop_tail":  # shaved sides, short top, small tail at the back
			_poly(ci, [c + Vector2(-3.4, -3.2), c + Vector2(-2.6, -5.6), c + Vector2(0, -6.2), c + Vector2(3.4, -5.2), c + Vector2(3.8, -3),
				c + Vector2(0, -4.4)], hair)
			_rect(ci, Rect2(c.x - 4.4, c.y - 3.2, 0.8, 3.0), hair.darkened(0.35))
			ci.draw_circle(c + Vector2(-4.8, 0.6), 1.2, hair)
		"slick":  # combed straight back
			_poly(ci, [c + Vector2(-4.4, -0.6), c + Vector2(-4.2, -4.6), c + Vector2(-1, -6.4), c + Vector2(3.8, -5.6),
				c + Vector2(4.4, -3.6), c + Vector2(-1, -4.4), c + Vector2(-3.4, -2)], hair)
			ci.draw_line(c + Vector2(-2, -5.6), c + Vector2(3, -5.0), hair.lightened(0.3), 0.5)
		"braid":  # short front, one braid down the side
			_poly(ci, [c + Vector2(-4.2, -1.5), c + Vector2(-3.6, -4.8), c + Vector2(0, -6), c + Vector2(3.6, -4.8),
				c + Vector2(4.2, -1.5), c + Vector2(1.5, -3.4), c + Vector2(-1.8, -3.2)], hair)
			for k in 4:
				ci.draw_circle(c + Vector2(-4.6 - k * 0.3, 0.2 + k * 1.6), 1.0, hair if k % 2 == 0 else hair.darkened(0.2))
			ci.draw_circle(c + Vector2(-5.6, 6.8), 0.7, Color("#d05a5a"))


static func _race_hair_v39(ci: CanvasItem, c: Vector2, race: String, style: String, d: Dictionary) -> void:
	match style:
		"antenna":
			for side in [-1.0, 1.0]:
				ci.draw_line(c + Vector2(side * 2.6, -4.6), c + Vector2(side * 4.2, -9.0), OUT, 0.8)
				ci.draw_circle(c + Vector2(side * 4.2, -9.2), 0.9, Color("#ffd35f"))
		"ear_fins":
			for side in [-1.0, 1.0]:
				_poly(ci, [c + Vector2(side * 3.8, -2.4), c + Vector2(side * 7.6, -4.6), c + Vector2(side * 6.4, -0.6),
					c + Vector2(side * 4, 1.2)], Color("#6fb0c8") if race == "android" else Color("#5f9a60"))
		"crest":
			for k in 3:
				_poly(ci, [c + Vector2(-2.4 + k * 2.4, -4.6), c + Vector2(-1.8 + k * 2.4, -9.0 - (k % 2) * 1.5),
					c + Vector2(-0.6 + k * 2.4, -4.8)], Color("#e07a4a"))
		"halo":
			var rings := 4 if int(d.get("grade", 1)) >= 4 else 2
			for k in rings:
				ci.draw_arc(c + Vector2(0, -7.0 - k * 1.2), 3.2 + k * 0.9, PI + 0.2, TAU - 0.2, 12,
					Color(0.9, 0.95, 1.0, 0.85 - k * 0.15), 0.7)


static func _marks_v39(ci: CanvasItem, c: Vector2, race: String, d: Dictionary) -> void:
	var fm: Array = d.get("face_marks", [])
	if fm.has("spots"):
		ci.draw_circle(c + Vector2(2.4, 1.0), 0.9, Color(0.35, 0.2, 0.15, 0.55))
		ci.draw_circle(c + Vector2(3.2, 2.2), 0.5, Color(0.35, 0.2, 0.15, 0.55))
	if fm.has("cheek_line"):
		for side in [-1.0, 1.0]:
			ci.draw_line(c + Vector2(side * 2.2, 0.9), c + Vector2(side * 3.6, 1.7), Color("#e0506a"), 0.6)
	if fm.has("square_glasses"):
		for side in [-1.0, 1.0]:
			ci.draw_rect(Rect2(c.x + side * 1.6 - 1.2, c.y - 1.4, 2.4, 1.9), OUT, false, 0.5)
		ci.draw_line(c + Vector2(-0.4, -0.5), c + Vector2(0.4, -0.5), OUT, 0.5)
	if fm.has("nose_bandage"):
		_rect(ci, Rect2(c.x - 1.2, c.y + 0.4, 2.4, 0.8), Color("#efe6d6"))
	if fm.has("chin_scar"):
		ci.draw_line(c + Vector2(0.8, 3.2), c + Vector2(2.2, 4.4), Color("#7a2a2a"), 0.5)
	if fm.has("mole"):
		ci.draw_circle(c + Vector2(-2.2, 2.2), 0.35, OUT)
	if fm.has("lens_glow"):
		ci.draw_circle(c + Vector2(1.8, -0.4), 1.5, Color(1.0, 0.35, 0.25, 0.35))
		ci.draw_circle(c + Vector2(1.8, -0.4), 0.7, Color("#ff5a4a"))
	if fm.has("glow_lines"):
		var gc := Color(0.55, 0.95, 1.0, 0.85)
		ci.draw_line(c + Vector2(-3.2, -3.0), c + Vector2(-1.8, 1.8), gc, 0.5)
		ci.draw_line(c + Vector2(3.2, -3.0), c + Vector2(1.8, 1.8), gc, 0.5)
		ci.draw_circle(c + Vector2(0, -4.2), 0.5, gc)
	if fm.has("eyepatch") and race != "human" and race != "demon" and race != "cyborg":
		ci.draw_colored_polygon(_ellipse(c + Vector2(-1.6, -0.4), 1.4, 1.2), Color("#1c1418"))


static func _prop(ci: CanvasItem, kind: String, lh: Vector2, rh: Vector2, back: Vector2) -> void:
	match kind:
		"pickaxe":
			ci.draw_line(rh + Vector2(0, 2), rh + Vector2(0, -9), Color("#8a5a2b"), 1.2)
			ci.draw_arc(rh + Vector2(0, -8), 4.0, PI + 0.5, TAU - 0.5, 8, STEEL, 1.4)
		"ore_sack":
			ci.draw_circle(rh + Vector2(0, 4.5), 3.6, Color("#9a7a4a"))
			ci.draw_line(rh + Vector2(-1, 1), rh + Vector2(1, 1), OUT, 0.8)
			ci.draw_circle(rh + Vector2(1, 3.5), 0.9, Color("#c06a40"))
		"flask":
			_rect(ci, Rect2(rh.x - 0.7, rh.y - 1, 1.4, 2.4), Color("#d8e8f0"))
			ci.draw_colored_polygon(PackedVector2Array([rh + Vector2(-0.7, 1.4), rh + Vector2(0.7, 1.4), rh + Vector2(2.6, 5.4),
				rh + Vector2(-2.6, 5.4)]), Color("#7dff9a", 0.85))
		"tongs":
			ci.draw_line(rh, rh + Vector2(-2, 8), STEEL, 0.9)
			ci.draw_line(rh, rh + Vector2(2, 8), STEEL, 0.9)
			ci.draw_circle(rh + Vector2(0, 8.4), 1.0, Color("#ff9a3c"))
		"coin_pouch":
			ci.draw_circle(rh + Vector2(0, 3.2), 2.6, Color("#8a5a2b"))
			ci.draw_circle(rh + Vector2(1.6, 1.2), 0.9, Color("#ffd23f"))
		"ledger":
			_rect(ci, Rect2(rh.x - 2.2, rh.y - 1, 4.4, 5.6), Color("#3a5a8a"))
			ci.draw_line(rh + Vector2(-1.2, 1), rh + Vector2(1.6, 1), Color("#e8d9b8"), 0.5)
			ci.draw_line(rh + Vector2(-1.2, 2.4), rh + Vector2(1.6, 2.4), Color("#e8d9b8"), 0.5)
		"baton":
			ci.draw_line(rh + Vector2(0, 1), rh + Vector2(1.5, -8), OUT, 1.8)
			ci.draw_line(rh + Vector2(0.5, -3), rh + Vector2(1.5, -8), Color("#4fb3d9"), 1.0)
		"shield_badge":
			ci.draw_colored_polygon(PackedVector2Array([back + Vector2(1, 2), back + Vector2(5, 2), back + Vector2(5, 5.5),
				back + Vector2(3, 7), back + Vector2(1, 5.5)]), Color("#c9a640"))
		"compass":
			ci.draw_circle(rh + Vector2(0, 2), 2.2, Color("#c9a640"))
			ci.draw_circle(rh + Vector2(0, 2), 1.6, Color("#f4efe0"))
			ci.draw_line(rh + Vector2(0, 2), rh + Vector2(0.8, 0.8), Color("#d0402f"), 0.5)
		"spyglass":
			ci.draw_line(rh, rh + Vector2(6, -4), Color("#8a5a2b"), 1.6)
			ci.draw_line(rh + Vector2(4, -2.6), rh + Vector2(7, -4.8), Color("#c9a640"), 2.0)
		"oil_can":
			_rect(ci, Rect2(rh.x - 1.8, rh.y + 1, 3.6, 4), Color("#d0402f"))
			ci.draw_line(rh + Vector2(1.8, 2), rh + Vector2(4.4, 0), OUT, 0.7)
		"toolbox":
			_rect(ci, Rect2(rh.x - 3.2, rh.y + 2, 6.4, 3.6), Color("#d08a2a"))
			ci.draw_arc(rh + Vector2(0, 2), 1.4, PI, TAU, 6, OUT, 0.6)
		"thermos":
			_rect(ci, Rect2(rh.x - 1.2, rh.y - 1, 2.4, 6), Color("#3f8a6a"))
			_rect(ci, Rect2(rh.x - 1.2, rh.y - 1.8, 2.4, 1.0), STEEL)
		"lunchbox":
			_rect(ci, Rect2(rh.x - 2.8, rh.y + 1.6, 5.6, 3.6), Color("#e0506a"))
			ci.draw_line(rh + Vector2(-2.8, 3.2), rh + Vector2(2.8, 3.2), Color("#f4efe0"), 0.5)
		"music_box":
			_rect(ci, Rect2(rh.x - 2.6, rh.y + 1.4, 5.2, 3.4), Color("#8a5a8a"))
			ci.draw_line(rh + Vector2(2.6, 2.6), rh + Vector2(4, 2.6), Color("#c9a640"), 0.6)
			ci.draw_circle(rh + Vector2(-1.2, -1.4), 0.6, Color("#ffd23f"))
		"lantern":
			ci.draw_line(rh, rh + Vector2(0, 3), OUT, 0.8)
			ci.draw_circle(rh + Vector2(0, 7), 6.0, Color(1, 0.85, 0.4, 0.18))
			_rect(ci, Rect2(rh.x - 2.2, rh.y + 3, 4.4, 6), Color("#c9a640"))
			_rect(ci, Rect2(rh.x - 1.4, rh.y + 4, 2.8, 4), Color("#ffe8a0"))
		"teacup":
			_poly(ci, [lh + Vector2(-2.4, -1.5), lh + Vector2(2.4, -1.5), lh + Vector2(1.8, 1.8), lh + Vector2(-1.8, 1.8)], Color("#e8e0d0"))
			for k in 2:
				var sx := lh + Vector2(-0.8 + k * 1.6, -2.4)
				ci.draw_polyline(PackedVector2Array([sx, sx + Vector2(0.6, -1.6), sx + Vector2(-0.3, -3.2), sx + Vector2(0.4, -4.6)]),
					Color(1, 1, 1, 0.5), 0.5)
		"jar":
			_poly(ci, [lh + Vector2(-2.6, -2), lh + Vector2(2.6, -2), lh + Vector2(2.8, 4), lh + Vector2(-2.8, 4)], Color(0.7, 0.9, 1.0, 0.55))
			for k in 4:
				ci.draw_circle(lh + Vector2(-1.4 + (k % 2) * 2.4, 0.2 + int(k / 2.0) * 2.0), 0.7,
					[Color("#ffd23f"), Color("#e0506a"), Color("#4fb3d9"), Color("#9affc8")][k])
			_rect(ci, Rect2(lh.x - 2.8, lh.y - 3, 5.6, 1.2), Color("#8a6a3a"))
		"book":
			_poly(ci, [lh + Vector2(-3.6, -1), lh + Vector2(0, 0), lh + Vector2(3.6, -1), lh + Vector2(3.6, 3), lh + Vector2(0, 4), lh + Vector2(-3.6, 3)],
				Color("#e8dcff"))
			ci.draw_line(lh, lh + Vector2(0, 4), OUT, 0.5)
			for k in 3:
				ci.draw_circle(lh + Vector2(-1 + k, -3 - k * 1.6), 0.5, Color(1, 0.9, 1, 0.8))
		"wrench_big":
			var a := back + Vector2(-2, -8)
			var b := back + Vector2(10, 24)
			ci.draw_line(a, b, OUT, 3.4)
			ci.draw_line(a, b, Color("#9aa3b0"), 2.0)
			ci.draw_arc(a, 2.6, 0.5, 5.2, 10, OUT, 2.4)
			ci.draw_arc(a, 2.6, 0.5, 5.2, 10, Color("#9aa3b0"), 1.4)
		"plant":
			_poly(ci, [lh + Vector2(-2.2, 0), lh + Vector2(2.2, 0), lh + Vector2(1.6, 3.4), lh + Vector2(-1.6, 3.4)], Color("#c0703a"))
			ci.draw_line(lh, lh + Vector2(0, -3.6), Color("#3a8a3a"), 0.8)
			ci.draw_colored_polygon(_ellipse(lh + Vector2(-1.2, -3.6), 1.3, 0.7), Color("#6cc36a"))
			ci.draw_colored_polygon(_ellipse(lh + Vector2(1.2, -4.4), 1.3, 0.7), Color("#6cc36a"))
		"banner":
			var top := rh + Vector2(1, -40)
			ci.draw_line(rh + Vector2(1, 6), top, OUT, 1.8)
			ci.draw_line(rh + Vector2(1, 6), top, Color("#c9b27a"), 1.0)
			var fl := PackedVector2Array([top, top + Vector2(12, 2 + sin(t * 3.0)), top + Vector2(10, 8), top + Vector2(14, 14 + sin(t * 3.0)),
				top + Vector2(0, 12)])
			_poly(ci, fl, Color("#5a1f2a"))
			ci.draw_circle(top + Vector2(5, 6), 1.6, Color("#c9b27a"))


# v3.2: identity per lead character (silhouette, hair and face, signature colors, prop, expression habit)
const HERO32 := {
	"nova": {"race": "human", "job": Color("#e8d8b0"), "coat": Color("#2f7f7a"), "coat_trim": Color("#e8743a"), "coat_len": -9.0,
		"coat_flare": 1.0, "collar": Color("#e8d0a0"), "collar_h": 3.0, "hair_style": "wild", "hair": Color("#e8743a"), "expr": "grin",
		"face_marks": ["bandage_cheek"], "marks": ["star_pin"], "prop": "lantern", "boots": Color("#6a3a20"), "grade": 3},
	"sage": {"race": "cyborg", "mech_left": true, "job": Color("#5a6a5a"), "apron": Color("#8a6a3a"), "hair_style": "low_bun",
		"hair": Color("#c8c4be"), "marks": ["glasses"], "expr": "tired", "prop": "teacup", "pouches": 3, "grade": 4},
	"raven": {"race": "demon", "job": Color("#5a1f2a"), "coat": Color("#221a22"), "coat_trim": Color("#c9b27a"), "coat_len": 12.0,
		"coat_flare": 7.0, "coat_jag": true, "collar": Color("#5a1f2a"), "collar_h": 7.0, "hair_style": "swept", "hair": Color("#ece8f4"),
		"marks": ["broken_horn"], "face_marks": ["scar_eye", "hair_eye"], "expr": "smirk", "prop": "banner", "grade": 5},
	"noa": {"race": "human", "job": Color("#e0b030"), "pants": Color("#c89a20"), "rolled": true, "patches": 3, "pouches": 2,
		"hair_style": "buns", "hair": Color("#6b4426"), "marks": ["goggles", "backpack"], "face_marks": ["freckles"], "expr": "grin",
		"gear": {"tool": 1}, "grade": 1},
	"unit7": {"race": "android", "job": Color("#c9a640"), "number": "07", "marks": ["scarf"], "scarf_long": true,
		"scarf_col": Color("#d0402f"), "screen": "happy", "prop": "plant", "grade": 3},
	"bael": {"race": "demon", "job": Color("#6a2a20"), "hair_style": "mohawk", "hair": Color("#2a1418"), "marks": ["horn_ring", "greatsword", "scarf"],
		"scarf_col": Color("#b8461f"), "bandage": true, "rolled": true, "expr": "fierce", "sash": Color("#3a2a22"), "gear": {"armor": 1}, "grade": 2},
	"curie": {"race": "xeno", "job": Color("#2f6a8a"), "sash": Color("#e07a6a"), "pouches": 5, "marks": ["beads"], "prop": "jar", "grade": 2},
	"steel": {"race": "cyborg", "job": Color("#5a5f68"), "stripes": Color("#e0b030"), "hair_style": "undercut", "hair": Color("#3a2a20"),
		"marks": ["weld_mask"], "expr": "frown", "prop": "wrench_big", "rolled": true, "grade": 4},
	"lumen": {"race": "ether", "job": Color("#6a4ab0"), "robe": Color("#d8c8ff"), "rings": 3, "prop": "book", "grade": 5},
}
const HERO_IDS := ["nova", "mochi", "sage", "raven", "noa", "unit7", "bael", "curie", "steel", "lumen"]
