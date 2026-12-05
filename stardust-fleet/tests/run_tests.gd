# Role: Headless test runner (no external framework)
# Usage: godot --headless --path stardust-fleet -s res://tests/run_tests.gd
# Author: YeonJu / Version : 1.0
extends SceneTree


func _init() -> void:
	var passed := 0
	var failed := 0
	var dir := DirAccess.open("res://tests")
	if dir == null:
		printerr("cannot open res://tests")
		quit(2)
		return
	var files: Array[String] = []
	for f in dir.get_files():
		if f.begins_with("test_") and f.ends_with(".gd") and f != "test_base.gd":
			files.append(f)
	files.sort()
	for f in files:
		var script: GDScript = load("res://tests/" + f)
		if script == null or not script.can_instantiate():
			failed += 1
			print("FAIL  %s (script failed to load)" % f)
			continue
		var methods: Array[String] = []
		for m in script.get_script_method_list():
			if String(m["name"]).begins_with("test_"):
				methods.append(String(m["name"]))
		methods.sort()
		for name in methods:
			var inst = script.new()
			inst.call(name)
			if inst.failures.is_empty():
				passed += 1
				print("PASS  %s::%s" % [f, name])
			else:
				failed += 1
				print("FAIL  %s::%s" % [f, name])
				for msg in inst.failures:
					print("        " + msg)
	print("RESULT passed=%d failed=%d" % [passed, failed])
	if passed + failed == 0:
		print("FAIL  no tests were run")
		quit(1)
		return
	quit(1 if failed > 0 else 0)
