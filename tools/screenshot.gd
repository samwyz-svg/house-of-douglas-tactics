## Renders a scene for a few frames and saves a PNG. Used to post milestone
## screenshots. Needs a display (xvfb-run on Linux).
##   godot --path . --script res://tools/screenshot.gd -- res://scenes/x.tscn out.png [frames]
extends SceneTree


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var scene_path: String = args[0]
	var out: String = args[1]
	var frames := int(args[2]) if args.size() > 2 else 10
	var scene: PackedScene = load(scene_path)
	var inst := scene.instantiate()
	root.add_child(inst)
	# Optional camera: target_x target_z yaw pitch distance (metres, degrees).
	if args.size() > 7:
		await process_frame
		for c in inst.get_children():
			if c is OrbitCamera:
				c.target = Vector3(float(args[3]), 2.0, float(args[4]))
				c.yaw_deg = float(args[5])
				c.pitch_deg = float(args[6])
				c.distance = float(args[7])
	for i in frames:
		await process_frame
	root.get_texture().get_image().save_png(out)
	print("saved ", out)
	quit()
