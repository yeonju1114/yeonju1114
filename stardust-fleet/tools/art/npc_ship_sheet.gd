# Role: Saves ship design v3.3 NPC ship sketch sheets (lineup, scenes, readability) as PNG; design review only
# Usage: godot --path . --resolution 1920x1080 -s res://tools/art/npc_ship_sheet.gd -- --out=/tmp/npc
# Author: YeonJu / Version : 1.0
extends SceneTree

const CanvasScript := preload("res://tools/art/npc_ship_canvas.gd")
const SHEETS := ["npc_lineup", "npc_scenes", "npc_read"]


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
