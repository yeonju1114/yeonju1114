# Role: Render design v4.0 mockups (ending and endless, war medal shop, warp / garden / dark matter) to PNG; design review only
# Usage: godot --path . --resolution 1920x1080 -s res://tools/art/design_v40_sheet.gd -- --out=/tmp/v40 [--only=a|b|c]
# Author: YeonJu / Version : 1.0
extends SceneTree

const CanvasScript := preload("res://tools/art/design_v40_canvas.gd")
const SHEETS := ["a_ending", "b_medals", "c_late"]


func _initialize() -> void:
	var out := "user://concept"
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--only="):
			only = a.substr(7)
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred(out, only)


func _run(out: String, only: String) -> void:
	for s in SHEETS:
		if not only.is_empty() and not s.begins_with(only):
			continue
		var c: Control = CanvasScript.new()
		c.sheet = s
		root.add_child(c)
		for i in 4:
			await process_frame
		if not c.ready_to_draw:
			root.remove_child(c)
			c.free()
			continue
		var path := out.path_join("v40_%s.png" % s)
		root.get_texture().get_image().save_png(path)
		print("SHEET ", path)
		root.remove_child(c)
		c.free()
	quit()
