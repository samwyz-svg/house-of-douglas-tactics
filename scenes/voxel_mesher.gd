## Turns one chunk of a VoxelGrid into a mesh. Presentation only: the rules
## still see 0.5 m voxels; this only decides how they look.
## Three ways to draw a material (the "render" field in materials.json):
##   terrain  ground drawn as one smooth surface over the earth columns
##   smooth   rounded, slightly uneven shapes (adobe walls, sandbags)
##   block    hard-edged pieces (timber, stone, iron, thorn)
##   sprites  not meshed: the battle scene draws billboard sprites instead (scrub)
class_name VoxelMesher
extends RefCounted

const CUT := Color(0.02, 0.018, 0.016)
const BLOCK := 0
const SMOOTH := 1
const TERRAIN := 2
const NONE := 3

const FACES := [
	# normal, 4 corner offsets, shade for hard-edged blocks
	[Vector3i(0, 1, 0), [Vector3i(0, 1, 0), Vector3i(1, 1, 0), Vector3i(1, 1, 1), Vector3i(0, 1, 1)], 1.0],
	[Vector3i(0, -1, 0), [Vector3i(0, 0, 1), Vector3i(1, 0, 1), Vector3i(1, 0, 0), Vector3i(0, 0, 0)], 0.55],
	[Vector3i(1, 0, 0), [Vector3i(1, 0, 0), Vector3i(1, 0, 1), Vector3i(1, 1, 1), Vector3i(1, 1, 0)], 0.8],
	[Vector3i(-1, 0, 0), [Vector3i(0, 0, 1), Vector3i(0, 0, 0), Vector3i(0, 1, 0), Vector3i(0, 1, 1)], 0.72],
	[Vector3i(0, 0, 1), [Vector3i(1, 0, 1), Vector3i(0, 0, 1), Vector3i(0, 1, 1), Vector3i(1, 1, 1)], 0.86],
	[Vector3i(0, 0, -1), [Vector3i(0, 0, 0), Vector3i(1, 0, 0), Vector3i(1, 1, 0), Vector3i(0, 1, 0)], 0.66],
]

var grid: VoxelGrid
var colors: Array[Color] = []
var modes: PackedByteArray = []
var wobble: PackedFloat32Array = []
var tex_slot: PackedFloat32Array = []   # 0 flat colour, 1 ground, 10 hedge, 20+ procedural detail (see voxel_textured.gdshader)
## Worn tracks drawn into the ground as trampled sand: [ax, az, bx, bz, half_width] in metres.
## Presentation only (set by the battle scene before the first build).
var tracks: Array = []
var tex_tint: Array[Color] = []
var scrub_id := -1
var voxel_m: float
var ground_id := 1
## In a mine everything is drawn as if sliced off at this height (in voxels), and what
## was sliced is black. -1: nothing is.
var cut_y := -1
var cut_id := -1                    # the material this goes for
var _noise := FastNoiseLite.new()
var _noise_fine := FastNoiseLite.new()
var _noise_wall := FastNoiseLite.new()


func _init(g: VoxelGrid, materials: Array, voxel_size_m: float) -> void:
	grid = g
	voxel_m = voxel_size_m
	for mt in materials:
		colors.append(Color.html(mt["color"]))
		wobble.append(float(mt.get("render_wobble", 0.0)))
		match mt.get("texture", ""):
			"ground":
				tex_slot.append(1.0)
			"hedge":
				tex_slot.append(10.0)
			"wood":
				tex_slot.append(20.0)
			"burlap":
				tex_slot.append(21.0)
			"iron":
				tex_slot.append(22.0)
			"stone":
				tex_slot.append(23.0)
			_:
				tex_slot.append(0.0)
		tex_tint.append(Color.html(mt.get("texture_tint", "#ffffff")))
		if mt["key"] == "scrub":
			scrub_id = int(mt["id"])
		match mt.get("render", "block"):
			"terrain":
				modes.append(TERRAIN)
				ground_id = int(mt["id"])
			"smooth":
				modes.append(SMOOTH)
			"sprites":
				modes.append(NONE)
			_:
				modes.append(BLOCK)
	_noise.seed = 1898
	_noise.frequency = 0.035
	_noise_fine.seed = 7
	_noise_fine.frequency = 0.6
	_noise_wall.seed = 31
	_noise_wall.frequency = 0.12


