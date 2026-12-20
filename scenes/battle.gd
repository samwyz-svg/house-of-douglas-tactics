## The first playable battle (Tofrek, 1885; the village edge map is kept for tests).
## Presentation only. Every rule lives in sim/BattleSim; this scene turns
## clicks into sim actions and plays back the events the sim returns.
##
## Controls: left-click a House unit to select it, left-click ground to move,
## left-click an enemy to shoot. Space ends the turn, Tab picks the next unit,
## F reloads, X switches weapon. Camera: WASD, Q/E, wheel, right-drag, Home.
extends Node3D

const HOUSE_COLOR := Color("4f5a34")
const HOUSE_SASH := Color("b3261e")
const ENEMY_COLOR := Color("e6dcc4")
const DEAD_COLOR := Color("5a4f45")
const MOVE_STEP_S := 0.07
const BATTLE := "tofrek"

var data: GameData
var grid: VoxelGrid
var world: VoxelWorld
var cam: OrbitCamera
var sim: BattleSim

var _figures: Dictionary = {}       # unit id -> Node3D
var _labels: Dictionary = {}        # unit id -> Label3D
var _bodies: Dictionary = {}        # unit id -> MeshInstance3D (for colour)
var _selected: BattleSim.Unit = null
var _reach: Dictionary = {}
var _reach_mm: MultiMeshInstance3D
var _ring: MeshInstance3D
var _hover_cell: MeshInstance3D
var _path_line: MeshInstance3D
var _busy := false
var _estimate_key := ""
var _estimate_text := ""

var _status: Label
var _tip: Label
var _log: RichTextLabel
var _end_panel: PanelContainer
var _end_label: Label
var _buttons: Dictionary = {}
var _flashes: Dictionary = {}       # unit id -> Tween
var dressing: TofrekDressing
var fx: BattleFx


func _ready() -> void:
	data = GameData.load_all()
	if data.ok():
		print("data ok: %d weapons" % data.weapons.size())
	else:
		printerr("DATA ERRORS: ", data.errors)
	var t0 := Time.get_ticks_msec()
	grid = MapLibrary.for_battle(BATTLE, data)
	_build_environment()
	world = VoxelWorld.new()
	add_child(world)
	world.setup(grid, data, TofrekDressing.TRACKS)
	_build_scatter()
	dressing = TofrekDressing.new()
	dressing.name = "Dressing"
	add_child(dressing)
	dressing.build(grid, data, world)
	fx = BattleFx.new()
	fx.name = "Fx"
	add_child(fx)
	sim = BattleSim.create(data, BATTLE, grid)
	print("map built, battle ready in %d ms: %d units" % [Time.get_ticks_msec() - t0, sim.units.size()])
	cam = OrbitCamera.new()
	cam.bounds = AABB(Vector3.ZERO, Vector3(grid.sx, 0, grid.sz) * world.voxel_m)
	cam.target = Vector3(32, 2, 54)
	cam.yaw_deg = -35.0
	cam.pitch_deg = 52.0
	cam.distance = 40.0
	cam.far = 600.0
	add_child(cam)
	_build_markers()
	for u in sim.units:
		_make_figure(u)
	_build_ui()
	var b: Dictionary = data.battles[BATTLE]
	_log_line("[b]%s.[/b] %s" % [b["name"], b.get("briefing", "Break the mobs before they reach you.")])
	_log_line("Click a House soldier (green, red sash) to select. Click ground to move, an enemy to shoot.")
	_select(sim.units[0])


# --- scene building ------------------------------------------------------------------

func _build_environment() -> void:
	# Sky, sun, fill light and haze: see TofrekDressing.make_environment.
	TofrekDressing.make_environment(self)


## Billboard sprites (ChatGPT's art/tofrek/scatter) for bushes, tufts, twigs and
## rocks. The scrub itself is drawn only this way (its voxels are not meshed);
## the rules still use the scrub voxels underneath for sight and movement.
## One MultiMesh per sprite keeps it to a couple of dozen draw calls.
const SCATTER_DIR := "res://art/tofrek/scatter/"


