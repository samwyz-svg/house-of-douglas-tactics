## Renders the v4 infantryman as a portrait, plain and through the oil-paint filter.
##   godot --path . --rendering-driver opengl3 --script res://tools/portrait_test.gd -- out_dir
extends SceneTree

func _init() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	await process_frame
	var world := Node3D.new(); root.add_child(world)
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.16, 0.13, 0.10)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.45, 0.40, 0.34)
	env.environment.ambient_light_energy = 0.6
	world.add_child(env)
	var key := DirectionalLight3D.new(); key.light_color = Color(1.0, 0.86, 0.66); key.light_energy = 1.6
	key.rotation_degrees = Vector3(-14, -40, 0); key.shadow_enabled = true; world.add_child(key)
	var rim := DirectionalLight3D.new(); rim.light_color = Color(0.55, 0.6, 0.7); rim.light_energy = 0.5
	rim.rotation_degrees = Vector3(-10, 150, 0); world.add_child(rim)
	var man: Node3D = (load("res://art/models/infantry_kit_v4/House_Douglas_Infantryman_v4_Anim.glb") as PackedScene).instantiate()
	man.rotation_degrees.y = 180 + 25; world.add_child(man)
	var ap := _find_anim(man)
	if ap:
		ap.play("Idle")
	var cam := Camera3D.new(); cam.fov = 22; world.add_child(cam)
	cam.position = Vector3(0.5, 1.6, 2.9); cam.look_at(Vector3(0, 1.4, 0))
	var quad := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(1, 1); quad.mesh = qm
	var mat := ShaderMaterial.new(); mat.shader = load("res://shaders/oil_paint.gdshader"); quad.material_override = mat
	quad.extra_cull_margin = 16384.0; quad.visible = false; cam.add_child(quad); quad.position = Vector3(0, 0, -0.5)
	for i in 20: await process_frame
	root.get_texture().get_image().save_png(out + "/portrait_plain.png")
	quad.visible = true
	for i in 6: await process_frame
	root.get_texture().get_image().save_png(out + "/portrait_oil.png")
	print("saved")
	quit()

func _find_anim(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer: return n
	for c in n.get_children():
		var a := _find_anim(c)
		if a: return a
	return null
