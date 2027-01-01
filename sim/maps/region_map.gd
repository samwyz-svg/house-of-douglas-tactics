## Generates a battle map for a region from a map number (seed). The same
## number gives the same map on every machine: integer maths and SimRng only.
##
## Every map is 96 m square. The House holds a camp rectangle; the enemy comes
## from two or three map edges, each hidden behind a belt of thorn scrub. What
## the camp is (a thorn enclosure, a farmstead, wells, a stony rise or a halted
## convoy), where it lies, which way the attack comes and what stands in the
## open ground all follow from the seed.
##
## Regions: only "sudan" has art so far. A new region is a new entry in
## data/skirmish.json with its own sites, plus builders here for new site kinds.
class_name RegionMap
extends RefCounted

const GROUND := 4
const SIZE := 96                 # metres (= walk cells) along each edge
const HALF := 12                 # the camp reaches this far from its centre
const EDGES := ["n", "e", "s", "w"]
const TRIES := 12
const HOMES := 9

var g: VoxelGrid
var m: Dictionary
var rng: SimRng
var salt := 0
var _data: GameData
var layout: Dictionary
var camp: Rect2i                 # cells
var centre: Vector2i             # cells
var _taken: Array[Rect2i] = []   # cells already built on
var _tofrek: TofrekMap           # lends its wagons and truck
var _village: VillageEdgeMap     # lends its houses, wells and sandbags


## Returns {grid: VoxelGrid, layout: Dictionary}. The layout says where things
## are, in metres (cells) unless noted:
##   site       key of the kind of place
##   edges      attack edge -> depth of its scrub; main = the edge attacked most
##   camp       [x0, z0, x1, z1], homes = start cells for the House's units
##   spawns     attack edge -> cells where a band can step out
##   herd       cell for the horses, or absent
##   tracks, stacks, wagons, trucks, parapets, clusters: for the dressing
##              (stacks, wagons, trucks and parapets in voxels)
##   houses, water, household, huts, shelters, bunkhouse, homestead, dogs: may be absent; for the plants and the dressing
## site: the kind of place wanted; "" = whichever of the region's own the seed gives.
## "fort" and "depot" are only built when asked for; the places of data/kit_places.json with "regions" turn up by themselves too; MissionMap.SITES are maps on which
## the House attacks.
static func build(data: GameData, seed_value: int, region := "sudan", site := "") -> Dictionary:
	var sites: Array = data.skirmish["regions"][region]["sites"]
	for attempt in TRIES:
		var b: RegionMap = MissionMap.new() if MissionMap.SITES.has(site) else RegionMap.new()
		b.g = VoxelGrid.from_data(data)
		for k in data.material_by_key:
			b.m[k] = int(data.material_by_key[k]["id"])
		b.rng = SimRng.new(SimRng.mix(seed_value) ^ SimRng.mix(attempt + 0x5EED))
		b._data = data
		b.salt = b.rng.range_int(1 << 20)
		b._build(sites, site)
		if b._settle(WalkGrid.build(b.g, data)):
			b._dogs()
			b.g.dirty_chunks.clear()
			return {"grid": b.g, "layout": b.layout}
	push_error("no usable map for seed %d" % seed_value)
	return {}


func _build(sites: Array, site: String) -> void:
	_tofrek = TofrekMap.new()
	_tofrek.g = g
	_tofrek.m = m
	_village = VillageEdgeMap.new()
	_village.g = g
	_village.m = m
	layout = {"edges": {}, "tracks": [], "stacks": [], "wagons": [], "trucks": [], "parapets": [], "clusters": []}
	layout["site"] = sites[rng.range_int(sites.size())]["key"]
	if site != "":
		layout["site"] = site
	_pick_edges()
	_place_camp()
	g.fill_box(0, 0, 0, g.sx - 1, GROUND - 1, g.sz - 1, m["earth"])
	if layout["site"] == "rise":
		_mound()
	_dunes()
	if layout["site"] == "wells" or _chance(40):
		_khor()
	match layout["site"]:
		"zariba":
			_zariba()
		"farm":
			_farm()
		"wells":
			_wells()
		"rise":
			_rise()
		"convoy":
			_convoy()
		"fort":
			_fort()
		"depot":
			_depot()
		_:
			if _data.kit_places["places"].has(layout["site"]):
				_kit_place(layout["site"])
	if layout["site"] != "fort" and not layout.has("kit"):
		_parapets()
	_field()
	_scrub()
	_tracks()
	if not layout.has("kit"):
		_household(["market_stall", "loom", "loom"])
	_homestead()


func _chance(pct: int) -> bool:
	return rng.range_int(100) < pct


# --- the shape of the battle ----------------------------------------------------

func _pick_edges() -> void:
	var main := rng.range_int(4)
	var picked := [main]
	if _chance(20):
		picked.append((main + 2) % 4)                        # both sides at once
	else:
		var turn := 1 if _chance(50) else 3
		picked.append((main + turn) % 4)
		if _chance(20):
			picked.append((main + 4 - turn) % 4)
	layout["main"] = EDGES[main]
	for e in picked:
		layout["edges"][EDGES[e]] = rng.between(9, 14)


func _place_camp() -> void:
	centre = Vector2i(_centre_on("w", "e"), _centre_on("n", "s"))
	camp = Rect2i(centre - Vector2i(HALF - 1, HALF - 1), Vector2i(HALF * 2 - 2, HALF * 2 - 2))
	layout["camp"] = [camp.position.x, camp.position.y, camp.end.x - 1, camp.end.y - 1]


