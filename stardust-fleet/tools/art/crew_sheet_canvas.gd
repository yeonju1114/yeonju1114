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
		"furniture":
			_furniture()
		"facility":
			_facility()
		"gear":
			_gear()
		"exterior":
			_exterior()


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
	var a := ShipLayout.new(10, 4, 1)
	a.set_hull_rect(0, 0, 5, 2)
	a.place_module(mods["module_scrap_yard"], 0, 0)
	_stage(a, Vector2(30, 92), 0.55, tx["ship_a"])
	var b := ShipLayout.new(14, 5, 1)
	b.set_hull_rect(0, 0, 5, 2)
	b.add_hull_rect(0, 0, 7, 3)
	for cell in [Vector2i(7, 1), Vector2i(8, 1), Vector2i(7, 2), Vector2i(8, 2), Vector2i(0, 3), Vector2i(1, 3)]:
		b.build_hull(cell.x, cell.y)
	for p in [["module_scrap_yard", 0, 0], ["module_crew_quarters", 2, 0], ["module_mining_bay", 0, 1],
			["module_mining_bay", 3, 1], ["module_crew_quarters", 3, 0], ["module_scrap_yard", 4, 0],
			["module_refinery", 5, 1], ["module_crew_quarters", 6, 0], ["module_scrap_yard", 7, 1]]:
		b.place_module(mods[p[0]], p[1], p[2])
	_stage(b, Vector2(470, 92), 0.55, tx["ship_b"])
	var cc := ShipLayout.new(30, 9, 6)
	cc.set_hull_rect(0, 0, 18, 6)
	for r in range(1, 5):
		for c in range(18, 24):
			cc.build_hull(c, r)
	var col := 0
	var row := 0
	var plan := ["module_trade_hub", "module_garden", "module_refinery", "module_scrap_yard", "module_mining_bay"]
	var k := 0
	while row < 6:
		var id: String = plan[k % plan.size()]
		var w: int = int(mods[id]["size"]["w"])
		var h: int = int(mods[id]["size"]["h"])
		if cc.can_place(mods[id], col, row) == ShipLayout.OK:
			cc.place_module(mods[id], col, row)
		col += w
		if col >= 24:
			col = 0
			row += 2 if h == 2 else 1
		k += 1
	for id in cc.instance_ids():
		cc.set_module_level(id, 1 + id % 5)
	_stage(cc, Vector2(40, 290), 0.42, tx["ship_c"])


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


# ------------------------------------------------------------------ v2.3 sheets (design.md 3-7)

func _ko() -> Dictionary:
	var out := {}
	for line in FileAccess.get_file_as_string("res://locale/strings.csv").split("\n"):
		var cols := line.split(",")
		if cols.size() >= 2:
			out[cols[0]] = cols[1]
	return out


func _defs(file: String, key: String) -> Array:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/" + file))[key]


func _furniture() -> void:
	_text(Vector2(24, 34), tx["furniture_title"], ACCENT, 20)
	_text(Vector2(24, 56), tx["furniture_note"], DIM, 14, true)
	var ko := _ko()
	var decos := _defs("decoration.json", "decorations")
	var order := ["furniture", "plant", "light", "art", "banner"]
	decos.sort_custom(func(a, b): return order.find(a["category"]) * 100 + int(a["grade"]) < order.find(b["category"]) * 100 + int(b["grade"]))
	for i in decos.size():
		var d: Dictionary = decos[i]
		var cell := Rect2(Vector2(18 + (i % 7) * 133, 70 + int(i / 7.0) * 92), Vector2(127, 86))
		draw_rect(cell, PANEL)
		var tint := UiKit.style_color(str(d["style"]))
		var hang := ShipArt.hangs(str(d["category"]))
		var feet := cell.position + Vector2(cell.size.x * 0.5, 8 if hang else 62)
		draw_set_transform(feet, 0.0, Vector2.ONE * 1.6)
		ShipArt.draw_deco(self, Vector2.ZERO, str(d["category"]), tint, t + i, str(d.get("shape", "")))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		_center_text(cell.get_center().x, cell.end.y - 6, cell.size.x, "%s %s" % [UiKit.stars(int(d["grade"])).substr(0, int(d["grade"])), ko.get(d["name_key"], d["id"])], UiKit.grade_color(int(d["grade"])), 12)
		if float(d.get("work", 0.0)) > 0.0:
			_center_text(cell.get_center().x, cell.position.y + 14, cell.size.x, "생산 +%d%%" % int(round(float(d["work"]) * 100.0)), Color("#7dff9a"), 12)


func _facility() -> void:
	_text(Vector2(24, 34), tx["facility_title"], ACCENT, 20)
	var mods := _load_modules()
	var ids := ["module_cargo_hold", "module_workshop", "module_med_bay", "module_gun_deck"]
	for i in ids.size():
		var def: Dictionary = mods[ids[i]]
		var w := float(def["size"]["w"]) * 64.0
		var pos := Vector2(40 + (i % 2) * 460, 80 + int(i / 2.0) * 220)
		var z := 2.6 if w < 100.0 else 2.2
		draw_set_transform(pos, 0.0, Vector2.ONE * z)
		ShipArt.draw_room(self, Rect2(Vector2.ZERO, Vector2(w, 64)), ids[i], str(def["category"]), 3, t + i)
		var look := CrewArt.look_for({"race": CrewArt.RACES[i + 1], "grade": 2 + i % 3, "role": ["trade", "repair", "explore", "combat"][i],
			"portrait_parts": {"head": i % 4, "eye": i % 4, "deco": (i + 1) % 4}})
		look["gear"] = {"weapon": 2 if i == 3 else 0, "armor": 2 if i == 3 else 1, "tool": i % 4 + 1 if i != 3 else 0}
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		CrewArt.draw_figure(self, pos + Vector2(w * 0.72, 54) * z, z, look, t)
		var info: Array = tx["facility_info"][ids[i]]
		_text(pos + Vector2(0, 64 * z + 26), info[0], TEXT, 20)
		_text(pos + Vector2(0, 64 * z + 48), info[1], DIM, 15, true)


