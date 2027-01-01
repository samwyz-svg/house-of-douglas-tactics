## Environment art for the Sudan battles: Tofrek, or a generated map described by
## its layout (see RegionMap.build). Presentation only: nothing here is
## seen by the rules (sim/), so cover, sight and movement are unchanged.
##   - sky, sun, haze
##   - ground and scrub carried on past the 96 m map edge, the Red Sea Hills
##     on the western horizon
##   - the rest of the camp beyond the map (hedges, tents, wagons, stores)
##   - prototype camp props (Meshy models in art/props/) dressing the stores
##     stacks, wagons, truck and redoubt
##   - drifting dust
## Props that sit on a voxel (a crate on a stack) disappear when that voxel
## is shot away: call refresh_supports() after walls change.
class_name TofrekDressing
extends Node3D

const PROP_DIR := "res://art/props/"
const SCATTER_DIR := "res://art/tofrek/scatter/"
const MAP_M := 96.0
const GROUND_Y := 2.0           # top of the flat ground (4 voxels of 0.5 m)
const GROUND_V := 4
const BUSHES_PAST_EDGE_M := 18.0
const HOUSEHOLD_SCALE := {"loom": 1.1, "market_stall": 1.25, "bunkhouse": 2.6}   # 1.6, 2.2 and 3.5 m high
const SKIRT_STEP := 6.0
const SKIRT_FROM := -450.0
const SKIRT_CELLS := 166

## Worn tracks between the gates, the redoubt and the wagons, and trampled
## ground inside the enclosures: [ax, az, bx, bz, half width] in metres.
const TRACKS := [
	[96.0, 28.0, 70.0, 24.0, 2.2],      # in from the east: the column's road from the coast
	[70.0, 24.0, 52.0, 16.0, 1.6],      # to the stores' west gate
	[52.0, 16.0, 34.0, 30.0, 1.4],      # west gate to the redoubt
	[34.0, 30.0, 21.0, 48.5, 1.4],      # into the redoubt's west gap
	[75.5, 36.0, 58.0, 48.0, 1.6],      # stores' south gate to the truck
	[58.0, 48.0, 51.0, 56.0, 1.4],
	[21.0, 48.5, 6.0, 50.0, 0.9],       # scrub-cutting paths
	[34.0, 66.0, 33.0, 84.0, 0.9],
	[44.0, 66.0, 50.0, 86.0, 0.8],
	[29.0, 49.0, 41.0, 61.0, 5.0],      # trampled ground inside the redoubt
	[60.0, 8.0, 90.0, 26.0, 6.0],       # and inside the stores enclosure
]

var grid: VoxelGrid
var data: GameData
var vm := 0.5
var layout: Dictionary = {}     # empty at Tofrek
var _edges: Dictionary = {"w": 12, "s": 16}   # map edge -> metres of scrub inside it
var ground_mat: ShaderMaterial
var _noise := FastNoiseLite.new()
var _props: Dictionary = {}        # name -> {mesh, xf, items: [[Transform3D, support Vector3i or null]], mmi}
var _homesteads := []              # [model, its voxels]
var _roofs := []                   # [the part of a house above its room, the cells of the room]
var people := Callable()           # gives the cells where somebody stands; the roof over him is lifted away
var _rng := RandomNumberGenerator.new()


func build(g: VoxelGrid, d: GameData, world: VoxelWorld, map_layout := {}) -> void:
	grid = g
	layout = map_layout
	_edges = layout.get("edges", _edges)
	data = d
	vm = world.voxel_m
	ground_mat = world.material()
	_rng.seed = 1885
	_noise.seed = 22
	_noise.frequency = 0.012
	_noise.fractal_octaves = 4
	_skirt()
	_skirt_scrub()
	if layout.is_empty():
		_outer_camp()
		_dress_map()
	else:
		_dress_generated()
	_flush_props()
	_ambient_dust()


static func make_environment(parent: Node) -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	# Sky: a CC0 Poly Haven HDRI (kloofendal_43d_clear_puresky), dimmed and warmed by the haze.
	var sky := Sky.new()
	var hdr: Texture2D = load("res://art/thirdparty/polyhaven/kloofendal_43d_clear_puresky_2k.hdr")
	if hdr != null:
		var pm := PanoramaSkyMaterial.new()
		pm.panorama = hdr
		pm.energy_multiplier = 1.1
		sky.sky_material = pm
	else:
		var sm := ProceduralSkyMaterial.new()
		sm.sky_top_color = Color("8fa9bf")
		sm.sky_horizon_color = Color("e4d6bb")
		sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_sky_contribution = 0.75
	e.ambient_light_color = Color("f3e2c4")
	e.ambient_light_energy = 0.45
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 0.95
	e.tonemap_white = 4.0
	e.ssao_enabled = true              # soft shadow where things meet the ground
	e.ssao_radius = 2.5
	e.ssao_intensity = 6.0
	e.ssao_light_affect = 0.8
	e.fog_enabled = true
	e.fog_light_color = Color("dccbaa")
	e.fog_light_energy = 1.0
	e.fog_density = 0.0024
	e.fog_sky_affect = 0.35
	e.fog_aerial_perspective = 0.2
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.12
	e.adjustment_contrast = 1.15
	e.glow_enabled = true
	e.glow_intensity = 0.3
	e.glow_bloom = 0.0
	e.glow_hdr_threshold = 1.4
	env.environment = e
	parent.add_child(env)
	# Mid-morning sun from the east-south-east (the attack came at about 10.30).
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 118, 0)
	sun.light_color = Color("ffe6c2")
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 140.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.shadow_normal_bias = 2.0
	sun.shadow_bias = 0.08
	sun.shadow_opacity = 0.85
	sun.shadow_blur = 1.5
	parent.add_child(sun)
	# Cool fill from the sky side so shadowed walls are not black.
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-30, -60, 0)
	fill.light_color = Color("b9c8d8")
	fill.light_energy = 0.22
	parent.add_child(fill)


