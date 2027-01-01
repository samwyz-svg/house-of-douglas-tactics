## Maps for the missions in which the House goes to the enemy: a stronghold, a hill, a
## village, a sleeping camp and so on. Each is laid out in its own frame, u metres across
## and v metres on from the edge the House starts at, then turned to face any of the four
## ways and perhaps mirrored. The open ground comes from RegionMap, as does the seed.
##
## The layout has, besides RegionMap's:
##   also     a second place to deploy, in some missions
##   posts    name -> cells where the enemy stands when the battle begins
##   zones    [[x0, z0, x1, z1]], names; exit = the way out
##   guns     [{key, at, post: the cells of its crew}]
##   people   cells of those who are to be rescued or relieved
##   fires    [[cell, radius]]
class_name MissionMap
extends RegionMap

const SITES := ["stronghold", "hill", "village", "dawn_camp", "ruin", "outpost", "hideout", "besieged", "supply", "tower"]

var _mirror := false
var _needs: Array = []           # cells the House must be able to walk to


func _build(_sites: Array, site: String) -> void:
	_tofrek = TofrekMap.new()
	_tofrek.g = g
	_tofrek.m = m
	_village = VillageEdgeMap.new()
	_village.g = g
	_village.m = m
	layout = {"site": site, "edges": {}, "tracks": [], "stacks": [], "wagons": [], "trucks": [], "parapets": [], "clusters": [],
		"posts": {}, "zones": [], "names": [], "guns": [], "people": [], "fires": [], "huts": []}
	var main := rng.range_int(4)
	layout["main"] = EDGES[main]
	_mirror = _chance(50)
	layout["edges"][EDGES[main]] = rng.between(9, 12)
	if site in ["ruin", "besieged", "supply"]:                                 # more of them come in from one side
		layout["edges"][_side(94)] = rng.between(9, 12)
	g.fill_box(0, 0, 0, g.sx - 1, GROUND - 1, g.sz - 1, m["earth"])
	centre = _p(48, {"stronghold": 66, "hill": 58, "village": 58, "dawn_camp": 54, "ruin": 52, "outpost": 60, "hideout": 50, "besieged": 60, "supply": 60, "tower": 58}[site])
	_deploy(Rect2i(34, 4, 28, 9))
	_taken.append(Rect2i(centre - Vector2i.ONE * HALF, Vector2i.ONE * HALF * 2))
	_dunes()
	match site:
		"stronghold":
			_stronghold()
		"hill":
			_hill()
		"village":
			_burnt_village()
		"dawn_camp":
			_dawn_camp()
		"ruin":
			_ruin()
		"outpost":
			_outpost()
		"hideout":
			_hideout()
		"besieged":
			_besieged()
		"supply":
			_supply()
		"tower":
			_tower()
	_field()
	_field()
	_scrub()
	var from := _p(48, 0)
	var to := _p(48, 34)
	layout["tracks"].append([float(from.x), float(from.y), float(to.x), float(to.y), 1.8])
	if site == "village":
		_household(["loom"])


# --- the frame ----------------------------------------------------------------------------

## The cell u metres across and v metres from the House's edge.
func _p(u: int, v: int) -> Vector2i:
	if _mirror:
		u = SIZE - 1 - u
	match layout["main"]:
		"n":
			return Vector2i(u, SIZE - 1 - v)
		"s":
			return Vector2i(SIZE - 1 - u, v)
		"w":
			return Vector2i(SIZE - 1 - v, SIZE - 1 - u)
	return Vector2i(v, u)


## A rectangle of the frame as cells of the map.
func _r(r: Rect2i) -> Rect2i:
	var a := _p(r.position.x, r.position.y)
	var b := _p(r.end.x - 1, r.end.y - 1)
	return Rect2i(Vector2i(mini(a.x, b.x), mini(a.y, b.y)), (a - b).abs() + Vector2i.ONE)


static func _corners(r: Rect2i) -> Array:
	return [r.position.x, r.position.y, r.end.x - 1, r.end.y - 1]


## The map edge that lies on the side of this u.
func _side(u: int) -> String:
	var c := _p(u, 48)
	if c.x < 8:
		return "w"
	if c.x > SIZE - 9:
		return "e"
	return "n" if c.y < 8 else "s"


## A block of cells tall voxels high, on the ground that is there.
func _block(u: int, v: int, w: int, d: int, tall: int, mat: int) -> void:
	var r := _r(Rect2i(u, v, w, d))
	_put(r.position.x * 2, r.position.y * 2, r.size.x * 2, r.size.y * 2, tall, mat)


