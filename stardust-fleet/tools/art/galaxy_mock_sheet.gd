# Role: Saves galaxy design v3.8 sheets (galaxy, sector, system, fleet battle) as PNG; design review only
# Usage: godot --path . --resolution 1920x1080 -s res://tools/art/ui_mock_sheet.gd -- --out=/tmp/galaxy
# Author: YeonJu / Version : 1.0
extends SceneTree

const CanvasScript := preload("res://tools/art/galaxy_mock_canvas.gd")
const SHEETS := ["galaxy", "sector", "system", "battle"]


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
		var path := out.path_join("v38_galaxy_%s.png" % s)
		root.get_texture().get_image().save_png(path)
		print("SHEET ", path)
		root.remove_child(c)
		c.free()
	quit()