## Attacks come over 36 to 42 m of ground; edges nobody comes from lie further off.
func _centre_on(low: String, high: String) -> int:
	var a: bool = layout["edges"].has(low)
	var b: bool = layout["edges"].has(high)
	if a and not b:
		return rng.between(36, 42)
	if b and not a:
		return SIZE - rng.between(36, 42)
	return rng.between(44, 52)


# --- terrain -----------------------------------------------------------------------

## Low rises. They stay clear of the map edge, where the ground beyond joins on.
func _dunes() -> void:
	for i in rng.between(2, 6):
		var r := rng.between(12, 24)
		var x := rng.between(r + 6, g.sx - r - 7)
		var z := rng.between(r + 6, g.sz - r - 7)
		if _near_camp(Rect2i((x - r) / 2, (z - r) / 2, r, r), 1):
			continue
		_dome(x, z, r, rng.between(1, 1 + r / 6))


func _dome(cx: int, cz: int, r: int, h: int) -> void:
	for z in range(cz - r, cz + r + 1):
		for x in range(cx - r, cx + r + 1):
			var d2 := (x - cx) * (x - cx) + (z - cz) * (z - cz)
			var top := (h * (r * r - d2) + r * r - 1) / (r * r) if d2 < r * r else 0
			var have := g.column_top(x, z) + 1 - GROUND
			if top > have:
				g.fill_box(x, GROUND, z, x, GROUND + top - 1, z, m["earth"])


## A dry stream bed up to 1.5 m deep between the camp and one of the attack
## edges. Men crossing it are hidden for a moment. It runs out before the map edge.
func _khor() -> void:
	var edges: Array = layout["edges"].keys()
	var edge: String = edges[rng.range_int(edges.size())]
	var depth: int = layout["edges"][edge]
	var along_x := edge in ["n", "s"]
	var gap := (centre.y if along_x else centre.x) if edge in ["n", "w"] else SIZE - (centre.y if along_x else centre.x)
	var off := rng.between(depth + 4, maxi(depth + 4, gap - HALF - 6))
	var line := off * 2 if edge in ["n", "w"] else g.sx - off * 2
	var phase := rng.range_int(64)
	for a in g.sx:
		var mid := line + absi(((a + phase) % 64) - 32) / 5 - 3
		var end := mini(3, mini(a, g.sx - 1 - a) / 5)
		for c in range(mid - 6, mid + 7):
			var d := absi(c - mid)
			var dig := mini(end, 1 if d >= 5 else (2 if d >= 4 else 3))
			if dig > 0:
				var x := a if along_x else c
				var z := c if along_x else a
				g.fill_box(x, GROUND - dig, z, x, g.sy - 1, z, VoxelGrid.AIR)
	var strip := Rect2i(4, line / 2 - 6, SIZE - 8, 12) if along_x else Rect2i(line / 2 - 6, 4, 12, SIZE - 8)
	_taken.append(strip)
	layout.get_or_add("water", []).append(strip)


# --- what the House holds --------------------------------------------------------------

## A thorn enclosure like Tofrek's: finished hedge on some sides, piles on others.
func _zariba() -> void:
	var piles: String = layout["edges"].keys()[rng.range_int(layout["edges"].size())]
	for e in EDGES:
		var gate := rng.between(4, HALF * 2 - 8) * 2
		for a in range(0, HALF * 4, 2):
			var tall := 2
			if e == piles:
				if a % 8 >= 4:
					continue
				tall = (a / 8) % 2
			elif a >= gate and a < gate + 6:
				continue
			_rim(e, a, 0, tall, m["thorn"])
	_stores(rng.between(2, 4))
	_wagon_in_camp()


## A farmstead: courtyard walls 1 m high toward the enemy, 2 m on the quiet
## sides, and a house in a quiet corner.
func _farm() -> void:
	for e in EDGES:
		var gate := rng.between(4, HALF * 2 - 8) * 2
		var low: bool = layout["edges"].has(e)
		for a in range(0, HALF * 4, 2):
			if a >= gate and a < gate + 6:
				continue
			if low and TofrekMap.hash8(a, EDGES.find(e), salt) < 45:
				continue                                             # fallen in
			_rim(e, a, 0, 1 if low else 3, m["mud_brick"])
	var x := centre.x * 2 + (8 if _quiet("e") else -20)
	var z := centre.y * 2 + (8 if _quiet("s") else -20)
	_house_at(x, z, 12, 11)
	_stores(1)


## Wells ringed by stone, with broken stone walls round them.
func _wells() -> void:
	for d in [Vector2i(-4, 2), Vector2i(5, -3)]:
		var c: Vector2i = (centre + d) * 2
		_village._well(c.x, c.y)
		_taken.append(Rect2i(centre + d - Vector2i(2, 2), Vector2i(4, 4)))
		layout.get_or_add("water", []).append(_taken[-1])
	for e in EDGES:
		var wall := 60 if layout["edges"].has(e) else 35            # percent still standing
		for a in range(0, HALF * 4, 4):
			if rng.range_int(100) < wall:
				_rim(e, a, 2, rng.range_int(2), m["stone"], 4)
	_stores(2)
	_wagon_in_camp()


