## Digs an old gold mine out of solid rock: 5 to 8 rooms on a loose grid of 4 x 3,
## joined by short passages, half of them shut by plank doors. The squad comes in by the
## tunnel from the south; the goods are in the room furthest from it, and a second shaft
## comes down somewhere else. The same number always digs the same mine.
## Settings: data/mine.json. No scene tree.
##
## The roof holds within collapse.reach_m of a wall or of a standing pit prop, and the
## builder sets props until all of it does; see MineSim for what happens when one goes.
class_name MineMap
extends RefCounted

const SIZE := 64                    # cells each way
const FLOOR := 2                    # voxel height of everybody's feet
const ROOF := 8                     # the lowest voxel of the roof
const TOP := 14                     # above the rock
const COLS := 4
const ROWS := 3
const PITCH := Vector2i(14, 15)
const ORIGIN := Vector2i(4, 3)
const STEPS := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]

var data: GameData
var grid: VoxelGrid
var rng: SimRng
var rooms: Array = []               # {slot, rect: Rect2i of cells, doors: [room numbers], far: rooms from the entrance}
var doors: Array = []               # {cells: [Vector2i], rooms: [a, b], shut: bool}
var props: Array = []               # voxel columns, Vector2i
var _keep: Dictionary = {}          # cells that must stay free to walk
var _by_slot: Dictionary = {}


## Returns {grid, layout}. layout: {rooms: [{rect, role, far, lit}], doors, props, starts: [cells],
## exit: Rect2i, goods: Vector2i, shaft: Vector2i, lamps: [[cell, radius]], guards: [{room, unit, cell}],
## room_of: PackedInt32Array per cell, -1 in rock and passages}.
static func build(d: GameData, seed_value: int) -> Dictionary:
	var m := MineMap.new()
	m.data = d
	for attempt in 20:                   # a stack of crates in a bad place is rare, but it happens
		m.rng = SimRng.new(SimRng.mix(seed_value) ^ SimRng.mix(0x311E + attempt * 977))
		var layout := m._dig()
		if not layout.is_empty():
			return {"grid": m.grid, "layout": layout}
	push_error("no mine for seed %d" % seed_value)
	return {}


func _id(key: String) -> int:
	return int(data.material_by_key[key]["id"])


func _dig() -> Dictionary:
	rooms = []
	doors = []
	props = []
	_keep = {}
	_by_slot = {}
	grid = VoxelGrid.new(SIZE * 2, 16, SIZE * 2, int(data.rule("chunk_size_voxels")), data.materials)
	grid.fill_box(0, 0, 0, SIZE * 2 - 1, FLOOR - 1, SIZE * 2 - 1, _id("mine_floor"))
	grid.fill_box(0, FLOOR, 0, SIZE * 2 - 1, TOP - 1, SIZE * 2 - 1, _id("mine_rock"))
	_choose_rooms()
	for r in rooms:
		_dig_room(r["rect"])
	# The way in, two men wide and a little more, from the south edge.
	var first: Rect2i = rooms[0]["rect"]
	var x := first.get_center().x - 1
	_clear(Rect2i(x, first.end.y - 3, 3, SIZE - first.end.y + 3))
	for z in range(first.get_center().y, SIZE):
		for dx in 3:
			_keep[Vector2i(x + dx, z)] = true
	for d in doors:
		_dig_passage(d)
	_measure()
	var goods: int = range(rooms.size()).reduce(func(a, b): return b if rooms[b]["far"] > rooms[a]["far"] else a)
	var shaft := -1
	for i in range(1, rooms.size()):
		if i != goods and (shaft < 0 or [rooms[i]["doors"].size() == 1, rooms[i]["far"]] > [rooms[shaft]["doors"].size() == 1, rooms[shaft]["far"]]):
			shaft = i
	for i in rooms.size():
		rooms[i]["role"] = "entrance" if i == 0 else ("goods" if i == goods else ("shaft" if i == shaft else "guard"))
		rooms[i]["lit"] = i == goods or rng.range_int(100) < int(data.mine["rooms"]["lit_pct"])
	var goods_cell := _back_of(rooms[goods])
	var shaft_cell := _back_of(rooms[shaft])
	for c in [goods_cell, shaft_cell]:
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				_keep[c + Vector2i(dx, dz)] = true
	_set_props()
	for i in rooms.size():
		_furnish(i, goods_cell)
	_block(goods_cell, "crate", 1)
	var walk := WalkGrid.build(grid, data)
	var layout := {"rooms": rooms, "doors": doors, "props": props, "goods": goods_cell, "shaft": shaft_cell,
		"exit": Rect2i(x, SIZE - 5, 3, 5), "starts": [], "lamps": [], "guards": [], "goods_room": goods, "shaft_room": shaft,
		"main": "n", "camp": [x, SIZE - 10, x + 2, SIZE - 6], "tracks": []}          # the last three for the battle scene
	for k in 6:
		layout["starts"].append(Vector2i(x + k % 2 * 2, SIZE - 10 + k / 2 * 2))
	var room_of := PackedInt32Array()
	room_of.resize(SIZE * SIZE)
	room_of.fill(-1)
	for i in rooms.size():
		var r: Rect2i = rooms[i]["rect"]
		for z in range(r.position.y, r.end.y):
			for cx in range(r.position.x, r.end.x):
				room_of[cx + z * SIZE] = i
		if rooms[i]["lit"]:
			layout["lamps"].append([_lamp_spot(r, walk), 5.5])
	layout["room_of"] = room_of
	# Everywhere must be within reach on foot, and every room roomy enough to fight in.
	var dist: PackedInt32Array = walk.search([layout["starts"][0]], WalkGrid.INF - 1, {})["dist"]
	for i in rooms.size():
		var open := _open_cells(rooms[i]["rect"], walk, dist)
		if open.size() < 40:
			return {}
		if i > 0:
			_post_guards(i, open, layout)
	for c in [shaft_cell] + layout["starts"]:
		if not walk.walkable(c) or dist[walk.idx(c)] >= WalkGrid.INF:
			return {}
	if not STEPS.any(func(s): return walk.walkable(goods_cell + s) and dist[walk.idx(goods_cell + s)] < WalkGrid.INF):
		return {}
	for d in doors:
		if not d["cells"].all(func(c): return dist[walk.idx(c)] < WalkGrid.INF):
			return {}
	return layout


