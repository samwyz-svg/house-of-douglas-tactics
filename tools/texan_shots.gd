## Lines up the separate-clothes men and Texans in each coat in every pose. Needs a display.
##   godot --path . --rendering-driver opengl3 --script res://tools/texan_shots.gd -- out_dir
extends SceneTree

const WHO := ["frenchman", "frenchman", "frenchman", "texan", "house_man"]


func _init() -> void:
	var dir: String = OS.get_cmdline_user_args()[0]
	root.size = Vector2i(1600, 800)
	var w := Node3D.new()
	root.add_child(w)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("b8b0a0")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.55, 0.55, 0.6)
	w.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, -30, 0)
	w.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 35
	w.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.3, 6.2), Vector3(0, 0.92, 0))
	for pose in ["idle", "back", "walk", "run", "kneel", "aim", "prone", "fall"]:
		var men: Array[UnitFigure] = []
		for i in 5:
			var f := UnitFigure.new()
			w.add_child(f)
			f.position = Vector3(-2.6 + i * 1.3, 0, 0)
			f.setup(WHO[i])
			f.dress([0, 1, 2, 0, 0][i])
			f.hold("express_mk1")
			f.face_now(Vector3(0.45, 0, -1 if pose == "back" else 1))
			men.append(f)
		await process_frame
		for f in men:
			match pose:
				"walk": f.set_moving(1.42)
				"run": f.set_moving(2.6)
				"kneel": f.set_stance(1)
				"prone": f.set_stance(2)
				"aim": f.shoot(f.global_position + Vector3(2, 1.2, 5)) if f.has_method("shoot") else null
				"fall": f.fall(Vector3(0, 0, -1))
		await create_timer(1.1 if pose != "aim" else 0.35).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [dir, pose])
		for f in men:
			f.queue_free()
		await process_frame
	quit()
