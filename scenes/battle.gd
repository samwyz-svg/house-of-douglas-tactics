## The battle: Tofrek, 1885, or a points battle on a generated map (see
## BattleChoice; the setup screen, muster.gd, fills it in).
## The line-up is picked on the squad screen, squad_picker.gd.
## Presentation only. Every rule lives in sim/BattleSim; this scene turns
## clicks into sim actions and plays back the events the sim returns.
##
## Controls: left-click a House unit to select it, left-click ground to move,
## left-click an enemy to shoot. Space ends the turn, Tab picks the next unit,
## F reloads, X switches weapon. Camera: WASD, Q/E, wheel, right-drag, Home; C
## picks how much it moves by itself. Hold Shift to speed up playback.
## Playback itself (timing, close-ups, banners) is in BattleDirector.
##
## Deployment (battles with a "deploy" block, e.g. Tofrek): before turn 1 the
## enemy is not on the map. Click a soldier, then a highlighted cell to put him
## there; Shift-click a comrade to swap places; R turns the selected soldier
## 45 degrees. "Start battle" (Enter) begins turn 1.
extends Node3D

const HOUSE_COLOR := Color("4f5a34")
const HOUSE_SASH := Color("b3261e")
const ENEMY_COLOR := Color("e6dcc4")
const DEAD_COLOR := Color("5a4f45")
const TOFREK_VIEW := [Vector3(32, 2, 54), -35.0]   # camera target and yaw
const LOOK_YAW := {"n": 0.0, "w": 90.0, "s": 180.0, "e": -90.0}
const TOWARD := {"n": Vector3(0, 0, -1), "w": Vector3(-1, 0, 0), "s": Vector3(0, 0, 1), "e": Vector3(1, 0, 0)}

var battle_key := "tofrek"
var layout: Dictionary = {}        # of a generated map, see RegionMap.build; empty for Tofrek
var data: GameData
var grid: VoxelGrid
var world: VoxelWorld
var cam: OrbitCamera
var sim: BattleSim

var _figures: Dictionary = {}       # unit id -> Node3D
var _stance_bar: VBoxContainer
var _labels: Dictionary = {}        # unit id -> Label3D
var _looks: Dictionary = {}         # House unit id -> the armour its men are seen in
var _faces: Dictionary = {}         # House unit id -> the head each of its men wears
var _marks: Dictionary = {}         # enemy unit id -> band-colour marker
var _selected: BattleSim.Unit = null
var _reach: Dictionary = {}
var _reach_mm: MultiMeshInstance3D
var _glow: MeshInstance3D           # soft marker on the ground under the selected unit
var _hover_cell: MeshInstance3D
var _path_line: MeshInstance3D
var _cover_marks: MultiMeshInstance3D   # bars on the sides of a cell that have cover
var _states: Dictionary = {}       # unit id -> Label3D: "!" suppressed, "!!" pinned
var _busy := false
var _aiming := ""                  # ability waiting for a target

var _status: Label                  # turn and enemy count, top centre
var _card: UnitCard                 # the selected unit, top left
var _tip: Label
var _asking := false               # the Ask button waits for an enemy to be clicked
var _answer := {}                  # his last answer: Confidence.answer, and the key it is good for
const IN_THE_WAY := Color("ffb43c")        # comrades in the line of fire
var _way_rings: Array[MeshInstance3D] = []
var _log: RichTextLabel
var _end_panel: PanelContainer
var _end_label: Label
var _buttons: Dictionary = {}
var _bar: Control                   # the buttons shown once the battle is on
var _unit_bar: HBoxContainer        # what the selected unit can do: abilities, reload, switch
var _ability_bar: HBoxContainer
var _turn_bar: VBoxContainer
var _hint: Label                    # what the ability under the cursor does
var _ui: Control                    # everything but banners; hidden in close-ups
var _deploy_bar: HBoxContainer
var _deploy_any: Dictionary = {}    # cell -> true: where any House unit may deploy
var _roster_panel: SquadPicker
var _squad_ring: MeshInstance3D     # how far the selected squad's NCO reaches
var dressing: TofrekDressing
var fx: BattleFx
var director: BattleDirector
var sound: BattleSound
var intents: IntentMarkers
var _guns: Array[GunModel] = []     # by number, as in sim.guns
var _fires: Array = []              # lights of the camp fires
var _goal_labels: Array[Label3D] = []   # over the zones or spots of the goal, by number
var _exit_label: Label3D
var _blast_ring: MeshInstance3D     # what a stick or a grenade would reach
var _momentum: ProgressBar
var _momentum_label: Label


func _ready() -> void:
	data = GameData.load_all()
	if data.ok():
		print("data ok: %d weapons" % data.weapons.size())
	else:
		printerr("DATA ERRORS: ", data.errors)
	var t0 := Time.get_ticks_msec()
	_load_map()
	_build_environment()
	world = VoxelWorld.new()
	add_child(world)
	world.setup(_drawn_grid(), data, layout.get("tracks", TofrekDressing.TRACKS))
	_build_scatter()
	dressing = TofrekDressing.new()
	dressing.name = "Dressing"
	add_child(dressing)
	_dress()
	fx = BattleFx.new()
	fx.name = "Fx"
	add_child(fx)
	sound = BattleSound.new()
	sound.name = "Sound"
	add_child(sound)
	sound.setup(data)
	sim = _make_sim()
	print("map built, battle ready in %d ms: %d units" % [Time.get_ticks_msec() - t0, sim.units.size()])
	cam = OrbitCamera.new()
	cam.bounds = AABB(Vector3.ZERO, Vector3(grid.sx, 0, grid.sz) * world.voxel_m)
	cam.target = TOFREK_VIEW[0]
	cam.yaw_deg = TOFREK_VIEW[1]
	if not layout.is_empty():
		cam.target = _camp_middle()                       # over the House's shoulder
		cam.yaw_deg = LOOK_YAW[layout["main"]] + 20.0
	cam.pitch_deg = 46.0
	cam.distance = 27.0
	cam.fov = 52.0
	cam.far = 600.0
	add_child(cam)
	_build_markers()
	for u in sim.units:
		_make_figure(u)
	_build_mission()
	_build_ui()
	_welcome()


## Decides on battle_key, grid and layout.
func _load_map() -> void:
	if BattleChoice.campaign != null:
		BattleChoice.campaign.data = data
		BattleChoice.skirmish = BattleChoice.campaign.options()
	if BattleChoice.skirmish.is_empty():
		grid = MapLibrary.for_battle(battle_key, data)
		if BattleChoice.campaign == null:          # a campaign sees to it itself
			Skirmish.hand_built(data, data.battles[battle_key]["bands"])
		return
	var made := Skirmish.make(data, BattleChoice.skirmish)
	battle_key = Skirmish.KEY
	grid = made["grid"]
	layout = made["layout"]


## The blocks as the player sees them.
func _drawn_grid() -> VoxelGrid:
	return grid


func _dress() -> void:
	dressing.build(grid, data, world, layout)
	dressing.people = func() -> Array:
		return [] if sim == null else sim.units.filter(func(u): return u.active() and not u.hidden).map(func(u): return u.cell)
	var dogs := Dogs.new()
	dogs.name = "Dogs"
	add_child(dogs)
	dogs.props = dressing.prop_ground()
	dogs.build(layout.get("dogs", []), grid, int(data.material_by_key["earth"]["id"]), world.voxel_m)
	dogs.busy = func(p: Vector3) -> bool:
		return _figures.values().any(func(f): return is_instance_valid(f) and f.position.distance_squared_to(p) < 1.0)


func _make_sim() -> BattleSim:
	if BattleChoice.campaign != null:
		BattleChoice.campaign.set_up(battle_key)
	return BattleSim.create(data, battle_key, grid)


func _make_director() -> BattleDirector:
	return BattleDirector.new()


func _welcome() -> void:
	var b: Dictionary = data.battles[battle_key]
	_log_line("[b]%s.[/b] %s" % [b["name"], b.get("briefing", "Hold them off until every band has broken.")])
	if sim.deploying:
		_log_line("[color=#ffe08a]Deployment.[/color] %sClick a soldier, then a highlighted cell to place him (Shift-click a comrade to swap, R to turn). Press Start battle when ready." % ("The enemy is not in sight yet. " if b.get("goal", {}).get("kind", "guard") == "guard" else ""))
	else:
		_log_line("Click a House soldier (slouch hat, red scarf) to select. Click ground to move, an enemy to shoot.")
	_select(sim.living(BattleSim.HOUSE)[0])
	if sim.deploying:
		_apply_lineup.callv(_saved_squads())
		_open_roster()


## The middle of a generated map's camp; of the map itself at Tofrek.
func _camp_middle() -> Vector3:
	if layout.is_empty():
		return Vector3(48, 0, 48)
	var c: Array = layout["camp"]
	return Vector3((c[0] + c[2] + 1) * 0.5, 2, (c[1] + c[3] + 1) * 0.5)


## Where this battle's line-up is remembered: one per points limit on generated maps.
func _lineup_key() -> String:
	if BattleChoice.campaign != null:
		return BattleChoice.campaign.lineup_key()
	return battle_key if layout.is_empty() else "%s%s_%d" % [battle_key, data.battles[battle_key].get("mission", ""), sim.budget]


# --- scene building ------------------------------------------------------------------

func _build_environment() -> void:
	match data.battles[battle_key].get("light", ""):
		"night":
			Lighting.night(self)
			return
		"dawn":
			Lighting.dawn(self)
			return
	# Sky, sun, fill light and haze: see TofrekDressing.make_environment.
	TofrekDressing.make_environment(self)


## Bushes and grasses (Plants), and billboard sprites (ChatGPT's art/tofrek/scatter) for
## twigs and rocks. The scrub itself is drawn only this way (its voxels are not
## meshed); the rules still use the scrub voxels underneath for sight and movement.
## One MultiMesh per sprite keeps it to a couple of dozen draw calls.
const SCATTER_DIR := "res://art/tofrek/scatter/"


