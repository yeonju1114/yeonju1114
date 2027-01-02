# Role: Saves character design v3.3 sheets (5-head compare, lineup, race range, game size) as PNG; design review only
# Usage: godot --path . --resolution 1920x1080 -s res://tools/art/head5_sheet.gd -- --out=/tmp/head5
# Author: YeonJu / Version : 1.0
extends SceneTree

const CanvasScript := preload("res://tools/art/concept_canvas.gd")
const SHEETS := ["head5_compare", "head5_lineup", "head5_races", "head5_game"]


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
		for i in 4:
			await process_frame
		var img := root.get_texture().get_image()
		var path := out.path_join("v33_%s.png" % s)
		img.save_png(path)
		print("SHEET ", path)
		root.remove_child(c)
		c.free()
	quit()
