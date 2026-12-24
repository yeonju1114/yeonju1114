# Role: Unit tests for CrewArt look data and CrewSprite walking (docs/art_design.md section 5)
# Usage: run via tests/run_tests.gd
# Author: YeonJu / Version : 1.0
extends TestBase


func test_look_for_normalizes_parts() -> void:
	var look := CrewArt.look_for({"race": "demon", "grade": 9, "role": "combat",
		"portrait_parts": {"base": "demon", "head": 5, "eye": -1, "deco": 3}})
	assert_eq(look["race"], "demon", "race kept")
	assert_eq(look["grade"], 5, "grade clamped")
	assert_eq(look["head"], 1, "head wraps 5 -> 1")
	assert_eq(look["eye"], 3, "eye wraps -1 -> 3")
	assert_eq(look["deco"], 3, "deco kept")


func test_look_for_unknown_or_missing() -> void:
	var look := CrewArt.look_for({})
	assert_eq(look["race"], "human", "missing race -> human")
	assert_eq(look["grade"], 1, "missing grade -> 1")
	assert_eq([look["head"], look["eye"], look["deco"]], [0, 0, 0], "missing parts -> 0")
	assert_eq(CrewArt.look_for({"race": "dragon", "portrait_parts": "bad"})["race"], "human", "unknown race")


func test_every_data_crew_has_art() -> void:
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://data/crew.json"))
	assert_true(data is Dictionary, "crew.json parsed")
	for c in data["crew"]:
		assert_true(CrewArt.RACES.has(c["race"]), "race has art: " + str(c["race"]))
		assert_true(CrewArt.ROLE_COLORS.has(c["role"]), "role has clothes color: " + str(c["role"]))


func test_palette_tables_cover_races_and_roles() -> void:
	for race in CrewArt.RACES:
		assert_eq(CrewArt.SKIN[race].size(), CrewArt.PARTS, "skin tones " + race)
		assert_eq(CrewArt.FEATURE[race].size(), CrewArt.PARTS, "feature colors " + race)
	for role in CrewArt.ROLES:
		assert_true(CrewArt.ROLE_COLORS.has(role), "role color " + role)
	var seen := {}
	for g in range(1, 6):
		seen[CrewArt.grade_color(g).to_html()] = true
	assert_eq(seen.size(), 5, "five distinct grade colors")
	assert_eq(CrewArt.grade_color(0), CrewArt.grade_color(1), "grade clamps low")


func test_ether_is_translucent_and_floats() -> void:
	var ether := CrewArt.look_for({"race": "ether"})
	assert_true(CrewArt.skin_color(ether).a < 1.0, "ether translucent")
	assert_true(CrewArt.bob(ether, 0.0) < 0.0, "ether floats above the floor")
	var human := CrewArt.look_for({"race": "human"})
	assert_eq(CrewArt.skin_color(human).a, 1.0, "human opaque")
	assert_eq([CrewArt.bob(human, 0.1), CrewArt.bob(human, 0.6)], [0.0, -1.0], "two idle frames")


func test_sprite_walks_inside_its_rect() -> void:
	var s := CrewSprite.figure({"race": "android", "grade": 2}, 120, 54, 7, 60)
	for i in 400:
		s.step(0.1)
		assert_true(s.x >= 14.0 and s.x <= 106.0, "x inside margins: %f" % s.x)
	assert_true(s.facing == 1 or s.facing == -1, "facing is a direction")
	s.free()


func test_narrow_rect_does_not_move_outside() -> void:
	var s := CrewSprite.figure({"race": "xeno"}, 20, 54, 3, 10)
	for i in 100:
		s.step(0.2)
	assert_eq(s.x, 14.0, "pinned to the margin when the rect is narrower than two margins")
	s.free()


func test_portrait_node() -> void:
	var p := CrewSprite.portrait({"race": "cyborg", "grade": 4}, 32)
	assert_eq(p.mode, "portrait", "portrait mode")
	assert_eq(p.custom_minimum_size, Vector2(32, 32), "square size")
	assert_true(p.clip_contents and not p.walk, "clipped, no walking")
	assert_eq(p.mouse_filter, Control.MOUSE_FILTER_IGNORE, "clicks pass through")
	p.free()
