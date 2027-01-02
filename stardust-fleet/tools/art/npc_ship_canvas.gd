# Role: Draws ship design v3.3 sketches of the ships around the player: faction NPC ships, encounters and mission targets
# Usage: created by tools/art/npc_ship_sheet.gd; set sheet = "npc_lineup" | "npc_scenes" | "npc_read" before adding to the tree
# Author: YeonJu / Version : 1.0
extends Control

# Design sketch only (docs/ship_design.md section 10). Uses the game's ShipStyleArt shape languages; captions are
# Korean data in tools/art/npc_ship_text.json (code stays ASCII).
# NPC block: [kind, x, y, w, h, dir, style override] in cells, bow faces right.

const TEXT_PATH := "res://tools/art/npc_ship_text.json"
const BG := Color("#120f14")
const PANEL := Color("#241d22")
const TEXT := Color("#f2e3c6")
const DIM := Color("#a8977c")
const ACCENT := Color("#ffd77a")
const SIL_BG := Color("#d9ccb2")
# running light code: what a ship is doing reads from its light color before its shape (section 10-3)
const LIGHTS := {"trade": Color("#7dff9a"), "neutral": Color("#f2f2f2"), "raid": Color("#ff4a3d"), "law": Color("#4fb3ff"),
	"company": Color("#ffcc33"), "sos": Color("#ff9a3c"), "none": Color(0, 0, 0, 0)}
