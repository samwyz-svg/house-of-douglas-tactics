## Shows a VoxelGrid as chunk meshes and rebuilds chunks that changed.
class_name VoxelWorld
extends Node3D

## Chunks rebuilt per frame after damage, so a big explosion never stalls a frame.
@export var rebuilds_per_frame := 6

var grid: VoxelGrid
var mesher: VoxelMesher
var voxel_m := 0.5
var _chunks: Dictionary = {}     # Vector3i -> MeshInstance3D
var _pending: Array = []
var _material: ShaderMaterial


## The shared world material (the battle scene reuses it for the ground outside the map).
func material() -> ShaderMaterial:
	return _material

const TEX_DIR := "res://art/tofrek/textures/"
const PH_DIR := "res://art/thirdparty/polyhaven/"


func setup(g: VoxelGrid, data: GameData, tracks: Array = []) -> void:
	grid = g
	voxel_m = float(data.rule("voxel_size_mm")) / 1000.0
	mesher = VoxelMesher.new(g, data.materials, voxel_m)
	mesher.tracks = tracks
	# Ground and hedge textures by ChatGPT (art/tofrek/); everything else
	# keeps its flat vertex colour. See voxel_textured.gdshader.
	_material = ShaderMaterial.new()
	_material.shader = load("res://scenes/voxel_textured.gdshader")
	_material.set_shader_parameter("tex_sand", load(TEX_DIR + "tex_sand.png"))
	_material.set_shader_parameter("tex_trampled", load(TEX_DIR + "tex_sand_trampled.png"))
	_material.set_shader_parameter("tex_dry_scrub", load(TEX_DIR + "tex_dry_scrub.png"))
	_material.set_shader_parameter("tex_hedge", load(TEX_DIR + "tex_zariba_hedge.png"))
	# CC0 photo scans from Poly Haven (art/thirdparty/polyhaven/, credits in CREDITS.md).
	for pair in [["ph_sand", "sand_01"], ["ph_gravel", "gravelly_sand"], ["ph_rocky", "dry_ground_rocks"],
			["ph_rock", "rock_boulder_dry"], ["ph_wood", "weathered_planks"], ["ph_hessian", "hessian_230"],
			["ph_rust", "rusty_metal_02"]]:
		_material.set_shader_parameter(pair[0], load(PH_DIR + pair[1] + "_diff.jpg"))
		_material.set_shader_parameter(pair[0] + "_n", load(PH_DIR + pair[1] + "_nor.jpg"))
	_material.set_shader_parameter("ph_tracks", load(PH_DIR + "aerial_sand_diff.jpg"))
	rebuild_all()


func rebuild_all() -> int:
	var t0 := Time.get_ticks_msec()
	var cc := grid.chunk_counts()
	for cy in cc.y:
		for cz in cc.z:
			for cx in cc.x:
				_rebuild(Vector3i(cx, cy, cz))
	grid.dirty_chunks.clear()
	return Time.get_ticks_msec() - t0


func _process(_delta: float) -> void:
	if grid == null:
		return
	for c in grid.take_dirty_chunks():
		if not _pending.has(c):
			_pending.append(c)
	var n := 0
	while not _pending.is_empty() and n < rebuilds_per_frame:
		_rebuild(_pending.pop_front())
		n += 1


func _rebuild(c: Vector3i) -> void:
	var mesh := mesher.build_chunk(c)
	var mi: MeshInstance3D = _chunks.get(c)
	if mesh == null:
		if mi:
			mi.queue_free()
			_chunks.erase(c)
		return
	if mi == null:
		mi = MeshInstance3D.new()
		mi.name = "Chunk_%d_%d_%d" % [c.x, c.y, c.z]
		add_child(mi)
		_chunks[c] = mi
	mesh.surface_set_material(0, _material)
	mi.mesh = mesh


func chunk_count() -> int:
	return _chunks.size()


## Float ray walk for mouse picking (presentation only; bullets use the
## integer walk in sim/). Returns {pos: Vector3i, normal: Vector3i} or {}.
func pick(origin: Vector3, dir: Vector3, max_m := 200.0) -> Dictionary:
	var o := origin / voxel_m
	var d := dir.normalized()
	var p := Vector3i(floori(o.x), floori(o.y), floori(o.z))
	var step := Vector3i(signi(int(signf(d.x))), signi(int(signf(d.y))), signi(int(signf(d.z))))
	var t_max := Vector3.ZERO
	var t_delta := Vector3.ZERO
	for i in 3:
		if d[i] == 0.0:
			t_max[i] = INF
			t_delta[i] = INF
		else:
			var edge := float(p[i] + (1 if d[i] > 0 else 0))
			t_max[i] = (edge - o[i]) / d[i]
			t_delta[i] = absf(1.0 / d[i])
	var normal := Vector3i.ZERO
	var max_t := max_m / voxel_m
	var t := 0.0
	while t <= max_t:
		if grid.in_bounds(p.x, p.y, p.z) and grid.get_mat(p.x, p.y, p.z) != 0:
			return {"pos": p, "normal": normal}
		var axis := 0
		if t_max.y < t_max[axis]:
			axis = 1
		if t_max.z < t_max[axis]:
			axis = 2
		t = t_max[axis]
		t_max[axis] += t_delta[axis]
		p[axis] += step[axis]
		normal = Vector3i.ZERO
		normal[axis] = -step[axis]
	return {}