func _gear() -> void:
	_text(Vector2(24, 34), tx["gear_title"], ACCENT, 20)
	_text(Vector2(24, 56), tx["gear_sub"], DIM, 14, true)
	for k in 5:
		var cx := 100.0 + k * 190.0
		draw_rect(Rect2(cx - 86, 70, 172, 300), PANEL)
		var look := CrewArt.look_for({"race": "human", "grade": 2, "role": "combat", "portrait_parts": {"head": 1, "eye": 0, "deco": 0}})
		if k > 0:
			look["gear"] = {"weapon": k, "armor": k, "tool": k}
		CrewArt.draw_figure(self, Vector2(cx, 320), 5.0, look, t + k)
		_center_text(cx, 352, 172, tx["gear_tiers"][k], UiKit.grade_color(maxi(k, 1)), 18)
		_center_text(cx, 392, 180, tx["gear_sets"][k], DIM, 12)
	for i in CrewArt.RACES.size():
		var cx := 80.0 + i * 160.0
		var look := CrewArt.look_for({"race": CrewArt.RACES[i], "grade": 1 + i % 5, "role": CrewArt.ROLES[i],
			"portrait_parts": {"head": i % 4, "eye": (i + 2) % 4, "deco": i % 4}})
		look["gear"] = {"weapon": 1 + i % 4, "armor": 1 + (i + 1) % 4, "tool": 1 + (i + 2) % 4}
		CrewArt.draw_figure(self, Vector2(cx, 525), 2.4, look, t + i, 1 if i % 2 == 0 else -1, t * 9.0 + i)


func _exterior() -> void:
	_text(Vector2(24, 34), tx["exterior_title"], ACCENT, 20)
	var mods := _load_modules()
	var parts := {}
	for p in _defs("ship_part.json", "parts"):
		parts[p["id"]] = p
	var looks := [
		{"paint": {"hull": 0, "stripe": 0, "pattern": 0, "emblem": 0}, "parts": []},
		{"paint": {"hull": 1, "stripe": 0, "pattern": 1, "emblem": 1}, "parts": ["part_turret_01", "part_solar_01"]},
		{"paint": {"hull": 4, "stripe": 0, "pattern": 3, "emblem": 2}, "parts": ["part_armor_01", "part_engine_01", "part_engine_01", "part_turret_01"]},
		{"paint": {"hull": 3, "stripe": 3, "pattern": 2, "emblem": 3}, "parts": ["part_cargo_01", "part_collector_01", "part_solar_01"]},
	]
	for i in looks.size():
		var lay := ShipLayout.new(9, 3, 1)
		lay.set_hull_rect(0, 0, 9, 3)
		for p in [["module_scrap_yard", 0, 0], ["module_crew_quarters", 2, 0], ["module_mining_bay", 3, 0],
				["module_workshop", 5, 0], ["module_cargo_hold", 0, 1], ["module_med_bay", 2, 1], ["module_garden", 7, 0],
				["module_refinery", 3, 1], ["module_gun_deck", 5, 1], ["module_trade_hub", 0, 2] if false else ["module_scrap_yard", 0, 2],
				["module_mining_bay", 2, 2], ["module_cargo_hold", 4, 2]]:
			lay.place_module(mods[p[0]], p[1], p[2])
		var pl: Array = []
		for id in looks[i]["parts"]:
			pl.append({"mount": parts[id]["mount"], "effect": parts[id]["effect"]})
		var pos := Vector2(70 + (i % 2) * 470, 92 + int(i / 2.0) * 215)
		_text(pos + Vector2(-40, -10), tx["exterior_caps"][i], DIM, 15, true)
		var z := 0.58
		draw_set_transform(pos + Vector2(10, 40), 0.0, Vector2.ONE * z)
		ShipArt.draw_hull(self, Vector2.ZERO, lay, t + i, {"paint": looks[i]["paint"], "parts": pl})
		for id in lay.instance_ids():
			var m := lay.get_module(id)
			var sz: Dictionary = m["def"]["size"]
			ShipArt.draw_room(self, Rect2(Vector2(m["col"], m["row"]) * 64.0, Vector2(sz["w"], sz["h"]) * 64.0), str(m["def"]["id"]),
				str(m["def"]["category"]), 2, t + id)
		ShipArt.draw_parts(self, pos + Vector2(10, 40), z, lay, {"paint": looks[i]["paint"], "parts": pl}, t + i)
	for e in range(1, 6):
		ShipArt.draw_emblem(self, Vector2(640 + e * 52, 500), 13.0, e, Color(OutfitRules.STRIPE_COLORS[e % 6]))
	_text(Vector2(24, 532), tx["exterior_parts"], DIM, 13, true)
