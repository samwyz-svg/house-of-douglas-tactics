## Pictures of the Texans in the Tofrek battle. Needs a display.
##   godot --path . --rendering-driver opengl3 --script res://tools/texan_battle.gd -- out_dir
extends SceneTree


func _init() -> void:
	var dir: String = OS.get_cmdline_user_args()[0]
	root.size = Vector2i(1600, 900)
	RenderingServer.render_loop_enabled = false   # drawn only for the shots (needs --fixed-fps)
	BattleChoice.texans = true
	BattleChoice.skirmish = {}
	var b = load("res://scenes/battle.tscn").instantiate()
	root.add_child(b)
	for i in 5:
		await process_frame
	b._roster_panel.confirm()
	b._on_button("start")
	await create_timer(1.0).timeout
	RenderingServer.render_loop_enabled = true
	for i in 4:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dir + "/battle_start.png")
	RenderingServer.render_loop_enabled = false
	var n := 0
	for u in b.sim.units:
		if b._model_for(u) in UnitFigure.MERCS and n < 3:
			b.cam.target = b.sim.feet(u) + Vector3(0, 0.9, 0)
			b.cam.distance = 7.0
			b.cam.pitch_deg = 16.0
			b.cam.yaw_deg = rad_to_deg(b._figures[u.id].rotation.y) + 25.0
			await create_timer(1.0).timeout
			RenderingServer.render_loop_enabled = true
			for i in 4:
				await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/battle_team%d.png" % [dir, n])
			RenderingServer.render_loop_enabled = false
			n += 1
	quit()
