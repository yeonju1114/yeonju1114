# Role: Saves ship design v3.0 sketch sheets (tiers, styles, zones, customizing) as PNG; design review only
# Usage: godot --path . --resolution 1920x1080 -s res://tools/art/ship_concept_sheet.gd -- --out=/tmp/ship_concept
# Author: YeonJu / Version : 1.0
extends SceneTree

const CanvasScript := preload("res://tools/art/ship_concept_canvas.gd")
const SHEETS := ["tiers", "styles", "zones", "custom"]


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
		var path := out.path_join("v30_ship_%s.png" % s)
		img.save_png(path)
		print("SHEET ", path)
		root.remove_child(c)
		c.free()
	quit()
