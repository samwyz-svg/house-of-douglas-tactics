## Screenshots of missions: the setup screen, the start, from above, and after some turns
## played by the simple computer player. Needs a display.
##   godot --path . --script res://tools/mission_shots.gd -- out_dir turns mission [mission ...]
extends SceneTree

const MissionPlayer := preload("res://tools/mission_player.gd")


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(args[0])
	for key in args.slice(2):
		var options := {"seed": 1, "limit": 180, "enemy_pct": 100, "mission": key}
		BattleChoice.skirmish = options
		var menu = load("res://scenes/muster.tscn").instantiate()
		root.add_child(menu)
		await process_frame
		menu._limit = 180
		menu._pct = 100
		menu._picker.select(1 + menu.data.missions["missions"].find_custom(func(m): return m["key"] == key))
		menu._mission = key
		menu._remake()
		await _shot("%s/%s_1_setup.png" % [args[0], key])
		menu.free()
		BattleChoice.skirmish = options
		var inst = load("res://scenes/battle.tscn").instantiate()
		root.add_child(inst)
		for i in 5:
			await process_frame
		inst._apply_lineup({}, {})
		inst._roster_panel.visible = false
		MissionPlayer.man_guns(inst.sim)
		for u in inst.sim.living(BattleSim.HOUSE):
			inst._figures[u.id].position = inst.sim.feet(u)
		inst._refresh()
		await _shot("%s/%s_2_start.png" % [args[0], key])
		inst.cam.pitch_deg = 50.0
		inst.cam.distance = 75.0
		inst.cam.target = Vector3(48, 2, 48)
		await _shot("%s/%s_3_wide.png" % [args[0], key])
		inst.director.mode = BattleDirector.FOLLOW
		inst._on_button("start")
		for turn in int(args[1]):
			while inst._busy:
				await process_frame
			if inst.sim.outcome != BattleSim.ONGOING:
				break
			inst._on_button("end")
		while inst._busy:
			await process_frame
		inst.cam.distance = 45.0
		await _shot("%s/%s_4_later.png" % [args[0], key])
		inst.free()
	quit()


func _shot(path: String) -> void:
	for i in 10:
		await process_frame
	root.get_texture().get_image().save_png(path)