const NPC := {
	"trader_barge": {"style": "patch", "light": "trade", "banner": Color("#6f7a5a"), "blocks": [
		["container", 0, 0.4, 2.2, 1.4], ["container", 2.3, 0.4, 2.2, 1.4], ["container", 0, 1.9, 2.2, 1.4],
		["container", 2.3, 1.9, 2.2, 1.4], ["container", 4.6, 1.15, 2.2, 1.4], ["cable", 6.8, 1.85, 1.6, 0],
		["engine", 8.2, 1.0, 1.2, 1.7], ["hull", 9.4, 0.8, 3.6, 2.1], ["bow", 13.0, 0.8, 1.6, 2.1], ["tower", 10.3, -0.5, 1.6, 1.3]]},
	"pilgrim": {"style": "coral", "light": "neutral", "banner": Color("#e07a6a"), "blocks": [
		["engine", 0, 1.3, 1.2, 1.6], ["dome", 1.2, 0.5, 3.0, 3.0], ["cable", 4.2, 2.0, 1.2, 0], ["dome", 5.4, 0.0, 3.8, 3.9],
		["cable", 9.2, 2.0, 1.2, 0], ["dome", 10.4, 0.7, 2.6, 2.6], ["bow", 13.0, 1.1, 1.4, 1.8]]},
	"patrol": {"style": "white", "light": "law", "banner": Color("#4fb3ff"), "beacon": true, "blocks": [
		["engine", 0, 1.0, 1.2, 1.3], ["wing", 1.4, -0.3, 4.2, 1.3, "up"], ["wing", 1.4, 2.3, 4.2, 1.3, "down"],
		["hull", 1.2, 1.0, 7.2, 1.3], ["bow", 8.4, 1.0, 3.0, 1.3], ["mast", 5.2, 1.0, 0, -2.0]]},
	"raider": {"style": "ember", "light": "raid", "banner": Color("#5a1f2a"), "blocks": [
		["engine", 0, 0.6, 1.0, 1.0], ["wing", 0.8, -0.5, 3.2, 1.1, "up"], ["wing", 0.8, 1.6, 3.2, 1.1, "down"],
		["hull", 1.0, 0.6, 3.4, 1.0], ["bow", 4.4, 0.6, 2.2, 1.0]]},
	"ashwing": {"style": "ember", "light": "raid", "banner": Color("#c9b27a"), "boss": true, "blocks": [
		["engine", 0, 1.6, 1.8, 3.2], ["wing", 2.0, -1.4, 10.0, 3.2, "up"], ["wing", 2.0, 5.0, 10.0, 3.2, "down"],
		["hull", 1.8, 1.6, 16.0, 3.6], ["bow", 17.8, 1.6, 4.2, 3.6], ["tower", 8.0, -0.4, 4.0, 2.0], ["tower", 9.0, -2.0, 2.0, 1.6],
		["turret", 5.0, 1.6, 0, 0, "up"], ["turret", 13.0, 5.2, 0, 0, "down"], ["mast", 10.0, -2.0, 0, -1.6]]},
	"stray": {"style": "patch", "light": "raid", "banner": Color("#3a3036"), "blocks": [
		["engine", 0, 0.8, 1.2, 1.9, "", "works"], ["wing", 1.6, -0.7, 3.2, 1.3, "up", "ember"], ["hull", 1.2, 0.6, 5.0, 2.3],
		["bow", 6.2, 0.6, 2.2, 2.3, "", "white"], ["tower", 3.0, -0.9, 1.4, 1.5, "", "works"], ["claw", 8.2, 1.0, 1.6, 1.5],
		["turret", 2.6, 2.9, 0, 0, "down"]]},
	"stray_boss": {"style": "patch", "light": "raid", "banner": Color("#3a3036"), "boss": true, "blocks": [
		["engine", 0, 1.2, 1.6, 2.8, "", "works"], ["dome", 2.0, -1.0, 3.0, 2.6, "", "coral"], ["wing", 6.0, -0.9, 4.0, 1.6, "up", "ember"],
		["hull", 1.6, 1.0, 9.0, 3.2], ["container", 2.2, 4.2, 2.4, 1.3, "", "works"], ["bow", 10.6, 1.0, 2.6, 3.2, "", "white"],
		["claw", 13.2, 1.6, 2.2, 2.0, "", "works"], ["turret", 4.5, 1.0, 0, 0, "up"], ["turret", 8.0, 4.2, 0, 0, "down"]]},
	"collector": {"style": "works", "light": "company", "banner": Color("#e0b030"), "blocks": [
		["engine", 0, 0.8, 1.4, 2.4], ["spine", 1.4, 1.8, 8.0, 0.5], ["container", 2.2, 0.2, 2.0, 1.4], ["container", 2.2, 2.4, 2.0, 1.4],
		["tower", 6.0, -0.9, 1.4, 2.7], ["hull", 9.4, 0.6, 3.2, 2.6], ["bow", 12.6, 0.6, 1.4, 2.6], ["claw", 14.0, 1.0, 2.0, 1.8]]},
	"lantern": {"style": "vessel", "light": "neutral", "banner": Color("#b49cf0"), "blocks": [
		["sail", 1.0, -1.4, 4.0, 1.0], ["ring_back", 3.1, 2.0, 3.2, 1.2], ["hull", 1.6, 1.2, 3.0, 1.6], ["bow", 4.6, 1.2, 1.4, 1.6],
		["ring_front", 3.1, 2.0, 3.2, 1.2]]},
	"derelict": {"style": "white", "light": "none", "dead": true, "blocks": [
		["container", 0, 1.3, 1.4, 1.6], ["hull", 1.6, 0.8, 4.0, 2.4], ["hull", 6.3, 1.5, 3.6, 2.2], ["bow", 10.4, 1.1, 2.0, 2.4],
		["tower", 3.0, -0.7, 1.6, 1.4]], "tilt": [-0.08, 0.05, 0.18, -0.28, 0.32]},
	"refugee": {"style": "ember", "light": "sos", "banner": Color("#ff9a3c"), "blocks": [
		["engine", 0, 0.6, 0.8, 1.0], ["hull", 0.8, 0.4, 2.4, 1.4], ["bow", 3.2, 0.4, 1.0, 1.4, "", "patch"], ["mast", 2.0, 0.4, 0, -1.0]]},
}
const LINEUP := ["trader_barge", "pilgrim", "patrol", "collector", "lantern", "raider", "stray", "stray_boss", "ashwing", "derelict",
	"refugee"]

var sheet := "npc_lineup"
var t := 0.8
var tx: Dictionary = {}
var font: Font
var font_small: Font


func _ready() -> void:
	font = load("res://assets/fonts/Galmuri11.ttf")
	font_small = load("res://assets/fonts/Galmuri9.ttf")
	tx = JSON.parse_string(FileAccess.get_file_as_string(TEXT_PATH))
	size = Vector2(960, 540)
	scale = Vector2.ONE * (get_viewport_rect().size.x / 960.0)
	queue_redraw()


func _text(pos: Vector2, s: String, color: Color = TEXT, px: int = 20, small: bool = false) -> void:
	draw_string(font_small if small else font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)


