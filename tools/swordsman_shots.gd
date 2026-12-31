## Pictures of the sword and pistol fighter in a points battle: beside a rifle
## team, firing, and cutting a man down. Needs a display.
##   godot --path . --script res://tools/swordsman_shots.gd -- out_dir
extends SceneTree

var inst
var dir: String


func _init() -> void:
	dir = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(dir)
	BattleChoice.skirmish = {"seed": 12, "limit": 180, "enemy_pct": 100}
	inst = load("res://scenes/battle.tscn").instantiate()
	root.add_child(inst)
	for i in 5:
		await process_frame
	await _shot("0_roster")
	var s: BattleSim = inst.sim
	var by_key := func(k): return s.roster.filter(func(i): return s.units[i].key == k)[0]
	inst._roster_panel.open()
	inst._roster_panel._picks = {by_key.call("hero_marksman"): 1, by_key.call("nco_bell"): 1, by_key.call("rifle_team"): 3, by_key.call("swordsman"): 1}
	inst._roster_panel._squads = {by_key.call("rifle_team"): by_key.call("nco_bell")}
	inst._roster_panel._refresh()
	await _shot("1_picker")
	inst._roster_panel.confirm()
	var tam: BattleSim.Unit = s.units[by_key.call("swordsman")]
	var mates: BattleSim.Unit = s.units[by_key.call("rifle_team")]
	inst._on_button("start")
	while inst._busy:
		await process_frame
	inst.set_process(false)
	# An open row of ground, with the rifles beside him and three men coming on.
	var at := Vector2i.ZERO
	for z in range(20, 76):
		for x in range(20, 70):
			var ok := true
			for dz in 4:
				for dx in 9:
					var c := Vector2i(x + dx, z + dz)
					ok = ok and s.walk.walkable(c) and s.cover_at(c).is_empty() and (s.unit_at(c) == null or s.unit_at(c) in [tam, mates])
			if ok and at == Vector2i.ZERO:
				at = Vector2i(x, z)
	_put(tam, at + Vector2i(1, 1))
	_put(mates, at + Vector2i(1, 3))
	var foes: Array = s.units.filter(func(u): return u.side == BattleSim.ENEMY and u.kind == "mob").slice(0, 3)
	for i in 3:
		_put(foes[i], at + [Vector2i(2, 0), Vector2i(5, 1), Vector2i(6, 2)][i])
		inst._figures[foes[i].id].face_now(Vector3(-1, 0, 0))
	for u in [tam, mates]:
		inst._figures[u.id].face_now(Vector3(1, 0, 0))
	inst._select(tam)
	inst._tip.text = ""
	_look(tam, 35, 8.0)
	await _shot("2_beside_rifles")
	tam.ap = 4
	inst._play(s.shoot(tam, foes[1]))
	await create_timer(0.55).timeout
	_look(tam, 20, 7.0)
	await _shot("3_pistol", 1)
	while inst._busy:
		await process_frame
	inst._play(s.strike(tam, foes[0]))
	await create_timer(0.42).timeout
	_look(tam, 20, 7.0)
	await _shot("4_sword", 1)
	while inst._busy:
		await process_frame
	await _shot("5_after")
	quit()


func _put(u: BattleSim.Unit, c: Vector2i) -> void:
	inst.sim.units[u.id].waiting = false
	u.cell = c
	inst.sim._update_crouch(u)
	inst._figures[u.id].position = inst.sim.feet(u)
	inst._figures[u.id].visible = true
	inst._pose(u)


func _look(u: BattleSim.Unit, yaw: float, dist: float) -> void:
	inst.cam.target = inst.sim.feet(u) + Vector3(1, 0.9, 0)
	inst.cam.yaw_deg = yaw
	inst.cam.pitch_deg = 14
	inst.cam.distance = dist
	inst.cam._apply()


func _shot(name: String, frames := 10) -> void:
	for i in frames:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [dir, name])
