## Milestone 2: units and turns on the village edge map.
## Click a House unit to select it, click a lit cell to move, click a band to
## fire at it, Space or the button to end the turn. Tab switches to the test range.
extends Node3D

var data: GameData
var battle: Battle
var grid: VoxelGrid
var world: VoxelWorld
var cam: OrbitCamera
var units_view: UnitLayer
var caster: ShotCaster
var _ring_outer: MeshInstance3D
var _ring_inner: MeshInstance3D
var _aim: Dictionary = {}          # {unit, point} while hovering an enemy body
var _hover_label: Label
var _hover_box: MeshInstance3D
var _status: Label
var _unit_info: Label
var _log: Label
var _end_btn: Button
var _lines: Array = []


func _ready() -> void:
	data = GameData.load_all()
	if data.ok():
		print("data ok: %d weapons" % data.weapons.size())
	else:
		printerr("DATA ERRORS: ", data.errors)
	var t0 := Time.get_ticks_msec()
	battle = Battle.village_edge(data, 20261227)
	grid = battle.grid
	var t_map := Time.get_ticks_msec() - t0
	_build_environment()
	world = VoxelWorld.new()
	add_child(world)
	world.setup(grid, data)
	var t_mesh := Time.get_ticks_msec() - t0 - t_map
	print("map built in %d ms, meshed %d chunks in %d ms, checksum %d" % [t_map, world.chunk_count(), t_mesh, grid.checksum()])
	units_view = UnitLayer.new()
	add_child(units_view)
	units_view.setup(battle, world.voxel_m)
	caster = ShotCaster.new()
	add_child(caster)
	_ring_outer = _make_ring(Color(1, 0.85, 0.3, 0.9))
	_ring_inner = _make_ring(Color(1, 0.5, 0.2, 0.9))
	cam = OrbitCamera.new()
	cam.bounds = AABB(Vector3.ZERO, Vector3(grid.sx, 0, grid.sz) * world.voxel_m)
	cam.target = Vector3(48, 2, 62)
	cam.yaw_deg = 0.0
	cam.distance = 62.0
	cam.far = 600.0
	add_child(cam)
	_build_ui()
	_log_events(battle.take_events())
	_refresh()
	_run_demo()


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
	title.text = "House of Douglas  |  Village edge  |  units, turns and free aim"
	title.add_theme_font_size_override("font_size", 20)
	box.add_child(title)
	var help := Label.new()
	help.text = "Click a unit, then a lit cell to move, or aim at an enemy figure and click to fire   Space: end turn   WASD/QE/wheel/right-drag: camera"
	help.modulate = Color(1, 1, 1, 0.75)
	box.add_child(help)
	_status = Label.new()
	box.add_child(_status)
	_unit_info = Label.new()
	box.add_child(_unit_info)
	_hover_label = Label.new()
	_hover_label.text = " "
	_hover_label.modulate = Color(1, 1, 1, 0.7)
	box.add_child(_hover_label)
	_end_btn = Button.new()
	_end_btn.text = "End turn"
	_end_btn.pressed.connect(_end_turn)
	box.add_child(_end_btn)

	var logp := _panel(Vector2(0, 16))
	logp.anchor_left = 1.0
	logp.anchor_right = 1.0
	logp.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	logp.offset_left = -16
	logp.offset_right = -16
	layer.add_child(logp)
	_log = Label.new()
	_log.custom_minimum_size = Vector2(430, 0)
	_log.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	logp.add_child(_log)


func _panel(pos: Vector2) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.position = pos
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.08, 0.06, 0.82)
	style.set_content_margin_all(12)
	style.set_corner_radius_all(4)
	panel.add_theme_stylebox_override("panel", style)
	return panel


