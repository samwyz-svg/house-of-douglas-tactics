## The camp the night raid goes into: a thorn enclosure with mat huts, fires and
## an ammunition store, open ground round it, and scrub to the south where the
## House's men start and must get back to. The map number mirrors it, picks which
## of three places is the store, moves the huts and bushes a little and decides
## where each guard is on his round. Integer maths and SimRng only.
class_name NightCamp
extends RefCounted

const GROUND := 4
const SIZE := 96
const HEDGE := [26, 22, 70, 62]          # x0, z0, x1, z1 in cells
const GATES := {"n": [40, 43], "s": [46, 49], "w": [44, 46], "e": [30, 33]}
const HUTS := [[36, 52], [58, 55], [63, 46], [32, 40], [42, 38], [55, 38], [48, 27]]
const STORES := [[35, 29], [61, 27], [62, 38]]
const BOXES := [[28, 53], [64, 52], [54, 25], [37, 41], [55, 45]]      # west or east cell of two
const FIRES := [[48, 46, 5], [52, 59, 4], [37, 45, 3]]           # the last number is how far it lights
const BUSHES := [[36, 73, 4], [59, 71, 4], [18, 68, 4], [78, 58, 5], [79, 38, 4], [21, 34, 3], [48, 78, 3], [66, 79, 4],
	[30, 57, 1], [66, 59, 1], [29, 26, 1], [66, 24, 1], [53, 32, 1], [44, 51, 1], [38, 34, 1], [59, 44, 1], [28, 47, 1]]

var g: VoxelGrid
var m: Dictionary
var rng: SimRng
var flip := false
var salt := 0
var layout: Dictionary


## Returns {grid, layout}. layout has what the dressing needs (see RegionMap.build)
## and, in cells:
##   store   the crates the charge goes against;   exit  Rect2i the men leave by
##   boxes   [cell, cell] of each long chest a body fits in
##   starts  where they begin;   fires  [cell, metres it lights]
##   guards  [{unit, route: [cells]}] walkers, there and round again, or
##           [{unit, route: [one cell], look: [direction, ...]}] men who stand,
##           looking one way each turn (0 to 7, see WalkGrid.DIRS)
##   sleepers  cells the men in the huts come out at
static func build(data: GameData, number: int) -> Dictionary:
	var b := NightCamp.new()
	b.g = VoxelGrid.from_data(data)
	for k in data.material_by_key:
		b.m[k] = int(data.material_by_key[k]["id"])
	b.rng = SimRng.new(SimRng.mix(number) ^ SimRng.mix(0x2A1D))
	b.flip = b.rng.range_int(2) == 1
	b.salt = b.rng.range_int(1 << 20)
	b._build()
	b.g.dirty_chunks.clear()
	return {"grid": b.g, "layout": b.layout}


func _build() -> void:
	g.fill_box(0, 0, 0, g.sx - 1, GROUND - 1, g.sz - 1, m["earth"])
	layout = {"site": "camp", "main": "n", "edges": {"s": 13}, "camp": _rect(HEDGE), "tracks": [], "stacks": [],
		"wagons": [], "trucks": [], "parapets": [], "clusters": []}
	_stream()
	_hedge()
	for h in HUTS:
		_hut(Vector2i(h[0] + rng.between(-1, 1), h[1] + rng.between(-1, 1)))
	var which := rng.range_int(STORES.size())
	for i in STORES.size():
		_stack(STORES[i], i == which)
	layout["boxes"] = BOXES.map(func(b): return _box(_c(b[0], b[1])))
	layout["fires"] = FIRES.map(func(f): return [_c(f[0], f[1]), f[2]])
	_scrub()
	layout["exit"] = Rect2i(0, 84, SIZE, SIZE - 84)
	layout["starts"] = [_c(48, 85), _c(43, 86), _c(53, 86), _c(45, 90), _c(51, 90)]
	layout["sleepers"] = [_c(39, 49), _c(60, 50)]
	for t in [[48, 62, 48, 47, 1.6], [48, 47, 41, 22, 1.4], [48, 62, 52, 84, 1.0], [40, 38, 58, 46, 5.0]]:
		layout["tracks"].append([_x(t[0]) + 0.5, t[1], _x(t[2]) + 0.5, t[3], t[4]])
	_guards(STORES[which])


# --- mirroring ---------------------------------------------------------------------

func _x(x: int) -> int:
	return SIZE - 1 - x if flip else x


func _c(x: int, z: int) -> Vector2i:
	return Vector2i(_x(x), z)


func _rect(r: Array) -> Array:
	return [mini(_x(r[0]), _x(r[2])), r[1], maxi(_x(r[0]), _x(r[2])), r[3]]


## A direction given as x and z steps, mirrored: its number in WalkGrid.DIRS.
func _d(x: int, z: int) -> int:
	return WalkGrid.DIRS.find(Vector2i(-x if flip else x, z))


# --- the ground and what stands on it ------------------------------------------------

## A box on the ground, in cells, tall in voxels.
func _block(c: Vector2i, w: int, d: int, tall: int, mat: int) -> void:
	g.fill_box(c.x * 2, GROUND, c.y * 2, (c.x + w) * 2 - 1, GROUND + tall - 1, (c.y + d) * 2 - 1, mat)


## A dry stream bed, up to 1.5 m deep, from the scrub to the side gap in the hedge.
func _stream() -> void:
	for z in range(76, 172):
		var mid := 38 + absi(((z + 20) % 64) - 32) / 4 - 4
		var end := mini(3, mini(z - 76, 171 - z) / 4)
		for off in range(-6, 7):
			var dig := mini(end, 1 if absi(off) >= 5 else (2 if absi(off) >= 4 else 3))
			var x := g.sx - 1 - (mid + off) if flip else mid + off
			if dig > 0:
				g.fill_box(x, GROUND - dig, z, x, GROUND - 1, z, VoxelGrid.AIR)


