## Screenshots of the campaign map: the start, a route, some days on the road, the whole
## map and going thirsty. Needs a display. Overwrites the saved journey.
##   godot --fixed-fps 60 --path . --script res://tools/world_map_shots.gd -- out_dir
extends SceneTree

var out := ""


func _init() -> void:
	out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	await process_frame
	change_scene_to_file("res://scenes/muster.tscn")
	await _shot("0_main")
	Journey.fresh(GameData.load_all(), 5)
	change_scene_to_file("res://scenes/world_map.tscn")
	await _shot("1_start")
	var map := current_scene
	map._go_to(map.journey.place_at("sinkat"))
	await _shot("2_route")
	map.camera.distance = 11.0
	map.camera.pitch_deg = 32.0
	await _shot("3_close")
	map.camera.distance = 38.0
	map.camera.pitch_deg = 50.0
	map.camera.pitch_deg = 24.0
	map.camera.distance = 16.0
	map.camera.target = map._places["suakin"]["node"].position + Vector3(2, 0, 0)
	await _shot("3b_harbour")
	map.camera.pitch_deg = 38.0
	map.camera.distance = 20.0
	map.camera.target = map._places["tokar"]["node"].position
	await _shot("3c_tokar")
	map.camera.distance = 38.0
	map.camera.pitch_deg = 50.0
	for i in 3:
		await map._end_day()
	await _shot("4_march")
	map.camera.distance = 105.0
	map.camera.pitch_deg = 62.0
	map.camera.target = Vector3(75, 0, 45)
	await _shot("5_whole")
	map.journey.s["at"] = [150, 120]
	map.journey.s["water"] = 0
	map.journey.s["strain"] = 4
	map.journey.clear_goal()
	map._refresh()
	map.camera.distance = 45.0
	map.camera.target = map.piece.position
	await _shot("6_thirst")
	quit()


func _shot(name: String) -> void:
	# Undrawn frames are quick; the picture needs only the last few. Run with --fixed-fps 60.
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
	RenderingServer.render_loop_enabled = false
