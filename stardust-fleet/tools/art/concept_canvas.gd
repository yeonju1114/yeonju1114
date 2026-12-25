# Role: Draws character design v3.0 sketches: 7-head figures, race builds, cast and gear layers (docs/character_design.md)
# Usage: created by tools/art/concept_sheet.gd; set sheet = "proportion" | "races" | "cast" | "gear" before adding to the tree
# Author: YeonJu / Version : 1.0
extends Control

# Design sketch only: the game still draws crew with scripts/ui/crew_art.gd until the design is confirmed.
# Units: one head height H = 10 units; a 7-head human is 70 units tall, feet at y = 0.
# Captions are Korean data in tools/art/concept_text.json (code stays ASCII, docs/CODING_RULES.md).

const TEXT_PATH := "res://tools/art/concept_text.json"
const BG := Color("#1a1416")
const PANEL := Color("#2a2124")
const TEXT := Color("#f2e3c6")
const DIM := Color("#a8977c")
const ACCENT := Color("#ffd77a")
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

var sheet := "proportion"
var t := 0.6
var tx: Dictionary = {}
var font: Font
var font_small: Font


func _ready() -> void:
	font = load("res://assets/fonts/Galmuri11.ttf")
	font_small = load("res://assets/fonts/Galmuri9.ttf")
	tx = JSON.parse_string(FileAccess.get_file_as_string(TEXT_PATH))
	size = Vector2(960, 540)
	if sheet.ends_with("_layer"):  # silhouette layer: parent already scaled; modulate turns figures dark
		modulate = Color(0.04, 0.03, 0.04)
	else:
		scale = Vector2.ONE * (get_viewport_rect().size.x / 960.0)
		if sheet == "body_sil":
			var layer: Control = get_script().new()
			layer.sheet = "body_sil_layer"
			add_child(layer)
	queue_redraw()


func _text(pos: Vector2, s: String, color: Color = TEXT, px: int = 20, small: bool = false) -> void:
	draw_string(font_small if small else font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)


func _center(cx: float, y: float, w: float, s: String, color: Color = TEXT, px: int = 16) -> void:
	draw_string(font_small, Vector2(cx - w / 2, y), s, HORIZONTAL_ALIGNMENT_CENTER, w, px, color)


func _draw() -> void:
	if sheet == "body_sil_layer":
		_sil_figures()
		return
	draw_rect(Rect2(Vector2.ZERO, size), BG)
	match sheet:
		"body_types":
			_sheet_body_types()
		"race_range":
			_sheet_race_range()
		"cast31":
			_sheet_cast31()
		"body_sil":
			_sheet_body_sil()
		"proportion":
			_sheet_proportion()
		"races":
			_sheet_races()
		"cast":
			_sheet_cast()
		"gear":
			_sheet_gear()


# ------------------------------------------------------------------ figure