func _hedge() -> void:
	for x in range(HEDGE[0], HEDGE[2] + 1):
		for e in ["n", "s"]:
			if x < GATES[e][0] or x > GATES[e][1]:
				_thorn(_c(x, HEDGE[1] if e == "n" else HEDGE[3]))
	for z in range(HEDGE[1], HEDGE[3] + 1):
		for e in ["w", "e"]:
			if z < GATES[e][0] or z > GATES[e][1]:
				_thorn(_c(HEDGE[0] if e == "w" else HEDGE[2], z))


func _thorn(c: Vector2i) -> void:
	_block(c, 1, 1, 2 + (TofrekMap.hash8(c.x, c.y, salt) & 1), m["thorn"])


## A domed mat hut about 5 m across.
func _hut(c: Vector2i) -> void:
	var p := _c(c.x, c.y) * 2 + Vector2i.ONE
	for z in range(-5, 6):
		for x in range(-5, 6):
			var d2 := x * x + z * z
			if d2 <= 27:
				g.fill_box(p.x + x, GROUND, p.y + z, p.x + x, GROUND + (4 if d2 <= 10 else (3 if d2 <= 19 else 2)), p.y + z, m["matting"])


## Stores in the open: ammunition crates behind a low wall, or just grain.
func _stack(at: Array, ammunition: bool) -> void:
	var c := _c(at[0], at[1])
	if not ammunition:
		_block(c, 2, 2, 2, m["sandbag"])
		layout["stacks"].append([c.x * 2, c.y * 2])
		return
	layout["store"] = []
	for dz in 2:
		for dx in 3:
			layout["store"].append(c + Vector2i(dx - 1, dz))
	_block(c - Vector2i(1, 0), 3, 2, 2, m["timber"])
	layout["stacks"].append([c.x * 2 - 2, c.y * 2])
	layout["stacks"].append([c.x * 2 + 1, c.y * 2])
	for dx in range(-4, 5):                       # open toward the south
		_block(c + Vector2i(dx, -3), 1, 1, 2, m["mud_brick"])
	for dz in range(-2, 3):
		_block(c + Vector2i(-4, dz), 1, 1, 2, m["mud_brick"])
		_block(c + Vector2i(4, dz), 1, 1, 2, m["mud_brick"])


func _box(c: Vector2i) -> Array:
	_block(c, 2, 1, 2, m["timber"])
	return [c, c + Vector2i(1, 0)]


func _scrub() -> void:
	var bushes: Array = BUSHES.map(func(b): return [_c(b[0], b[1]) + Vector2i(rng.between(-1, 1), rng.between(-1, 1)), b[2]])
	for z in SIZE:
		for x in SIZE:
			var c := Vector2i(x, z)
			var dense := 3 if z > HEDGE[3] + 2 or z < HEDGE[1] - 2 else 0
			if z >= 83 + TofrekMap.hash8(x / 3, 0, salt) % 3:
				dense = 175
			for b in bushes:
				if (c - b[0]).length_squared() <= b[1] * b[1]:
					dense = 235
			if TofrekMap.hash8(x, z, salt + 1) >= dense or not _bare(c):
				continue
			_block(c, 1, 1, 3 + (TofrekMap.hash8(x, z, salt + 2) & 1), m["scrub"])


func _bare(c: Vector2i) -> bool:
	for k in 4:
		if g.column_top(c.x * 2 + k % 2, c.y * 2 + k / 2) != GROUND - 1:
			return false
	return layout["fires"].all(func(f): return (f[0] - c).length_squared() > 2)


# --- the guards -----------------------------------------------------------------------

func _guards(store: Array) -> void:
	const SPEAR := "mahdist_spear_mob"
	const RIFLE := "mahdist_rifle_mob"
	var out: Array = []
	for r in [
			[SPEAR, [[32, 66], [66, 66]]],                                 # outside, south
			[SPEAR, [[22, 60], [22, 26]]],                                 # outside, by the stream
			[SPEAR, [[74, 24], [74, 60]]],                                 # outside, the far side
			[RIFLE, [[33, 48], [33, 35], [46, 33], [46, 43], [40, 48]]],   # inside, one half
			[RIFLE, [[59, 50], [51, 50], [51, 34], [59, 34], [66, 42]]]]:  # inside, the other
		var route: Array = r[1].map(func(p): return _c(p[0], p[1]))
		if rng.range_int(2) == 1:
			route.reverse()
		out.append({"unit": r[0], "route": route})
	for r in [
			[RIFLE, [47, 60], [[0, 1], [1, 1], [0, 1], [-1, 1]]],          # the gate
			[SPEAR, [41, 24], [[0, -1], [0, -1], [1, 0], [-1, 0]]],        # the back gate
			[SPEAR, [46, 45], [[1, 0], [0, 1], [1, 0], [0, -1]]],          # at the fire
			[SPEAR, [50, 47], [[-1, 0], [-1, 0], [1, 0], [0, 1]]],
			[RIFLE, [store[0] + 2, store[1] + 4], [[0, 1], [0, 1], [-1, 0], [0, 1], [1, 0]]]]:   # the store
		out.append({"unit": r[0], "route": [_c(r[1][0], r[1][1])], "look": r[2].map(func(d): return _d(d[0], d[1]))})
	for gd in out:
		gd["phase"] = rng.range_int(1000)
	layout["guards"] = out