# --- ground beyond the map ------------------------------------------------------

func _skirt_h(x: float, z: float) -> float:
	var dx := maxf(maxf(-x, x - MAP_M), 0.0)
	var dz := maxf(maxf(-z, z - MAP_M), 0.0)
	var d := sqrt(dx * dx + dz * dz)
	if d <= 0.0:
		return GROUND_Y
	var ramp := smoothstep(0.0, 40.0, d)
	var h := GROUND_Y + ramp * _noise.get_noise_2d(x, z) * 3.0
	# The Red Sea Hills: a broken ridge on the western and south-western horizon.
	var west := smoothstep(230.0, 440.0, -x + maxf(z - 200.0, 0.0) * 0.3)
	if west > 0.0:
		var ridge := absf(_noise.get_noise_2d(x * 1.3 + 500.0, z * 1.3))
		h += west * (10.0 + 45.0 * (1.0 - ridge) * (1.0 - ridge))
	return h


## Metres into the scrub on the sides the enemy comes from; negative = in the open.
func _depth(x: float, z: float) -> float:
	var best := -INF
	for e in _edges:
		var from_edge: float = {"n": z, "s": MAP_M - z, "w": x, "e": MAP_M - x}[e]
		best = maxf(best, float(_edges[e]) - from_edge)
	return best


## The rest of the Tofrek camp lies here, north-east of its map.
func _in_outer_camp(x: float, z: float) -> bool:
	return layout.is_empty() and x > 40.0 and z < 40.0 and x < 175.0 and z > -85.0


func _scrubby(x: float, z: float) -> float:
	# 1 = under thorn scrub, 0 = open ground.
	var depth := _depth(x, z)
	return clampf((depth + 4.0) / 6.0, 0.0, 1.0) * (0.75 + 0.25 * _noise.get_noise_2d(x * 4.0, z * 4.0))


func _skirt() -> void:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var n := SKIRT_CELLS + 1
	var pts := PackedVector3Array()
	pts.resize(n * n)
	for j in n:
		for i in n:
			var x := SKIRT_FROM + i * SKIRT_STEP
			var z := SKIRT_FROM + j * SKIRT_STEP
			pts[i + j * n] = Vector3(x, _skirt_h(x, z), z)
	var e := 2.0
	for j in SKIRT_CELLS:
		for i in SKIRT_CELLS:
			var a := pts[i + j * n]
			var c := pts[i + 1 + (j + 1) * n]
			# Skip quads under the map itself.
			if a.x >= 0.0 and c.x <= MAP_M and a.z >= 0.0 and c.z <= MAP_M:
				continue
			var q := [a, pts[i + 1 + j * n], c, pts[i + (j + 1) * n]]
			for k in [0, 1, 2, 0, 2, 3]:
				var p: Vector3 = q[k]
				var nrm := Vector3(_skirt_h(p.x - e, p.z) - _skirt_h(p.x + e, p.z), 2.0 * e, _skirt_h(p.x, p.z - e) - _skirt_h(p.x, p.z + e)).normalized()
				var slope := lerpf(0.7, 1.0, nrm.y)
				var shade := slope * (0.85 if p.y > 12.0 else 1.0)
				var sc := _scrubby(p.x, p.z)
				var camp := 0.0
				if _in_outer_camp(p.x, p.z):
					camp = 0.45 + 0.3 * _noise.get_noise_2d(p.x * 5.0, p.z * 5.0)
				verts.append(p)
				norms.append(nrm)
				cols.append(Color(shade * (1.0 - 0.15 * sc), shade * (1.0 - 0.15 * sc), shade * (1.0 - 0.18 * sc)))
				uvs.append(Vector2(1.0 + sc, camp))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, ground_mat)
	var mi := MeshInstance3D.new()
	mi.name = "GroundBeyondMap"
	mi.mesh = mesh
	add_child(mi)