# c: {race, skin, hair, hair_style, job, grade, marks: [], gear: {weapon, armor, tool}, mode: "work" | "sortie"}
func figure(pos: Vector2, s: float, c: Dictionary) -> void:
	var race: String = c.get("race", "human")
	var b: Array = BUILD[race]
	var total: float = float(c.get("h", b[0])) * 10.0
	var top := -total
	var chin := top + 10.0
	var y := func(h: float) -> float: return chin + (h - 1.0) / 6.0 * (0.0 - chin)
	var sw: float = b[1] * float(c.get("sw_k", 1.0))
	var hw: float = b[2] * float(c.get("hw_k", 1.0))
	var lw: float = b[4] * float(c.get("lw_k", 1.0))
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
	draw_set_transform(pos + Vector2(0, -lift * s), 0.0, Vector2.ONE * s)
	var shoulder_y: float = y.call(1.3) + slouch * 0.8
	var chest_y: float = y.call(2.0)
	var waist_y: float = y.call(2.8)
	var crotch_y: float = y.call(3.6)
	var knee_y: float = y.call(5.0)
	var hand_y: float = y.call(float(b[3]))
	var mech_r: bool = race == "cyborg" and not c.get("mech_left", false)
	var mech_l: bool = race == "cyborg" and c.get("mech_left", false)
	# shadow and aura
	draw_colored_polygon(_ellipse(Vector2(0, lift), 12, 2.5), Color(0, 0, 0, 0.35))
	if armor >= 4 and sortie:
		draw_colored_polygon(_ellipse(Vector2(0, top * 0.5), sw + 9, -top * 0.56), Color(0.55, 0.85, 1.0, 0.16))
	# --- back layer
	if marks.has("cape"):
		_poly([Vector2(-sw + hx, shoulder_y), Vector2(sw + hx, shoulder_y), Vector2(sw + 6, knee_y + 4), Vector2(0, knee_y + 8),
			Vector2(-sw - 6, knee_y + 4)], Color("#2b2430"))
	if marks.has("backpack"):
		_rect(Rect2(-sw - 5 + hx, shoulder_y + 2, 9, 16), Color("#6b6f78"))
	if race == "demon":
		var tail := PackedVector2Array([Vector2(3, crotch_y), Vector2(14, crotch_y + 8), Vector2(18, crotch_y + 2), Vector2(22, crotch_y - 4)])
		draw_polyline(tail, OUT, 3.4)
		draw_polyline(tail, skin.darkened(0.1), 2.0)
		draw_colored_polygon(PackedVector2Array([Vector2(20, crotch_y - 3), Vector2(23, crotch_y - 9), Vector2(25, crotch_y - 2)]), skin.darkened(0.1))
	if weapon >= 3 and not sortie or marks.has("greatsword"):
		var a := Vector2(-sw + 2, shoulder_y - 8)
		var e := Vector2(sw - 2, crotch_y + 6)
		draw_line(a, e, OUT, 3.6)
		draw_line(a, e, STEEL if weapon != 4 else Color("#c9b27a"), 2.0)
	# --- legs
	if race == "ether":
		var col := skin
		col.a = 0.75
		draw_colored_polygon(PackedVector2Array([Vector2(-hw, crotch_y - 2), Vector2(hw, crotch_y - 2), Vector2(2, -6),
			Vector2(0, 0), Vector2(-2, -6)]), col)
		_ring(Vector2(0, knee_y), 13, 3, Color(skin.lightened(0.3), 0.7))
	else:
		var leg_col := PANTS
		if race == "android":
			leg_col = skin.darkened(0.08)
		elif race == "xeno":
			leg_col = skin.darkened(0.15)
		for side in [-1.0, 1.0]:
			var hip := Vector2(side * hw * 0.45, crotch_y - 2)
			var knee := Vector2(side * hw * 0.42, knee_y)
			var ankle := Vector2(side * hw * 0.4 * stance, -2.5)
			var leg_mech: bool = mech_l and side < 0.0
			_limb([hip, knee, ankle], STEEL if leg_mech else leg_col, lw + 1.2)
			_rect(Rect2(ankle.x - 3 + side, -3.5, 6, 3.5), STEEL.darkened(0.2) if race == "android" else BOOTS)
			if race == "android" or leg_mech:
				draw_circle(knee, 1.6, STEEL.darkened(0.3))
			if armor >= 2 and race != "ether":
				_rect(Rect2(knee.x - 2.6, knee.y + 2, 5.2, 9), _armor_col(armor, race))
				draw_line(Vector2(knee.x - 2.6, knee.y + 11), Vector2(knee.x + 2.6, knee.y + 11), GEAR_GRADE[armor - 1], 1.2)
			if armor >= 3 and race != "ether":
				draw_line(hip + Vector2(side * 3.2, 0), ankle + Vector2(side * 3.2, -2), STEEL.lightened(0.2), 1.2)
				draw_circle(knee + Vector2(side * 3.2, 0), 1.4, STEEL)
	# --- neck, then torso
	if race != "ether":
		_rect(Rect2(-1.8 + hx, chin - 1.5 + slouch * 1.1, 3.6, shoulder_y - chin + 2.5), skin.darkened(0.12) if race != "android" else STEEL)
	var torso := PackedVector2Array([Vector2(-sw + 1.5 + hx, shoulder_y), Vector2(sw - 1.5 + hx, shoulder_y), Vector2(sw + hx, shoulder_y + 3),
		Vector2(sw * 0.72 + belly + hx * 0.5, waist_y), Vector2(hw + belly * 0.5, crotch_y), Vector2(-hw - belly * 0.5, crotch_y),
		Vector2(-sw * 0.72 - belly + hx * 0.5, waist_y), Vector2(-sw + hx, shoulder_y + 3)])
	if race == "ether":
		var robe := job
		robe.a = 0.55
		draw_colored_polygon(torso, robe)
		draw_polyline(_closed(torso), OUT, 1.2)
		draw_circle(Vector2(0, chest_y), 3.6, Color(1, 0.95, 1, 0.35))
		draw_circle(Vector2(0, chest_y), 1.8, Color(1, 1, 1, 0.9))
	else:
		_poly(torso, job if race != "android" else skin)
		draw_colored_polygon(PackedVector2Array([Vector2(sw * 0.2, shoulder_y + 2), Vector2(sw, shoulder_y + 3),
			Vector2(sw * 0.72, waist_y), Vector2(hw, crotch_y), Vector2(hw * 0.3, crotch_y)]), Color(0, 0, 0, 0.14))
		_rect(Rect2(-hw * 0.95, waist_y + 4, hw * 1.9, 2.4), Color("#3a2c22"))
		if race == "android":
			_rect(Rect2(-4, shoulder_y + 6, 8, 3), job)
			draw_circle(Vector2(0, chest_y + 2), 1.4, Color("#7dff9a"))
		if c.get("grade", 1) > 1:
			draw_line(Vector2(-4, shoulder_y + 0.5), Vector2(4, shoulder_y + 0.5), CrewArt.grade_color(int(c["grade"])), 2.0)
	# --- armor (layer 3)
	if race == "ether" and armor > 0:
		for k in armor * 2:
			var a := t * 0.8 + k * TAU / (armor * 2)
			var p := Vector2(cos(a) * (sw + 7), chest_y + 6 + sin(a) * 9)
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, -3), p + Vector2(2, 0), p + Vector2(0, 3), p + Vector2(-2, 0)]),
				Color(0.75, 0.9, 1.0, 0.85))
	elif armor > 0:
		var ac := _armor_col(armor, race)
		var band: Color = GEAR_GRADE[armor - 1]
		if armor >= 2:
			var vest := PackedVector2Array([Vector2(-sw + 3 + hx, shoulder_y + 2), Vector2(sw - 3 + hx, shoulder_y + 2),
				Vector2(sw * 0.7 + belly + hx * 0.5, waist_y + 3), Vector2(-sw * 0.7 - belly + hx * 0.5, waist_y + 3)])
			_poly(vest, ac)
			draw_line(Vector2(-sw * 0.7, waist_y + 3), Vector2(sw * 0.7, waist_y + 3), band, 1.4)
			if race == "android":
				for k in 4:
					draw_circle(Vector2(-sw + 4.5 + k * (sw * 2 - 9) / 3.0, shoulder_y + 4), 0.8, OUT)
			if _set_complete(gear):
				_emblem(Vector2(0, chest_y + 3), 3.2)
		for side in [-1.0, 1.0]:
			if (mech_r and side > 0.0) or (mech_l and side < 0.0):
				continue
			var pad_w := 7.0 + (2.0 if race == "demon" else 0.0) + (1.5 if armor >= 3 else 0.0)
			draw_colored_polygon(_ellipse(Vector2(side * (sw - 1) + hx, shoulder_y + 1), pad_w * 0.6, 3.6), OUT)
			draw_colored_polygon(_ellipse(Vector2(side * (sw - 1) + hx, shoulder_y + 1), pad_w * 0.6 - 1.0, 2.6), ac)
			draw_line(Vector2(side * (sw - 1) - 3 + hx, shoulder_y + 3.4), Vector2(side * (sw - 1) + 3 + hx, shoulder_y + 3.4), band, 1.0)
	# --- arms
	var reach: float = 0.0 if race != "xeno" else 6.0
	for side in [-1.0, 1.0]:
		var shoulder := Vector2(side * (sw - 1.5) + hx, shoulder_y + 2)
		var elbow := Vector2(side * (sw + 1.5) + hx * 0.7 + side * belly * 0.6, waist_y - 1)
		var hand := Vector2(side * (sw + 0.5) + hx * 0.5 + side * belly * 0.6, hand_y + reach * 0.3)
		var is_mech: bool = (mech_r and side > 0.0) or (mech_l and side < 0.0)
		if is_mech:
			var big := 3.0 if c.get("mech_left", false) == false else 1.0
			_limb([shoulder, elbow, hand], STEEL, lw + 1.2 + big)
			draw_circle(elbow, 2.4, STEEL.darkened(0.3))
			if weapon > 0 and sortie and race == "cyborg" and side > 0.0:
				_rect(Rect2(hand.x - 3, hand.y - 2, 6, 7), Color("#5a6470"))
				draw_line(hand + Vector2(0, 5), hand + Vector2(0, 13), Color("#ff7a3c") if weapon >= 3 else OUT, 2.4)
			else:
				draw_colored_polygon(_circle(hand, 3.0 + big * 0.4), STEEL.darkened(0.1))
		else:
			var sleeve := job.darkened(0.06) if race != "android" else skin.darkened(0.04)
			if race == "ether":
				sleeve = Color(job, 0.5)
			_limb([shoulder, elbow, hand], sleeve, lw + 0.4)
			if race == "android":
				draw_circle(elbow, 1.5, STEEL.darkened(0.3))
			if armor >= 3 and race != "ether":
				draw_line(shoulder + Vector2(side * 2.6, 1), hand + Vector2(side * 2.4, -2), STEEL.lightened(0.2), 1.2)
			if race == "xeno" and armor >= 1:
				_rect(Rect2(elbow.x - 2.4, elbow.y + 2, 4.8, (hand.y - elbow.y) * 0.6), _armor_col(armor, race))
			var glove := armor >= 1 and race != "ether"
			draw_colored_polygon(_circle(hand, 2.2), OUT)
			draw_colored_polygon(_circle(hand, 1.6), Color("#3a3036") if glove else skin)
	# --- head (layer 4)
	_head(Vector2(hx * 1.3, top + 5 + slouch * 1.3), race, skin, c, sortie and armor >= 3)
	# --- hand items (layer 5)
	var rhand := Vector2(sw + 0.5 + hx * 0.5 + belly * 0.6, hand_y + reach * 0.3)
	var lhand := Vector2(-sw - 0.5 + hx * 0.5 - belly * 0.6, hand_y + reach * 0.3)
	if weapon > 0 and not (race == "cyborg" and sortie):
		if sortie or weapon <= 2:
			_weapon(rhand, weapon, sortie, race)
	if tool > 0:
		_tool(lhand, Vector2(-hw, waist_y + 5), Vector2(-sw - 8, shoulder_y - 10), tool)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _armor_col(armor: int, race: String) -> Color:
	var cols := [Color("#b89a6a"), Color("#5a6470"), Color("#6f7a8c"), Color("#7a86a0")]
	var col: Color = cols[clampi(armor, 1, 4) - 1]
	return col.lightened(0.15) if race == "android" else col


