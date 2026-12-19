## Milestone 1: the village edge map in voxels with a tactics camera.
## Tab switches to the test range.
extends Node3D

var data: GameData
var grid: VoxelGrid
var world: VoxelWorld
var cam: OrbitCamera
var _hover_label: Label
var _hover_box: MeshInstance3D


func _ready() -> void:
	data = GameData.load_all()
	if data.ok():
		print("data ok: %d weapons" % data.weapons.size())
	else:
		printerr("DATA ERRORS: ", data.errors)
	var t0 := Time.get_ticks_msec()
	grid = VillageEdgeMap.build(data)
	var t_map := Time.get_ticks_msec() - t0
	_build_environment()
	world = VoxelWorld.new()
	add_child(world)
	world.setup(grid, data)
	var t_mesh := Time.get_ticks_msec() - t0 - t_map
	print("map built in %d ms, meshed %d chunks in %d ms, checksum %d" % [t_map, world.chunk_count(), t_mesh, grid.checksum()])
	cam = OrbitCamera.new()
	cam.bounds = AABB(Vector3.ZERO, Vector3(grid.sx, 0, grid.sz) * world.voxel_m)
	cam.target = Vector3(48, 2, 70)
	cam.yaw_deg = 0.0
	cam.distance = 62.0
	cam.far = 600.0
	add_child(cam)
	_build_ui()


func _build_environment() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("cfe0ea")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("fff1d8")
	e.ambient_light_energy = 0.34
	e.fog_enabled = true
	e.fog_light_color = Color("e6d9bc")
	e.fog_density = 0.0015
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -35, 0)
	sun.light_energy = 0.5
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 120.0
	sun.shadow_normal_bias = 3.0
	sun.shadow_bias = 0.2
	sun.shadow_opacity = 0.75
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(sun)
	# Hover marker: a wire-ish box around the voxel under the mouse.
	_hover_box = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE * 0.52
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1, 1, 1, 0.35)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.material = mat
	_hover_box.mesh = bm
	_hover_box.visible = false
	add_child(_hover_box)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := _panel(Vector2(16, 16))
	layer.add_child(panel)
	var box := VBoxContainer.new()
	panel.add_child(box)
	var title := Label.new()
	title.text = "House of Douglas  |  Village edge  |  milestone 1"
	title.add_theme_font_size_override("font_size", 20)
	box.add_child(title)
	var help := Label.new()
	help.text = "WASD pan   Q/E rotate   wheel zoom   right-drag orbit   R reset   Tab test range"
	help.modulate = Color(1, 1, 1, 0.75)
	box.add_child(help)
	var size_m := Vector3(grid.sx, grid.sy, grid.sz) * world.voxel_m
	var info := Label.new()
	info.text = "%d x %d x %d voxels of %.1f m  =  %d m x %d m, %d m tall" % [grid.sx, grid.sz, grid.sy, world.voxel_m, size_m.x, size_m.z, size_m.y]
	info.modulate = Color(1, 1, 1, 0.75)
	box.add_child(info)
	_hover_label = Label.new()
	_hover_label.text = " "
	box.add_child(_hover_label)

	var legend := _panel(Vector2(16, 0))
	legend.anchor_top = 1.0
	legend.anchor_bottom = 1.0
	legend.grow_vertical = Control.GROW_DIRECTION_BEGIN
	legend.offset_top = -16
	legend.offset_bottom = -16
	layer.add_child(legend)
	var lg := GridContainer.new()
	lg.columns = 4
	lg.add_theme_constant_override("h_separation", 10)
	legend.add_child(lg)
	for mt in data.materials:
		if mt["id"] == 0 or mt["key"] in ["flesh", "vanadium_steel", "trimetal"]:
			continue
		var sw := ColorRect.new()
		sw.color = Color.html(mt["color"])
		sw.custom_minimum_size = Vector2(16, 16)
		lg.add_child(sw)
		var l := Label.new()
		l.text = "%s  (stops %d per 0.5 m)" % [mt["name"], int(mt["resistance"])]
		lg.add_child(l)


func _panel(pos: Vector2) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.position = pos
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.08, 0.06, 0.82)
	style.set_content_margin_all(12)
	style.set_corner_radius_all(4)
	panel.add_theme_stylebox_override("panel", style)
	return panel


func _process(_delta: float) -> void:
	if cam == null:
		return
	var mp := get_viewport().get_mouse_position()
	var hit := world.pick(cam.project_ray_origin(mp), cam.project_ray_normal(mp))
	if hit.is_empty():
		_hover_box.visible = false
		_hover_label.text = " "
		return
	var p: Vector3i = hit["pos"]
	var mt: Dictionary = data.materials[grid.get_mat(p.x, p.y, p.z)]
	_hover_box.visible = true
	_hover_box.position = (Vector3(p) + Vector3.ONE * 0.5) * world.voxel_m
	var height_m := (p.y + 1 - VillageEdgeMap.GROUND) * world.voxel_m
	_hover_label.text = "%s   at %.1f m, %.1f m   height %.1f m   durability %d" % [
		mt["name"], p.x * world.voxel_m, p.z * world.voxel_m, height_m, grid.hp[grid.idx(p.x, p.y, p.z)]]


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_TAB:
		get_tree().change_scene_to_file("res://scenes/test_range.tscn")