func _build_scatter() -> void:
	var scrub_id := int(data.material_by_key["scrub"]["id"]) if data.material_by_key.has("scrub") else -1
	var earth_id := int(data.material_by_key["earth"]["id"])
	var vm := world.voxel_m
	var picks: Dictionary = {}      # sprite index (1..24) -> Array of [pos, size]
	var bushes := Plants.new()
	var patchy := FastNoiseLite.new()          # grass grows in patches
	patchy.seed = 1885
	patchy.frequency = 0.07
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
				bushes.add(_scatter_spot(x, ground, z, h2, h3), "thicket" if tall > 2 else "lone", h1 * 65536 + h2 * 256 + h3)
				continue
			elif m == earth_id:
				if h1 >= 34:
					_grass(bushes, patchy, x, top, z, [h1, h2, h3])
					continue
				elif h1 < 9:
					idx = 17 + h2 % 8
					size = 0.5 + float(h3) / 255.0 * 0.6
				elif h1 >= 16 and h1 < 20:
					bushes.add(_scatter_spot(x, top, z, h2, h3), "low", h1 * 65536 + h2 * 256 + h3)
					continue
				elif h1 >= 20:
					idx = [17, 18, 19, 20, 21, 22, 23, 24][h2 % 8]   # pebbles, twigs, rock clusters
					size = 0.45 + float(h3) / 255.0 * 0.5
			if idx < 0:
				continue
			if not picks.has(idx):
				picks[idx] = []
			picks[idx].append([_scatter_spot(x, top, z, h2, h3), size])
	add_child(bushes)
	bushes.build()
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
	print("scatter: %d sprites, %d plants" % [total, bushes.count()])


## Grass for one 1 m cell of bare earth, or none: dry kinds in patches in the open, sedge and reeds by
## wells and along stream beds, a little wheat gone wild near houses, and a few flowers in both places. h: three hashes.
func _grass(plants: Plants, patchy: FastNoiseLite, x: int, top: int, z: int, h: Array) -> void:
	var c := Vector2(x + 1, z + 1) * world.voxel_m
	for t in layout.get("tracks", TofrekDressing.TRACKS):
		if Geometry2D.get_closest_point_to_segment(c, Vector2(t[0], t[1]), Vector2(t[2], t[3])).distance_to(c) < t[4]:
			return
	var roll := float((h[1] * 256 + h[2]) % 1000) / 1000.0
	var kind := "dry"
	var chance := 0.02 + 0.55 * clampf(patchy.get_noise_2d(c.x, c.y) * 2.2, 0.0, 1.0)
	for w: Rect2i in layout.get("water", []):
		if Rect2(w).grow(1.5).has_point(c):
			kind = "flowers" if h[0] % 5 == 0 else "wet"
			chance = 0.3
	if kind == "dry":
		for r: Rect2i in layout.get("houses", []):
			if Rect2(r).grow(6.0).has_point(c) and h[0] % 9 == 0:
				kind = "wheat"
				chance = 0.6
			elif Rect2(r).grow(3.0).has_point(c) and h[0] % 9 == 1:
				kind = "flowers"                                  # somebody's garden
				chance = 0.7
	if roll >= chance:
		return
	var at := _scatter_spot(x, top, z, h[1], h[2])
	plants.add(at, kind, h[0] * 65536 + h[1] * 256 + h[2])
	if kind != "wheat" and h[0] % 3 == 0:                 # often a second, close by
		plants.add(at + Vector3(0.35 - 0.7 * float(h[1]) / 255.0, 0, 0.35 - 0.7 * float(h[2]) / 255.0), kind, h[0] * 7 + h[1])


## Somewhere in the 1 m cell whose first voxel is (x, z), standing on voxel `top`.
func _scatter_spot(x: int, top: int, z: int, h2: int, h3: int) -> Vector3:
	var vm := world.voxel_m
	return Vector3((x + 1) * vm + float(h2 % 7) / 7.0 * 0.6 - 0.3, (top + 1) * vm, (z + 1) * vm + float(h3 % 5) / 5.0 * 0.6 - 0.3)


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
	intents = IntentMarkers.new()
	add_child(intents)
	intents.visible = false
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

	_glow = MeshInstance3D.new()
	_glow.mesh = _glow_disc()
	_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_glow)

	_squad_ring = MeshInstance3D.new()
	var sm := TorusMesh.new()
	sm.outer_radius = float(data.rule("squad_range_m"))
	sm.inner_radius = sm.outer_radius - 0.14
	sm.rings = 96
	sm.ring_segments = 4
	_squad_ring.mesh = sm
	_squad_ring.visible = false
	add_child(_squad_ring)

	_hover_cell = MeshInstance3D.new()
	var hm := PlaneMesh.new()
	hm.size = Vector2(1, 1)
	hm.material = _flat_mat(Color(1, 1, 1, 0.45), true)
	_hover_cell.mesh = hm
	_hover_cell.visible = false
	add_child(_hover_cell)

	_cover_marks = MultiMeshInstance3D.new()
	var bars := MultiMesh.new()
	bars.transform_format = MultiMesh.TRANSFORM_3D
	var bar := BoxMesh.new()
	bar.size = Vector3(0.4, 0.14, 0.4)
	bar.material = _flat_mat(Color("6fc3ff"), true)
	bar.material.no_depth_test = true          # the cover itself must not hide them
	bars.mesh = bar
	_cover_marks.multimesh = bars
	add_child(_cover_marks)

	_path_line = MeshInstance3D.new()
	_path_line.mesh = ImmediateMesh.new()
	_path_line.material_override = _flat_mat(Color("fff6c8"), true)
	add_child(_path_line)


## A faint pool of shade with a soft pale rim: it reads as "this one" on bright sand
## and at night without hiding the ground. GLOW is its rim, GLOW_M its width.
const GLOW := Color(1.0, 0.93, 0.74, 0.8)
const GLOW_SHADE := Color(0.12, 0.08, 0.03, 0.3)
const GLOW_M := 2.3


