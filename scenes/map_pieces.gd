## The small figures and models that stand on the campaign map, all made from what the
## battles already use or built here. Sizes are in map miles, so nothing is to scale.
class_name MapPieces
extends RefCounted

const ADOBE := Color("b59a6c")
const WHITEWASH := Color("cdc3ab")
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


static func place(kind: String, well: String) -> Node3D:
	var piece := Node3D.new()
	match kind:
		"port":
			for b in [[0, 0, 0.8, 0.7, 0.7], [0.75, 0.25, 0.5, 0.45, 0.6], [-0.7, 0.2, 0.55, 0.5, 0.55], [0.2, -0.7, 0.6, 0.4, 0.5], [-0.5, -0.6, 0.4, 0.35, 0.45], [0.8, -0.5, 0.4, 0.6, 0.4], [0.05, 0.75, 0.5, 0.35, 0.5]]:
				_part(piece, _box(b[2], b[3], b[4]), Vector3(b[0], b[3] / 2, b[1]), WHITEWASH)
			_part(piece, _box(0.16, 1.5, 0.16), Vector3(-0.15, 0.75, 0.42), WHITEWASH)
		"town":
			for b in [[0, 0.1, 0.55, 0.38, 0.45], [0.6, 0.2, 0.4, 0.3, 0.4], [-0.55, 0.3, 0.4, 0.28, 0.35], [0.25, -0.5, 0.45, 0.3, 0.4], [-0.4, -0.45, 0.35, 0.25, 0.35]]:
				_part(piece, _box(b[2], b[3], b[4]), Vector3(b[0], b[3] / 2, b[1]), ADOBE)
		"landing":
			_part(piece, _box(0.35, 0.12, 1.6), Vector3(0, 0.12, 0), Color("6b4d31"))
			for i in 3:
				_part(piece, _box(0.3, 0.26, 0.3), Vector3(-0.55 + i * 0.12, 0.13, -0.4 + i * 0.36), Color("8a6a44"))
	if WATER.has(well):
		var at := Vector3.ZERO if kind == "well" else Vector3(1.25, 0, 0.75)
		_part(piece, _ring(0.32, 0.52), at + Vector3(0, 0.12, 0), Color("b7a684"))
		_part(piece, _disc(0.36, 0.05), at + Vector3(0, 0.14, 0), WATER[well], true)
	return piece


static func _part(parent: Node3D, mesh: Mesh, at: Vector3, colour: Color, bright := false) -> void:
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


static func _ring(inner: float, outer: float) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	return t
