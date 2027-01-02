# Role: Developer screenshot run: shows each screen and saves PNGs, then quits (no effect in normal play)
# Usage: godot --path . -- --shot-dir=/tmp/shots [--shot-demo]   (add --save-dir=user://shot/ to keep the real save)
# Author: YeonJu / Version : 1.0
extends Node

const STEP_SEC := 0.6

var out_dir := ""
var demo := false  # --shot-demo: play a few early moves first so the shots show a used ship
var _steps: Array = ["tutorial", "ship", "build", "hull", "room", "deco", "crew", "story", "end_log", "crewlist", "collect", "mission", "galaxy_node", "galaxy_travel", "galaxy_act2", "galaxy_control", "galaxy_war", "galaxy_act5", "summon", "summon_ten", "summon_open", "card", "item_card", "gear", "shop", "voyage", "shipyard", "storage", "exterior", "part_merge", "warp", "warp_ask", "dark_matter", "medal_shop", "ending_heart", "ending_cut", "ending_dex", "abyss", "bigship", "outside", "zoom", "cruiser", "cruiser_in", "flagship", "flagship_in", "meet_trade", "meet_robbed", "battle", "battle_boss", "fleet_yard", "fleet_battle", "siege_battle", "war_battle"]
var _wait := 1.5
var _count := 0
var _saved_chapter := 0


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	var screen := get_tree().current_scene
	if screen == null or not screen.has_method("open_page"):
		return
	if _steps.is_empty():
		get_tree().quit()
		return
	if demo:
		demo = false
		_setup_demo(screen)
	var step: String = _steps.pop_front()
	_wait = STEP_SEC
	_show(screen, step)
	if step == "battle" or step == "battle_boss" or step == "fleet_battle" or step == "siege_battle" or step == "war_battle":
		_wait = 99.0
		await get_tree().create_timer(1.2).timeout
		_wait = STEP_SEC
	await get_tree().process_frame
	await get_tree().process_frame
	_count += 1
	var path := out_dir.path_join("%02d_%s.png" % [_count, step])
	get_viewport().get_texture().get_image().save_png(path)
	print("SHOT ", path)