func _build_scatter() -> void:
	var scrub_id := int(data.material_by_key["scrub"]["id"]) if data.material_by_key.has("scrub") else -1
	var earth_id := int(data.material_by_key["earth"]["id"])
	var vm := world.voxel_m
	var picks: Dictionary = {}      # sprite index (1..24) -> Array of [pos, size]
	for cz in grid.sz / 2:
		for cx in grid.sx / 2:
			var x := cx * 2
			var z := cz * 2
			var top := grid.column_top(x, z)
			if top < 0:
				continue
			var m := grid.get_mat(x, top, z)
			var h1 := TofrekMap.hash8(cx, cz, 21)
			var h2 := TofrekMap.hash8(cx, cz, 22)
			var h3 := TofrekMap.hash8(cx, cz, 23)
			var idx := -1
			var size := 1.0
			if m == scrub_id:
				# Every scrub cell gets a bush: the scrub voxels are not drawn.
				var ground := top
				while ground > 0 and grid.get_mat(x, ground, z) == scrub_id:
					ground -= 1
				var tall := top - ground                 # voxels of scrub
				idx = [1, 2, 3, 4, 5, 6, 7, 8, 9, 1, 2, 5][h2 % 12]
				size = (1.5 if tall <= 2 else 2.7) + float(h3) / 255.0 * 0.8
				top = ground
			elif m == earth_id:
				if h1 < 16:
					idx = 10 + h2 % 15
					size = 0.5 + float(h3) / 255.0 * 0.6
				elif h1 < 20:
					idx = 3 + h2 % 7
					size = 1.2 + float(h3) / 255.0 * 0.6
				elif h1 < 34:
					idx = [17, 18, 19, 20, 21, 22, 23, 24][h2 % 8]   # pebbles, twigs, rock clusters
					size = 0.45 + float(h3) / 255.0 * 0.5
			if idx < 0:
				continue
			var jx := float(h2 % 7) / 7.0 * 0.6 - 0.3
			var jz := float(h3 % 5) / 5.0 * 0.6 - 0.3
			var pos := Vector3((x + 1) * vm + jx, (top + 1) * vm, (z + 1) * vm + jz)
			if not picks.has(idx):
				picks[idx] = []
			picks[idx].append([pos, size])
			if m == scrub_id and size > 2.6:
				# Thicket: a second, larger bush per cell so it reads as solid from above.
				var idx2: int = [1, 2, 5, 6, 9][h3 % 5]
				if not picks.has(idx2):
					picks[idx2] = []
				picks[idx2].append([pos + Vector3(0.45 - jx, 0, -0.4 - jz), size * 1.25])
	for idx in picks:
		var tex: Texture2D = load(SCATTER_DIR + "tofrek_scrub_%02d.png" % idx)
		if tex == null:
			continue
		var mat := TofrekDressing.sprite_material(tex)
		var q := QuadMesh.new()
		q.size = Vector2(1, 1)
		q.center_offset = Vector3(0, 0.17, 0)   # sprite bases sit about a third up the image
		q.material = mat
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = q
		var list: Array = picks[idx]
		mm.instance_count = list.size()
		for k in list.size():
			var sz: float = list[k][1]
			mm.set_instance_transform(k, Transform3D(Basis().scaled(Vector3(sz, sz, sz)), list[k][0]))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)
	var total := 0
	for idx in picks:
		total += picks[idx].size()
	print("scatter: %d sprites" % total)