## Thorn scrub continuing west and south of the map, lone bushes elsewhere.
func _skirt_scrub() -> void:
	var picks: Dictionary = {}
	var step := 2.2
	var count := int(380.0 / step)
	for j in count:
		for i in count:
			var x := -170.0 + i * step + _rng.randf_range(-0.9, 0.9)
			var z := -110.0 + j * step + _rng.randf_range(-0.9, 0.9)
			if x >= -1.0 and x <= MAP_M + 1.0 and z >= -1.0 and z <= MAP_M + 1.0:
				continue
			var depth := _depth(x, z)
			var far := maxf(maxf(maxf(-x, x - MAP_M), maxf(-z, z - MAP_M)), 0.0)
			var p := 0.02
			if depth > 0.0 and x > -45.0 and z < MAP_M + 45.0 and x < MAP_M + 45.0 and z > -45.0:
				p = 0.0          # filled densely below
			elif depth > 0.0:
				p = 0.8 if far < 50.0 else lerpf(0.8, 0.25, clampf((far - 50.0) / 100.0, 0.0, 1.0))
			# Keep the camp beyond the map clear.
			if _in_outer_camp(x, z):
				p = 0.0
			if _rng.randf() >= p:
				continue
			var idx: int = [1, 2, 3, 4, 5, 6, 7, 8, 9, 1, 5, 9][_rng.randi() % 12]
			var size := _rng.randf_range(1.9, 3.3) if depth > 0.0 else _rng.randf_range(1.0, 1.8)
			if not picks.has(idx):
				picks[idx] = []
			picks[idx].append(Transform3D(Basis().scaled(Vector3.ONE * size), Vector3(x, _skirt_h(x, z), z)))
	# Next to the map the thicket is as dense as on it (one or two big bushes per metre or so).
	var near := 45.0
	var fine := 1.3
	var bushes := Plants.new()       # 3D bushes close to the map, flat pictures behind them
	var nx := int((MAP_M + 2.0 * near) / fine)
	for j in nx:
		for i in nx:
			var x := -near + i * fine + _rng.randf_range(-0.4, 0.4)
			var z := -near + j * fine + _rng.randf_range(-0.4, 0.4)
			if x >= -0.5 and x <= MAP_M + 0.5 and z >= -0.5 and z <= MAP_M + 0.5:
				continue
			var depth := _depth(x, z)
			if depth <= 0.0 or _rng.randf() >= 0.92:
				continue
			var y := _skirt_h(x, z)
			if maxf(maxf(-x, x - MAP_M), maxf(-z, z - MAP_M)) < BUSHES_PAST_EDGE_M:
				bushes.add(Vector3(x, y, z), "thicket", _rng.randi())
				continue
			var size := _rng.randf_range(2.6, 3.5)
			var idx: int = [1, 2, 3, 4, 5, 6, 7, 8, 9, 1, 2, 5][_rng.randi() % 12]
			if not picks.has(idx):
				picks[idx] = []
			picks[idx].append(Transform3D(Basis().scaled(Vector3.ONE * size), Vector3(x, y, z)))
			if _rng.randf() < 0.6:
				var idx2: int = [1, 2, 5, 6, 9][_rng.randi() % 5]
				if not picks.has(idx2):
					picks[idx2] = []
				picks[idx2].append(Transform3D(Basis().scaled(Vector3.ONE * size * 1.25), Vector3(x + 0.45, y, z - 0.4)))
	add_child(bushes)
	bushes.build()
	var total := 0
	for idx in picks:
		total += picks[idx].size()
		add_child(_sprite_multimesh(load(SCATTER_DIR + "tofrek_scrub_%02d.png" % idx), picks[idx]))
	print("scrub beyond the map: %d sprites" % total)


static func sprite_material(tex: Texture2D) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.albedo_color = Color(0.92, 0.9, 0.85)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.45
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	mat.billboard_keep_scale = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 1.0
	mat.metallic_specular = 0.0
	return mat


func _sprite_multimesh(tex: Texture2D, xfs: Array) -> MultiMeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	q.center_offset = Vector3(0, 0.17, 0)
	q.material = sprite_material(tex)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = q
	mm.instance_count = xfs.size()
	for k in xfs.size():
		mm.set_instance_transform(k, xfs[k])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mmi


# --- the rest of the camp, beyond the map ------------------------------------------

func _outer_camp() -> void:
	# The stores enclosure carries on north and east past the map edge
	# (its south hedge is at z = 36 m, its west hedge at x = 52 m).
	_hedge(Vector2(96.0, 35.75), Vector2(132.0, 35.75))
	_hedge(Vector2(132.0, 35.75), Vector2(132.0, -40.0))
	_hedge(Vector2(132.0, -40.0), Vector2(52.25, -40.0))
	_hedge(Vector2(52.25, -40.0), Vector2(52.25, 0.0))
	# North-east redoubt, beyond the far corner of the stores.
	_hedge(Vector2(132.0, -40.0), Vector2(162.0, -40.0))
	_hedge(Vector2(162.0, -40.0), Vector2(162.0, -70.0))
	_hedge(Vector2(162.0, -70.0), Vector2(132.0, -70.0))
	_hedge(Vector2(132.0, -70.0), Vector2(132.0, -46.0))
	# Tents in loose rows (bell tents for the men, a few ridge tents for stores).
	for row in 3:
		for k in 6:
			if (row * 7 + k * 3) % 5 == 0:
				continue
			var p := Vector2(100.0 + k * 5.5 + _rng.randf_range(-0.6, 0.6), -32.0 + row * 7.0 + _rng.randf_range(-0.6, 0.6))
			_bell_tent(p)
	for k in 4:
		_ridge_tent(Vector2(62.0 + k * 7.0, -30.0), _rng.randf_range(-6, 6))
	for k in 5:
		_bell_tent(Vector2(138.0 + (k % 3) * 7.0, -64.0 + (k / 3) * 9.0))
	# Wagons parked along the road and inside the stores.
	_wagon(Vector2(104.0, 26.0), 95.0)
	_wagon(Vector2(112.0, 20.0), 80.0)
	_wagon(Vector2(70.0, -12.0), 10.0)
	_wagon(Vector2(118.0, 2.0), 175.0)
	# Stores piles beyond the map.
	for p in [Vector2(64.0, -6.0), Vector2(82.0, -18.0), Vector2(100.0, -6.0), Vector2(122.0, 12.0), Vector2(88.0, -36.0)]:
		_stores_pile(p)


