# Role: Draws UI mockups (crew list, summon, summon result, item popup, gear pick) in the brass-and-navy panel style; design review only
# Usage: used by tools/art/ui_mock_sheet.gd (set sheet, add to tree, capture)
# Author: YeonJu / Version : 1.0
extends Control

# art_design.md 9. Original layout and art; only the general mood (dark navy panels, thin gold frames) follows Ju's reference.
const NAVY := Color("#0e1322")
const PANEL := Color("#151c31")
const ROW := Color("#1a2240")
const ROW_SEL := Color("#232f57")
const GOLD := Color("#d4ac55")
const GOLD_DIM := Color("#6d5a2c")
const GOLD_FILL := Color("#d9b45e")
const CREAM := Color("#f1e6c8")
const DIM := Color("#8d93ab")
const INK := Color("#1b1406")
const STATUS := {"work": Color("#5fd08a"), "idle": Color("#f0a040"), "mission": Color("#5aa8ff"), "hurt": Color("#ff5a4a"),
	"rest": Color("#c49cf0")}
const GRADE := [Color("#b9b9b9"), Color("#7fd16a"), Color("#5aa8ff"), Color("#c77dff"), Color("#ffb347")]
const SLOT_STATS := {"weapon": [10, 20, 35, 50], "armor": [5, 10, 20, 30], "tool": [5, 10, 15, 20]}
const TEN := [["crew_human_001", false], ["crew_demon_002", false], ["crew_xeno_001", true], ["crew_demon_011", false],
	["crew_android_001", true], ["crew_demon_003", false], ["crew_cyborg_001", true], ["crew_demon_007", false],
	["crew_demon_008", false], ["crew_demon_005", false]]

var sheet := "ui_crew_list"
var overlay := ""        # second canvas drawn on top (popups over a screen with portraits)
var T := {}
var _ports: Array = []
var _ports_made := false
var crew := {}
var f9: Font
var f11: Font


func _ready() -> void:
	size = Vector2(1280, 720)
	TranslationServer.set_locale("ko")
	T = JSON.parse_string(FileAccess.get_file_as_string("res://tools/art/ui_mock_text.json"))
	for e in JSON.parse_string(FileAccess.get_file_as_string("res://data/crew.json"))["crew"]:
		crew[e["id"]] = e
	f9 = load("res://assets/fonts/Galmuri9.ttf")
	f11 = load("res://assets/fonts/Galmuri11.ttf")


func _draw() -> void:
	if sheet == "overlay_item":
		_dim()
		_item_popup(Rect2(240, 150, 380, 360))
		_collect_popup(Rect2(660, 150, 380, 360))
		return
	draw_rect(Rect2(Vector2.ZERO, size), NAVY)
	_ports.clear()
	match sheet:
		"ui_crew_list":
			_crew_list()
		"ui_summon":
			_summon()
		"ui_summon_result":
			_summon()
			_dim()
			_result_single(Rect2(60, 70, 430, 560))
			_result_ten(Rect2(510, 70, 710, 560))
		"ui_item_popup":
			_crew_list()
			overlay = "overlay_item"
		"ui_gear":
			_gear()
	if not _ports_made:
		_ports_made = true
		_make_ports.call_deferred()


# Portraits are child controls clipped to their box, so the figure under the head never spills out.
func _make_ports() -> void:
	for p in _ports:
		var c := Port.new()
		c.set_meta("p", p)
		var rad: float = p["rad"]
		c.position = p["c"] - Vector2(rad + 6, rad + 6)
		c.size = Vector2(rad + 6, rad + 6) * 2.0
		add_child(c)
	if overlay != "":
		var o: Control = get_script().new()
		o.sheet = overlay
		add_child(o)


class Port extends Control:
	func _ready() -> void:
		clip_contents = true

	func _draw() -> void:
		var p: Dictionary = get_meta("p")
		var rad: float = p["rad"]
		var c := size * 0.5
		var bg: Color = p["bg"]
		draw_rect(Rect2(Vector2.ZERO, size), bg)
		draw_circle(c, rad, Color("#0c1124"))
		CrewArt.draw_portrait(self, Rect2(c - Vector2(rad, rad), Vector2(rad, rad) * 2.0), p["look"], 0.2, false)
		var outer := (rad + 6.0) * 1.45
		var w := outer - rad
		draw_arc(c, rad + w * 0.5, 0, TAU, 64, bg, w + 1.0)
		var g: int = clampi(p["g"], 1, 5)
		draw_arc(c, rad, 0, TAU, 48, [Color("#b9b9b9"), Color("#7fd16a"), Color("#5aa8ff"), Color("#c77dff"), Color("#ffb347")][g - 1], 3)
		draw_arc(c, rad + 3, 0, TAU, 48, Color("#d4ac55") if p["picked"] else Color("#6d5a2c"), 2 if p["picked"] else 1)
		for k in 4:
			var a := PI / 4 + k * PI / 2
			draw_circle(c + Vector2(cos(a), sin(a)) * (rad - 1), 2.0, Color("#d4ac55"))


# ------------------------------------------------------------------ screens

