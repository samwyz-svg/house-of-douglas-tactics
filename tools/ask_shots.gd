## Screenshots at Tofrek of asking a soldier about a shot: before, his answer, and a
## comrade in the way. Needs a display.
##   godot --path . --script res://tools/ask_shots.gd -- out_dir
extends SceneTree

var inst


func _init() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	inst = load("res://scenes/battle.tscn").instantiate()
	root.add_child(inst)
	for i in 5:
		await process_frame
	var sim: BattleSim = inst.sim
	inst._roster_panel.visible = false
	inst._on_button("start")
	await _idle()
	await inst._play(sim.end_turn())
	# The machine gun team, and one spearman set down in the open some way off.
	var gun: BattleSim.Unit = inst.sim.living(BattleSim.HOUSE).filter(func(x): return x.key == "fire_team")[0]
	var foe: BattleSim.Unit = sim.living(BattleSim.ENEMY)[0]
	var best := Vector2i(-1, -1)
	for i in sim.walk.w * sim.walk.h:
		var c := sim.walk.cell_of(i)
		if not sim.walk.walkable(c) or sim.unit_at(c) != null or not sim.cover_at(c).is_empty():
			continue
		foe.cell = c
		var off := absf(sim.distance_m(gun, foe) - 25.0)
		if off < 8.0 and (best.x < 0 or off < absf(Vector2(best - gun.cell).length() - 25.0)) and sim.can_see(gun, foe) and sim.friend_in_line(gun, foe) == null:
			best = c
	if best.x < 0:
		printerr("nowhere in sight")
		quit(1)
		return
	foe.cell = best
	inst._figures[foe.id].position = sim.feet(foe)
	inst._select(gun)
	inst.cam.target = (sim.feet(gun) + sim.feet(foe)) * 0.5
	inst.cam.distance = maxf(12.0, sim.distance_m(gun, foe) * 0.8)
	await process_frame
	await _point_at(foe)
	await _shot(out + "/1_before.png")
	inst._on_ask(true)
	await _shot(out + "/2_answer.png")
	var mate = sim.living(BattleSim.HOUSE).filter(func(x): return x != gun)[0]
	for k in range(3, 9):
		var w := Vector2i((Vector2(gun.cell).lerp(Vector2(foe.cell), k * 0.1)).round())
		if sim.walk.walkable(w) and sim.unit_at(w) == null:
			mate.cell = w
			if k >= 5:
				break
	sim._update_crouch(mate)
	inst._figures[mate.id].position = sim.feet(mate)
	inst._pose(mate)
	await _point_at(foe)
	inst._on_ask(true)
	await _shot(out + "/3_friend.png")
	quit()


func _point_at(u: BattleSim.Unit) -> void:
	for i in 3:
		await process_frame
	Input.warp_mouse(inst.cam.unproject_position(inst.sim.feet(u) + Vector3(0, 1.0, 0)))


func _idle() -> void:
	while inst._busy:
		await process_frame


func _shot(path: String) -> void:
	for i in 12:
		await process_frame
	root.get_texture().get_image().save_png(path)
