## Pictures of places made from the building kits, in the battle's own light. Needs a display.
##   godot --path . --script res://tools/kit_shots.gd -- out_dir seed place [place ..]
extends SceneTree


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[0])
	for key in a.slice(2):
		if RegionMap.build(GameData.load_all(), int(a[1]), "sudan", key).is_empty():
			continue
		BattleChoice.skirmish = {"seed": int(a[1]), "limit": 240, "enemy_pct": 100, "site": key}
		var inst = load("res://scenes/battle.tscn").instantiate()
		root.add_child(inst)
		for i in 5:
			await process_frame
		for c in inst.find_children("*", "CanvasLayer", true, false):
			c.visible = false
		for l in inst.find_children("*", "Label3D", true, false):
			l.visible = false
		var all := Rect2i()
		for h in inst.layout["homestead"]:
			all = h["at"] if all.size.x == 0 else all.merge(h["at"])
		var mid := Vector3(all.get_center().x, 0, all.get_center().y) * 0.5 + Vector3(0, 3.5, 0)
		var far: float = maxf(all.size.x, all.size.y) * 0.5
		var views: Array = inst.data.kit_places["places"][key].get("views", [[30, 35, 1.5], [210, 35, 1.5], [90, 8, 0.45], [-30, 70, 1.4]])
		for k in views.size():
			inst.cam.target = mid
			inst.cam.yaw_deg = views[k][0]
			inst.cam.pitch_deg = views[k][1]
			inst.cam.distance = maxf(far * views[k][2], 8.0)
			for i in 14:
				await process_frame
			root.get_texture().get_image().save_png("%s/%s_%d.png" % [a[0], key, k])
		inst.queue_free()
		await process_frame
	quit()