## Flat ground, dig voxels down.
func _level(u: int, v: int, w: int, d: int, dig := 0) -> void:
	var r := _r(Rect2i(u, v, w, d))
	g.fill_box(r.position.x * 2, GROUND - dig, r.position.y * 2, r.end.x * 2 - 1, g.sy - 1, r.end.y * 2 - 1, VoxelGrid.AIR)
	g.fill_box(r.position.x * 2, 0, r.position.y * 2, r.end.x * 2 - 1, GROUND - 1 - dig, r.end.y * 2 - 1, m["earth"])


func _claim_frame(u: int, v: int, w: int, d: int) -> void:
	_taken.append(_r(Rect2i(u, v, w, d)))


func _deploy(r: Rect2i, key := "camp") -> void:
	layout[key] = _corners(_r(r))
	_taken.append(_r(r))
	if key == "camp":
		camp = _r(r)


func _zone(r: Rect2i, name: String) -> void:
	layout["zones"].append(_corners(_r(r)))
	layout["names"].append(name)
	_needs.append(_p(r.position.x + r.size.x / 2, r.position.y + r.size.y / 2))


func _way_out() -> void:
	layout["exit"] = _corners(_r(Rect2i(28, 1, 40, 3)))
	_claim_frame(28, 1, 40, 3)


## Every other cell first, so that a few men spread out over the whole length.
func _post(name: String, u: int, v: int, w: int, d: int, gap := 2) -> void:
	var first: Array = []
	var rest: Array = []
	for b in d:
		for a in w:
			(first if (a + b * (gap - 1)) % gap == 0 else rest).append(_p(u + a, v + b))
	layout["posts"][name] = first + rest


## A trench half a metre deep with a bank in front of it: men in it show their heads.
func _trench(name: String, u: int, v: int, long: int) -> void:
	_level(u - 1, v - 1, long + 2, 4)
	_level(u, v, long, 1, 1)
	_block(u, v - 1, long, 1, 1, m["sandbag"])
	_claim_frame(u - 1, v - 1, long + 2, 4)
	_post(name, u, v, long, 1)


func _fence(u: int, v: int, w: int, d: int) -> void:
	_block(u, v, w, d, 3, m["thorn"])
	_claim_frame(u, v, w, d)


## A mat hut: hides a man, stops no bullet.
func _hut(u: int, v: int) -> void:
	_level(u - 1, v - 1, 5, 5)
	_block(u, v, 3, 3, 4, m["matting"])
	layout["huts"].append(_r(Rect2i(u, v, 3, 3)))
	_claim_frame(u, v, 3, 3)


func _fire(u: int, v: int) -> void:
	layout["fires"].append([_p(u, v), 6.0])


# --- the places -------------------------------------------------------------------------------

## A thorn fence, trenches behind it, then a mud-brick fort with a gate, two captured guns
## and a redoubt of sandbags in the middle. The fence stops short on one side: the long way
## round, held by fewer men, that leads to a small gate in the fort's side.
func _stronghold() -> void:
	_level(35, 54, 27, 26)
	_fence(14, 36, 82, 1)
	_trench("left trench", 26, 44, 16)
	_trench("right trench", 54, 44, 16)
	_trench("flank trench", 12, 56, 9)
	var mud: int = m["mud_brick"]
	_block(37, 56, 23, 1, 4, mud)
	_block(37, 77, 23, 1, 4, mud)
	_block(37, 57, 1, 20, 4, mud)
	_block(59, 57, 1, 20, 4, mud)
	_level(47, 56, 3, 1)
	_level(37, 68, 1, 2)
	for k in 2:
		var u := 38 if k == 0 else 56
		_level(u, 56, 3, 1)
		_block(u, 56, 3, 1, 3, mud)                                  # an embrasure
		_block(u, 57, 3, 3, 2, mud)                                  # the gun's platform
		_post("gun %d" % (k + 1), u, 57, 3, 3, 1)
		var crew: Array = layout["posts"]["gun %d" % (k + 1)]
		var at := _p(u + 1, 58)
		crew.erase(at)
		crew.push_front(at)
		layout["guns"].append({"key": "field_gun", "at": [at.x, at.y]})
	for u in [43, 53]:
		_block(u, 66, 1, 9, 2, m["sandbag"])
	for v in [66, 74]:
		_block(44, v, 3, 1, 2, m["sandbag"])
		_block(50, v, 3, 1, 2, m["sandbag"])
	_post("yard", 41, 61, 15, 3, 3)
	_post("redoubt", 44, 67, 9, 7, 3)
	_zone(Rect2i(43, 66, 11, 9), "The redoubt")


