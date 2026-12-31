## Screenshots of an auto battle: the button on the campaign map, the question, the result,
## and the camp and the deployment with the button. Needs a display. Overwrites the saved campaign.
##   godot --path . --script res://tools/auto_battle_shots.gd -- out_dir
extends SceneTree

var out := ""


func _init() -> void:
	out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	await process_frame
	RenderingServer.render_loop_enabled = false
	var c := WorldCampaign.start_world(GameData.load_all(), 5)
	c.accept(0, "fair")
	var at := c.journey.place_at(c.s["contract"]["at"])
	c.s["map"]["at"] = [at.x, at.y]
	c.journey.clear_goal()
	BattleChoice.campaign = c
	await _open("world_map")
	await _shot("1_map")
	current_scene._auto()
	await _shot("2_question")
	var screen: AutoBattleScreen = current_scene.get_children().filter(func(n): return n is AutoBattleScreen)[0]
	screen._start()
	while screen.fight.sim == null:
		await process_frame
	await _shot("3_fighting")
	while screen._thread != null:
		await process_frame
	await _shot("4_result")
	screen._leave()
	await _wait(10)
	await _shot("5_back_on_the_map")
	BattleChoice.campaign = Campaign.start(GameData.load_all(), 5, "")
	await _open("camp")
	await _shot("6_camp")
	await _open("battle")
	current_scene._on_squads_picked.callv([{}, {}])
	current_scene._roster_panel.visible = false
	await _shot("7_deployment")
	quit()


func _open(scene: String) -> void:
	change_scene_to_file("res://scenes/%s.tscn" % scene)
	await _wait(10)


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _shot(name: String) -> void:
	await _wait(5)
	RenderingServer.force_draw()
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
	print("shot ", name)