func _show(screen: Node, step: String) -> void:
	var first_room := 0
	if not screen.state.layout.instance_ids().is_empty():
		first_room = screen.state.layout.instance_ids()[0]
	if step != "tutorial" and TutorialRules.active(screen.state):  # later shots show the game without the guide
		TutorialRules.skip(screen.state)
		screen.call("_update_tutorial")
	match step:
		"tutorial":  # the demo moves have done steps 2-4 and 6: the guide now points at the galaxy tab
			screen.close_page()
			screen.tutorial_ack()
			if not screen.get_tutorial_view().list_visible():
				screen.get_tutorial_view().press_todo()
		"ship":
			screen.close_page()
			screen.clear_selection()
		"build":
			screen.select_cell(5, 0)
		"hull":
			screen.select_cell(8, 0)
		"room", "deco", "crew":
			if first_room != 0:
				var m: Dictionary = screen.state.layout.get_module(first_room)
				screen.select_cell(int(m["col"]), int(m["row"]))
			screen.set_panel_tab("room" if step == "room" else step)
		"story":
			if not screen.state.crew_roster.ids().is_empty():
				screen.show_crew_info(screen.state.crew_roster.ids()[0])
		"end_log":  # v3.9-a voyage log with a few leaning points
			if screen.has_popup():
				screen.close_popup()
			screen.state.add_end("siege_win", 7)
			screen.state.add_end("pact")
			screen.state.add_end("war_defended", 2)
			screen.state.add_end("raid_held", 4)
			screen.show_voyage_log()
		"crewlist":
			if screen.has_popup():
				screen.close_popup()
			screen.state.tick(45.0)
			screen.open_page("crew")
		"collect":
			screen.collect_all()
		"summon_ten":
			screen.state.inventory.add_currency("signal_coin", 50)
			screen.set_summon_kind(Summon.ADVANCED)
			screen.do_summon(Summon.ADVANCED, 10)
		"galaxy_node":
			screen.pick_system("sys_dock")
			screen.select_node("node_dock_station")
			if not screen.state.crew_roster.ids().is_empty():
				screen.toggle_party(screen.state.crew_roster.ids()[0])
		"galaxy_travel":
			screen.select_mission(-1)
			screen.state.resources["fuel"] = BigNum.from_float(60.0)
			screen.pick_system("sys_drift")
			screen.travel_to("sys_drift")
		"galaxy_act2":
			screen.state.missions.add_story_flag("ch1_clear")
			screen.state.nodes["node_anvil_gas"] = {"lv": 1, "since": int(Time.get_unix_time_from_system()) - 3 * 3600,
				"raid": int(Time.get_unix_time_from_system()) + 3600}
			screen.set_galaxy_sector("sector_2")
			screen.pick_system("sys_anvil")
		"galaxy_control":
			var gc: GameState = screen.state
			var t0 := int(Time.get_unix_time_from_system())
			gc.add_control("sys_dock", 58, t0 - 2 * 3600)
			gc.add_control("sys_market", 34, t0)
			gc.add_control("sys_beacon", 12, t0)
			screen.set_galaxy_sector("sector_1")
			screen.pick_system("sys_dock")
		"galaxy_war":
			var gw: GameState = screen.state
			var tw := int(Time.get_unix_time_from_system())
			gw.progress["war_next_unix"] = tw + 2 * 86400
			gw.war = {"id": tw - 3600, "sys": "sys_market", "atk": "company", "def": "union", "end": tw + 20 * 3600,
				"side": "def", "wins": 1, "fights": 1, "counter": 0}
			screen.pick_system("sys_market")
		"galaxy_act5":
			for f in ["ch2_clear", "ch3_clear", "ch4_clear"]:
				screen.state.missions.add_story_flag(f)
			screen.state.add_control("sys_echo", 22, int(Time.get_unix_time_from_system()))
			screen.set_galaxy_sector("sector_5")
			screen.pick_system("sys_company_lab")
		"summon_open":
			screen.summon_flip_all(false)
		"card":
			screen.show_card_detail(screen._summon_card_nodes[screen._summon_card_nodes.size() - 1])
		"item_card":
			screen.close_card_detail()
			screen.close_popup()
			screen._queue_item_popup("item_weapon_03", 1, "")
		"gear":
			if screen.has_popup():
				screen.close_popup()
			screen.state.outfit.add_item("item_weapon_02", 1)
			screen.state.outfit.add_item("item_armor_02", 1)
			screen.open_gear(screen.state.crew_roster.ids()[0])
			screen.preview_item("item_weapon_02")
		"part_merge":  # v3.9-b: exterior page scrolled down to the merge rows
			screen.open_page("exterior")
			var sc = screen._page_lists["exterior"].get_parent()
			await get_tree().process_frame
			if sc is ScrollContainer:
				sc.scroll_vertical = 100000
		"warp":  # v4.0-c warp page after the act 3 boss, some coords and research
			if screen.has_popup():
				screen.close_popup()
			screen.state.missions.add_story_flag(WarpRules.OPEN_FLAG)
			screen.state.progress["cycle_earned"] = 360000
			screen.state.progress["route_coords"] = 14
			screen.state.progress["coords_total"] = 25
			screen.state.progress["wr_fast_start"] = 2
			screen.state.progress["wr_long_sleep"] = 1
			screen.open_page("warp")
		"warp_ask":
			screen.ask_warp()
		"dark_matter":  # v4.0-c dark matter research rows (act 5 for this shot only)
			if screen.has_popup():
				screen.close_popup()
			_saved_chapter = screen.state.layout.chapter
			screen.state.layout.chapter = 5
			screen.state.inventory.add_currency(LateRules.DM, 34)
			screen.state.progress["dm_rare_shop"] = 1
			screen.state.progress["dm_anchor"] = 1
			screen.open_page("warp")
			var sc = screen._page_lists["warp"].get_parent()
			await get_tree().process_frame
			if sc is ScrollContainer:
				sc.scroll_vertical = 100000
		"ending_heart", "ending_cut":  # v4.0-a ending scenes (merchant leaning), heart cut then cut 2
			if screen.has_popup():
				screen.close_popup()
			if step == "ending_heart":
				screen.close_page()
				screen.state.missions.add_story_flag("ch6_clear")
				screen.state.progress["end_merchant"] = 40
				screen.state.progress["end_pioneer"] = 12
				screen.state.progress["endings_seen"] = EndingRules.bit("pioneer")
				screen.state.choose_ending("merchant")
				screen._ending_asked = true
				screen.play_ending("merchant")
			else:
				screen._ending.index = 2
				screen._ending._show()
		"ending_dex":  # after the scenes: the voyage log with the ending dex
			screen._ending.skip()
			if screen.has_popup():
				screen.close_popup()
			screen.show_voyage_log()
		"abyss":  # abyss lane row and its party panel on the galaxy page
			if screen.has_popup():
				screen.close_popup()
			screen.open_page("mission")
			screen.select_abyss()
		"medal_shop":  # v4.0-b medal shop with a few medals and one bought decoration
			if screen.has_popup():
				screen.close_popup()
			if _saved_chapter > 0:
				screen.state.layout.chapter = _saved_chapter
			screen.state.add_medals(57)
			screen.state.buy_medal_item("medal_deco_flag", screen.now())
			screen.state.buy_medal_item("medal_signal_coin", screen.now())
			screen.open_page("medals")
		"mission", "summon", "shop", "voyage", "shipyard", "storage", "exterior":
			if screen.has_popup():
				screen.close_popup()
			screen.open_page(step)
			if step == "mission" and not screen.state.missions.queue.is_empty():
				screen.select_mission(0)
				if not screen.state.crew_roster.ids().is_empty():
					screen.toggle_party(screen.state.crew_roster.ids()[0])
		"bigship":
			screen.close_page()
			screen.buy_ship(2)
			screen.state.mount_part("part_solar_01")
			screen.clear_selection()
		"outside":
			screen.set_exterior_view(true)
		"zoom":
			screen.set_exterior_view(false)
			screen.zoom_camera(2.2, Vector2(130, 260))
		"cruiser", "flagship":
			_buy_class(screen, 7 if step == "cruiser" else 8, "ember" if step == "cruiser" else "works")
			screen.set_exterior_view(true)
		"cruiser_in", "flagship_in":
			screen.set_exterior_view(false)
		"meet_trade":
			screen.reset_camera()
			screen.state.progress["notoriety"] = NpcShips.PATROL_NOTORIETY
			screen.show_encounter({"role": "trade", "outcome": "success"})
		"meet_robbed":
			screen.show_encounter({"role": "trade", "outcome": "robbed"})
		"fleet_yard":
			if screen._battle != null:
				screen._battle.queue_free()  # shot-only: drop the fake boss show without its result popup
				screen._battle = null
			while screen.has_popup():
				screen.close_popup()
			var g: GameState = screen.state
			g.resources["scrap"] = BigNum.from_float(9000.0)
			g.resources["ore"] = BigNum.from_float(3000.0)
			for id in ["escort_guard_1", "escort_gun_1", "escort_strike_1"]:
				g.buy_escort(id)
			g.fleet[0]["repair"] = int(Time.get_unix_time_from_system()) + 900
			screen.open_page("shipyard")
		"fleet_battle":
			screen.close_page()
			var g2: GameState = screen.state
			for e in g2.fleet:
				e["repair"] = 0
			var r2 := {"mission_id": "mission_contest_anvil_ore", "outcome": "close", "crew": g2.crew_roster.ids(), "escorts": [0, 1, 2],
				"damaged": [0], "rewards": {"resources": {}, "currencies": {}, "story_flag": ""}, "exp": 10, "level_ups": {},
				"rep": {"raven": -5}, "node": "node_anvil_ore", "battle": true}
			screen._play_battle(r2)
		"siege_battle":
			if screen._battle != null:
				screen._battle.queue_free()  # shot-only: drop the fleet show without its result popup
				screen._battle = null
			var r3 := {"mission_id": "mission_siege_market", "outcome": "success", "crew": screen.state.crew_roster.ids(),
				"escorts": [0, 1, 2], "damaged": [], "rewards": {"resources": {}, "currencies": {}, "story_flag": ""}, "exp": 10,
				"level_ups": {}, "rep": {"union": -10}, "node": "", "control": {"sys_market": 25}, "battle": true}
			screen._play_battle(r3)
		"war_battle":
			if screen._battle != null:
				screen._battle.queue_free()  # shot-only: drop the siege show without its result popup
				screen._battle = null
			var r4 := {"mission_id": "mission_war_ch1", "outcome": "great", "crew": screen.state.crew_roster.ids(),
				"escorts": [0, 1, 2], "damaged": [], "rewards": {"resources": {}, "currencies": {}, "story_flag": ""}, "exp": 10,
				"level_ups": {}, "rep": {"union": 3}, "node": "", "control": {}, "war": 2, "battle": true}
			screen._play_battle(r4)
		"battle", "battle_boss":
			screen._close_encounter()
			var mid := "mission_ch1_patrol" if step == "battle" else "mission_ch2_boss"
			var r := {"mission_id": mid, "outcome": "success", "crew": screen.state.crew_roster.ids()}
			screen._play_battle(r)