func _hedge(a: Vector2, b: Vector2) -> void:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var len := a.distance_to(b)
	var dir := (b - a) / len
	var side := Vector2(-dir.y, dir.x)
	var steps := int(len)
	for s in steps:
		var c := a + dir * (s + 0.5)
		var h := _rng.randf_range(1.2, 1.8)
		var w := _rng.randf_range(0.8, 1.3)
		var y0 := _skirt_h(c.x, c.y) - 0.1
		var half_l := 0.65
		var corners := []
		for k in 4:
			var along := -half_l if k == 0 or k == 3 else half_l
			var across := -w * 0.5 if k < 2 else w * 0.5
			corners.append(c + dir * along + side * across)
		# Sides and a rounded-ish top (top narrower than the base).
		var top := []
		for k in 4:
			var cc: Vector2 = corners[k]
			top.append(c + (cc - c) * 0.6)
		var faces := [[0, 1], [1, 2], [2, 3], [3, 0]]
		for f in faces:
			var p0: Vector2 = corners[f[0]]
			var p1: Vector2 = corners[f[1]]
			var t0: Vector2 = top[f[0]]
			var t1: Vector2 = top[f[1]]
			var quad := [Vector3(p0.x, y0, p0.y), Vector3(p1.x, y0, p1.y), Vector3(t1.x, y0 + h, t1.y), Vector3(t0.x, y0 + h, t0.y)]
			var nrm: Vector3 = (quad[1] - quad[0]).cross(quad[3] - quad[0]).normalized()
			for k in [0, 1, 2, 0, 2, 3]:
				verts.append(quad[k])
				norms.append(-nrm)
				cols.append(Color(0.9, 0.9, 0.85))
				uvs.append(Vector2(10.0, 0.0))
		var tq := [top[0], top[1], top[2], top[3]]
		for k in [0, 1, 2, 0, 2, 3]:
			var tp: Vector2 = tq[k]
			verts.append(Vector3(tp.x, y0 + h, tp.y))
			norms.append(Vector3.UP)
			cols.append(Color(1, 1, 0.95))
			uvs.append(Vector2(10.0, 0.0))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, ground_mat)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	add_child(mi)


func _canvas_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	# Rough linen scan (Poly Haven, CC0), tinted to unbleached canvas.
	m.albedo_texture = load("res://art/thirdparty/polyhaven/rough_linen_diff.jpg")
	m.normal_enabled = true
	m.normal_texture = load("res://art/thirdparty/polyhaven/rough_linen_nor.jpg")
	m.uv1_scale = Vector3(6, 6, 1)
	m.albedo_color = Color("f6e6c0").darkened(_rng.randf_range(0.0, 0.12))
	m.roughness = 1.0
	m.metallic_specular = 0.1
	return m


func _bell_tent(p: Vector2) -> void:
	var y := _skirt_h(p.x, p.y)
	var root := Node3D.new()
	root.position = Vector3(p.x, y, p.y)
	add_child(root)
	var mat := _canvas_mat()
	var wall := MeshInstance3D.new()
	var wm := CylinderMesh.new()
	wm.top_radius = 2.0
	wm.bottom_radius = 2.05
	wm.height = 0.6
	wm.radial_segments = 20
	wm.material = mat
	wall.mesh = wm
	wall.position.y = 0.3
	root.add_child(wall)
	var cone := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.06
	cm.bottom_radius = 2.2
	cm.height = 2.4
	cm.radial_segments = 20
	cm.material = mat
	cone.mesh = cm
	cone.position.y = 0.6 + 1.2
	root.add_child(cone)
	var pole := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.03
	pm.bottom_radius = 0.03
	pm.height = 0.4
	pm.material = _wood_mat()
	pole.mesh = pm
	pole.position.y = 3.15
	root.add_child(pole)


func _ridge_tent(p: Vector2, yaw: float) -> void:
	var y := _skirt_h(p.x, p.y)
	var mi := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(3.2, 2.2, 4.5)
	pm.material = _canvas_mat()
	mi.mesh = pm
	mi.position = Vector3(p.x, y + 1.1, p.y)
	mi.rotation_degrees.y = yaw
	add_child(mi)


func _wood_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://art/thirdparty/polyhaven/weathered_planks_diff.jpg")
	m.normal_enabled = true
	m.normal_texture = load("res://art/thirdparty/polyhaven/weathered_planks_nor.jpg")
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(0.9, 0.9, 0.9)
	m.albedo_color = Color("e6cfa6")
	m.roughness = 1.0
	return m


## A freight wagon like the ones on the map, built from simple shapes.
func _wagon(p: Vector2, yaw: float) -> void:
	var root := Node3D.new()
	root.position = Vector3(p.x, _skirt_h(p.x, p.y), p.y)
	root.rotation_degrees.y = yaw
	add_child(root)
	var wood := _wood_mat()
	var bed := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.8, 0.15, 3.8)
	bm.material = wood
	bed.mesh = bm
	bed.position.y = 0.95
	root.add_child(bed)
	for s in [-1.0, 1.0]:
		var side := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(0.08, 0.5, 3.8)
		sm.material = wood
		side.mesh = sm
		side.position = Vector3(s * 0.88, 1.25, 0)
		root.add_child(side)
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color("3b3a38")
	iron.roughness = 0.9
	for zz in [-1.25, 1.25]:
		for s in [-1.0, 1.0]:
			var wheel := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.55 if zz > 0 else 0.45
			cm.bottom_radius = cm.top_radius
			cm.height = 0.1
			cm.radial_segments = 14
			cm.material = iron
			wheel.mesh = cm
			wheel.rotation_degrees.z = 90
			wheel.position = Vector3(s * 0.98, cm.top_radius, zz)
			root.add_child(wheel)
	var pole := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.1, 0.1, 2.4)
	pm.material = wood
	pole.mesh = pm
	pole.position = Vector3(0, 0.6, -3.0)
	pole.rotation_degrees.x = -12
	root.add_child(pole)
	# Load: sacks and crates (prop models).
	var base := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), root.position)
	for k in 4:
		var local := Vector3(_rng.randf_range(-0.5, 0.5), 1.03, -1.3 + k * 0.85)
		var kind: String = ["grain_sack", "stores_crate", "biscuit_box", "grain_sack"][k]
		_add_prop(kind, base * Transform3D(_prop_basis(kind), local))


func _stores_pile(p: Vector2) -> void:
	var y := _skirt_h(p.x, p.y)
	for k in 10:
		var kind: String = ["stores_crate", "stores_crate", "biscuit_box", "ammo_box", "water_cask", "grain_sack"][_rng.randi() % 6]
		var off := Vector3(_rng.randf_range(-2.2, 2.2), y, _rng.randf_range(-1.6, 1.6))
		_add_prop(kind, Transform3D(_prop_basis(kind), Vector3(p.x, 0, p.y) + off))