func _flat_mat(c: Color, unshaded := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0
	if c.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


func _build_markers() -> void:
	_reach_mm = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var pm := PlaneMesh.new()
	pm.size = Vector2(0.92, 0.92)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.material = mat
	mm.mesh = pm
	_reach_mm.multimesh = mm
	add_child(_reach_mm)

	_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.42
	tm.outer_radius = 0.55
	tm.material = _flat_mat(Color("ffd24a"), true)
	_ring.mesh = tm
	add_child(_ring)

	_hover_cell = MeshInstance3D.new()
	var hm := PlaneMesh.new()
	hm.size = Vector2(1, 1)
	hm.material = _flat_mat(Color(1, 1, 1, 0.45), true)
	_hover_cell.mesh = hm
	_hover_cell.visible = false
	add_child(_hover_cell)

	_path_line = MeshInstance3D.new()
	_path_line.mesh = ImmediateMesh.new()
	_path_line.material_override = _flat_mat(Color("fff6c8"), true)
	add_child(_path_line)


func _make_figure(u: BattleSim.Unit) -> void:
	var root := Node3D.new()
	add_child(root)
	if u.waiting:
		root.visible = false
	else:
		root.position = sim.feet(u)
	if u.kind == "horse":
		_make_horse(u, root)
		return
	var body := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.28
	cap.height = 1.8
	body.mesh = cap
	var col := HOUSE_COLOR if u.side == BattleSim.HOUSE else ENEMY_COLOR
	body.material_override = _flat_mat(col)
	root.add_child(body)
	_bodies[u.id] = body
	var top := 1.8
	if u.kind == "riders":
		var horse := MeshInstance3D.new()
		var hb := BoxMesh.new()
		hb.size = Vector3(0.5, 0.9, 1.8)
		horse.mesh = hb
		horse.material_override = _flat_mat(Color("6b4a2b"))
		horse.position = Vector3(0, 0.75, 0)
		root.add_child(horse)
		body.position = Vector3(0, 1.2 + 0.7, 0)
		cap.height = 1.4
		top = 2.6
	else:
		body.position = Vector3(0, 0.9, 0)
	# Head marker: red sash and slouch hat for the House, band colour for enemies.
	var mark := MeshInstance3D.new()
	var mc := CylinderMesh.new()
	mc.top_radius = 0.34 if u.side == BattleSim.HOUSE else 0.2
	mc.bottom_radius = mc.top_radius
	mc.height = 0.08 if u.side == BattleSim.HOUSE else 0.16
	mark.mesh = mc
	var mcol := Color("6b5a3a") if u.side == BattleSim.HOUSE else Color.html(sim.bands[u.band].color)
	mark.material_override = _flat_mat(mcol)
	mark.position = Vector3(0, top - 0.05, 0)
	root.add_child(mark)
	if u.side == BattleSim.HOUSE:
		var sash := MeshInstance3D.new()
		var sb := BoxMesh.new()
		sb.size = Vector3(0.6, 0.12, 0.6)
		sash.mesh = sb
		sash.material_override = _flat_mat(HOUSE_SASH)
		sash.position = Vector3(0, 1.35, 0)
		root.add_child(sash)
		var lbl := Label3D.new()
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.no_depth_test = true
		lbl.fixed_size = true
		lbl.pixel_size = 0.0009
		lbl.font_size = 26
		lbl.outline_size = 8
		lbl.position = Vector3(0, top + 0.5, 0)
		root.add_child(lbl)
		_labels[u.id] = lbl
	_figures[u.id] = root
	_pose(u)


## A loose horse: body, neck and head as boxes, in a few coat colours.
func _make_horse(u: BattleSim.Unit, root: Node3D) -> void:
	var coats := [Color("7a5230"), Color("4a3524"), Color("a5876a"), Color("2f2a26")]
	var coat: Color = coats[u.id % coats.size()]
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.55, 0.7, 1.7)
	body.mesh = bm
	body.material_override = _flat_mat(coat)
	body.position = Vector3(0, 1.15, 0)
	root.add_child(body)
	for p in [Vector3(-0.2, 0.4, 0.65), Vector3(0.2, 0.4, 0.65), Vector3(-0.2, 0.4, -0.65), Vector3(0.2, 0.4, -0.65)]:
		var leg := MeshInstance3D.new()
		var lm := BoxMesh.new()
		lm.size = Vector3(0.14, 0.8, 0.14)
		leg.mesh = lm
		leg.material_override = body.material_override
		leg.position = p
		root.add_child(leg)
	var head := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(0.3, 0.75, 0.35)
	head.mesh = hm
	head.material_override = body.material_override
	head.position = Vector3(0, 1.65, -0.95)
	head.rotation_degrees = Vector3(-30, 0, 0)
	root.add_child(head)
	root.rotation_degrees = Vector3(0, float((u.id * 47) % 360), 0)
	_bodies[u.id] = body
	_figures[u.id] = root


