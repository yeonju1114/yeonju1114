# Role: Card design v3.7 mockups: crew and item cards per grade, card summon flow, dot sprites in the ship; design review only
# Usage: used by tools/art/card_mock_sheet.gd (set sheet, add to tree, capture)
# Author: YeonJu / Version : 1.0
extends Control

const FRAMES := [  # [outer, inner, accent] per grade (card_design.md 2)
	[Color("#6b6f78"), Color("#3a3d44"), Color("#a8adb6")],
	[Color("#b8733a"), Color("#5a3320"), Color("#e0a068")],
	[Color("#5f7fa8"), Color("#263650"), Color("#a8c8f0")],
	[Color("#9a5fd8"), Color("#311a50"), Color("#e0b8ff")],
	[Color("#e0b040"), Color("#4a3410"), Color("#fff0b0")],
]
const SKIES := [  # art window gradient [top, bottom] by race
	["human", Color("#e8a060"), Color("#3a2030")], ["android", Color("#7fb8d8"), Color("#1c2638")],
	["demon", Color("#d8503c"), Color("#2a0c14")], ["xeno", Color("#6fd0a0"), Color("#102a28")],
	["cyborg", Color("#c0a070"), Color("#2a2018")], ["ether", Color("#b49cf0"), Color("#1a1038")],
]

var sheet := "card_crew"
var T := {}
var crew := {}
var items := {}
var f9: Font
var f11: Font


