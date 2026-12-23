## Screenshots of the setup screen and generated battles. Needs a display.
##   godot --path . --script res://tools/skirmish_shots.gd -- out_dir seed [seed ...]
extends SceneTree


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(args[0])
	for a in args.slice(1):
		var options := {"seed": int(a), "limit": 160, "enemy_pct": 100}
		BattleChoice.skirmish = options
		var menu = load("res://scenes/muster.tscn").instantiate()
		root.add_child(menu)
		await process_frame
		menu._set_limit(160)
		menu._set_pct(100)
		await _shot("%s/%s_1_setup.png" % [args[0], a])
		menu.free()
		BattleChoice.skirmish = options
		var inst = load("res://scenes/battle.tscn").instantiate()
		root.add_child(inst)
		for i in 5:
			await process_frame
		inst._roster_panel.visible = false
		var cam: OrbitCamera = inst.cam
		await _shot("%s/%s_2_start.png" % [args[0], a])
		cam.pitch_deg = 58.0
		cam.distance = 95.0
		cam.target = Vector3(48, 2, 48)
		await _shot("%s/%s_3_wide.png" % [args[0], a])
		inst._on_button("start")
		for turn in 2:
			while inst._busy:
				await process_frame
			inst._on_button("end")
		while inst._busy:
			await process_frame
		cam.distance = 45.0
		cam.target = inst._camp_middle()
		await _shot("%s/%s_4_turn3.png" % [args[0], a])
		inst.free()
	quit()


func _shot(path: String) -> void:
	for i in 12:
		await process_frame
	root.get_texture().get_image().save_png(path)