func _pose(u: BattleSim.Unit) -> void:
	var root: Node3D = _figures[u.id]
	if u.kind != "riders" and u.kind != "horse":
		root.scale = Vector3(1, u.height / 1.8, 1)
	if _labels.has(u.id):
		var l: Label3D = _labels[u.id]
		l.text = "%s\n%d/%d" % [_short(u), u.hp, u.hp_max]
		l.modulate = Color("ffffff") if u.hp > u.hp_max / 2 else Color("ffb0a0")


func _short(u: BattleSim.Unit) -> String:
	return u.name.replace("Hero (", "").replace(")", "").replace("officer", "Officer")


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := _panel()
	panel.position = Vector2(16, 16)
	layer.add_child(panel)
	_status = Label.new()
	_status.add_theme_font_size_override("font_size", 18)
	panel.add_child(_status)

	var logp := _panel()
	logp.anchor_left = 1.0
	logp.anchor_right = 1.0
	logp.offset_left = -470
	logp.offset_right = -16
	logp.offset_top = 16
	logp.offset_bottom = 220
	layer.add_child(logp)
	_log = RichTextLabel.new()
	_log.bbcode_enabled = true
	_log.scroll_following = true
	_log.custom_minimum_size = Vector2(430, 180)
	_log.add_theme_font_size_override("normal_font_size", 15)
	_log.add_theme_font_size_override("bold_font_size", 15)
	logp.add_child(_log)

	var bar := HBoxContainer.new()
	bar.anchor_left = 0.5
	bar.anchor_right = 0.5
	bar.anchor_top = 1.0
	bar.anchor_bottom = 1.0
	bar.offset_left = -330
	bar.offset_right = 330
	bar.offset_top = -64
	bar.offset_bottom = -16
	bar.add_theme_constant_override("separation", 10)
	layer.add_child(bar)
	for spec in [["next", "Next unit [Tab]"], ["reload", "Reload [F]"], ["switch", "Switch weapon [X]"], ["end", "End turn [Space]"]]:
		var b := Button.new()
		b.text = spec[1]
		b.custom_minimum_size = Vector2(150, 44)
		b.add_theme_font_size_override("font_size", 16)
		b.pressed.connect(_on_button.bind(spec[0]))
		b.focus_mode = Control.FOCUS_NONE
		bar.add_child(b)
		_buttons[spec[0]] = b

	_tip = Label.new()
	_tip.add_theme_font_size_override("font_size", 16)
	_tip.add_theme_color_override("font_outline_color", Color.BLACK)
	_tip.add_theme_constant_override("outline_size", 6)
	layer.add_child(_tip)

	_end_panel = _panel()
	_end_panel.anchor_left = 0.5
	_end_panel.anchor_right = 0.5
	_end_panel.anchor_top = 0.4
	_end_panel.anchor_bottom = 0.4
	_end_panel.offset_left = -220
	_end_panel.offset_right = 220
	_end_panel.visible = false
	layer.add_child(_end_panel)
	var eb := VBoxContainer.new()
	eb.add_theme_constant_override("separation", 14)
	_end_panel.add_child(eb)
	_end_label = Label.new()
	_end_label.add_theme_font_size_override("font_size", 26)
	_end_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	_end_label.custom_minimum_size = Vector2(400, 0)
	eb.add_child(_end_label)
	var again := Button.new()
	again.text = "Fight again"
	again.custom_minimum_size = Vector2(0, 44)
	again.pressed.connect(func(): get_tree().reload_current_scene())
	eb.add_child(again)


