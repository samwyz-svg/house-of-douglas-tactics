## Lines up every unit figure with its weapon for a close check of holds and
## clips. Needs a display (xvfb-run).
##   godot --path . --rendering-driver opengl3 --script res://tools/figure_sheet.gd -- out.png [clip] [time]
extends SceneTree


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var clip := args[1] if args.size() > 1 else "Idle"
	var at := float(args[2]) if args.size() > 2 else 0.0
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
	sun.rotation_degrees = Vector3(-50, -30, 0)
	w.add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(30, 10)
	ground.mesh = pm
	w.add_child(ground)
	var list := [["house_officer", "express_mk3", false], ["house_rifleman", "express_mk1", false], ["house_rifleman", "express_mk1", true],
		["enemy_spear", "spear", false], ["enemy_spear", "sword", false], ["enemy_rifle", "remington_rolling_block", false],
		["enemy_rider", "sword", false], ["enemy_rider", "rider_spear", true]]
	var x := -8.0
	for e in list:
		var f := UnitFigure.new()
		w.add_child(f)
		f.position = Vector3(x, 0, 0)
		f.setup(e[0], e[1] == "rider_spear")
		f.hold(e[1])
		if e[0] == "enemy_spear":
			f.carry_shield()
		if e[0] == "house_rifleman" and e[2]:
			f.set_crouch(true)
		f.face_now(Vector3(0.6, 0, 1))
		if f.anim != null and args.size() > 4:
			f.anim.seek(float(args[4]), true)
		if clip != "Idle":
			f.set_moving(1.42 if clip == "Walk" else 2.6)
		x += 2.2 if not e[2] or e[1] != "rider_spear" else 3.0
	var h := UnitFigure.new()
	w.add_child(h)
	h.setup("horse")
	h.position = Vector3(x + 1.0, 0, 0)
	h.face_now(Vector3(1, 0, 0.3))
	var cam := Camera3D.new()
	cam.position = Vector3(float(args[3]) if args.size() > 3 else 0.0, 1.6, 4.5 if args.size() > 3 else 11.0)
	cam.rotation_degrees = Vector3(-8, 0, 0)
	cam.fov = 70
	w.add_child(cam)
	for i in 3:
		await process_frame
	if at > 0.0:
		await create_timer(at).timeout
	await create_timer(0.3).timeout
	root.get_texture().get_image().save_png(args[0])
	quit()
