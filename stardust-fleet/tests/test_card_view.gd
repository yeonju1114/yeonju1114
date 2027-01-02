# Role: Unit tests for card design v3.7: grade card frames, flip, file art fallback, in-ship dot sprites (card_design.md)
# Usage: run via tests/run_tests.gd
# Author: YeonJu / Version : 1.0
extends TestBase


func _crew(id: String) -> Dictionary:
	for e in JSON.parse_string(FileAccess.get_file_as_string("res://data/crew.json"))["crew"]:
		if e["id"] == id:
			return e
	return {}


func _item(id: String) -> Dictionary:
	for e in JSON.parse_string(FileAccess.get_file_as_string("res://data/item.json"))["items"]:
		if e["id"] == id:
			return e
	return {}


func test_card_grade_frame_and_info_line() -> void:
	TranslationServer.set_locale("ko")
	var c := CardView.crew(_crew("crew_human_001"))
	assert_eq(c.grade(), 1, "grade from data")
	assert_eq(c.cols(), CardView.GRADE_COLS[0], "scrap frame")
	assert_true(c.info_line().contains(TranslationServer.translate("race.human")), "race on the info line")
	var w := CardView.item(_item("item_weapon_03"), 2)
	assert_eq(w.info_line(), TranslationServer.translate("ui.card_power") % 35, "gear effect line")
	assert_eq(CardView.item(_item("item_alloy_01")).info_line(), TranslationServer.translate("ui.card_material"), "material")
	c.free()
	w.free()


func test_flip_turns_the_card_face_up() -> void:
	var c := CardView.crew(_crew("crew_ether_001"))
	c.face_up = false
	c.charge = true
	c.flip(false)
	assert_true(c.face_up, "face up")
	assert_true(not c.charge, "charge glow stops after the flip")
	c.free()


func test_art_file_is_optional() -> void:
	assert_eq(CardView.art_texture("crew", "crew_no_such"), null, "no file: code art")
	assert_eq(CardView.art_texture("crew", ""), null, "no id: code art")


func test_dot_sprite_size_outline_and_frames() -> void:
	var look := CrewArt.look_for(_crew("crew_human_001"))
	var img := CrewDot.image(look, 0)
	assert_eq(img.get_size(), Vector2i(CrewDot.W + 2, CrewDot.H + 2), "small fixed pixel size")
	var colors := {}
	var dark := 0
	for y in img.get_height():
		for x in img.get_width():
			var p := img.get_pixel(x, y)
			if p.a > 0.5:
				colors[p.to_html()] = true
				if p == Color("#151019"):
					dark += 1
	assert_true(colors.size() >= 5 and colors.size() <= 16, "few colors (%d)" % colors.size())
	assert_true(dark > 20, "dark outline")
	assert_true(CrewDot.image(look, 1).get_data() != img.get_data(), "walk frame differs")
	assert_eq(CrewDot.size_px(), Vector2(CrewDot.W + 2, CrewDot.H + 2) * CrewDot.SCALE, "drawn at 2x")
	assert_true(CrewDot.size_px().y <= 54.0, "fits a 64 px room")


func test_every_race_has_its_own_dot() -> void:
	var seen := {}
	for id in ["crew_human_001", "crew_android_001", "crew_demon_001", "crew_xeno_001", "crew_cyborg_001", "crew_ether_001"]:
		var img := CrewDot.image(CrewArt.look_for(_crew(id)), 0)
		seen[img.get_data().hex_encode().sha256_text()] = id
	assert_eq(seen.size(), 6, "six different sprites")


func test_dot_texture_is_cached() -> void:
	var look := CrewArt.look_for(_crew("crew_xeno_001"))
	CrewDot.clear_cache()
	assert_true(CrewDot.texture(look, 0) == CrewDot.texture(look, 0), "same texture reused")
	CrewDot.clear_cache()
