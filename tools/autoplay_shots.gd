## Plays a few turns in the real battle scene and saves screenshots, to check
## the scene end to end. Needs a display (xvfb-run).
##   godot --path . --script res://tools/autoplay_shots.gd -- out_prefix [turns] [camera distance]
extends SceneTree


func _init() -> void:
	var prefix: String = OS.get_cmdline_user_args()[0]
	var inst = load("res://scenes/battle.tscn").instantiate()
	root.add_child(inst)
	for i in 10:
		await process_frame
	var sim: BattleSim = inst.sim
	if OS.get_cmdline_user_args().size() > 2:       # near the ground, to see the men move
		inst.cam.distance = float(OS.get_cmdline_user_args()[2])
		inst.cam.pitch_deg = 24.0
	if sim.deploying:
		inst._on_button("start")      # keep the scripted start positions
		while inst._busy:
			await process_frame
	for turn in int(OS.get_cmdline_user_args()[1]) if OS.get_cmdline_user_args().size() > 1 else 4:
		for u in sim.living(BattleSim.HOUSE):
			var guard := 0
			while u.ap > 0 and guard < 6 and sim.outcome == BattleSim.ONGOING:
				guard += 1
				var t: BattleSim.Unit = null
				for e in sim.living(BattleSim.ENEMY):
					if sim.can_see(u, e) and (t == null or sim.distance_m(u, e) < sim.distance_m(u, t)):
						t = e
				var ev: Array = []
				if u.weapon()["mag"] <= 0:
					ev = sim.reload(u)
				elif t != null:
					ev = sim.shoot(u, t)
				if ev.is_empty():
					break
				inst._select(u)
				await inst._play(ev)
		root.get_texture().get_image().save_png("%s_turn%d_house.png" % [prefix, turn + 1])
		if sim.outcome != BattleSim.ONGOING:
			break
		inst._on_button("end")
		while inst._busy:
			await process_frame
		for i in 5:
			await process_frame
		root.get_texture().get_image().save_png("%s_turn%d_enemy.png" % [prefix, turn + 1])
		if sim.outcome != BattleSim.ONGOING:
			break
	for i in 5:
		await process_frame
	root.get_texture().get_image().save_png("%s_final.png" % prefix)
	print("autoplay done: turn %d outcome %d" % [sim.turn, sim.outcome])
	quit()
