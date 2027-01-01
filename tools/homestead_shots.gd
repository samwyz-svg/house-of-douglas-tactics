## Screenshots of the adobe homestead on a farm map. Needs a display.
##   godot --path . --script res://tools/homestead_shots.gd -- out_dir site seed
extends SceneTree


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[0])
	BattleChoice.skirmish = {"seed": int(a[2]), "limit": 240, "enemy_pct": 100, "site": a[1]}
	var inst = load("res://scenes/battle.tscn").instantiate()
	root.add_child(inst)
	for i in 5:
		await process_frame
	var layout: Dictionary = inst.layout
	for c in inst.find_children("*", "CanvasLayer", true, false):
		c.visible = false
	var cam: OrbitCamera = inst.cam
	for l in inst.find_children("*", "Label3D", true, false):
		l.visible = false
	for h in layout["homestead"]:
		var r: Rect2i = h["at"]
		var mid := Vector3(r.get_center().x, 0, r.get_center().y) * 0.5 + Vector3(0, 3.5, 0)
		for k in 3:
			cam.target = mid
			cam.yaw_deg = [25.0, 205.0, -35.0][k] + h["turn"] * 90.0
			cam.pitch_deg = [14.0, 30.0, 32.0][k]
			cam.distance = [17.0, 24.0, 48.0][k]
			await _shot("%s/%s_%s_%s_%d.png" % [a[0], a[1], a[2], h["kind"], k])
	quit()


func _shot(path: String) -> void:
	for i in 14:
		await process_frame
	root.get_texture().get_image().save_png(path)