func _panel() -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.08, 0.06, 0.82)
	style.set_content_margin_all(12)
	style.set_corner_radius_all(4)
	panel.add_theme_stylebox_override("panel", style)
	return panel


# --- state display -------------------------------------------------------------------------

func _select(u: BattleSim.Unit) -> void:
	if u == null or not u.active() or u.side != BattleSim.HOUSE:
		return
	_selected = u
	_refresh()


func _refresh() -> void:
	_estimate_key = ""
	if _selected != null and not _selected.active():
		_selected = null
	if _selected == null:
		for u in sim.living(BattleSim.HOUSE):
			_selected = u
			break
	_reach = {}
	var mm := _reach_mm.multimesh
	if _selected != null and sim.side_to_move == BattleSim.HOUSE and sim.outcome == BattleSim.ONGOING and _selected.ap > 0:
		_reach = sim.reachable(_selected)
	var cells: Array = []
	if not _reach.is_empty():
		var dist: PackedInt32Array = _reach["dist"]
		for i in dist.size():
			if dist[i] > 0 and dist[i] < WalkGrid.INF:
				cells.append(i)
	mm.instance_count = cells.size()
	for k in cells.size():
		var c := sim.walk.cell_of(cells[k])
		mm.set_instance_transform(k, Transform3D(Basis(), sim.walk.world_pos(c) + Vector3(0, 0.04, 0)))
		var legs := sim.move_ap(_selected, _reach, c)
		var col := Color(0.35, 0.85, 0.4, 0.28) if legs <= 1 else (Color(0.85, 0.85, 0.3, 0.24) if legs == 2 else Color(0.9, 0.55, 0.25, 0.2))
		mm.set_instance_color(k, col)
	_ring.visible = _selected != null
	if _selected != null:
		_ring.position = sim.feet(_selected) + Vector3(0, 0.06, 0)
	_update_status()


func _update_status() -> void:
	var lines: PackedStringArray = []
	var whose := "Your turn" if sim.side_to_move == BattleSim.HOUSE else "Enemy turn"
	lines.append("House of Douglas  |  %s  |  Turn %d  |  %s" % [data.battles[BATTLE]["name"], sim.turn, whose])
	if _selected != null:
		var u := _selected
		lines.append("%s   HP %d/%d   AP %d/%d   Move %d m%s" % [u.name, u.hp, u.hp_max, u.ap, sim.ap_per_turn, int(u.move_m), "   (in cover)" if u.crouched else ""])
		if not u.weapons.is_empty():
			var e: Dictionary = u.weapon()
			var shot := "burst" if e["w"].has("rounds_per_burst") else "shot"
			lines.append("%s   rounds %d/%d   %s %d AP   reload %d AP" % [e["w"]["name"], e["mag"], e["mag_max"], shot, sim.shot_ap(u), sim.reload_ap(u)])
	var broken := 0
	for b in sim.bands:
		if b.broken:
			broken += 1
	lines.append("Enemies standing: %d   Mobs broken: %d of %d" % [sim.living(BattleSim.ENEMY).size(), broken, sim.bands.size()])
	_status.text = "\n".join(lines)
	var can_act := not _busy and sim.side_to_move == BattleSim.HOUSE and sim.outcome == BattleSim.ONGOING
	for k in _buttons:
		_buttons[k].disabled = not can_act
	if _selected != null:
		_buttons["switch"].disabled = not can_act or _selected.weapons.size() < 2
	for u in sim.units:
		if u.side == BattleSim.HOUSE and u.active():
			_pose(u)


func _log_line(text: String) -> void:
	_log.append_text(text + "\n")


# --- input -----------------------------------------------------------------------------------

func _process(_delta: float) -> void:
	if cam == null:
		return
	_update_hover()


