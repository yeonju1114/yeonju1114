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
	scale = Vector2.ONE * (get_viewport_rect().size.x / 960.0)  # sheets are laid out on 960x540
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
		"ship":
			_ship()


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


# ---------------------------------------------------------------- ship building stages

func _ship() -> void:
	_text(Vector2(24, 34), tx["ship_title"], ACCENT, 20)
	var mods := _load_modules()
	var a := ShipLayout.new(6, 3, 1)
	a.set_hull_rect(0, 0, 4, 2)
	a.place_module(mods["module_scrap_yard"], 0, 0)
	_stage(a, Vector2(40, 96), 0.72, tx["ship_a"])
	var b := ShipLayout.new(6, 3, 1)
	b.set_hull_rect(0, 0, 4, 2)
	for cell in [Vector2i(4, 0), Vector2i(4, 1), Vector2i(5, 0), Vector2i(5, 1), Vector2i(0, 2), Vector2i(1, 2),
			Vector2i(2, 2), Vector2i(3, 2), Vector2i(4, 2), Vector2i(5, 2)]:
		b.build_hull(cell.x, cell.y)
	b.place_module(mods["module_scrap_yard"], 0, 0)
	b.place_module(mods["module_crew_quarters"], 2, 0)
	b.place_module(mods["module_mining_bay"], 0, 1)
	b.place_module(mods["module_mining_bay"], 2, 1)
	b.place_module(mods["module_crew_quarters"], 3, 0)
	for k in 2:
		b.build_hull(k, 0)
	_stage(b, Vector2(500, 96), 0.72, tx["ship_b"])
	var cc := ShipLayout.new(12, 5, 6)
	cc.set_hull_rect(0, 0, 11, 4)
	for cell in [Vector2i(0, 4), Vector2i(1, 4), Vector2i(2, 4), Vector2i(11, 1), Vector2i(11, 2)]:
		cc.build_hull(cell.x, cell.y)
	var plan := [["module_trade_hub", 0, 0], ["module_garden", 2, 0], ["module_refinery", 4, 0], ["module_scrap_yard", 6, 0],
		["module_crew_quarters", 8, 0], ["module_crew_quarters", 9, 0], ["module_mining_bay", 4, 1], ["module_mining_bay", 6, 1],
		["module_refinery", 8, 1], ["module_trade_hub", 0, 2], ["module_garden", 2, 2], ["module_scrap_yard", 4, 2],
		["module_refinery", 6, 2], ["module_mining_bay", 8, 2], ["module_crew_quarters", 10, 0], ["module_crew_quarters", 10, 1]]
	for p in plan:
		cc.place_module(mods[p[0]], p[1], p[2])
	for id in cc.instance_ids():
		cc.set_module_level(id, 1 + id % 5)
	_stage(cc, Vector2(150, 300), 0.62, tx["ship_c"])


func _load_modules() -> Dictionary:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://data/module.json"))
	var out := {}
	for m in parsed["modules"]:
		out[str(m["id"])] = m
	return out


func _stage(layout: ShipLayout, pos: Vector2, z: float, caption: String) -> void:
	_text(pos + Vector2(0, -8), caption, DIM, 16, true)
	var origin := pos + Vector2(40, 34)
	draw_set_transform(origin, 0.0, Vector2.ONE * z)
	for row in layout.rows:
		for col in layout.cols:
			if not layout.is_hull(col, row):
				ShipArt.draw_frame_cell(self, Rect2(Vector2(col, row) * 64.0, Vector2(64, 64)), false, t)
	ShipArt.draw_hull(self, Vector2.ZERO, layout, t)
	for row in layout.rows:
		for col in layout.cols:
			if not layout.is_hull(col, row) and layout.can_build_hull(col, row) == ShipLayout.OK:
				ShipArt.draw_frame_cell(self, Rect2(Vector2(col, row) * 64.0, Vector2(64, 64)), true, 0.5)
	var races := CrewArt.RACES
	var k := 0
	for id in layout.instance_ids():
		var m := layout.get_module(id)
		var sz: Dictionary = m["def"]["size"]
		var r := Rect2(Vector2(m["col"], m["row"]) * 64.0, Vector2(sz["w"], sz["h"]) * 64.0)
		draw_set_transform(origin, 0.0, Vector2.ONE * z)
		ShipArt.draw_room(self, r, m["id"], str(m["def"]["category"]), int(m["level"]), t + k)
		if str(m["def"]["category"]) == "production" or k % 2 == 0:
			var look := CrewArt.look_for({"race": races[k % 6], "grade": 1 + k % 5, "role": CrewArt.ROLES[k % 6],
				"portrait_parts": {"head": k % 4, "eye": (k + 1) % 4, "deco": k % 4}})
			CrewArt.draw_figure(self, origin + (r.position + Vector2(r.size.x * 0.4, r.size.y - 10)) * z, z, look, t)
		k += 1
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
