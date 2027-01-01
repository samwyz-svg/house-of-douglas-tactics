## Measures how fast the Tofrek battle draws with the House's present men, with
## Texans in their place, and with thirty more Texans standing in the village.
##   HouseOfDouglas.exe -- frametest
## Shows each result as it goes, writes frame_test.txt beside the game, then quits.
extends Node

const WARM_S := 3.0
const MEASURE_S := 8.0
const EXTRA := 30
const VIEWS := {"start view": 27.0, "close view": 9.0}

var _lines: Array[String] = []
var _note: Label


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var top := CanvasLayer.new()
	top.layer = 100
	add_child(top)
	_note = Label.new()
	_note.position = Vector2(20, 120)
	_note.add_theme_font_size_override("font_size", 22)
	_note.add_theme_constant_override("outline_size", 6)
	_note.add_theme_color_override("font_outline_color", Color.BLACK)
	top.add_child(_note)
	_say("Frame test, about a minute. %s, %s, window %s" % [RenderingServer.get_video_adapter_name(),
		RenderingServer.get_video_adapter_api_version(), get_window().size])
	BattleChoice.skirmish = {}
	await _run("House men as now", false, 0)
	await _run("Texans", true, 0)
	await _run("Texans + %d more" % EXTRA, true, EXTRA)
	BattleChoice.texans = false
	var path := OS.get_executable_path().get_base_dir().path_join("frame_test.txt")
	if OS.has_feature("editor"):
		path = "user://frame_test.txt"
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(_lines) + "\n")
		f.close()
	await get_tree().create_timer(3.0).timeout
	get_tree().quit()


func _run(what: String, texans: bool, extra: int) -> void:
	BattleChoice.texans = texans
	var b: Node = load("res://scenes/battle.tscn").instantiate()
	add_child(b)
	for i in 5:
		await get_tree().process_frame
	b._roster_panel.confirm()
	b._on_button("start")
	for i in extra:
		var f := UnitFigure.new()
		b.add_child(f)
		f.position = b.cam.target + Vector3((i % 10 - 4.5) * 1.1, 0, (i / 10 - 1) * 1.6)
		f.setup(UnitFigure.MERCS[i % UnitFigure.MERCS.size()])
		f.dress(i)
		f.hold("express_mk1")
	for view in VIEWS:
		b.cam.distance = VIEWS[view]
		await get_tree().create_timer(WARM_S).timeout
		var times := PackedFloat32Array()
		var last := Time.get_ticks_usec()
		var end := last + int(MEASURE_S * 1e6)
		while last < end:
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			times.append((now - last) / 1000.0)
			last = now
		times.sort()
		var sum := 0.0
		for t in times:
			sum += t
		_say("%s, %s: %.0f frames a second, slowest 1%% %.0f, %.2f M triangles, %d draw calls" % [what, view,
			1000.0 * times.size() / sum, 1000.0 / times[int(times.size() * 0.99)],
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	b.queue_free()
	await get_tree().process_frame


func _say(s: String) -> void:
	_lines.append(s)
	print(s)
	_note.text = "\n".join(_lines)