# --- props on the map ---------------------------------------------------------------

func _dress_map() -> void:
	# Stores stacks inside the stores enclosure (see TofrekMap._stores_enclosure).
	for row in 2:
		for k in 6:
			_stack(116 + k * 12, 10 + row * 14, k + row * 2)
	for w in [[120, 46, 1], [150, 40, 0], [168, 52, 1]]:
		_wagon_load(w)
	for k in 3:
		_on_top(101 + (k % 2), 113 + k * 2, ["stores_crate", "water_cask", "grain_sack"][k], k == 2)
	# The House's redoubt: sandbags being laid on the parapets, ammunition and
	# water by the hedge corners, wire and spare bags lying about.
	_parapet(Vector2i(47, 87), Vector2i(58, 87))
	_parapet(Vector2i(47, 88), Vector2i(47, 106))
	_parapet(Vector2i(64, 130), Vector2i(78, 130))
	_cluster(Vector3(46.3, GROUND_Y, 43.4), ["water_cask", "water_cask", "wire_reel", "ammo_box"])
	_cluster(Vector3(31.0, GROUND_Y, 43.3), ["ammo_box", "ammo_box", "biscuit_box"])
	_cluster(Vector3(46.3, GROUND_Y, 65.8), ["biscuit_box", "grain_sack", "stores_crate"])
	_cluster(Vector3(40.0, GROUND_Y, 64.6), ["sandbag", "sandbag", "sandbag", "sandbag"])
	_cluster(Vector3(25.0, GROUND_Y, 47.2), ["ammo_box", "water_cask"])
	_cluster(Vector3(56.5, GROUND_Y, 37.2), ["wire_reel", "wire_reel"])
	# Inside the stores enclosure, by the hedges.
	_cluster(Vector3(53.5, GROUND_Y, 3.0), ["water_cask", "water_cask", "water_cask"])
	_cluster(Vector3(93.0, GROUND_Y, 34.2), ["stores_crate", "biscuit_box", "grain_sack", "grain_sack"])
	_cluster(Vector3(53.6, GROUND_Y, 26.0), ["ammo_box", "ammo_box", "ammo_box"])


## Crates or sacks on a stores stack of 4 x 3 voxels, and odds and ends round it.
func _stack(x: int, z: int, pick: int) -> void:
	var foot := GROUND_V
	while grid.get_mat(x, foot, z) == int(data.material_by_key["earth"]["id"]):
		foot += 1                                     # on a rise
	var m := grid.get_mat(x, foot, z)
	if m == 0:
		return
	var top := grid.column_top(x + 1, z + 1)
	var c := Vector3((x + 2) * vm, (top + 1) * vm, (z + 1.5) * vm)
	var sup := Vector3i(x + 1, top, z + 1)
	if m == int(data.material_by_key["timber"]["id"]):
		_add_prop("stores_crate", Transform3D(_prop_basis("stores_crate"), c + Vector3(-0.35, 0, 0)), sup)
		_add_prop("biscuit_box", Transform3D(_prop_basis("biscuit_box"), c + Vector3(0.5, 0, 0.1)), Vector3i(x + 2, top, z + 1))
	else:
		_add_prop("grain_sack", Transform3D(_lying("grain_sack"), c + Vector3(0, 0, -0.2)), sup)
		_add_prop("grain_sack", Transform3D(_lying("grain_sack"), c + Vector3(0.1, 0, 0.35)), sup)
	var kinds := ["water_cask", "ammo_box", "biscuit_box", "grain_sack", "stores_crate"]
	for s in 3:
		var kind: String = kinds[(pick + s) % kinds.size()]
		var side := Vector3(-0.35 if s == 0 else (2.35 if s == 1 else 1.0), foot * vm, -0.35 if s == 2 else 0.6)
		_add_prop(kind, Transform3D(_prop_basis(kind), Vector3(x * vm, 0, z * vm) + side))


## Loads on a wagon [x, z, facing]: on top of whatever voxel is there.
func _wagon_load(w: Array) -> void:
	for k in 3:
		var along := 2 + k * 2
		var vx: int = w[0] + (1 + (k % 2) if w[2] == 0 else along)
		var vz: int = w[1] + (along if w[2] == 0 else 1 + (k % 2))
		var kind: String = ["grain_sack", "stores_crate", "ammo_box"][k]
		_on_top(vx, vz, kind, kind == "grain_sack")


## The same dressing for a generated map, from its layout.
func _dress_generated() -> void:
	for k in layout["stacks"].size():
		_stack(layout["stacks"][k][0], layout["stacks"][k][1], k)
	for w in layout["wagons"] + layout["trucks"]:
		_wagon_load(w)
	for p in layout["parapets"]:
		_parapet(Vector2i(p[0], p[1]), Vector2i(p[2], p[3]))
	var sets := [["water_cask", "water_cask", "wire_reel", "ammo_box"], ["ammo_box", "ammo_box", "biscuit_box"],
		["biscuit_box", "grain_sack", "stores_crate"], ["sandbag", "sandbag", "sandbag"]]
	for k in layout["clusters"].size():
		var c: Array = layout["clusters"][k]
		var top := grid.column_top(c[0] * 2, c[1] * 2)
		if top >= 0 and grid.get_mat(c[0] * 2, top, c[1] * 2) == int(data.material_by_key["earth"]["id"]):
			_cluster(Vector3(c[0], (top + 1) * vm, c[1]), sets[(k + int(layout["main"].unicode_at(0))) % sets.size()])
	for h in layout.get("household", []):
		_household(h)
	if layout.has("bunkhouse"):
		_household(layout["bunkhouse"])
	for h in layout.get("homestead", []):
		_homestead(h)
	for s in layout.get("shelters", []):
		_shelter(s)
	for r in layout.get("huts", []):
		_hut_mats(r)


