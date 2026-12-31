## Pictures of the camp's weapons page and of a rifle team with Burst. Needs a
## display. Overwrites the saved campaign.
##   godot --path . --script res://tools/upgrade_shots.gd -- out_dir
extends SceneTree

var dir: String


func _init() -> void:
	dir = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(dir)
	await process_frame
	var c := Campaign.start(GameData.load_all(), 12)
	BattleChoice.campaign = c
	change_scene_to_file("res://scenes/camp.tscn")
	await _shot("0_camp")
	c.s["battle"] = 1
	c.s["money"] = 215
	c.fit("rifle_mk2")
	c.fit("rifle_burst")
	current_scene._open_armoury(true)
	await _shot("1_upgrades")
	c.s["battle"] = 0
	current_scene._go()
	await _wait(8)
	await _shot("2_squads")
	var battle := current_scene
	battle._roster_panel.confirm()
	battle._on_button("start")
	while battle._busy:
		await process_frame
	battle._select(battle.sim.living(BattleSim.HOUSE).filter(func(u): return u.key == "rifle_team")[0])
	await _shot("3_battle")
	quit()


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _shot(name: String) -> void:
	await _wait(6)
	root.get_texture().get_image().save_png("%s/%s.png" % [dir, name])
