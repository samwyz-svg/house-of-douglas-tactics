## Where figures can stand and walk: a 1 m grid built from the 0.5 m voxels.
## A cell is 2 x 2 voxel columns. Its floor is the lowest surface with 2 m of
## headroom. Doors (timber) count as open for walking; bullets still hit them.
## Simulation code: integer costs (10 = 1 m), no scene tree.
class_name WalkGrid
extends RefCounted

const NONE := -1
const INF := 1 << 30
const CLEARANCE := 4            # voxels of headroom (2 m)
const MAX_STEP := 2             # voxels a figure can climb between cells (1 m)
const STEP_COST := 5            # extra cost per voxel climbed
const DIRS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]

var g: VoxelGrid
var w: int
var h: int
var col_floor: PackedInt32Array   # per voxel column
var floor_y: PackedInt32Array     # per cell: voxel y of the feet, or NONE
var _walk_mat: PackedByteArray    # 1 if a figure can stand on it
var _pass_mat: PackedByteArray    # 1 if a figure can walk through it
var _mult_mat: PackedByteArray    # movement cost multiplier (scrub is slow)
var col_mult: PackedByteArray     # per voxel column
var cell_mult: PackedByteArray    # per cell
var _far: Dictionary = {}         # what distances_to found, until the ground changes


static func build(grid: VoxelGrid, data: GameData) -> WalkGrid:
	var wg := WalkGrid.new()
	wg.g = grid
	wg.w = grid.sx / 2
	wg.h = grid.sz / 2
	wg._walk_mat.resize(data.materials.size())
	wg._pass_mat.resize(data.materials.size())
	wg._mult_mat.resize(data.materials.size())
	for m in data.materials:
		var id := int(m["id"])
		wg._walk_mat[id] = 1 if bool(m.get("walkable", false)) else 0
		wg._pass_mat[id] = 1 if (id == VoxelGrid.AIR or m["key"] == "timber" or bool(m.get("passable", false))) else 0
		wg._mult_mat[id] = int(m.get("move_cost_mult", 1))
	wg.col_floor.resize(grid.sx * grid.sz)
	wg.col_mult.resize(grid.sx * grid.sz)
	wg.floor_y.resize(wg.w * wg.h)
	wg.cell_mult.resize(wg.w * wg.h)
	for z in grid.sz:
		for x in grid.sx:
			wg._update_column(x, z)
	for cz in wg.h:
		for cx in wg.w:
			wg._update_cell(cx, cz)
	return wg


func idx(c: Vector2i) -> int:
	return c.x + c.y * w


func cell_of(i: int) -> Vector2i:
	return Vector2i(i % w, i / w)