func _ready() -> void:
	size = Vector2(1280, 720)
	TranslationServer.set_locale("ko")
	T = JSON.parse_string(FileAccess.get_file_as_string("res://tools/art/card_mock_text.json"))
	for e in JSON.parse_string(FileAccess.get_file_as_string("res://data/crew.json"))["crew"]:
		crew[e["id"]] = e
	for e in JSON.parse_string(FileAccess.get_file_as_string("res://data/item.json"))["items"]:
		items[e["id"]] = e
	f9 = load("res://assets/fonts/Galmuri9.ttf")
	f11 = load("res://assets/fonts/Galmuri11.ttf")
	match sheet:
		"card_crew":
			var ids := ["crew_human_001", "crew_xeno_001", "crew_android_001", "crew_cyborg_001", "crew_ether_001"]
			for i in ids.size():
				_add_card(Rect2(40 + i * 244, 90, 216, 320), "crew", ids[i], 0)
			var g2 := ["crew_demon_002", "crew_demon_006", "crew_demon_008", "crew_demon_010", "crew_demon_001"]
			for i in g2.size():
				_add_card(Rect2(90 + i * 230, 450, 150, 222), "crew", g2[i], 0)
		"card_items":
			var ids := ["item_weapon_01", "item_weapon_02", "item_weapon_03", "item_weapon_04", "item_armor_03", "item_tool_04"]
			for i in ids.size():
				_add_card(Rect2(30 + i * 208, 110, 190, 282), "item", ids[i], 0)
			var mats := ["item_alloy_01", "item_fabric_01", "item_circuit_01", "item_crystal_01"]
			for i in mats.size():
				_add_card(Rect2(150 + i * 250, 440, 150, 222), "item", mats[i], 0)
		"card_summon":
			for i in 10:  # 1: fan of backs
				var a := -0.5 + i * 0.11
				var c := _add_card(Rect2(150 + i * 14, 150, 96, 142), "back", "", 0)
				c.rotation = a * 0.5
				c.position += Vector2(sin(a) * 60, absf(a) * 30)
			var flip := ["crew_demon_002", "crew_xeno_001", "crew_cyborg_001"]
			for i in flip.size():  # 2: flipping
				var c := _add_card(Rect2(470 + i * 112, 170, 96, 142), "crew" if i != 1 else "back", flip[i], 0)
				if i == 1:
					c.scale = Vector2(0.25, 1.0)
					c.position.x += 36
				if i == 2:
					c.set_meta("glow", true)
			var ten := ["crew_human_001", "crew_demon_002", "crew_xeno_001", "crew_demon_011", "crew_android_001", "crew_demon_003",
				"crew_cyborg_001", "crew_demon_007", "crew_demon_008", "crew_demon_005"]
			for i in ten.size():  # 3: revealed 5 x 2
				_add_card(Rect2(830 + (i % 5) * 86, 120 + int(i / 5) * 128, 80, 118), "crew", ten[i], 0)
		"card_dot":
			var ids := ["crew_human_001", "crew_android_001", "crew_demon_001", "crew_xeno_001", "crew_cyborg_001", "crew_ether_001"]
			for i in ids.size():
				_add_card(Rect2(40 + i * 205, 80, 160, 236), "crew", ids[i], 0)
				_add_dot(Vector2(120 + i * 205, 660), ids[i])


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#0e1322"))
	var title_key: String = {"card_crew": "title_crew", "card_items": "title_items", "card_summon": "title_summon", "card_dot": "title_dot"}[sheet]
	draw_string(f11, Vector2(30, 46), T[title_key], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("#f2c75c"))
	if sheet == "card_summon":
		for k in 3:
			var lbl: String = [T["step_backs"], T["step_flip"], T["step_done"]][k]
			draw_string(f9, Vector2([150, 470, 830][k], 110), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#f1e6c8"))
		var y := 430.0
		for line in T["summon_notes"]:
			draw_string(f9, Vector2(40, y), "• " + str(line), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#f1e6c8"))
			y += 34.0
		draw_string(f9, Vector2(40, y + 10), T["placeholder"], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#8d93ab"))
	if sheet == "card_dot":
		draw_string(f9, Vector2(40, 350), T["card_art"], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#f1e6c8"))
		draw_rect(Rect2(20, 380, 1240, 320), Color("#2a2019"))
		draw_rect(Rect2(20, 660, 1240, 40), Color("#3a2c22"))
		draw_string(f9, Vector2(40, 404), T["dot_new"], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#f1e6c8"))
		for i in 6:
			var lk := CrewArt.look_for(crew[["crew_human_001", "crew_android_001", "crew_demon_001", "crew_xeno_001",
				"crew_cyborg_001", "crew_ether_001"][i]])
			lk["ship"] = true
			CrewArt.draw_figure(self, Vector2(60 + i * 205, 660), 1.5, lk, 0.2)
		for i in 6:
			draw_string(f9, Vector2(40 + i * 205, 690), T["now_short"], HORIZONTAL_ALIGNMENT_CENTER, 50, 13, Color("#8d93ab"))
			draw_string(f9, Vector2(100 + i * 205, 690), T["dot_short"], HORIZONTAL_ALIGNMENT_CENTER, 70, 13, Color("#f2c75c"))


func _add_card(r: Rect2, kind: String, id: String, _seed: int) -> Control:
	var c := Card.new()
	c.kind = kind
	c.def = crew.get(id, {}) if kind == "crew" else items.get(id, {})
	c.position = r.position
	c.size = r.size
	c.pivot_offset = r.size * 0.5
	c.f9 = f9
	c.f11 = f11
	c.T = T
	add_child(c)
	return c


# In-ship dot sprite: draw small in a SubViewport, show 3x with nearest filtering.
func _add_dot(feet: Vector2, id: String) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(28, 38)
	vp.transparent_bg = true
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(vp)
	var d := DotFigure.new()
	d.look = CrewArt.look_for(crew[id])
	d.look["ship"] = true
	d.size = Vector2(28, 38)
	vp.add_child(d)
	var tr := TextureRect.new()
	tr.texture = vp.get_texture()
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.size = Vector2(28, 38) * 3.0
	tr.position = feet - Vector2(14 * 3.0 - 20, 38 * 3.0 - 3.0)
	add_child(tr)


class DotFigure extends Control:
	var look: Dictionary = {}

	func _draw() -> void:
		CrewArt.draw_figure(self, Vector2(14, 37), 0.5, look, 0.2)


class Card extends Control:
	var kind := "crew"
	var def: Dictionary = {}
	var f9: Font
	var f11: Font
	var T: Dictionary = {}

	func _ready() -> void:
		if kind == "back":
			return
		var art := ArtWindow.new()
		art.kind = kind
		art.def = def
		art.position = Vector2(size.x * 0.07, size.y * 0.09)
		art.size = Vector2(size.x * 0.86, size.y * 0.62)
		add_child(art)
		var top := FrameTop.new()
		top.card = self
		top.size = size
		add_child(top)

	func grade() -> int:
		return clampi(int(def.get("grade", 1)), 1, 5)

	func _draw() -> void:
		var g := grade()
		var cols: Array = [[Color("#6b6f78"), Color("#3a3d44"), Color("#a8adb6")], [Color("#b8733a"), Color("#5a3320"), Color("#e0a068")],
			[Color("#5f7fa8"), Color("#263650"), Color("#a8c8f0")], [Color("#9a5fd8"), Color("#311a50"), Color("#e0b8ff")],
			[Color("#e0b040"), Color("#4a3410"), Color("#fff0b0")]][g - 1]
		if kind == "back":
			draw_rect(Rect2(Vector2.ZERO, size), Color("#151c31"))
			draw_rect(Rect2(Vector2.ZERO, size), Color("#d4ac55"), false, 3)
			draw_rect(Rect2(Vector2.ZERO, size).grow(-7), Color("#6d5a2c"), false, 1)
			var c := size * 0.5
			for k in 4:
				draw_arc(c, 10 + k * 12, 0, TAU, 32, Color(0.83, 0.67, 0.33, 0.6 - k * 0.12), 2)
			draw_circle(c, 6, Color("#f2c75c"))
			return
		if has_meta("glow") or g >= 4:
			for k in 4:
				draw_rect(Rect2(Vector2.ZERO, size).grow(10 - k * 2.5), Color(cols[2], 0.08 + k * 0.05))
		draw_rect(Rect2(Vector2.ZERO, size), cols[0])
		draw_rect(Rect2(Vector2.ZERO, size).grow(-4), cols[1])
		_fr = cols


	var _fr: Array = []


class FrameTop extends Control:
	var card: Card

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var g := card.grade()
		var cols: Array = card._fr
		if cols.is_empty():
			return
		var s := size
		var art := Rect2(s.x * 0.07, s.y * 0.09, s.x * 0.86, s.y * 0.62)
		draw_rect(art, cols[0], false, 3)
		draw_rect(art.grow(-3), Color(0, 0, 0, 0.35), false, 1)
		# corner ornaments differ by grade
		for p in [Vector2(6, 6), Vector2(s.x - 6, 6), Vector2(6, s.y - 6), Vector2(s.x - 6, s.y - 6)]:
			match g:
				1:
					draw_circle(p, 2.5, cols[2])
				2:
					draw_circle(p, 3.5, cols[2])
					draw_circle(p, 1.5, cols[1])
				3:
					draw_rect(Rect2(p - Vector2(4, 4), Vector2(8, 8)), cols[2])
				4:
					draw_colored_polygon(PackedVector2Array([p + Vector2(0, -6), p + Vector2(4, 0), p + Vector2(0, 6), p + Vector2(-4, 0)]), cols[2])
				5:
					var pts := PackedVector2Array()
					for j in 10:
						var a := -PI / 2 + j * PI / 5
						pts.append(p + Vector2(cos(a), sin(a)) * (7.0 if j % 2 == 0 else 3.0))
					draw_colored_polygon(pts, cols[2])
		# name plate
		var plate := Rect2(s.x * 0.05, s.y * 0.73, s.x * 0.9, s.y * 0.12)
		draw_rect(plate, cols[1].darkened(0.3))
		draw_rect(plate, cols[0], false, 2)
		var fs := int(clampf(s.x * 0.085, 10, 20))
		var name := TranslationServer.translate(str(card.def.get("name_key", "")))
		draw_string(card.f11, Vector2(plate.position.x, plate.get_center().y + fs * 0.4), name, HORIZONTAL_ALIGNMENT_CENTER, plate.size.x, fs,
			Color("#f1e6c8"))
		# stars
		var st := s.x * 0.06
		for k in g:
			var c := Vector2(s.x * 0.5 + (k - (g - 1) * 0.5) * st * 1.3, s.y * 0.9)
			var pts := PackedVector2Array()
			for j in 10:
				var a := -PI / 2 + j * PI / 5
				pts.append(c + Vector2(cos(a), sin(a)) * (st * 0.55 if j % 2 == 0 else st * 0.24))
			draw_colored_polygon(pts, cols[2])
		# bottom line: race / role or effect
		var line := ""
		if card.kind == "crew":
			line = "%s · %s" % [TranslationServer.translate("race." + str(card.def.get("race", ""))),
				TranslationServer.translate("role." + str(card.def.get("role", "")))]
		elif float(card.def.get("power", 0.0)) > 0.0:
			line = "%s +%d%%" % [card.T["power"], int(round(float(card.def["power"]) * 100.0))]
		elif float(card.def.get("work", 0.0)) > 0.0:
			line = "%s +%d%%" % [card.T["work"], int(round(float(card.def["work"]) * 100.0))]
		if s.x > 120:
			draw_string(card.f9, Vector2(0, s.y * 0.97), line, HORIZONTAL_ALIGNMENT_CENTER, s.x, int(clampf(s.x * 0.065, 9, 14)),
				Color("#c9bda0"))
		# grade tag
		var gn: String = card.T["grade_names"][g - 1]
		if s.x > 120:
			draw_string(card.f9, Vector2(s.x * 0.1, s.y * 0.07), gn, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, cols[2])


# "Painted" art window: sky gradient by race, soft light, rim-lit figure or a large item (code-drawn placeholder).
class ArtWindow extends Control:
	var kind := "crew"
	var def: Dictionary = {}

	func _init() -> void:
		clip_contents = true
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var top := Color("#5a6a90")
		var bot := Color("#141a2e")
		var race := str(def.get("race", ""))
		for s in [["human", Color("#e8a060"), Color("#3a2030")], ["android", Color("#7fb8d8"), Color("#1c2638")],
				["demon", Color("#d8503c"), Color("#2a0c14")], ["xeno", Color("#6fd0a0"), Color("#102a28")],
				["cyborg", Color("#c0a070"), Color("#2a2018")], ["ether", Color("#b49cf0"), Color("#1a1038")]]:
			if s[0] == race:
				top = s[1]
				bot = s[2]
		if kind == "item":
			var g := clampi(int(def.get("grade", 1)), 1, 4)
			top = [Color("#8a8f98"), Color("#6cc36a"), Color("#4f8fe0"), Color("#a46be0")][g - 1]
			bot = Color("#10141f")
		var w := size.x
		var h := size.y
		draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(w, 0), Vector2(w, h), Vector2(0, h)]),
			PackedColorArray([top, top.darkened(0.2), bot, bot]))
		var light := Vector2(w * 0.7, h * 0.2)
		for k in 6:
			draw_circle(light, h * (0.5 - k * 0.07), Color(1, 0.95, 0.85, 0.035))
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(str(def.get("id", "")))
		for k in 18:
			draw_circle(Vector2(rng.randf() * w, rng.randf() * h * 0.6), rng.randf_range(0.5, 1.4), Color(1, 1, 1, rng.randf_range(0.2, 0.6)))
		draw_polygon(PackedVector2Array([Vector2(0, h * 0.82), Vector2(w, h * 0.78), Vector2(w, h), Vector2(0, h)]),
			PackedColorArray([Color(0, 0, 0, 0.5), Color(0, 0, 0, 0.5), Color(0, 0, 0, 0.8), Color(0, 0, 0, 0.8)]))
		if kind == "crew":
			var look := CrewArt.look_for(def)
			var sc := h / 62.0
			CrewArt.draw_figure(self, Vector2(w * 0.5 + 1.5, h * 1.12), sc, look, 0.3)
			draw_rect(Rect2(Vector2.ZERO, size), Color(top, 0.12))
			CrewArt.draw_figure(self, Vector2(w * 0.5, h * 1.12), sc, look, 0.3)
		else:
			var kind2 := str(def.get("slot", "material"))
			if kind2 == "":
				kind2 = "material"
			var col: Color = top.lightened(0.2)
			UiFrame.rays(self, Vector2(w * 0.5, h * 0.5), h * 0.6, col, 0.12)
			UiFrame.icon(self, kind2, Vector2(w * 0.5, h * 0.5), w * 0.24, col)
		# vignette
		for k in 4:
			draw_rect(Rect2(Vector2.ZERO, size).grow(-k * 2.0), Color(0, 0, 0, 0.12), false, 2)
