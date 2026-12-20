## Close look at the DSL-CX crossbow: the model alone from two sides, and a
## scout carrying it beside a rifleman. Needs a display (xvfb-run).
##   godot --path . --rendering-driver opengl3 --script res://tools/crossbow_shot.gd -- out.png
extends SceneTree


func _init() -> void:
	var args := OS.get_cmdline_user_args()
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
	sun.shadow_enabled = true
	w.add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(30, 10)
	ground.mesh = pm
	w.add_child(ground)
	var scene: PackedScene = load("res://art/units/dsl_cx.glb")
	# Left: side view at 1:1. Right: three-quarter view from above, front toward camera.
	var a := scene.instantiate() as Node3D
	w.add_child(a)
	a.position = Vector3(-1.45, 1.55, 0)
	a.rotation_degrees = Vector3(0, 180, 0)
	var b := scene.instantiate() as Node3D
	w.add_child(b)
	b.position = Vector3(-1.45, 0.75, 0)
	b.rotation_degrees = Vector3(35, -60, 0)
	var list := [["house_rifleman", "dsl_cx"], ["house_rifleman", "express_mk1"]]
	var x := 0.1
	for e in list:
		var f := UnitFigure.new()
		w.add_child(f)
		f.position = Vector3(x, 0, 0)
		f.setup(e[0])
		f.hold(e[1])
		f.face_now(Vector3(-0.8, 0, 1))
		x += 1.1
	var cam := Camera3D.new()
	cam.position = Vector3(-0.4, 1.25, 3.3)
	cam.rotation_degrees = Vector3(-6, 0, 0)
	cam.fov = 50
	w.add_child(cam)
	for i in 3:
		await process_frame
	await create_timer(0.5).timeout
	root.get_texture().get_image().save_png(args[0])
	quit()