func _crew_list() -> void:
	_top_bar()
	var p := Rect2(12, 42, 780, 612)
	_frame(p, PANEL)
	_mini_crew_icon(Vector2(38, 72))
	_text(Vector2(56, 80), T["crew_title"], 20, CREAM, f11)
	_text(Vector2(122, 80), T["crew_count"], 18, DIM)
	_dropdown(Rect2(28, 94, 150, 26), T["sort"], "sort")
	_dropdown(Rect2(186, 94, 130, 26), T["filter"], "filter")
	_text(Vector2(760, 113), str(T["rows"].size()), 16, DIM, f9, HORIZONTAL_ALIGNMENT_RIGHT, 40, -40)
	var y := 128.0
	for i in T["rows"].size():
		_crew_row(Rect2(24, y, 756, 68), T["rows"][i], i == 0)
		y += 74.0
	_button(Rect2(24, 586, 62, 50), T["more"], false)
	_button(Rect2(94, 586, 330, 50), T["collect_all"], false, T["collect_sub"], "crate")
	_button(Rect2(432, 586, 348, 50), T["recruit"], true, "", "signal")
	# detail card of the selected crew
	var d := Rect2(804, 42, 464, 612)
	_frame(d, PANEL)
	var row: Array = T["rows"][0]
	var look := CrewArt.look_for(crew[row[0]])
	look["gear"] = {"weapon": 2, "armor": 1, "tool": 1}
	var stage := Rect2(820, 100, 432, 260)
	draw_rect(stage, Color("#10162a"))
	for k in 6:
		draw_line(Vector2(stage.position.x, stage.end.y - 40 + k * 8), Vector2(stage.end.x, stage.end.y - 40 + k * 8), Color(1, 1, 1, 0.02 * k), 1)
	draw_rect(Rect2(stage.position.x, stage.end.y - 30, stage.size.x, 30), Color("#1d2440"))
	_rays(Vector2(1036, 250), 120, GRADE[0], 0.08)
	CrewArt.draw_figure(self, Vector2(1036, stage.end.y - 22), 4.0, look, 0.4)
	_text(Vector2(824, 82), TranslationServer.translate(crew[row[0]]["name_key"]), 22, CREAM, f11)
	_stars(Vector2(900, 66), int(crew[row[0]]["grade"]), 14)
	_badge(Vector2(1252, 60), row[1])
	var stats := [[T["stat_power"], 0.42, "120"], [T["stat_work"], 0.68, "+18%"], [T["stat_mood"], 0.8, "80"]]
	for k in stats.size():
		var sy := 384.0 + k * 34.0
		_text(Vector2(824, sy + 14), stats[k][0], 16, DIM)
		_bar(Rect2(930, sy + 2, 230, 12), stats[k][1], STATUS["work"] if k == 1 else GOLD)
		_text(Vector2(1248, sy + 14), stats[k][2], 16, CREAM, f9, HORIZONTAL_ALIGNMENT_RIGHT, 80, -80)
	var slots := ["weapon", "armor", "tool"]
	for k in 3:
		_slot(Rect2(824 + k * 146, 492, 136, 62), slots[k], int(look["gear"][slots[k]]), true)
	_button(Rect2(820, 586, 210, 50), T["detail_story"], false, "", "book")
	_button(Rect2(1040, 586, 212, 50), T["detail_gear"], true, "", "weapon")
	_tab_bar(0)


