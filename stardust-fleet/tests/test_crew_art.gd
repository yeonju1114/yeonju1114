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


# ---- character design v3.0-v3.2 (7-head body, variety, identities, work vs sortie)

func test_seven_head_figure_height_in_game_range() -> void:
	for race in CrewArt.RACES:
		var h := CrewArt.figure_height(CrewArt.look_for({"race": race}))
		assert_true(h >= 44.0 and h <= 60.0, "%s figure %.1f px tall" % [race, h])
	var base := CrewArt.figure_params(CrewArt.look_for({"race": "human", "body": {"h": 7.0}}))
	assert_near(CrewFigure.height_units(base) * CrewArt.UNIT, CrewArt.FIGURE_H, 2.5, "plain human is about FIGURE_H")


func test_body_variety_is_stable_and_varied() -> void:
	var a := CrewArt.figure_params(CrewArt.look_for({"id": "crew_demon_002", "race": "demon",
		"portrait_parts": {"base": "demon", "head": 0, "eye": 0, "deco": 0}}))
	var a2 := CrewArt.figure_params(CrewArt.look_for({"id": "crew_demon_002", "race": "demon",
		"portrait_parts": {"base": "demon", "head": 0, "eye": 0, "deco": 0}}))
	assert_eq(a, a2, "same crew, same body every time")
	var shapes := {}
	for k in 8:
		var p := CrewArt.figure_params(CrewArt.look_for({"id": "crew_demon_%03d" % (k + 2), "race": "demon",
			"portrait_parts": {"base": "demon", "head": k % 4, "eye": (k / 2) % 4, "deco": (k * 3) % 4}}))
		shapes[str([p.get("h", 0), p.get("size", 1), p.get("sw_k", 1), p.get("slouch", 0)])] = true
	assert_true(shapes.size() >= 3, "at least three body shapes among eight demons: %d" % shapes.size())


func test_named_leads_have_their_identity() -> void:
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://data/crew.json"))
	var ids := {}
	for c in data["crew"]:
		if c.has("identity"):
			ids[c["identity"]] = c["id"]
			var p := CrewArt.figure_params(CrewArt.look_for(c))
			assert_true(p.has("prop") or p.has("marks") or p.has("hair_style"), "identity drawn for " + str(c["id"]))
	for lead in ["noa", "unit7", "bael", "curie", "steel", "lumen"]:
		assert_true(ids.has(lead), "lead crew in data: " + lead)
	var noa := CrewArt.figure_params(CrewArt.look_for({"id": "crew_human_001", "race": "human", "identity": "noa"}))
	assert_eq(noa["hair_style"], "buns", "Noa keeps her buns")
	assert_true((noa["marks"] as Array).has("goggles"), "and her goggles")


func test_work_and_sortie_outfits() -> void:
	var look := CrewArt.look_for({"race": "human"})
	look["gear"] = {"armor": 3, "weapon": 2}
	assert_eq(CrewArt.figure_params(look)["mode"], "work", "on the ship by default: work outfit, no helmet")
	look["mode"] = "sortie"
	assert_eq(CrewArt.figure_params(look)["mode"], "sortie", "battle shows the sortie outfit")
	assert_eq(CrewArt.figure_params(look)["gear"], {"armor": 3, "weapon": 2}, "gear grades passed on")


# Q1 (character_design.md 7): the player picks Nova's hair, skin and coat from three each.
func test_captain_look_choices() -> void:
	var g := GameState.new_game({}, {}, {}, {"id": "c", "chapter": 1, "grid_cols": 4, "grid_rows": 2})
	assert_eq(g.captain_look(), {"hair": 0, "skin": 0, "coat": 0}, "default look")
	assert_eq(g.set_captain_look("hair", 2), GameState.OK, "pick hair 3")
	assert_eq(g.set_captain_look("coat", 3), GameState.ERR_BAD_INDEX, "only three coats")
	assert_eq(g.set_captain_look("hat", 0), GameState.ERR_NO_DATA, "unknown slot")
	assert_eq(g.captain_look()["hair"], 2, "saved in progress")
	var p := CrewArt.figure_params(CrewArt.captain_look(g.captain_look()))
	assert_eq(p["hair_style"], CrewArt.CAPTAIN_HAIR[2]["hair_style"], "picked hair drawn")
	assert_true(p.has("prop") and p["prop"] == "lantern", "Nova keeps Hanbyeol's lantern")



# character_design.md 4-6 (v3.3): 5-head base, head about 20% of the height, 50 px in game.
func test_five_head_base() -> void:
	assert_eq(CrewArt.FIGURE_H, 50.0, "plain figure 50 px")
	var plain := CrewArt.figure_params(CrewArt.look_for({"race": "human", "body": {"h": 7.0}}))
	assert_near(CrewFigure.height_units(plain), 50.0, 0.01, "7 design heads draw as 5 heads of 10 units")
	assert_near(10.0 / CrewFigure.height_units(plain), 0.2, 0.001, "head is a fifth of the height")
	var tall := CrewArt.figure_params(CrewArt.look_for({"race": "xeno", "body": {"h": 8.0, "size": 1.05}}))
	assert_true(CrewFigure.height_units(tall) * CrewArt.UNIT <= 60.5, "tallest crew still fits a 64 px room")


# Ju 2026-12-26: crew inside the ship get their own balanced build (art_design.md 10); cards and summon keep 5-head.
func test_ship_profile_is_shorter_bigger_headed_and_straight() -> void:
	var look := CrewArt.look_for({"id": "crew_human_001", "race": "human", "grade": 1, "role": "mining", "identity": "noa"})
	var card := CrewArt.figure_params(look)
	look["ship"] = true
	var ship := CrewArt.figure_params(look)
	assert_true(ship["ship"], "ship flag reaches the figure")
	var h_card := CrewFigure.height_units(card)
	var h_ship := CrewFigure.height_units(ship)
	assert_true(h_ship < h_card, "ship figure is shorter: %f < %f" % [h_ship, h_card])
	var body := float(ship.get("h", 7.0)) * 10.0 * CrewFigure.SHIP_HEADS_K
	var head := 10.0 * CrewFigure.SHIP_HEAD_SCALE
	assert_true(body / head > 3.6 and body / head < 4.4, "about 4 heads in the ship: %f" % (body / head))
	var straight := CrewFigure.ship_body(ship)
	assert_eq(float(straight.get("lean", 0.0)), 0.0, "no sideways lean in the ship")
	assert_true(absf(float(straight.get("slouch", 0.0))) <= 0.5, "slouch softened")
	assert_true(float(straight.get("stance", 1.0)) >= 0.95 and float(straight.get("stance", 1.0)) <= 1.05, "feet even")
