# Role: Draws one crew concept sheet (races / grades / variants) with the in-game CrewArt code
# Usage: created by tools/art/crew_sheet.gd; set sheet = "races" | "grades" | "variants" before adding to the tree
# Author: YeonJu / Version : 1.0
extends Control

# Sheet captions are Korean data in tools/art/sheet_text.json (code stays ASCII, docs/CODING_RULES.md).

const TEXT_PATH := "res://tools/art/sheet_text.json"
const BG := Color("#1a1416")
const PANEL := Color("#2a2124")
const TEXT := Color("#f2e3c6")
const DIM := Color("#a8977c")
const ACCENT := Color("#ffd77a")

var sheet := "races"
var t := 0.4
var tx: Dictionary = {}
var font: Font
var font_small: Font


func _ready() -> void:
	font = load("res://assets/fonts/Galmuri11.ttf")
	font_small = load("res://assets/fonts/Galmuri9.ttf")
	tx = JSON.parse_string(FileAccess.get_file_as_string(TEXT_PATH))
	size = Vector2(960, 540)
	queue_redraw()


func _text(pos: Vector2, s: String, color: Color = TEXT, px: int = 24, small: bool = false) -> void:
	draw_string(font_small if small else font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)


func _center_text(cx: float, y: float, w: float, s: String, color: Color = TEXT, px: int = 20) -> void:
	draw_string(font_small, Vector2(cx - w / 2, y), s, HORIZONTAL_ALIGNMENT_CENTER, w, px, color)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BG)
	match sheet:
		"races":
			_races()
		"grades":
			_grades()
		"variants":
			_variants()


func _races() -> void:
	_text(Vector2(24, 40), tx["races_title"], ACCENT)
	_text(Vector2(24, 64), tx["races_sub"], DIM, 20, true)
	var roles := ["mining", "repair", "combat", "explore", "repair", "explore"]
	for i in CrewArt.RACES.size():
		var race: String = CrewArt.RACES[i]
		var info: Array = tx["race_info"][race]
		var cx := 88.0 + i * 156.0
		draw_rect(Rect2(cx - 72, 84, 144, 430), PANEL)
		var look := CrewArt.look_for({"race": race, "grade": 2, "role": roles[i],
			"portrait_parts": {"head": i % 4, "eye": 0, "deco": 0}})
		CrewArt.draw_figure(self, Vector2(cx, 262), 3.4, look, t)
		CrewArt.draw_portrait(self, Rect2(cx - 32, 280, 64, 64), look, t)
		_center_text(cx, 376, 140, info[0], ACCENT, 22)
		_center_text(cx, 402, 140, info[1], TEXT, 16)
		_center_text(cx, 424, 140, info[2], DIM, 16)
		_center_text(cx, 450, 140, tx["clothes"] + tx["roles"][roles[i]], CrewArt.role_color(roles[i]), 16)
		CrewArt.draw_figure(self, Vector2(cx - 22, 506), 1.0, look, t)
		CrewArt.draw_figure(self, Vector2(cx + 18, 506), 0.75, look, t)
	_text(Vector2(24, 532), tx["races_foot"], DIM, 16, true)


func _grades() -> void:
	_text(Vector2(24, 40), tx["grades_title"], ACCENT)
	_text(Vector2(24, 64), tx["grades_sub"], DIM, 20, true)
	var rows := [["human", "mining", {"head": 0, "eye": 1, "deco": 1}], ["demon", "combat", {"head": 1, "eye": 0, "deco": 2}]]
	for g in 5:
		var cx := 110.0 + g * 185.0
		draw_rect(Rect2(cx - 84, 80, 168, 450), PANEL)
		_center_text(cx, 106, 168, "%d %s" % [g + 1, tx["grades"][g]], CrewArt.grade_color(g + 1), 22)
		_center_text(cx, 520, 168, tx["grade_notes"][g], DIM, 16)
	for r in rows.size():
		var y := 290.0 + r * 200.0
		for g in 5:
			var cx := 110.0 + g * 185.0
			var look := CrewArt.look_for({"race": rows[r][0], "grade": g + 1, "role": rows[r][1], "portrait_parts": rows[r][2]})
			CrewArt.draw_figure(self, Vector2(cx - 20, y), 2.6, look, t)
			CrewArt.draw_portrait(self, Rect2(cx + 32, y - 56, 44, 44), look, t)


func _variants() -> void:
	_text(Vector2(24, 34), tx["variants_title"], ACCENT, 22)
	for i in CrewArt.RACES.size():
		var race: String = CrewArt.RACES[i]
		var y := 108.0 + i * 70.0
		_text(Vector2(24, y - 18), tx["race_info"][race][0], TEXT, 18, true)
		for v in 4:
			var look := CrewArt.look_for({"race": race, "grade": 1 + v, "role": CrewArt.ROLES[(i + v) % 6],
				"portrait_parts": {"head": v, "eye": (v + i) % 4, "deco": v}})
			CrewArt.draw_portrait(self, Rect2(130 + v * 70, y - 56, 60, 60), look, t)
			CrewArt.draw_figure(self, Vector2(430 + v * 42, y + 6), 1.25, look, t)
	draw_rect(Rect2(620, 60, 320, 250), PANEL)
	_text(Vector2(636, 88), tx["roles_title"], ACCENT, 20, true)
	for k in CrewArt.ROLES.size():
		var role: String = CrewArt.ROLES[k]
		var cx := 680.0 + (k % 3) * 100.0
		var cy := 172.0 + (k / 3) * 110.0
		var look := CrewArt.look_for({"race": "human", "grade": 1, "role": role, "portrait_parts": {"head": k % 3, "eye": k % 4}})
		CrewArt.draw_figure(self, Vector2(cx, cy), 1.4, look, t)
		_center_text(cx, cy + 22, 90, tx["roles"][role], CrewArt.role_color(role), 16)
	draw_rect(Rect2(620, 324, 320, 200), PANEL)
	_text(Vector2(636, 352), tx["mood_title"], ACCENT, 18, true)
	var kinds := ["rest", "happy", "work", "upset"]
	for k in 4:
		var cx := 668.0 + k * 74.0
		var look := CrewArt.look_for({"race": CrewArt.RACES[k + 1], "grade": 2, "role": CrewArt.ROLES[k],
			"portrait_parts": {"head": k, "eye": 0}})
		CrewArt.draw_figure(self, Vector2(cx, 480), 1.5, look, t)
		CrewArt.draw_mood(self, Vector2(cx + 14, 400), 2.0, kinds[k])
		_center_text(cx, 508, 70, tx["moods"][k], DIM, 16)
