## The Ottawa Scouts' kit close up: at the ready, seen from behind, shield up, and the
## models by themselves. Needs a display.
##   xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/scout_shots.gd -- out.png
extends SceneTree


func _init() -> void:
	var w := Node3D.new()
	root.add_child(w)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("b8b0a0")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.6, 0.6)
	w.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, -25, 0)
	sun.shadow_enabled = true
	w.add_child(sun)
	var x := -2.4
	for pose in [["dsl_cx", false, Vector3(-0.8, 0, 1)], ["dsl_cx", false, Vector3(-0.5, 0, -1)], ["dsl_cx", true, Vector3(-0.2, 0, 1)], ["dsl_cx", true, Vector3(1, 0, 0.3)]]:
		var f := UnitFigure.new()
		w.add_child(f)
		f.position = Vector3(x, 0, 0)
		f.setup("house_rifleman", false, "house_head_08")
		f.add_scout_kit()
		f.scout_arms(pose[0], pose[1], true)
		f.face_now(pose[2])
		x += 1.1
	var y := 1.6
	for m in ["hand_axe", "leather_shield", "maple_patch"]:
		var n: Node3D = load("res://art/units/%s.glb" % m).instantiate()
		w.add_child(n)
		n.position = Vector3(2.0, y, 0)
		n.scale = Vector3.ONE * {"hand_axe": 1.2, "leather_shield": 1.0, "maple_patch": 6.0}[m]
		y -= 0.65
	var cam := Camera3D.new()
	cam.position = Vector3(-0.3, 1.2, 4.0)
	cam.rotation_degrees = Vector3(-4, 0, 0)
	cam.fov = 42
	w.add_child(cam)
	await create_timer(0.8).timeout
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	quit()