## A steep-fronted hill with stone breastworks along the crest that face the House. A dry
## gully on one side leads round behind them out of sight.
func _hill() -> void:
	var c := centre * 2 + Vector2i.ONE
	for z in g.sz:
		for x in g.sx:
			var away := int(Vector2(x - c.x, z - c.y).length())
			var top := clampi((46 - away) / 4, 0, 6)
			if top > 0:
				g.fill_box(x, GROUND, z, x, g.sy - 1, z, VoxelGrid.AIR)
				g.fill_box(x, GROUND, z, x, GROUND + top - 1, z, m["earth"])
	_claim_frame(24, 34, 48, 48)
	for v in range(14, 72):
		var u := 17 + absi((v % 20) - 10) / 4
		var deep := mini(3, mini(v - 13, 72 - v))
		_level(u, v, 4, 1, deep)
	_claim_frame(15, 13, 9, 60)
	for part in [["left breastwork", 36, 48, 9], ["right breastwork", 52, 48, 9], ["crest", 44, 51, 9]]:
		_block(part[1], part[2] - 1, part[3], 1, 2, m["stone"])
		_post(part[0], part[1], part[2], part[3], 1)
	_post("top", 44, 56, 9, 6, 3)
	_zone(Rect2i(42, 53, 13, 11), "The top of the hill")


## Six houses whose roofs have burnt, so there is a way to see in. Men hold them one by one.
func _burnt_village() -> void:
	var at := [Vector2i(30, 42), Vector2i(58, 44), Vector2i(43, 52), Vector2i(28, 60), Vector2i(60, 62), Vector2i(44, 70)]
	for n in at.size():
		var r := _r(Rect2i(at[n], Vector2i(8, 8)))
		_house_at(r.position.x * 2, r.position.y * 2, 16, 16)
		g.fill_box(r.position.x * 2 - 2, GROUND + 4, r.position.y * 2 - 2, r.end.x * 2 + 1, g.sy - 1, r.end.y * 2 + 1, VoxelGrid.AIR)
		_window(r)
		_zone(Rect2i(at[n] + Vector2i.ONE, Vector2i(6, 6)), "House %d" % (n + 1))
		_post("house %d" % (n + 1), at[n].x + 1, at[n].y + 1, 6, 6, 5)
	for k in 5:                                                      # garden walls
		var u := 26 + k * 10
		_block(u, 36 + rng.range_int(3), 5, 1, 2, m["mud_brick"])
	_post("lanes", 40, 62, 16, 5, 7)


## Waist-high gaps in the middle of each wall that has no door, to shoot out of.
func _window(r: Rect2i) -> void:
	var x := r.position.x * 2
	var z := r.position.y * 2
	for w in [[x, z + 6, 2, 4], [x + 14, z + 6, 2, 4], [x + 6, z, 4, 2], [x + 6, z + 14, 4, 2]]:
		var solid := true
		for zz in range(w[1], w[1] + w[3]):
			for xx in range(w[0], w[0] + w[2]):
				solid = solid and g.get_mat(xx, GROUND, zz) == m["mud_brick"]
		if solid:
			g.fill_box(w[0], GROUND + 2, w[1], w[0] + w[2] - 1, GROUND + 3, w[1] + w[3] - 1, VoxelGrid.AIR)


## Men asleep among mat huts and dying fires, their leader's square in the middle.
func _dawn_camp() -> void:
	_level(28, 36, 42, 36)
	_claim_frame(28, 36, 42, 36)
	for h in [Vector2i(33, 42), Vector2i(41, 40), Vector2i(56, 41), Vector2i(63, 47), Vector2i(31, 54), Vector2i(62, 58), Vector2i(35, 65), Vector2i(47, 67), Vector2i(57, 66)]:
		_hut(h.x, h.y)
	_deploy(Rect2i(4, 40, 9, 26), "also")
	_post("near sentries", 47, 34, 4, 1, 3)
	_post("side sentries", 26, 50, 1, 4, 3)
	_post("near sleepers", 45, 40, 8, 4, 2)
	_post("side sleepers", 34, 47, 5, 6, 2)
	_post("far sleepers", 40, 61, 14, 4, 2)
	_post("right sleepers", 58, 50, 4, 7, 2)
	_post("square", 45, 50, 8, 8, 3)
	_zone(Rect2i(43, 48, 12, 12), "The leader's square")
	_fire(48, 46)
	_fire(40, 57)
	_fire(56, 57)