# Shot-only: adopts a big ship class and an unlocked race style on the throwaway save.
func _buy_class(screen: Node, tier: int, style: String) -> void:
	var g: GameState = screen.state
	for c in g.ship_classes:
		if g.class_tier(c) == tier:
			g._adopt_class(c)
	g.outfit.style = style
	g.outfit.ship_name = "Ju-%d" % tier
	g.progress["voyages"] = int(g.progress.get("voyages", 0)) + 60
	screen.close_page()
	screen.reset_camera()
	screen.clear_selection()


# Plays a few early moves on the (throwaway) shot save.
func _setup_demo(screen: Node) -> void:
	var g: GameState = screen.state
	g.resources["scrap"] = BigNum.from_float(900.0)
	g.resources["ore"] = BigNum.from_float(200.0)
	# v3.1: the engine room sits at column 0 and the bridge right of the start hull (cols 1-5).
	g.build_module("module_scrap_yard", 1, 0)
	g.build_module("module_crew_quarters", 3, 0)
	g.build_module("module_mining_bay", 1, 1)
	g.build_module("module_crew_quarters", 3, 1)
	for c in range(1, 5):
		g.build_hull(c, 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	g.summon(Summon.NORMAL, rng)
	g.summon(Summon.NORMAL, rng)
	var yard := _room(g, "module_scrap_yard")
	g.assign_crew("crew_human_001", yard)
	var ids := g.crew_roster.ids()
	for k in range(1, ids.size()):
		g.assign_crew(ids[k], _room(g, "module_mining_bay") if k == 1 else yard)
	g.level_up(yard)
	g.level_up(yard)
	g.place_decoration(_room(g, "module_crew_quarters"), 0, "deco_plant_01")
	g.buy_decoration("deco_lamp_01")
	g.place_decoration(yard, 0, "deco_lamp_01")
	g.resources["credit"] = BigNum.from_float(1200.0)
	g.outfit.add_item("part_turret_01", 2)   # v3.9-b: a pair to merge and a tier 2 part in storage
	g.outfit.add_item("part_solar_01@2", 1)
	var now := int(Time.get_unix_time_from_system())
	g.set_voyage_role(VoyageRules.TRADE)
	g.progress["next_voyage_unix"] = now - VoyageRules.VOYAGE_SEC * 2
	g.update_voyages(now, rng)
	g.set_voyage_role(VoyageRules.RAID)
	g.progress["next_voyage_unix"] = now - 1
	g.update_voyages(now, rng)
	# v2.3: workshop, crafted gear, paint and exterior parts
	g.resources["credit"] = BigNum.from_float(4000.0)
	g.build_module("module_workshop", 1, 2)
	g.build_module("module_cargo_hold", 3, 2)
	g.outfit.add_item("item_alloy_01", 12)
	g.outfit.add_item("item_fabric_01", 6)
	g.outfit.add_item("item_circuit_01", 4)
	g.craft("item_weapon_01")
	g.craft("item_armor_01")
	g.craft("item_tool_01")
	for crew_id in g.crew_roster.ids():
		g.equip_item(crew_id, "weapon", "item_weapon_01")
		g.equip_item(crew_id, "armor", "item_armor_01")
		g.equip_item(crew_id, "tool", "item_tool_01")
	g.outfit.add_item("item_weapon_04")
	g.outfit.add_item("item_armor_03")
	var second: String = g.crew_roster.ids()[g.crew_roster.ids().size() - 1]
	g.equip_item(second, "weapon", "item_weapon_04")
	g.equip_item(second, "armor", "item_armor_03")
	g.set_paint("hull", 1)
	g.set_paint("pattern", 1)
	g.set_paint("emblem", 1)
	g.buy_part("part_turret_01")
	g.buy_part("part_cargo_01")
	g.mount_part("part_turret_01")
	g.mount_part("part_cargo_01")
	g.outfit.add_item("part_solar_01")
	g.resources["credit"] = BigNum.from_float(1200.0)


func _room(g: GameState, module_id: String) -> int:
	for id in g.layout.instance_ids():
		if str(g.layout.get_module(id)["def"].get("id", "")) == module_id:
			return id
	return 0