## A small walled fort round a well. A ditch in front of the wall keeps men from climbing
## in; they can cross only at the gate, and where the ditch has silted up and the wall has
## crumbled. A platform on each corner carries a machine gun.
func _fort() -> void:
	var mud: int = m["mud_brick"]
	var lo := centre * 2 - Vector2i.ONE * HALF * 2
	var hi := centre * 2 + Vector2i.ONE * HALF * 2 - Vector2i.ONE
	g.fill_box(lo.x - 6, GROUND, lo.y - 6, hi.x + 6, g.sy - 1, hi.y + 6, VoxelGrid.AIR)
	g.fill_box(lo.x - 6, 0, lo.y - 6, hi.x + 6, GROUND - 1, hi.y + 6, m["earth"])
	_taken.append(Rect2i(centre - Vector2i.ONE * (HALF + 3), Vector2i.ONE * (HALF * 2 + 6)))
	for z in range(lo.y - 6, hi.y + 7):
		for x in range(lo.x - 6, hi.x + 7):
			var off := maxi(maxi(lo.x - x, x - hi.x), maxi(lo.y - z, z - hi.y))
			if off >= 1:
				g.fill_box(x, GROUND - 2, z, x, GROUND - 1, z, VoxelGrid.AIR)
	var attacked: Array = layout["edges"].keys()
	var quiet: Array = EDGES.filter(func(e): return _quiet(e))
	for e in EDGES:
		for a in range(0, HALF * 4, 2):
			_rim(e, a, 0, 1, mud)
	_gap(quiet[0] if not quiet.is_empty() else attacked[-1], 22, 4, 0)      # the gate
	_gap(layout["main"], 14 + rng.range_int(3) * 8, 6, 1)                   # where the wall is weak
	layout["guns"] = []
	for corner in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
		var x := lo.x if corner.x == 0 else hi.x - 7
		var z := lo.y if corner.y == 0 else hi.y - 7
		g.fill_box(x, GROUND, z, x + 7, g.sy - 1, z + 7, VoxelGrid.AIR)
		g.fill_box(x, GROUND, z, x + 7, GROUND + 3, z + 7, mud)
		g.fill_box(x + (2 if corner.x == 0 else 0), GROUND + 2, z + (2 if corner.y == 0 else 0),
			x + (7 if corner.x == 0 else 5), GROUND + 3, z + (7 if corner.y == 0 else 5), VoxelGrid.AIR)
		layout["guns"].append({"key": "corner_mg", "at": [(x + 2) / 2 + (0 if corner.x == 0 else 1), (z + 2) / 2 + (0 if corner.y == 0 else 1)]})
	_village._well(centre.x * 2, centre.y * 2)
	_taken.append(Rect2i(centre - Vector2i(2, 2), Vector2i(4, 4)))
	layout.get_or_add("water", []).append(_taken[-1])
	for d in [Vector2i(-6, 3), Vector2i(4, -6)]:
		_put((centre.x + d.x) * 2, (centre.y + d.y) * 2, 4, 3, 2, m["timber"])
		layout["stacks"].append([(centre.x + d.x) * 2, (centre.y + d.y) * 2])
	for k in 2:                                                              # sandbags inside the weak stretch and the gate
		layout["clusters"].append([centre.x + 4 - k * 8, centre.y + 4])


## A place put together from the building kits, on level ground in the middle of the camp.
## Builds a place of data/kit_places.json round the centre; the House camps in it if stay.
func _kit_place(key: String, stay := true) -> void:
	var mid := centre * 2
	var all := Rect2i(mid, Vector2i.ZERO)
	for entry in _data.kit_places["places"][key]["pieces"]:
		var r := KitPlaces.box(_data, entry)
		all = all.merge(Rect2i(r.position + mid, r.size))
	all = all.grow(4).intersection(Rect2i(0, 0, g.sx, g.sz))
	g.fill_box(all.position.x, GROUND, all.position.y, all.end.x - 1, g.sy - 1, all.end.y - 1, VoxelGrid.AIR)
	g.fill_box(all.position.x, 0, all.position.y, all.end.x - 1, GROUND - 1, all.end.y - 1, m["earth"])
	_taken.append(Rect2i(all.position / 2, all.size / 2 + Vector2i.ONE))
	var hold: Array = _data.kit_places["places"][key].get("hold", []) if stay else []     # where the House stands, in voxels from the middle
	if not hold.is_empty():
		camp = Rect2i(centre + Vector2i(int(hold[0]), int(hold[1])) / 2, Vector2i(int(hold[2]) - int(hold[0]), int(hold[3]) - int(hold[1])) / 2)
		layout["camp"] = [camp.position.x, camp.position.y, camp.end.x - 1, camp.end.y - 1]
	layout["middle"] = centre
	layout["kit"] = KitPlaces.stamp(g, m, _data, key, mid, GROUND)


## An opening in the fort's wall, long voxels wide, with the ditch filled in front of it.
## tall: what is left of the wall.
func _gap(edge: String, a: int, long: int, tall: int) -> void:
	for k in range(0, long, 2):
		for inside in range(-6, 2, 2):
			var p := _rim_at(edge, a + k, inside)
			g.fill_box(p.x, 0, p.y, p.x + 1, GROUND - 1, p.y + 1, m["earth"])
			g.fill_box(p.x, GROUND, p.y, p.x + 1, g.sy - 1, p.y + 1, VoxelGrid.AIR)
		if tall > 0:
			var w := _rim_at(edge, a + k, 0)
			g.fill_box(w.x, GROUND, w.y, w.x + 1, GROUND + tall - 1, w.y + 1, m["mud_brick"])


## The House's own camp by night: four stacks of stores inside a hedge with gaps, and a
## few fires.
func _depot() -> void:
	for e in EDGES:
		for a in range(0, HALF * 4, 2):
			if a % 16 < 11:
				_rim(e, a, 0, 2, m["thorn"])
	layout["stores"] = []
	layout["fires"] = [[centre, 7.0]]
	for d in [Vector2i(-7, -7), Vector2i(6, -7), Vector2i(-7, 6), Vector2i(6, 6)]:
		var c: Vector2i = centre + d
		_taken.append(Rect2i(c, Vector2i(2, 2)))
		_put(c.x * 2, c.y * 2, 4, 3, 3, m["timber"])
		layout["stacks"].append([c.x * 2, c.y * 2])
		layout["stores"].append([c.x, c.y])
	_wagon_in_camp()
	_bunkhouse()