func _set_complete(gear: Dictionary) -> bool:
	var g := int(gear.get("armor", 0))
	return g > 0 and int(gear.get("weapon", 0)) == g and int(gear.get("tool", 0)) == g


func _emblem(p: Vector2, r: float) -> void:
	draw_circle(p, r + 0.8, OUT)
	draw_circle(p, r, Color("#3d5a80"))
	var pts := PackedVector2Array()
	for k in 10:
		var a := -PI * 0.5 + k * PI / 5.0
		pts.append(p + Vector2(cos(a), sin(a)) * (r * (0.85 if k % 2 == 0 else 0.38)))
	draw_colored_polygon(pts, Color("#e0b040"))


func _head(c: Vector2, race: String, skin: Color, d: Dictionary, helmet: bool) -> void:
	var hair: Color = d.get("hair", Color("#4a3426"))
	var style: String = d.get("hair_style", "short")
	var marks: Array = d.get("marks", [])
	var eye := Color("#1c1418")
	# hair behind
	if style == "long" and not helmet:
		_poly([c + Vector2(-4.6, -2), c + Vector2(4.6, -2), c + Vector2(5, 9), c + Vector2(-5, 9)], hair)
	if race == "xeno":
		for k in 4:
			var a := -0.5 + k * 0.33
			var tip := c + Vector2(sin(a) * 9 - 2, 7 + cos(a) * 3 + k)
			draw_line(c + Vector2(-1 + k, 2), tip, OUT, 2.6)
			draw_line(c + Vector2(-1 + k, 2), tip, skin.darkened(0.2), 1.6)
			if marks.has("beads"):
				draw_circle(tip, 1.2, [Color("#ffd23f"), Color("#4fb3d9"), Color("#e0506a"), Color("#ffffff")][k])
	# face
	var face := _ellipse(c, 4.0 if race != "android" else 4.4, 5.0)
	if race == "ether":
		draw_colored_polygon(face, Color(skin, 0.85))
		draw_polyline(_closed(face), OUT, 1.0)
	else:
		_poly(face, skin)
	match race:
		"android":
			_rect(Rect2(c.x - 3.4, c.y - 1.2, 6.8, 2.2), Color("#2a2f3a"))
			draw_line(c + Vector2(-2.6, -0.1), c + Vector2(2.6, -0.1), Color("#4fe0ff"), 1.0)
			draw_line(c + Vector2(0, -5), c + Vector2(0, -8), OUT, 0.8)
			draw_circle(c + Vector2(0, -8.4), 0.8, Color("#ff6a5a"))
		"xeno":
			for p in [Vector2(-1.8, -1), Vector2(1.8, -1), Vector2(0, -3)]:
				draw_circle(c + p, 0.95, eye)
		"ether":
			draw_circle(c + Vector2(-1.6, -0.6), 0.9, Color.WHITE)
			draw_circle(c + Vector2(1.6, -0.6), 0.9, Color.WHITE)
		_:
			draw_circle(c + Vector2(-1.6, -0.4), 0.7, Color("#ff3a2a") if race == "demon" else eye)
			draw_circle(c + Vector2(1.6, -0.4), 0.7, Color("#ff3a2a") if race == "demon" else eye)
			draw_line(c + Vector2(-1, 2.4), c + Vector2(1, 2.4), OUT, 0.6)
			if race == "cyborg":
				_rect(Rect2(c.x + 0.4, c.y - 3, 3.6, 4.2), STEEL)
				draw_circle(c + Vector2(1.8, -0.6), 0.9, Color("#ff5a4a"))
	# hair front / hood
	if not helmet and race in ["human", "cyborg", "demon"]:
		match style:
			"short", "long":
				_poly([c + Vector2(-4.2, -1.5), c + Vector2(-3.6, -4.8), c + Vector2(0, -6), c + Vector2(3.6, -4.8),
					c + Vector2(4.2, -1.5), c + Vector2(1.5, -3.4), c + Vector2(-1.8, -3.2)], hair)
			"bob":
				_poly([c + Vector2(-4.6, 2.5), c + Vector2(-4.2, -4.4), c + Vector2(0, -6), c + Vector2(4.2, -4.4),
					c + Vector2(4.6, 2.5), c + Vector2(3.2, -2.6), c + Vector2(-3.2, -2.6)], hair)
			"tied":
				_poly([c + Vector2(-4.2, -1.5), c + Vector2(-3.6, -4.8), c + Vector2(0, -6), c + Vector2(3.6, -4.8),
					c + Vector2(4.2, -1.5), c + Vector2(1.5, -3.4), c + Vector2(-1.8, -3.2)], hair)
				draw_circle(c + Vector2(-4.6, -3.6), 1.6, hair)
			"gray":
				_poly([c + Vector2(-4.3, 0), c + Vector2(-3.8, -4.6), c + Vector2(0, -5.8), c + Vector2(3.8, -4.6),
					c + Vector2(4.3, 0), c + Vector2(3, -3.6), c + Vector2(-3, -3.6)], Color("#b8b4ae"))
	if race == "demon":
		for side in [-1.0, 1.0]:
			var broken: bool = marks.has("broken_horn") and side > 0.0
			var tip := c + Vector2(side * 6.5, -9.5 if not broken else -6.5)
			_poly([c + Vector2(side * 2.2, -4.2), tip, c + Vector2(side * 4, -3.2)], Color("#3a2a2a"))
			if marks.has("horn_ring") and side < 0.0:
				draw_circle(c + Vector2(-4.6, -6.6), 1.2, Color("#c9b27a"))
	# helmet (sortie, armor >= 3)
	if helmet:
		if race == "android":
			_rect(Rect2(c.x - 4.6, c.y - 2.0, 9.2, 3.2), Color("#2a2f3a"))
			draw_line(c + Vector2(-3.8, -0.4), c + Vector2(3.8, -0.4), Color("#4fe0ff"), 1.4)
		elif race == "ether":
			_ring(c, 7.5, 2.2, Color(0.8, 0.9, 1.0, 0.8))
		else:
			var hc := Color("#6f7a8c")
			var dome := _ellipse(c + Vector2(0, -1), 5.4, 5.8)
			_poly(dome, hc)
			_rect(Rect2(c.x - 4.2, c.y - 1.6, 8.4, 3.2), Color("#4fb3d9", 0.85))
			if race == "cyborg":
				_rect(Rect2(c.x - 4.6, c.y - 6.4, 4.6, 9), hc.darkened(0.1))
			if race == "demon":
				for side in [-1.0, 1.0]:
					_poly([c + Vector2(side * 3, -5.4), c + Vector2(side * 7, -10), c + Vector2(side * 4.6, -4.6)], Color("#3a2a2a"))
	# personal marks on top
	if marks.has("goggles") and not helmet:
		_rect(Rect2(c.x - 4, c.y - 4.8, 8, 1.8), Color("#3a3036"))
		draw_circle(c + Vector2(-1.8, -3.9), 1.1, Color("#ffd23f"))
		draw_circle(c + Vector2(1.8, -3.9), 1.1, Color("#ffd23f"))
	if marks.has("scarf"):
		_poly([c + Vector2(-4.4, 5), c + Vector2(4.4, 5), c + Vector2(4, 7.4), c + Vector2(-4, 7.4)], Color("#d0402f"))
		_poly([c + Vector2(2, 7), c + Vector2(4.2, 7), c + Vector2(5.4, 13), c + Vector2(3.2, 13)], Color("#d0402f"))
	if marks.has("weld_mask") and not helmet:
		_rect(Rect2(c.x - 4.2, c.y - 7.6, 8.4, 3), Color("#4a4f58"))
		_rect(Rect2(c.x - 2.4, c.y - 7, 4.8, 1.4), Color("#2a5a3a"))
	if marks.has("star_pin"):
		_emblem(c + Vector2(-2.5, 10.5), 1.3)
	if marks.has("glasses") and not helmet:
		draw_arc(c + Vector2(-1.6, -0.4), 1.2, 0, TAU, 10, OUT, 0.6)
		draw_arc(c + Vector2(1.6, -0.4), 1.2, 0, TAU, 10, OUT, 0.6)
	if race == "ether":
		for k in int(d.get("rings", 1)):
			_ring(c + Vector2(0, 14 + k * 7), 9 + k * 1.5, 2.2, Color(1, 1, 1, 0.45))


