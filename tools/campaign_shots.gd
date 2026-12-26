## Screenshots of a whole campaign through the real screens: camp, squads, result,
## camp again, to the end. Battles are cut short, not played. Needs a display.
## Overwrites the saved campaign.
##   godot --path . --script res://tools/campaign_shots.gd -- out_dir seed
extends SceneTree


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(args[0])
	await process_frame
	BattleChoice.campaign = Campaign.start(GameData.load_all(), int(args[1]))
	change_scene_to_file("res://scenes/camp.tscn")
	await _shot(args[0] + "/0_camp.png")
	for i in BattleChoice.campaign.def["battles"].size():
		current_scene._buy("stores")
		current_scene._go()
		await _wait(8)
		var battle := current_scene
		var sim: BattleSim = battle.sim
		await _shot(args[0] + "/%d_squads.png" % (i + 1))
		battle._roster_panel.confirm()
		battle._on_button("start")
		while battle._busy:
			await process_frame
		var foe: BattleSim.Unit = sim.units[sim.bands[0].members[0]]
		var down := sim.living(BattleSim.HOUSE)
		for u in down.slice(0, down.size() if i == 1 else 2):
			sim._wound(u, 9999, foe)
		sim.outcome = BattleSim.LOST if i == 1 else BattleSim.WON
		battle._refresh()
		battle._show_end()
		await _shot(args[0] + "/%d_result.png" % (i + 1))
		battle._to_muster()
		await _shot(args[0] + "/%d_camp.png" % (i + 1))
		if current_scene.campaign.over():
			break
	quit()


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _shot(path: String) -> void:
	await _wait(6)
	root.get_texture().get_image().save_png(path)
