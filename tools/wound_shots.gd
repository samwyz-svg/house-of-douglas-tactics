## Screenshots of hits on parts of the body: shields in a charging band, wounded men
## on the card and over their heads, and what the pointer says of an enemy. Needs a display.
##   godot --path . --script res://tools/wound_shots.gd -- out_dir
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
	var u: BattleSim.Unit = sim.living(BattleSim.HOUSE).filter(func(x): return x.members >= 2)[0]
	var band: BattleSim.Band = sim.bands.filter(func(b): return sim.units[b.members[-1]].key.contains("spear") or sim.units[b.members[-1]].key.contains("veteran"))[0]
	var spot := Vector2i(24, 48)
	var camp: Vector3 = inst._camp_middle()
	var cells: Array = range(sim.walk.w * sim.walk.h).map(func(i): return sim.walk.cell_of(i))
	cells.sort_custom(func(a, b): return Vector2(a).distance_to(Vector2(camp.x, camp.z)) < Vector2(b).distance_to(Vector2(camp.x, camp.z)))
	var scrub: int = data_scrub(sim)
	for c in cells:
		if range(-1, 9).all(func(dx): return range(-2, 4).all(func(dz):
				var n: Vector2i = c + Vector2i(dx, dz)
				return sim.walk.walkable(n) and sim.grid.get_mat(n.x * 2, sim.walk.floor_y[sim.walk.idx(n)], n.y * 2) != scrub and sim.cover_at(n).is_empty() and sim.unit_at(n) == null)):
			spot = c
			break
	_put(u, spot + Vector2i(8, 0), Vector3(-1, 0, 0))
	var men: Array = band.members.slice(1, 8).map(func(id): return sim.units[id])
	for i in mini(6, men.size()):
		men[i].waiting = false
		inst._figures[men[i].id].visible = true
		men[i].facing = Vector2(1, 0)
		_put(men[i], spot + Vector2i(i % 2 * 2, i - 2), Vector3(1, 0, 0))
	inst._select(u)
	inst.cam.target = sim.feet(u) + Vector3(-4.0, 0.6, 0)
	inst.cam.distance = 8.0
	await _shot(out + "/1_shields.png")
	var foe: BattleSim.Unit = men[2]
	var ev: Array = sim._wound(u, 24, foe, "leg") + sim._wound(men[4], 30, u, "arm") + [{"t": "block", "id": men[5].id}] + sim._wound(men[3], 20, u, "leg")
	inst._refresh()
	inst.director._land_later(ev, 0.0, Vector3(-1, 0, 0))
	for i in 4:
		await process_frame
	RenderingServer.force_draw()
	root.get_texture().get_image().save_png(out + "/2_hits.png")
	await _shot(out + "/3_card.png")
	print(inst._enemy_text(men[4]))
	print(inst._enemy_text(men[5]))
	Input.warp_mouse(inst.cam.unproject_position(sim.feet(men[4]) + Vector3(0, 1.1, 0)))
	await _shot(out + "/4_pointer.png")
	inst._fall(men[5].id, Vector3(-1, 0, 0))
	await create_timer(1.2).timeout
	await _shot(out + "/5_fallen.png")
	quit()


func data_scrub(sim: BattleSim) -> int:
	return int(sim.data.material_by_key.get("scrub", {"id": -1})["id"])


func _put(x: BattleSim.Unit, c: Vector2i, way: Vector3) -> void:
	x.cell = c
	inst.sim._update_crouch(x)
	inst._figures[x.id].position = inst.sim.feet(x)
	inst._figures[x.id].face_now(way)
	inst._pose(x)


func _idle() -> void:
	while inst._busy:
		await process_frame


func _shot(path: String) -> void:
	for i in 30:
		await process_frame
	root.get_texture().get_image().save_png(path)