## A survey party has shut itself up in an old stone ruin.
func _ruin() -> void:
	_level(39, 43, 19, 19)
	_claim_frame(39, 43, 19, 19)
	for k in 14:
		if k in [6, 7]:
			continue
		for w in [Vector2i(41 + k, 45), Vector2i(41 + k, 58), Vector2i(41, 45 + k), Vector2i(54, 45 + k)]:
			if _chance(75):
				_block(w.x, w.y, 1, 1, rng.between(2, 3), m["stone"])
	for k in 5:
		layout["people"].append(_p(45 + k, 50 + k % 3))
	_needs.append(_p(47, 52))
	_post("near watchers", 44, 32, 12, 2, 3)
	_post("side watchers", 26, 48, 2, 10, 3)
	_way_out()


## A camp to be looked at and left alone: guns, tents and stores, with sentries between.
func _outpost() -> void:
	_level(28, 46, 42, 30)
	_claim_frame(28, 46, 42, 30)
	for h in [Vector2i(32, 54), Vector2i(37, 58), Vector2i(31, 61), Vector2i(48, 70), Vector2i(54, 71)]:
		_hut(h.x, h.y)
	for k in 2:
		var at := _p(46 + k * 4, 58)
		layout["guns"].append({"key": "field_gun", "at": [at.x, at.y]})
	for at in [Vector2i(62, 56), Vector2i(65, 59), Vector2i(61, 61)]:
		var r := _r(Rect2i(at, Vector2i(2, 2)))
		_put(r.position.x * 2, r.position.y * 2, 4, 3, 3, m["timber"])
		layout["stacks"].append([r.position.x * 2, r.position.y * 2])
	_zone(Rect2i(47, 55, 3, 3), "The guns")
	_zone(Rect2i(34, 57, 3, 3), "The tents")
	_zone(Rect2i(63, 57, 3, 3), "The stores")
	for b in [Vector2i(24, 38), Vector2i(38, 34), Vector2i(56, 36), Vector2i(72, 42), Vector2i(20, 54), Vector2i(76, 58), Vector2i(46, 42)]:
		for z in range(-2, 3):                                       # bushes to creep up behind
			for x in range(-3, 4):
				if x * x + z * z * 2 <= 9 and _chance(85):
					_block(b.x + x, b.y + z, 1, 1, 4, m["scrub"])
	_post("front sentries", 50, 48, 3, 1, 2)
	_post("left sentries", 30, 50, 2, 2, 2)
	_post("right sentries", 68, 50, 2, 2, 2)
	_post("sleepers", 40, 63, 14, 4, 2)
	_post("tent sleepers", 33, 64, 6, 6, 2)
	_way_out()


## The house of a leader who will be off as soon as he hears a shot. Its door is at the
## back, so that nobody can shoot him from where the House starts.
func _hideout() -> void:
	_level(36, 38, 25, 25)
	_claim_frame(36, 38, 25, 25)
	for h in [Vector2i(39, 42), Vector2i(55, 43), Vector2i(40, 57), Vector2i(54, 57)]:
		_hut(h.x, h.y)
	for w in [Rect2i(43, 46, 11, 1), Rect2i(43, 47, 1, 8), Rect2i(53, 47, 1, 8), Rect2i(43, 55, 3, 1), Rect2i(51, 55, 3, 1)]:
		_block(w.position.x, w.position.y, w.size.x, w.size.y, 4, m["mud_brick"])
	_deploy(Rect2i(4, 42, 9, 26), "also")
	_post("chief", 48, 50, 1, 1, 1)
	_post("bodyguard", 45, 48, 7, 5, 3)
	_post("front guard", 44, 41, 9, 1, 2)
	_post("side guard", 37, 47, 1, 7, 2)
	_post("far guard", 44, 60, 9, 1, 2)
	_needs.append(_p(48, 50))


## A farm with low walls, a House detachment inside it and the enemy all round.
func _besieged() -> void:
	_level(37, 49, 23, 23)
	_claim_frame(37, 49, 23, 23)
	for k in 20:
		for w in [Vector2i(39 + k, 51), Vector2i(39 + k, 70), Vector2i(39, 51 + k), Vector2i(58, 51 + k)]:
			if k not in [9, 10]:
				_block(w.x, w.y, 1, 1, 2, m["mud_brick"])
	for c in [Vector2i(44, 53), Vector2i(56, 60), Vector2i(46, 68)]:
		layout["people"].append(_p(c.x, c.y))
	_zone(Rect2i(40, 52, 18, 18), "The farm")
	_trench("siege line", 38, 36, 20)
	_post("left ring", 20, 54, 5, 8, 2)
	_post("far ring", 42, 78, 12, 3, 2)