func _summon() -> void:
	_top_bar()
	var b := Rect2(12, 42, 820, 612)
	_frame(b, Color("#0b1020"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for k in 140:
		var p := b.position + Vector2(rng.randf() * b.size.x, rng.randf() * b.size.y)
		draw_circle(p, rng.randf_range(0.6, 1.6), Color(1, 1, 1, rng.randf_range(0.15, 0.7)))
	# signal tower on the left, waves toward the crew
	var base := Vector2(110, 600)
	draw_colored_polygon(PackedVector2Array([base + Vector2(-34, 0), base + Vector2(34, 0), base + Vector2(6, -230), base + Vector2(-6, -230)]),
		Color("#2a3150"))
	for k in 6:
		var yy := base.y - 30 - k * 34
		var w := 30.0 - k * 4.5
		draw_line(Vector2(base.x - w, yy), Vector2(base.x + w, yy - 20), Color("#3d4670"), 2)
	draw_circle(base + Vector2(0, -238), 9, Color("#ff7a3d"))
	draw_circle(base + Vector2(0, -238), 20, Color(1.0, 0.5, 0.2, 0.18))
	for k in 5:
		draw_arc(base + Vector2(0, -238), 40 + k * 46, -0.7, 0.7, 24, Color(0.5, 0.85, 1.0, 0.32 - k * 0.05), 2)
	_rays(Vector2(470, 380), 230, GRADE[4], 0.12)
	draw_circle(Vector2(470, 400), 150, Color(1.0, 0.75, 0.4, 0.06))
	var side := [["crew_demon_001", Vector2(300, 560), 3.2], ["crew_xeno_001", Vector2(650, 560), 3.2]]
	for s in side:
		var lk := CrewArt.look_for(crew[s[0]])
		CrewArt.draw_figure(self, s[1], s[2], lk, 0.2, 1 if s[1].x < 470 else -1)
	CrewArt.draw_figure(self, Vector2(470, 590), 5.0, CrewArt.look_for(crew["crew_ether_001"]), 0.6)
	draw_rect(Rect2(b.position.x + 2, b.position.y + 2, b.size.x - 4, 92), Color(0.03, 0.04, 0.09, 0.78))
	_text(Vector2(34, 86), T["summon_title"], 28, GOLD, f11)
	_text(Vector2(36, 118), T["summon_banner"], 16, CREAM)
	_frame(Rect2(560, 560, 250, 70), Color(0.05, 0.07, 0.14, 0.9))
	_stars(Vector2(578, 576), 5, 14)
	_text(Vector2(578, 618), TranslationServer.translate(crew["crew_ether_001"]["name_key"]) + "  ·  " +
		TranslationServer.translate("race.ether"), 18, CREAM, f11)
	# right: rates, pity, pull buttons
	var r := Rect2(844, 42, 424, 612)
	_frame(r, PANEL)
	_chip(Rect2(860, 58, 190, 34), T["summon_tab_normal"], false)
	_chip(Rect2(1060, 58, 192, 34), T["summon_tab_high"], true)
	_text(Vector2(862, 124), T["rates_title"], 16, GOLD)
	var rates: Array = T["rates_high"]
	for g in 5:
		var ry := 138.0 + g * 34.0
		draw_rect(Rect2(860, ry, 392, 28), ROW)
		_stars(Vector2(870, ry + 7), g + 1, 12)
		var v: float = rates[g]
		_bar(Rect2(980, ry + 9, 180, 10), sqrt(v / 100.0), GRADE[g])
		_text(Vector2(1244, ry + 20), "—" if v <= 0.0 else "%.1f%%" % v, 16, CREAM if v > 0.0 else DIM, f9,
			HORIZONTAL_ALIGNMENT_RIGHT, 80, -80)
	_text(Vector2(862, 334), T["pity_title"], 16, GOLD)
	var pity := [[T["pity_hero"], T["pity_hero_n"], GRADE[3]], [T["pity_legend"], T["pity_legend_n"], GRADE[4]]]
	for k in 2:
		var py := 348.0 + k * 52.0
		draw_rect(Rect2(860, py, 392, 44), ROW)
		_text(Vector2(872, py + 18), pity[k][0], 15, pity[k][2])
		var n: Array = pity[k][1]
		_text(Vector2(1244, py + 18), "%d / %d" % [n[0], n[1]], 15, CREAM, f9, HORIZONTAL_ALIGNMENT_RIGHT, 80, -80)
		_bar(Rect2(872, py + 28, 368, 8), float(n[0]) / float(n[1]), pity[k][2])
	_coin(Vector2(872, 470))
	_text(Vector2(886, 476), T["coins"], 15, CREAM)
	_wrap(Rect2(862, 494, 390, 60), T["no_pay"], 13, DIM)
	_button(Rect2(860, 566, 190, 70), T["pull1"], false, T["cost1"])
	_button(Rect2(1060, 566, 192, 70), T["pull10"], true, T["cost10"])
	_tab_bar(2)


func _result_single(r: Rect2) -> void:
	_popup(r, T["result_title"], "spark")
	var id := "crew_cyborg_001"
	var g := int(crew[id]["grade"])
	var stage := Rect2(r.position + Vector2(20, 64), Vector2(r.size.x - 40, 300))
	draw_rect(stage, Color("#0c1124"))
	_rays(stage.get_center() + Vector2(0, -10), 170, GRADE[g - 1], 0.16)
	CrewArt.draw_figure(self, Vector2(stage.get_center().x, stage.end.y - 18), 4.6, CrewArt.look_for(crew[id]), 0.5)
	draw_rect(stage, GRADE[g - 1], false, 2)
	_tag(stage.position + Vector2(12, 12), T["result_new"])
	_stars(Vector2(r.get_center().x - 46, stage.end.y + 16), g, 16)
	_text(Vector2(r.position.x, stage.end.y + 64), TranslationServer.translate(crew[id]["name_key"]), 26, CREAM, f11,
		HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	_text(Vector2(r.position.x, stage.end.y + 90), TranslationServer.translate("race." + crew[id]["race"]) + " · " +
		TranslationServer.translate("role." + crew[id]["role"]), 16, DIM, f9, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	_button(Rect2(r.position.x + 20, r.end.y - 70, 150, 50), T["result_story"], false)
	_gold_bar(Rect2(r.position.x + 180, r.end.y - 70, r.size.x - 200, 50), T["result_ok"])


func _result_ten(r: Rect2) -> void:
	_popup(r, T["ten_title"], "signal")
	for i in TEN.size():
		var id: String = TEN[i][0]
		var g := int(crew[id]["grade"])
		var c := Rect2(r.position + Vector2(22 + (i % 5) * 134, 66 + int(i / 5) * 192), Vector2(124, 182))
		draw_rect(c, ROW)
		if g >= 4:
			_rays(c.position + Vector2(62, 56), 80, GRADE[g - 1], 0.18)
		_porthole(c.position + Vector2(62, 56), 44, CrewArt.look_for(crew[id]), g, ROW)
		_stars(Vector2(c.get_center().x - 7 * g, c.position.y + 110), g, 11)
		_text(Vector2(c.position.x, c.position.y + 144), TranslationServer.translate(crew[id]["name_key"]), 15, CREAM, f9,
			HORIZONTAL_ALIGNMENT_CENTER, c.size.x)
		if TEN[i][1]:
			_tag(Vector2(c.get_center().x - 21, c.position.y + 154), T["result_new"])
		else:
			_text(Vector2(c.position.x, c.position.y + 168), T["piece"], 13, DIM, f9, HORIZONTAL_ALIGNMENT_CENTER, c.size.x)
		draw_rect(c, GRADE[g - 1].darkened(0.2), false, 2)
	_text(Vector2(r.position.x + 24, r.end.y - 92), T["ten_note"], 15, DIM)
	_gold_bar(Rect2(r.position.x + 20, r.end.y - 70, r.size.x - 40, 50), T["ten_ok"])


func _item_popup(r: Rect2) -> void:
	_popup(r, T["item_title"], "crate")
	_text(r.position + Vector2(22, 76), T["item_from"], 14, DIM)
	var box := Rect2(r.get_center().x - 70, r.position.y + 92, 140, 140)
	_frame(box, Color("#0c1124"))
	_icon("alloy", box.get_center() + Vector2(0, -30), 26, 1)
	_text(Vector2(box.position.x, box.position.y + 102), T["item_count"], 22, CREAM, f11, HORIZONTAL_ALIGNMENT_CENTER, box.size.x)
	_text(Vector2(box.position.x, box.position.y + 126), T["item_name"], 15, DIM, f9, HORIZONTAL_ALIGNMENT_CENTER, box.size.x)
	draw_line(Vector2(r.position.x + 20, r.end.y - 92), Vector2(r.end.x - 20, r.end.y - 92), GOLD_DIM, 1)
	_text(Vector2(r.position.x, r.end.y - 76), T["item_note"], 14, DIM, f9, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	_gold_bar(Rect2(r.position.x + 20, r.end.y - 62, r.size.x - 40, 44), T["item_ok"])


func _collect_popup(r: Rect2) -> void:
	_popup(r, T["collect_title"], "crate")
	var lines: Array = T["collect_lines"]
	for k in lines.size():
		var y := r.position.y + 72 + k * 50
		draw_rect(Rect2(r.position.x + 20, y, r.size.x - 40, 42), ROW)
		_icon(lines[k][0], Vector2(r.position.x + 46, y + 21), 13, 1 if k < 2 else 2)
		_text(Vector2(r.position.x + 72, y + 27), lines[k][1], 17, CREAM)
		_text(Vector2(r.end.x - 34, y + 27), lines[k][2], 17, STATUS["work"], f9, HORIZONTAL_ALIGNMENT_RIGHT, 100, -100)
	_gold_bar(Rect2(r.position.x + 20, r.end.y - 62, r.size.x - 40, 44), T["item_ok"])


func _gear() -> void:
	_top_bar()
	var l := Rect2(12, 42, 500, 612)
	_frame(l, PANEL)
	var ids := ["crew_human_001", "crew_android_001", "crew_demon_001", "crew_xeno_001", "crew_cyborg_001", "crew_ether_001"]
	for k in ids.size():
		_porthole(Vector2(52 + k * 78, 86), 28, CrewArt.look_for(crew[ids[k]]), int(crew[ids[k]]["grade"]), PANEL, k == 0)
	var look := CrewArt.look_for(crew[ids[0]])
	look["gear"] = {"weapon": 3, "armor": 1, "tool": 1}
	var stage := Rect2(150, 132, 346, 400)
	draw_rect(stage, Color("#0c1124"))
	draw_rect(Rect2(stage.position.x, stage.end.y - 40, stage.size.x, 40), Color("#1a2140"))
	_rays(stage.get_center(), 170, GRADE[2], 0.1)
	CrewArt.draw_figure(self, Vector2(stage.get_center().x, stage.end.y - 26), 6.0, look, 0.3)
	_text(Vector2(stage.position.x + 12, stage.position.y + 26), TranslationServer.translate(crew[ids[0]]["name_key"]) + "  Lv.9", 18, CREAM, f11)
	var slots := ["weapon", "armor", "tool"]
	for k in 3:
		_slot(Rect2(26, 132 + k * 136, 112, 124), slots[k], int(look["gear"][slots[k]]), false, k == 0)
	draw_rect(Rect2(26, 548, 470, 44), ROW)
	_text(Vector2(40, 576), T["gear_before_after"], 18, CREAM, f11)
	_text(Vector2(484, 576), "+22", 18, STATUS["work"], f11, HORIZONTAL_ALIGNMENT_RIGHT, 80, -80)
	_button(Rect2(26, 600, 470, 40), T["gear_best"], false)
	# right: item list
	var r := Rect2(524, 42, 744, 612)
	_frame(r, PANEL)
	var filters: Array = T["gear_filters"]
	for k in filters.size():
		_chip(Rect2(540 + k * 120, 58, 112, 32), filters[k], k == 1)
	var equipped := {"weapon": 2, "armor": 1, "tool": 1}
	var owned := [1, 1, 2, 0]
	var y := 104.0
	for g in [1, 2, 3, 4]:
		var row := Rect2(540, y, 712, 82)
		var sel: bool = g == 3
		draw_rect(row, ROW_SEL if sel else ROW)
		draw_rect(row, GOLD if sel else GOLD_DIM.darkened(0.3), false, 2 if sel else 1)
		var ib := Rect2(row.position + Vector2(10, 10), Vector2(62, 62))
		draw_rect(ib, Color("#0c1124"))
		draw_rect(ib, GRADE[g - 1], false, 2)
		_icon("weapon", ib.get_center(), 20, g)
		_text(Vector2(row.position.x + 86, row.position.y + 30), TranslationServer.translate("item.weapon.0%d" % g), 18, CREAM, f11)
		_stars(Vector2(row.position.x + 86, row.position.y + 42), g, 11)
		var v: int = SLOT_STATS["weapon"][g - 1]
		var cur: int = SLOT_STATS["weapon"][equipped["weapon"] - 1]
		_text(Vector2(row.position.x + 300, row.position.y + 30), "%s +%d%%" % [T["stat_weapon"], v], 16, CREAM)
		var diff: int = v - cur
		var dc: Color = STATUS["work"] if diff > 0 else (STATUS["hurt"] if diff < 0 else DIM)
		var dt: String = ("▲ +%d%%" % diff) if diff > 0 else (("▼ %d%%" % diff) if diff < 0 else "=")
		_text(Vector2(row.position.x + 300, row.position.y + 58), dt, 16, dc)
		_text(Vector2(row.position.x + 470, row.position.y + 46), "%s %d" % [T["owned"], owned[g - 1]], 15, DIM)
		var br := Rect2(row.end.x - 136, row.position.y + 18, 122, 46)
		if g == equipped["weapon"]:
			_badge(Vector2(row.end.x - 16, row.position.y + 28), "equipped")
		elif owned[g - 1] == 0:
			_button(br, T["craft"], false)
		else:
			_button(br, T["equip"], sel)
		y += 90.0
	_text(Vector2(548, 494), T["slot_names"]["armor"] + " · " + T["slot_names"]["tool"] + "  ▸", 15, DIM)
	_gold_bar(Rect2(540, 586, 712, 50), T["gear_apply"])
	_tab_bar(5)


# ------------------------------------------------------------------ parts

func _top_bar() -> void:
	draw_rect(Rect2(0, 0, 1280, 32), Color("#0a0e1a"))
	draw_line(Vector2(0, 32), Vector2(1280, 32), GOLD_DIM, 1)
	_text(Vector2(12, 22), T["top"], 16, CREAM)


func _tab_bar(selected: int) -> void:
	var bar := Rect2(0, 662, 1280, 58)
	draw_rect(bar, Color("#0a0e1a"))
	draw_line(bar.position, Vector2(bar.end.x, bar.position.y), GOLD, 2)
	var tabs: Array = T["tabs"]
	var w := bar.size.x / tabs.size()
	var icons := ["crew", "map", "signal", "ship", "wrench", "crate", "paint", "warp"]
	for i in tabs.size():
		var c := Rect2(bar.position.x + i * w, bar.position.y + 2, w, bar.size.y - 2)
		if i == selected:
			draw_rect(c, Color("#1d2648"))
			draw_rect(Rect2(c.position.x + 10, c.position.y, c.size.x - 20, 3), GOLD)
		_icon(icons[i], c.get_center() + Vector2(0, -8), 11, 1, Color(GOLD if i == selected else DIM))
		_text(Vector2(c.position.x, c.end.y - 6), tabs[i], 13, CREAM if i == selected else DIM, f9, HORIZONTAL_ALIGNMENT_CENTER, c.size.x)
		var bd: Dictionary = T["tab_badge"]
		if bd.has(str(i)):
			var txt: String = bd[str(i)]
			var bw := 18.0 + 7.0 * maxf(0, txt.length() - 1)
			var bp := c.get_center() + Vector2(14, -26)
			draw_rect(Rect2(bp, Vector2(bw, 16)), Color("#e0403a"))
			_text(Vector2(bp.x, bp.y + 12), txt, 11, Color.WHITE, f9, HORIZONTAL_ALIGNMENT_CENTER, bw)


func _crew_row(r: Rect2, row: Array, selected: bool) -> void:
	draw_rect(r, ROW_SEL if selected else ROW)
	draw_rect(r, GOLD if selected else GOLD_DIM.darkened(0.3), false, 2 if selected else 1)
	var d: Dictionary = crew[row[0]]
	var g := int(d["grade"])
	_porthole(r.position + Vector2(38, 34), 27, CrewArt.look_for(d), g, ROW_SEL if selected else ROW)
	_text(r.position + Vector2(78, 24), TranslationServer.translate(d["name_key"]), 18, CREAM, f11)
	_text(r.position + Vector2(78, 44), TranslationServer.translate("role." + d["role"]), 14, CrewArt.role_color(d["role"]))
	_stars(r.position + Vector2(78, 50), g, 10)
	_text(r.position + Vector2(84 + 12 * g, 61), "Lv.%d" % int(row[3]), 13, DIM)
	_badge(Vector2(r.end.x - 14, r.position.y + 10), row[1])
	_text(Vector2(r.end.x - 14, r.position.y + 54), row[2], 14, Color("#e8cf8e"), f9, HORIZONTAL_ALIGNMENT_RIGHT, 340, -340)
	if row[1] == "work":
		var parts: PackedStringArray = str(row[2]).split(" ")
		var nums := [float(parts[parts.size() - 3]), float(parts[parts.size() - 1])]
		_bar(Rect2(r.end.x - 214, r.position.y + 60, 200, 4), nums[0] / maxf(nums[1], 1.0), STATUS["work"])


func _frame(r: Rect2, fill: Color) -> void:
	draw_rect(r, fill)
	draw_rect(r, GOLD, false, 2)
	draw_rect(r.grow(-4), GOLD_DIM, false, 1)
	for p in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
		var q: Vector2 = p + (r.get_center() - p).sign() * 7.0
		draw_circle(q, 2.2, GOLD)
		draw_circle(q, 1.0, GOLD_DIM)


func _popup(r: Rect2, title: String, icon: String) -> void:
	draw_rect(r.grow(6), Color(0, 0, 0, 0.35))
	_frame(r, PANEL)
	_icon(icon, r.position + Vector2(32, 32), 12, 1, GOLD)
	_text(r.position + Vector2(56, 40), title, 22, GOLD, f11)
	var x := r.position + Vector2(r.size.x - 34, 32)
	draw_line(x + Vector2(-8, -8), x + Vector2(8, 8), CREAM, 2)
	draw_line(x + Vector2(-8, 8), x + Vector2(8, -8), CREAM, 2)
	draw_line(r.position + Vector2(18, 54), Vector2(r.end.x - 18, r.position.y + 54), GOLD_DIM, 1)


func _dim() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.02, 0.05, 0.72))


func _button(r: Rect2, label: String, primary: bool, sub: String = "", icon: String = "") -> void:
	if primary:
		draw_rect(r, GOLD_FILL)
		draw_rect(Rect2(r.position + Vector2(2, 2), Vector2(r.size.x - 4, 3)), Color(1, 1, 1, 0.35))
		draw_rect(Rect2(r.position + Vector2(0, r.size.y - 4), Vector2(r.size.x, 4)), Color("#9c7a2c"))
	else:
		draw_rect(r, Color("#1e2645"))
		draw_rect(r, GOLD, false, 2)
	var tc := INK if primary else CREAM
	var cx := r.position.x
	var w := r.size.x
	if icon != "":
		_icon(icon, Vector2(r.position.x + 30, r.get_center().y), 11, 1, Color(INK if primary else GOLD))
		cx += 30
		w -= 30
	if sub == "":
		_text(Vector2(cx, r.get_center().y + 7), label, 19, tc, f11, HORIZONTAL_ALIGNMENT_CENTER, w)
	else:
		_text(Vector2(cx, r.get_center().y - 2), label, 18, tc, f11, HORIZONTAL_ALIGNMENT_CENTER, w)
		_text(Vector2(cx, r.get_center().y + 18), sub, 13, INK.lightened(0.25) if primary else DIM, f9, HORIZONTAL_ALIGNMENT_CENTER, w)


func _gold_bar(r: Rect2, label: String) -> void:
	_button(r, label, true)


func _chip(r: Rect2, label: String, on: bool) -> void:
	draw_rect(r, GOLD_FILL if on else Color("#1e2645"))
	draw_rect(r, GOLD if on else GOLD_DIM, false, 1)
	_text(Vector2(r.position.x, r.get_center().y + 6), label, 16, INK if on else DIM, f9, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)


func _dropdown(r: Rect2, label: String, icon: String) -> void:
	draw_rect(r, Color("#1e2645"))
	draw_rect(r, GOLD_DIM, false, 1)
	var p := r.position + Vector2(14, r.size.y * 0.5)
	if icon == "sort":
		draw_line(p + Vector2(-4, -6), p + Vector2(-4, 6), CREAM, 1.5)
		draw_line(p + Vector2(3, -6), p + Vector2(3, 6), CREAM, 1.5)
		draw_colored_polygon(PackedVector2Array([p + Vector2(-8, -3), p + Vector2(0, -3), p + Vector2(-4, -8)]), CREAM)
		draw_colored_polygon(PackedVector2Array([p + Vector2(-1, 3), p + Vector2(7, 3), p + Vector2(3, 8)]), CREAM)
	else:
		draw_colored_polygon(PackedVector2Array([p + Vector2(-7, -6), p + Vector2(7, -6), p + Vector2(1, 1), p + Vector2(1, 7),
			p + Vector2(-1, 7), p + Vector2(-1, 1)]), CREAM)
	_text(r.position + Vector2(28, r.size.y * 0.5 + 6), label, 15, CREAM)
	var a := Vector2(r.end.x - 16, r.get_center().y)
	draw_colored_polygon(PackedVector2Array([a + Vector2(-5, -2), a + Vector2(5, -2), a + Vector2(0, 4)]), DIM)


# Signal-lamp badge: a lit dot plus the status word, right-aligned at top_right.
func _badge(top_right: Vector2, kind: String) -> void:
	var col: Color = STATUS.get(kind, GOLD)
	var txt: String = T["equipped"] if kind == "equipped" else T["status"][kind]
	var w := 34.0 + txt.length() * 13.0
	var r := Rect2(top_right - Vector2(w, 0), Vector2(w, 24))
	draw_rect(r, col.darkened(0.72))
	draw_rect(r, col.darkened(0.2), false, 1)
	draw_circle(r.position + Vector2(13, 12), 6, Color(col, 0.25))
	draw_circle(r.position + Vector2(13, 12), 3.4, col)
	_text(r.position + Vector2(24, 18), txt, 14, col.lightened(0.2))


func _tag(p: Vector2, txt: String) -> void:
	var r := Rect2(p, Vector2(42, 18))
	draw_rect(r, Color("#e0403a"))
	_text(Vector2(p.x, p.y + 14), txt, 12, Color.WHITE, f9, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)


func _bar(r: Rect2, v: float, col: Color) -> void:
	draw_rect(r, Color("#0b0f1d"))
	draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(v, 0.0, 1.0), r.size.y)), col)
	draw_rect(r, Color(1, 1, 1, 0.08), false, 1)


