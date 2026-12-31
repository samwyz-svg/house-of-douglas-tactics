## Fires a few rounds in the battle scene and saves a screenshot mid-effect,
## to check muzzle flash, smoke, tracers, impact dust and move dust.
##   godot --path . --script res://tools/fx_shots.gd -- out.png
extends SceneTree


func _init() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	var inst = load("res://scenes/battle.tscn").instantiate()
	root.add_child(inst)
	for i in 10:
		await process_frame
	var fx: BattleFx = inst.fx
	var cam: OrbitCamera = inst.cam
	cam.target = Vector3(15, 2, 50)
	cam.yaw_deg = 90.0
	cam.pitch_deg = 28.0
	cam.distance = 24.0
	var house := [Vector3(26, 3.3, 45), Vector3(24, 3.3, 56), Vector3(15, 3.3, 52)]
	for k in 3:
		var a: Vector3 = house[k]
		var b := Vector3(4 + k * 3, 2.1, 47 + k * 4)
		fx.muzzle(a, b, false)
		fx.tracer(a, b, true)
		var e := Vector3(6 + k * 2, 3.3, 44 + k * 5)
		fx.muzzle(e, a, true)
	fx.puff(Vector3(20, 2, 50), true)
	await create_timer(0.25).timeout

	root.get_texture().get_image().save_png(out)
	await create_timer(1.2).timeout
	root.get_texture().get_image().save_png(out.replace(".png", "_later.png"))
	quit()