# --- the plan ----------------------------------------------------------------------------

func _choose_rooms() -> void:
	var want := rng.between(int(data.mine["rooms"]["min"]), int(data.mine["rooms"]["max"]))
	_add_room(Vector2i(rng.range_int(COLS), ROWS - 1), -1)
	while rooms.size() < want:
		var from := rng.range_int(rooms.size())
		if rng.range_int(100) < 60:
			from = rooms.size() - 1                 # go deeper rather than wider
		var slot: Vector2i = rooms[from]["slot"] + STEPS[rng.range_int(4)]
		if Rect2i(0, 0, COLS, ROWS).has_point(slot) and not _by_slot.has(slot):
			_add_room(slot, from)
	# One more way round, where two rooms lie side by side.
	for k in 12:
		var a := rng.range_int(rooms.size())
		var b: int = _by_slot.get(rooms[a]["slot"] + STEPS[rng.range_int(4)], -1)
		if b >= 0 and not rooms[a]["doors"].has(b):
			_join(a, b)
			break


func _add_room(slot: Vector2i, from: int) -> void:
	var at := ORIGIN + slot * PITCH
	var left := rng.between(1, 2)
	var top := rng.between(1, 2)
	var rect := Rect2i(at.x + left, at.y + top, PITCH.x - left - rng.between(1, 2), PITCH.y - top - rng.between(1, 2))
	_by_slot[slot] = rooms.size()
	rooms.append({"slot": slot, "rect": rect, "doors": [], "far": 0})
	if from >= 0:
		_join(from, rooms.size() - 1)


func _join(a: int, b: int) -> void:
	rooms[a]["doors"].append(b)
	rooms[b]["doors"].append(a)
	doors.append({"cells": [], "rooms": [a, b], "shut": rng.range_int(100) < int(data.mine["rooms"]["door_pct"])})


## How many rooms each lies from the entrance.
func _measure() -> void:
	for r in rooms:
		r["far"] = 99
	rooms[0]["far"] = 0
	for k in rooms.size():
		for r in rooms:
			for j in r["doors"]:
				r["far"] = mini(r["far"], rooms[j]["far"] + 1)


# --- digging -------------------------------------------------------------------------------

## Rounded at the corners and rough at the edges, as the rock broke.
func _dig_room(r: Rect2i) -> void:
	var mid := Vector2(r.position * 2) + Vector2(r.size)
	var salt := rng.range_int(1 << 16)
	for z in range(r.position.y * 2, r.end.y * 2):
		for x in range(r.position.x * 2, r.end.x * 2):
			var off := (Vector2(x + 0.5, z + 0.5) - mid) / Vector2(r.size)
			var rough := float(SimRng.mix(salt + (x / 2) * 131 + (z / 2) * 7919) % 100) / 100.0 * 0.28
			if pow(absf(off.x), 5.0) + pow(absf(off.y), 5.0) + rough <= 1.02:
				_open(x, z)


