# Role: Saves character design v3.1 body variety sheets (frames, postures, race ranges, cast, silhouettes) as PNG; design review only
# Usage: godot --path . --resolution 1920x1080 -s res://tools/art/body_sheet.gd -- --out=/tmp/body
# Author: YeonJu / Version : 1.0
extends SceneTree

const CanvasScript := preload("res://tools/art/concept_canvas.gd")
const SHEETS := ["body_types", "race_range", "cast31", "body_sil"]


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
		var path := out.path_join("v31_%s.png" % s)
		img.save_png(path)
		print("SHEET ", path)
		root.remove_child(c)
		c.free()
	quit()
