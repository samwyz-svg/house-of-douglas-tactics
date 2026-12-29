## The ground of the campaign map in 3D: one unit is a mile, heights drawn taller than
## they are. Also tells how high the ground is anywhere, and lays things flat on it.
class_name WorldGround
extends MeshInstance3D

const TALLER := 3.2                # times the real height
const METRES_PER_MILE := 1609.0

var spacing := 0.25                # miles between height samples
var size := Vector2.ZERO           # miles
var _nx := 0
var _nz := 0
var _h := PackedFloat32Array()     # miles, already made taller


func build(key: String, cell_miles: float) -> void:
	spacing = cell_miles / 2.0
	var img: Image = (load("res://art/map/%s_heights.png" % key) as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGB8)
	_nx = img.get_width()
	_nz = img.get_height()
	size = Vector2(_nx - 1, _nz - 1) * spacing
	var raw := img.get_data()
	_h.resize(_nx * _nz)
	for i in _h.size():                        # metres, high byte in red, low byte in green
		_h[i] = (raw[i * 3] * 256 + raw[i * 3 + 1]) / METRES_PER_MILE * TALLER
	var sheet := PlaneMesh.new()
	sheet.size = size
	sheet.subdivide_width = _nx - 2
	sheet.subdivide_depth = _nz - 2
	sheet.center_offset = Vector3(size.x / 2, 0, size.y / 2)
	mesh = sheet
	var m := ShaderMaterial.new()
	m.shader = load("res://scenes/world_ground.gdshader")
	m.set_shader_parameter("heights", ImageTexture.create_from_image(Image.create_from_data(_nx, _nz, false, Image.FORMAT_RF, _h.to_byte_array())))
	m.set_shader_parameter("picture", load("res://art/map/%s_ground.jpg" % key))
	m.set_shader_parameter("samples", Vector2(_nx, _nz))
	m.set_shader_parameter("spacing", spacing)
	material_override = m
	extra_cull_margin = 10.0


func height(x: float, z: float) -> float:
	var fx := clampf(x / spacing, 0, _nx - 1.001)
	var fz := clampf(z / spacing, 0, _nz - 1.001)
	var i := int(fz) * _nx + int(fx)
	var tx := fx - int(fx)
	return lerpf(lerpf(_h[i], _h[i + 1], tx), lerpf(_h[i + _nx], _h[i + _nx + 1], tx), fz - int(fz))


func on(p: Vector2, above := 0.0) -> Vector3:
	return Vector3(p.x, height(p.x, p.y) + above, p.y)


## Where a line of sight first meets the ground, or null.
func hit(from: Vector3, dir: Vector3) -> Variant:
	if dir.y >= -0.01:
		return null
	var p := from + dir * maxf(0.0, (from.y - 6.0) / -dir.y)     # nothing stands higher than 6
	for i in 400:
		if p.y <= height(p.x, p.z):
			return p if Rect2(Vector2.ZERO, size).has_point(Vector2(p.x, p.z)) else null
		p += dir * 0.1
	return null


## A ribbon along these points, lying on the ground.
func ribbon(points: PackedVector2Array, width: float, colour: Color, above := 0.1) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in points.size() - 1:
		var a := points[i]
		var b := points[i + 1]
		var side := (b - a).orthogonal().normalized() * width / 2
		var bits := maxi(1, ceili(a.distance_to(b) / spacing))
		for k in bits:
			_quad(st, [a.lerp(b, float(k) / bits) - side, a.lerp(b, float(k + 1) / bits) - side, a.lerp(b, float(k + 1) / bits) + side, a.lerp(b, float(k) / bits) + side], above)
	return _flat(st, colour)


## These squares, coloured in.
func patch(cells: Array, cell_miles: float, colour: Color, above := 0.07) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c in cells:
		for k in 4:                               # as fine as the ground itself, so none of it sinks in
			var o := (Vector2(c) + Vector2(k % 2, k / 2) * 0.5) * cell_miles
			var w := cell_miles / 2
			_quad(st, [o, o + Vector2(w, 0), o + Vector2(w, w), o + Vector2(0, w)], above)
	return _flat(st, colour)


func _quad(st: SurfaceTool, corners: Array, above: float) -> void:
	for i in [0, 1, 2, 0, 2, 3]:
		st.add_vertex(on(corners[i], above))


func _flat(st: SurfaceTool, colour: Color) -> MeshInstance3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = colour
	if colour.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	mi.layers = MapSea.LAYER                      # a mark on the map, not a thing that mirrors
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
