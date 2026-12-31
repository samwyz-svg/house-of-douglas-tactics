## Builds the House's two pistols and the medic's kit from simple shapes and
## writes them to art/units/.
##   godot --headless --path . --script res://tools/make_sidearms.gd
## Pistols: muzzle -X, sights +Y, origin in the palm. The armoury notes give only
## "helical-magazine pistol, 40 rounds" and ".50 pistol, 12 rounds", so both looks
## are Claude's provisional reading, like the DSL-CX's.
## Kit: metres, x = the wearer's left, z = ahead. No red cross: that emblem is
## protected by law, in games too.
extends SceneTree

var blued := _mat(Color(0.10, 0.11, 0.14), 0.8, 0.32)
var steel := _mat(Color(0.32, 0.32, 0.34), 0.8, 0.35)
var wood := _mat(Color(0.36, 0.19, 0.10), 0.0, 0.55)
var brass := _mat(Color(0.62, 0.47, 0.20), 0.85, 0.35)
var leather := _mat(Color(0.33, 0.19, 0.10), 0.0, 0.7)
var linen := _mat(Color(0.90, 0.87, 0.78), 0.0, 0.95)


func _init() -> void:
	_save(_helical(), "helical_pistol")
	_save(_fifty(), "pistol_50")
	_save(_satchel(), "medic_satchel")
	_save(_armband(), "medic_armband")
	quit()


## Slim barrel over a fat 40-round tube that runs forward of the grip.
func _helical() -> Node3D:
	var r := Node3D.new()
	_grip(r, 0.030)
	_box(r, blued, Vector3(-0.035, 0.068, 0), Vector3(0.165, 0.036, 0.028))
	_cyl(r, blued, Vector3(-0.11, 0.074, 0), Vector3(-0.235, 0.074, 0), 0.0085)
	_cyl(r, steel, Vector3(-0.050, 0.030, 0), Vector3(-0.205, 0.036, 0), 0.0215)
	for i in 4:
		_cyl(r, blued, Vector3(-0.068 - i * 0.036, 0.0307 + i * 0.0014, 0), Vector3(-0.074 - i * 0.036, 0.0309 + i * 0.0014, 0), 0.0228)
	_cyl(r, brass, Vector3(-0.205, 0.036, 0), Vector3(-0.212, 0.036, 0), 0.017)
	_box(r, steel, Vector3(-0.228, 0.086, 0), Vector3(0.008, 0.010, 0.003))
	_box(r, steel, Vector3(0.040, 0.088, 0), Vector3(0.008, 0.008, 0.014))
	return r


## A heavy slab-sided automatic.
func _fifty() -> Node3D:
	var r := Node3D.new()
	_grip(r, 0.036)
	_box(r, blued, Vector3(-0.055, 0.072, 0), Vector3(0.225, 0.044, 0.034))
	_box(r, steel, Vector3(-0.050, 0.046, 0), Vector3(0.180, 0.014, 0.030))
	_cyl(r, steel, Vector3(-0.160, 0.074, 0), Vector3(-0.195, 0.074, 0), 0.0125)
	_box(r, blued, Vector3(0.062, 0.084, 0), Vector3(0.014, 0.022, 0.010))
	_box(r, steel, Vector3(-0.158, 0.098, 0), Vector3(0.010, 0.010, 0.004))
	_box(r, brass, Vector3(-0.030, 0.074, -0.0175), Vector3(0.040, 0.014, 0.002))
	return r


func _grip(r: Node3D, width: float) -> void:
	for part in [[wood, Vector3(0.044, 0.105, width)], [steel, Vector3(0.050, 0.010, width + 0.002)]]:
		var g := _box(r, part[0], Vector3(0.012, -0.004, 0) if part[0] == wood else Vector3(0.026, -0.058, 0), part[1])
		g.rotation_degrees.z = 15.0
	_box(r, steel, Vector3(-0.034, 0.012, 0), Vector3(0.046, 0.004, 0.010))
	_box(r, steel, Vector3(-0.056, 0.028, 0), Vector3(0.004, 0.034, 0.010))
	_box(r, steel, Vector3(-0.030, 0.030, 0), Vector3(0.005, 0.022, 0.006))


## Hangs on his left hip; origin at the middle of the bag's inner face.
func _satchel() -> Node3D:
	var r := Node3D.new()
	_box(r, leather, Vector3(0.055, 0, 0), Vector3(0.10, 0.20, 0.27))
	_box(r, _mat(Color(0.40, 0.24, 0.13), 0.0, 0.65), Vector3(0.060, 0.045, 0), Vector3(0.106, 0.125, 0.28))
	for z in [-0.07, 0.07]:
		_box(r, leather, Vector3(0.114, 0.0, z), Vector3(0.006, 0.13, 0.022))
		_box(r, brass, Vector3(0.118, -0.03, z), Vector3(0.005, 0.022, 0.026))
	_cyl(r, linen, Vector3(0.055, 0.135, -0.09), Vector3(0.055, 0.135, 0.09), 0.036)    # rolled bandage under the flap strap
	for z in [-0.05, 0.05]:
		_box(r, leather, Vector3(0.055, 0.135, z), Vector3(0.080, 0.078, 0.014))
	return r


## Round the upper arm; the arm runs along y.
func _armband() -> Node3D:
	var r := Node3D.new()
	_cyl(r, linen, Vector3(0, -0.045, 0), Vector3(0, 0.045, 0), 1.0)      # radius set where it is worn
	return r


# --- pieces ------------------------------------------------------------------------------

func _mat(c: Color, metal: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metal
	m.roughness = rough
	return m


func _box(r: Node3D, mat: Material, centre: Vector3, size: Vector3) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	var mi := _add(r, m, mat)
	mi.position = centre
	return mi


func _cyl(r: Node3D, mat: Material, a: Vector3, b: Vector3, radius: float) -> void:
	var m := CylinderMesh.new()
	m.top_radius = radius
	m.bottom_radius = radius
	m.height = a.distance_to(b)
	m.radial_segments = 16
	m.rings = 1
	var y := (b - a).normalized()
	var x := y.cross(Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT).normalized()
	_add(r, m, mat).transform = Transform3D(Basis(x, y, x.cross(y)), (a + b) / 2.0)


func _add(r: Node3D, mesh: Mesh, mat: Material) -> MeshInstance3D:
	mesh.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	r.add_child(mi)
	return mi


func _save(r: Node3D, key: String) -> void:
	r.name = key
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	doc.append_from_scene(r, state)
	print(key, " ", error_string(doc.write_to_filesystem(state, ProjectSettings.globalize_path("res://art/units/%s.glb" % key))))
	r.free()
