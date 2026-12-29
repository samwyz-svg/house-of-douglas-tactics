## The 1 m movement grid, derived from the 0.5 m voxels.
## One cell is 2 x 2 voxel columns. A cell is walkable where all four columns
## have a standable floor (a walkable solid voxel with 2 m of air above it)
## within one voxel of each other. Moving between cells allows a step of one
## voxel (0.5 m); walls, sandbag rings and the thorn hedge block movement.
## Costs are in decimetres (orthogonal step 10, diagonal 14, plus 5 per voxel
## climbed or descended), so paths are exact integers on every machine.
## Simulation code: no scene tree, no physics.
class_name WalkGrid
extends RefCounted

const BLOCKED := -1
const HEADROOM := 4            # voxels of air needed above the floor (2 m)
const STEP := 1                # max voxel step between neighbouring cells
const COST_ORTHO := 10
const COST_DIAG := 14
const COST_CLIMB := 5          # per voxel of height change
const UNREACHED := 1 << 30

const DIRS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]

var w: int
var h: int
var floor_y: PackedInt32Array    # standing height in voxels per cell, or BLOCKED
var grid: VoxelGrid
var walkable_mat: PackedByteArray


static func from_voxels(g: VoxelGrid, materials: Array) -> WalkGrid:
	var wg := WalkGrid.new()
	wg.grid = g
	wg.w = g.sx / 2
	wg.h = g.sz / 2
	wg.walkable_mat = PackedByteArray()
	wg.walkable_mat.resize(materials.size())
	for m in materials:
		wg.walkable_mat[int(m["id"])] = 1 if (m["solid"] and m["walkable"]) else 0
	wg.floor_y = PackedInt32Array()
	wg.floor_y.resize(wg.w * wg.h)
	wg.rebuild_all()
	return wg


func idx(c: Vector2i) -> int:
	return c.x + c.y * w