func _stars(p: Vector2, g: int, s: float) -> void:
	for k in g:
		var c := p + Vector2(s * 0.6 + k * s * 1.15, s * 0.55)
		var pts := PackedVector2Array()
		for j in 10:
			var a := -PI / 2 + j * PI / 5
			pts.append(c + Vector2(cos(a), sin(a)) * (s * 0.55 if j % 2 == 0 else s * 0.24))
		draw_colored_polygon(pts, GRADE[clampi(g, 1, 5) - 1])


# Round porthole portrait: grade ring, four bolts. Corners outside the circle are painted with bg.
func _porthole(c: Vector2, rad: float, look: Dictionary, g: int, bg: Color, picked: bool = false) -> void:
	_ports.append({"c": c, "rad": rad, "look": look, "g": g, "bg": bg, "picked": picked})


func _slot(r: Rect2, slot: String, g: int, small: bool, sel: bool = false) -> void:
	draw_rect(r, Color("#0c1124"))
	draw_rect(r, GOLD if sel else GRADE[g - 1].darkened(0.1), false, 2)
	if small:
		_icon(slot, r.position + Vector2(28, r.size.y * 0.5), 13, g)
		_text(r.position + Vector2(52, 26), T["slot_names"][slot], 13, DIM)
		_stars(r.position + Vector2(52, 36), g, 10)
	else:
		_icon(slot, r.get_center() + Vector2(0, -16), 22, g)
		_text(Vector2(r.position.x, r.end.y - 30), T["slot_names"][slot], 14, DIM, f9, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
		_stars(Vector2(r.get_center().x - 6 * g, r.end.y - 22), g, 10)


func _mini_crew_icon(c: Vector2) -> void:
	draw_circle(c + Vector2(0, -6), 5, CREAM)
	draw_rect(Rect2(c + Vector2(-6, 0), Vector2(12, 10)), GOLD)


func _coin(c: Vector2) -> void:
	draw_circle(c, 7, GOLD)
	draw_circle(c, 4, GOLD_DIM)


func _rays(c: Vector2, rad: float, col: Color, a: float) -> void:
	for k in 12:
		var t0 := k * TAU / 12.0
		draw_colored_polygon(PackedVector2Array([c, c + Vector2(cos(t0 - 0.09), sin(t0 - 0.09)) * rad,
			c + Vector2(cos(t0 + 0.09), sin(t0 + 0.09)) * rad]), Color(col, a))
	draw_circle(c, rad * 0.45, Color(col, a * 0.8))


# Simple original icons drawn from shapes. s = half size.
func _icon(kind: String, c: Vector2, s: float, g: int, tint: Color = Color(0, 0, 0, 0)) -> void:
	var col: Color = tint if tint.a > 0.0 else GRADE[clampi(g, 1, 5) - 1]
	var dark := col.darkened(0.45)
	match kind:
		"weapon":
			draw_rect(Rect2(c + Vector2(-s, -s * 0.35), Vector2(s * 1.7, s * 0.5)), col)
			draw_rect(Rect2(c + Vector2(s * 0.7, -s * 0.25), Vector2(s * 0.4, s * 0.3)), dark)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.6, s * 0.15), c + Vector2(-s * 0.15, s * 0.15),
				c + Vector2(-s * 0.35, s), c + Vector2(-s * 0.8, s)]), dark)
		"armor":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-s, -s * 0.6), c + Vector2(-s * 0.35, -s), c + Vector2(0, -s * 0.7),
				c + Vector2(s * 0.35, -s), c + Vector2(s, -s * 0.6), c + Vector2(s * 0.7, s), c + Vector2(-s * 0.7, s)]), col)
			draw_line(c + Vector2(0, -s * 0.6), c + Vector2(0, s), dark, 2)
		"tool", "wrench":
			draw_line(c + Vector2(-s * 0.7, s * 0.7), c + Vector2(s * 0.4, -s * 0.4), col, s * 0.35)
			draw_arc(c + Vector2(s * 0.55, -s * 0.55), s * 0.4, PI * 0.9, PI * 2.6, 12, col, s * 0.25)
		"alloy":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-s, s * 0.4), c + Vector2(s, s * 0.4), c + Vector2(s * 0.6, -s * 0.4),
				c + Vector2(-s * 0.6, -s * 0.4)]), Color("#c9ced8"))
			draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.6, -s * 0.4), c + Vector2(s * 0.6, -s * 0.4),
				c + Vector2(s * 0.4, -s * 0.7), c + Vector2(-s * 0.4, -s * 0.7)]), Color("#eef1f6"))
			draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.8, s * 0.9), c + Vector2(s * 0.2, s * 0.9),
				c + Vector2(0, s * 0.5), c + Vector2(-s * 0.6, s * 0.5)]), Color("#9aa2b2"))
		"ore":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-s, s * 0.5), c + Vector2(-s * 0.5, -s * 0.7), c + Vector2(s * 0.4, -s * 0.8),
				c + Vector2(s, 0), c + Vector2(s * 0.5, s * 0.8)]), Color("#b07a4a"))
			draw_circle(c + Vector2(-s * 0.1, -s * 0.1), s * 0.2, Color("#ffd27a"))
		"signal":
			draw_circle(c + Vector2(0, s * 0.4), s * 0.22, col)
			for k in 3:
				draw_arc(c + Vector2(0, s * 0.4), s * (0.5 + k * 0.35), -PI * 0.8, -PI * 0.2, 10, col, 2)
		"circuit":
			draw_rect(Rect2(c - Vector2(s * 0.6, s * 0.6), Vector2(s * 1.2, s * 1.2)), Color("#3f9a6a"))
			for k in 3:
				draw_line(c + Vector2(-s, -s * 0.4 + k * s * 0.4), c + Vector2(s, -s * 0.4 + k * s * 0.4), Color("#bfe9c9"), 1)
		"crate":
			draw_rect(Rect2(c - Vector2(s, s * 0.8), Vector2(s * 2, s * 1.6)), col)
			draw_rect(Rect2(c - Vector2(s, s * 0.8), Vector2(s * 2, s * 1.6)), dark, false, 2)
			draw_line(c + Vector2(-s, -s * 0.8), c + Vector2(s, s * 0.8), dark, 2)
		"spark":
			for k in 4:
				var a := k * PI / 2
				draw_colored_polygon(PackedVector2Array([c, c + Vector2(cos(a - 0.3), sin(a - 0.3)) * s * 0.4,
					c + Vector2(cos(a), sin(a)) * s * 1.2, c + Vector2(cos(a + 0.3), sin(a + 0.3)) * s * 0.4]), col)
		"crew":
			draw_circle(c + Vector2(0, -s * 0.45), s * 0.45, col)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.8, s), c + Vector2(-s * 0.6, s * 0.1), c + Vector2(s * 0.6, s * 0.1),
				c + Vector2(s * 0.8, s)]), col)
		"map":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-s, -s * 0.7), c + Vector2(-s * 0.3, -s), c + Vector2(s * 0.3, -s * 0.7),
				c + Vector2(s, -s), c + Vector2(s, s * 0.7), c + Vector2(s * 0.3, s), c + Vector2(-s * 0.3, s * 0.7), c + Vector2(-s, s)]), col)
			draw_circle(c + Vector2(s * 0.1, -s * 0.1), s * 0.22, dark)
		"ship":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-s, -s * 0.4), c + Vector2(s * 0.4, -s * 0.4), c + Vector2(s, 0),
				c + Vector2(s * 0.4, s * 0.4), c + Vector2(-s, s * 0.4)]), col)
			draw_rect(Rect2(c + Vector2(-s * 1.3, -s * 0.25), Vector2(s * 0.3, s * 0.5)), dark)
		"paint":
			draw_rect(Rect2(c + Vector2(-s * 0.3, -s), Vector2(s * 0.6, s * 0.9)), col)
			draw_rect(Rect2(c + Vector2(-s * 0.7, -s * 0.1), Vector2(s * 1.4, s * 1.1)), dark)
		"warp":
			draw_arc(c, s, 0, TAU, 20, col, 2)
			draw_arc(c, s * 0.55, 0.5, TAU - 0.5, 16, col, 2)
			draw_circle(c, s * 0.18, col)
		"book":
			draw_rect(Rect2(c - Vector2(s, s * 0.8), Vector2(s * 0.95, s * 1.6)), col)
			draw_rect(Rect2(c + Vector2(s * 0.05, -s * 0.8), Vector2(s * 0.95, s * 1.6)), col.lightened(0.15))


func _text(p: Vector2, s: String, sz: int, col: Color, font: Font = null, align := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0,
		x_shift := 0.0) -> void:
	draw_string(font if font != null else f9, p + Vector2(x_shift, 0), s, align, w, sz, col)


func _wrap(r: Rect2, s: String, sz: int, col: Color) -> void:
	draw_multiline_string(f9, r.position + Vector2(0, sz), s, HORIZONTAL_ALIGNMENT_LEFT, r.size.x, sz, -1, col)
