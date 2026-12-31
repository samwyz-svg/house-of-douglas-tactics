## Close checks of the two-handed rifle carry from several angles: standing,
## kneeling, running and mounted. Needs a display (xvfb-run).
##   godot --path . --rendering-driver opengl3 --script res://tools/carry_check.gd -- out_prefix
extends SceneTree


func _init() -> void:
	var prefix: String = OS.get_cmdline_user_args()[0]
	var w := Node3D.new()
	root.add_child(w)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("cdbb98")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.5, 0.47, 0.43)
	env.environment = e
	w.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, -30, 0)
	sun.light_energy = 0.9
	w.add_child(sun)
	var cam := Camera3D.new()
	w.add_child(cam)
	cam.current = true
	cam.fov = 30
	var poses := [["stand", false, false, "Idle"], ["kneel", true, false, "Idle"], ["run", false, false, "Run"], ["mounted", false, true, "Idle"]]
	for p in poses:
		var f := UnitFigure.new()
		w.add_child(f)
		f.setup("house_rifleman", p[2])
		f.hold("express_mk1")
		f.set_crouch(p[1])
		f.face_now(Vector3(0, 0, 1))
		if p[3] == "Run":
			f.anim.play("Run")
			f.anim.seek(0.15, true)
		else:
			f.anim.seek(0.0, true)
		f.anim.pause()
		var y := 1.0 - (0.34 if p[1] else 0.0) + (0.77 if p[2] else 0.0)
		var views := {"right": Vector3(-2.2, 0.25, 0.6), "front": Vector3(-0.5, 0.2, 2.3), "left": Vector3(1.8, 0.35, 1.4), "above": Vector3(-1.0, 1.4, 1.2)}
		for v in views:
			cam.position = Vector3(0, y, 0) + views[v]
			cam.look_at(Vector3(0, y, 0.15))
			for i in 3:
				await process_frame
			await create_timer(0.2).timeout
			root.get_texture().get_image().save_png("%s_%s_%s.png" % [prefix, p[0], v])
		f.queue_free()
	quit()
