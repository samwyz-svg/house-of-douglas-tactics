## Screenshots of the battle screen: deployment, then three different units selected.
## Needs a display.
##   godot --path . --script res://tools/ui_shots.gd -- out_dir
extends SceneTree


func _init() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	var b = load("res://scenes/battle.tscn").instantiate()
	root.add_child(b)
	for i in 5:
		await process_frame
	b._roster_panel.visible = false
	b._deploy_bar.visible = true
	b.cam.distance = 16.0
	await _shot(b, out + "/0_deploy.png")
	b._on_button("start")
	while b._busy:
		await process_frame
	var house: Array = b.sim.living(BattleSim.HOUSE)
	b.sim.momentum = b.sim.momentum_max()
	house[1].hp = house[1].hp_max / 3
	house[1].stance = BattleSim.KNEEL
	house[1].aimed = true
	house[1].ap = 2
	for i in house.size():
		b._select(house[i])
		b._pose(house[i])
		b.cam.target = b.sim.feet(house[i])
		await _shot(b, out + "/%d_%s.png" % [i + 1, house[i].key])
	quit()


func _shot(_b: Node, path: String) -> void:
	for i in 4:
		await process_frame
	root.get_texture().get_image().save_png(path)
