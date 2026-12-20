## Builds a low-poly stand-in Lee-Enfield (Magazine Lee-Enfield Mk I, 1895
## pattern, long rifle) and writes art/units/lee_enfield.glb.
##   godot --headless --path . --script res://tools/make_lee_enfield.gd
## Same frame as the other rifle models: centred, muzzle at -X, sights +Y,
## right side of the rifle at -Z. Real size: 1.257 m overall.
## Stand-in for the House rifle only; the House Express is not designed yet.
extends SceneTree

const BORE_Y := 0.095
const L := 1.257
const BUTT := L / 2.0      # butt plate x
const MUZZLE := -L / 2.0

var wood := StandardMaterial3D.new()
var steel := StandardMaterial3D.new()
var dark_wood := StandardMaterial3D.new()

func _init() -> void:
	wood.albedo_color = Color(0.40, 0.22, 0.11)
	wood.roughness = 0.55
	dark_wood.albedo_color = Color(0.30, 0.16, 0.08)
	dark_wood.roughness = 0.6
	steel.albedo_color = Color(0.13, 0.13, 0.14)
	steel.metallic = 0.75
	steel.roughness = 0.38

	var root := Node3D.new()
	root.name = "lee_enfield"
	# Butt stock: butt plate to the wrist and the front of the trigger guard.
	_extrude(root, "butt", wood, [
		Vector2(BUTT, 0.062), Vector2(0.42, 0.068), Vector2(0.31, 0.076),
		Vector2(0.27, 0.080), Vector2(0.27, 0.040), Vector2(0.30, 0.030),
		Vector2(0.36, 0.010), Vector2(BUTT, -0.082)], 0.044, 0.006)
	# Fore stock: from the action to the nosecap, under the barrel.
	_extrude(root, "forestock", wood, [
		Vector2(0.27, 0.080), Vector2(0.27, 0.040), Vector2(0.20, 0.040),
		Vector2(0.11, 0.045), Vector2(0.05, 0.062), Vector2(-0.53, 0.072),
		Vector2(-0.555, 0.080), Vector2(-0.555, 0.100), Vector2(0.05, 0.100),
		Vector2(0.10, 0.092)], 0.038, 0.005)
	# Handguard over the barrel, from the rear sight to the front band.
	_extrude(root, "handguard", dark_wood, [
		Vector2(0.03, 0.100), Vector2(-0.50, 0.100), Vector2(-0.50, 0.114),
		Vector2(0.03, 0.116)], 0.026, 0.006)
	# Barrel and receiver.
	_cyl(root, "barrel", steel, Vector3(0.10, BORE_Y, 0), Vector3(MUZZLE, BORE_Y, 0), 0.0095, 10)
	_box(root, "receiver", steel, Vector3(0.185, BORE_Y + 0.004, 0), Vector3(0.17, 0.032, 0.030))
	_cyl(root, "bolt", steel, Vector3(0.285, BORE_Y + 0.012, 0), Vector3(0.12, BORE_Y + 0.012, 0), 0.0085, 10)
	_cyl(root, "bolt_handle", steel, Vector3(0.262, BORE_Y + 0.012, -0.01), Vector3(0.262, BORE_Y - 0.010, -0.062), 0.0045, 8)
	_sphere(root, "bolt_knob", steel, Vector3(0.262, BORE_Y - 0.012, -0.066), 0.010)
	# Detachable box magazine (10 rounds) and the trigger guard.
	_box(root, "magazine", steel, Vector3(0.165, 0.022, 0), Vector3(0.068, 0.05, 0.026))
	_box(root, "trigger_guard", steel, Vector3(0.265, 0.026, 0), Vector3(0.09, 0.008, 0.012))
	_box(root, "trigger", steel, Vector3(0.258, 0.034, 0), Vector3(0.006, 0.022, 0.006))
	# Sights, bands, nosecap.
	_box(root, "rear_sight", steel, Vector3(0.04, BORE_Y + 0.026, 0), Vector3(0.07, 0.014, 0.024))
	_box(root, "front_sight", steel, Vector3(MUZZLE + 0.025, BORE_Y + 0.016, 0), Vector3(0.014, 0.014, 0.004))
	_box(root, "nosecap", steel, Vector3(-0.57, BORE_Y - 0.004, 0), Vector3(0.035, 0.036, 0.040))
	for bx in [-0.24, -0.47]:
		_box(root, "band", steel, Vector3(bx, 0.086, 0), Vector3(0.014, 0.056, 0.042))
	_box(root, "butt_plate", steel, Vector3(BUTT - 0.003, -0.010, 0), Vector3(0.006, 0.146, 0.046))
	# Sling swivels.
	_box(root, "swivel_front", steel, Vector3(-0.36, 0.060, 0), Vector3(0.020, 0.012, 0.004))
	_box(root, "swivel_rear", steel, Vector3(0.48, -0.018, 0), Vector3(0.020, 0.012, 0.004))

	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	doc.append_from_scene(root, state)
	var out := "res://art/units/lee_enfield.glb"
	var err := doc.write_to_filesystem(state, ProjectSettings.globalize_path(out))
	print("wrote ", out, " err=", err)
	quit()