func _glow_disc() -> PlaneMesh:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.6, 0.7, 0.8, 1.0])
	g.colors = PackedColorArray([Color(GLOW_SHADE, 0.12), GLOW_SHADE, GLOW, GLOW_SHADE, Color(GLOW_SHADE, 0.0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 128
	t.height = 128
	var m := _flat_mat(Color.WHITE, true)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = t
	m.render_priority = 1                  # over the movement squares
	var disc := PlaneMesh.new()
	disc.size = Vector2(GLOW_M, GLOW_M)
	disc.material = m
	return disc


# --- what a mission adds ---------------------------------------------------------------

## Fixed guns, camp fires, and marks for the places that matter.
func _build_mission() -> void:
	_blast_ring = MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.outer_radius = 1.0
	ring.inner_radius = 0.95
	ring.rings = 64
	ring.ring_segments = 4
	ring.material = _flat_mat(Color("ff8a4a"), true)
	(ring.material as StandardMaterial3D).no_depth_test = true
	_blast_ring.mesh = ring
	_blast_ring.visible = false
	add_child(_blast_ring)
	for gun in sim.guns:
		var g := GunModel.make(gun.key)
		add_child(g)
		_guns.append(g)
		var at := sim.walk.world_pos(gun.cell)
		var toward := _camp_middle() - at
		if gun.key == "corner_mg":
			toward = -toward                             # outward, over the corner
		toward.y = 0.0
		g.face(toward)
		g.position = at + toward.normalized() * 0.55
		g.visible = gun.here
	for f in layout.get("fires", []) if data.battles[battle_key].has("mission") else []:
		_fires.append(Lighting.fire(self, sim.walk.world_pos(f[0]), float(f[1])))
	if sim.goal == null:
		return
	for n in sim.goal.zones.size():
		if sim.goal.kind != "scout":
			_outline(sim.goal.zones[n], Color("ffd24a"))
		_goal_labels.append(_place_label(sim.walk.world_pos(sim.goal.spot(n)) + Vector3(0, 4.5, 0), ""))
	for n in sim.goal.stores.size():
		_goal_labels.append(_place_label(sim.walk.world_pos(sim.goal.stores[n]) + Vector3(0, 3.2, 0), ""))
	if sim.goal.exit.has_area():
		_outline(sim.goal.exit, Color("8fd0ff"))
		_exit_label = _place_label(sim.walk.world_pos(sim.goal.exit.get_center()) + Vector3(0, 2.2, 0), "Way out")
		_exit_label.modulate = Color("8fd0ff")
	_show_goal()


func _place_label(at: Vector3, text: String) -> Label3D:
	var l := _head_label(0.0)
	l.position = at
	l.text = text
	add_child(l)
	return l


## A thin line round a rectangle of cells, laid over the ground.
func _outline(r: Rect2i, colour: Color) -> void:
	var mi := MeshInstance3D.new()
	var im := ImmediateMesh.new()
	mi.mesh = im
	mi.material_override = _flat_mat(colour, true)
	add_child(mi)
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var ends := [Vector2(r.position), Vector2(r.end.x, r.position.y), Vector2(r.end), Vector2(r.position.x, r.end.y)]
	for k in 4:
		var a: Vector2 = ends[k]
		var b: Vector2 = ends[(k + 1) % 4]
		var out := (b - a).normalized().orthogonal() * 0.08
		var steps := int(a.distance_to(b) * 2.0)
		for i in steps:
			var p := a.lerp(b, float(i) / steps)
			var q := a.lerp(b, float(i + 1) / steps)
			for c in [p - out, p + out, q + out, p - out, q + out, q - out]:
				im.surface_add_vertex(Vector3(c.x, _ground(c) + 0.08, c.y))
	im.surface_end()


func _ground(p: Vector2) -> float:
	return (grid.column_top(clampi(int(p.x * 2.0), 0, grid.sx - 1), clampi(int(p.y * 2.0), 0, grid.sz - 1)) + 1) * 0.5


## The names over the places, with a tick on those that are done.
func _show_goal() -> void:
	if sim.goal == null:
		return
	var names: Array = sim.goal.def.get("names", [])
	for n in sim.goal.zones.size():
		var ok: bool = sim.goal.done[n]
		_goal_labels[n].text = ("✓ " if ok else "") + (names[n] if n < names.size() else "")
		_goal_labels[n].modulate = Color("9fe08a") if ok else Color("ffd24a")
	for n in sim.goal.stores.size():
		_goal_labels[n].text = "Burning" if sim.goal.burnt[n] else "Stores"
		_goal_labels[n].modulate = Color("ff6a50") if sim.goal.burnt[n] else Color("ffd24a")


## A store that has been set on fire.
func burn_store(n: int) -> void:
	_fires.append(Lighting.fire(self, sim.walk.world_pos(sim.goal.stores[n]) + Vector3(0.5, 1.0, 0.5), 7.0, 2.4))
	_show_goal()


func _make_figure(u: BattleSim.Unit) -> void:
	var fig := UnitFigure.new()
	add_child(fig)
	if u.waiting or u.hidden:
		fig.visible = false
	else:
		fig.position = sim.feet(u)
	var faces := _faces_for(u)
	var look := ArmourLook.of(sim, u)
	_looks[u.id] = look
	fig.setup(_model_for(u), u.kind == "riders", faces[0] if not faces.is_empty() else "", look)
	if data.units[u.key].has("dressings"):
		fig.add_medic_kit()
	if u.slung.is_empty() and not u.shield.is_empty():
		fig.carry_shield()
	for i in range(1, u.members):
		var own := u.weapons.filter(func(e): return not e.has("gun"))
		var gun: Dictionary = own[1 if own.size() > 1 and not own[1]["w"].get("sidearm", false) else 0]
		fig.add_mate("house_rifleman", gun["key"], faces[i] if i < faces.size() else "", look)
	if not u.slung.is_empty():
		for f in [fig] + fig.mates:
			f.add_scout_kit()
	_arm(fig, u)
	# Start facing the fight: the House looks west and south, enemies east and north.
	if u.kind == "horse":
		fig.face_now(Vector3(sin(u.id * 1.7), 0, cos(u.id * 1.7)))
		fig.tint_horse([1.0, 0.55, 0.8, 0.35][u.id % 4])
	elif u.side == BattleSim.HOUSE:
		fig.face_now(Vector3(-1, 0, 0.6) if layout.is_empty() else TOWARD[layout["main"]])
	else:
		fig.face_now(_camp_middle() - sim.feet(u))
	_figures[u.id] = fig
	var top := 2.6 if u.kind == "riders" else (2.1 if u.kind == "horse" else u.stand_height)
	if u.side == BattleSim.ENEMY:
		# Band colour above the head, so mobs read at a glance.
		var mark := MeshInstance3D.new()
		var mc := SphereMesh.new()
		mc.radius = 0.09
		mc.height = 0.18
		mark.mesh = mc
		if sim.resolve(sim.bands[u.band])["name"] == "Resolute":     # a diamond: these don't run easily
			var gem := BoxMesh.new()
			gem.size = Vector3.ONE * 0.17
			mark.mesh = gem
			mark.rotation_degrees = Vector3(45, 0, 35)
		mark.material_override = _flat_mat(Color.html(sim.bands[u.band].color), true)
		mark.position = Vector3(0, top + 0.25, 0)
		fig.add_child(mark)
		_marks[u.id] = mark
		var st := _head_label(top + 0.55)
		st.font_size = 34
		fig.add_child(st)
		_states[u.id] = st
	if u.side == BattleSim.HOUSE:
		var lbl := _head_label(top + 0.5)
		fig.add_child(lbl)
		_labels[u.id] = lbl
	_pose(u)


## What he carries: a gun in both hands, or a sword with a pistol in the other hand.
func _arm(fig: UnitFigure, u: BattleSim.Unit) -> void:
	if not u.slung.is_empty():
		var thrown := u.standing() - u.axes               # the leader throws first
		fig.scout_arms(u.weapon()["key"], not u.shield.is_empty(), thrown <= 0)
		for i in fig.mates.size():
			fig.mates[i].scout_arms(fig.mates[i].gun_key, not u.shield.is_empty(), thrown <= i + 1)
		return
	if u.weapons.is_empty() or (u.side == BattleSim.HOUSE and not u.melee.is_empty()):
		fig.hold(u.melee.get("key", ""))
		if not u.weapons.is_empty():
			fig.hold_pistol(u.weapon()["key"])
	else:
		fig.hold(u.weapon()["key"])
	if not u.weapons.is_empty() and u.weapon().has("gun") and not u.weapon()["w"].has("blast"):
		fig.hold("")


func _head_label(y: float) -> Label3D:
	var lbl := Label3D.new()
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.fixed_size = true
	lbl.pixel_size = 0.0009
	lbl.font_size = 26
	lbl.outline_size = 8
	lbl.position = Vector3(0, y, 0)
	return lbl


## The heads a House unit's men wear. Each man keeps his face when the team is
## rebuilt, and a new man gets the face fewest others in the field wear.
func _faces_for(u: BattleSim.Unit) -> Array:
	if u.side != BattleSim.HOUSE:
		return []
	var mine: Array = _faces.get(u.id, []).slice(0, u.members)
	while mine.size() < u.members:
		if mine.is_empty() and u.key == "hero_marksman":
			mine.append(UnitFigure.OFFICER_HEAD)
			continue
		if data.units[u.key].has("head"):
			mine.append(data.units[u.key]["head"])
			continue
		var worn := {}
		for id in _faces:
			if id != u.id and not sim.units[id].waiting:
				for h in _faces[id]:
					worn[h] = worn.get(h, 0) + 1
		for h in mine:
			worn[h] = worn.get(h, 0) + 100         # never two alike in one team
		var best := ""
		for h in UnitFigure.HOUSE_HEADS:
			if data.units.values().any(func(d): return d.get("head", "") == h):
				continue                           # that face is an NCO's
			if best == "" or worn.get(h, 0) < worn.get(best, 0):
				best = h
		mine.append(best)
	_faces[u.id] = mine
	return mine


## Which prototype model stands in for a unit.
func _model_for(u: BattleSim.Unit) -> String:
	if u.kind == "horse":
		return "horse"
	if u.side == BattleSim.HOUSE:
		return data.units[u.key].get("model", "house_officer" if u.key == "hero_marksman" else "house_rifleman")
	if u.kind == "riders" or u.kind == "leader":
		return "enemy_rider"
	for w in u.weapons:
		if w["key"] in ["remington_rolling_block", "martini_henry", "muzzle_loader"]:
			return "enemy_rifle"
	return "enemy_spear"


func _pose(u: BattleSim.Unit) -> void:
	var fig: UnitFigure = _figures[u.id]
	if u.alive:
		fig.set_stance(u.posture())
		if not u.weapons.is_empty():
			_arm(fig, u)
	if _labels.has(u.id):
		var l: Label3D = _labels[u.id]
		l.text = "%s\n%d/%d%s" % [_short(u), u.hp, u.hp_max, _condition(u)]
		l.modulate = Color("ffffff") if u.hp > u.hp_max / 2 else Color("ffb0a0")


func _condition(u: BattleSim.Unit) -> String:
	var out := _state_words(u)
	var nco := sim.led_by(u)
	if nco != null:
		out.insert(0, "with " + nco.name.get_slice(" ", 1))
	return "" if out.is_empty() else "\n" + "\n".join(out)


## What he is doing, or what is being done to him, in a word or two each.
func _state_words(u: BattleSim.Unit) -> PackedStringArray:
	var out: PackedStringArray = []
	if u.bound:
		out.append("captive")
	if u.watch_ap > 0:
		out.append("on watch")
	if u.guarded:
		out.append("holding")
	if u.unseen:
		out.append("unseen")
	if not u.slung.is_empty() and not u.shield.is_empty():
		out.append("shield up")
	if u.in_cover:
		out.append("in cover")
	if u.aimed:
		out.append("aiming")
	out.append_array(sim.wound_words(u))
	if u.stance != BattleSim.STAND:
		out.append(data.rule("stances")[BattleSim.STANCES[u.stance]]["name"].to_lower())
	match sim.suppression_level(u):
		BattleSim.SUPPRESSED:
			out.append("suppressed")
		BattleSim.PINNED:
			out.append("pinned")
	return out


## The same for his card, which has room for what the label over his head leaves out.
func _card_words(u: BattleSim.Unit) -> PackedStringArray:
	var out := _state_words(u)
	if u.stance == BattleSim.STAND and u.posture() != BattleSim.STAND:
		out.append("ducking")
	if not u.in_cover and not u.cover.is_empty():
		out.append("beside cover")
	return out


## Marks an enemy as suppressed or pinned; for the House's men it is in their label.
func show_state(u: BattleSim.Unit, level: int) -> void:
	if _states.has(u.id):
		_states[u.id].text = ["", "!", "!!"][level]
		_states[u.id].modulate = Color("ffb040") if level == BattleSim.PINNED else Color("ffe9a0")
		if level == BattleSim.PINNED and u.active():
			_figures[u.id].set_stance(u.posture())          # he goes to ground
	elif _labels.has(u.id):
		_pose(u)


func _short(u: BattleSim.Unit) -> String:
	return u.name.replace("Hero (", "").replace(")", "").replace("officer", "Officer")


func _build_ui() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.theme = _button_theme()
	canvas.add_child(_ui)
	var layer := _ui
	director = _make_director()
	add_child(director)
	director.setup(self, canvas)
	_card = UnitCard.new()
	_card.position = Vector2(16, 16)
	layer.add_child(_card)

	# Top centre: whose turn it is, how the fight stands, and Momentum.
	var panel := _panel()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.offset_top = 16
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	layer.add_child(panel)
	_status = Label.new()
	_status.add_theme_font_size_override("font_size", 17)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var top := VBoxContainer.new()
	panel.add_child(top)
	top.add_child(_status)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	top.add_child(row)
	_momentum_label = Label.new()
	_momentum_label.add_theme_font_size_override("font_size", 15)
	row.add_child(_momentum_label)
	_momentum = ProgressBar.new()
	_momentum.max_value = sim.momentum_max()
	_momentum.show_percentage = false
	_momentum.custom_minimum_size = Vector2(180, 10)
	_momentum.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("e0a83c")
	fill.set_corner_radius_all(3)
	_momentum.add_theme_stylebox_override("fill", fill)
	var empty := StyleBoxFlat.new()
	empty.bg_color = Color(1, 1, 1, 0.16)
	empty.set_corner_radius_all(3)
	_momentum.add_theme_stylebox_override("background", empty)
	row.add_child(_momentum)
	show_momentum(sim.momentum)

	var logp := _panel()
	logp.anchor_left = 1.0
	logp.anchor_right = 1.0
	logp.offset_left = -400
	logp.offset_right = -16
	logp.offset_top = 16
	logp.offset_bottom = 140
	layer.add_child(logp)
	_log = RichTextLabel.new()
	_log.bbcode_enabled = true
	_log.scroll_following = true
	_log.custom_minimum_size = Vector2(360, 100)
	_log.add_theme_font_size_override("normal_font_size", 14)
	_log.add_theme_font_size_override("bold_font_size", 14)
	logp.add_child(_log)

	_bar = Control.new()
	_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_bar)

	# Settings, small and out of the way under the log.
	var small := HBoxContainer.new()
	small.anchor_left = 1.0
	small.anchor_right = 1.0
	small.offset_left = -400
	small.offset_right = -16
	small.offset_top = 148
	small.alignment = BoxContainer.ALIGNMENT_END
	small.add_theme_constant_override("separation", 6)
	small.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.add_child(small)
	_bar_button(small, "camera", "Camera [C]", Vector2(96, 28), 13)
	_bar_button(small, "sound", "Sound [M]", Vector2(96, 28), 13)

	# Bottom right: get on with the turn.
	_turn_bar = VBoxContainer.new()
	_turn_bar.anchor_left = 1.0
	_turn_bar.anchor_right = 1.0
	_turn_bar.anchor_top = 1.0
	_turn_bar.anchor_bottom = 1.0
	_turn_bar.offset_left = -176
	_turn_bar.offset_right = -16
	_turn_bar.offset_bottom = -16
	_turn_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_turn_bar.add_theme_constant_override("separation", 6)
	_bar.add_child(_turn_bar)
	_bar_button(_turn_bar, "next", "Next unit [Tab]", Vector2(160, 36), 15)
	var end := _bar_button(_turn_bar, "end", "End turn [Space]", Vector2(160, 52), 17)
	end.add_theme_color_override("font_color", Color("ffd24a"))

	# Bottom centre: everything the selected unit can do, in one row.
	_unit_bar = HBoxContainer.new()
	_unit_bar.anchor_right = 1.0
	_unit_bar.anchor_top = 1.0
	_unit_bar.anchor_bottom = 1.0
	_unit_bar.offset_top = -68
	_unit_bar.offset_bottom = -16
	_unit_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_unit_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_unit_bar.add_theme_constant_override("separation", 6)
	_bar.add_child(_unit_bar)
	_ability_bar = HBoxContainer.new()
	_ability_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ability_bar.add_theme_constant_override("separation", 6)
	_unit_bar.add_child(_ability_bar)
	_bar_button(_unit_bar, "reload", "Reload", ACTION_SIZE, 15)
	_bar_button(_unit_bar, "ask", "Ask\n[Z]  free", ACTION_SIZE, 15)
	_bar_button(_unit_bar, "switch", "Switch\n[X]", ACTION_SIZE, 15)
	_hint = Label.new()
	_hint.anchor_right = 1.0
	_hint.anchor_top = 1.0
	_hint.anchor_bottom = 1.0
	_hint.offset_top = -100
	_hint.offset_bottom = -74
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.add_theme_font_size_override("font_size", 16)
	_hint.add_theme_color_override("font_outline_color", Color.BLACK)
	_hint.add_theme_constant_override("outline_size", 6)
	layer.add_child(_hint)

	# Stances of the selected unit, bottom left.
	_stance_bar = VBoxContainer.new()
	_stance_bar.anchor_top = 1.0
	_stance_bar.anchor_bottom = 1.0
	_stance_bar.offset_left = 16
	_stance_bar.offset_bottom = -16
	_stance_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_stance_bar.add_theme_constant_override("separation", 6)
	layer.add_child(_stance_bar)
	for i in 3:
		var b := Button.new()
		b.custom_minimum_size = Vector2(140, 34)
		b.add_theme_font_size_override("font_size", 15)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(_on_stance.bind(i))
		b.mouse_entered.connect(_stance_hint.bind(i))
		b.mouse_exited.connect(_show_hint.bind(""))
		_stance_bar.add_child(b)

	# Deployment bar: shown instead of the turn buttons until the battle starts.
	_deploy_bar = HBoxContainer.new()
	_deploy_bar.anchor_left = 0.5
	_deploy_bar.anchor_right = 0.5
	_deploy_bar.anchor_top = 1.0
	_deploy_bar.anchor_bottom = 1.0
	_deploy_bar.offset_left = -340 if BattleChoice.campaign == null else -425
	_deploy_bar.offset_right = -_deploy_bar.offset_left
	_deploy_bar.offset_top = -64
	_deploy_bar.offset_bottom = -16
	_deploy_bar.add_theme_constant_override("separation", 10)
	layer.add_child(_deploy_bar)
	for spec in [["menu", "Other battle" if BattleChoice.campaign == null else _back_text()], ["units", "Choose squads"], ["next", "Next unit [Tab]"], ["auto", "Auto battle"], ["start", "Start battle [Enter]"]]:
		if spec[0] == "auto" and BattleChoice.campaign == null:
			continue
		var b := Button.new()
		b.text = spec[1]
		b.custom_minimum_size = Vector2(160, 44)
		b.add_theme_font_size_override("font_size", 16)
		b.pressed.connect(_on_button.bind(spec[0]))
		b.focus_mode = Control.FOCUS_NONE
		_deploy_bar.add_child(b)
	_bar.visible = not sim.deploying
	_deploy_bar.visible = sim.deploying

	_tip = Label.new()
	_tip.add_theme_font_size_override("font_size", 16)
	_tip.add_theme_color_override("font_outline_color", Color.BLACK)
	_tip.add_theme_constant_override("outline_size", 6)
	layer.add_child(_tip)

	if sim.deploying:
		_roster_panel = SquadPicker.new()
		layer.add_child(_roster_panel)
		_roster_panel.setup(sim, sound, Skirmish.battle_cost(data, data.battles[battle_key]))
		_roster_panel.done.connect(_on_squads_picked)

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
	again.visible = BattleChoice.campaign == null
	eb.add_child(again)
	var other := Button.new()
	other.text = "Set up another battle" if BattleChoice.campaign == null else _back_text()
	other.custom_minimum_size = Vector2(0, 44)
	other.pressed.connect(_to_muster)
	eb.add_child(other)


## Dark enough to read over sand and hay alike.
func _button_theme() -> Theme:
	var t := Theme.new()
	var looks := {"normal": Color(0.1, 0.08, 0.06, 0.84), "hover": Color(0.27, 0.22, 0.15, 0.94), "pressed": Color(0.36, 0.29, 0.18, 0.96), "disabled": Color(0.1, 0.08, 0.06, 0.6)}
	for state in looks:
		var box := StyleBoxFlat.new()
		box.bg_color = looks[state]
		box.set_corner_radius_all(4)
		box.content_margin_left = 8
		box.content_margin_right = 8
		t.set_stylebox(state, "Button", box)
	return t


const ACTION_SIZE := Vector2(112, 52)


## A button of the battle screen; _on_button does what it says.
func _bar_button(parent: Control, key: String, text: String, size: Vector2, font: int) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = size
	b.add_theme_font_size_override("font_size", font)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(_on_button.bind(key))
	parent.add_child(b)
	_buttons[key] = b
	return b


func _to_muster() -> void:
	get_tree().change_scene_to_file("res://scenes/muster.tscn" if BattleChoice.campaign == null else BattleChoice.campaign_scene())


func _back_text() -> String:
	return "Back to the map" if BattleChoice.campaign is WorldCampaign else "Back to camp"


func _panel() -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.08, 0.06, 0.82)
	style.set_content_margin_all(12)
	style.set_corner_radius_all(4)
	panel.add_theme_stylebox_override("panel", style)
	return panel


# --- choosing units ------------------------------------------------------------------------

func _on_squads_picked(picks: Dictionary, squads: Dictionary) -> void:
	_apply_lineup(picks, squads)
	var cfg := ConfigFile.new()
	cfg.load(BattleDirector.SETTINGS)
	cfg.set_value("squads", _lineup_key(), [picks, squads])
	cfg.save(BattleDirector.SETTINGS)
	_deploy_bar.visible = true


func _open_roster() -> void:
	_roster_panel.open()
	_deploy_bar.visible = false


## [picks, squads] as chosen last time; empty ones leave the battle's own default.
func _saved_squads() -> Array:
	return BattleChoice.saved_squads(_lineup_key())


## The men of the company who go out with each unit.
func _send_company() -> void:
	var names := BattleChoice.campaign.send(sim)
	for id in names:
		var u: BattleSim.Unit = sim.units[id]
		if u.members > 1:
			_log_line("%s: %s." % [u.name, ", ".join(names[id])])


## What a campaign battle cost, for the result panel.
func _losses(report: Dictionary) -> String:
	if report["again"]:
		return "The day does not count. Back to camp, and try again."
	var lines: PackedStringArray = []
	for what in ["dead", "wounded"]:
		if not report[what].is_empty():
			lines.append("%s: %s" % [what.capitalize(), ", ".join(report[what])])
	return "\n".join(lines) if not lines.is_empty() else "Everyone came back unhurt."


func _apply_lineup(picks: Dictionary, squads := {}) -> void:
	for e in sim.set_lineup(picks, squads):
		var fig: UnitFigure = _figures[e["id"]]
		if e["t"] == "place":
			fig.queue_free()               # the team may have changed size
			_make_figure(sim.units[e["id"]])
		else:
			fig.visible = false
	for u in sim.living(BattleSim.HOUSE):
		if ArmourLook.of(sim, u) != _looks[u.id]:
			_figures[u.id].queue_free()
			_make_figure(u)
	if BattleChoice.campaign != null and sim.deploying:
		BattleChoice.campaign.send(sim)            # his own men, so their HP and Nerve are the real ones
		for u in sim.living(BattleSim.HOUSE):
			_set_label(u, u.hp)
	_deploy_any.clear()
	for u in sim.living(BattleSim.HOUSE):
		for c in sim.deploy_cells(u):
			_deploy_any[c] = true
	_refresh()


# --- state display -------------------------------------------------------------------------

func _select(u: BattleSim.Unit) -> void:
	if u == null or not u.active() or u.side != BattleSim.HOUSE:
		return
	_selected = u
	_aiming = ""
	_asking = false
	_refresh()


func _refresh() -> void:
	if _selected != null and not _selected.active():
		_selected = null
	if _selected == null:
		for u in sim.living(BattleSim.HOUSE):
			_selected = u
			break
	_reach = {}
	var mm := _reach_mm.multimesh
	if sim.deploying:
		_show_deploy_zone(mm)
		return
	if _selected != null and sim.side_to_move == BattleSim.HOUSE and sim.outcome == BattleSim.ONGOING and sim.move_budget(_selected) > 0:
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
		mm.set_instance_color(k, _reach_colour(c))
	_glow.visible = _selected != null
	if _selected != null:
		_glow.position = sim.feet(_selected) + Vector3(0, 0.08, 0)
		_glow.scale = Vector3.ONE * (1.4 if _selected.members > 1 else 1.0)
	_show_squad_ring()
	_update_status()


func _reach_colour(c: Vector2i) -> Color:
	var legs := sim.move_ap(_selected, _reach, c)
	return Color(0.35, 0.85, 0.4, 0.28) if legs <= 1 else (Color(0.85, 0.85, 0.3, 0.24) if legs == 2 else Color(0.9, 0.55, 0.25, 0.2))


## Deployment highlight: the selected soldier's cells bright blue, the rest of
## the zone (other soldiers' cells) faint.
func _show_deploy_zone(mm: MultiMesh) -> void:
	var mine := {}
	if _selected != null:
		for c in sim.deploy_cells(_selected):
			mine[c] = true
	var cells: Array = _deploy_any.keys()
	mm.instance_count = cells.size()
	for k in cells.size():
		var c: Vector2i = cells[k]
		mm.set_instance_transform(k, Transform3D(Basis(), sim.walk.world_pos(c) + Vector3(0, 0.04, 0)))
		mm.set_instance_color(k, Color(0.35, 0.65, 1.0, 0.34) if mine.has(c) else Color(0.75, 0.82, 0.95, 0.22))
	_glow.visible = _selected != null
	if _selected != null:
		_glow.position = sim.feet(_selected) + Vector3(0, 0.08, 0)
		_glow.scale = Vector3.ONE * (1.4 if _selected.members > 1 else 1.0)
	_show_squad_ring()
	_update_status()


## The NCO of the selected unit's squad (himself if he is selected), or null.
func _selected_nco() -> BattleSim.Unit:
	if _selected == null:
		return null
	if _selected.nco:
		return _selected
	return sim.units[_selected.squad] if _selected.squad >= 0 else null


func _show_squad_ring() -> void:
	var nco := _selected_nco()
	_squad_ring.visible = nco != null and nco.active()
	if _squad_ring.visible:
		var ring: TorusMesh = _squad_ring.mesh
		if ring.outer_radius != sim.squad_range(nco):
			ring.outer_radius = sim.squad_range(nco)
			ring.inner_radius = ring.outer_radius - 0.14
		_squad_ring.position = sim.feet(nco) + Vector3(0, 0.12, 0)
		var m := _flat_mat(Color(Color(data.units[nco.key]["color"]), 0.75), true)
		m.no_depth_test = true          # or rises in the ground hide parts of it
		_squad_ring.material_override = m


## Who serves in the selected team; its lead man's skills are the team's.
func _crew_line() -> String:
	if _selected.men.size() < 2:
		return ""
	return "%s leads, with %s\n" % [_selected.men[0]["name"], ", ".join(_selected.men.slice(1).map(func(m): return m["name"]))]


## What the selected unit's squad means to it right now.
func _squad_line() -> String:
	var nco := _selected_nco()
	if nco == null:
		return ""
	if nco == _selected:
		var teams := sim.squad_of(nco)
		var near := teams.filter(func(x): return sim.led_by(x) != null).size()
		return "Leads %d %s, %d within his %d m" % [teams.size(), "team" if teams.size() == 1 else "teams", near, int(sim.squad_range(nco))]
	if not nco.active():
		return "%s is down: no squad bonus" % nco.name
	if sim.led_by(_selected) == null:
		return "%s is %d m away: too far to help (%d m)" % [nco.name, roundi(sim.distance_m(_selected, nco)), int(sim.squad_range(nco))]
	return "With %s: harder to suppress, +%d Nerve a turn. %s" % [nco.name, sim.squad_nerve(nco), _bonus_text(nco, _selected)]


## The NCO's own bonus, if this team gets it.
func _bonus_text(nco: BattleSim.Unit, team: BattleSim.Unit) -> String:
	var leads: Dictionary = data.units[nco.key]["leads"]
	if leads["units"].has(team.key):
		return leads["text"]
	return "Drilled as his own kind." if nco.perks.get("leads_all", false) else ""


## The line at the top of the screen.
func _turn_text() -> String:
	var where: String = data.battles[battle_key]["name"]
	if sim.deploying:
		return "%s   |   Deployment\nPlace your soldiers in the blue area%s, then Start battle" % [where, "s" if layout.has("also") else ""]
	var broken := sim.bands.filter(func(b): return b.broken).size()
	var seen := sim.living(BattleSim.ENEMY).filter(func(u): return not u.hidden).size()
	var bonus := Bonus.status(sim)
	return "%s   |   Turn %d   |   %s\n%sEnemies %s%d   |   Bands broken %d of %d" % [where, sim.turn,
		"Your turn" if sim.side_to_move == BattleSim.HOUSE else "Enemy turn", sim.goal.status() + "\n" if sim.goal != null else "",
		"seen " if not sim.night.is_empty() else "", seen, broken, sim.bands.size()] + ("\n" + bonus if bonus != "" else "")


func _update_status() -> void:
	_status.text = _turn_text()
	_momentum.get_parent().visible = _momentum_applies()
	_show_goal()
	_card.visible = _selected != null
	if _selected != null:
		var faces := _faces_for(_selected)
		_card.show_unit(sim, _selected, faces[0] if not faces.is_empty() else "", _card_words(_selected), _crew_line() + _squad_line())
	var can_act := not _busy and sim.side_to_move == BattleSim.HOUSE and sim.outcome == BattleSim.ONGOING
	for k in _buttons:
		_buttons[k].disabled = not can_act and k not in ["camera", "sound"]
	if _selected != null:
		_buttons["switch"].visible = _selected.weapons.size() > 1
		_buttons["ask"].visible = not sim.deploying and not (_selected.weapons.is_empty() and _selected.melee.is_empty())
		_buttons["ask"].modulate = Color("ffe08a") if _asking else Color.WHITE
		_buttons["reload"].visible = not _selected.weapons.is_empty()
		if _buttons["reload"].visible:
			_buttons["reload"].text = "Reload\n[F]  %d AP" % sim.reload_ap(_selected)
	show_momentum(sim.momentum)
	intents.visible = can_act and not sim.deploying
	if intents.visible:
		intents.update(sim)
	_update_abilities(can_act and not sim.deploying)
	_update_stances(can_act)
	for u in sim.units:
		if u.side == BattleSim.HOUSE and u.active():
			_pose(u)
		elif _states.has(u.id):
			show_state(u, sim.suppression_level(u) if u.active() else BattleSim.STEADY)


func _momentum_applies() -> bool:
	return not sim.deploying


## Called as each kill lands during playback, and again when it is over.
func show_momentum(now: int) -> void:
	_momentum.value = now
	var full := now >= sim.momentum_max()
	_momentum_label.text = "Momentum full: heroic move ready [5]" if full else "Momentum %d/%d" % [now, sim.momentum_max()]
	_momentum_label.modulate = Color("ffd24a") if full else Color.WHITE


# --- abilities -----------------------------------------------------------------------------

## The selected unit's abilities, with its heroic move last once the bar is full.
func _choices() -> Array:
	var out: Array = _selected.abilities.duplicate()
	for a in data.abilities.values():                  # what anyone can do in the right place
		if a.get("when_possible", false) and not sim.deploying and _place_allows(a["key"]):
			out.append(a["key"])
	if _selected.heroic != "" and sim.momentum >= sim.momentum_max():
		out.append(_selected.heroic)
	return out


## Is there anything beside the selected unit for such an ability?
func _place_allows(key: String) -> bool:
	if sim.goal == null or _selected.bound:
		return false
	if key == "set_fire":
		return sim.goal.store_beside(_selected) >= 0
	return key == "cut_thorn" and sim.goal.kind != "guard" and not sim.thorn_beside(_selected).is_empty()


func _choose_here(letter: String) -> void:
	for key in _choices() if _selected != null else []:
		if PLACE_KEYS.get(key, "") == letter:
			_choose_ability(key)
			return


func _update_abilities(can_act: bool) -> void:
	for b in _ability_bar.get_children():
		_ability_bar.remove_child(b)
		b.queue_free()
	_hint.text = ""
	if _selected == null or not can_act:
		_aiming = ""
		return
	var choices := _choices()
	for i in range(-1, choices.size()):
		var key: String = choices[i] if i >= 0 else "aim"      # everyone can aim, so it comes first
		var a: Dictionary = data.abilities[key]
		var heroic: bool = a.get("heroic", false)
		var b := Button.new()
		b.text = "%s\n[%s]  %s" % [a["name"] if key != "shield" else "Shield up" if _selected.shield.is_empty() else "Sling shield", "G" if i < 0 else "5" if heroic else PLACE_KEYS[key] if a.get("when_possible", false) else str(i + 1 if i < 4 else i + 2), _ability_cost(a)]
		if heroic:
			b.add_theme_color_override("font_color", Color("ffd24a"))
		var many := choices.size() > 6                       # a tight fit between the corner buttons
		b.custom_minimum_size = Vector2(96, ACTION_SIZE.y) if many else ACTION_SIZE
		b.add_theme_font_size_override("font_size", 13 if many else 15)
		b.focus_mode = Control.FOCUS_NONE
		var on := key == "aim" and _selected.aimed           # lit, as the stance he is in
		b.disabled = not on and sim.ability_problem(_selected, key) != ""
		if key == _aiming or on:
			b.modulate = Color("ffe08a")
		b.pressed.connect(_choose_ability.bind(key))
		b.mouse_entered.connect(_show_hint.bind(key))
		b.mouse_exited.connect(_show_hint.bind(""))
		_ability_bar.add_child(b)
	_show_hint("")


const PLACE_KEYS := {"cut_thorn": "T", "set_fire": "H", "check_on": "T", "take_goods": "H"}     # of what the place allows
const STANCE_KEYS := ["V", "B", "N"]
const STANCE_VERBS := ["Stand", "Kneel", "Lie down"]


func _update_stances(can_act: bool) -> void:
	_stance_bar.visible = can_act and _selected != null and _stances_apply() and not (_roster_panel != null and _roster_panel.visible)
	if not _stance_bar.visible:
		return
	for i in 3:
		var b: Button = _stance_bar.get_child(i)
		var on := _selected.stance == i
		b.text = "%s [%s]%s" % [STANCE_VERBS[i], STANCE_KEYS[i], "" if on or sim.deploying else "   %d AP" % sim.stance_ap()]
		b.disabled = not on and sim.stance_problem(_selected, i) != ""
		b.modulate = Color("ffe08a") if on else Color.WHITE


## The night raid has its own way of keeping low.
func _stances_apply() -> bool:
	return true


func _stance_hint(i: int) -> void:
	var st: Dictionary = sim.stance_rule(i)
	var parts: PackedStringArray = []
	if i == BattleSim.STAND:
		parts.append("Full speed. Ducks behind cover for free")
	else:
		parts.append("Harder to hit, recoil down to %d%%" % int(st["recoil_pct"]))
		if i == BattleSim.PRONE:
			parts.append("friends fire over them, but they can't fire over cover")
		if int(st["melee_pct"]) != 100:
			parts.append("%s times the harm hand to hand" % String.num(float(st["melee_pct"]) / 100.0, 1).trim_suffix(".0"))
		parts.append("moves at %d%% speed" % int(st["move_pct"]))
	_hint.text = ", ".join(parts) + "."


func _on_stance(i: int) -> void:
	if _busy or _selected == null or not _stances_apply() or sim.side_to_move != BattleSim.HOUSE or _selected.stance == i:
		return
	var why := sim.stance_problem(_selected, i)
	if why != "":
		_refuse("%s: %s." % [STANCE_VERBS[i], why])
		return
	_play(sim.set_stance(_selected, i))


func _ability_cost(a: Dictionary) -> String:
	if a.get("heroic", false):
		return "heroic"
	if a.get("passive", false):
		return "always on, %d Nerve" % a["nerve"]
	var parts: PackedStringArray = []
	if a["key"] == "overwatch":
		parts.append("all AP")
	elif sim.ability_ap(_selected, a["key"]) > 0:
		parts.append("%d AP" % sim.ability_ap(_selected, a["key"]))
	if sim.ability_nerve(_selected, a["key"]) > 0:
		parts.append("%d Nerve" % sim.ability_nerve(_selected, a["key"]))
	return ", ".join(parts)


## The hovered ability's description; with nothing hovered, the one being aimed.
func _show_hint(key: String) -> void:
	if key == "" and _asking:
		_hint.text = "Ask: click an enemy to hear how he feels about the shot, or Esc to cancel."
		return
	if key == "" and _aiming != "":
		_hint.text = "%s: click %s, or Esc to cancel." % [data.abilities[_aiming]["name"],
			{"ally": "one of your units", "enemy": "an enemy", "cell": "a spot on the ground"}[data.abilities[_aiming]["target"]]]
		return
	if key == "" or _selected == null:
		_hint.text = ""
		return
	var why := sim.ability_problem(_selected, key)
	_hint.text = data.abilities[key]["text"] + ("  (%s)" % why.capitalize() if why != "" and why != "always on" else "")


func _on_ability(i: int) -> void:
	if _selected != null and i < _choices().size():
		_choose_ability(_choices()[i])


func _aims_at_ground() -> bool:
	return _aiming != "" and data.abilities[_aiming]["target"] == "cell"


## The cell under the pointer, whether there is a man on it or not.
func _picked_cell(pick: Dictionary) -> Vector2i:
	return pick["unit"].cell if pick.has("unit") else pick.get("cell", Vector2i(-1, -1))


func _throw(c: Vector2i) -> void:
	var why := sim.throw_problem(_selected, _aiming, c)
	if why != "":
		_refuse("%s: %s." % [data.abilities[_aiming]["name"], why])
		return
	var ev := sim.throw_at(_selected, _aiming, c)
	_aiming = ""
	if not ev.is_empty():
		_play(ev)


func _throw_text(c: Vector2i) -> String:
	var a: Dictionary = data.abilities[_aiming]
	_blast_ring.visible = c.x >= 0
	if c.x < 0:
		return ""
	var at := sim._blast_point(c)
	_blast_ring.position = at + Vector3(0, -0.35, 0)
	_blast_ring.scale = Vector3(1, 1, 1) * float(a["blast"]["radius_m"])
	var why := sim.throw_problem(_selected, _aiming, c)
	if why != "":
		return "%s: %s" % [a["name"], why]
	var caught := sim.in_blast(_aiming, c)
	var ours := caught.filter(func(u): return u.side == BattleSim.HOUSE).map(func(u): return _short(u))
	return "%s: catches %d of the enemy%s\nClick to throw" % [a["name"], caught.filter(func(u): return u.side == BattleSim.ENEMY).size(),
		"\nCareful: also %s" % ", ".join(ours) if not ours.is_empty() else ""]


func _choose_ability(key: String) -> void:
	if _busy or sim.deploying or _selected == null:
		return
	var why := sim.ability_problem(_selected, key)
	if why != "":
		_refuse("%s: %s." % [data.abilities[key]["name"], why])
		return
	if data.abilities[key]["target"] == "none":
		_use_ability(key, null)
		return
	sound.flat("ui_click")
	_asking = false
	_aiming = "" if _aiming == key else key
	_update_status()


func _use_ability(key: String, target: BattleSim.Unit) -> void:
	var why := sim.ability_target_problem(_selected, key, target)
	if why != "":
		_refuse("%s: %s." % [data.abilities[key]["name"], why])
		return
	var ev := sim.use_ability(_selected, key, target)
	_aiming = ""
	if not ev.is_empty():
		_play(ev)


func _refuse(why: String) -> void:
	sound.flat("ui_refuse")
	_log_line("[color=#ffb0a0]%s[/color]" % why)


func _log_line(text: String) -> void:
	_log.append_text(text + "\n")


# --- input -----------------------------------------------------------------------------------

func _process(_delta: float) -> void:
	if cam == null:
		return
	_update_hover()
	Lighting.flicker(_fires)


func _pick() -> Dictionary:
	var mp := get_viewport().get_mouse_position()
	var o := cam.project_ray_origin(mp)
	var d := cam.project_ray_normal(mp)
	var best_t := INF
	var best: BattleSim.Unit = null
	var wants_fallen: bool = _aiming != "" and data.abilities[_aiming].get("downed", false)
	for u in sim.units:
		if u.hidden or not (u.active() or (wants_fallen and sim.is_down(u))):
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
	for r in _way_rings:
		r.visible = false
	_tip.add_theme_color_override("font_color", Color.WHITE)
	if _blast_ring != null:
		_blast_ring.visible = false
	if _roster_panel != null and _roster_panel.visible:
		_hover_cell.visible = false
		_tip.text = ""
		return
	if _busy:
		_hover_cell.visible = false
		_tip.text = "Hold Shift to speed up"
		var view := get_viewport().get_visible_rect().size
		_tip.position = Vector2(view.x * 0.5 - 85.0, view.y - 60.0)
		return
	_tip.text = ""
	_hover_cell.visible = false
	_show_cover(_selected.cell if _selected != null and _selected.in_cover else Vector2i(-1, -1))
	var im: ImmediateMesh = _path_line.mesh
	im.clear_surfaces()
	if _busy or sim.outcome != BattleSim.ONGOING or sim.side_to_move != BattleSim.HOUSE:
		return
	var pick := _pick()
	var text := ""
	if sim.deploying:
		_deploy_hover(pick)
		return
	if _aims_at_ground():
		text = _throw_text(_picked_cell(pick))
	elif _aiming != "":
		if pick.has("unit"):
			var why := sim.ability_target_problem(_selected, _aiming, pick["unit"])
			var down: int = pick["unit"].men_down() if data.abilities[_aiming].get("downed", false) else 0
			text = "%s\n%s" % [pick["unit"].name + ("  (%d down)" % down if down > 0 else ""), "Click to use %s" % data.abilities[_aiming]["name"] if why == "" else why.capitalize()]
			if why == "" and data.abilities[_aiming]["target"] == "enemy":
				text += _friend_warning(_selected, pick["unit"])
	elif pick.has("unit"):
		var u: BattleSim.Unit = pick["unit"]
		if u.side == BattleSim.HOUSE:
			text = "%s  HP %d/%d  AP %d  (click to select)" % [u.name, u.hp, u.hp_max, u.ap]
		elif u.side == BattleSim.NEUTRAL:
			text = "Horse" + ("  (bolting)" if sim.herd_panicked else "  (shots nearby will make the herd bolt)")
		else:
			text = _enemy_text(u)
	elif pick.has("cell") and _selected != null:
		var c: Vector2i = pick["cell"]
		if sim.walk.walkable(c):
			_hover_cell.visible = true
			_hover_cell.position = sim.walk.world_pos(c) + Vector3(0, 0.05, 0)
			var cost := -1
			if not _reach.is_empty():
				cost = sim.move_ap(_selected, _reach, c)
			if cost > 0 and cost <= sim.move_budget(_selected):
				text = _move_text(c, cost)
				_show_cover(c)
				_draw_path(sim.route(_reach, c))
			else:
				text = "Too far to walk"
	_tip.text = text
	_place_tip()


## Beside the pointer, but never off the screen.
func _place_tip() -> void:
	_tip.reset_size()
	var room := get_viewport().get_visible_rect().size - _tip.get_minimum_size() - Vector2(8, 8)
	_tip.position = (get_viewport().get_mouse_position() + Vector2(18, 14)).min(room).max(Vector2(8, 8))


## What the pointer says about an enemy.
func _enemy_text(u: BattleSim.Unit) -> String:
	var text := u.name + ("  (fleeing)" if sim.bands[u.band].broken and u.id != sim.commander else "")
	match sim.suppression_level(u):
		BattleSim.SUPPRESSED:
			text += "  (suppressed: slower, will not charge)"
		BattleSim.PINNED:
			text += "  (pinned: loses his next turn)"
	if not u.shield.is_empty():
		text += "\nHide shield: weakens shot and bolts from the front"
	if u.hurt_arms > 0:
		text += "\nArm wound: shoots and strikes worse"
	if u.hurt_legs > 0:
		text += "\n%s: slowed" % ("Horse hurt" if u.kind == "riders" else "Leg wound")
	var plan := IntentMarkers.sentence(sim, sim.bands[u.band])
	if plan != "":
		text += "\n" + plan
	var holds := IntentMarkers.resolve_sentence(sim, u)
	if holds != "":
		text += "\n" + holds
	var command := IntentMarkers.commander_sentence(sim, u)
	if command != "":
		text += "\n" + command
	if _selected != null and sim.uses_blade(_selected, u):
		text += "\n" + _blow_text(_selected, u) + _asked_text(_selected, u)
	elif _selected != null and not _selected.weapons.is_empty():
		text += _friend_warning(_selected, u) + "\n" + _shot_text(_selected, u) + _asked_text(_selected, u)
	return text


## What the sword will do to a man within reach.
func _blow_text(u: BattleSim.Unit, target: BattleSim.Unit) -> String:
	var dmg := sim.melee_damage(u, target)
	var why := sim.strike_problem(u, target)
	return "%s   (%d AP): a blow to the body %s\n%s" % [u.melee["name"], int(u.melee.get("melee_ap", 1)), "kills him" if dmg >= target.hp else "takes %d of his %d HP" % [dmg, target.hp],
		"Click to strike" if why == "" else why.capitalize()]


## And about a cell the selected unit can walk to.
func _move_text(c: Vector2i, cost: int) -> String:
	var paid := maxi(0, cost - _selected.free_move_ap)
	return "Move here: %d AP (%d left)%s" % [paid, _selected.ap - paid, "" if sim.cover_at(c).is_empty() else "\nCover on the blue sides"]


## Marks the sides of a cell that have cover.
func _show_cover(c: Vector2i) -> void:
	var sides := sim.cover_at(c)
	var mm := _cover_marks.multimesh
	mm.instance_count = sides.size()
	for i in sides.size():
		var at: Vector2 = sides[i].clamp(Vector2(-0.45, -0.45), Vector2(0.45, 0.45))
		var thin := Vector3(0.2 if absf(sides[i].x) > 0.5 else 1.0, 1.0, 0.2 if absf(sides[i].y) > 0.5 else 1.0)
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(thin), sim.walk.world_pos(c) + Vector3(at.x, 0.1, at.y)))


