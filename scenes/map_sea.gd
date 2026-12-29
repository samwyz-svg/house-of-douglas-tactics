## The sea on the campaign map, with the shore mirrored in it: a second camera below the
## water draws the land again, at half size, and only while there is sea on the screen.
class_name MapSea
extends MeshInstance3D

const LEVEL := 0.012               # miles above the ground sheet, which is flat under the sea
const LAYER := 2                   # what the mirror leaves out: the sea itself, names, routes
const SKY := Color("a9bcc4")

var _view: SubViewport
var _eye: Camera3D
var _main: Camera3D
var _cover: Image
var _ground: WorldGround
var _mat: ShaderMaterial
var _on := true
var _count := 0


func build(key: String, cover: Texture2D, ground: WorldGround, main: Camera3D) -> void:
	_ground = ground
	_main = main
	_cover = cover.get_image()
	var sheet := PlaneMesh.new()
	sheet.size = ground.size
	sheet.center_offset = Vector3(ground.size.x / 2, 0, ground.size.y / 2)
	mesh = sheet
	position.y = LEVEL
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	layers = LAYER
	_view = SubViewport.new()
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	_eye = Camera3D.new()
	_eye.cull_mask = 0xFFFFF & ~LAYER
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = SKY
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("cfd3de")
	e.ambient_light_energy = 0.35
	_eye.environment = e
	_view.add_child(_eye)
	var noise := FastNoiseLite.new()
	noise.frequency = 0.02
	var waves := NoiseTexture2D.new()
	waves.noise = noise
	waves.seamless = true
	waves.as_normal_map = true
	waves.bump_strength = 5.0
	waves.generate_mipmaps = true
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://scenes/map_sea.gdshader")
	_mat.set_shader_parameter("picture", load("res://art/map/%s_ground.jpg" % key))
	_mat.set_shader_parameter("cover", cover)
	_mat.set_shader_parameter("waves", waves)
	_mat.set_shader_parameter("sky", SKY)
	_mat.set_shader_parameter("mirror", _view.get_texture())
	_mat.render_priority = -10          # under every mark and name
	material_override = _mat


func set_mirror(on: bool) -> void:
	_on = on
	_count = 0


func _process(_delta: float) -> void:
	if _count % 8 == 0:
		var live := _on and _in_sight()
		_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if live else SubViewport.UPDATE_DISABLED
		_mat.set_shader_parameter("mirrored", 1.0 if _on else 0.0)
		_view.size = get_viewport().get_visible_rect().size / 2
	_count += 1
	var from := _main.global_transform
	var b := from.basis
	var over := func(v: Vector3) -> Vector3: return Vector3(v.x, -v.y, v.z)
	_eye.global_transform = Transform3D(Basis(over.call(b.x), -over.call(b.y), over.call(b.z)), Vector3(from.origin.x, 2 * LEVEL - from.origin.y, from.origin.z))
	_eye.fov = _main.fov
	_eye.near = _main.near
	_eye.far = _main.far


## Is any of the sea on the screen? Looks at a grid of points.
func _in_sight() -> bool:
	var screen := get_viewport().get_visible_rect().size
	for i in 63:
		var at := Vector2(i % 9, i / 9) / Vector2(8, 6) * screen
		var dir := _main.project_ray_normal(at)
		if dir.y > -0.01:
			continue
		var from := _main.project_ray_origin(at)
		var p := from + dir * (from.y / -dir.y)
		var uv := Vector2(p.x, p.z) / _ground.size
		if Rect2(0, 0, 1, 1).has_point(uv) and _cover.get_pixelv(Vector2i(uv * Vector2(_cover.get_size() - Vector2i.ONE))).r > 0.4:
			return true
	return false