func _pick() -> Dictionary:
	var mp := get_viewport().get_mouse_position()
	var o := cam.project_ray_origin(mp)
	var d := cam.project_ray_normal(mp)
	var best_t := INF
	var best: BattleSim.Unit = null
	for u in sim.units:
		if not u.active():
			continue
		var t := Ballistics.cylinder_hit(o, d, sim.feet(u), maxf(u.radius, 0.45), u.height + 0.2)
		if t >= 0.0 and t < best_t:
			best_t = t
			best = u
	var hit := world.pick(o, d)
	if not hit.is_empty():
		var p: Vector3i = hit["pos"]
		var ground_t := (Vector3(p) * world.voxel_m - o).length()
		if best != null and best_t <= ground_t + 1.0:
			return {"unit": best}
		return {"cell": Vector2i(p.x / 2, p.z / 2)}
	if best != null:
		return {"unit": best}
	return {}


func _update_hover() -> void:
	_tip.text = ""
	_hover_cell.visible = false
	var im: ImmediateMesh = _path_line.mesh
	im.clear_surfaces()
	if _busy or sim.outcome != BattleSim.ONGOING or sim.side_to_move != BattleSim.HOUSE:
		return
	var pick := _pick()
	var text := ""
	if pick.has("unit"):
		var u: BattleSim.Unit = pick["unit"]
		if u.side == BattleSim.HOUSE:
			text = "%s  HP %d/%d  AP %d  (click to select)" % [u.name, u.hp, u.hp_max, u.ap]
		elif u.side == BattleSim.NEUTRAL:
			text = "Horse" + ("  (bolting)" if sim.herd_panicked else "  (shots nearby will make the herd bolt)")
		else:
			text = u.name + ("  (fleeing)" if sim.bands[u.band].broken else "")
			if _selected != null and not _selected.weapons.is_empty():
				text += "\n" + _shot_text(_selected, u)
	elif pick.has("cell") and _selected != null:
		var c: Vector2i = pick["cell"]
		if sim.walk.walkable(c):
			_hover_cell.visible = true
			_hover_cell.position = sim.walk.world_pos(c) + Vector3(0, 0.05, 0)
			var cost := -1
			if not _reach.is_empty():
				cost = sim.move_ap(_selected, _reach, c)
			if cost > 0 and cost <= _selected.ap:
				text = "Move here: %d AP (%d left)" % [cost, _selected.ap - cost]
				_draw_path(sim.walk.path_to(_reach, c))
			else:
				text = "Too far"
	_tip.text = text
	_tip.position = get_viewport().get_mouse_position() + Vector2(18, 14)


func _shot_text(u: BattleSim.Unit, target: BattleSim.Unit) -> String:
	var e: Dictionary = u.weapon()
	var key := "%d/%d/%d/%d/%d/%d" % [u.id, target.id, u.ap, e["mag"], u.shots_this_turn, u.wi]
	if key == _estimate_key:
		return _estimate_text
	var cost := sim.shot_ap(u)
	var est := sim.hit_estimate(u, target)
	var dist := sim.distance_m(u, target)
	var t := ""
	if est["rounds"] > 1:
		t = "Burst of %d: about %.1f hits   (%d AP)" % [est["rounds"], est["expected"], cost]
	else:
		t = "Hit chance %d%%   (%d AP)" % [roundi(est["chance"] * 100.0), cost]
	t += "   %d m" % roundi(dist)
	if not sim.can_see(u, target):
		t += "   no clear sight"
	if e["mag"] <= 0:
		t += "\nEmpty: reload first [F]"
	elif cost > u.ap:
		t += "\nNot enough AP"
	else:
		t += "\nClick to fire"
	_estimate_key = key
	_estimate_text = t
	return t


