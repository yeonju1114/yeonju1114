# Role: Render design v4.1 crew roster mockups (grade ladder, heroes, legends and myths, common crew) to PNG; design review only
# Usage: godot --path . --resolution 1280x720 -s res://tools/art/design_v41_sheet.gd -- --out=/tmp/v41 [--only=a|b|c|d]
# Author: YeonJu / Version : 1.0
extends SceneTree

const CanvasScript := preload("res://tools/art/design_v41_canvas.gd")
const SHEETS := ["a_grades", "b_heroes", "c_legends", "d_common"]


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
		for i in 6:
			await process_frame
		var path := out.path_join("v41_%s.png" % s)
		root.get_texture().get_image().save_png(path)
		print("SHEET ", path)
		root.remove_child(c)
		c.free()
	quit()