## Returns null for a chunk with nothing to draw.
func build_chunk(c: Vector3i) -> ArrayMesh:
	var st := {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "u": PackedVector2Array()}
	if c.y == 0:
		_terrain(c, st)
	_voxels(c, st)
	var verts: PackedVector3Array = st["v"]
	if verts.is_empty():
		return null
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = st["n"]
	arrays[Mesh.ARRAY_COLOR] = st["c"]
	arrays[Mesh.ARRAY_TEX_UV] = st["u"]
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


# --- ground ------------------------------------------------------------------

## Height of the earth column (number of earth voxels from the bottom).
func _ground_h(x: int, z: int) -> float:
	x = clampi(x, 0, grid.sx - 1)
	z = clampi(z, 0, grid.sz - 1)
	var y := 0
	var mat := grid.mat
	while y < grid.sy and mat[grid.idx(x, y, z)] == ground_id:
		y += 1
	return float(y)


func _terrain(c: Vector3i, st: Dictionary) -> void:
	var n := grid.chunk
	var x0 := c.x * n
	var z0 := c.z * n
	var x1 := mini(x0 + n, grid.sx)
	var z1 := mini(z0 + n, grid.sz)
	# Column heights with a 3-voxel margin, then corner heights (average of
	# the 4 touching columns), then one blur pass so steps become slopes.
	var m := 3
	var w := (x1 - x0) + 2 * m
	var d := (z1 - z0) + 2 * m
	var col_h := PackedFloat32Array()
	col_h.resize(w * d)
	for j in d:
		for i in w:
			col_h[i + j * w] = _ground_h(x0 - m + i, z0 - m + j)
	var raw := PackedFloat32Array()
	raw.resize(w * d)
	for j in range(1, d):
		for i in range(1, w):
			raw[i + j * w] = (col_h[i + j * w] + col_h[i - 1 + j * w] + col_h[i + (j - 1) * w] + col_h[i - 1 + (j - 1) * w]) * 0.25
	var hgt := PackedFloat32Array()
	hgt.resize(w * d)
	for j in range(2, d - 1):
		for i in range(2, w - 1):
			var t := raw[i + j * w] * 4.0
			t += raw[i - 1 + j * w] + raw[i + 1 + j * w] + raw[i + (j - 1) * w] + raw[i + (j + 1) * w]
			hgt[i + j * w] = t / 8.0
	var verts: PackedVector3Array = st["v"]
	var norms: PackedVector3Array = st["n"]
	var cols: PackedColorArray = st["c"]
	var base := colors[ground_id]
	# Per-corner position, normal and colour.
	var cw := (x1 - x0) + 1
	var cd := (z1 - z0) + 1
	var cp := []
	var cn := []
	var cc := []
	var cu := []
	var textured := tex_slot[ground_id] > 0.0
	for zz in cd:
		for xx in cw:
			var i := xx + m
			var j := zz + m
			var hy := hgt[i + j * w]
			var hx := hgt[i + 1 + j * w] - hgt[i - 1 + j * w]
			var hz := hgt[i + (j + 1) * w] - hgt[i + (j - 1) * w]
			var nrm := Vector3(-hx, 2.0, -hz).normalized()
			var qx := float(x0 + xx)
			var qz := float(z0 + zz)
			var patch := _noise.get_noise_2d(qx, qz) * 0.07
			var grain := _noise_fine.get_noise_2d(qx, qz) * 0.035
			var depth := clampf(0.72 + 0.07 * hy, 0.72, 1.0)
			var slope := lerpf(0.82, 1.0, nrm.y)
			# Contact shading where walls and objects meet the ground.
			var contact := 0
			var gy := int(round(hy))
			for dz in range(-1, 1):
				for dx in range(-1, 1):
					var vx := x0 + xx + dx
					var vz := z0 + zz + dz
					var id := grid.get_mat(vx, gy, vz)
					if id != 0 and id != ground_id:
						contact += 1
			var shade := depth * slope * (1.0 - 0.09 * contact) + patch + grain
			var col := base * shade
			var uv := Vector2.ZERO
			if textured:
				col = Color.WHITE * (shade * 1.0)
				# Ground under scrub uses the dry-scrub texture; patches of trampled sand.
				var under := 0.0
				if scrub_id >= 0:
					for dz in range(-2, 2):
						for dx in range(-2, 2):
							if grid.get_mat(x0 + xx + dx, gy, z0 + zz + dz) == scrub_id:
								under = 1.0
				if under > 0.0:
					col = Color.WHITE * (shade * 0.82)     # shade under the thicket
				var tramp := clampf(_noise.get_noise_2d(qx * 0.6 + 40.0, qz * 0.6) * 2.0 + 0.2, 0.0, 1.0)
				tramp = maxf(tramp, _track_weight(qx * voxel_m, qz * voxel_m))
				uv = Vector2(1.0 + under, tramp)
			col.a = 1.0
			cp.append(Vector3(qx, hy, qz))
			cn.append(nrm)
			cc.append(col)
			cu.append(uv)
	for zz in cd - 1:
		for xx in cw - 1:
			var a := xx + zz * cw
			var ids := [a, a + 1, a + 1 + cw, a + cw]
			_quad(verts, norms, cols, [cp[ids[0]], cp[ids[1]], cp[ids[2]], cp[ids[3]]],
				[cn[ids[0]], cn[ids[1]], cn[ids[2]], cn[ids[3]]], [cc[ids[0]], cc[ids[1]], cc[ids[2]], cc[ids[3]]],
				st["u"], [cu[ids[0]], cu[ids[1]], cu[ids[2]], cu[ids[3]]])