func _weapon(h: Vector2, grade: int, sortie: bool, race: String) -> void:
	var big := 1.3 if race == "demon" else 1.0
	match grade:
		1:
			_rect(Rect2(h.x - 1, h.y - 3, 6 * big, 2.6), Color("#5a5f68"))
			_rect(Rect2(h.x - 0.4, h.y - 0.6, 2, 3.4), Color("#4a3a2a"))
		2:
			var a := h + Vector2(-5, 4)
			var e := h + Vector2(9, -9) * big
			draw_line(a, e, OUT, 3.4)
			draw_line(a, e, Color("#5a6470"), 2.0)
			draw_circle(e, 1.0, Color("#7dff9a"))
		3:
			draw_line(h + Vector2(-1, 2), h + Vector2(2, -2), OUT, 3.0)
			draw_line(h + Vector2(2, -2), h + Vector2(9, -11) * big, Color("#ff7a3c", 0.9), 2.4)
			draw_line(h + Vector2(2, -2), h + Vector2(9, -11) * big, Color("#ffe0a0"), 0.8)
		4:
			draw_line(h + Vector2(0, 14), h + Vector2(0, -40) * big, OUT, 2.8)
			draw_line(h + Vector2(0, 14), h + Vector2(0, -40) * big, Color("#c9b27a"), 1.4)
			_poly([h + Vector2(-2.4, -40 * big), h + Vector2(0, -48 * big), h + Vector2(2.4, -40 * big)], Color("#bff0ff"))
			draw_circle(h + Vector2(0, -43 * big), 4.0, Color(0.75, 0.94, 1.0, 0.3))
	draw_circle(h + Vector2(0, 1.6), 0.9, GEAR_GRADE[clampi(grade, 1, 4) - 1])