func _deploy_hover(pick: Dictionary) -> void:
	var text := ""
	if pick.has("unit"):
		var u: BattleSim.Unit = pick["unit"]
		if u.side == BattleSim.HOUSE:
			text = "%s  (click to select%s)" % [u.name, ", Shift-click to swap" if _selected != null and u != _selected else ""]
		elif u.side == BattleSim.NEUTRAL:
			text = "Horse"
	elif pick.has("cell") and _selected != null:
		var c: Vector2i = pick["cell"]
		if sim.walk.walkable(c):
			_hover_cell.visible = true
			_hover_cell.position = sim.walk.world_pos(c) + Vector3(0, 0.05, 0)
			if sim.deploy_allowed(_selected, c):
				text = "Place %s here" % _short(_selected)
			elif sim.deploys_in_camp(_selected):
				text = "Outside the deployment zone (%s)" % data.battles[battle_key]["deploy"].get("zone", "inside the redoubt hedge")
			else:
				text = "Outside this team's deployment area"
	_tip.text = text
	_place_tip()


func _deploy_click(pick: Dictionary) -> void:
	var ev: Array = []
	if pick.has("unit"):
		var u: BattleSim.Unit = pick["unit"]
		if u.side != BattleSim.HOUSE:
			return
		if Input.is_key_pressed(KEY_SHIFT) and _selected != null and u != _selected:
			ev = sim.deploy_place(_selected, u.cell)
			if ev.is_empty():
				_refuse("Those two can't swap: one would leave its deployment area.")
		else:
			_select(u)
			sound.flat("ui_select")
			return
	elif pick.has("cell") and _selected != null:
		ev = sim.deploy_place(_selected, pick["cell"])
	for e in ev:
		var fig: UnitFigure = _figures[e["id"]]
		fig.position = sim.walk.world_pos(e["cell"])
		_pose(sim.units[e["id"]])
		sound.at("step", fig.position, 8.0)
	if not ev.is_empty():
		_refresh()


