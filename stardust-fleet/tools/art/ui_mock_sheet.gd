# Role: Saves UI mockup sheets (crew list, summon, summon result, item popup, gear pick) as PNG; design review only
# Usage: godot --path . --resolution 1920x1080 -s res://tools/art/ui_mock_sheet.gd -- --out=/tmp/ui
# Author: YeonJu / Version : 1.0
extends SceneTree

const CanvasScript := preload("res://tools/art/ui_mock_canvas.gd")
const SHEETS := ["ui_crew_list", "ui_summon", "ui_summon_result", "ui_item_popup", "ui_gear"]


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
		var path := out.path_join("v35_%s.png" % s)
		root.get_texture().get_image().save_png(path)
		print("SHEET ", path)
		root.remove_child(c)
		c.free()
	quit()
