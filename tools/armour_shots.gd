## Contact sheet of the three armours on the linen body: a row each, a column per pose.
## Needs a display.
##   godot --path . --fixed-fps 30 --script res://tools/armour_shots.gd -- out.png [close] [rows]
## close: nearer, on the shoulders. rows: a comma list of TORSOS keys, "none" for the coat.
extends SceneTree

const POSES := ["front", "back", "run", "aim side", "aim front", "aim back", "kneel aim", "prone aim"]


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var close := a.size() > 1 and a[1] == "close"
	var rows: Array = Array(a[2].split(",")) if a.size() > 2 else ["light", "medium", "heavy"]
	var cell := Vector2i(300, 380)
	await process_frame
	seed(3)
	var views: Array = []
	for r in rows.size():
		for c in POSES.size():
			var pose: String = POSES[c]
			var view := SubViewport.new()
			view.size = cell
			view.own_world_3d = true
			view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			view.msaa_3d = Viewport.MSAA_4X
			root.add_child(view)
			var env := WorldEnvironment.new()
			env.environment = Environment.new()
			env.environment.background_mode = Environment.BG_COLOR
			env.environment.background_color = Color("cdb690")
			env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			env.environment.ambient_light_color = Color(0.75, 0.75, 0.8)
			view.add_child(env)
			var sun := DirectionalLight3D.new()
			sun.rotation_degrees = Vector3(-45, 35, 0)
			sun.light_energy = 1.3
			view.add_child(sun)
			var f := UnitFigure.new()
			view.add_child(f)
			f.setup("house_rifleman", false, UnitFigure.HOUSE_HEADS[[0, 3, 6, 8][r % 4]], rows[r])
			f.hold("express_mk1")
			f.face_now(Vector3(0, 0, 1))
			if pose.begins_with("kneel"):
				f.set_stance(BattleSim.KNEEL)
			elif pose.begins_with("prone"):
				f.set_stance(BattleSim.PRONE)
			elif pose == "run":
				f.set_moving(2.6)
			if "aim" in pose:
				f.aim(Vector3(0, 0, 1), 60.0)
			var yaw: float = {"front": 0.25, "back": 2.9, "run": 0.8, "aim side": 1.35, "aim front": 0.35, "aim back": 2.6}.get(pose, 1.1)
			var mid := 0.3 if pose.begins_with("prone") else (0.75 if pose.begins_with("kneel") else (1.3 if close else 0.92))
			var cam := Camera3D.new()
			view.add_child(cam)
			cam.fov = 24
			cam.position = Vector3(sin(yaw), 0.18, cos(yaw)) * (2.7 if close else 5.2) + Vector3(0, mid, 0)
			cam.look_at(Vector3(0, mid, 0))
			views.append(view)
	for i in 45:
		await process_frame
	await RenderingServer.frame_post_draw
	var sheet := Image.create(cell.x * POSES.size(), cell.y * rows.size(), false, Image.FORMAT_RGB8)
	for i in views.size():
		var img: Image = views[i].get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(img, Rect2i(Vector2i.ZERO, cell), Vector2i(i % POSES.size() * cell.x, i / POSES.size() * cell.y))
	sheet.save_png(a[0])
	quit()
