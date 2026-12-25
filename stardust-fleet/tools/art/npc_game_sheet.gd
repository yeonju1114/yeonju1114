# Role: Saves a PNG of the 11 faction ships as the game draws them (NpcShipArt from data/npc_ship.json); review only
# Usage: godot --path . --resolution 1920x1080 -s res://tools/art/npc_game_sheet.gd -- --out=/tmp/npc
# Author: YeonJu / Version : 1.0
extends SceneTree


class Sheet extends Control:
	var defs: Array = []
	var font: Font

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("#0d0b14"))
		var cols := 4
		var cw := size.x / cols
		var ch := size.y / 3.0
		for i in defs.size():
			var cell := Rect2((i % cols) * cw, int(i / cols) * ch, cw, ch)
			draw_rect(cell.grow(-6), Color("#171425"))
			NpcShipArt.draw_fit(self, Rect2(cell.position + Vector2(18, 36), cell.size - Vector2(36, 50)), defs[i], 0.3)
			draw_string(font, cell.position + Vector2(14, 24), TranslationServer.translate(defs[i]["name_key"]) + "  (" + defs[i]["id"] + ")",
				HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#e8e0ff"))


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
	s.font = load("res://assets/fonts/Galmuri11.ttf")
	s.defs = JSON.parse_string(FileAccess.get_file_as_string("res://data/npc_ship.json"))["ships"]
	root.add_child(s)
	for i in 4:
		await process_frame
	var path := out.path_join("v34_npc_ingame.png")
	root.get_texture().get_image().save_png(path)
	print("SHEET ", path)
	quit()