## The camp's bunkhouse, between two stacks of stores with its door to the fire.
func _bunkhouse() -> void:
	for side in 4:                                                   # north, south, west, east
		var r: Rect2i = [Rect2i(-2, -10, 5, 3), Rect2i(-2, 7, 5, 3), Rect2i(-10, -2, 3, 5), Rect2i(7, -2, 3, 5)][side]
		r.position += centre
		var floor_y := _bare(r)
		if floor_y < 0 or not _claim(r, 1):
			continue
		r = Rect2i(r.position * 2, r.size * 2)
		g.fill_box(r.position.x, floor_y + 1, r.position.y, r.end.x - 1, floor_y + 5, r.end.y - 1, m["cabin"])
		layout["bunkhouse"] = {"kind": "bunkhouse", "at": r, "floor": floor_y, "tall": 5, "turn": [0, 2, 1, 3][side]}
		return


func _mound() -> void:
	var c := centre * 2
	var r := HALF * 2 + 14
	var h := rng.between(3, 4)
	for z in range(c.y - r, c.y + r + 1):
		for x in range(c.x - r, c.x + r + 1):
			var out := maxi(absi(x - c.x), absi(z - c.y)) + mini(absi(x - c.x), absi(z - c.y)) / 2
			var top := clampi((r - out) / 3, 0, h)
			if top > 0:
				g.fill_box(x, GROUND, z, x, GROUND + top - 1, z, m["earth"])


## A stony rise: height instead of walls, and boulders for cover.
func _rise() -> void:
	for i in rng.between(9, 13):
		var c := centre + Vector2i(rng.between(-HALF + 1, HALF - 3), rng.between(-HALF + 1, HALF - 3))
		if _claim(Rect2i(c, Vector2i(2, 2)), 1):
			_put(c.x * 2, c.y * 2, rng.between(2, 4), rng.between(2, 3), 2, m["stone"])
	_stores(1)


## A convoy caught on the road: wagons drawn up round the horses.
func _convoy() -> void:
	for e in EDGES:
		for k in 2:
			if not layout["edges"].has(e) and _chance(40):
				continue
			var a := (5 + k * 24 + rng.range_int(8))
			var p := _rim_at(e, a, 4)
			var truck: bool = layout["trucks"].is_empty() and _chance(6)
			var facing := 1 if e in ["n", "s"] else 0
			var size := Vector2i(12, 4) if truck else Vector2i(8, 4)
			if facing == 0:
				size = Vector2i(size.y, size.x)
			if truck:
				_tofrek._truck(p.x, p.y, facing)
				layout["trucks"].append([p.x, p.y, facing])
			else:
				_tofrek._wagon(p.x, p.y, facing)
				layout["wagons"].append([p.x, p.y, facing])
			_taken.append(Rect2i(p / 2 - Vector2i.ONE, size / 2 + Vector2i(2, 2)))
	for e in layout["edges"]:                                        # cut thorn between the wagons
		for a in range(0, HALF * 4, 2):
			if TofrekMap.hash8(a / 6, EDGES.find(e), salt + 9) < 150:
				_rim(e, a, 0, 1 + rng.range_int(2), m["thorn"])
	_stores(rng.between(2, 3))
	layout["herd"] = [centre.x, centre.y]


## Voxel corner of the 1 m block that lies a voxels along a side of the camp
## and in voxels inside it.
func _rim_at(edge: String, a: int, inside: int) -> Vector2i:
	var lo := centre * 2 - Vector2i.ONE * HALF * 2
	var hi := centre * 2 + Vector2i.ONE * (HALF * 2 - 2)
	match edge:
		"n":
			return Vector2i(lo.x + a, lo.y + inside)
		"s":
			return Vector2i(lo.x + a, hi.y - inside)
		"w":
			return Vector2i(lo.x + inside, lo.y + a)
	return Vector2i(hi.x - inside, lo.y + a)


## A piece of wall on the camp's side: top voxel tall, long voxels long.
func _rim(edge: String, a: int, inside: int, tall: int, mat: int, long := 2) -> void:
	var p := _rim_at(edge, a, inside)
	if edge in ["n", "s"]:
		_put(p.x, p.y, long, 2, tall + 1, mat)
	else:
		_put(p.x, p.y, 2, long, tall + 1, mat)


## A box standing on whatever ground is there.
func _put(x: int, z: int, w: int, d: int, tall: int, mat: int) -> void:
	for zz in range(z, z + d):
		for xx in range(x, x + w):
			var top := g.column_top(xx, zz)
			if top >= 0 and g.get_mat(xx, top, zz) == m["earth"]:
				g.fill_box(xx, top + 1, zz, xx, top + tall, zz, mat)


func _quiet(edge: String) -> bool:
	return not layout["edges"].has(edge)


## Crates and sacks, near the middle of the camp.
func _stores(n: int) -> void:
	for i in n * 4:
		if n == 0:
			return
		var c := centre + Vector2i(rng.between(-7, 5), rng.between(-7, 6))
		if not _claim(Rect2i(c, Vector2i(3, 2)), 1):
			continue
		var crates := _chance(55)
		_put(c.x * 2, c.y * 2, 4, 3, rng.between(2, 3), m["timber" if crates else "sandbag"])
		layout["stacks"].append([c.x * 2, c.y * 2])
		n -= 1


func _wagon_in_camp() -> void:
	for i in 8:
		var facing := rng.range_int(2)
		var c := centre + Vector2i(rng.between(-8, 4), rng.between(-8, 4))
		if _claim(Rect2i(c, Vector2i(4, 2) if facing == 1 else Vector2i(2, 4)), 1):
			_tofrek._wagon(c.x * 2, c.y * 2, facing)
			layout["wagons"].append([c.x * 2, c.y * 2, facing])
			return


