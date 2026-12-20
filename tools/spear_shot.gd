## Spear lengths for review: Beja spearman (2.2 m thrusting spear), Beja with
## a throwing spear (1.6 m), Baggara rider (2.9 m shalazieh), and a 1.8 m man.
##   godot --path . --rendering-driver opengl3 --script res://tools/spear_shot.gd -- out.png
extends SceneTree

func _init() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	await process_frame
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
	var list := [["enemy_spear", "spear", false, -2.4], ["enemy_spear", "throwing_spear", false, -1.0], ["enemy_rider", "rider_spear", true, 1.4]]
	for it in list:
		var f := UnitFigure.new()
		w.add_child(f)
		f.setup(it[0], it[2])
		f.hold(it[1])
		f.position = Vector3(it[3], 0, 0)
		f.face_now(Vector3(0.35, 0, 1))
		f.anim.seek(0.0, true)
		f.anim.pause()
	var cam := Camera3D.new()
	w.add_child(cam)
	cam.current = true
	cam.fov = 40
	cam.position = Vector3(-0.3, 1.8, 7.5)
	cam.look_at(Vector3(-0.3, 1.3, 0))
	for i in 12:
		await process_frame
	await create_timer(1.0).timeout
	root.get_texture().get_image().save_png(out)
	quit()
