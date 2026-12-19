## Milestone 0 test range: a firing line, target posts, and a table of every
## weapon in res://data measured against the Lee-Enfield baseline.
## Presentation only: reads data, decides nothing.
extends Node3D

const SAND := Color("c8a46a")


var _data: GameData


func _ready() -> void:
	var data := GameData.load_all()
	_data = data
	if data.ok():
		print("data ok: %d weapons" % data.weapons.size())
	else:
		printerr("DATA ERRORS: ", data.errors)
	_build_world()
	_build_ui(data)


func _build_world() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("d9c9a3")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("fff2d6")
	e.ambient_light_energy = 0.3
	env.environment = e
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.light_energy = 0.45
	sun.shadow_enabled = true
	add_child(sun)

	_box(Vector3(40, 0.2, 130), Vector3(0, -0.1, -55), SAND)          # ground
	_box(Vector3(12, 0.3, 1.5), Vector3(0, 0.15, 0), Color("6b4a2b"))   # firing bench
	for dist in [25, 50, 100]:
		_box(Vector3(0.15, 1.8, 0.15), Vector3(-3, 0.9, -dist), Color("6b4a2b"))
		_box(Vector3(0.5, 0.8, 0.05), Vector3(-3, 1.4, -dist + 0.1), Color("f4efe2"))
		_box(Vector3(6, 0.25, 0.4), Vector3(4, 0.12, -dist), Color("a8784a"))
	_box(Vector3(30, 6, 3), Vector3(0, 3, -108), Color("b8a27a"))       # backstop berm

	var cam := Camera3D.new()
	cam.position = Vector3(2, 2.2, 4)
	add_child(cam)
	cam.look_at(Vector3(0, 0.8, -60))


func _box(size: Vector3, pos: Vector3, color: Color) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 1.0
	mat.metallic_specular = 0.0
	b.material = mat
	m.mesh = b
	m.position = pos
	add_child(m)


func _build_ui(data: GameData) -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(16, 16)
	panel.scale = Vector2(0.8, 0.8)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.08, 0.06, 0.85)
	style.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", style)
	layer.add_child(panel)

	var box := VBoxContainer.new()
	panel.add_child(box)
	var title := Label.new()
	title.text = "House of Douglas  |  Test range  |  Tab: back to the village"
	title.add_theme_font_size_override("font_size", 22)
	box.add_child(title)
	var sub := Label.new()
	sub.text = "Every weapon against the Lee-Enfield baseline (energy 100). Values come from the data folder."
	sub.modulate = Color(1, 1, 1, 0.75)
	box.add_child(sub)

	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 22)
	box.add_child(grid)
	for h in ["Weapon", "Energy", "vs Lee-Enfield", "AP / shot", "Users"]:
		var l := Label.new()
		l.text = h
		l.add_theme_color_override("font_color", Color("e8c27a"))
		grid.add_child(l)
	var keys := data.weapons.keys()
	keys.sort_custom(func(a, b): return _energy(data.weapons[a]) > _energy(data.weapons[b]))
	for k in keys:
		var w: Dictionary = data.weapons[k]
		var en := _energy(w)
		var cells := [
			w.get("name", k),
			"melee" if w.get("melee", false) else str(en),
			"" if w.get("melee", false) else "%d%%" % roundi(en),
			str(int(w.get("ap_per_shot", w.get("ap_per_burst", w.get("melee_ap", 0))))),
			", ".join(w.get("users", [])),
		]
		for c in cells:
			var l := Label.new()
			l.text = str(c)
			grid.add_child(l)

	var foot := Label.new()
	foot.text = "%d weapons, %d materials, %d unit types loaded.%s" % [
		data.weapons.size(), data.materials.size(), data.units.size(),
		"" if data.ok() else "  DATA ERRORS: " + ", ".join(data.errors)]
	foot.modulate = Color(1, 1, 1, 0.75)
	box.add_child(foot)


func _energy(w: Dictionary) -> int:
	if w.has("energy"):
		return int(w["energy"])
	# Weapons whose energy depends on the shell (Spats): use the hardest-hitting ammo.
	var best := 0
	for a in w.get("ammo", []):
		var am: Dictionary = _data.ammo.get(a, {})
		best = maxi(best, int(am.get("energy", am.get("energy_total", 0))))
	return best


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_TAB:
		get_tree().change_scene_to_file("res://scenes/battle.tscn")
