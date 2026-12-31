## Screenshots of the campaign on the map: offers, a signed contract, a caravan, the battle
## and the map again. The battle is cut short, not played. Needs a display. Overwrites the
## saved campaign.
##   godot --fixed-fps 60 --path . --script res://tools/world_campaign_shots.gd -- out_dir
extends SceneTree

var out := ""


func _init() -> void:
	out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	await process_frame
	RenderingServer.render_loop_enabled = false
	BattleChoice.campaign = WorldCampaign.start_world(GameData.load_all(), 5)
	change_scene_to_file("res://scenes/world_map.tscn")
	await _shot("1_start")
	var map := current_scene
	map._unfold(map.campaign.s["offers"][0]["employer"])
	await _wait(60)
	await _shot("2_offer")
	map.camera.target = map._caravans[0].position
	map.camera.distance = 13.0
	map.camera.pitch_deg = 34.0
	await _shot("3_caravan")
	map._sign(0, "fair")
	map.camera.distance = 38.0
	map.camera.pitch_deg = 50.0
	await map._end_day()
	map.campaign.s["map"]["at"] = map.campaign.s["caravans"][0]["at"].duplicate()
	map._refresh()
	map.camera.target = map.piece.position
	await _shot("4_meeting")
	var there: Vector2i = map.journey.place_at(map.campaign.s["contract"]["at"])
	map.campaign.s["map"]["at"] = [there.x, there.y]
	map.journey.clear_goal()
	map._refresh()
	map.camera.target = map.piece.position
	await _shot("5_at_work")
	map._fight()
	await _wait(8)
	var battle := current_scene
	var sim: BattleSim = battle.sim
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
	await _shot("6_after")
	current_scene._company()
	await _shot("7_company")
	current_scene._open_page("people")
	await _shot("8_people")
	quit()


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _shot(name: String) -> void:
	RenderingServer.render_loop_enabled = true
	await _wait(5)
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
	RenderingServer.render_loop_enabled = false