## What the shooter says if comrades stand in his line of fire, or "". It also marks them:
## a ring under each, and the pointer's text turns amber (_update_hover).
func _friend_warning(u: BattleSim.Unit, target: BattleSim.Unit) -> String:
	var friends := sim.friends_in_line(u, target)
	if friends.is_empty():
		return ""
	for i in friends.size():
		if i >= _way_rings.size():
			_way_rings.append(_new_way_ring())
		_way_rings[i].visible = true
		_way_rings[i].position = _figures[friends[i].id].position + Vector3(0, 0.08, 0)
	_tip.add_theme_color_override("font_color", IN_THE_WAY)
	return "\n%s: \"%s in %s way!\"" % [u.name, " and ".join(friends.map(func(x): return x.name)) + (" is" if friends.size() == 1 else " are"), "my" if u.standing() == 1 else "our"]


func _new_way_ring() -> MeshInstance3D:
	var ring := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.95
	mesh.outer_radius = 1.1
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = IN_THE_WAY
	mesh.material = m
	ring.mesh = mesh
	ring.scale.y = 0.2
	add_child(ring)
	return ring


func _shot_text(u: BattleSim.Unit, target: BattleSim.Unit) -> String:
	var e: Dictionary = u.weapon()
	var cost := sim.shot_ap(u)
	var t: String = e["w"]["name"] + "   (%d AP)" % cost
	t += "   %d m" % roundi(sim.distance_m(u, target))
	if u.aimed:
		t += "   aimed"
	if sim.covered_from(u, target):
		t += "   braced on cover"
	elif u.stance != BattleSim.STAND:
		t += "   " + sim.stance_rule(u.stance)["name"].to_lower()
	if not sim.can_see(u, target):
		t += "   no clear sight"
	if u.unseen:
		t += "\nUnseen: this shot is an ambush"
	if e["mag"] <= 0:
		t += "\nEmpty: reload first [F]"
	elif cost > u.ap:
		t += "\nNot enough AP"
	elif sim.shot_problem(u, target) != "":
		t += "\n" + sim.shot_problem(u, target).capitalize()
	else:
		t += "\nClick to fire"
	return t