func _make_ring(col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.95
	tm.outer_radius = 1.0
	tm.rings = 48
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.no_depth_test = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tm.material = m
	mi.mesh = tm
	mi.visible = false
	add_child(mi)
	return mi


## Physics ray from the camera onto unit bodies.
func _body_under(mp: Vector2) -> Dictionary:
	var from := cam.project_ray_origin(mp)
	var q := PhysicsRayQueryParameters3D.create(from, from + cam.project_ray_normal(mp) * 400.0, ShotCaster.BODY_LAYER)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	if r.is_empty():
		return {}
	var u: Battle.Unit = battle.units[int(r["collider"].get_meta("unit_id"))]
	return {"unit": u, "point": r["position"], "body": r["collider"]}


## Shows the spread rings where the selected unit would aim.
func _update_aim(mp: Vector2) -> void:
	_aim = {}
	_ring_outer.visible = false
	_ring_inner.visible = false
	var sel := units_view.selected
	if sel == null or sel.side != Battle.HOUSE or battle.side != Battle.HOUSE or battle.outcome != "":
		return
	var hit := _body_under(mp)
	if hit.is_empty() or hit["unit"].side != Battle.ENEMY:
		return
	_aim = hit
	var origin := units_view.muzzle_of(sel, sel.members.find(sel.alive()[0]))
	var dist := maxi(1, roundi(origin.distance_to(hit["point"])))
	var shots := battle.shots_for(sel, dist)
	if shots.is_empty():
		return
	var r: float = 0.0
	for sh in shots:
		r = maxf(r, float(sh["spread_m"]))
	for ring in [_ring_outer, _ring_inner]:
		var rr: float = r if ring == _ring_outer else r * 0.7
		ring.visible = true
		var dir: Vector3 = (hit["point"] - origin).normalized()
		var basis := Basis.looking_at(dir, Vector3.UP).rotated(Basis.looking_at(dir, Vector3.UP).x, PI / 2)
		ring.global_transform = Transform3D(basis.scaled(Vector3.ONE * maxf(rr, 0.05)), hit["point"])


func _process(_delta: float) -> void:
	if cam == null:
		return
	var mp := get_viewport().get_mouse_position()
	_update_aim(mp)
	var hit := world.pick(cam.project_ray_origin(mp), cam.project_ray_normal(mp))
	if hit.is_empty():
		_hover_box.visible = false
		_hover_label.text = " "
		return
	var p: Vector3i = hit["pos"]
	var mt: Dictionary = data.materials[grid.get_mat(p.x, p.y, p.z)]
	_hover_box.visible = true
	_hover_box.position = (Vector3(p) + Vector3.ONE * 0.5) * world.voxel_m
	_hover_label.text = "%s   at %.1f m, %.1f m   durability %d" % [mt["name"], p.x * world.voxel_m, p.z * world.voxel_m, grid.hp[grid.idx(p.x, p.y, p.z)]]


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_TAB:
			get_tree().change_scene_to_file("res://scenes/test_range.tscn")
		elif event.keycode == KEY_SPACE or event.keycode == KEY_ENTER:
			_end_turn()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_click(event.position)


func _click(mp: Vector2) -> void:
	if battle.outcome != "":
		return
	var hit := world.pick(cam.project_ray_origin(mp), cam.project_ray_normal(mp))
	if hit.is_empty():
		return
	var p: Vector3i = hit["pos"]
	var c := Vector2i(p.x / 2, p.z / 2)
	var sel := units_view.selected
	# Clicking an enemy figure fires at that spot; clicking a House unit selects it.
	var aim := _body_under(mp)
	if not aim.is_empty() and aim["unit"].side == Battle.ENEMY and sel != null and sel.side == Battle.HOUSE:
		aimed_fire(sel, aim["unit"], aim["point"])
	else:
		var u := battle.unit_at(c)
		if u != null and u.side == Battle.HOUSE:
			units_view.selected = u
		elif sel != null and sel.side == Battle.HOUSE:
			battle.move_unit(sel, c)
	_log_events(battle.take_events())
	_refresh()


## Free-aim fire: every member's rounds are spread inside its circle and swept
## with ShapeCast3D through the bodies; walls are cut by the sim's voxel trace.
func aimed_fire(u: Battle.Unit, target: Battle.Unit, aim: Vector3) -> void:
	if not battle.begin_aimed_fire(u):
		_add_line("%s cannot fire (needs %d AP, or is pinned)." % [u.name, battle.fire_cost(u)])
		return
	var exclude := units_view.bodies_of(u)
	var body_cost := int(data.rule("body_energy_cost"))
	var shots := 0
	var hits := 0
	var hit_units: Array = []
	var first_origin := units_view.muzzle_of(u, u.members.find(u.alive()[0]))
	var dist := maxi(1, roundi(first_origin.distance_to(aim)))
	for sh in battle.shots_for(u, dist):
		var origin := units_view.muzzle_of(u, int(sh["member"]))
		for _r in int(sh["rounds"]):
			var rng := SimRng.for_shot(battle.seed_value, battle.shot_no)
			battle.shot_no += 1
			shots += 1
			var p := ShotCaster.spread_point(origin, aim, float(sh["spread_m"]), rng)
			var dir := (p - origin).normalized()
			var far := origin + dir * (origin.distance_to(p) + 40.0)
			var tr := battle.trace_world(origin, far, int(sh["energy"]))
			var length := origin.distance_to(far) * float(tr["reach_pm"]) / 1000.0
			var at_aim := battle.trace_world(origin, p, int(sh["energy"]))
			var found := caster.sweep(origin, p, length, float(sh["radius_m"]), int(at_aim["energy"]), body_cost, exclude)
			_tracer(origin, origin + dir * length, not found.is_empty())
			if found.is_empty():
				battle.add_suppression(target, int(data.rule("suppression_per_miss")))
			for h in found:
				var hu: Battle.Unit = battle.units[int(h["body"].get_meta("unit_id"))]
				if hu.side == u.side:
					continue
				var mi := int(h["body"].get_meta("member"))
				if battle.apply_body_hit(hu, mi, int(h["energy"]), ShotCaster.zone_for(h["body"], h["point"])) <= 0:
					continue
				hits += 1
				if hu.members[mi]["hp"] <= 0:
					(h["body"] as StaticBody3D).collision_layer = 0     # the fallen no longer stop rounds
				if not hit_units.has(hu):
					hit_units.append(hu)
	if not hit_units.has(target):
		hit_units.push_front(target)
	battle.end_aimed_fire(u, hit_units, shots, hits)


func _tracer(a: Vector3, b: Vector3, hit: bool) -> void:
	var mi := MeshInstance3D.new()
	var im := ImmediateMesh.new()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1, 0.35, 0.25) if hit else Color(1, 0.92, 0.6)
	im.surface_begin(Mesh.PRIMITIVE_LINES, m)
	im.surface_add_vertex(a)
	im.surface_add_vertex(b)
	im.surface_end()
	mi.mesh = im
	add_child(mi)
	var tw := create_tween()
	tw.tween_interval(1.2)
	tw.tween_callback(mi.queue_free)


