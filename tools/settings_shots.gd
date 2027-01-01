## Screenshots of the settings menu and of every screen that opens it. Needs a display.
##   godot --path . --fixed-fps 60 --script res://tools/settings_shots.gd -- out_dir
extends SceneTree

var _dir := ""


func _init() -> void:
	_dir = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(_dir)
	await process_frame
	change_scene_to_file("res://scenes/muster.tscn")
	await _shot("muster", 30)
	SettingsMenu.open(current_scene, current_scene._changed)
	for key in ["normal", "brutal"]:
		var menu: SettingsMenu = root.find_children("*", "SettingsMenu", true, false)[0]
		menu.pick(key)
		await _shot("settings_" + key)
	root.find_children("*", "SettingsMenu", true, false)[0]._close()
	await _shot("muster_after")
	# A campaign on the go would make the mine ask for its contract.
	for scene in ["camp", "world_map", "mine_setup"]:
		BattleChoice.campaign = null
		change_scene_to_file("res://scenes/%s.tscn" % scene)
		await _shot(scene, 20)
	quit()


func _shot(name: String, wait := 6) -> void:
	for i in wait:
		await process_frame
	root.get_texture().get_image().save_png(_dir.path_join(name + ".png"))
