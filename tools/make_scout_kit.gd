## Builds the Ottawa Scouts' kit in code and writes it to art/units:
## hand_axe.glb, leather_shield.glb and maple_patch.glb.
##   godot --headless --path . --script res://tools/make_scout_kit.gd
## All in metres. The axe has its grip at the origin, the haft up +Y and the edge at +X.
## The shield faces +Z, its middle just ahead of the origin, and is plain leather on purpose:
## no markings that would claim to be any one nation's. The patch faces +Z.
extends SceneTree

## Right half of a maple leaf, from the tip down to the stem (x, y), then mirrored.
const LEAF := [Vector2(0, 1.0), Vector2(0.17, 0.68), Vector2(0.36, 0.78), Vector2(0.28, 0.30), Vector2(0.52, 0.52),
	Vector2(0.60, 0.40), Vector2(0.88, 0.45), Vector2(0.78, 0.18), Vector2(0.94, 0.08), Vector2(0.48, -0.28),
	Vector2(0.54, -0.46), Vector2(0.05, -0.38), Vector2(0.05, -0.85)]


func _init() -> void:
	_save(_axe(), "hand_axe")
	_save(_shield(), "leather_shield")
	_save(_patch(), "maple_patch")
	quit()


func _axe() -> Node3D:
	var root := Node3D.new()
	var ash := _mat(Color(0.46, 0.31, 0.17), 0.65)
	var steel := _mat(Color(0.20, 0.21, 0.23), 0.42, 0.75)
	var edge := _mat(Color(0.66, 0.68, 0.70), 0.25, 0.85)
	var wrap := _mat(Color(0.20, 0.12, 0.07), 0.9)
	# Haft: oval, a little forward sweep, a knob at the foot. 0.45 m in all.
	var line := [Vector3(0.012, -0.10, 0), Vector3(0.0, -0.06, 0), Vector3(-0.004, 0.06, 0), Vector3(0, 0.20, 0), Vector3(0, 0.345, 0)]
	for i in line.size() - 1:
		_rod(root, ash, line[i], line[i + 1], 0.0135, 0.0125)
	_rod(root, ash, line[0] + Vector3(0.002, -0.004, 0), line[0] + Vector3(0, 0.014, 0), 0.017, 0.0145)
	_rod(root, wrap, Vector3(-0.0005, -0.045, 0), Vector3(-0.003, 0.055, 0), 0.0155, 0.0155)
	# Head: poll behind, cheeks thinning to a bearded edge.
	_wedge(root, steel, [Vector2(-0.032, 0.342), Vector2(0.022, 0.342), Vector2(0.022, 0.286), Vector2(-0.032, 0.286)], 0.017, 0.017)
	_wedge(root, steel, [Vector2(0.020, 0.340), Vector2(0.088, 0.356), Vector2(0.088, 0.246), Vector2(0.020, 0.288)], 0.014, 0.005)
	_wedge(root, edge, [Vector2(0.088, 0.356), Vector2(0.104, 0.362), Vector2(0.104, 0.236), Vector2(0.088, 0.246)], 0.005, 0.0004)
	return root


func _shield() -> Node3D:
	var root := Node3D.new()
	var hide := _mat(Color(0.34, 0.20, 0.10), 0.72)
	var back := _mat(Color(0.45, 0.32, 0.20), 0.9)
	var rim := _mat(Color(0.17, 0.10, 0.06), 0.8)
	hide.cull_mode = BaseMaterial3D.CULL_BACK
	_dome(root, hide, 0.30, 0.055, 0.0, true)
	_dome(root, back, 0.30, 0.055, -0.010, false)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.287
	ring.outer_radius = 0.309
	ring.rings = 40
	ring.ring_segments = 8
	_add(root, ring, rim).rotation_degrees.x = 90.0
	# Stitches round the edge, and the two arm straps behind.
	for i in 36:
		var a := TAU * i / 36.0
		var dot := BoxMesh.new()
		dot.size = Vector3(0.017, 0.004, 0.003)
		var s := _add(root, dot, back)
		s.position = Vector3(cos(a) * 0.268, sin(a) * 0.268, 0.0135)
		s.rotation.z = a
	for x in [-0.09, 0.07]:
		_rod(root, rim, Vector3(x, -0.07, 0.03), Vector3(x, -0.05, -0.045), 0.010, 0.010)
		_rod(root, rim, Vector3(x, -0.05, -0.045), Vector3(x, 0.05, -0.045), 0.010, 0.010)
		_rod(root, rim, Vector3(x, 0.05, -0.045), Vector3(x, 0.07, 0.03), 0.010, 0.010)
	for m in root.get_children():
		m.position.z += 0.045               # clear of the fingers behind it
	return root


