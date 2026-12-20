## Screenshots of the units for before/after comparisons: the House at the
## start, then the first enemy wave closing in. Needs a display (xvfb-run).
##   godot --path . --rendering-driver opengl3 --script res://tools/unit_shots.gd -- out_prefix
extends SceneTree

var inst
var prefix: String


func _shot(name: String, target: Vector3, yaw: float, pitch: float, dist: float) -> void:
	inst.cam.target = target
	inst.cam.yaw_deg = yaw
	inst.cam.pitch_deg = pitch
	inst.cam.distance = dist
	inst.cam._apply()
	for i in 4:
		await process_frame
	await create_timer(0.6).timeout
	root.get_texture().get_image().save_png("%s_%s.png" % [prefix, name])


func _init() -> void:
	prefix = OS.get_cmdline_user_args()[0]
	inst = load("res://scenes/battle.tscn").instantiate()
	root.add_child(inst)
	for i in 10:
		await process_frame
	inst.set_process(false)   # no hover tip under the centred mouse
	inst._tip.text = ""
	await _shot("house_close", Vector3(20, 1, 55), -55, 28, 13)
	await _shot("house_start", Vector3(24, 1, 54), -35, 45, 30)
	await _shot("herd", Vector3(64, 1, 20), 20, 35, 16)
	inst._on_button("end")
	while inst._busy:
		await process_frame
	await _shot("enemy_wave", Vector3(10, 1, 50), -60, 35, 26)
	await _shot("enemy_close", Vector3(15, 1, 48), -70, 24, 10)
	await _shot("overview", Vector3(32, 2, 54), -35, 52, 40)
	quit()