func _draw_path(path: Array) -> void:
	if path.size() < 2:
		return
	var im: ImmediateMesh = _path_line.mesh
	im.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	for c in path:
		im.surface_add_vertex(sim.walk.world_pos(c) + Vector3(0, 0.12, 0))
	im.surface_end()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE, KEY_ENTER:
				_on_button("end")
			KEY_TAB:
				_on_button("next")
			KEY_F:
				_on_button("reload")
			KEY_X:
				_on_button("switch")
			KEY_F1:
				get_tree().change_scene_to_file("res://scenes/test_range.tscn")
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_click()


func _click() -> void:
	if _busy or sim.outcome != BattleSim.ONGOING or sim.side_to_move != BattleSim.HOUSE:
		return
	var pick := _pick()
	if pick.has("unit"):
		var u: BattleSim.Unit = pick["unit"]
		if u.side == BattleSim.HOUSE:
			_select(u)
		elif _selected != null:
			var ev := sim.shoot(_selected, u)
			if ev.is_empty():
				_log_line("[color=#ffb0a0]Can't fire: %s[/color]" % ("reload first" if _selected.weapon()["mag"] <= 0 else "not enough AP"))
			else:
				_play(ev)
	elif pick.has("cell") and _selected != null:
		var ev := sim.move_to(_selected, pick["cell"])
		if not ev.is_empty():
			_play(ev)


func _on_button(which: String) -> void:
	if _busy or sim.outcome != BattleSim.ONGOING or sim.side_to_move != BattleSim.HOUSE:
		return
	match which:
		"end":
			_busy = true
			_refresh()
			_play(sim.end_turn())
		"next":
			var house := sim.living(BattleSim.HOUSE)
			if house.is_empty():
				return
			var i := house.find(_selected)
			for k in house.size():
				var u: BattleSim.Unit = house[(i + 1 + k) % house.size()]
				if u.ap > 0 or k == house.size() - 1:
					_select(u)
					cam.target = sim.feet(u)
					break
		"reload":
			if _selected != null:
				var ev := sim.reload(_selected)
				if ev.is_empty():
					_log_line("[color=#ffb0a0]Can't reload: already full or not enough AP.[/color]")
				_play(ev)
		"switch":
			if _selected != null:
				sim.switch_weapon(_selected)
				_refresh()


# --- playback ----------------------------------------------------------------------------------

func _play(events: Array) -> void:
	_busy = true
	var chunk: Array = []
	for e in events:
		if e["t"] == "group":
			await _play_chunk(chunk)
			chunk = []
		else:
			chunk.append(e)
	await _play_chunk(chunk)
	_busy = false
	_refresh()
	if sim.outcome != BattleSim.ONGOING:
		_show_end()


func _play_chunk(chunk: Array) -> void:
	if chunk.is_empty():
		return
	var longest := 0.0
	for e in chunk:
		if e["t"] == "enter":
			# Place at the spawn cell: the first move event starts from there.
			var fig: Node3D = _figures[e["id"]]
			var first: Vector2i = sim.units[e["id"]].cell
			for m in chunk:
				if m["t"] == "move" and m["id"] == e["id"]:
					first = m["path"][0]
					break
			fig.position = sim.walk.world_pos(first)
			fig.visible = true
	for e in chunk:
		if e["t"] == "move":
			longest = maxf(longest, _animate_move(e))
	if longest > 0.0:
		await get_tree().create_timer(longest).timeout
	var shots := false
	for e in chunk:
		match e["t"]:
			"shot":
				var shooter: BattleSim.Unit = sim.units[e["id"]]
				fx.muzzle(e["from"], e["to"], shooter.side == BattleSim.ENEMY)
				fx.tracer(e["from"], e["to"], not _hits_body(e["to"]))
				_tracer(e["from"], e["to"], Color(1.0, 0.95, 0.7, 0.45))
				shots = true
			"walls":
				dressing.refresh_supports()
			"melee":
				var a: BattleSim.Unit = sim.units[e["id"]]
				var b: BattleSim.Unit = sim.units[e["target"]]
				_tracer(_figures[a.id].position + Vector3(0, 1.2, 0), _figures[b.id].position + Vector3(0, 1.0, 0), Color("ff4030"))
				fx.puff(_figures[b.id].position)
				shots = true
			"hit":
				_flash(e["id"])
				if _labels.has(e["id"]):
					var u: BattleSim.Unit = sim.units[e["id"]]
					_labels[e["id"]].text = "%s\n%d/%d" % [_short(u), e["hp"], u.hp_max]
			"death":
				_fall(e["id"])
				fx.puff(_figures[e["id"]].position, sim.units[e["id"]].kind == "riders")
			"fled":
				_figures[e["id"]].visible = false

			"log":
				var txt: String = e["text"]
				_log_line("[color=#a0e0a0]%s[/color]" % txt if txt.ends_with("runs!") else txt)
	if shots:
		await get_tree().create_timer(0.35).timeout


