# Role: Saves crew concept sheets as PNG using the game's own CrewArt drawing (needs a display; use xvfb-run on Linux)
# Usage: godot --path . --resolution 1920x1080 -s res://tools/art/crew_sheet.gd -- --out=/tmp/art
# Author: YeonJu / Version : 1.0
extends SceneTree

const CanvasScript := preload("res://tools/art/crew_sheet_canvas.gd")
const SHEETS := ["races", "grades", "variants", "ship", "furniture", "facility", "gear", "exterior"]


func _initialize() -> void:
	var out := "user://art"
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
		for i in 4:
			await process_frame
		var img := root.get_texture().get_image()
		var path := out.path_join("crew_%s.png" % s)
		img.save_png(path)
		print("SHEET ", path, " ", img.get_size())
		root.remove_child(c)
		c.free()
	quit()
