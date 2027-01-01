## The battlefield as a 3D grid of voxels (0.5 m each).
## Stores a material id and remaining durability per voxel.
## Simulation code: integers only, no scene tree.
class_name VoxelGrid
extends RefCounted

const AIR := 0

var sx: int
var sy: int
var sz: int
var chunk: int
var mat: PackedByteArray
var hp: PackedInt32Array
var durability_by_mat: PackedInt32Array
var dirty_chunks: Dictionary = {}   # Vector3i chunk coord -> true
var keep_lost := false              # a mine has to know what no longer holds up its roof
var lost: Array[Vector4i] = []      # x, y, z and material of each voxel destroyed since it was last emptied


func _init(size_x: int, size_y: int, size_z: int, chunk_size: int, materials: Array) -> void:
	sx = size_x
	sy = size_y
	sz = size_z
	chunk = chunk_size
	mat = PackedByteArray()
	mat.resize(sx * sy * sz)
	hp = PackedInt32Array()
	hp.resize(sx * sy * sz)
	durability_by_mat = PackedInt32Array()
	durability_by_mat.resize(materials.size())
	for m in materials:
		durability_by_mat[int(m["id"])] = int(m["durability"])


static func from_data(data: GameData) -> VoxelGrid:
	var s: Array = data.rule("map_size_voxels")
	return VoxelGrid.new(int(s[0]), int(s[1]), int(s[2]), int(data.rule("chunk_size_voxels")), data.materials)


func idx(x: int, y: int, z: int) -> int:
	return x + z * sx + y * sx * sz


func in_bounds(x: int, y: int, z: int) -> bool:
	return x >= 0 and y >= 0 and z >= 0 and x < sx and y < sy and z < sz


func get_mat(x: int, y: int, z: int) -> int:
	if not in_bounds(x, y, z):
		return AIR
	return mat[idx(x, y, z)]


func set_mat(x: int, y: int, z: int, id: int) -> void:
	if not in_bounds(x, y, z):
		return
	var i := idx(x, y, z)
	mat[i] = id
	hp[i] = durability_by_mat[id]
	_mark_dirty(x, y, z)


## Fills the box from (x0,y0,z0) to (x1,y1,z1) inclusive.
func fill_box(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int, id: int) -> void:
	for y in range(maxi(y0, 0), mini(y1, sy - 1) + 1):
		for z in range(maxi(z0, 0), mini(z1, sz - 1) + 1):
			for x in range(maxi(x0, 0), mini(x1, sx - 1) + 1):
				var i := idx(x, y, z)
				mat[i] = id
				hp[i] = durability_by_mat[id]
	_mark_box_dirty(x0, y0, z0, x1, y1, z1)


## Highest solid voxel in a column, or -1.
func column_top(x: int, z: int) -> int:
	if x < 0 or z < 0 or x >= sx or z >= sz:
		return -1
	for y in range(sy - 1, -1, -1):
		if mat[idx(x, y, z)] != AIR:
			return y
	return -1


## Removes durability; returns true if the voxel was destroyed.
func damage(x: int, y: int, z: int, amount: int) -> bool:
	if not in_bounds(x, y, z):
		return false
	var i := idx(x, y, z)
	if mat[i] == AIR:
		return false
	hp[i] -= amount
	if hp[i] <= 0:
		if keep_lost:
			lost.append(Vector4i(x, y, z, mat[i]))
		mat[i] = AIR
		hp[i] = 0
		_mark_dirty(x, y, z)
		return true
	return false


func count_material(id: int) -> int:
	return mat.count(id)


## FNV-1a hash of every material byte: equal on every machine for equal maps.
func checksum() -> int:
	var h := 2166136261
	for b in mat:
		h = ((h ^ b) * 16777619) & 0xFFFFFFFF
	return h


func chunk_counts() -> Vector3i:
	return Vector3i(ceili(float(sx) / chunk), ceili(float(sy) / chunk), ceili(float(sz) / chunk))


func take_dirty_chunks() -> Array:
	var out := dirty_chunks.keys()
	dirty_chunks.clear()
	return out


func _mark_dirty(x: int, y: int, z: int) -> void:
	# A changed voxel on a chunk edge also changes the neighbour's visible faces.
	for d in [Vector3i.ZERO, Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
		var p: Vector3i = Vector3i(x, y, z) + d
		if in_bounds(p.x, p.y, p.z):
			dirty_chunks[Vector3i(p.x / chunk, p.y / chunk, p.z / chunk)] = true


func _mark_box_dirty(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int) -> void:
	for cy in range(maxi(y0 - 1, 0) / chunk, mini(y1 + 1, sy - 1) / chunk + 1):
		for cz in range(maxi(z0 - 1, 0) / chunk, mini(z1 + 1, sz - 1) / chunk + 1):
			for cx in range(maxi(x0 - 1, 0) / chunk, mini(x1 + 1, sx - 1) / chunk + 1):
				dirty_chunks[Vector3i(cx, cy, cz)] = true