## A mat: centre, which way it runs, which way its short side goes, and its size in metres.
func _mat(centre: Vector3, along: Vector3, up: Vector3, long: float, high: float, support: Variant = null) -> void:
	if not _props.has("mat"):
		var mesh := QuadMesh.new()
		mesh.size = Vector2.ONE
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = load(PROP_DIR + "woven_mat.png")
		mat.normal_enabled = true
		mat.normal_texture = load(PROP_DIR + "woven_mat_n.png")
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR      # its edges are ragged
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.roughness = 1.0
		mesh.material = mat
		_props["mat"] = {"mesh": mesh, "xf": Transform3D(), "items": [], "mmi": null, "half_w": 0.0, "centre_y": 0.0}
	_props["mat"]["items"].append([Transform3D(Basis(along * long, up * high, along.cross(up).normalized()), centre), support])


func _pole(from: Vector3, to: Vector3) -> void:
	if not _props.has("pole"):
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.035
		mesh.bottom_radius = 0.045
		mesh.height = 1.0
		mesh.radial_segments = 7
		mesh.rings = 1
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = load("res://art/thirdparty/polyhaven/weathered_planks_diff.jpg")
		mat.albedo_color = Color(1.0, 0.86, 0.68)
		mat.uv1_scale = Vector3(0.3, 1.0, 1.0)
		mat.roughness = 1.0
		mesh.material = mat
		_props["pole"] = {"mesh": mesh, "xf": Transform3D(), "items": [], "mmi": null, "half_w": 0.04, "centre_y": 0.5}
	var y := to - from
	var x := y.cross(Vector3(0.3, 0.1, 1.0)).normalized()
	_props["pole"]["items"].append([Transform3D(Basis(x, y, x.cross(y.normalized())), (from + to) * 0.5), null])


## A shade shelter: three mats over four crooked poles, one more hung on the sunny side and
## one to sit on.
func _shelter(s: Dictionary) -> void:
	var r: Rect2i = s["at"]
	var y: float = (s["floor"] + 1) * vm
	var o := Vector3(r.position.x + 0.15, y, r.position.y + 0.1)
	var w := r.size.x - 0.3
	var d := r.size.y - 0.2
	var tops := []
	for c in [Vector2(0, 0), Vector2(w, 0), Vector2(w, d), Vector2(0, d)]:
		var foot := o + Vector3(c.x, -0.2, c.y)
		var top := o + Vector3(c.x + _rng.randf_range(-0.07, 0.07), 2.05 + (0.18 if c.y == 0 else 0.0) + _rng.randf_range(-0.04, 0.04), c.y + _rng.randf_range(-0.05, 0.05))
		_pole(foot, top + Vector3(0, 0.12, 0))
		tops.append(top)
	for e in [[0, 1], [3, 2], [0, 3], [1, 2]]:
		var out: Vector3 = (tops[e[1]] - tops[e[0]]).normalized() * 0.15
		_pole(tops[e[0]] - out, tops[e[1]] + out)
	var fall: Vector3 = (tops[3] - tops[0]).normalized()
	for k in 3:
		var t := (k + 0.5) / 3.0
		var mid: Vector3 = (tops[0].lerp(tops[1], t) + tops[3].lerp(tops[2], t)) * 0.5 + Vector3(0, 0.05 + 0.012 * (k % 2), 0)
		var run := fall.rotated(Vector3.UP, _rng.randf_range(-0.04, 0.04))
		_mat(mid, run, run.cross(Vector3.UP).normalized() * (1.0 if k % 2 == 0 else -1.0), d + 0.45, w / 3.0 + 0.22)
	_mat(o + Vector3(w * 0.5, 1.45, -0.03), Vector3.RIGHT, Vector3.UP, w * 0.8, 1.2)
	var turn := Vector3.RIGHT.rotated(Vector3.UP, _rng.randf_range(-0.25, 0.25))
	_mat(o + Vector3(w * 0.45, 0.03, d * 0.55), turn, turn.cross(Vector3.UP), 1.9, 1.05)


## A hut of mats over bent poles, round-shouldered like a tunnel, drawn over its voxels.
## It goes when its roof is shot in; what is left of the voxels then shows.
func _hut_mats(r: Rect2i) -> void:
	var x := r.position.x * 2 + r.size.x
	var z := r.position.y * 2 + r.size.y
	var top := grid.column_top(x, z)
	if top < 0 or grid.get_mat(x, top, z) != int(data.material_by_key["matting"]["id"]):
		return
	if not _props.has("hut"):
		_props["hut"] = {"mesh": _hut_mesh(), "xf": Transform3D(), "items": [], "mmi": null, "half_w": 1.8, "centre_y": 1.0}
	var turn := Basis(Vector3.UP, PI * 0.5 * (_rng.randi() % 4) + _rng.randf_range(-0.03, 0.03))
	var at := Vector3(x, 0, z) * vm + Vector3(0, (top + 1) * vm - 2.0, 0)
	_props["hut"]["items"].append([Transform3D(turn.scaled(Vector3(1, _rng.randf_range(0.99, 1.06), 1)), at), Vector3i(x, top, z)])


