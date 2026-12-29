## What grows on the campaign map: thorn scrub and flat-topped acacia along the
## watercourses, palms round the sweet wells and at Tokar. Scattered from the cover
## picture, which tools/map/bake_suakin.py makes, so green ground means water is near.
class_name MapGrowth
extends Node3D

const SCRUB := "res://art/tofrek/scatter/tofrek_scrub_%02d.png"
const SCRUB_KINDS: Array[int] = [2, 7, 11, 16]
const STEP := 0.34                 # miles between the spots that are tried
const CLEAR := 1.7                 # miles kept open round a place, so houses stand free


func build(cover: Image, ground: WorldGround, places: Array[Vector2]) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1885
	var bushes := {}
	for k in SCRUB_KINDS:
		bushes[k] = []
	var trees: Array[Transform3D] = []
	var palms: Array[Transform3D] = []
	for iz in int(ground.size.y / STEP):
		for ix in int(ground.size.x / STEP):
			var p := (Vector2(ix, iz) + Vector2(rng.randf(), rng.randf())) * STEP
			var pick := rng.randf()
			var c := cover.get_pixelv(Vector2i(p / ground.size * Vector2(cover.get_size() - Vector2i.ONE)))
			if c.r > 0.1 or c.g + c.b < 0.05:
				continue
			if places.any(func(q: Vector2) -> bool: return q.distance_to(p) < CLEAR):
				continue
			var turn := Basis(Vector3.UP, rng.randf() * TAU)
			if pick < c.b * 0.4:
				palms.append(Transform3D(turn.scaled(Vector3.ONE * rng.randf_range(0.5, 0.8)), ground.on(p)))
			elif pick < c.b * 0.4 + c.g * 0.13:
				trees.append(Transform3D(turn.scaled(Vector3.ONE * rng.randf_range(0.4, 0.7)), ground.on(p)))
			elif pick < c.b * 0.6 + c.g * 0.6:
				bushes[SCRUB_KINDS[rng.randi() % SCRUB_KINDS.size()]].append(Transform3D(Basis().scaled(Vector3.ONE * rng.randf_range(0.3, 0.55)), ground.on(p, -0.01)))
	for k in SCRUB_KINDS:
		var q := QuadMesh.new()
		q.center_offset = Vector3(0, 0.17, 0)
		var m := TofrekDressing.sprite_material(load(SCRUB % k))
		m.albedo_color = Color(1.0, 1.0, 0.72)
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED     # lit, a card facing the camera goes black
		q.material = m
		_scatter(q, bushes[k], false)
	_scatter(_acacia(), trees, true)
	_scatter(_palm(), palms, true)


func _scatter(mesh: Mesh, at: Array, shadows: bool) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = at.size()
	for i in at.size():
		mm.set_instance_transform(i, at[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## A leaning trunk under two flat, ragged layers of leaves.
static func _acacia() -> ArrayMesh:
	var st := _start()
	_trunk(st, Vector3.ZERO, Vector3(0.06, 0.62, 0.0), 0.05, 0.03, Color("5b4632"))
	_trunk(st, Vector3(0.03, 0.34, 0.0), Vector3(-0.25, 0.6, 0.1), 0.03, 0.015, Color("5b4632"))
	for layer in [[Vector3(0.14, 0.62, 0.05), 0.36, 0.13, 3], [Vector3(-0.27, 0.56, 0.1), 0.28, 0.1, 8], [Vector3(0.0, 0.7, -0.15), 0.27, 0.1, 5]]:
		var at: Vector3 = layer[0]
		for i in 9:
			var a := _rim(i, layer[1], layer[3])
			var b := _rim(i + 1, layer[1], layer[3])
			_tri(st, at + Vector3(0, layer[2], 0), at + b, at + a, Color("6c7544") if (i + int(layer[3])) % 3 else Color("7f8550"))
			_tri(st, at + Vector3(0, -layer[2] * 0.4, 0), at + a, at + b, Color("454b2c"))
	return _done(st)


static func _rim(i: int, r: float, odd: int) -> Vector3:
	return Vector3.RIGHT.rotated(Vector3.UP, (i % 9) * TAU / 9) * r * (1.0 + 0.26 * sin((i % 9) * 2.7 + odd))


## A tall trunk with a crown of drooping fronds.
static func _palm() -> ArrayMesh:
	var st := _start()
	_trunk(st, Vector3.ZERO, Vector3(0.05, 0.85, 0.02), 0.045, 0.03, Color("6e5840"))
	var top := Vector3(0.05, 0.85, 0.02)
	for i in 11:
		var out := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 11 + (i % 3) * 0.2)
		var side := out.cross(Vector3.UP) * 0.075
		var lift := 0.13 if i % 2 == 0 else 0.03
		var mid := top + out * 0.24 + Vector3(0, lift, 0)
		var tip := top + out * 0.46 + Vector3(0, lift - 0.2, 0)
		var leaf := Color("5f7338") if i % 2 == 0 else Color("4b6030")
		for f in [[top, mid + side, mid - side], [mid - side, mid + side, tip]]:
			_tri(st, f[0], f[1], f[2], leaf)
			_tri(st, f[0], f[2], f[1], leaf)
	return _done(st)


static func _trunk(st: SurfaceTool, a: Vector3, b: Vector3, ra: float, rb: float, colour: Color) -> void:
	for i in 5:
		var u := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 5)
		var v := Vector3.RIGHT.rotated(Vector3.UP, (i + 1) * TAU / 5)
		_tri(st, a + u * ra, b + u * rb, a + v * ra, colour)
		_tri(st, a + v * ra, b + u * rb, b + v * rb, colour)


static func _start() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	return st


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, colour: Color) -> void:
	for v in [a, b, c]:
		st.set_color(colour)
		st.add_vertex(v)


static func _done(st: SurfaceTool) -> ArrayMesh:
	st.generate_normals()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 1.0
	m.metallic_specular = 0.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(m)
	return st.commit()