func _band_near(c: Vector2i) -> Battle.Unit:
	for m in battle.mobs():
		if absi(m.cell.x - c.x) <= 2 and absi(m.cell.y - c.y) <= 2:
			return m
	return null


func _end_turn() -> void:
	if battle.outcome != "":
		return
	battle.end_turn()
	_log_events(battle.take_events())
	if units_view.selected != null and not units_view.selected.active():
		units_view.selected = null
	_refresh()


func _refresh() -> void:
	units_view.refresh()
	var bands: Array = []
	for m in battle.units:
		if m.side == Battle.ENEMY:
			bands.append("%s %s" % [m.name, m.state if m.active() else "gone"])
	_status.text = "Turn %d   %s's turn   |   %s" % [battle.turn, "House" if battle.side == Battle.HOUSE else "Enemy", ",  ".join(bands)]
	if battle.outcome != "":
		_status.text += "   |   " + ("VICTORY" if battle.outcome == "win" else "DEFEAT")
	var s := units_view.selected
	if s == null:
		_unit_info.text = "No unit selected."
	else:
		_unit_info.text = "%s   %d/%d   AP %d   Move %d m (leg %d m)   Nerve %d/%d   Suppression %d%s   Fire costs %d AP" % [
			s.name, s.alive_count(), s.start_count, s.ap, s.move_dm / 10, battle.leg_dm(s) / 10, s.nerve, s.nerve_max,
			s.suppression, "   PINNED" if s.pinned else "", battle.fire_cost(s)]
	_log.text = "\n".join(_lines.slice(maxi(0, _lines.size() - 14)))


func _add_line(t: String) -> void:
	_lines.append(t)


func _name(id: int) -> String:
	return battle.units[id].name


func _log_events(evs: Array) -> void:
	for e in evs:
		match e["type"]:
			"turn":
				_add_line("— Turn %d: %s —" % [e["turn"], "House" if e["side"] == Battle.HOUSE else "Enemy"])
			"fire":
				_add_line("%s fires at %s: %d rounds, %d hits." % [_name(e["unit"]), _name(e["target"]), e["shots"], e["hits"]])
			"volley":
				_add_line("%s volleys at %s: %d rounds, %d hits." % [_name(e["unit"]), _name(e["target"]), e["shots"], e["hits"]])
			"charge":
				_add_line("%s CHARGES %s!" % [_name(e["unit"]), _name(e["target"])])
			"melee":
				_add_line("  melee: %d wounds on %s." % [e["hits"], _name(e["target"])])
			"morale":
				_add_line("%s is %s." % [_name(e["unit"]), e["state"]])
			"cascade":
				_add_line("%s wavers as %s breaks." % [_name(e["unit"]), _name(e["from"])])
			"leader_down":
				_add_line("%s's leader falls!" % _name(e["unit"]))
			"fled":
				_add_line("%s flees the field." % _name(e["unit"]))
			"destroyed":
				_add_line("%s is destroyed." % _name(e["unit"]))
			"outcome":
				_add_line("VICTORY: every band is broken." if e["result"] == "win" else "DEFEAT: the House has fallen.")


## For screenshots and checks: HOD_DEMO=select or HOD_DEMO=turns:N.
func _run_demo() -> void:
	var demo := OS.get_environment("HOD_DEMO")
	if demo == "":
		return
	if demo.begins_with("turns:"):
		for t in int(demo.split(":")[1]):
			for u in battle.house_units():
				for _i in 4:
					var target: Battle.Unit = null
					var bd := 1 << 30
					for m in battle.mobs():
						var d := battle.distance_m(u.cell, m.cell)
						if d < bd and battle.trace(u.cell, m.cell, 200)["energy"] > 0:
							bd = d
							target = m
					if target == null or not battle.fire(u, target):
						break
			_log_events(battle.take_events())
			battle.end_turn()
			_log_events(battle.take_events())
	for u in battle.house_units():
		if u.key == "fire_team":
			units_view.selected = u
	if demo.begins_with("aim"):
		# Bring a band close, wait for physics, then fire the fire team at it.
		var mob: Battle.Unit = battle.mobs()[2]
		mob.cell = battle.walk.nearest_walkable(Vector2i(60, 62), battle.occupied_cells(mob))
		units_view.refresh(false)
		for _i in 3:
			await get_tree().physics_frame
		var ft: Battle.Unit = units_view.selected
		var leader_body: Node3D = units_view.bodies_of(mob)[0]
		aimed_fire(ft, mob, leader_body.global_position)
		_log_events(battle.take_events())
		_refresh()