func _hut_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var arc: Array[Vector2] = []                       # from the ground on one side over to the other
	var gone: Array[float] = [0.0]
	for i in 25:
		var a := PI * i / 24.0
		var p := Vector2(-signf(cos(a)) * pow(absf(cos(a)), 0.5) * 1.86, pow(sin(a), 0.5) * 2.4)
		if i > 0:
			gone.append(gone[-1] + p.distance_to(arc[-1]))
		arc.append(p)
	var half := 1.8
	var rows := 8
	var sag := func(i: int, j: int) -> float:         # the mats dip between the poles
		return 1.0 - 0.03 * absf(sin(PI * j / 2.0 * 0.5 + 0.3)) + 0.012 * sin(i * 2.1 + j * 1.7)
	for i in 24:
		for j in rows:
			for c in [[0, 0], [0, 1], [1, 1], [0, 0], [1, 1], [1, 0]]:
				var p: Vector2 = arc[i + c[0]] * sag.call(i + c[0], j + c[1])
				var z := lerpf(-half, half, float(j + c[1]) / rows)
				st.set_uv(Vector2(gone[i + c[0]] / 1.9, z / 1.03))
				st.add_vertex(Vector3(p.x, p.y, z))
	for end in [-1, 1]:                                # the two ends, one with a dark doorway
		for i in 24:
			var tri := [Vector2(0, 0), arc[i], arc[i + 1]]
			if end == 1:
				tri = [tri[0], tri[2], tri[1]]
			for p: Vector2 in tri:
				st.set_uv(Vector2(p.x / 1.9, p.y / 1.03))
				st.add_vertex(Vector3(p.x, p.y, end * (half - 0.02)))
	st.generate_normals()
	st.generate_tangents()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load(PROP_DIR + "woven_mat.png")
	mat.normal_enabled = true
	mat.normal_texture = load(PROP_DIR + "woven_mat_n.png")
	mat.albedo_color = Color(0.86, 0.82, 0.78)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 1.0
	st.set_material(mat)
	var mesh := st.commit()
	st.clear()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c in [Vector2(-0.4, 0), Vector2(-0.33, 1.45), Vector2(0.36, 1.4), Vector2(-0.4, 0), Vector2(0.36, 1.4), Vector2(0.42, 0)]:
		st.set_normal(Vector3.BACK)
		st.add_vertex(Vector3(c.x, c.y, half + 0.01))
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.09, 0.07, 0.05)
	dark.cull_mode = BaseMaterial3D.CULL_DISABLED
	dark.roughness = 1.0
	st.set_material(dark)
	return st.commit(mesh)


## A loom or a market stall by a house (RegionMap._household). Its voxels are not drawn; the
## model stands until the last of them has been shot away.
func _household(h: Dictionary) -> void:
	var r: Rect2i = h["at"]
	var voxels := []
	for z in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			for y in range(h["floor"] + 1, h["floor"] + 1 + h["tall"]):
				voxels.append(Vector3i(x, y, z))
	var turn: float = h["turn"] * PI * 0.5 + _rng.randf_range(-0.06, 0.06)
	var mid := Vector3(r.position.x + r.size.x * 0.5, h["floor"] + 1, r.position.y + r.size.y * 0.5) * vm
	_add_prop(h["kind"], Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * HOUSEHOLD_SCALE[h["kind"]]), mid), voxels)


## An adobe house with its own walls in the voxels under it (RegionMap.HOMESTEAD), so it stands
## exactly square to them; or a piece of a building kit (KitPlaces). The models are in metres with their feet at zero.
func _homestead(h: Dictionary) -> void:
	var r: Rect2i = h["at"]
	var mat: int = h.get("material", int(data.material_by_key["adobe_house"]["id"]))
	var voxels := []
	for z in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			for y in range(h["floor"] + 1, grid.column_top(x, z) + 1):
				if grid.get_mat(x, y, z) == mat:
					voxels.append(Vector3i(x, y, z))
	var model: Node3D = load(h.get("model", PROP_DIR + h["kind"] + ".glb")).instantiate()
	model.position = Vector3(r.position.x + r.size.x * 0.5, h["floor"] + 1, r.position.y + r.size.y * 0.5) * vm
	model.rotation.y = h["turn"] * PI * 0.5
	add_child(model)
	_homesteads.append([model, voxels])
	var room: Rect2i = h.get("room", Rect2i())
	if room.size.x > 0:
		_roofs.append([model.find_child("top", true, false), Rect2i(room.position / 2, room.size / 2)])


func _process(_delta: float) -> void:
	if _roofs.is_empty() or not people.is_valid():
		return
	var cells: Array = people.call()
	for r in _roofs:
		r[0].visible = not cells.any(func(c): return r[1].has_point(c))


## Sandbags (prop model) laid along the top of a sandbag voxel line.
func _parapet(a: Vector2i, b: Vector2i) -> void:
	var along_x := a.y == b.y
	var n := (b.x - a.x if along_x else b.y - a.y) + 1
	var len_m := n * vm
	var count := int(len_m / 0.55)
	for k in count:
		var t := (k + 0.5) * 0.55
		var vx := a.x + (int(t / vm) if along_x else 0)
		var vz := a.y + (0 if along_x else int(t / vm))
		var top := grid.column_top(vx, vz)
		if top < GROUND_V or grid.get_mat(vx, top, vz) != int(data.material_by_key["sandbag"]["id"]):
			continue
		var pos := Vector3(a.x * vm + (t if along_x else vm * 0.5), (top + 1) * vm - 0.05, a.y * vm + (vm * 0.5 if along_x else t))
		var basis := _lying("sandbag").rotated(Vector3.UP, (0.0 if along_x else PI * 0.5) + _rng.randf_range(-0.12, 0.12))
		_add_prop("sandbag", Transform3D(basis, pos), Vector3i(vx, top, vz))


func _cluster(c: Vector3, kinds: Array) -> void:
	for k in kinds.size():
		var kind: String = kinds[k]
		var ang := k * 2.4 + _rng.randf_range(-0.3, 0.3)
		var r := 0.0 if k == 0 else 0.55 + 0.15 * k
		var b := _lying(kind) if kind == "sandbag" else _prop_basis(kind)
		_add_prop(kind, Transform3D(b, c + Vector3(cos(ang) * r, 0, sin(ang) * r)))


