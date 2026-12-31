## Contact sheet of clips on one body: a row per clip, a column per moment, from
## the front-left. Needs a display.
##   godot --path . --script res://tools/clip_strip.gd -- out.png body clip[,clip...] [weapon] [columns] [from] [to] [yaw]
extends SceneTree


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var clips := a[2].split(",")
	var weapon := a[3] if a.size() > 3 else ""
	var cols := int(a[4]) if a.size() > 4 else 10
	var from := float(a[5]) if a.size() > 5 else 0.0
	var to := float(a[6]) if a.size() > 6 else 1.0      # shares of the clip
	var yaw := float(a[7]) if a.size() > 7 else 0.6
	var cell := Vector2i(150, 170)
	await process_frame
	var view := SubViewport.new()
	view.size = cell
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var w := Node3D.new()
	view.add_child(w)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("b8b0a0")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.6, 0.6)
	w.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	w.add_child(sun)
	var ground := MeshInstance3D.new()
	ground.mesh = PlaneMesh.new()
	(ground.mesh as PlaneMesh).size = Vector2(8, 8)
	w.add_child(ground)
	var cam := Camera3D.new()
	w.add_child(cam)
	cam.fov = 32
	cam.current = true
	cam.position = Vector3(sin(yaw), 0.32, cos(yaw)) * 5.0
	cam.look_at(Vector3(0, 0.75, 0))
	var label := Label.new()
	label.add_theme_color_override("font_color", Color.BLACK)
	label.add_theme_font_size_override("font_size", 12)
	view.add_child(label)
	var f := UnitFigure.new()
	w.add_child(f)
	f.setup(a[1])
	if weapon != "":
		f.hold(weapon)
	f.set_process(false)
	var sheet := Image.create(cell.x * cols, cell.y * clips.size(), false, Image.FORMAT_RGB8)
	for r in clips.size():
		f.anim.play(clips[r])
		var length := f.anim.current_animation_length
		for c in cols:
			var t := length * lerpf(from, to, float(c) / maxi(1, cols - 1))
			f.anim.seek(minf(t, length - 0.001), true)
			f.anim.pause()
			label.text = "%s %.2f/%.2f" % [clips[r].get_file(), t, length]
			for i in 3:
				await process_frame
			var img := view.get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(img, Rect2i(Vector2i.ZERO, cell), Vector2i(c * cell.x, r * cell.y))
	sheet.save_png(a[0])
	quit()
