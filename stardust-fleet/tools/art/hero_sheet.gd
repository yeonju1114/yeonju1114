# Role: Saves character design v3.2 identity sheets (lineup, lead cards, crew cards, faces, silhouettes) as PNG; design review only
# Usage: godot --path . --resolution 1920x1080 -s res://tools/art/hero_sheet.gd -- --out=/tmp/hero
# Author: YeonJu / Version : 1.0
extends SceneTree

const CanvasScript := preload("res://tools/art/concept_canvas.gd")
const SHEETS := ["hero_lineup", "hero_leads", "hero_crew", "hero_faces", "hero_sil"]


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
		var path := out.path_join("v32_%s.png" % s)
		img.save_png(path)
		print("SHEET ", path)
		root.remove_child(c)
		c.free()
	quit()