func _tool(hand: Vector2, belt: Vector2, shoulder: Vector2, grade: int) -> void:
	match grade:
		1:
			draw_line(belt, belt + Vector2(-1, 6), Color("#9aa0a8"), 1.6)
			draw_line(belt + Vector2(-2, 0), belt + Vector2(1, 0), Color("#9aa0a8"), 1.6)
		2:
			_rect(Rect2(hand.x - 3.5, hand.y - 5, 5, 6.5), Color("#3a3e48"))
			_rect(Rect2(hand.x - 2.7, hand.y - 4.2, 3.4, 3.6), Color("#7dff9a", 0.85))
		3:
			_rect(Rect2(hand.x - 1.5, hand.y - 13, 5.5, 7), Color("#3a3e48"))
			_rect(Rect2(hand.x - 0.7, hand.y - 12.2, 3.9, 4.6), Color("#e0b040", 0.85))
		4:
			var d := shoulder + Vector2(0, sin(t * 2.2) * 1.5)
			draw_colored_polygon(_ellipse(d, 4.2, 2.4), OUT)
			draw_colored_polygon(_ellipse(d, 3.4, 1.7), Color("#9aa0a8"))
			draw_line(d + Vector2(-5.5, -2.4), d + Vector2(5.5, -2.4), OUT, 1.0)
			draw_circle(d + Vector2(0, 0.4), 0.9, Color("#7dff9a"))