func _center(cx: float, y: float, w: float, s: String, color: Color = TEXT, px: int = 12) -> void:
	draw_string(font_small, Vector2(cx - w / 2, y), s, HORIZONTAL_ALIGNMENT_CENTER, w, px, color)


func _header(key: String) -> void:
	_text(Vector2(24, 36), tx[key + "_title"], ACCENT)
	_text(Vector2(24, 58), tx[key + "_sub"], DIM, 13, true)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BG)
	match sheet:
		"npc_lineup":
			_sheet_lineup()
		"npc_scenes":
			_sheet_scenes()
		"npc_read":
			_sheet_read()


# ------------------------------------------------------------------ drawing

func _bbox(blocks: Array) -> Rect2:
	var r := Rect2()
	var first := true
	for b in blocks:
		var br := Rect2(b[1], b[2], b[3], b[4]).abs()
		if b[0] == "ring_back" or b[0] == "ring_front":
			br = Rect2(b[1] - b[3], b[2] - b[4], b[3] * 2.0, b[4] * 2.0)
		if b[0] == "turret":
			br = Rect2(b[1] - 0.8, b[2] - 1.4, 1.6, 2.8)
		r = br if first else r.merge(br)
		first = false
	return r.grow_individual(1.4, 0.4, 0.4, 0.2)


