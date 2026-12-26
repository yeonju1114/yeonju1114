# Role: Saves ship design v3.1 shape sketch sheets (tiers, styles, matrix, frame, readability) as PNG; design review only
# Usage: godot --path . --resolution 1920x1080 -s res://tools/art/ship_shape_sheet.gd -- --out=/tmp/ship_shape
# Author: YeonJu / Version : 1.0
extends SceneTree

const CanvasScript := preload("res://tools/art/ship_shape_canvas.gd")
const SHEETS := ["tiers", "styles", "matrix", "frame", "readability"]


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
		var path := out.path_join("v31_ship_%s.png" % s)
		img.save_png(path)
		print("SHEET ", path)
		root.remove_child(c)
		c.free()
	quit()