func _on_top(vx: int, vz: int, kind: String, lying: bool) -> void:
	var top := grid.column_top(vx, vz)
	if top < GROUND_V:
		return
	var pos := Vector3((vx + 0.5) * vm, (top + 1) * vm, (vz + 0.5) * vm)
	_add_prop(kind, Transform3D(_lying(kind) if lying else _prop_basis(kind), pos), Vector3i(vx, top, vz))


func _prop_basis(kind: String) -> Basis:
	var s := _rng.randf_range(0.92, 1.08)
	return Basis(Vector3.UP, _rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * s)


## A sack lying on its side (the model stands upright), or a sandbag, which is
## modelled lying flat already.
func _lying(kind: String) -> Basis:
	var s := _rng.randf_range(0.92, 1.08)
	var turn := Basis(Vector3.UP, _rng.randf_range(-0.2, 0.2))
	if kind == "sandbag":
		return turn.scaled(Vector3.ONE * s)
	return turn * Basis(Vector3.FORWARD, PI * 0.5).scaled(Vector3.ONE * s)


func _prop(kind: String) -> Dictionary:
	if _props.has(kind):
		return _props[kind]
	var entry := {"mesh": null, "xf": Transform3D(), "items": [], "mmi": null, "half_w": 0.2}
	var scn: PackedScene = load(PROP_DIR + kind + ".glb")
	if scn != null:
		var inst := scn.instantiate()
		var mi := _find_mesh(inst)
		if mi != null:
			var xf := mi.transform
			var p := mi.get_parent()
			while p != null and p != inst and p is Node3D:
				xf = (p as Node3D).transform * xf
				p = p.get_parent()
			var box := xf * mi.mesh.get_aabb()
			var centre := box.get_center()
			entry["mesh"] = mi.mesh
			# Origin at the middle of the model's base, so it stands on the ground.
			entry["xf"] = Transform3D(Basis(), Vector3(-centre.x, -box.position.y, -centre.z)) * xf
			entry["half_w"] = minf(box.size.x, box.size.z) * 0.5
			entry["centre_y"] = box.size.y * 0.5
		inst.free()
	_props[kind] = entry
	return entry


func _find_mesh(n: Node) -> MeshInstance3D:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		return n
	for c in n.get_children():
		var r := _find_mesh(c)
		if r != null:
			return r
	return null


func _add_prop(kind: String, xf: Transform3D, support: Variant = null) -> void:
	var p := _prop(kind)
	if p["mesh"] == null:
		return
	var local: Transform3D = p["xf"]
	# A lying model rotated 90 degrees: raise it so it rests on its side.
	if absf(xf.basis.y.normalized().dot(Vector3.UP)) < 0.5:
		local = Transform3D(Basis(), Vector3(0, -p["centre_y"], 0)) * local
		xf = Transform3D(xf.basis, xf.origin + Vector3(0, p["half_w"] * xf.basis.get_scale().x, 0))
	p["items"].append([xf * local, support])


## The ground each prop takes up (Rect2 in metres), for whoever should walk round it. Twigs do not count.
func prop_ground() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for p in _props.values():
		for item in (p["items"] if p["mesh"] != null else []):
			var box: AABB = item[0] * p["mesh"].get_aabb()
			if box.size.y > 0.12:
				out.append(Rect2(box.position.x, box.position.z, box.size.x, box.size.z))
	return out


func _flush_props() -> void:
	var total := 0
	for kind in _props:
		var p: Dictionary = _props[kind]
		if p["mesh"] == null or p["items"].is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = p["mesh"]
		mm.instance_count = p["items"].size()
		for k in p["items"].size():
			mm.set_instance_transform(k, p["items"][k][0])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Props_" + kind
		mmi.multimesh = mm
		add_child(mmi)
		p["mmi"] = mmi
		total += p["items"].size()
	print("camp props: %d" % total)


## Hides props whose supporting voxel has been shot away.
func refresh_supports() -> void:
	for h in _homesteads:
		h[0].visible = h[1].is_empty() or h[1].any(func(v): return grid.get_mat(v.x, v.y, v.z) != 0)
	for kind in _props:
		var p: Dictionary = _props[kind]
		if p["mmi"] == null:
			continue
		var mm: MultiMesh = p["mmi"].multimesh
		for k in p["items"].size():
			var sup = p["items"][k][1]
			if sup is Array:
				sup = null if sup.any(func(v): return grid.get_mat(v.x, v.y, v.z) != 0) else sup[0]
			if sup is Vector3i and grid.get_mat(sup.x, sup.y, sup.z) == 0:
				mm.set_instance_transform(k, Transform3D(Basis().scaled(Vector3.ONE * 0.0001), Vector3(0, -50, 0)))
				p["items"][k][1] = null


# --- dust -------------------------------------------------------------------------

func _ambient_dust() -> void:
	var p := CPUParticles3D.new()
	p.name = "DriftingDust"
	p.amount = 160
	p.lifetime = 16.0
	p.preprocess = 16.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(70, 2.5, 70)
	p.position = Vector3(48, 4.0, 48)
	p.direction = Vector3(1, 0.05, 0.4)
	p.spread = 15.0
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 1.4
	p.gravity = Vector3.ZERO
	p.scale_amount_min = 3.0
	p.scale_amount_max = 7.0
	p.color_ramp = BattleFx.fade_ramp(Color(0.86, 0.77, 0.6, 0.07))
	p.mesh = BattleFx.soft_quad(1.0)
	p.visibility_aabb = AABB(Vector3(-80, -10, -80), Vector3(160, 30, 160))
	add_child(p)