# Moch: the ship AI avatar (no body): a floating orb with a face screen and memory rings.
func mochi(pos: Vector2, s: float, rings: int) -> void:
	draw_set_transform(pos, 0.0, Vector2.ONE * s)
	draw_colored_polygon(_ellipse(Vector2(0, 0), 10, 2.5), Color(0, 0, 0, 0.3))
	var c := Vector2(0, -38 + sin(t * 2.0) * 2.0)
	draw_circle(c, 18.0, Color(0.5, 0.9, 1.0, 0.12))
	draw_circle(c, 12.5, OUT)
	draw_circle(c, 11.5, Color("#e8eef4"))
	_rect(Rect2(c.x - 8, c.y - 5, 16, 9), Color("#20303c"))
	draw_arc(c + Vector2(-3.5, 0), 1.8, PI, TAU, 8, Color("#7df0ff"), 1.2)
	draw_arc(c + Vector2(3.5, 0), 1.8, PI, TAU, 8, Color("#7df0ff"), 1.2)
	draw_arc(c + Vector2(0, 2.2), 2.0, 0.2, PI - 0.2, 8, Color("#7df0ff"), 1.0)
	for k in rings:
		var r := 16.0 + k * 4.0
		draw_arc(c, r, -0.4 + t * (0.6 + k * 0.2), 2.4 + t * (0.6 + k * 0.2), 24, Color(0.5, 0.9, 1.0, 0.7), 1.2)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ------------------------------------------------------------------ sheets

func _sheet_proportion() -> void:
	_text(Vector2(24, 36), tx["prop_title"], ACCENT)
	_text(Vector2(24, 58), tx["prop_sub"], DIM, 13, true)
	var feet_y := 500.0
	var s := 5.6
	# head unit grid of the 7-head figure
	for k in 8:
		var yy := feet_y - 70 * s + k * 10 * s
		draw_line(Vector2(280, yy), Vector2(620, yy), Color(1, 1, 1, 0.08), 1.0)
		_text(Vector2(626, yy + 5), "%dH" % k, DIM, 12, true)
	# old 5.5-head figure from the game, same height
	var old := CrewArt.look_for({"race": "human", "grade": 2, "role": "mining", "portrait_parts": {"head": 1, "eye": 0, "deco": 0}})
	CrewArt.draw_figure(self, Vector2(160, feet_y), 70 * s / 46.0, old, t)
	_center(160, 530, 220, tx["prop_old"], DIM, 14)
	figure(Vector2(450, feet_y), s, {"race": "human", "job": CrewArt.role_color("mining"), "grade": 2, "hair_style": "short",
		"marks": ["goggles", "backpack"]})
	_center(450, 530, 260, tx["prop_new"], ACCENT, 14)
	var rows: Array = tx["prop_rows"]
	for i in rows.size():
		_text(Vector2(690, 120 + i * 30), rows[i], TEXT if i == 0 else DIM, 14, true)


func _sheet_races() -> void:
	_text(Vector2(24, 36), tx["races_title"], ACCENT)
	_text(Vector2(24, 58), tx["races_sub"], DIM, 13, true)
	var races := ["human", "android", "demon", "xeno", "cyborg", "ether"]
	var jobs := ["mining", "mining", "combat", "explore", "repair", "explore"]
	var marks := [["backpack", "goggles"], ["scarf"], ["horn_ring"], ["beads"], ["weld_mask"], []]
	var styles := ["short", "", "long", "", "short", ""]
	for i in races.size():
		var cx := 82.0 + i * 159.0
		draw_rect(Rect2(cx - 74, 72, 148, 400), PANEL)
		var feet := 432.0
		for k in 9:
			var yy := feet - k * 40.0
			draw_line(Vector2(cx - 70, yy), Vector2(cx + 70, yy), Color(1, 1, 1, 0.05), 1.0)
		figure(Vector2(cx, feet), 4.0, {"race": races[i], "job": CrewArt.role_color(jobs[i]), "grade": 2 + i % 3,
			"hair_style": styles[i], "marks": marks[i], "rings": 2})
		var info: Array = tx["race_info"][races[i]]
		_center(cx, 494, 150, info[0], ACCENT, 18)
		_center(cx, 514, 156, info[1], DIM, 12)
		_center(cx, 530, 156, info[2], DIM, 12)


