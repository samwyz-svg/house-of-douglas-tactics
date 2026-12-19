## Headless test runner. Usage:
##   godot --headless --path . --script res://tests/run_tests.gd [-- filter]
## Runs every func test_*() in every res://tests/test_*.gd file.
## Exits with code 1 if any test fails.
extends SceneTree

var failures := 0
var passed := 0
var current := ""


func _init() -> void:
	var filter := ""
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		filter = args[0]
	var files := DirAccess.get_files_at("res://tests")
	files.sort()
	for f in files:
		if not (f.begins_with("test_") and f.ends_with(".gd")):
			continue
		var script: GDScript = load("res://tests/" + f)
		var suite = script.new()
		suite.set("runner", self)
		for m in suite.get_method_list():
			var name: String = m["name"]
			if not name.begins_with("test_"):
				continue
			if filter != "" and not (f + ":" + name).contains(filter):
				continue
			current = f + ":" + name
			var before := failures
			var t0 := Time.get_ticks_msec()
			await suite.call(name)
			var ms := Time.get_ticks_msec() - t0
			if failures == before:
				passed += 1
				print("  PASS  %s (%d ms)" % [current, ms])
	print("\n%d passed, %d failed" % [passed, failures])
	quit(1 if failures > 0 else 0)


func fail(msg: String) -> void:
	failures += 1
	printerr("  FAIL  %s: %s" % [current, msg])
