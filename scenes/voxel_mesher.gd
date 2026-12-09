## Turns one chunk of a VoxelGrid into a mesh: one quad per visible face,
## coloured by material, with simple per-face shading and a little
## per-voxel colour noise so walls don't look flat. Presentation only.
class_name VoxelMesher
extends RefCounted

const FACES := [
	# normal, 4 corner offsets (counter-clockwise seen from outside), shade
	[Vector3i(0, 1, 0), [Vector3(0, 1, 0), Vector3(1, 1, 0), Vector3(1, 1, 1), Vector3(0, 1, 1)], 1.0],
	[Vector3i(0, -1, 0), [Vector3(0, 0, 1), Vector3(1, 0, 1), Vector3(1, 0, 0), Vector3(0, 0, 0)], 0.55],
	[Vector3i(1, 0, 0), [Vector3(1, 0, 0), Vector3(1, 0, 1), Vector3(1, 1, 1), Vector3(1, 1, 0)], 0.8],
	[Vector3i(-1, 0, 0), [Vector3(0, 0, 1), Vector3(0, 0, 0), Vector3(0, 1, 0), Vector3(0, 1, 1)], 0.72],
	[Vector3i(0, 0, 1), [Vector3(1, 0, 1), Vector3(0, 0, 1), Vector3(0, 1, 1), Vector3(1, 1, 1)], 0.86],
	[Vector3i(0, 0, -1), [Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(1, 1, 0), Vector3(0, 1, 0)], 0.66],
]

var grid: VoxelGrid
var colors: Array[Color] = []
var voxel_m: float
var ground_id := 1


func _init(g: VoxelGrid, materials: Array, voxel_size_m: float) -> void:
	grid = g
	voxel_m = voxel_size_m
	for mt in materials:
		colors.append(Color.html(mt["color"]))


## Returns null for a chunk with no visible faces.
func build_chunk(c: Vector3i) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var cols := PackedColorArray()
	var g := grid
	var n := g.chunk
	var x0 := c.x * n
	var y0 := c.y * n
	var z0 := c.z * n
	var x1 := mini(x0 + n, g.sx)
	var y1 := mini(y0 + n, g.sy)
	var z1 := mini(z0 + n, g.sz)
	var mat := g.mat
	var layer := g.sx * g.sz
	for y in range(y0, y1):
		for z in range(z0, z1):
			var row := z * g.sx + y * layer
			for x in range(x0, x1):
				var id := mat[row + x]
				if id == 0:
					continue
				var base := colors[id]
				# Deterministic per-voxel brightness jitter of +-4%.
				var h := ((x * 73856093) ^ (y * 19349663) ^ (z * 83492791)) & 0xFF
				var jitter := 0.96 + float(h) / 255.0 * 0.08
				if id == ground_id:
					# Deeper ground is darker, so ditches and the stream bed read clearly.
					jitter *= clampf(0.7 + 0.075 * y, 0.7, 1.0) + float(h & 0x0F) / 255.0
				for f in FACES:
					var nrm: Vector3i = f[0]
					var nx := x + nrm.x
					var ny := y + nrm.y
					var nz := z + nrm.z
					if ny < 0:
						continue    # never draw the underside of the world
					if nx >= 0 and nz >= 0 and ny < g.sy and nx < g.sx and nz < g.sz:
						if mat[nx + nz * g.sx + ny * layer] != 0:
							continue
					var col: Color = base * (f[2] * jitter)
					col.a = 1.0
					var corners: Array = f[1]
					var p := Vector3(x, y, z)
					var a: Vector3 = (p + corners[0]) * voxel_m
					var b: Vector3 = (p + corners[1]) * voxel_m
					var cc: Vector3 = (p + corners[2]) * voxel_m
					var d: Vector3 = (p + corners[3]) * voxel_m
					verts.append_array([a, cc, b, a, d, cc])
					var nv := Vector3(nrm)
					normals.append_array([nv, nv, nv, nv, nv, nv])
					cols.append_array([col, col, col, col, col, col])
	if verts.is_empty():
		return null
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = cols
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
