## Builds a low-poly DSL-CX repeating pneumatic crossbow (the Ottawa Scouts'
## silent weapon) and writes art/units/dsl_cx.glb.
##   godot --headless --path . --script res://tools/make_dsl_cx.gd
## Same frame as the rifle models, so it uses the two-handed rifle carry:
## centred, front (prod) at -X, top +Y, right side at -Z; right hand on the
## wrist of the stock at x = +0.30, left hand on the tiller at x = -0.06.
## The DSL-CX has no canon drawing. This look is Claude's provisional reading
## of the armoury notes (pneumatic cocking, 6-bolt cassette, steel prod,
## 1890s gunsmith style); no stats come from the model. About 0.94 m long,
## prod about 0.68 m tip to tip.
extends SceneTree

const RAIL_Y := 0.100      # top of the tiller, where the bolts ride
const BUTT := 0.40
const NOSE := -0.54

var wood := StandardMaterial3D.new()
var dark_wood := StandardMaterial3D.new()
var steel := StandardMaterial3D.new()
var blued := StandardMaterial3D.new()
var brass := StandardMaterial3D.new()
var cord := StandardMaterial3D.new()

func _init() -> void:
	wood.albedo_color = Color(0.40, 0.22, 0.11)
	wood.roughness = 0.55
	dark_wood.albedo_color = Color(0.30, 0.16, 0.08)
	dark_wood.roughness = 0.6
	steel.albedo_color = Color(0.13, 0.13, 0.14)
	steel.metallic = 0.75
	steel.roughness = 0.38
	blued.albedo_color = Color(0.09, 0.10, 0.13)
	blued.metallic = 0.8
	blued.roughness = 0.3
	brass.albedo_color = Color(0.62, 0.47, 0.20)
	brass.metallic = 0.85
	brass.roughness = 0.35
	cord.albedo_color = Color(0.55, 0.50, 0.40)
	cord.roughness = 0.9

	var root := Node3D.new()
	root.name = "dsl_cx"
	# Butt stock with a pistol-grip wrist (right hand at x = 0.30).
	_extrude(root, "butt", wood, [
		Vector2(0.21, 0.088), Vector2(0.30, 0.082), Vector2(BUTT, 0.068),
		Vector2(BUTT, -0.070), Vector2(0.33, -0.030), Vector2(0.31, -0.048),
		Vector2(0.275, -0.048), Vector2(0.25, 0.030),
		Vector2(0.21, 0.040)], 0.046, 0.004)
	# Tiller: the fore stock that carries the rail, from the action to the prod.
	_extrude(root, "tiller", dark_wood, [
		Vector2(0.21, 0.088), Vector2(0.21, 0.040), Vector2(0.10, 0.042),
		Vector2(0.02, 0.050), Vector2(-0.44, 0.060), Vector2(-0.47, 0.072),
		Vector2(-0.47, RAIL_Y), Vector2(0.21, RAIL_Y)], 0.040, 0.005)
	# Steel flight rail along the top and the action housing.
	_box(root, "rail", steel, Vector3(-0.17, RAIL_Y + 0.005, 0), Vector3(0.62, 0.010, 0.018))
	_box(root, "action", blued, Vector3(0.15, RAIL_Y + 0.016, 0), Vector3(0.13, 0.034, 0.036))
	# Six-bolt cassette on top, ahead of the action, with a brass plate and bolt tips.
	_box(root, "cassette", blued, Vector3(-0.03, RAIL_Y + 0.040, 0), Vector3(0.22, 0.050, 0.044))
	_box(root, "cassette_plate", brass, Vector3(-0.03, RAIL_Y + 0.040, -0.0225), Vector3(0.09, 0.022, 0.002))
	for i in 3:
		for side in [-1.0, 1.0]:
			_cyl(root, "bolt_tip", steel, Vector3(-0.14, RAIL_Y + 0.030 + 0.016 * i, side * 0.010),
				Vector3(-0.175, RAIL_Y + 0.030 + 0.016 * i, side * 0.010), 0.004, 6)
	# Bolt on the rail, ready to loose.
	_cyl(root, "bolt", steel, Vector3(-0.15, RAIL_Y + 0.016, 0), Vector3(-0.42, RAIL_Y + 0.016, 0), 0.0045, 6)
	_box(root, "bolt_head", steel, Vector3(-0.43, RAIL_Y + 0.016, 0), Vector3(0.025, 0.010, 0.010))
	# Prod: steel limbs swept back from a riser block at the nose, with a stirrup.
	_box(root, "riser", blued, Vector3(-0.49, RAIL_Y - 0.008, 0), Vector3(0.05, 0.05, 0.08))
	var tips := []
	for side in [-1.0, 1.0]:
		var p0 := Vector3(-0.50, RAIL_Y - 0.005, side * 0.035)
		var p1 := Vector3(-0.48, RAIL_Y - 0.005, side * 0.20)
		var p2 := Vector3(-0.43, RAIL_Y - 0.005, side * 0.30)
		var p3 := Vector3(-0.38, RAIL_Y - 0.005, side * 0.34)
		_limb(root, p0, p1, 0.012)
		_limb(root, p1, p2, 0.010)
		_limb(root, p2, p3, 0.008)
		_sphere(root, "limb_tip", brass, p3, 0.008)
		tips.append(p3)
	_cyl(root, "stirrup", steel, Vector3(-0.515, RAIL_Y - 0.03, -0.03), Vector3(NOSE, RAIL_Y - 0.03, 0.0), 0.004, 6)
	_cyl(root, "stirrup2", steel, Vector3(-0.515, RAIL_Y - 0.03, 0.03), Vector3(NOSE, RAIL_Y - 0.03, 0.0), 0.004, 6)
	# String drawn back to the latch at the front of the action (cocked).
	var latch := Vector3(0.085, RAIL_Y + 0.012, 0)
	for t in tips:
		_cyl(root, "string", cord, t, latch, 0.0022, 5)
	# Pneumatic cocking: air bottle under the tiller, line to the action, gauge.
	_cyl(root, "air_bottle", brass, Vector3(-0.12, 0.028, 0), Vector3(-0.42, 0.034, 0), 0.020, 12)
	_sphere(root, "bottle_cap", brass, Vector3(-0.42, 0.034, 0), 0.020)
	_cyl(root, "valve", steel, Vector3(-0.10, 0.028, 0), Vector3(-0.12, 0.028, 0), 0.010, 8)
	_cyl(root, "air_line", steel, Vector3(-0.10, 0.028, -0.012), Vector3(0.12, 0.085, -0.022), 0.003, 5)
	_cyl(root, "gauge", brass, Vector3(0.13, RAIL_Y + 0.010, -0.018), Vector3(0.13, RAIL_Y + 0.010, -0.032), 0.013, 12)
	_box(root, "bottle_band", steel, Vector3(-0.30, 0.050, 0), Vector3(0.012, 0.040, 0.046))
	# Trigger, guard, butt plate, sling swivels.
	_box(root, "trigger_guard", steel, Vector3(0.235, 0.026, 0), Vector3(0.07, 0.008, 0.012))
	_box(root, "trigger", steel, Vector3(0.24, 0.036, 0), Vector3(0.006, 0.020, 0.006))
	_box(root, "butt_plate", steel, Vector3(BUTT - 0.003, -0.001, 0), Vector3(0.006, 0.138, 0.048))
	_box(root, "swivel_front", steel, Vector3(-0.30, 0.012, 0), Vector3(0.020, 0.012, 0.004))
	_box(root, "swivel_rear", steel, Vector3(0.36, -0.040, 0), Vector3(0.020, 0.012, 0.004))

	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	doc.append_from_scene(root, state)
	var out := "res://art/units/dsl_cx.glb"
	var err := doc.write_to_filesystem(state, ProjectSettings.globalize_path(out))
	print("wrote ", out, " err=", err)
	quit()

## A flat steel limb segment (wide in Y, thin front to back).
func _limb(root: Node3D, a: Vector3, b: Vector3, thick: float) -> void:
	var m := BoxMesh.new()
	m.size = Vector3(thick, 0.028, a.distance_to(b) + 0.004)
	var mi := _add(root, "limb", m, steel)
	var z := (b - a).normalized()
	var x := Vector3.UP.cross(z).normalized()
	mi.transform = Transform3D(Basis(x, z.cross(x), z), (a + b) / 2.0)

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