func _animate_move(e: Dictionary) -> float:
	var fig: Node3D = _figures[e["id"]]
	var path: Array = e["path"]
	var u: BattleSim.Unit = sim.units[e["id"]]
	var step := MOVE_STEP_S if u.side == BattleSim.HOUSE else minf(MOVE_STEP_S, 1.4 / path.size())
	var tw := create_tween()
	for i in range(1, path.size()):
		tw.tween_property(fig, "position", sim.walk.world_pos(path[i]), step)
	_pose(u)
	var secs := step * (path.size() - 1)
	var heavy := u.kind == "riders" or u.kind == "horse" or u.side == BattleSim.ENEMY
	fx.dust_trail(fig, secs, heavy)
	return secs


## True if a round ending here stopped in a man or horse (no dust spurt then).
func _hits_body(p: Vector3) -> bool:
	for u in sim.units:
		if u.waiting:
			continue
		var f := sim.feet(u)
		if Vector2(p.x - f.x, p.z - f.z).length() < maxf(u.radius, 0.45) + 0.15 and p.y >= f.y - 0.1 and p.y <= f.y + u.height + 0.2:
			return true
	return false


func _tracer(a: Vector3, b: Vector3, col: Color) -> void:
	var mi := MeshInstance3D.new()
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_LINES)
	im.surface_add_vertex(a)
	im.surface_add_vertex(b)
	im.surface_end()
	mi.mesh = im
	var mat := _flat_mat(col, true)
	mi.material_override = mat
	add_child(mi)
	var tw := create_tween()
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.6)
	tw.tween_callback(mi.queue_free)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA


func _flash(id: int) -> void:
	var body: MeshInstance3D = _bodies[id]
	var mat: StandardMaterial3D = body.material_override
	var base := mat.albedo_color
	if _flashes.has(id):
		_flashes[id].kill()
		base = HOUSE_COLOR if sim.units[id].side == BattleSim.HOUSE else ENEMY_COLOR
		if sim.units[id].side == BattleSim.NEUTRAL:
			base = Color("7a5230")
	mat.albedo_color = Color("ff3020")
	var tw := create_tween()
	tw.tween_property(mat, "albedo_color", base, 0.4)
	_flashes[id] = tw


func _fall(id: int) -> void:
	if _flashes.has(id):
		_flashes[id].kill()
		_flashes.erase(id)
	var fig: Node3D = _figures[id]
	var tw := create_tween()
	tw.tween_property(fig, "rotation_degrees:x", 88.0, 0.3)
	var body: MeshInstance3D = _bodies[id]
	(body.material_override as StandardMaterial3D).albedo_color = DEAD_COLOR
	if _labels.has(id):
		_labels[id].visible = false


func _show_end() -> void:
	_end_panel.visible = true
	if sim.outcome == BattleSim.WON:
		_end_label.text = "Victory\nThe bands are broken and the camp holds."
	else:
		_end_label.text = "Defeat\nThe House is overrun in the half-built redoubt."
	_log_line("[b]%s on turn %d.[/b]" % ["Victory" if sim.outcome == BattleSim.WON else "Defeat", sim.turn])
