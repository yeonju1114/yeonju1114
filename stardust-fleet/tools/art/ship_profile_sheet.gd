# Role: Saves a before/after sheet of crew inside the ship (5-head card build vs ship profile); design review only
# Usage: godot --path . --resolution 1920x1080 -s res://tools/art/ship_profile_sheet.gd -- --out=/tmp/prof
# Author: YeonJu / Version : 1.0
extends SceneTree


class Sheet extends Control:
	var defs: Array = []
	var font: Font
	var labels: Dictionary = {}

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("#141a2e"))
		for row in 2:
			var y0 := 40.0 + row * 330.0
			draw_rect(Rect2(20, y0, size.x - 40, 300), Color("#2a2019"))
			draw_rect(Rect2(20, y0 + 250, size.x - 40, 50), Color("#3a2c22"))
			draw_string(font, Vector2(30, y0 + 24), labels["before"] if row == 0 else labels["after"], HORIZONTAL_ALIGNMENT_LEFT, -1, 18,
				Color("#f1e6c8"))
			for i in defs.size():
				var look := CrewArt.look_for(defs[i])
				look["gear"] = {"weapon": 3, "tool": 1}
				if row == 1:
					look["ship"] = true
				CrewArt.draw_figure(self, Vector2(110 + i * 180, y0 + 250), 2.2, look, 0.3)
				draw_string(font, Vector2(40 + i * 180, y0 + 290), TranslationServer.translate(defs[i]["name_key"]), HORIZONTAL_ALIGNMENT_CENTER,
					140, 16, Color("#c9bda0"))


func _initialize() -> void:
	var out := "user://concept"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred(out)


func _run(out: String) -> void:
	TranslationServer.set_locale("ko")
	var s := Sheet.new()
	s.size = Vector2(1280, 720)
	s.font = load("res://assets/fonts/Galmuri9.ttf")
	s.labels = JSON.parse_string(FileAccess.get_file_as_string("res://tools/art/ship_profile_text.json"))
	var all: Dictionary = {}
	for e in JSON.parse_string(FileAccess.get_file_as_string("res://data/crew.json"))["crew"]:
		all[e["id"]] = e
	for id in ["crew_human_001", "crew_android_001", "crew_demon_001", "crew_xeno_001", "crew_cyborg_001", "crew_ether_001", "crew_demon_008"]:
		s.defs.append(all[id])
	root.add_child(s)
	for i in 4:
		await process_frame
	var path := out.path_join("v36_ship_profile.png")
	root.get_texture().get_image().save_png(path)
	print("SHEET ", path)
	quit()
