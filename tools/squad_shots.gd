## Screenshots of the squad screen, a squad in deployment and battle, and the
## result panel with an NCO down. Needs a display.
##   godot --path . --script res://tools/squad_shots.gd -- out_dir seed
extends SceneTree

var inst


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(args[0])
	BattleChoice.skirmish = {"seed": int(args[1]), "limit": 240, "enemy_pct": 100}
	inst = load("res://scenes/battle.tscn").instantiate()
	root.add_child(inst)
	for i in 5:
		await process_frame
	var sim: BattleSim = inst.sim
	var picker: SquadPicker = inst._roster_panel
	inst._apply_lineup({}, {})
	picker.open()
	await _shot(args[0] + "/1_squads.png")
	# Change it by the same calls the buttons make: Hesketh out, Pike in with two teams.
	var id := {}
	for r in sim.roster:
		id[sim.units[r].name] = r
	if picker._picks.has(id["CSM Hesketh"]):
		picker._toggle(id["CSM Hesketh"])
	picker._add_team(id["Sgt Pike"], "spats_team")
	picker._add_team(id["Sgt Pike"], "rifle_team")
	picker._add_team(id["Sgt Pike"], "spats_team")
	await _shot(args[0] + "/2_changed.png")
	picker._remove_team(picker._teams_of(id["Sgt Pike"])[-1])
	while sim.lineup_problem(picker._picks, picker._squads) == "over budget":
		picker._remove_team(picker._squads.keys()[0])
	picker.confirm()
	inst._select(sim.units[id["Sgt Pike"]])
	inst.cam.distance = 34.0
	inst.cam.target = sim.feet(inst._selected)
	await _shot(args[0] + "/3_deploy.png")
	inst._on_button("start")
	while inst._busy:
		await process_frame
	inst._select(sim.squad_of(sim.units[id["Sgt Pike"]])[0])
	inst.cam.distance = 24.0
	await _shot(args[0] + "/4_battle.png")
	sim._wound(sim.units[id["Sgt Pike"]], 999, sim.units[sim.bands[0].members[0]])
	inst._refresh()
	await _shot(args[0] + "/5_nco_down.png")
	sim.outcome = BattleSim.WON
	inst._show_end()
	await _shot(args[0] + "/6_result.png")
	quit()


func _shot(path: String) -> void:
	for i in 12:
		await process_frame
	root.get_texture().get_image().save_png(path)
