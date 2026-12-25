## Pictures of how the enemy's bands behave under fire: gone to ground, turning
## round, and a man who was shamming; and of the squad screen with five-man rifle
## teams. Needs a display (xvfb-run).
##   godot --path . --script res://tools/morale_shots.gd -- out_dir
extends SceneTree

var inst
var dir: String


func _init() -> void:
	dir = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(dir)
	BattleChoice.skirmish = {"seed": 3, "limit": 180, "enemy_pct": 100}
	inst = load("res://scenes/battle.tscn").instantiate()
	root.add_child(inst)
	for i in 5:
		await process_frame
	var s: BattleSim = inst.sim
	inst._roster_panel.open()
	await _shot("1_squads")
	inst._roster_panel.confirm()
	inst._on_button("start")
	while inst._busy:
		await process_frame
	inst.set_process(false)
	var rifles: BattleSim.Unit = s.units.filter(func(u): return u.key == "rifle_team" and u.active())[0]
	var bands: Array = s.bands.filter(func(b): return b.key == "mahdist_veteran_mob").slice(0, 1) + s.bands.filter(func(b): return b.key == "mahdist_spear_mob").slice(0, 1)
	var at := _open_ground(s)
	_put(rifles, at + Vector2i(1, 2))
	for i in 2:
		var men: Array = bands[i].members.map(func(id): return s.units[id])
		for k in men.size():
			if k < (7 if i == 0 else 3):
				_put(men[k], at + Vector2i(7 + k % 3 + i * 3, k / 3 + i))
			else:
				men[k].alive = false
				men[k].waiting = false
		bands[i].enter_turn = 0
	for id in bands[0].members.slice(0, 5):
		inst._play(s.add_suppression(s.units[id], 999))
		while inst._busy:
			await process_frame
	bands[1].broken = true
	bands[1].broke_turn = s.turn - 1
	while not s.will_regroup(bands[1]):
		s.seed_value += 1
	inst._figures[rifles.id].face_now(Vector3(1, 0, 0))
	inst._select(rifles)
	inst._refresh()
	inst._tip.text = inst._enemy_text(s.units[bands[0].members[0]])
	inst._tip.position = Vector2(1050, 330)
	inst._tip.visible = true
	_look(at + Vector2i(6, 2), 14.0)
	await create_timer(1.0).timeout
	await _shot("2_ground_and_regroup")
	var x: BattleSim.Unit = s.units[bands[0].members[6]]
	for id in bands[0].members.slice(0, 6):
		s.units[id].waiting = true
		inst._figures[id].visible = false
	_put(x, at + Vector2i(3, 3))
	inst._play(s._wound(x, 999, rifles))
	x.shamming = true
	await create_timer(2.5).timeout
	rifles.ap = 4
	_look(at + Vector2i(3, 2), 8.0)
	await _shot("3_fallen")
	inst._play(s.move_to(rifles, at + Vector2i(5, 2)))
	for i in 5:
		await create_timer(0.45).timeout
		_look(at + Vector2i(3, 2), 8.0)
		await _shot("4_sham_%d" % i)
	while inst._busy:
		await process_frame
	quit()


## Somewhere flat and clear, 16 m by 6.
func _open_ground(s: BattleSim) -> Vector2i:
	for z in range(20, 76):
		for x in range(14, 66):
			var ok := true
			for dz in 6:
				for dx in 16:
					var c := Vector2i(x + dx, z + dz)
					ok = ok and s.walk.walkable(c) and s.cover_at(c).is_empty() and s.unit_at(c) == null
			if ok:
				return Vector2i(x, z)
	return Vector2i(30, 30)


func _put(u: BattleSim.Unit, c: Vector2i) -> void:
	u.waiting = false
	u.cell = c
	inst.sim._update_crouch(u)
	inst._figures[u.id].position = inst.sim.feet(u)
	inst._figures[u.id].visible = true


func _look(c: Vector2i, distance: float) -> void:
	inst.cam.target = inst.sim.walk.world_pos(c)
	inst.cam.distance = distance
	inst.cam.pitch_deg = 30.0


func _shot(name: String) -> void:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [dir, name])