## 0..1: how worn the ground is by the tracks at a point (metres).
func _track_weight(px: float, pz: float) -> float:
	var best := 0.0
	var p := Vector2(px, pz)
	for t in tracks:
		var a := Vector2(t[0], t[1])
		var b := Vector2(t[2], t[3])
		var ab := b - a
		var k := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
		var d := p.distance_to(a + ab * k)
		var wob := _noise_fine.get_noise_2d(px * 3.0, pz * 3.0) * 0.4
		best = maxf(best, clampf((float(t[4]) + wob - d) / 0.8, 0.0, 1.0))
	return best


# --- walls and objects ---------------------------------------------------------

func _voxels(c: Vector3i, st: Dictionary) -> void:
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
	var lattice := {}          # smoothed corner positions shared within the chunk
	var verts: PackedVector3Array = st["v"]
	var norms: PackedVector3Array = st["n"]
	var cols: PackedColorArray = st["c"]
	for y in range(y0, y1):
		for z in range(z0, z1):
			var row := z * g.sx + y * layer
			for x in range(x0, x1):
				var id := mat[row + x]
				if id == 0 or modes[id] == TERRAIN or modes[id] == NONE:
					continue
				var smooth := modes[id] == SMOOTH
				var h := ((x * 73856093) ^ (y * 19349663) ^ (z * 83492791)) & 0xFF
				var jitter := 0.95 + float(h) / 255.0 * 0.1
				for f in FACES:
					var nrm: Vector3i = f[0]
					var nx := x + nrm.x
					var ny := y + nrm.y
					var nz := z + nrm.z
					if ny < 0:
						continue
					if nx >= 0 and nz >= 0 and ny < g.sy and nx < g.sx and nz < g.sz:
						var nid := mat[nx + nz * g.sx + ny * layer]
						if nid != 0 and modes[nid] != NONE:
							continue
					var corners: Array = f[1]
					var p := []
					var nr := []
					var cl := []
					var sliced: bool = y == cut_y - 1 and nrm.y == 1 and mat[row + x] == cut_id
					if smooth:
						for k in corners:
							var L: Vector3i = Vector3i(x, y, z) + k
							var info: Array = _lattice(L, lattice)
							p.append(info[0])
							nr.append(info[1])
							# Lighter on top, plaster-like streaks down the walls.
							var streak := _noise_wall.get_noise_3d(L.x, L.y * 0.3, L.z) * 0.08
							var col: Color = colors[id] * (0.97 + streak + 0.04 * info[1].y)
							if tex_slot[id] > 0.0:
								col = tex_tint[id] * (0.97 + streak + 0.04 * info[1].y)
							if sliced:
								col = CUT
							col.a = 1.0
							cl.append(col)
					else:
						var col: Color = colors[id] * (f[2] * jitter)
						if tex_slot[id] > 0.0:
							col = tex_tint[id] * (f[2] * jitter)
						col.a = 1.0
						var nv := Vector3(nrm)
						for k in corners:
							p.append(Vector3(Vector3i(x, y, z) + k))
							nr.append(nv)
							cl.append(col)
					var uv := Vector2(0.0 if sliced else tex_slot[id], 0.0)
					_quad(verts, norms, cols, p, nr, cl, st["u"], [uv, uv, uv, uv])