func _cast_def(id: String) -> Dictionary:
	var r := {
		"nova": {"race": "human", "job": Color("#a0603a"), "grade": 3, "hair_style": "bob", "hair": Color("#2a2a34"), "marks": ["star_pin", "backpack"]},
		"sage": {"race": "cyborg", "job": Color("#6b6355"), "grade": 4, "hair_style": "gray", "marks": ["glasses"], "mech_left": true,
			"gear": {"tool": 1}},
		"raven": {"race": "demon", "job": Color("#5a1f2a"), "grade": 5, "hair_style": "long", "hair": Color("#151018"),
			"marks": ["cape", "broken_horn"], "gear": {"weapon": 3, "armor": 2}},
		"noa": {"race": "human", "job": CrewArt.role_color("mining"), "grade": 1, "hair_style": "short", "hair": Color("#6b4426"),
			"marks": ["goggles", "backpack"], "gear": {"tool": 1}},
		"unit7": {"race": "android", "job": CrewArt.role_color("mining"), "grade": 3, "marks": ["scarf"]},
		"bael": {"race": "demon", "job": CrewArt.role_color("combat"), "grade": 2, "hair_style": "short", "hair": Color("#201418"),
			"marks": ["horn_ring", "greatsword", "scarf"], "gear": {"armor": 1}},
		"curie": {"race": "xeno", "job": CrewArt.role_color("explore"), "grade": 2, "marks": ["beads"], "gear": {"tool": 2}},
		"steel": {"race": "cyborg", "job": CrewArt.role_color("repair"), "grade": 4, "hair_style": "short", "hair": Color("#3a2a20"),
			"marks": ["weld_mask"], "gear": {"tool": 1}},
		"lumen": {"race": "ether", "job": Color("#6a4ab0"), "grade": 5, "rings": 3},
	}
	return r[id]


func _sheet_cast() -> void:
	_text(Vector2(24, 36), tx["cast_title"], ACCENT)
	_text(Vector2(24, 58), tx["cast_sub"], DIM, 13, true)
	var ids := ["nova", "mochi", "sage", "raven", "noa", "unit7", "bael", "curie", "steel", "lumen"]
	for i in ids.size():
		var cx := 60.0 + (i % 5) * 190.0 + (0.0 if i < 5 else 0.0)
		var top := 70.0 + int(i / 5.0) * 236.0
		draw_rect(Rect2(cx - 52, top, 104 + 60, 226), PANEL)
		var fx := cx + 30
		if ids[i] == "mochi":
			mochi(Vector2(fx, top + 186), 2.6, 2)
		else:
			figure(Vector2(fx, top + 186), 2.3, _cast_def(ids[i]))
		var info: Array = tx["cast_info"][ids[i]]
		_center(fx, top + 206, 160, info[0], ACCENT, 16)
		_center(fx, top + 221, 168, info[1], DIM, 11)


func _sheet_gear() -> void:
	_text(Vector2(24, 36), tx["gear_title"], ACCENT)
	_text(Vector2(24, 58), tx["gear_sub"], DIM, 13, true)
	var base := {"race": "human", "job": CrewArt.role_color("combat"), "grade": 2, "hair_style": "short", "hair": Color("#4a3426"),
		"marks": ["scarf"]}
	var labels: Array = tx["gear_tiers"]
	for k in 6:
		var cx := 75.0 + k * 158.0
		draw_rect(Rect2(cx - 70, 70, 140, 228), PANEL)
		var d := base.duplicate()
		var g := mini(k, 4)
		d["gear"] = {"weapon": g, "armor": g, "tool": g}
		d["mode"] = "work" if k == 5 else "sortie"
		figure(Vector2(cx + 4, 268), 2.7, d)
		_center(cx, 288, 150, labels[k], ACCENT if k > 0 else DIM, 13)
	var races := ["android", "demon", "xeno", "cyborg", "ether"]
	var notes: Array = tx["gear_fit"]
	for i in races.size():
		var cx := 98.0 + i * 190.0
		draw_rect(Rect2(cx - 88, 308, 176, 224), PANEL)
		figure(Vector2(cx, 486), 2.3, {"race": races[i], "job": CrewArt.role_color(["mining", "combat", "explore", "repair", "explore"][i]),
			"grade": 3, "hair_style": "short", "rings": 2, "mode": "sortie", "gear": {"weapon": 3, "armor": 3, "tool": 2}})
		_center(cx, 506, 176, notes[i][0], ACCENT, 14)
		_center(cx, 522, 180, notes[i][1], DIM, 11)


# ------------------------------------------------------------------ shapes

func _poly(pts, fill: Color) -> void:
	var p := PackedVector2Array(pts)
	draw_colored_polygon(p, fill)
	draw_polyline(_closed(p), OUT, 1.0)


func _rect(r: Rect2, fill: Color) -> void:
	draw_rect(r, fill)
	draw_rect(r, OUT, false, 0.8)


func _limb(pts: Array, col: Color, w: float) -> void:
	var p := PackedVector2Array(pts)
	draw_polyline(p, OUT, w + 1.6)
	draw_polyline(p, col, w)


func _ring(c: Vector2, rx: float, ry: float, col: Color) -> void:
	draw_polyline(_closed(_ellipse(c, rx, ry)), col, 1.0)


func _ellipse(c: Vector2, rx: float, ry: float, n: int = 20) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in n:
		var a := TAU * k / n
		out.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return out


func _circle(c: Vector2, r: float) -> PackedVector2Array:
	return _ellipse(c, r, r, 14)


