## Pictures of the headman's tower mission, with the roof on and lifted away. Needs a display.
##   godot --path . --script res://tools/tower_shots.gd -- out_dir
extends SceneTree


func _init() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	BattleChoice.skirmish = {"seed": 2, "limit": 180, "enemy_pct": 100, "mission": "tower"}
	var b = load("res://scenes/battle.tscn").instantiate()
	root.add_child(b)
	for i in 5:
		await process_frame
	b.sim.start_battle()
	for c in b.find_children("*", "CanvasLayer", true, false):
		c.visible = false
	var room: Vector2i = b.layout["people"][0]
	var mid := Vector3(room.x + 1.5, 3.0, room.y + 1.5)
	var usual: Callable = b.dressing.people
	for v in [["whole", 25, 35, 42, false], ["roof", 25, 42, 17, false], ["lifted", 25, 55, 15, true], ["door", 15, 18, 16, true], ["behind", 205, 50, 15, true]]:
		b.dressing.people = usual if v[4] else func() -> Array: return []
		b.cam.target = mid
		b.cam.yaw_deg = v[1]
		b.cam.pitch_deg = v[2]
		b.cam.distance = v[3]
		for i in 14:
			await process_frame
		root.get_texture().get_image().save_png("%s/%s.png" % [out, v[0]])
	quit()