# --- asking the soldier ------------------------------------------------------------------

## The answer he gave about this enemy, as long as nothing has changed since; before that,
## how to ask.
func _asked_text(u: BattleSim.Unit, target: BattleSim.Unit) -> String:
	if not _answer.is_empty() and _answer["key"] == _ask_key(u, target):
		return "\n%s  %s\n\"%s\"" % [u.name, Confidence.pips(_answer["pips"]), _answer["text"]]
	return "\nClick to ask about the shot" if _asking else "\nAsk how it looks [Z]"


## Everything his answer depends on.
func _ask_key(u: BattleSim.Unit, target: BattleSim.Unit) -> String:
	return str([u.id, u.cell, u.wi, u.weapon()["mag"] if not u.weapons.is_empty() else 0, u.ap, u.aimed, u.stance, u.in_cover, u.shots_this_turn, u.hurt_arms, u.standing(), u.suppression, u.unseen,
		target.id, target.cell, target.hp, target.posture(), sim.turn])


## The true odds of what a click would do.
func _odds(u: BattleSim.Unit, target: BattleSim.Unit) -> Dictionary:
	if sim.uses_blade(u, target):
		var chance := sim.melee_chance(u, target) / 100.0
		return {"chance": chance, "kill": chance if sim.melee_damage(u, target) >= target.hp else 0.0}
	return sim.hit_estimate(u, target)


