## Renders the NCOs' portraits for the squad screen into art/portraits/.
## Run it again when an NCO gets another head. Needs a display.
##   godot --path . --script res://tools/nco_portraits.gd
extends SceneTree

const PX := 256


func _init() -> void:
	var data := GameData.load_all()
	DirAccess.make_dir_recursive_absolute("res://art/portraits")
	var view := SubViewport.new()
	view.size = Vector2i(PX, PX)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.msaa_3d = Viewport.MSAA_4X
	view.own_world_3d = true
	root.add_child(view)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color("6b5a41")
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color("cfd6e6")
	we.environment.ambient_light_energy = 0.55
	view.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-28, 40, 0)
	sun.light_color = Color("ffe6c0")
	sun.light_energy = 1.5
	view.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 26.0
	cam.near = 0.05
	view.add_child(cam)
	for u in data.units.values():
		if not u.get("nco", false):
			continue
		var fig := UnitFigure.new()
		view.add_child(fig)
		fig.setup("house_rifleman", false, u["head"])
		for i in 4:
			await process_frame
		var at: Vector3 = fig.skel.global_transform * fig.skel.get_bone_global_pose(fig.skel.find_bone("Head")).origin + Vector3(0, 0.07, 0)
		cam.global_position = at + Vector3(0.42, 0.02, 1.1)
		cam.look_at(at)
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		view.get_texture().get_image().save_png("res://art/portraits/%s.png" % u["key"])
		fig.free()
	quit()
