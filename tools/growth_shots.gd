## Pictures of the camp's training sheets, the squad screen, and a Spats team using
## birdshot and pepper balls. Needs a display. Overwrites the saved campaign.
##   godot --path . --script res://tools/growth_shots.gd -- out_dir
extends SceneTree

var dir: String


func _init() -> void:
	dir = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(dir)
	await process_frame
	var c := Campaign.start(GameData.load_all(), 12)
	c.s["battle"] = 1
	for p in c.s["people"]:
		p["xp"] = 25 if p["id"] % 3 == 0 else 10
	for key in ["nco_bell", "nco_pike"]:
		c.holder(key)["xp"] = 25
	c.learn(c.holder("nco_bell"), "steady_shot")
	c.learn(c.holder("nco_pike"), "birdshot")
	c.learn(c.holder("nco_pike"), "pepper_balls")
	var gunner: Dictionary = c.people("man").filter(func(p): return p["job"] == "spats_team")[0]
	gunner["xp"] = 34
	BattleChoice.campaign = c
	change_scene_to_file("res://scenes/camp.tscn")
	await _shot("0_camp")
	for p in [c.holder("nco_bell"), gunner]:
		current_scene._open_sheet(p["id"])
		await _shot("1_" + p["job"])
	c.train_the_rest()
	c.s["battle"] = 0
	current_scene._go()
	await _wait(8)
	await _shot("2_squads")
	var battle := current_scene
	var s: BattleSim = battle.sim
	var by_key := func(k): return s.roster.filter(func(i): return s.units[i].key == k)[0]
	var pike: int = by_key.call("nco_pike")
	var team: int = by_key.call("spats_team")
	s.budget = 0
	battle._roster_panel._picks = {pike: 1, team: 2}
	battle._roster_panel._squads = {team: pike}
	battle._roster_panel._refresh()
	battle._roster_panel.confirm()
	battle._on_button("start")
	while battle._busy:
		await process_frame
	battle.set_process(false)
	var gun: BattleSim.Unit = s.units[team]
	var foes: Array = s.bands[0].members.map(func(id): return s.units[id])
	_face_off(s, s.units[pike], gun, foes)
	for u in [gun, s.units[pike]] + foes:
		battle._figures[u.id].position = s.feet(u)
		battle._figures[u.id].visible = true
		battle._figures[u.id].face_now(Vector3(0, 0, 1 if u in foes else -1))
	s.momentum = s.momentum_max()
	battle._select(s.units[pike])
	_look(gun, 35, 16.0)
	await _shot("3_buttons")
	battle._select(gun)
	gun.ap = 4
	battle._play(s.use_ability(gun, "birdshot", foes[0]))
	await create_timer(0.7).timeout
	_look(gun, 35, 14.0)
	await _shot("4_birdshot", 1)
	while battle._busy:
		await process_frame
	battle._play(s.use_ability(gun, "pepper_balls", foes.filter(func(f): return f.active())[0]))
	await create_timer(1.9).timeout
	_look(gun, 35, 14.0)
	await _shot("5_pepper", 1)
	quit()


## Puts the gun 8 m from a band on open ground, with Pike beside it.
func _face_off(s: BattleSim, pike: BattleSim.Unit, gun: BattleSim.Unit, foes: Array) -> void:
	for x in range(30, 70, 4):
		for z in range(34, 76, 4):
			gun.cell = Vector2i(x, z)
			pike.cell = gun.cell + Vector2i(2, 0)
			if not s.walk.walkable(gun.cell) or not s.walk.walkable(pike.cell):
				continue
			for f in foes:
				f.waiting = true
				f.cell = s._free_cell_near(gun.cell + Vector2i(0, -8))
				f.waiting = false
			if foes.all(func(f): return s.can_see(gun, f)):
				return


func _look(u: BattleSim.Unit, yaw: float, dist: float) -> void:
	current_scene.cam.target = current_scene.sim.feet(u) + Vector3(1, 0.9, 0)
	current_scene.cam.yaw_deg = yaw
	current_scene.cam.pitch_deg = 14
	current_scene.cam.distance = dist
	current_scene.cam._apply()


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _shot(name: String, frames := 6) -> void:
	await _wait(frames)
	root.get_texture().get_image().save_png("%s/%s.png" % [dir, name])
