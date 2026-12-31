## Thorn scrub and grasses as real 3D plants, cut from million-face models down to a few
## cards each (art/plants, made by tools/assets/make_plant.py). Every plant gets its own turn,
## size, lean and shade from its seed, so copies do not show and a map always looks the same.
## Presentation only. Call add() for each plant, then build() once.
class_name Plants
extends Node3D

const BUSHES := ["thornbush_a", "thornbush_a", "thornbush_b", "thornbush_c"]     # full, full, lopsided, low
const PATCH_M := 24.0                         # drawn in patches, so those out of view cost nothing
## Grasses: the model, how high (m; knee height, for none of them is cover) and its colour.
## The pictures are a strong gold; these pull them down to dry straw.
const GRASSES := {
	"prairie": ["prairie_grass_a", 0.40, 0.68, Color(0.9, 0.84, 0.8)],
	"dried": ["dried_grass_a", 0.35, 0.60, Color(0.98, 0.9, 0.88)],
	"tussock": ["tussock_a", 0.30, 0.55, Color(1.2, 1.1, 1.2)],
	"wheat": ["wheat_a", 0.60, 0.80, Color(0.82, 0.80, 0.74)],
	"sedge": ["sedge_a", 0.45, 0.80, Color(1.05, 0.98, 0.75)],
}
const DRY := ["prairie", "dried", "dried", "tussock", "tussock"]
## From straw through olive to sun-bleached grey (the picture itself is a dull brown).
const TINTS: Array[Color] = [Color(1.4, 1.2, 0.95), Color(1.1, 1.05, 0.78), Color(0.92, 0.94, 0.7), Color(1.2, 1.02, 0.85), Color(1.4, 1.32, 1.35)]

static var _meshes: Dictionary = {}

var _patches: Dictionary = {}                 # [shape, patch x, patch z] -> Array of [Transform3D, Color]
var _count := 0


## kind: "thicket" (head height), "lone" (waist to chest height) or "low" (knee height, for
## bushes the rules know nothing about, so they must not look like cover), "dry" (any of the
## dry grasses) or the name of one grass.
func add(at: Vector3, kind: String, plant_seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(plant_seed) ^ hash(at)
	if kind == "dry":
		kind = DRY[rng.randi() % DRY.size()]
	if GRASSES.has(kind):
		_add_grass(at, GRASSES[kind], rng)
		return
	var wide := rng.randf_range(0.65, 1.05)
	var high := wide * rng.randf_range(1.0, 1.35)
	match kind:
		"thicket":
			wide = rng.randf_range(1.05, 1.5)
			high = rng.randf_range(1.75, 2.3)
		"low":
			wide = rng.randf_range(0.28, 0.45)
			high = wide * rng.randf_range(0.9, 1.2)
	var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.1, 0.1))
	b = b * Basis.from_scale(Vector3(wide * rng.randf_range(0.88, 1.12), high, wide * (-1.0 if rng.randf() < 0.5 else 1.0)))
	var tint := TINTS[rng.randi() % TINTS.size()].lerp(TINTS[rng.randi() % TINTS.size()], rng.randf() * 0.5) * rng.randf_range(0.85, 1.12)
	_put(BUSHES[rng.randi() % BUSHES.size()], Transform3D(b, at), tint)


func _add_grass(at: Vector3, grass: Array, rng: RandomNumberGenerator) -> void:
	var high := rng.randf_range(grass[1], grass[2]) / 1.8                 # the models are about 1.8 high
	var wide := high * rng.randf_range(0.9, 1.35)
	var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.12, 0.12))
	var tint: Color = grass[3] * rng.randf_range(0.82, 1.12)
	tint.b *= rng.randf_range(0.9, 1.1)
	_put(grass[0], Transform3D(b * Basis.from_scale(Vector3(wide, high, wide)), at), tint)


func _put(shape: String, xf: Transform3D, tint: Color) -> void:
	var key := [shape, floori(xf.origin.x / PATCH_M), floori(xf.origin.z / PATCH_M)]
	if not _patches.has(key):
		_patches[key] = []
	_patches[key].append([xf, tint])
	_count += 1


func count() -> int:
	return _count


func build() -> void:
	for key in _patches:
		var list: Array = _patches[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = _mesh(key[0])
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, list[i][0])
			mm.set_instance_color(i, list[i][1])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		add_child(mmi)


static func _mesh(shape: String) -> Mesh:
	if not _meshes.has(shape):
		var scene: Node = (load("res://art/plants/%s.glb" % shape) as PackedScene).instantiate()
		var mesh: Mesh = (scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh.duplicate()
		scene.free()
		var mat := ShaderMaterial.new()
		mat.shader = load("res://scenes/plants.gdshader")
		mat.set_shader_parameter("albedo", load("res://art/plants/%s.png" % shape.left(-2)))
		mesh.surface_set_material(0, mat)
		_meshes[shape] = mesh
	return _meshes[shape]
