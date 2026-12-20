## Close-up of one House rifleman and a three-man team, for art review.
##   godot --path . --rendering-driver opengl3 --script res://tools/team_shot.gd -- out_prefix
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
	e.ambient_light_color = Color(0.45, 0.42, 0.38)
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	w.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, -40, 0)
	sun.light_color = Color(1.0, 0.92, 0.8)
	sun.light_energy = 0.9
	sun.shadow_enabled = true
	w.add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 40)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color("9c8460")
	ground.material_override = gm
	w.add_child(ground)
	var cam := Camera3D.new()
	w.add_child(cam)
	# One man, close.
	var one := _man(w, Vector3(0, 0, 0), Vector3(1, 0, 0.35), false, 0.0)
	cam.fov = 35
	cam.position = Vector3(2.6, 1.35, 2.4)
	cam.look_at(Vector3(0.1, 0.95, 0))
	await _snap(prefix + "_rifleman_close.png")
	cam.position = Vector3(-0.2, 1.05, 3.9)
	cam.look_at(Vector3(0.1, 0.9, 0))
	await _snap(prefix + "_rifleman_side.png")
	one.queue_free()
	# Team of three: two standing, one kneeling, facing the same way.
	_man(w, Vector3(-1.5, 0, -0.4), Vector3(1, 0, 0.3), false, 0.0)
	_man(w, Vector3(0, 0, 0.6), Vector3(1, 0, 0.3), true, 0.15)
	_man(w, Vector3(1.5, 0, -0.2), Vector3(1, 0, 0.3), false, 0.3)
	cam.fov = 40
	cam.position = Vector3(3.0, 2.0, 6.0)
	cam.look_at(Vector3(0, 0.8, 0.1))
	await _snap(prefix + "_team_of_three.png")
	quit()


func _man(w: Node3D, at: Vector3, face: Vector3, kneel: bool, t: float) -> UnitFigure:
	var f := UnitFigure.new()
	w.add_child(f)
	f.position = at
	f.setup("house_rifleman")
	f.hold("express_mk1")   # stand-in: the Martini-Henry model
	f.set_crouch(kneel)
	f.face_now(face)
	f.anim.seek(t, true)
	f.anim.pause()   # hold the pose for a still
	return f


func _snap(path: String) -> void:
	for i in 3:
		await process_frame
	await create_timer(0.3).timeout
	root.get_texture().get_image().save_png(path)
