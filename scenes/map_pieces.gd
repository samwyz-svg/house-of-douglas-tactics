## The small figures and models that stand on the campaign map, all made from what the
## battles already use or built here. Sizes are in map miles, so nothing is to scale.
class_name MapPieces
extends RefCounted

const ADOBE := Color("b59a6c")
const WATER := {"good": Color("2f8fb8"), "sweet": Color("2f8fb8"), "doubtful": Color("d99a2b"), "poor": Color("86a3a0"), "dry": Color("8a7458")}
const MAN := 1.0                   # how big a man of 1.75 m stands, over his real size in metres


## Three men and a flag on a round base.
static func company() -> Node3D:
	var piece := Node3D.new()
	_part(piece, _disc(1.35, 0.16), Vector3(0, 0.08, 0), Color("2a211a"))
	_part(piece, _disc(1.2, 0.18), Vector3(0, 0.1, 0), Color("7d2a22"))
	var men: Array = [["house_officer", "", Vector3(0, 0, 0.35)], ["house_rifleman", "house_head_03", Vector3(-0.55, 0, -0.35)], ["house_rifleman", "house_head_06", Vector3(0.55, 0, -0.35)]]
	for m in men:
		var f := UnitFigure.new()
		piece.add_child(f)
		f.setup(m[0], false, m[1])
		f.hold("lee_enfield")
		f.position = m[2] + Vector3(0, 0.19, 0)
		f.scale = Vector3.ONE * MAN
		f.add_to_group("company_men")
	_part(piece, _box(0.05, 3.0, 0.05), Vector3(0, 1.6, -0.75), Color("4a3422"))
	_part(piece, _box(0.95, 0.6, 0.03), Vector3(0.5, 2.75, -0.75), Color("a5322a"))
	return piece


## Three loaded camels nose to tail and the man who leads them.
static func caravan() -> Node3D:
	var piece := Node3D.new()
	for i in 3:
		var camel := _house(piece, "pack_camel", Vector3(0.08 * (i % 2), 0, 0.2 - i * 1.15), 1.05, 0)
		camel.remove_from_group("map_house")
	return piece


## A flag at a place where there is work, in the employer's colour. Signed: with a gold ring.
static func flag(colour: Color, signed: bool) -> Node3D:
	var piece := Node3D.new()
	_part(piece, _disc(0.42, 0.1), Vector3(0, 0.05, 0), Color("ffd24a") if signed else Color("2a211a"), signed)
	_part(piece, _box(0.07, 2.6, 0.07), Vector3(0, 1.3, 0), Color("4a3422"))
	var cloth := PrismMesh.new()
	cloth.size = Vector3(0.75, 1.15, 0.04)
	var c := _part(piece, cloth, Vector3(0.6, 2.2, 0), Color.from_hsv(colour.h, minf(1.0, colour.s * 1.9), colour.v * 0.85), true)
	c.rotation_degrees.z = -90
	return piece


const MODELS := "res://art/map/pieces/%s.glb"
## Buildings of each kind of place: model, across, down, width in miles, turn in degrees.
const HOUSES := {
	"port": [["mosque", 0.1, 0.1, 1.05, 200], ["courtyard_quarter", -0.95, -0.35, 1.25, 10], ["courtyard_quarter", 0.95, -0.55, 1.2, 100], ["courtyard_quarter", -0.6, 0.95, 1.15, 185], ["terraced_house", 0.75, 0.75, 0.42, 160], ["terraced_house", 0.0, -0.85, 0.4, 20]],
	"town": [["terraced_house", -0.1, -0.1, 0.62, 20], ["adobe_house", 0.65, 0.15, 0.42, 75], ["adobe_house", -0.75, 0.25, 0.4, -15], ["terraced_house", 0.3, -0.75, 0.5, 200], ["adobe_house", -0.5, -0.65, 0.38, 120], ["adobe_house", 0.15, 0.65, 0.4, 5]],
}
const ROOF := 0.8                  # how far up the walls of adobe_house its flat roof lies

static var _sizes := {}


## A place on the map. Its buildings are in the group "map_house", so that whoever puts the
## place down can stand each of them on the ground under it.
static func place(kind: String, well: String) -> Node3D:
	var piece := Node3D.new()
	for h in HOUSES.get(kind, []):
		_house(piece, h[0], Vector3(h[1], 0, h[2]), h[3], h[4])
	if kind == "landing":
		_part(piece, _box(0.35, 0.12, 1.6), Vector3(0, 0.12, 0), Color("6b4d31"))
		for i in 3:
			_part(piece, _box(0.3, 0.26, 0.3), Vector3(-0.55 + i * 0.12, 0.13, -0.4 + i * 0.36), Color("8a6a44"))
	if WATER.has(well):
		var at: Vector3 = {"well": Vector3.ZERO, "port": Vector3(0.15, 0, 1.9)}.get(kind, Vector3(1.35, 0, 0.75))
		var pit := _house(piece, "stone_well", at, 0.85, 0)
		var water := _part(pit, _disc(0.33, 0.02), Vector3(0, 0.17, 0), WATER[well], true)
		water.name = "Water"
	return piece


static func boat() -> Node3D:
	var piece := Node3D.new()
	_house(piece, "dhow", Vector3(0, -0.06, 0), 1.3, 0)
	return piece


## One model, so wide, standing on its own feet.
static func _house(parent: Node3D, model: String, at: Vector3, width: float, turn: float) -> Node3D:
	var m: Node3D = load(MODELS % model).instantiate()
	if not _sizes.has(model):
		_sizes[model] = _box_of(m)
	var box: AABB = _sizes[model]
	var k := width / maxf(box.size.x, box.size.z)
	m.scale = Vector3.ONE * k
	m.position = -(box.get_center() - Vector3(0, box.size.y / 2, 0)) * k
	var stand := Node3D.new()
	stand.position = at
	stand.rotation_degrees.y = turn
	stand.add_child(m)
	stand.add_to_group("map_house")
	if model == "adobe_house":
		_part(stand, _box(box.size.x * k * 0.74, 0.02, box.size.z * k * 0.74), Vector3(0, box.size.y * k * ROOF, 0), ADOBE)
	parent.add_child(stand)
	return stand


static func _box_of(m: Node3D) -> AABB:
	var box := AABB()
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		var t := mi.transform
		var up := mi.get_parent()
		while up != m:
			t = (up as Node3D).transform * t
			up = up.get_parent()
		var b := t * mi.get_aabb()
		box = b if box.size == Vector3.ZERO else box.merge(b)
	return box


static func _part(parent: Node3D, mesh: Mesh, at: Vector3, colour: Color, bright := false) -> MeshInstance3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = 0.9
	if bright:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = at
	parent.add_child(mi)
	return mi


static func _box(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b


static func _disc(r: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	return c
