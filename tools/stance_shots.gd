## Screenshots of the three stances in the Tofrek battle, with the buttons and a
## friend firing over a prone team. Needs a display.
##   godot --path . --script res://tools/stance_shots.gd -- out_dir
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
	var teams: Array = sim.living(BattleSim.HOUSE).filter(func(u): return u.members >= 3)
	var front: BattleSim.Unit = teams[0]
	var back: BattleSim.Unit = sim.living(BattleSim.HOUSE).filter(func(u): return u != front and u.members > 1)[0]
	# Open ground near the camp, one team behind the other.
	var spot := Vector2i(-1, -1)
	var middle: Vector3 = inst._camp_middle()
	var cells: Array = range(sim.walk.w * sim.walk.h).map(func(i): return sim.walk.cell_of(i))
	cells.sort_custom(func(a, b): return Vector2(a).distance_to(Vector2(middle.x, middle.z)) < Vector2(b).distance_to(Vector2(middle.x, middle.z)))
	for c in cells:
		if range(-3, 6).all(func(dx): return range(-2, 3).all(func(dz):
				var n: Vector2i = c + Vector2i(dx, dz)
				return sim.walk.walkable(n) and sim.cover_at(n).is_empty() and sim.unit_at(n) in [null, front, back])):
			spot = c
			break
	for pair in [[front, spot], [back, spot + Vector2i(4, 0)]]:
		pair[0].cell = pair[1]
		sim._update_crouch(pair[0])
		inst._figures[pair[0].id].position = sim.feet(pair[0])
		inst._figures[pair[0].id].face_now(Vector3(-1, 0, 0))
		inst._pose(pair[0])
	inst._select(front)
	inst.cam.target = sim.feet(front) + Vector3(1.5, 0, 0)
	inst.cam.distance = 9.0
	Input.warp_mouse(Vector2(700, 200))
	await _shot(out + "/1_standing.png")
	inst._on_stance(BattleSim.KNEEL)
	await _idle()
	await _shot(out + "/2_kneeling.png")
	inst._on_stance(BattleSim.PRONE)
	await _idle()
	inst._stance_hint(BattleSim.PRONE)
	await _shot(out + "/3_prone.png")
	inst._figures[back.id].aim(Vector3(-1, 0, 0), 5.0)
	inst._select(back)
	await _shot(out + "/4_firing_over.png")
	quit()


func _idle() -> void:
	while inst._busy:
		await process_frame


func _shot(path: String) -> void:
	for i in 40:
		await process_frame
	root.get_texture().get_image().save_png(path)