## Their supply yard: stores in the corners, a broken wall towards the House and a thorn
## pen for captives in the middle.
func _supply() -> void:
	_level(28, 44, 42, 34)
	_claim_frame(28, 44, 42, 34)
	for u in [30, 44, 58]:
		_block(u, 46, 9, 1, 2, m["mud_brick"])
	layout["stores"] = []
	for at in [Vector2i(33, 53), Vector2i(62, 54), Vector2i(36, 70), Vector2i(59, 71)]:
		var r := _r(Rect2i(at, Vector2i(2, 2)))
		_put(r.position.x * 2, r.position.y * 2, 4, 3, 3, m["timber"])
		layout["stacks"].append([r.position.x * 2, r.position.y * 2])
		layout["stores"].append([r.position.x, r.position.y])
		_needs.append(_p(at.x, at.y - 1))
	for w in [Rect2i(44, 60, 3, 1), Rect2i(50, 60, 3, 1), Rect2i(44, 66, 9, 1), Rect2i(44, 61, 1, 5), Rect2i(52, 61, 1, 5)]:
		_block(w.position.x, w.position.y, w.size.x, w.size.y, 3, m["thorn"])
	for k in 5:
		layout["people"].append(_p(46 + k, 63 + k % 2))
	for h in [Vector2i(31, 61), Vector2i(65, 62), Vector2i(46, 71), Vector2i(51, 73)]:
		_hut(h.x, h.y)
	_post("left wall", 30, 47, 9, 1)
	_post("right wall", 58, 47, 9, 1)
	_post("yard", 41, 51, 14, 3, 2)
	_post("pen", 45, 57, 7, 2, 2)
	_way_out()


## The headman's stronghold of the building kit, with captives in the one room of its tower house.
func _tower() -> void:
	_kit_place("mud_stronghold", false)
	layout["homestead"] = layout["kit"]
	var room := Rect2i()
	for h in layout["kit"]:
		if h["room"].size.x > 0:
			room = Rect2i(h["room"].position / 2, h["room"].size / 2)
	var cells := func(r: Rect2i, gap: int) -> Array:
		var first: Array = []
		var rest: Array = []
		for z in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				(first if (x + z) % gap == 0 else rest).append(Vector2i(x, z))
		return first + rest
	layout["people"] = [room.position, room.position + Vector2i(2, 0)]           # against the back wall
	layout["posts"]["room"] = cells.call(Rect2i(room.position + Vector2i(0, 1), Vector2i(3, 2)), 2)
	layout["posts"]["yard"] = cells.call(Rect2i(centre + Vector2i(-5, 2), Vector2i(10, 5)), 2)
	layout["posts"]["gate"] = cells.call(Rect2i(centre + Vector2i(-5, 11), Vector2i(10, 3)), 2)
	layout["posts"]["behind"] = cells.call(Rect2i(centre + Vector2i(-6, -14), Vector2i(12, 3)), 2)
	_way_out()


# --- checking it --------------------------------------------------------------------------------

func _settle(walk: WalkGrid) -> bool:
	layout["homes"] = []
	var starts: Array = [Rect2i(camp)]
	if layout.has("also"):
		var a: Array = layout["also"]
		starts.append(Rect2i(a[0], a[1], a[2] - a[0] + 1, a[3] - a[1] + 1))
	var first := camp.get_center()
	if not walk.walkable(first):
		return false
	var dist: PackedInt32Array = walk.search([first], WalkGrid.INF - 1, {})["dist"]
	var open := func(c: Vector2i) -> bool: return walk.walkable(c) and dist[walk.idx(c)] < WalkGrid.INF
	for i in HOMES:                                                  # by turns in each place, three metres apart
		var r: Rect2i = starts[i % starts.size()]
		var found := false
		for z in range(r.position.y + 1, r.end.y - 1, 3):
			for x in range(r.position.x + 1, r.end.x - 1, 3):
				var c := Vector2i(x, z)
				if not found and open.call(c) and not layout["homes"].has(c):
					layout["homes"].append(c)
					found = true
		if not found:
			return false
	for c in _needs + layout["people"]:
		if not open.call(c):
			return false
	for name in layout["posts"]:
		layout["posts"][name] = layout["posts"][name].filter(open)
		if layout["posts"][name].is_empty():
			return false
	if layout.has("exit"):
		var e: Array = layout["exit"]
		if not open.call(Vector2i((e[0] + e[2]) / 2, (e[1] + e[3]) / 2)):
			return false
	layout["spawns"] = {}
	for e in layout["edges"]:
		layout["spawns"][e] = _entry_cells(e).filter(func(c): return open.call(c) and _room(c, open) >= 16)
		if layout["spawns"][e].size() < 4:
			return false
	return true