func _ask(target: BattleSim.Unit) -> void:
	_asking = false
	if _selected == null or (_selected.weapons.is_empty() and not sim.uses_blade(_selected, target)):
		return
	var u := _selected
	var est := _odds(u, target)
	var aimed := {}
	if est.has("rounds") and sim.ability_problem(u, "aim") == "" and u.ap >= sim.shot_ap(u) + int(data.abilities["aim"]["ap"]):
		aimed = sim.hit_estimate(u, target, true)
	_answer = Confidence.answer(data.speech, est, aimed, u.standing() > 1, u.id + target.id + sim.turn)
	_answer["key"] = _ask_key(u, target)
	sound.flat("ui_select")
	_update_status()


## The Ask button waits for a click on an enemy; the key asks about the one pointed at.
func _on_ask(at_pointer: bool) -> void:
	if _busy or sim.deploying or _selected == null or sim.outcome != BattleSim.ONGOING or sim.side_to_move != BattleSim.HOUSE:
		return
	var pick := _pick() if at_pointer else {}
	_aiming = ""
	if pick.has("unit") and pick["unit"].side == BattleSim.ENEMY:
		_ask(pick["unit"])
		return
	_asking = not _asking
	sound.flat("ui_click")
	_update_status()


func _draw_path(path: Array) -> void:
	if path.size() < 2:
		return
	var im: ImmediateMesh = _path_line.mesh
	im.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	for c in path:
		im.surface_add_vertex(sim.walk.world_pos(c) + Vector3(0, 0.12, 0))
	im.surface_end()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_M:
		_on_button("sound")
		return
	if _roster_panel != null and _roster_panel.visible:
		if event is InputEventKey and event.pressed and event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
			_roster_panel.confirm()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE:
				_on_button("end")
			KEY_ENTER, KEY_KP_ENTER:
				_on_button("start" if sim.deploying else "end")
			KEY_R:
				if sim.deploying and _selected != null:
					var fig: UnitFigure = _figures[_selected.id]
					var yaw := fig.rotation.y + PI / 4.0
					fig.face_now(Vector3(sin(yaw), 0, cos(yaw)))
			KEY_TAB:
				_on_button("next")
			KEY_F:
				_on_button("reload")
			KEY_G:
				_choose_ability("aim")
			KEY_T:
				_choose_here("T")
			KEY_H:
				_choose_here("H")
			KEY_Z:
				_on_ask(true)
			KEY_X:
				_on_button("switch")
			KEY_C:
				_cycle_camera()
			KEY_1, KEY_2, KEY_3, KEY_4:
				if _selected != null and event.keycode - KEY_1 < _selected.abilities.size():
					_on_ability(event.keycode - KEY_1)
			KEY_5:
				if _selected != null and _choices().has(_selected.heroic):
					_choose_ability(_selected.heroic)
			KEY_6, KEY_7, KEY_8:                     # learned in the campaign; 5 is the heroic move
				if _selected != null and event.keycode - KEY_2 < _selected.abilities.size():
					_on_ability(event.keycode - KEY_2)
			KEY_ESCAPE:
				if _aiming != "" or _asking:
					_aiming = ""
					_asking = false
					_update_status()
			KEY_V, KEY_B, KEY_N:
				_on_stance([KEY_V, KEY_B, KEY_N].find(event.keycode))
			KEY_F1:
				get_tree().change_scene_to_file("res://scenes/test_range.tscn")
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_click()


