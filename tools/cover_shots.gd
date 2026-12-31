## Screenshots of Take Cover at Tofrek: the blue bars on a cell with cover, and a
## unit in cover. Needs a display.
##   godot --path . --script res://tools/cover_shots.gd -- out_dir
extends SceneTree

var inst


func _init() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	inst = load("res://scenes/battle.tscn").instantiate()
	root.add_child(inst)
	for i in 5:
		await process_frame
	var sim: BattleSim = inst.sim
	inst._roster_panel.visible = false
	inst._on_button("start")
	while inst._busy:
		await process_frame
	# The first unit but the Officer that can walk to a cell with cover.
	for u in sim.living(BattleSim.HOUSE):
		if u.key == "hero_marksman":
			continue
		var r := sim.reachable(u)
		var spot := Vector2i(-1, -1)
		for i in r["dist"].size():
			var c := sim.walk.cell_of(i)
			if sim.move_ap(u, r, c) in [1, 2] and sim.cover_at(c).filter(func(v): return minf(absf(v.x), absf(v.y)) < 0.5).size() >= 2:
				spot = c
				break
		if spot.x < 0:
			continue
		inst._select(u)
		inst.cam.target = sim.walk.world_pos(spot)
		inst.cam.distance = 13.0
		await process_frame
		Input.warp_mouse(inst.cam.unproject_position(sim.walk.world_pos(spot)))
		await _shot(out + "/1_hover.png")
		inst._play(sim.move_to(u, spot))
		while inst._busy:
			await process_frame
		inst._use_ability("take_cover", null)
		while inst._busy:
			await process_frame
		inst.cam.target = sim.feet(u)
		inst.cam.distance = 11.0
		Input.warp_mouse(Vector2(700, 200))
		await _shot(out + "/2_in_cover.png")
		break
	quit()


func _shot(path: String) -> void:
	for i in 12:
		await process_frame
	root.get_texture().get_image().save_png(path)