func _block(org: Vector2, cell: float, b: Array, style: String, sil: bool, tilt: float = 0.0, dead: bool = false) -> void:
	var st: String = b[6] if b.size() > 6 and str(b[6]) != "" else style
	ShipStyleArt.set_style(st, cell, {}, sil)
	if dead and not sil:  # lights out, grime
		ShipStyleArt.hull = ShipStyleArt.hull.darkened(0.5)
		ShipStyleArt.accent = ShipStyleArt.accent.darkened(0.5)
		ShipStyleArt.win = Color("#1e2230")
		ShipStyleArt.glow = Color(0, 0, 0, 0)
	ShipStyleArt.t = t
	ShipStyleArt.seed_i = int(b[1] * 7 + b[2] * 3)
	var r := Rect2(org + Vector2(b[1], b[2]) * cell, Vector2(b[3], b[4]) * cell)
	var c := r.get_center()
	if tilt != 0.0:
		draw_set_transform(c, tilt, Vector2.ONE)
		r.position -= c
	match str(b[0]):
		"hull":
			ShipStyleArt._body(self, r)
		"bow":
			ShipStyleArt._bow(self, r)
		"engine":
			ShipStyleArt._engine(self, r)
		"tower":
			ShipStyleArt._tower(self, r)
		"wing":
			ShipStyleArt._wing(self, r, b.size() > 5 and b[5] == "up")
		"dome":
			ShipStyleArt._dome(self, r)
		"container":
			ShipStyleArt._container(self, r)
		"spine":
			ShipStyleArt._link(self, r)
		"cable":
			ShipStyleArt._cable(self, r)
		"claw":
			ShipStyleArt._claw(self, r)
		"mast":
			ShipStyleArt._mast(self, r)
		"sail":
			ShipStyleArt._sail(self, r)
		"turret":
			if not sil:
				draw_set_transform(r.position, 0.0, Vector2.ONE * cell / 18.0)
				ShipArt.draw_part(self, Vector2.ZERO, "power", b[5] == "up", t)
		"ring_back":
			ShipStyleArt._ring(self, org + Vector2(b[1], b[2]) * cell, b[3] * cell, b[4] * cell, true)
		"ring_front":
			ShipStyleArt._ring(self, org + Vector2(b[1], b[2]) * cell, b[3] * cell, b[4] * cell, false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# One NPC fitted into box. sil = black silhouette (readability test).
func npc_fit(box: Rect2, id: String, sil: bool = false, flip: bool = false) -> Rect2:
	var d: Dictionary = NPC[id]
	var blocks: Array = d["blocks"]
	var bb := _bbox(blocks)
	var cell := minf(box.size.x / bb.size.x, box.size.y / bb.size.y)
	var org := box.position + (box.size - bb.size * cell) * 0.5 - bb.position * cell
	if flip:
		draw_set_transform(Vector2(box.get_center().x * 2.0, 0), 0.0, Vector2(-1, 1))
	var tilts: Array = d.get("tilt", [])
	for k in blocks.size():
		var tl: float = tilts[k] if k < tilts.size() else 0.0
		var b: Array = blocks[k]
		var o := org + (Vector2(tl * 6.0, tl * 4.0) * cell if tl != 0.0 else Vector2.ZERO)
		_block(o, cell, b, str(d["style"]), sil, tl, d.get("dead", false))
		if flip:
			draw_set_transform(Vector2(box.get_center().x * 2.0, 0), 0.0, Vector2(-1, 1))
	var full := Rect2(org + bb.position * cell, bb.size * cell)
	if not sil:
		_marks(full, d, cell)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return full


# Faction pennant, running lights by role, police beacon, dead hull grime, boss crown light.
func _marks(r: Rect2, d: Dictionary, cell: float) -> void:
	if d.get("dead", false):
		for k in 3:
			var p := r.position + Vector2(r.size.x * (0.25 + k * 0.25), r.size.y * 0.5)
			draw_polyline(PackedVector2Array([p, p + Vector2(cell * 0.3, cell * 0.5), p + Vector2(-cell * 0.1, cell * 0.9)]),
				Color("#0d0b10"), 1.5)
		return
	var lc: Color = LIGHTS[d["light"]]
	var blink := 0.6 + 0.4 * sin(t * 6.0)
	for p in [Vector2(r.end.x - cell * 0.6, r.get_center().y), Vector2(r.position.x + cell * 1.6, r.position.y + r.size.y * 0.35),
			Vector2(r.position.x + cell * 1.6, r.end.y - r.size.y * 0.35)]:
		draw_circle(p, cell * 0.42, Color(lc, 0.22))
		draw_circle(p, cell * 0.16, Color(lc, blink if d["light"] == "sos" else 1.0))
	if d.has("banner"):
		var top := Vector2(r.position.x + r.size.x * 0.42, r.position.y + cell * 0.1)
		draw_line(top, top + Vector2(0, -cell * 1.2), Color("#2a2228"), 1.5)
		draw_colored_polygon(PackedVector2Array([top + Vector2(0, -cell * 1.2), top + Vector2(cell * 0.9, -cell * 1.0),
			top + Vector2(0, -cell * 0.75)]), Color(d["banner"]))
	if d.get("beacon", false):
		var bc := Vector2(r.position.x + r.size.x * 0.48, r.position.y + cell * 0.2)
		draw_circle(bc, cell * 0.7, Color(0.3, 0.7, 1.0, 0.25 * blink))
		draw_circle(bc, cell * 0.22, Color("#4fb3ff") if int(t * 4.0) % 2 == 0 else Color("#ff4a3d"))


# ------------------------------------------------------------------ sheets

func _sheet_lineup() -> void:
	_header("lineup")
	for i in LINEUP.size():
		var id: String = LINEUP[i]
		var col := i % 4
		var row := int(i / 4.0)
		var box := Rect2(14 + col * 236, 72 + row * 152, 228, 144)
		draw_rect(box, PANEL)
		var info: Array = tx["npc"][id]
		npc_fit(Rect2(box.position.x + 10, box.position.y + 26, box.size.x - 20, 70), id)
		_text(box.position + Vector2(8, 18), info[0], ACCENT, 13, true)
		var lc: Color = LIGHTS[NPC[id]["light"]]
		if lc.a > 0.0:
			draw_circle(box.position + Vector2(box.size.x - 14, 13), 5, lc)
		_text(box.position + Vector2(8, 112), info[1], TEXT, 10, true)
		draw_multiline_string(font_small, box.position + Vector2(8, 126), info[2], HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 14, 10,
			2, DIM)
	var lg := Rect2(14 + 3 * 236, 72 + 2 * 152, 228, 144)
	draw_rect(lg, PANEL)
	_text(lg.position + Vector2(8, 18), tx["legend_title"], ACCENT, 13, true)
	var keys := ["trade", "neutral", "law", "company", "raid", "sos"]
	for k in keys.size():
		var p := lg.position + Vector2(16, 38 + k * 17)
		draw_circle(p, 5, LIGHTS[keys[k]])
		_text(p + Vector2(12, 4), tx["legend"][keys[k]], TEXT, 10, true)


func _player(box: Rect2, tier: int, style: String) -> void:
	var fit := ShipStyleArt.fit(box, tier)
	ShipStyleArt.draw_ship(self, fit[0], fit[1], tier, style, {}, t)


func _sheet_scenes() -> void:
	_header("scenes")
	var scenes: Array = tx["scenes"]
	for i in 6:
		var box := Rect2(14 + (i % 3) * 314, 72 + int(i / 3.0) * 222, 306, 214)
		draw_rect(box, Color("#0b0a12"))
		for k in 18:
			draw_circle(box.position + Vector2(fmod(k * 53.0, box.size.x), fmod(k * 37.0 + 11.0, box.size.y - 60)), 0.8,
				Color(1, 1, 1, 0.5))
		var stage := Rect2(box.position + Vector2(6, 26), Vector2(box.size.x - 12, 120))
		match i:
			0:  # neutral voyage passes a pilgrim
				_player(Rect2(stage.position + Vector2(0, 40), Vector2(150, 70)), 2, "patch")
				npc_fit(Rect2(stage.position + Vector2(160, 0), Vector2(130, 60)), "pilgrim", false, true)
				npc_fit(Rect2(stage.position + Vector2(210, 72), Vector2(70, 40)), "lantern", false, true)
			1:  # trade voyage: barge alongside, patrol checks
				_player(Rect2(stage.position + Vector2(0, 10), Vector2(140, 66)), 3, "patch")
				npc_fit(Rect2(stage.position + Vector2(150, 6), Vector2(140, 60)), "trader_barge", false, true)
				npc_fit(Rect2(stage.position + Vector2(150, 78), Vector2(110, 40)), "patrol", false, true)
			2:  # raid voyage: pirates come for a trader
				_player(Rect2(stage.position + Vector2(0, 30), Vector2(140, 70)), 4, "patch")
				for k in 3:
					npc_fit(Rect2(stage.position + Vector2(170 + k * 22, 4 + k * 38), Vector2(80, 36)), "raider", false, true)
			3:  # mission salvage: derelict
				_player(Rect2(stage.position + Vector2(0, 40), Vector2(120, 60)), 1, "patch")
				npc_fit(Rect2(stage.position + Vector2(130, 0), Vector2(160, 110)), "derelict", false, true)
			4:  # mission rescue: refugee boat, stray pirate chasing
				npc_fit(Rect2(stage.position + Vector2(10, 10), Vector2(120, 60)), "stray")
				npc_fit(Rect2(stage.position + Vector2(140, 30), Vector2(60, 34)), "refugee")
				_player(Rect2(stage.position + Vector2(200, 50), Vector2(90, 60)), 2, "patch")
			5:  # boss: Ashwing
				_player(Rect2(stage.position + Vector2(0, 54), Vector2(110, 60)), 4, "patch")
				npc_fit(Rect2(stage.position + Vector2(110, 0), Vector2(184, 118)), "ashwing", false, true)
		var info: Array = scenes[i]
		_text(box.position + Vector2(8, 18), info[0], ACCENT, 13, true)
		draw_multiline_string(font_small, box.position + Vector2(8, 164), info[1], HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 16, 10,
			4, TEXT)


func _sheet_read() -> void:
	_header("read")
	draw_rect(Rect2(16, 72, 928, 150), SIL_BG)
	_text(Vector2(24, 90), tx["read_rows"][0], Color("#4a3a2a"), 12, true)
	for i in 5:
		var box := Rect2(24 + i * 184, 100, 176, 104)
		var fit := ShipStyleArt.fit(box, i + 1)
		ShipStyleArt.draw_ship(self, fit[0], fit[1], i + 1, "patch", {}, t, true)
	draw_rect(Rect2(16, 230, 928, 200), SIL_BG)
	_text(Vector2(24, 248), tx["read_rows"][1], Color("#4a3a2a"), 12, true)
	var ids := ["trader_barge", "pilgrim", "patrol", "collector", "lantern", "raider", "stray", "ashwing", "derelict", "refugee"]
	for i in ids.size():
		var box := Rect2(24 + (i % 5) * 184, 256 + int(i / 5.0) * 86, 176, 70)
		npc_fit(box, ids[i], true)
		_text(Vector2(box.position.x, box.end.y + 12), tx["npc"][ids[i]][0], Color("#5a4a3a"), 10, true)
	var notes: Array = tx["read_notes"]
	for i in notes.size():
		_text(Vector2(24, 460 + i * 18), notes[i], DIM if i else TEXT, 12, true)