## Lines of sandbags facing each side the attack comes from.
func _parapets() -> void:
	for e in layout["edges"]:
		for k in 2:
			var long := rng.between(4, 7) * 2
			var a := (6 if k == 0 else HALF * 2 + 2) + rng.range_int(6)
			var p := _rim_at(e, a, 6)
			var q := p + (Vector2i(long - 1, 0) if e in ["n", "s"] else Vector2i(0, long - 1))
			for z in range(p.y, q.y + 1):
				for x in range(p.x, q.x + 1):
					_put(x, z, 1, 1, 2, m["sandbag"])
			layout["parapets"].append([p.x, p.y, q.x, q.y])
	for k in 3:
		layout["clusters"].append([centre.x + rng.between(-8, 8), centre.y + rng.between(-8, 8)])


# --- the open ground -----------------------------------------------------------------

func _field() -> void:
	var houses := rng.between(2, 4) if layout["site"] == "farm" else (rng.range_int(2) if layout["site"] == "wells" else 0)
	for i in houses:
		var w := rng.between(5, 7)
		var d := rng.between(5, 6)
		var c := _free_spot(Vector2i(w, d), 5)
		if c.x >= 0:
			_house_at(c.x * 2, c.y * 2, w * 2, d * 2)
	for i in rng.between(0, 2):                                      # old walls
		var across := _chance(50)
		var long := rng.between(5, 10)
		var c := _free_spot(Vector2i(long, 1) if across else Vector2i(1, long), 5)
		if c.x < 0:
			continue
		for k in long:
			if _chance(80):
				var at := c + (Vector2i(k, 0) if across else Vector2i(0, k))
				_put(at.x * 2, at.y * 2, 2, 2, rng.between(1, 3), m["stone"])
	for i in rng.between(4, 9):                                      # boulders
		var c := _free_spot(Vector2i(2, 2), 4)
		if c.x >= 0:
			_put(c.x * 2, c.y * 2, rng.between(2, 4), rng.between(2, 3), rng.between(1, 3), m["stone"])


func _house_at(x: int, z: int, w: int, d: int) -> void:
	_taken.append(Rect2i(x / 2 - 1, z / 2 - 1, w / 2 + 3, d / 2 + 3))
	layout.get_or_add("houses", []).append(Rect2i(x / 2, z / 2, (w + 1) / 2, (d + 1) / 2))
	# Level the ground under it, so the walls have no gap below them.
	for zz in range(z - 2, z + d + 2):
		for xx in range(x - 2, x + w + 2):
			g.fill_box(xx, GROUND, zz, xx, g.sy - 1, zz, VoxelGrid.AIR)
			g.fill_box(xx, 0, zz, xx, GROUND - 1, zz, m["earth"])
	_village._house(x, z, w, d, rng.between(5, 6), ["south", "north", "west", "east"][rng.range_int(4)])


## One of these by each house while they last, a metre or more from its walls. They are waist
## high cover, and drawn as models (TofrekDressing). Uses no random numbers, so the rest of
## the map stays as it was.
func _household(kinds: Array) -> void:
	layout["household"] = []
	for h: Rect2i in layout.get("houses", []):
		if kinds.is_empty():
			return
		var kind: String = kinds[0]
		for k in 8:
			var side := (h.position.x + h.position.y + k) % 4
			var along_x := side < 2                                     # north or south of the house
			var size := Vector2i(2, 2) if kind == "loom" else (Vector2i(2, 1) if along_x else Vector2i(1, 2))
			var slide := 0 if k < 4 else (h.size.x if along_x else h.size.y) - 2
			var at: Vector2i = [Vector2i(slide, -1 - size.y), Vector2i(slide, h.size.y + 1),
				Vector2i(-1 - size.x, slide), Vector2i(h.size.x + 1, slide)][side]
			var r := Rect2i(h.position + at, size)
			var floor_y := _bare(r.grow(1))
			if floor_y < 0:
				continue
			r = Rect2i(r.position * 2, r.size * 2)
			g.fill_box(r.position.x, floor_y + 1, r.position.y, r.end.x - 1, floor_y + 2, r.end.y - 1, m["household"])
			if kind == "market_stall" or k % 2 == 0:
				_shelter(h)
			layout["household"].append({"kind": kind, "at": r, "floor": floor_y, "tall": 2, "turn": [2, 0, 3, 1][side]})
			kinds = kinds.slice(1)
			break


## Southwestern adobe houses of men who have been here for years: how tall the walls are over
## each voxel column, in voxels (hex; "." = open), north at the top and the door to the south.
## Made from the models by tools/assets/adobe_mask.py.
const HOMESTEAD := {
	"hacienda": [
		"..............................",
		".4444444444444444444444444444.",
		".3..cccccccbbbbbbbbccc9999995.",
		".3..ccccccccccbbbbbccd9888995.",
		".3..cbbbbbbbbbbbbbbbbc7777795.",
		".3..cbbbbbbbbbbbbbbbbc7777795.",
		".3..cbbbbbbbffbbbbbbbc7777795.",
		".3..cbbbbbbbbbbbbbbbbc7777795.",
		".3..cbbbbbbbbbbbbbbbbc7777795.",
		".3..ddcccccccccccccccd7777795.",
		".3..ddcbbbccccc..ccccd9777795.",
		".3...3...9............9777795.",
		".3...3................8777795.",
		".3.....................777795.",
		".3...................77999997.",
		".3..........................5.",
		".333333................3....3.",
		"....2....................22...",
		"..............................",
		"..............................",
	],
	"adobe_stable": [
		"..................",
		".677777777........",
		"47666666676.......",
		"5666666666........",
		"6666666666........",
		"6666666666........",
		"6666666666........",
		"6666666666........",
		"6666666666........",
		"67666666676.......",
		".666666666........",
		"..................",
	],
}


