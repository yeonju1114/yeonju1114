# Role: Unit tests for the ships around the player: npc_ship.json data, encounter picks, mission ships (ship_design.md 10)
# Usage: run via tests/run_tests.gd
# Author: YeonJu / Version : 1.0
extends TestBase


func _defs(file: String, key: String) -> Dictionary:
	var out := {}
	for e in JSON.parse_string(FileAccess.get_file_as_string("res://data/" + file))[key]:
		out[e["id"]] = e
	return out


func _rng(seed_value: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	return r


func test_eleven_faction_ships_with_valid_data() -> void:
	var defs := _defs("npc_ship.json", "ships")
	assert_eq(defs.size(), 11, "eleven ships")
	for id in NpcShips.LINEUP:
		assert_true(defs.has(id), "ship in data: " + id)
	for id in defs:
		var d: Dictionary = defs[id]
		assert_true(ShipShape.STYLES.has(d["style"]), "style " + id)
		assert_true(NpcShips.LIGHTS.has(d["light"]), "light " + id)
		assert_true((d["blocks"] as Array).size() > 0, "blocks " + id)
		for b in d["blocks"]:
			assert_true(NpcShips.BLOCK_KINDS.has(b[0]), "%s block %s" % [id, b[0]])
			if b.size() > 6 and str(b[6]) != "":
				assert_true(ShipShape.STYLES.has(b[6]), "stolen block style " + id)


func test_voyage_encounters_follow_the_role() -> void:
	var r := _rng(4)
	for k in 20:
		var n := NpcShips.for_voyage({"role": "neutral", "outcome": "success"}, 0, r)
		assert_true(n.size() >= 1 and ["pilgrim", "collector", "lantern"].has(n[0]), "neutral meets travellers: %s" % [n])
	assert_eq(NpcShips.for_voyage({"role": "trade", "outcome": "success"}, 0, r), ["trader_barge"], "trader meets a barge")
	assert_eq(NpcShips.for_voyage({"role": "trade", "outcome": "success"}, NpcShips.PATROL_NOTORIETY, r),
		["trader_barge", "patrol"], "patrol follows a notorious trader")
	assert_eq(NpcShips.for_voyage({"role": "trade", "outcome": "robbed"}, 0, r), ["raider", "raider", "raider"],
		"three raiders rob a trader")
	assert_eq(NpcShips.for_voyage({"role": "trade", "outcome": "empty"}, 0, r), [], "nothing to sell, nobody met")
	var raid := NpcShips.for_voyage({"role": "raid", "outcome": "fail"}, 0, r)
	assert_true(raid.size() >= 1 and ["trader_barge", "collector"].has(raid[0]), "raid target: %s" % [raid])
	var lanterns := 0
	for k in 400:
		if NpcShips.for_voyage({"role": "neutral", "outcome": "success"}, 0, r)[0] == "lantern":
			lanterns += 1
	assert_true(lanterns > 4 and lanterns < 60, "lantern is rare: %d / 400" % lanterns)


func test_every_mission_names_a_ship() -> void:
	var ships := _defs("npc_ship.json", "ships")
	for id in _defs("mission.json", "missions"):
		var m: Dictionary = _defs("mission.json", "missions")[id]
		assert_true(ships.has(NpcShips.for_mission(m)), "mission ship for " + id)
	assert_eq(NpcShips.for_mission({}), "stray", "fallback enemy")


func test_encounter_scenes_can_be_turned_off() -> void:
	var g := GameState.new_game({}, {}, {}, {"id": "c", "chapter": 1, "grid_cols": 4, "grid_rows": 2})
	assert_true(g.show_encounters(), "scenes on by default")
	g.set_show_encounters(false)
	assert_true(not g.show_encounters(), "turned off")
	assert_eq(g.progress["show_encounters"], false, "kept in the save")
