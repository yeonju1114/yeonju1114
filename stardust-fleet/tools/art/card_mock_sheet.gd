# Role: Saves card design v3.7 mockup sheets (crew cards, item cards, card summon, dot sprites) as PNG; design review only
# Usage: godot --path . --resolution 1920x1080 -s res://tools/art/card_mock_sheet.gd -- --out=/tmp/cards
# Author: YeonJu / Version : 1.0
extends SceneTree

const CanvasScript := preload("res://tools/art/card_mock_canvas.gd")
const SHEETS := ["card_crew", "card_items", "card_summon", "card_dot"]


func _initialize() -> void:
	var out := "user://concept"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred(out)


func _run(out: String) -> void:
	for s in SHEETS:
		var c: Control = CanvasScript.new()
		c.sheet = s
		root.add_child(c)
		for i in 6:
			await process_frame
		var path := out.path_join("v37_%s.png" % s)
		root.get_texture().get_image().save_png(path)
		print("SHEET ", path)
		root.remove_child(c)
		c.free()
	quit()