func in_bounds(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < w and c.y < h


func walkable(c: Vector2i) -> bool:
	return in_bounds(c) and floor_y[idx(c)] != BLOCKED


func height(c: Vector2i) -> int:
	return floor_y[idx(c)] if in_bounds(c) else BLOCKED


func rebuild_all() -> void:
	for cz in h:
		for cx in w:
			floor_y[cx + cz * w] = _cell_floor(cx, cz)


## Rebuilds the cells covering a voxel box (after destruction).
func rebuild_voxel_box(x0: int, z0: int, x1: int, z1: int) -> void:
	for cz in range(maxi(z0 / 2, 0), mini(z1 / 2, h - 1) + 1):
		for cx in range(maxi(x0 / 2, 0), mini(x1 / 2, w - 1) + 1):
			floor_y[cx + cz * w] = _cell_floor(cx, cz)


## Lowest standable height in one voxel column, or BLOCKED.
func _column_floor(x: int, z: int) -> int:
	for y in range(1, grid.sy - HEADROOM):
		var below := grid.get_mat(x, y - 1, z)
		if below == VoxelGrid.AIR or walkable_mat[below] == 0:
			continue
		var clear := true
		for k in HEADROOM:
			if grid.get_mat(x, y + k, z) != VoxelGrid.AIR:
				clear = false
				break
		if clear:
			return y
	return BLOCKED


func _cell_floor(cx: int, cz: int) -> int:
	var lo := 1 << 20
	var hi := -1
	for dz in 2:
		for dx in 2:
			var f := _column_floor(cx * 2 + dx, cz * 2 + dz)
			if f == BLOCKED:
				return BLOCKED
			lo = mini(lo, f)
			hi = maxi(hi, f)
	return hi if hi - lo <= STEP else BLOCKED


## Cost of one step from a to its neighbour b, or -1 if the step is not allowed.
func step_cost(a: Vector2i, b: Vector2i) -> int:
	if not walkable(b):
		return -1
	var dh := absi(height(b) - height(a))
	if dh > STEP:
		return -1
	var d := b - a
	if d.x != 0 and d.y != 0:
		# No cutting corners past walls.
		if not walkable(Vector2i(a.x + d.x, a.y)) or not walkable(Vector2i(a.x, a.y + d.y)):
			return -1
		return COST_DIAG + dh * COST_CLIMB
	return COST_ORTHO + dh * COST_CLIMB


## Dijkstra from start, up to budget decimetres. Cells in `blocked` cannot be
## entered. Returns {cell: [cost, previous cell]}. Ties break by cell index, so
## the result is identical on every machine.
func reach(start: Vector2i, budget: int, blocked: Dictionary = {}) -> Dictionary:
	var out := {start: [0, start]}
	var heap := _Heap.new()
	heap.push(0, idx(start), start)
	while not heap.empty():
		var top: Array = heap.pop()
		var cost: int = top[0]
		var c: Vector2i = top[2]
		if cost > out[c][0]:
			continue
		for d in DIRS:
			var n: Vector2i = c + d
			if blocked.has(n):
				continue
			var sc := step_cost(c, n)
			if sc < 0:
				continue
			var nc := cost + sc
			if nc > budget:
				continue
			if not out.has(n) or nc < out[n][0]:
				out[n] = [nc, c]
				heap.push(nc, idx(n), n)
	return out


## Path from start to goal using a reach() result, start excluded.
func path_from(reached: Dictionary, goal: Vector2i) -> Array:
	var out: Array = []
	if not reached.has(goal):
		return out
	var c := goal
	while reached[c][1] != c:
		out.push_front(c)
		c = reached[c][1]
	return out


## Distance field (decimetres) to the nearest goal cell, for a whole group of
## units sharing one destination: one Dijkstra per goal, not one per unit.
func flow_field(goals: Array) -> PackedInt32Array:
	var dist := PackedInt32Array()
	dist.resize(w * h)
	dist.fill(UNREACHED)
	var heap := _Heap.new()
	for g in goals:
		if walkable(g):
			dist[idx(g)] = 0
			heap.push(0, idx(g), g)
	while not heap.empty():
		var top: Array = heap.pop()
		var cost: int = top[0]
		var c: Vector2i = top[2]
		if cost > dist[idx(c)]:
			continue
		for d in DIRS:
			var n: Vector2i = c + d
			if not in_bounds(n):
				continue
			var sc := step_cost(n, c)     # walking from n towards c
			if sc < 0:
				continue
			var nc := cost + sc
			if nc < dist[idx(n)]:
				dist[idx(n)] = nc
				heap.push(nc, idx(n), n)
	return dist


## Nearest walkable cell to c (searching outward), or c itself.
func nearest_walkable(c: Vector2i, avoid: Dictionary = {}) -> Vector2i:
	for r in 12:
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dz)) != r:
					continue
				var n := c + Vector2i(dx, dz)
				if walkable(n) and not avoid.has(n):
					return n
	return c


## Binary min-heap of [cost, tiebreak, cell].
class _Heap:
	var a: Array = []

	func empty() -> bool:
		return a.is_empty()

	func push(cost: int, tie: int, cell: Vector2i) -> void:
		a.append([cost, tie, cell])
		var i := a.size() - 1
		while i > 0:
			var p := (i - 1) / 2
			if _less(a[i], a[p]):
				var t = a[i]
				a[i] = a[p]
				a[p] = t
				i = p
			else:
				break

	func pop() -> Array:
		var top: Array = a[0]
		var last = a.pop_back()
		if not a.is_empty():
			a[0] = last
			var i := 0
			var n := a.size()
			while true:
				var l := i * 2 + 1
				var r := l + 1
				var m := i
				if l < n and _less(a[l], a[m]):
					m = l
				if r < n and _less(a[r], a[m]):
					m = r
				if m == i:
					break
				var t = a[i]
				a[i] = a[m]
				a[m] = t
				i = m
		return top

	static func _less(x: Array, y: Array) -> bool:
		return x[0] < y[0] or (x[0] == y[0] and x[1] < y[1])