## An orange leaf on a dark round of cloth, 7 cm across.
func _patch() -> Node3D:
	var root := Node3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.035
	disc.bottom_radius = 0.035
	disc.height = 0.003
	disc.radial_segments = 28
	_add(root, disc, _mat(Color(0.15, 0.13, 0.10), 0.95)).rotation_degrees.x = 90.0
	var line := PackedVector2Array()
	for p in LEAF:
		line.append(p * 0.030)
	for i in range(LEAF.size() - 1, 0, -1):
		line.append(Vector2(-LEAF[i].x, LEAF[i].y) * 0.030)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.BACK)
	var ids := Geometry2D.triangulate_polygon(line)
	assert(not ids.is_empty())
	for t in range(0, ids.size(), 3):
		var a := line[ids[t]]
		var b := line[ids[t + 1]]
		var c := line[ids[t + 2]]
		for p in ([a, c, b] if (b - a).cross(c - a) > 0 else [a, b, c]):       # front faces wind clockwise
			st.add_vertex(Vector3(p.x, p.y, 0.0024))
	_add(root, st.commit(), _mat(Color(0.93, 0.42, 0.06), 0.85))
	return root


func _dome(root: Node3D, mat: Material, radius: float, rise: float, z: float, front: bool) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var at := func(r: int, k: int) -> Vector3:
		var w := r / 6.0
		var a := TAU * k / 40.0
		return Vector3(cos(a) * w * radius, sin(a) * w * radius, z + rise * (1.0 - w * w))
	for r in 6:
		for k in 40:
			var q := [at.call(r, k), at.call(r + 1, k), at.call(r + 1, k + 1), at.call(r, k + 1)]
			for i in ([0, 2, 1, 0, 3, 2] if front else [0, 1, 2, 0, 2, 3]):
				var n := Vector3(q[i].x * 2.0 * rise / (radius * radius), q[i].y * 2.0 * rise / (radius * radius), 1.0).normalized()
				st.set_normal(n if front else -n)
				st.add_vertex(q[i])
	_add(root, st.commit(), mat)


## A slab between four corners (x, y), its half thickness going from a on the left to b on the right.
func _wedge(root: Node3D, mat: Material, c: Array, a: float, b: float) -> void:
	var f := [Vector3(c[0].x, c[0].y, a), Vector3(c[1].x, c[1].y, b), Vector3(c[2].x, c[2].y, b), Vector3(c[3].x, c[3].y, a)]
	var k := f.map(func(p): return Vector3(p.x, p.y, -p.z))
	var middle := Vector3.ZERO
	for p in f + k:
		middle += p / 8.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in [[f[0], f[1], f[2], f[3]], [k[0], k[1], k[2], k[3]], [f[0], f[1], k[1], k[0]], [f[1], f[2], k[2], k[1]], [f[2], f[3], k[3], k[2]], [f[3], f[0], k[0], k[3]]]:
		var n: Vector3 = (q[1] - q[0]).cross(q[2] - q[0]).normalized()
		var out: bool = n.dot((q[0] + q[1] + q[2] + q[3]) / 4.0 - middle) > 0.0
		st.set_normal(n if out else -n)
		for i in ([0, 2, 1, 0, 3, 2] if out else [0, 1, 2, 0, 2, 3]):
			st.add_vertex(q[i])
	_add(root, st.commit(), mat)


func _rod(root: Node3D, mat: Material, a: Vector3, b: Vector3, ra: float, rb: float) -> void:
	var m := CylinderMesh.new()
	m.bottom_radius = ra
	m.top_radius = rb
	m.height = a.distance_to(b)
	m.radial_segments = 10
	m.rings = 1
	var y := (b - a).normalized()
	var x := y.cross(Vector3.BACK if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	_add(root, m, mat).transform = Transform3D(Basis(x, y, x.cross(y)), (a + b) / 2.0)


func _mat(c: Color, rough: float, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


func _add(root: Node3D, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mesh.surface_set_material(0, mat)
	root.add_child(mi)
	mi.owner = root
	return mi


func _save(root: Node3D, name: String) -> void:
	root.name = name
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var err := doc.append_from_scene(root, state)
	if err == OK:
		err = doc.write_to_filesystem(state, "res://art/units/%s.glb" % name)
	print("%s: %s" % [name, error_string(err)])
	root.free()