func _open(x: int, z: int) -> void:
	for y in range(FLOOR, ROOF):
		grid.set_mat(x, y, z, VoxelGrid.AIR)


func _clear(r: Rect2i) -> void:
	for z in range(r.position.y * 2, r.end.y * 2):
		for x in range(r.position.x * 2, r.end.x * 2):
			_open(x, z)


## Two cells wide, straight from one room well into the other, with a door half way.
func _dig_passage(d: Dictionary) -> void:
	var a: Rect2i = rooms[d["rooms"][0]]["rect"]
	var b: Rect2i = rooms[d["rooms"][1]]["rect"]
	var across: bool = rooms[d["rooms"][0]]["slot"].y == rooms[d["rooms"][1]]["slot"].y     # side by side
	if (across and a.position.x > b.position.x) or (not across and a.position.y > b.position.y):
		var t := a
		a = b
		b = t
	var lo: int = maxi(a.position.y, b.position.y) if across else maxi(a.position.x, b.position.x)
	var hi: int = mini(a.end.y, b.end.y) if across else mini(a.end.x, b.end.x)
	var at := rng.between(lo + 3, hi - 5)
	var from: int = a.end.x if across else a.end.y
	var to: int = b.position.x if across else b.position.y
	var span := Rect2i(from - 3, at, to - from + 6, 2) if across else Rect2i(at, from - 3, 2, to - from + 6)
	_clear(span)
	for z in range(span.position.y, span.end.y):
		for x in range(span.position.x, span.end.x):
			_keep[Vector2i(x, z)] = true
	for r in [a, b]:                                 # and a clear way to the middle of each room
		var c := Vector2i(span.get_center())
		while c != r.get_center():
			c += Vector2i(signi(r.get_center().x - c.x), 0) if c.x != r.get_center().x else Vector2i(0, signi(r.get_center().y - c.y))
			_keep[c] = true
	var mid := (from + to) / 2
	for k in 2:
		d["cells"].append(Vector2i(mid, at + k) if across else Vector2i(at + k, mid))
	if d["shut"]:
		for c in d["cells"]:                         # planks one voxel thick, across the passage
			for k in 2:
				for y in range(FLOOR, ROOF):
					grid.set_mat(c.x * 2 + (0 if across else k), y, c.y * 2 + (k if across else 0), _id("timber"))


## Against the wall furthest from the doors.
func _back_of(r: Dictionary) -> Vector2i:
	var rect: Rect2i = r["rect"]
	var best := rect.get_center()
	var most := -1.0
	for z in range(rect.position.y + 2, rect.end.y - 2):
		for x in range(rect.position.x + 2, rect.end.x - 2):
			var c := Vector2i(x, z)
			var near := 99.0
			for d in doors:
				if d["rooms"].has(rooms.find(r)):
					near = minf(near, Vector2(d["cells"][0] - c).length())
			if near > most and not _keep.has(c):
				most = near
				best = c
	return best


## Spare ways up to the roof: props until no part of it is further than reach_m from one
## or from a wall. A prop stands on the quarter of its cell nearest the worst spot.
func _set_props() -> void:
	var reach := float(data.mine["collapse"]["reach_m"]) * 2.0
	for r in rooms:
		var rect: Rect2i = r["rect"]
		for k in 12:
			var loose := loose_roof(grid, _id("mine_rock"), props, {}, rect, reach)
			if loose.is_empty():
				break
			var mid := Vector2.ZERO
			for c in loose:
				mid += Vector2(c)
			mid /= loose.size()
			var best := Vector2i(-1, -1)
			var least := INF
			for c in loose:
				var d: float = Vector2(c).distance_to(mid) + rng.range_int(30) / 10.0
				if d < least and not _keep.has(Vector2i(c.x / 2, c.y / 2)):
					least = d
					best = c
			if best.x < 0:
				best = loose[0]
			props.append(best)
			for y in range(FLOOR, ROOF):
				grid.set_mat(best.x, y, best.y, _id("pit_prop"))