## The hacienda and the house with the stable on every other farm, and the second in the
## House's own camp at the depot. Comes last and uses no random numbers, so the rest of the
## map stays as it was; where there is no room there is no house.
func _homestead() -> void:
	layout["homestead"] = layout.get("kit", [])
	var kinds := []
	if layout["site"] == "farm" and salt % 2 == 0:
		kinds = ["hacienda", "adobe_stable"]
	elif layout["site"] == "depot":
		kinds = ["adobe_stable"]
	for kind in kinds:
		_homestead_at(kind)


## The free spot in the open nearest the camp.
func _homestead_at(kind: String) -> void:
	var rows: Array = HOMESTEAD[kind]
	var best := Rect2i()
	var best_turn := 0
	var best_d := 1 << 30
	var bad := _homestead_blocked()
	var n := SIZE + 1
	for turn in 4:                                                   # quarter turns to the left
		var size := Vector2i(rows[0].length(), rows.size()) / 2
		if turn % 2 == 1:
			size = Vector2i(size.y, size.x)
		for z in range(5, SIZE - 5 - size.y):
			for x in range(5, SIZE - 5 - size.x):
				var r := Rect2i(x, z, size.x, size.y)
				var d := (r.get_center() - centre).length_squared() * 4 + (turn + salt) % 4
				if d < best_d and bad[r.end.y * n + r.end.x] - bad[z * n + r.end.x] - bad[r.end.y * n + x] + bad[z * n + x] == 0:
					best = r
					best_turn = turn
					best_d = d
	if best.size.x == 0:
		return
	_taken.append(best)
	for z in range(best.position.y * 2, best.end.y * 2):             # level ground, no scrub
		for x in range(best.position.x * 2, best.end.x * 2):
			g.fill_box(x, GROUND, z, x, g.sy - 1, z, VoxelGrid.AIR)
	var w: int = rows[0].length()
	var d: int = rows.size()
	for j in d:
		for i in w:
			var tall: int = 0 if rows[j][i] == "." else rows[j][i].hex_to_int()
			if tall > 0:
				var p: Vector2i = best.position * 2 + [Vector2i(i, j), Vector2i(j, w - 1 - i), Vector2i(w - 1 - i, d - 1 - j), Vector2i(d - 1 - j, i)][best_turn]
				g.fill_box(p.x, GROUND, p.y, p.x, GROUND + tall - 1, p.y, m["adobe_house"])
	layout["homestead"].append({"kind": kind, "at": Rect2i(best.position * 2, best.size * 2), "floor": GROUND - 1, "turn": best_turn})


## How many cells no homestead may stand on lie before each cell, across and down (a summed
## table, SIZE + 1 a side): anything built, tracks, men, the scrub belts, the camp and a few
## metres round it. Lone scrub and low dunes do not count; they are cleared away.
func _homestead_blocked() -> PackedInt32Array:
	var n := SIZE + 1
	var bad := PackedInt32Array()
	bad.resize(n * n)
	var shut: Array = _taken.map(func(r): return r.grow(2))
	shut.append(Rect2i(centre - Vector2i.ONE * HALF, Vector2i.ONE * HALF * 2).grow(4))
	for cells in layout.get("posts", {}).values() + [layout.get("people", []), layout.get("homes", [])]:
		for c in cells:
			shut.append(Rect2i(c, Vector2i.ONE).grow(1))
	for r: Rect2i in shut:
		var on := r.intersection(Rect2i(0, 0, SIZE, SIZE))
		for z in range(on.position.y, on.end.y):
			for x in range(on.position.x, on.end.x):
				bad[(z + 1) * n + x + 1] = 1
	for z in SIZE:
		for x in SIZE:
			var i := (z + 1) * n + x + 1
			if bad[i] == 0 and (_scrub_depth(Vector2i(x, z)) > -3 or _on_track(Vector2(x + 0.5, z + 0.5)) or not _low_earth(x * 2, z * 2)):
				bad[i] = 1
	for z in range(1, n):
		for x in range(1, n):
			bad[z * n + x] += bad[z * n + x - 1] + bad[(z - 1) * n + x] - bad[(z - 1) * n + x - 1]
	return bad


func _on_track(p: Vector2) -> bool:
	for t in layout["tracks"]:
		if Geometry2D.get_closest_point_to_segment(p, Vector2(t[0], t[1]), Vector2(t[2], t[3])).distance_to(p) < t[4] + 1.0:
			return true
	return false


## Is this cell earth at most a voxel over the flat, whatever grows on it?
func _low_earth(x: int, z: int) -> bool:
	for zz in range(z, z + 2):
		for xx in range(x, x + 2):
			var top := g.column_top(xx, zz)
			while top >= 0 and g.get_mat(xx, top, zz) in [m["thorn"], m["scrub"]]:
				top -= 1
			if top < GROUND - 1 or top > GROUND or g.get_mat(xx, top, zz) != m["earth"]:
				return false
	return true


## A mat roof on four poles in front of a house. Nothing to the rules: a man walks under it
## and a bullet goes through.
func _shelter(h: Rect2i) -> void:
	for at in [Vector2i(0, h.size.y + 1), Vector2i(0, -3), Vector2i(h.size.x + 1, 1), Vector2i(-4, 1),
			Vector2i(h.size.x - 3, h.size.y + 1), Vector2i(h.size.x - 3, -3)]:
		var r := Rect2i(h.position + at, Vector2i(3, 2))
		var floor_y := _bare(r)
		if floor_y >= 0:
			layout.get_or_add("shelters", []).append({"at": r, "floor": floor_y})
			return