## Surface-nets style corner: the corner moves to the average of the
## solid/air crossings among the 8 voxels around it, which rounds every
## edge and corner of a wall while flat faces stay flat. A small fixed
## wobble per corner gives a hand-built look. Returns [position, normal].
func _lattice(L: Vector3i, cache: Dictionary) -> Array:
	if cache.has(L):
		return cache[L]
	var g := grid
	var solid := []
	var wob := 0.0      # the roughest material at this corner decides the wobble
	for i in 8:
		var v := Vector3i(L.x - 1 + (i & 1), L.y - 1 + ((i >> 1) & 1), L.z - 1 + ((i >> 2) & 1))
		var id := g.get_mat(v.x, v.y, v.z)
		solid.append(id != 0 or v.y < 0)
		wob = maxf(wob, wobble[id])
	var sum := Vector3.ZERO
	var count := 0
	var grad := Vector3.ZERO
	for i in 8:
		var pi := Vector3(i & 1, (i >> 1) & 1, (i >> 2) & 1)
		if not solid[i]:
			grad += pi - Vector3(0.5, 0.5, 0.5)
		for axis in 3:
			var j: int = i | (1 << axis)
			if j == i:
				continue
			if solid[i] != solid[j]:
				var pj := Vector3(j & 1, (j >> 1) & 1, (j >> 2) & 1)
				sum += (pi + pj) * 0.5
				count += 1
	var pos := Vector3(L)
	if count > 0:
		pos = Vector3(L) - Vector3(0.5, 0.5, 0.5) + sum / count
	var hsh := ((L.x * 73856093) ^ (L.y * 19349663) ^ (L.z * 83492791)) & 0xFFFF
	pos += Vector3(float(hsh & 0xF) - 7.5, float((hsh >> 4) & 0xF) - 7.5, float((hsh >> 8) & 0xF) - 7.5) * (wob / 7.5)
	var nrm := grad.normalized() if grad.length_squared() > 0.0 else Vector3.UP
	var out := [pos, nrm]
	cache[L] = out
	return out


func _quad(verts: PackedVector3Array, norms: PackedVector3Array, cols: PackedColorArray, p: Array, nr: Array, cl: Array, uvs: PackedVector2Array, uv: Array) -> void:
	for i in [0, 1, 2, 0, 2, 3]:
		verts.append(p[i] * voxel_m)
		norms.append(nr[i])
		cols.append(cl[i])
		uvs.append(uv[i])
