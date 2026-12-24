## Screenshots of the medic and the pistols at Tofrek: the squad screen, the medic
## at work and a pistol shot with a comrade behind the target. Needs a display.
##   godot --path . --script res://tools/medic_shots.gd -- out_dir
extends SceneTree

var inst
var sim: BattleSim


func _init() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	inst = load("res://scenes/battle.tscn").instantiate()
	root.add_child(inst)
	for i in 5:
		await process_frame
	sim = inst.sim
	sim.budget = 0
	var medic := _unit("medic")
	var bell := _unit("nco_bell")
	var team := _unit("rifle_team")
	var officer := _unit("hero_marksman")
	inst._apply_lineup({medic.id: 1, bell.id: 1, team.id: 4, officer.id: 1}, {})
	inst._open_roster()
	await _shot(out + "/1_squad_screen.png")
	inst._roster_panel.visible = false
	for spot in [[medic, Vector2i(33, 54)], [team, Vector2i(34, 53)], [bell, Vector2i(32, 53)], [officer, Vector2i(30, 57)]]:
		spot[0].cell = sim._free_cell_near(spot[1])
		inst._figures[spot[0].id].position = sim.feet(spot[0])
	inst._on_button("start")
	await _done()
	# Bell down, the rifle team short of a man and hurt.
	team.hp = 230
	inst._set_label(team, team.hp)
	sim._wound(bell, 999, sim.units[sim.bands[0].members[0]])
	inst._fall(bell.id)
	for i in 60:
		await process_frame
	inst._select(medic)
	inst.cam.target = sim.feet(medic)
	inst.cam.distance = 9.0
	inst._aiming = "save_life"
	for i in 5:
		await process_frame
	Input.warp_mouse(inst.cam.unproject_position(sim.feet(bell) + Vector3(0, 0.5, 0)))
	await _shot(out + "/2_save_a_life.png")
	inst._use_ability("save_life", bell)
	await create_timer(1.6).timeout
	root.get_texture().get_image().save_png(out + "/3_saved.png")
	await _done()
	inst._use_ability("patch_up", team)
	await create_timer(1.6).timeout
	root.get_texture().get_image().save_png(out + "/4_patched.png")
	await _done()
	# A spearman between the Officer and the rifle team.
	var foe: BattleSim.Unit = sim.units[sim.bands[0].members[1]]
	foe.waiting = false
	foe.cell = sim._free_cell_near(Vector2i(32, 55))
	inst._figures[foe.id].position = sim.feet(foe)
	inst._figures[foe.id].visible = true
	inst._select(officer)
	inst.cam.target = sim.feet(foe)
	for i in 5:
		await process_frame
	Input.warp_mouse(inst.cam.unproject_position(sim.aim_point(foe)))
	await _shot(out + "/5_rifle_warning.png")
	inst._on_button("switch")
	await _shot(out + "/6_pistol_no_warning.png")
	inst.director.mode = BattleDirector.MANUAL
	inst._play(sim.shoot(officer, foe))
	await create_timer(0.36).timeout
	root.get_texture().get_image().save_png(out + "/7_pistol_shot.png")
	quit()


func _unit(key: String) -> BattleSim.Unit:
	for id in sim.roster:
		if sim.units[id].key == key:
			return sim.units[id]
	return null


func _done() -> void:
	while inst._busy:
		await process_frame


func _shot(path: String) -> void:
	for i in 12:
		await process_frame
	root.get_texture().get_image().save_png(path)