## Where dogs are kept: one by the first house, and in a camp the House holds one of its own,
## or four by the bunkhouse. Nothing to the rules, and chosen without random numbers.
func _dogs() -> void:
	layout["dogs"] = []
	for h: Rect2i in layout.get("houses", []).slice(0, 1):
		_dog("village_dog", h.get_center(), 9)
	if layout.has("bunkhouse"):
		var at: Rect2i = layout["bunkhouse"]["at"]
		var r := Rect2i(at.position / 2, at.size / 2)
		var out: Vector2i = [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)][[0, 2, 1, 3].find(layout["bunkhouse"]["turn"])]
		var along := Vector2i(out.y, out.x).abs()
		_dog("labrador", r.get_center() + out * 3 + along * 2, 5)
		_dog("pup", r.get_center() + out * 4 - along, 5)
		_dog("collie", r.get_center() + out * 6, 6)
		_dog("maremma", r.get_center() + out * 5 + along * 3, 6)
	elif camp.size.x > 0 and not MissionMap.SITES.has(layout["site"]):
		_dog(["maremma", "collie", "bernese", "labrador", "pup"][salt % 5], centre, 7)


## The nearest cell to this one that is free and level, off the men's posts and 2 m from
## the next dog. None within `reach` m: no dog.
func _dog(kind: String, near: Vector2i, reach: int) -> void:
	var best := Vector2i(-1, -1)
	var best_d := reach * reach + 1
	for z in range(near.y - reach, near.y + reach + 1):
		for x in range(near.x - reach, near.x + reach + 1):
			var c := Vector2i(x, z)
			if (c - near).length_squared() < best_d and _dog_floor(c) >= 0:
				best = c
				best_d = (c - near).length_squared()
	if best.x >= 0:
		layout["dogs"].append({"kind": kind, "at": best, "floor": _dog_floor(best)})


## The top voxel of a cell with level ground a voxel out all round, or -1.
func _dog_floor(c: Vector2i) -> int:
	if not Rect2i(2, 2, SIZE - 4, SIZE - 4).has_point(c):
		return -1
	for held in [layout["homes"], layout.get("people", [])] + layout.get("posts", {}).values():
		if held.has(c):
			return -1
	for d in layout["dogs"]:
		if (d["at"] - c).length_squared() < 5:
			return -1
	var top := g.column_top(c.x * 2, c.y * 2)
	for z in range(c.y * 2 - 1, c.y * 2 + 3):
		for x in range(c.x * 2 - 1, c.x * 2 + 3):
			if g.column_top(x, z) != top or g.get_mat(x, top, z) != m["earth"]:
				return -1
	return top


## The top voxel of a patch of level, bare earth (in metres) that nobody stands on and no
## track crosses, or -1.
func _bare(r: Rect2i) -> int:
	if not Rect2i(2, 2, SIZE - 4, SIZE - 4).encloses(r):
		return -1
	for t in layout["tracks"]:
		var mid := Vector2(r.position) + Vector2(r.size) * 0.5
		if Geometry2D.get_closest_point_to_segment(mid, Vector2(t[0], t[1]), Vector2(t[2], t[3])).distance_to(mid) < t[4] + 2.0:
			return -1
	for cells in layout.get("posts", {}).values() + [layout.get("people", [])]:
		for c in cells:
			if r.has_point(c):
				return -1
	var top := g.column_top(r.position.x * 2, r.position.y * 2)
	for z in range(r.position.y * 2, r.end.y * 2):
		for x in range(r.position.x * 2, r.end.x * 2):
			if g.column_top(x, z) != top or g.get_mat(x, top, z) != m["earth"]:
				return -1
	return top


## A free place in the open for something this big, or (-1, -1).
func _free_spot(size: Vector2i, off_camp: int) -> Vector2i:
	for i in 12:
		var c := Vector2i(rng.between(5, SIZE - 6 - size.x), rng.between(5, SIZE - 6 - size.y))
		var r := Rect2i(c, size)
		if _near_camp(r, off_camp) or _scrub_depth(c) > -3 or _scrub_depth(c + size) > -3:
			continue
		if _claim(r, 1):
			return c
	return Vector2i(-1, -1)


func _claim(r: Rect2i, margin: int) -> bool:
	for t in _taken:
		if t.grow(margin).intersects(r):
			return false
	_taken.append(r)
	return true


func _near_camp(r: Rect2i, margin: int) -> bool:
	return Rect2i(centre - Vector2i.ONE * HALF, Vector2i.ONE * HALF * 2).grow(margin).intersects(r)


## Metres into the scrub belt behind an attack edge; negative = in the open.
func _scrub_depth(c: Vector2i) -> int:
	return edge_depth(layout["edges"], c.x, c.y)


static func edge_depth(edges: Dictionary, x: int, z: int) -> int:
	var best := -SIZE
	for e in edges:
		var from_edge: int = {"n": z, "s": SIZE - 1 - z, "w": x, "e": SIZE - 1 - x}[e]
		best = maxi(best, int(edges[e]) - from_edge)
	return best


