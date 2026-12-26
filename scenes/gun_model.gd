## A gun that stays where it stands: the five-barrelled machine gun on its iron post, or an
## old field gun on its carriage. Built here from simple shapes; it points along +Z.
class_name GunModel
extends Node3D

const IRON := Color("33363a")
const BRASS := Color("9a7434")
const WOOD := Color("5a4632")

var _barrel: Node3D
var _rest := 0.0


static func make(key: String) -> GunModel:
	var g := GunModel.new()
	g._barrel = Node3D.new()
	g.add_child(g._barrel)
	if key == "corner_mg":
		g._machine_gun()
	else:
		g._field_gun()
	g._rest = g._barrel.position.z
	return g


func _machine_gun() -> void:
	_rod(self, Vector3(0, 0, 0), Vector3(0, 0.95, 0), 0.06, IRON)
	for k in 3:
		_rod(self, Vector3(0, 0.45, 0), Vector3(sin(k * TAU / 3.0) * 0.5, 0, cos(k * TAU / 3.0) * 0.5), 0.03, IRON)
	_barrel.position = Vector3(0, 1.05, 0)
	for k in 5:
		_rod(_barrel, Vector3((k - 2) * 0.06, 0, -0.1), Vector3((k - 2) * 0.06, 0, 0.95), 0.022, IRON)
	_box(_barrel, Vector3(0, 0, -0.25), Vector3(0.36, 0.17, 0.42), BRASS)
	_box(_barrel, Vector3(0, 0, 0.55), Vector3(0.36, 0.05, 0.05), BRASS)
	_box(_barrel, Vector3(0, 0.27, -0.12), Vector3(0.3, 0.38, 0.05), IRON)          # the magazine
	_rod(_barrel, Vector3(0.18, 0, -0.3), Vector3(0.34, -0.1, -0.3), 0.02, IRON)       # and the crank


func _field_gun() -> void:
	for side in [-1.0, 1.0]:
		var hub := Vector3(side * 0.6, 0.6, 0)
		var rim := MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = 0.52
		t.outer_radius = 0.6
		t.rings = 28
		t.ring_segments = 6
		t.material = _paint(WOOD)
		rim.mesh = t
		rim.position = hub
		rim.rotation = Vector3(0, 0, PI / 2.0)
		add_child(rim)
		for k in 10:
			var a := k * TAU / 10.0
			_rod(self, hub, hub + Vector3(0, sin(a), cos(a)) * 0.55, 0.025, WOOD)
	_rod(self, Vector3(-0.68, 0.6, 0), Vector3(0.68, 0.6, 0), 0.05, IRON)
	for side in [-0.16, 0.16]:
		_rod(self, Vector3(side, 0.7, 0.2), Vector3(side * 0.6, 0.08, -1.7), 0.06, WOOD)     # the trail
	_barrel.position = Vector3(0, 0.88, 0)
	var tube := _rod(_barrel, Vector3(0, 0, -0.55), Vector3(0, 0.05, 1.15), 0.09, BRASS)
	(tube.mesh as CylinderMesh).bottom_radius = 0.13
	_rod(_barrel, Vector3(0, 0.05, 1.1), Vector3(0, 0.053, 1.2), 0.11, BRASS)
	_rod(_barrel, Vector3(-0.2, 0, 0), Vector3(0.2, 0, 0), 0.05, IRON)


static func _paint(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = 0.0 if c == WOOD else 0.6
	m.roughness = 0.85 if c == WOOD else 0.45
	return m


func _rod(parent: Node3D, a: Vector3, b: Vector3, r: float, c: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = a.distance_to(b)
	cm.radial_segments = 12
	cm.material = _paint(c)
	mi.mesh = cm
	mi.position = (a + b) * 0.5
	mi.quaternion = Quaternion(Vector3.UP, (b - a).normalized())
	parent.add_child(mi)
	return mi


func _box(parent: Node3D, at: Vector3, size: Vector3, c: Color) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = _paint(c)
	mi.mesh = bm
	mi.position = at
	parent.add_child(mi)


func face(dir: Vector3) -> void:
	rotation.y = atan2(dir.x, dir.z)


func kick() -> void:
	_barrel.position.z = _rest - 0.12
	create_tween().tween_property(_barrel, "position:z", _rest, 0.25)


func wreck() -> void:
	rotation.z = 0.5
	_barrel.rotation = Vector3(0.6, 0.3, 0)
	position.y -= 0.15