func in_bounds(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < w and c.y < h


func walkable(c: Vector2i) -> bool:
	return in_bounds(c) and floor_y[idx(c)] != NONE


## Feet position in metres (centre of the cell).
func world_pos(c: Vector2i) -> Vector3:
	return Vector3(c.x + 0.5, floor_y[idx(c)] * 0.5, c.y + 0.5)


## Call after voxels are destroyed: recomputes the cells that hold them.
func update_voxels(voxels: Array) -> void:
	_far.clear()
	var cells := {}
	for p in voxels:
		_update_column(p.x, p.z)
		cells[Vector2i(p.x / 2, p.z / 2)] = true
	for c in cells:
		_update_cell(c.x, c.y)


func _update_column(x: int, z: int) -> void:
	var run := 0
	var best := NONE
	# Walk down from the top, counting free voxels above each height.
	for y in range(g.sy - 1, 0, -1):
		var m: int = g.mat[g.idx(x, y, z)]
		if _pass_mat[m] == 1:
			run += 1
		else:
			run = 0
			continue
		if run >= CLEARANCE and _walk_mat[g.mat[g.idx(x, y - 1, z)]] == 1:
			best = y                  # keep going: we want the lowest surface
	col_floor[x + z * g.sx] = best
	var mult := 1
	if best != NONE:
		for y in range(best, mini(best + CLEARANCE, g.sy)):
			mult = maxi(mult, _mult_mat[g.mat[g.idx(x, y, z)]])
	col_mult[x + z * g.sx] = mult


func _update_cell(cx: int, cz: int) -> void:
	var lo := INF
	var hi := -INF
	var mult := 1
	for dz in 2:
		for dx in 2:
			mult = maxi(mult, col_mult[(cx * 2 + dx) + (cz * 2 + dz) * g.sx])
			var f: int = col_floor[(cx * 2 + dx) + (cz * 2 + dz) * g.sx]
			if f == NONE:
				floor_y[cx + cz * w] = NONE
				return
			lo = mini(lo, f)
			hi = maxi(hi, f)
	floor_y[cx + cz * w] = hi if hi - lo <= 1 else NONE
	cell_mult[cx + cz * w] = mult


## Cost of stepping from a to its neighbour b, or -1 if not allowed.
func edge_cost(a: Vector2i, b: Vector2i) -> int:
	if not walkable(b):
		return -1
	var fa: int = floor_y[idx(a)]
	var fb: int = floor_y[idx(b)]
	var step := absi(fa - fb)
	if step > MAX_STEP:
		return -1
	var d := b - a
	if d.x != 0 and d.y != 0:
		# No cutting corners round walls.
		if edge_cost_straight(a, Vector2i(b.x, a.y)) < 0 or edge_cost_straight(a, Vector2i(a.x, b.y)) < 0:
			return -1
		return (14 + STEP_COST * step) * cell_mult[idx(b)]
	return (10 + STEP_COST * step) * cell_mult[idx(b)]


func edge_cost_straight(a: Vector2i, b: Vector2i) -> int:
	if not walkable(b):
		return -1
	return 0 if absi(floor_y[idx(a)] - floor_y[idx(b)]) <= MAX_STEP else -1


## Dijkstra from one or more source cells. blocked: cell index -> true.
## Returns {dist: PackedInt32Array, prev: PackedInt32Array}.
func search(sources: Array, max_cost: int, blocked: Dictionary) -> Dictionary:
	var n := w * h
	var dist := PackedInt32Array()
	dist.resize(n)
	dist.fill(INF)
	var prev := PackedInt32Array()
	prev.resize(n)
	prev.fill(NONE)
	var heap: Array[int] = []
	for s in sources:
		var i := idx(s)
		if dist[i] != 0:
			dist[i] = 0
			_push(heap, i)
	while not heap.is_empty():
		var top := _pop(heap)
		var cost := top >> 16
		var i := top & 0xFFFF
		if cost > dist[i]:
			continue
		var c := cell_of(i)
		for d in DIRS:
			var nb: Vector2i = c + d
			if not in_bounds(nb):
				continue
			var j := idx(nb)
			if blocked.has(j):
				continue
			var e := edge_cost(c, nb)
			if e < 0:
				continue
			var nc := cost + e
			if nc < dist[j] and nc <= max_cost:
				dist[j] = nc
				prev[j] = i
				_push(heap, (nc << 16) | j)
	return {"dist": dist, "prev": prev}


## Walking distance from every cell to the nearest of these, nobody in the way. Remembered,
## as a search of the whole map takes a good part of a second.
func distances_to(cells: Array) -> PackedInt32Array:
	if not _far.has(cells):
		_far[cells.duplicate()] = search(cells, INF - 1, {})["dist"]
	return _far[cells]


## Cells from the search source to goal, source first, or [] if unreachable.
func path_to(result: Dictionary, goal: Vector2i) -> Array:
	var dist: PackedInt32Array = result["dist"]
	var prev: PackedInt32Array = result["prev"]
	var i := idx(goal)
	if dist[i] >= INF:
		return []
	var out: Array = []
	while i != NONE:
		out.push_front(cell_of(i))
		i = prev[i]
	return out


func _push(heap: Array[int], v: int) -> void:
	heap.append(v)
	var k := heap.size() - 1
	while k > 0:
		var p := (k - 1) >> 1
		if heap[p] <= heap[k]:
			break
		var t := heap[p]
		heap[p] = heap[k]
		heap[k] = t
		k = p


func _pop(heap: Array[int]) -> int:
	var top := heap[0]
	var last: int = heap.pop_back()
	if heap.is_empty():
		return top
	heap[0] = last
	var k := 0
	var n := heap.size()
	while true:
		var l := k * 2 + 1
		var r := l + 1
		var m := k
		if l < n and heap[l] < heap[m]:
			m = l
		if r < n and heap[r] < heap[m]:
			m = r
		if m == k:
			break
		var t := heap[m]
		heap[m] = heap[k]
		heap[k] = t
		k = m
	return top