## The voxel columns in this part of the mine whose roof nothing holds up: further than
## reach (in voxels) from every wall and every prop. fallen: columns where it is down already.
static func loose_roof(g: VoxelGrid, rock: int, standing: Array, fallen: Dictionary, area: Rect2i, reach: float) -> Array:
	var n := floori(reach)
	var a := Rect2i(area.position * 2, area.size * 2).intersection(Rect2i(0, 0, g.sx, g.sz))
	var held := {}
	var box := a.grow(n).intersection(Rect2i(0, 0, g.sx, g.sz))
	# A wall is what has rock most of the way up. Only its edge counts, which is enough.
	var wall := {}
	for z in range(box.position.y, box.end.y):
		for x in range(box.position.x, box.end.x):
			var solid := 0
			for y in range(FLOOR, ROOF):
				solid += 1 if g.mat[g.idx(x, y, z)] == rock else 0
			if solid >= 4:
				wall[Vector2i(x, z)] = true
	var holders: Array = standing.filter(func(p): return box.has_point(p))
	for w in wall:
		if STEPS.any(func(s): return box.has_point(w + s) and not wall.has(w + s)):
			holders.append(w)
	for h in holders:
		for z in range(maxi(h.y - n, a.position.y), mini(h.y + n + 1, a.end.y)):
			for x in range(maxi(h.x - n, a.position.x), mini(h.x + n + 1, a.end.x)):
				if (x - h.x) * (x - h.x) + (z - h.y) * (z - h.y) <= reach * reach:
					held[Vector2i(x, z)] = true
	var out: Array = []
	for z in range(a.position.y, a.end.y):
		for x in range(a.position.x, a.end.x):
			var c := Vector2i(x, z)
			if not held.has(c) and not wall.has(c) and not fallen.has(c):
				out.append(c)
	return out


# --- what stands about ------------------------------------------------------------------------

func _block(c: Vector2i, key: String, high: int) -> void:
	grid.fill_box(c.x * 2, FLOOR, c.y * 2, c.x * 2 + 1, FLOOR + high - 1, c.y * 2 + 1, _id(key))


func _is_open(c: Vector2i) -> bool:
	for dz in 2:
		for dx in 2:
			if grid.get_mat(c.x * 2 + dx, FLOOR, c.y * 2 + dz) != VoxelGrid.AIR:
				return false
	return true


## Crates and spoil heaps to kneel behind, off the ways through the room.
func _furnish(i: int, goods: Vector2i) -> void:
	var r: Rect2i = rooms[i]["rect"]
	for k in rng.between(4, 6) if i > 0 else 2:
		for attempt in 12:
			var c := Vector2i(rng.between(r.position.x + 1, r.end.x - 3), rng.between(r.position.y + 1, r.end.y - 3))
			var next: Vector2i = c + STEPS[rng.range_int(2)]
			if _keep.has(c) or _keep.has(next) or not _is_open(c) or not _is_open(next) or Vector2(c - goods).length() < 2.5:
				continue
			var what := rng.range_int(3)
			_block(c, "loose_rock" if what == 0 else "crate", 2)
			if what != 1:
				_block(next, "loose_rock" if what == 0 else "crate", 1 if what == 0 else 2)
			break


func _lamp_spot(r: Rect2i, walk: WalkGrid) -> Vector2i:
	for attempt in 30:
		var c := r.get_center() + Vector2i(rng.between(-3, 3), rng.between(-3, 3))
		if walk.walkable(c) and not _keep.has(c):
			return c
	return r.get_center()


func _open_cells(r: Rect2i, walk: WalkGrid, dist: PackedInt32Array) -> Array:
	var out: Array = []
	for z in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var c := Vector2i(x, z)
			if walk.walkable(c) and dist[walk.idx(c)] < WalkGrid.INF and walk.floor_y[walk.idx(c)] == FLOOR:
				out.append(c)
	return out


## Who waits in a room, for MineSim to thin out or add to by difficulty: in order of
## importance, the first always there.
func _post_guards(i: int, open: Array, layout: Dictionary) -> void:
	var kinds: Array = ["runner_rifle", "runner_blade", "runner_rifle", "runner_rifle", "runner_blade"]
	if i == layout["goods_room"]:
		kinds = ["runner_boss", "runner_rifle", "runner_rifle", "runner_blade", "runner_rifle", "runner_blade"]
	elif i == layout["shaft_room"]:
		kinds = ["runner_blade", "runner_blade", "runner_rifle", "runner_rifle", "runner_blade"]
	var at_door: Array = []
	for d in layout["doors"]:
		if d["rooms"].has(i):
			at_door.append(d["cells"][0])
	var free := open.filter(func(c): return at_door.all(func(d): return Vector2(d - c).length() >= 5.0) and c != layout["shaft"])
	for kind in kinds:
		if free.is_empty():
			return
		var best: Vector2i = free[rng.range_int(free.size())]
		for k in 8:                                       # riflemen like something beside them
			if STEPS.any(func(s): return grid.get_mat((best.x + s.x) * 2, FLOOR, (best.y + s.y) * 2) == _id("crate")):
				break
			best = free[rng.range_int(free.size())]
		layout["guards"].append({"room": i, "unit": kind, "cell": best})
		free = free.filter(func(c): return Vector2(c - best).length() >= 1.5)
