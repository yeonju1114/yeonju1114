# Role: Saves design v3.9 review sheets (extras, parts, economy, onboarding, save flow) as PNG; design review only
# Usage: godot --path . --resolution 1920x1080 -s res://tools/art/design_v39_sheet.gd -- --out=/tmp/v39 [--only=a]
# Author: YeonJu / Version : 1.0
extends SceneTree

const CanvasScript := preload("res://tools/art/design_v39_canvas.gd")
const SHEETS := ["a_extras", "b_parts", "c_economy", "d_onboarding", "e_save"]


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
		var path := out.path_join("v39_%s.png" % s)
		root.get_texture().get_image().save_png(path)
		print("SHEET ", path)
		root.remove_child(c)
		c.free()
	quit()