func _closed(p: PackedVector2Array) -> PackedVector2Array:
	var out := p.duplicate()
	out.append(p[0])
	return out


# ------------------------------------------------------------------ v3.1 body variety (docs/character_design.md §4-5)

# Body frames on the 7-head base: h = heads tall, size = overall scale, *_k = shoulder / hip / limb scale.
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


func _with(base: Dictionary, extra: Dictionary) -> Dictionary:
	var d := base.duplicate(true)
	for k in extra:
		d[k] = extra[k]
	return d


func _sheet_body_types() -> void:
	_text(Vector2(24, 36), tx["body_title"], ACCENT)
	_text(Vector2(24, 58), tx["body_sub"], DIM, 13, true)
	var jobs := [Color("#d98a3a"), Color("#4f8fe0"), Color("#c0503a"), Color("#6cc36a"), Color("#a0603a"), Color("#a46be0")]
	var frames: Array = tx["body_frames"]
	for i in 6:
		var cx := 92.0 + i * 155.0
		draw_rect(Rect2(cx - 72, 72, 144, 246), PANEL)
		figure(Vector2(cx, 278), 1.75, _with({"race": "human", "job": jobs[i], "hair_style": "short", "hair": Color("#3a2a20")}, FRAMES31[i]))
		_center(cx, 296, 140, frames[i][0], ACCENT, 13)
		_center(cx, 311, 142, frames[i][1], DIM, 10)
	_text(Vector2(24, 344), tx["posture_title"], TEXT, 13, true)
	var post: Array = tx["body_postures"]
	for i in 5:
		var cx := 110.0 + i * 186.0
		draw_rect(Rect2(cx - 88, 352, 176, 182), PANEL)
		figure(Vector2(cx, 496), 1.35, _with({"race": "human", "job": Color("#8a6a4a"), "hair_style": "bob", "hair": Color("#2a2a34")}, POSTURES31[i]))
		_center(cx, 514, 170, post[i][0], ACCENT, 12)
		_center(cx, 528, 172, post[i][1], DIM, 10)


func _sheet_race_range() -> void:
	_text(Vector2(24, 36), tx["range_title"], ACCENT)
	_text(Vector2(24, 58), tx["range_sub"], DIM, 13, true)
	var races := ["human", "android", "demon", "xeno", "cyborg", "ether"]
	var jobs := {"human": Color("#d98a3a"), "android": Color("#4f8fe0"), "demon": Color("#5a1f2a"), "xeno": Color("#3f8a78"),
		"cyborg": Color("#7a6a50"), "ether": Color("#6a4ab0")}
	for i in races.size():
		var r: String = races[i]
		var box := Rect2(14 + (i % 3) * 314, 70 + int(i / 3.0) * 234, 306, 226)
		draw_rect(box, PANEL)
		var info: Array = tx["range_info"][r]
		_text(box.position + Vector2(10, 20), info[0], ACCENT, 13, true)
		for k in 3:
			var cx := box.position.x + 56 + k * 98
			var base := {"race": r, "job": jobs[r], "hair_style": ["short", "bob", "long"][k], "hair": Color("#2a2228"), "rings": 2}
			figure(Vector2(cx, box.position.y + 192), 1.45, _with(base, RANGE31[r][k]))
			_center(cx, box.position.y + 214, 96, info[1][k], DIM, 10)


func _sheet_cast31() -> void:
	_text(Vector2(24, 36), tx["cast31_title"], ACCENT)
	_text(Vector2(24, 58), tx["cast31_sub"], DIM, 13, true)
	for i in CAST_IDS.size():
		var cx := 60.0 + (i % 5) * 190.0
		var top := 70.0 + int(i / 5.0) * 236.0
		draw_rect(Rect2(cx - 52, top, 164, 226), PANEL)
		var fx := cx + 30
		var id: String = CAST_IDS[i]
		if id == "mochi":
			mochi(Vector2(fx, top + 186), 2.6, 2)
		else:
			figure(Vector2(fx, top + 190), 1.92, _with(_cast_def(id), CAST31[id]))
		var info: Array = tx["cast_info"][id]
		_center(fx, top + 206, 160, info[0], ACCENT, 16)
		_center(fx, top + 221, 168, tx["cast31_body"][id], DIM, 11)


func _sheet_body_sil() -> void:
	_text(Vector2(24, 36), tx["sil_title"], ACCENT)
	_text(Vector2(24, 58), tx["sil_sub"], DIM, 13, true)
	for row in 2:
		draw_rect(Rect2(14, 74 + row * 214, 932, 196), Color("#d9ccb2"))
		_text(Vector2(24, 94 + row * 214), tx["sil_old"] if row == 0 else tx["sil_new"], Color("#4a3a2a"), 13, true)
	var notes: Array = tx["sil_notes"]
	for i in notes.size():
		_text(Vector2(24, 504 + i * 18), notes[i], DIM if i else TEXT, 12, true)


func _sil_figures() -> void:
	var ids := ["nova", "sage", "raven", "noa", "unit7", "bael", "curie", "steel", "lumen"]
	for row in 2:
		for i in ids.size():
			var id: String = ids[i]
			var d := _cast_def(id)
			if row == 1:
				d = _with(d, CAST31[id])
			d.erase("gear")
			figure(Vector2(80 + i * 100, 250 + row * 214), 2.0, d)