## Side profile in XY, extruded along Z with a small bevel on the edges.
func _extrude(root: Node3D, nm: String, mat: Material, pts: Array, width: float, bevel: float) -> void:
	var poly := PackedVector2Array(pts)
	var tris := Geometry2D.triangulate_polygon(poly)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw := width / 2.0
	var inner := hw - bevel
	var inset := Geometry2D.offset_polygon(poly, -bevel * 0.6)
	var ip: PackedVector2Array = inset[0] if inset.size() > 0 else poly
	var itris := Geometry2D.triangulate_polygon(ip)
	# Faces (slightly inset) on both sides.
	for side in [1.0, -1.0]:
		for i in range(0, itris.size(), 3):
			var a := ip[itris[i]]; var b := ip[itris[i + 1]]; var c := ip[itris[i + 2]]
			var va := Vector3(a.x, a.y, side * hw); var vb := Vector3(b.x, b.y, side * hw); var vc := Vector3(c.x, c.y, side * hw)
			if side > 0:
				_tri(st, va, vc, vb)
			else:
				_tri(st, va, vb, vc)
	# Bevel ring from each face to the outline, then the outline band.
	_ring(st, ip, poly, hw, inner)
	_ring(st, ip, poly, -hw, -inner)
	var n := poly.size()
	for i in n:
		var p0 := poly[i]; var p1 := poly[(i + 1) % n]
		var a := Vector3(p0.x, p0.y, inner); var b := Vector3(p1.x, p1.y, inner)
		var c := Vector3(p1.x, p1.y, -inner); var d := Vector3(p0.x, p0.y, -inner)
		_quad(st, a, b, c, d, poly)
	st.generate_normals()
	_add(root, nm, st.commit(), mat)

func _ring(st: SurfaceTool, ip: PackedVector2Array, poly: PackedVector2Array, z_face: float, z_edge: float) -> void:
	if ip.size() != poly.size():
		return
	var n := poly.size()
	for i in n:
		var j := (i + 1) % n
		var a := Vector3(ip[i].x, ip[i].y, z_face); var b := Vector3(ip[j].x, ip[j].y, z_face)
		var c := Vector3(poly[j].x, poly[j].y, z_edge); var d := Vector3(poly[i].x, poly[i].y, z_edge)
		_quad(st, a, b, c, d, poly)

## Adds a quad, flipping it so it faces away from the profile's middle.
func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, poly: PackedVector2Array) -> void:
	var mid := Vector2.ZERO
	for p in poly:
		mid += p
	mid /= poly.size()
	var centre := (a + b + c + d) / 4.0
	var nrm := (b - a).cross(c - a)
	var out := Vector3(centre.x - mid.x, centre.y - mid.y, centre.z)
	if nrm.dot(out) > 0:
		_tri(st, a, c, b); _tri(st, a, d, c)
	else:
		_tri(st, a, b, c); _tri(st, a, c, d)

func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	st.add_vertex(a); st.add_vertex(b); st.add_vertex(c)

func _box(root: Node3D, nm: String, mat: Material, centre: Vector3, size: Vector3) -> void:
	var m := BoxMesh.new()
	m.size = size
	_add(root, nm, m, mat).position = centre

func _sphere(root: Node3D, nm: String, mat: Material, centre: Vector3, r: float) -> void:
	var m := SphereMesh.new()
	m.radius = r; m.height = r * 2.0; m.radial_segments = 8; m.rings = 4
	_add(root, nm, m, mat).position = centre

func _cyl(root: Node3D, nm: String, mat: Material, a: Vector3, b: Vector3, r: float, seg: int) -> void:
	var m := CylinderMesh.new()
	m.top_radius = r; m.bottom_radius = r; m.height = a.distance_to(b); m.radial_segments = seg; m.rings = 1
	var mi := _add(root, nm, m, mat)
	var y := (b - a).normalized()
	var x := y.cross(Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT).normalized()
	var z := x.cross(y)
	mi.transform = Transform3D(Basis(x, y, z), (a + b) / 2.0)

func _add(root: Node3D, nm: String, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = mesh
	mi.material_override = null
	mesh.surface_set_material(0, mat)
	root.add_child(mi)
	mi.owner = root
	return mi