## The belts the enemy comes out of, thickets in the open that hide his
## approach, and lone bushes.
func _scrub() -> void:
	var thickets: Array = []
	for i in rng.between(2, 7):
		var r := rng.between(2, 5)
		var c := _free_spot(Vector2i(r * 2, r * 2), 7)
		if c.x >= 0:
			thickets.append([c + Vector2i(r, r), r])
	for cz in SIZE:
		for cx in SIZE:
			var c := Vector2i(cx, cz)
			var cell := Rect2i(c, Vector2i.ONE)
			if _near_camp(cell, 0):
				continue
			var ragged := TofrekMap.hash8(cx / 3, cz / 3, salt + 5) % 5 - 2
			var depth := _scrub_depth(c)
			var dense := 3
			if depth >= 3:
				dense = 230
			elif depth + ragged >= 0:
				dense = 160
			elif depth >= -6:
				dense = 12
			for t in thickets:
				var d: Vector2i = c - t[0]
				if d.x * d.x + d.y * d.y <= t[1] * t[1]:
					dense = maxi(dense, 200)
			if TofrekMap.hash8(cx, cz, salt + 1) >= dense:
				continue
			var x := cx * 2
			var z := cz * 2
			var level := true
			for k in 4:
				var top := g.column_top(x + k % 2, z + k / 2)
				if top != g.column_top(x, z) or g.get_mat(x + k % 2, maxi(top, 0), z + k / 2) != m["earth"]:
					level = false
			if level:
				var tall := (4 if dense >= 100 else 2) + (TofrekMap.hash8(cx, cz, salt + 2) & 1)
				_put(x, z, 2, 2, tall, m["scrub"])


## Worn ground: the road in from a quiet edge, and the camp itself.
func _tracks() -> void:
	var c := [float(centre.x), float(centre.y)]
	for e in EDGES:
		if _quiet(e):
			var out: Array = {"n": [c[0] + 8.0, 0.0], "s": [c[0] - 8.0, 96.0], "w": [0.0, c[1] + 8.0], "e": [96.0, c[1] - 8.0]}[e]
			layout["tracks"].append([out[0], out[1], c[0], c[1], 1.8])
			break
	layout["tracks"].append([c[0] - 5.0, c[1] - 5.0, c[0] + 5.0, c[1] + 5.0, 5.0])


# --- checking it ----------------------------------------------------------------------

## Picks the House's start cells and the enemy's entry points. False if the
## map does not work: too little room in the camp, or a way in that is blocked.
func _settle(walk: WalkGrid) -> bool:
	var first: Vector2i = Vector2i(-1, -1)
	var probe := _entry_cells(layout["main"])
	for c in probe:
		if walk.walkable(c):
			first = c
			break
	if first.x < 0:
		return false
	var dist: PackedInt32Array = walk.search([first], WalkGrid.INF - 1, {})["dist"]
	var open := func(c: Vector2i) -> bool: return walk.walkable(c) and dist[walk.idx(c)] < WalkGrid.INF
	layout["spawns"] = {}
	for e in layout["edges"]:
		var ok: Array = []
		for c in _entry_cells(e):
			if open.call(c) and _room(c, open) >= 16:
				ok.append(c)
		if ok.size() < 4:
			return false
		layout["spawns"][e] = ok
	return _pick_homes(open)


## Points along an attack edge where a band could step out, nearest the camp first.
func _entry_cells(edge: String) -> Array:
	var out: Array = []
	var mid := centre.x if edge in ["n", "s"] else centre.y
	for k in 9:
		var a := mid + ((k + 1) / 2) * 9 * (1 if k % 2 == 0 else -1)
		if a < 6 or a > SIZE - 7:
			continue
		out.append({"n": Vector2i(a, 3), "s": Vector2i(a, SIZE - 4), "w": Vector2i(3, a), "e": Vector2i(SIZE - 4, a)}[edge])
	return out


func _room(c: Vector2i, open: Callable) -> int:
	var n := 0
	for dz in range(-2, 3):
		for dx in range(-2, 3):
			if open.call(c + Vector2i(dx, dz)):
				n += 1
	return n


## Nine start cells, spread out, behind cover where there is some, taking the
## attacked sides in turn.
func _pick_homes(open: Callable) -> bool:
	var cells: Array = []
	for z in range(camp.position.y, camp.end.y):
		for x in range(camp.position.x, camp.end.x):
			if open.call(Vector2i(x, z)):
				cells.append(Vector2i(x, z))
	if cells.size() < camp.get_area() / 2:
		return false
	var edges: Array = layout["edges"].keys()
	var homes: Array = []
	for i in HOMES:
		var best := Vector2i(-1, -1)
		var best_score := 1 << 20
		for c in cells:
			var near := 99
			for h in homes:
				near = mini(near, maxi(absi(h.x - c.x), absi(h.y - c.y)))
			if near < 3:
				continue
			var e: String = edges[i % edges.size()]
			var from_edge: int = {"n": c.y, "s": SIZE - 1 - c.y, "w": c.x, "e": SIZE - 1 - c.x}[e]
			var score := from_edge * 2 + (0 if _has_cover(c, e) else 12) + (0 if near >= 5 else 8)
			if score < best_score:
				best_score = score
				best = c
		if best.x < 0:
			return false
		homes.append(best)
	layout["homes"] = homes
	if layout.has("herd"):
		var ok := cells.filter(func(c): return maxi(absi(c.x - centre.x), absi(c.y - centre.y)) <= 3)
		if ok.size() < 20:
			layout.erase("herd")
	return true


## Bags, stone, brick or a wagon about waist high between the cell and that edge.
func _has_cover(c: Vector2i, edge: String) -> bool:
	var y := g.column_top(c.x * 2, c.y * 2) + 1
	var d: Vector2i = {"w": Vector2i(-1, 0), "e": Vector2i(2, 0), "n": Vector2i(0, -1), "s": Vector2i(0, 2)}[edge]
	return g.get_mat(c.x * 2 + d.x, y, c.y * 2 + d.y) in [m["sandbag"], m["stone"], m["mud_brick"], m["timber"]]
