## Screenshots of the pre-battle deployment phase in the real battle scene.
## Needs a display (xvfb-run).
##   godot --path . --rendering-driver opengl3 --script res://tools/deploy_shots.gd -- out_dir
extends SceneTree


func _init() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	var inst = load("res://scenes/battle.tscn").instantiate()
	root.add_child(inst)
	for i in 10:
		await process_frame
	inst._close_roster()
	var sim: BattleSim = inst.sim
	var cam: OrbitCamera = inst.cam
	cam.target = Vector3(30, 2, 55)
	cam.yaw_deg = -20.0
	cam.pitch_deg = 62.0
	cam.distance = 52.0
	var rifleman := _unit(sim, "hero_rifleman")
	inst._select(rifleman)
	await _shot(out + "/deploy_1_start.png")
	# Redeploy: rifleman and Spats team to the west hedge, marksman to the parapet corner.
	_place(inst, sim, rifleman, Vector2i(24, 58))
	_place(inst, sim, _unit(sim, "spats_team"), Vector2i(24, 50))
	_place(inst, sim, _unit(sim, "hero_marksman"), Vector2i(25, 44))
	inst._select(_unit(sim, "fire_team"))
	_place(inst, sim, _unit(sim, "fire_team"), Vector2i(19, 54))
	await _shot(out + "/deploy_2_placed_fire_team_ring.png")
	cam.distance = 30.0
	cam.pitch_deg = 48.0
	cam.target = Vector3(22, 1, 54)
	await _shot(out + "/deploy_3_close.png")
	inst._on_button("start")
	while inst._busy:
		await process_frame
	await _shot(out + "/deploy_4_battle_started.png")
	inst._on_button("end")
	while inst._busy:
		await process_frame
	cam.distance = 60.0
	cam.pitch_deg = 58.0
	cam.target = Vector3(22, 2, 52)
	await _shot(out + "/deploy_5_enemy_turn1.png")
	print("deploy shots done: turn %d deploying %s" % [sim.turn, sim.deploying])
	quit()


func _unit(sim: BattleSim, key: String) -> BattleSim.Unit:
	for u in sim.living(BattleSim.HOUSE):
		if u.key == key:
			return u
	return null


func _place(inst, sim: BattleSim, u: BattleSim.Unit, near: Vector2i) -> void:
	var best := Vector2i(-1, -1)
	for c in sim.deploy_cells(u):
		if sim.unit_at(c) == null and (best.x < 0 or Vector2(c - near).length() < Vector2(best - near).length()):
			best = c
	inst._select(u)
	inst._deploy_click({"cell": best})
	print("%s -> %s" % [u.name, best])


func _shot(path: String) -> void:
	for i in 20:
		await process_frame
	root.get_texture().get_image().save_png(path)
