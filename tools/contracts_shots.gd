## Screenshots of the contracts campaign: its pages in camp, one contract through the real
## screens, and camp again. The battle is cut short, not played. Needs a display.
## Overwrites the saved contracts campaign.
##   godot --path . --script res://tools/contracts_shots.gd -- out_dir seed
extends SceneTree


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(args[0])
	await process_frame
	change_scene_to_file("res://scenes/muster.tscn")
	await _shot(args[0] + "/0_start.png")
	BattleChoice.contracts = true
	BattleChoice.campaign = Contracts.fresh(GameData.load_all(), int(args[1]))
	change_scene_to_file("res://scenes/camp.tscn")
	await _shot(args[0] + "/1_contracts.png")
	current_scene._dig_well()
	current_scene._open_page("people")
	await _shot(args[0] + "/2_people.png")
	current_scene._hire(0)
	current_scene._open_page("contracts")
	current_scene._sign_for(0, "fair")
	await _shot(args[0] + "/3_signed.png")
	current_scene._go()
	await _wait(8)
	var battle := current_scene
	var sim: BattleSim = battle.sim
	await _shot(args[0] + "/4_squads.png")
	battle._roster_panel.confirm()
	battle._on_button("start")
	while battle._busy:
		await process_frame
	for u in sim.living(BattleSim.HOUSE).slice(0, 2):
		sim._wound(u, 9999, sim.units[sim.bands[0].members[0]])
	sim.outcome = BattleSim.WON
	battle._refresh()
	battle._show_end()
	battle._to_muster()
	await _shot(args[0] + "/5_after.png")
	current_scene._open_page("company")
	await _shot(args[0] + "/6_company.png")
	quit()


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _shot(path: String) -> void:
	await _wait(6)
	root.get_texture().get_image().save_png(path)