func _click() -> void:
	if _busy or sim.outcome != BattleSim.ONGOING or sim.side_to_move != BattleSim.HOUSE:
		return
	var pick := _pick()
	if sim.deploying:
		_deploy_click(pick)
		return
	if _aims_at_ground():
		if not pick.is_empty():
			_throw(_picked_cell(pick))
		return
	if _aiming != "":
		if pick.has("unit"):
			_use_ability(_aiming, pick["unit"])
		return
	if _asking and not (pick.has("unit") and pick["unit"].side == BattleSim.HOUSE):
		if pick.has("unit") and pick["unit"].side == BattleSim.ENEMY:
			_ask(pick["unit"])
		return
	if pick.has("unit"):
		var u: BattleSim.Unit = pick["unit"]
		if u.side == BattleSim.HOUSE:
			_select(u)
			sound.flat("ui_select")
		elif _selected != null:
			var blade := sim.uses_blade(_selected, u)
			var ev := sim.strike(_selected, u) if blade else sim.shoot(_selected, u)
			if ev.is_empty() and blade:
				_refuse("Can't strike: %s." % sim.strike_problem(_selected, u))
			elif ev.is_empty():
				_refuse("Can't fire: %s." % sim.shot_problem(_selected, u))
			else:
				_play(ev)
	elif pick.has("cell") and _selected != null:
		var ev := sim.move_to(_selected, pick["cell"])
		if not ev.is_empty():
			_play(ev)


func _cycle_camera() -> void:
	director.cycle_mode()
	director.banner("Camera: %s" % BattleDirector.MODE_NAMES[director.mode], Color("fff2d8"), 0.7)


func _on_button(which: String) -> void:
	if which == "camera":
		sound.flat("ui_click")
		_cycle_camera()
		return
	if which == "sound":
		sound.cycle_volume()
		sound.flat("ui_click")
		director.banner("Sound: %s" % sound.volume_text(), Color("fff2d8"), 0.7)
		return
	if _busy or sim.outcome != BattleSim.ONGOING or sim.side_to_move != BattleSim.HOUSE:
		return
	if sim.deploying and which not in ["next", "start", "units", "menu", "auto"]:
		return
	sound.flat("ui_click")
	match which:
		"menu":
			_to_muster()
		"units":
			_open_roster()
		"auto":
			if sim.deploying:
				add_child(AutoBattleScreen.new())
		"start":
			if sim.deploying:
				_roster_panel.visible = false
				_bar.visible = true
				_deploy_bar.visible = false
				sound.flat("your_turn")
				if BattleChoice.campaign != null:
					_send_company()
				_play(sim.start_battle())
		"end":
			_busy = true
			_refresh()
			sound.flat("enemy_turn")
			await _play(sim.end_turn())
			if sim.outcome == BattleSim.ONGOING:
				sound.flat("your_turn")
		"next":
			var house := sim.living(BattleSim.HOUSE).filter(func(u): return not u.bound)
			if house.is_empty():
				return
			var i := house.find(_selected)
			for k in house.size():
				var u: BattleSim.Unit = house[(i + 1 + k) % house.size()]
				if u.ap > 0 or k == house.size() - 1:
					_select(u)
					cam.allow_glide()
					cam.glide_to(sim.feet(u), 0.3)
					break
		"reload":
			if _selected != null:
				var ev := sim.reload(_selected)
				if ev.is_empty():
					_refuse("Can't reload: already full or not enough AP.")
				_play(ev)
		"ask":
			_on_ask(false)
		"switch":
			if _selected != null:
				sim.switch_weapon(_selected)
				_refresh()


# --- playback ----------------------------------------------------------------------------------

func _play(events: Array) -> void:
	_asking = false
	_busy = true
	_reach_mm.visible = false
	_path_line.visible = false
	_cover_marks.visible = false
	intents.visible = false
	# Not _update_status(): the sim already knows the outcome, and that would give it away.
	for k in _buttons:
		_buttons[k].disabled = k not in ["camera", "sound"]
	_update_abilities(false)
	_update_stances(false)
	_unit_bar.visible = false
	await director.play(events)
	_reach_mm.visible = true
	_path_line.visible = true
	_cover_marks.visible = true
	_busy = false
	_unit_bar.visible = true
	_refresh()
	if sim.outcome != BattleSim.ONGOING:
		_show_end()


## Hides the markers and names during a close-up.
func show_overlays(on: bool) -> void:
	_glow.visible = on and _selected != null
	_squad_ring.visible = _squad_ring.visible and on
	_ui.visible = on
	for id in _labels:
		_labels[id].visible = on and sim.units[id].active()
	for id in _marks:
		_marks[id].visible = on and sim.units[id].active()
		_states[id].visible = _marks[id].visible


## True if a round ending here stopped in a man or horse (no dust spurt then).
func _hits_body(p: Vector3) -> bool:
	for u in sim.units:
		if u.waiting:
			continue
		var f := sim.feet(u)
		if Vector2(p.x - f.x, p.z - f.z).length() < maxf(u.radius, 0.45) + 0.15 and p.y >= f.y - 0.1 and p.y <= f.y + u.height + 0.2:
			return true
	return false


func _set_label(u: BattleSim.Unit, hp: int, dir := Vector3.ZERO) -> void:
	if u.hp_per_man > 0:
		(_figures[u.id] as UnitFigure).set_men(ceili(float(hp) / u.hp_per_man), dir)
	_labels[u.id].text = "%s\n%d/%d%s" % [_short(u), hp, u.hp_max, _condition(u)]


func _fall(id: int, dir := Vector3.ZERO, heavy := false) -> float:
	var u: BattleSim.Unit = sim.units[id]
	var secs := (_figures[id] as UnitFigure).fall(dir, heavy)
	get_tree().create_timer(secs).timeout.connect(func():
		fx.puff(_figures[id].position, u.kind == "riders"))
	if _labels.has(id):
		_labels[id].visible = false
	if _marks.has(id):
		_marks[id].visible = false
		_states[id].visible = false
	return secs


## A man who was shamming gets up where he fell.
func raise_fallen(id: int) -> void:
	var u: BattleSim.Unit = sim.units[id]
	var old: UnitFigure = _figures[id]
	var turned := old.rotation.y
	old.queue_free()
	_make_figure(u)
	var fig: UnitFigure = _figures[id]
	fig.rotation.y = turned
	fig.set_stance(BattleSim.PRONE)
	fig.lie_now()
	fig.set_stance(u.posture())


func _show_end() -> void:
	sound.flat("victory" if sim.outcome == BattleSim.WON else "defeat")
	_end_panel.visible = true
	var b: Dictionary = data.battles[battle_key]
	if sim.outcome == BattleSim.WON:
		_end_label.text = "Victory\n%s" % b.get("win", "The bands are broken and the camp holds.")
	else:
		_end_label.text = "Defeat\n%s" % b.get("lose", "The House is overrun in the half-built redoubt.")
	if sim.outcome == BattleSim.WON:
		for x in Bonus.all(sim):
			_end_label.text += "\n%s %s" % ["✓" if x["earned"] else "✗", x["name"]]
	var fates := sim.nco_fates()
	if BattleChoice.campaign != null:
		fates = {}
		_end_label.text += "\n" + _losses(BattleChoice.campaign.finish(sim))
	for id in fates:
		var n: String = sim.units[id].name
		_end_label.text += "\n" + {"fit": "%s is fit for duty.", "wounded": "%s is wounded and would miss the next battle.", "dead": "%s is dead."}[fates[id]] % n
	_log_line("[b]%s on turn %d.[/b]" % ["Victory" if sim.outcome == BattleSim.WON else "Defeat", sim.turn])
