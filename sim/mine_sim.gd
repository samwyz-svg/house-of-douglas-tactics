## The one-squad contract: a sergeant, an engineer, a medic and three others, each a man
## by himself, go through an old mine room by room, take the gunrunners' strongbox and
## get out again. An ordinary battle in every rule but these. Settings: data/mine.json,
## the map: maps/mine_map.gd. No scene tree.
##
## - Nobody sees into the dark: a room is unknown until one of the men looks into it, and
##   the men in it until they are near one of ours or under a lamp. A man who opens a door
##   or comes upon somebody stops there.
## - The gang in a room waits until it is found. Then it runs for cover at once, and
##   fights from its next turn on. Blow a way in through the rock and the men in there
##   are stunned instead: they do neither, and lose that turn. An earlier blast near by
##   that nobody followed up puts them on their guard, and then they can't be stunned.
## - A rifleman of theirs who is loaded and steady watches his front: he fires at the first
##   of ours to move where he can see it. See watching.
## - Shooting may be heard in the rooms next door, and whoever hears it comes.
## - The roof stays up within reach of a wall or a standing pit prop. Shoot a prop out, or
##   blow it up, and whatever it alone held comes down on whoever is under it.
## - Taking the strongbox wakes the whole gang, and more come down the second shaft.
##   Won when everyone on his feet is back at the way in with it, or when it is taken and
##   nobody of the gang is left. Whoever of a band is left when it breaks gives himself up.
## - A man of ours who falls bleeds. Anyone beside him can stop it; what it costs him if
##   nobody does, or even then, depends on the difficulty. See fates().
##
## Events besides BattleSim's: {t: "explore", cells}, {t: "door", cells}, {t: "room", n,
## stunned}, {t: "prop", id, n, from, to}, {t: "collapse", cells, at}, {t: "goods", id},
## {t: "dropped", cell}, {t: "surrender", id}, {t: "bled", id}
class_name MineSim
extends BattleSim

const KEY := "mine"
const NEVER := 9999
const INJURY_SALT := 0x1A3B

var layout: Dictionary
var hard: Dictionary = {}               # the difficulty, an entry of mine.json
var explored := PackedByteArray()       # per cell: 1 once one of ours has seen it
var awake: Dictionary = {}              # room number -> true: its gang has been found, or has heard
var wary: Dictionary = {}               # room number -> true: a blast has warned them
var stunned: Dictionary = {}            # room number -> the turn a way was blown into it
var watching: Dictionary = {}           # enemy unit id -> true: fires at the first of ours to move in his view
var listened: Dictionary = {}           # room number -> true: shots next door, and whether they heard is settled
var bleeding: Dictionary = {}           # unit id -> turns he has left
var dead: Dictionary = {}               # unit id -> true: nobody got to him in time
var carrier := -1                       # who has the strongbox, or -1
var goods_cell: Vector2i                # where it lies otherwise
var taken := false                      # it has been lifted
var called_off := false
var fallen: Dictionary = {}             # voxel columns where the roof is down already
var standing_props: Array = []          # by number: is it still up?
var _room_of_band: Dictionary = {}
var _rock := 0


## Digs the mine and registers the battle. options: {map: a number, party: [{name, unit,
## stats, skills}], the sergeant first, difficulty: key, upgrades}. Returns {grid, layout}.
static func prepare(d: GameData, options: Dictionary) -> Dictionary:
	var made := MineMap.build(d, int(options["map"]))
	var lay: Dictionary = made["layout"]
	var level := difficulty(d, options.get("difficulty", ""))
	lay["difficulty"] = level["key"]
	var house: Array = []
	for p in options["party"]:
		var c: Vector2i = lay["starts"][house.size()]
		house.append({"unit": p["unit"], "name": p["name"], "at": [c.x, c.y]})
		for k in ["stats", "skills"]:
			if p.has(k):
				house[-1][k] = p[k]
	var bands: Array = []
	for i in range(1, lay["rooms"].size()):
		var here: Array = lay["guards"].filter(func(g): return g["room"] == i)
		var near: bool = lay["rooms"][i]["far"] <= 1
		var size := clampi(roundi((3.0 if near else 3.6) * int(level["guards_pct"]) / 100.0) + (1 if i == lay["goods_room"] else 0), 2, here.size())
		here = here.slice(0, size)
		for kind in ["runner_boss", "runner_rifle", "runner_blade"]:
			var men: Array = here.filter(func(g): return g["unit"] == kind)
			if not men.is_empty():
				var c: Vector2i = men[0]["cell"]
				bands.append({"unit": kind, "name": d.units[kind]["name"], "count": men.size(), "at": [c.x, c.y], "cells": men.map(func(g): return g["cell"]), "room": i,
					"orders": {"hold": true, "fire_m": 0, "sally_m": 0}, "color": {"runner_boss": "#f2c14e", "runner_rifle": "#d9a22b", "runner_blade": "#c9452e"}[kind]})
	var shaft: Vector2i = lay["shaft"]
	for kind in ["runner_rifle", "runner_blade"]:
		var n := int(level["reserve"])
		bands.append({"unit": kind, "name": "More of the gang", "count": n / 2 if kind == "runner_rifle" else n - n / 2, "at": [shaft.x, shaft.y], "enter_turn": NEVER, "color": "#8b5a2b"})
	d.battles[KEY] = {"key": KEY, "realistic": level.get("realistic", false), "name": options.get("name", d.mine["name"]), "seed": int(options["map"]), "house": house, "bands": bands, "upgrades": options.get("upgrades", []),
		"briefing": options.get("text", d.mine["text"]), "night": {"sight_m": float(d.mine["sight"]["men_m"]), "fires": lay["lamps"]}}
	return made


static func difficulty(d: GameData, key: String) -> Dictionary:
	for level in d.mine["difficulties"]:
		if level["key"] == key:
			return level
	return difficulty(d, d.mine["default_difficulty"])


static func open(d: GameData, map: VoxelGrid, lay: Dictionary, s := MineSim.new()) -> MineSim:
	s.layout = lay
	s.hard = difficulty(d, lay["difficulty"])
	s.goods_cell = lay["goods"]
	s._rock = int(d.material_by_key["mine_rock"]["id"])
	s.explored.resize(MineMap.SIZE * MineMap.SIZE)
	s.standing_props = lay["props"].map(func(_p): return true)
	s._setup(d, KEY, map)
	s.open_battle = false
	map.keep_lost = true
	var i := 0
	for b in d.battles[KEY]["bands"]:
		if b.has("room"):
			s._room_of_band[i] = b["room"]
		i += 1
	for u in s.units:
		if u.side == ENEMY:
			u.hp_max = u.hp_max * int(s.hard["hp_pct"]) / 100 if s.real.is_empty() else mini(u.hp_max, int(s.real["wounds"]["max_hp"]))
			u.hp = u.hp_max
	s.look_round()
	s.plan_enemy()
	return s


func _make_house_unit(def: Dictionary) -> Unit:
	var u := super(def)
	u.innate = u.innate.filter(func(k): return k != "save_life") + ["check_on", "take_goods"]
	u.abilities = u.innate.duplicate()
	return u


## The sergeant leads every one of them.
func _set_squads(_squads: Dictionary) -> void:
	for id in roster:
		units[id].squad = -1 if units[id].nco else roster[0]


# --- seeing ------------------------------------------------------------------------------

func seen(c: Vector2i) -> bool:
	return walk.in_bounds(c) and explored[walk.idx(c)] == 1


## What our men see from where they stand: new ground, and new faces.
func look_round() -> Array:
	var ev: Array = []
	var new: Array = []
	var far := float(data.mine["sight"]["ground_m"])
	for u in living(HOUSE):
		var from := eye(u)
		for z in range(maxi(0, u.cell.y - int(far)), mini(walk.h, u.cell.y + int(far) + 1)):
			for x in range(maxi(0, u.cell.x - int(far)), mini(walk.w, u.cell.x + int(far) + 1)):
				var i := x + z * walk.w
				if explored[i] == 1 or grid.mat[grid.idx(x * 2, MineMap.ROOF - 1, z * 2)] == _rock and grid.mat[grid.idx(x * 2 + 1, MineMap.ROOF - 1, z * 2 + 1)] == _rock:
					continue
				var d := Vector2(x - u.cell.x, z - u.cell.y).length()
				if d <= far and (d <= 1.5 or bal.clear_line(from, Vector3(x + 0.5, 2.3, z + 0.5))):
					explored[i] = 1
					new.append(Vector2i(x, z))
	if not new.is_empty():
		ev.append({"t": "explore", "cells": new})
	var found := super()
	ev.append_array(found)
	for e in found:
		var room: int = _room_of_band.get(units[e["id"]].band, -1)
		if room >= 0 and not awake.has(room):
			ev.append_array(_wake(room))
	return ev


## Nobody walks where he has not looked.
func _occupied_except(u: Unit) -> Dictionary:
	var out := super(u)
	if u.side == HOUSE:
		for x in living(ENEMY):
			if x.hidden:                                 # which would give them away
				out.erase(walk.idx(x.cell))
		for i in explored.size():
			if explored[i] == 0:
				out[i] = true
	return out


func move_to(u: Unit, c: Vector2i) -> Array:
	if not _can_act(u) or not seen(c):
		return []
	var r := reachable(u)
	var cost := move_ap(u, r, c)
	if cost < 0 or cost > move_budget(u):
		return []
	var path := route(r, c)
	var ev: Array = []
	var from := 0
	var spent := 0
	u.in_cover = false
	u.aimed = false
	for i in range(1, path.size()):
		if unit_at(path[i]) != null:                      # somebody in the dark, in his way
			break
		spent += walk.edge_cost(path[i - 1], path[i])
		u.cell = path[i]
		turn_to(u, path[i - 1])
		_update_crouch(u)
		var opened := _open_door(u.cell)
		var news := look_round()
		news.append_array(_watchers_fire(u))
		if opened.is_empty() and news.is_empty():
			continue
		ev.append({"t": "move", "id": u.id, "path": path.slice(from, i + 1)})
		ev.append_array(opened + news)
		ev.append({"t": "group"})
		from = i
		if not opened.is_empty() or not u.active() or news.any(func(e): return e["t"] in ["reveal", "shot"]):
			break
	var at := path.find(u.cell)
	if at > from:
		ev.append({"t": "move", "id": u.id, "path": path.slice(from, at + 1)})
	if at == 0:                                           # he walked into someone at his first step
		var who := unit_at(path[1])
		who.hidden = false
		ev.append({"t": "reveal", "id": who.id, "cell": who.cell})
		ev.append_array(_wake(_room_of_band.get(who.band, -1)))
		return ev
	cost = ceili(float(spent) / leg_cost(u))
	var free := mini(cost, u.free_move_ap)
	u.free_move_ap -= free
	u.ap -= cost - free
	if u.nco:
		_squad_changed(u)
	_check_outcome()
	return ev


## Whoever steps into a doorway throws both leaves open.
func _open_door(c: Vector2i) -> Array:
	for d in layout["doors"]:
		if not d["shut"] or not d["cells"].has(c):
			continue
		d["shut"] = false
		var gone: Array = []
		var wood := int(data.material_by_key["timber"]["id"])
		for cell in d["cells"]:
			for k in 4:
				for y in range(MineMap.FLOOR, MineMap.ROOF):
					var p := Vector3i(cell.x * 2 + k % 2, y, cell.y * 2 + k / 2)
					if grid.get_mat(p.x, p.y, p.z) == wood:
						grid.set_mat(p.x, p.y, p.z, VoxelGrid.AIR)
						gone.append(p)
		walk.update_voxels(gone)
		return [{"t": "door", "cells": d["cells"]}, {"t": "walls"}]
	return []


## The gang use the doors too, and come into the light as they walk.
func react_to(foe: Unit) -> Array:
	var ev := _open_door(foe.cell)
	if foe.hidden and foe.active() and _shows_at(foe):
		foe.hidden = false
		ev.append({"t": "reveal", "id": foe.id, "cell": foe.cell})
	elif not ev.is_empty():
		ev.append_array(look_round())
	return ev + super(foe)


# --- the gang --------------------------------------------------------------------------------

func _bands_in(room: int) -> Array:
	return bands.filter(func(b): return _room_of_band.get(b.id, -1) == room)


## They have been found, or hurt, or called. Unless they are stunned they run for cover.
func _wake(room: int, called := false) -> Array:
	if room < 0 or awake.has(room):
		return []
	awake[room] = true
	var dazed: bool = stunned.get(room, -1) == turn and not called
	var ev: Array = [] if called else [{"t": "room", "n": room, "stunned": dazed}]
	if not called:
		ev.append({"t": "log", "text": "The blast has stunned them: they lose their next turn." if dazed else "They have seen you, and run for cover."})
	for b in _bands_in(room):
		b.orders = {}
		if dazed:
			b.mood = "waver"
			b.mood_until = turn
		elif not called:
			for id in b.members:
				ev.append_array(_scramble(units[id]))
				_watch(units[id])
	ev.append({"t": "group"})
	for b in _bands_in(room):
		EnemyAI.new(self).plan_band(b)
	return ev


## Loaded, steady and not hand to hand: he keeps his sights on what is in front of him.
func _watch(x: Unit) -> void:
	if x.active() and not x.weapons.is_empty() and x.weapon()["mag"] > 0 and suppression_level(x) == STEADY:
		watching[x.id] = true
		if not x.cover.is_empty():
			x.in_cover = true


## Is he watching, and would he fire at one of ours who moved there?
func watched_by(c: Vector2i, tall: float) -> Array:
	var at := walk.world_pos(c) + Vector3(0, tall * 0.65, 0)
	return watching.keys().filter(func(id): return units[id].active() and not units[id].hidden \
			and Vector2(units[id].cell - c).length() <= float(data.mine["watch_m"]) and bal.clear_line(eye(units[id]), at))


## The first of them who sees him fires, and has then had his shot.
func _watchers_fire(u: Unit) -> Array:
	for id in watching.keys():
		var x: Unit = units[id]
		if not x.active() or suppression_level(x) != STEADY:
			watching.erase(id)
			continue
		if distance_m(x, u) <= float(data.mine["watch_m"]) and can_see(x, u) and friend_in_line(x, u) == null:
			watching.erase(id)
			var ev: Array = [{"t": "react", "id": id}]
			if x.hidden:
				x.hidden = false
				ev.append({"t": "reveal", "id": id, "cell": x.cell})
			ev.append_array(_fire(x, u, [u], 1))
			return ev
	return []


## To the nearest cell with cover against the nearest of ours, if he is not in it yet.
func _scramble(x: Unit) -> Array:
	if not x.active() or x.weapons.is_empty() or suppression_level(x) == PINNED:
		return []
	var foe: Unit = null
	for h in living(HOUSE):
		if foe == null or distance_m(x, h) < distance_m(x, foe):
			foe = h
	if foe == null or covered_from(x, foe):
		return []
	var r := walk.search([x.cell], int(float(data.mine["scramble_m"]) * 10), _occupied_except(x))
	var was := x.cell
	var best := x.cell
	var least := WalkGrid.INF
	var n := int(data.mine["scramble_m"])
	for dz in range(-n, n + 1):
		for dx in range(-n, n + 1):
			var c := was + Vector2i(dx, dz)
			if not walk.walkable(c) or r["dist"][walk.idx(c)] >= least:
				continue
			x.cell = c
			x.cover = cover_at(c)
			if covered_from(x, foe) and Vector2(c - foe.cell).length() >= 3.0:
				best = c
				least = r["dist"][walk.idx(c)]
	x.cell = best
	_update_crouch(x)
	if best == was:
		return []
	var path := walk.path_to(r, best)
	turn_to(x, path[-2])
	return [{"t": "move", "id": x.id, "path": path}]


## The flash gives away a man who fires out of the dark.
func shoot(u: Unit, target: Unit) -> Array:
	var ev: Array = []
	if u.hidden:
		u.hidden = false
		ev.append({"t": "reveal", "id": u.id, "cell": u.cell})
	ev.append_array(super(u, target))
	if u.side == ENEMY:                                   # a repeater can be fired twice in the time
		for k in int(u.weapon()["w"].get("shots_per_turn", 1)) - 1:
			if u.active() and target.active():
				ev.append_array(super(u, target))
	return ev


## The harder it is, the better they shoot.
func scatter(u: Unit, dir: Vector3, round_index: int, rng: SimRng, man := 0) -> Vector3:
	if u.side != ENEMY:
		return super(u, dir, round_index, rng, man)
	var was := _spread_mult
	_spread_mult *= int(hard["spread_pct"]) / 100.0
	var out := super(u, dir, round_index, rng, man)
	_spread_mult = was
	return out


## Shots carry. Whoever hears them in the next room comes to see, once at most.
func _heard(u: Unit) -> Array:
	var ev: Array = []
	var here := -1
	for c in [u.cell] + WalkGrid.DIRS.map(func(d): return u.cell + d * 3):
		if here < 0 and walk.in_bounds(c):
			here = layout["room_of"][walk.idx(c)]
	if here < 0 or u.side != HOUSE or u.weapon()["w"].get("silent", false):
		return ev
	for room in layout["rooms"][here]["doors"]:
		if room == 0 or awake.has(room) or listened.has(room):
			continue
		listened[room] = true
		if SimRng.for_shot(seed_value ^ 0x77A1, room).range_int(100) < int(hard["hear_pct"]):
			ev.append_array(_wake(room, true))
			ev.append({"t": "log", "text": "The shooting has been heard next door. Somebody is coming."})
	return ev


func _entry_words() -> String:
	return "come down the second shaft"


## Nobody runs away down here, and nobody comes back.
func will_regroup(_b: Band) -> bool:
	return false


func _check_morale() -> Array:
	var ev: Array = []
	for e in super():
		if e["t"] == "log" and e["text"].ends_with("breaks and runs!"):
			continue
		ev.append(e)
		if e["t"] == "broken":
			var left := 0
			for id in bands[e["band"]].members:
				var x: Unit = units[id]
				if x.alive and not x.fled:
					left += 1
					x.fled = true
					x.waiting = false
					x.hidden = false
					ev.append({"t": "surrender", "id": id})
			ev.append({"t": "log", "text": "%s: %s." % [bands[e["band"]].name, "the last man gives himself up" if left == 1 else "%d men give themselves up" % left]})
	return ev


func end_turn() -> Array:
	if outcome != ONGOING or side_to_move != HOUSE:
		return []
	for room in stunned:                                  # nobody followed it up: they are ready now
		if not awake.has(room):
			wary[room] = true
	var before := bleeding.keys()
	watching.clear()
	var fired := {}
	var ev := super()
	for e in ev:
		if e["t"] == "shot":
			fired[e["id"]] = true
	for b in bands:
		if b.orders.is_empty() and not b.broken and b.plan.get("kind", "") != "waver":
			for id in b.members:
				if not fired.has(id):
					_watch(units[id])
	for id in before:
		if outcome != ONGOING or not bleeding.has(id):
			break
		bleeding[id] -= 1
		if bleeding[id] <= 0:
			bleeding.erase(id)
			dead[id] = true
			ev.append({"t": "bled", "id": id})
			ev.append({"t": "log", "text": "%s has bled to death." % units[id].name if int(hard["left_death_pct"]) > 0 else "%s is in a bad way, but he will live." % units[id].name})
	return ev


# --- rock ----------------------------------------------------------------------------------------

func _fire(u: Unit, target: Unit, aims: Array, points: int, each := 1) -> Array:
	return _aftermath(super(u, target, aims, points, each)) + _heard(u)


## Everyone who can be hurt by it can be seen to be: whoever lives through a blast shows himself.
func _explode(at: Vector3, blast: Dictionary, by: Unit) -> Array:
	var ev := super(at, blast, by)
	var opened := grid.lost.any(func(v): return v.w == _rock)
	if by.side == HOUSE:
		var heard := float(data.mine["surprise"]["heard_m"])
		for room in range(1, layout["rooms"].size()):
			if awake.has(room) or wary.has(room):
				continue
			var near := INF
			for b in _bands_in(room):
				for id in b.members:
					if units[id].active():
						near = minf(near, Vector2(units[id].cell.x + 0.5 - at.x, units[id].cell.y + 0.5 - at.z).length())
			if opened and near <= float(data.mine["surprise"]["room_m"]):
				stunned[room] = turn
			elif near <= heard:
				wary[room] = true
	return _aftermath(ev)


## Whatever has been shot or blown away may have held something up, or opened a view, and
## whoever has been hurt knows it.
func _aftermath(ev: Array) -> Array:
	if not grid.lost.is_empty():
		ev.append_array(_settle())
		ev.append_array(look_round())
	for room in range(1, layout["rooms"].size()):
		if not awake.has(room) and _bands_in(room).any(func(b): return b.members.any(func(id): return units[id].hp < units[id].hp_max)):
			ev.append_array(_wake(room))
	_check_outcome()
	return ev


## Takes down props that are broken and the roof over them.
func _settle() -> Array:
	var ev: Array = []
	var near := Rect2i()
	for v in grid.lost:
		var c := Rect2i(v.x / 2, v.z / 2, 1, 1)
		near = c if near.size == Vector2i.ZERO else near.merge(c)
		var n: int = layout["props"].find(Vector2i(v.x, v.z))
		if n >= 0 and standing_props[n]:
			standing_props[n] = false
			for y in range(MineMap.FLOOR, MineMap.ROOF):
				grid.set_mat(v.x, y, v.z, VoxelGrid.AIR)
			walk.update_voxels([Vector3i(v.x, 0, v.z)])
	grid.lost.clear()
	var loose := _loose(near.grow(ceili(float(data.mine["collapse"]["reach_m"])) + 1))
	var cells := _cells_of(loose)
	for c in loose:
		fallen[c] = true
	if cells.is_empty():
		return ev
	ev.append_array(_bring_down(cells))
	return ev


func _loose(area: Rect2i, but := -1) -> Array:
	var up: Array = []
	for n in standing_props.size():
		if standing_props[n] and n != but:
			up.append(layout["props"][n])
	return MineMap.loose_roof(grid, _rock, up, fallen, area.intersection(Rect2i(0, 0, walk.w, walk.h)), float(data.mine["collapse"]["reach_m"]) * 2.0)


## Cells with half of their roof or more loose.
func _cells_of(columns: Array) -> Array:
	var count := {}
	for c in columns:
		var cell := Vector2i(c.x / 2, c.y / 2)
		count[cell] = count.get(cell, 0) + 1
	return count.keys().filter(func(c): return count[c] >= 2)


func _bring_down(cells: Array) -> Array:
	var rubble := int(data.material_by_key["loose_rock"]["id"])
	var mid := Vector2.ZERO
	var touched: Array = []
	for c in cells:
		mid += Vector2(c)
		var high := 1
		if unit_at(c) == null and SimRng.mix(c.x * 131 + c.y * 7919) % 5 == 0:
			high = 2
		for k in 4:
			var x: int = c.x * 2 + k % 2
			var z: int = c.y * 2 + k / 2
			for y in range(MineMap.ROOF, MineMap.ROOF + int(data.mine["collapse"]["layers"])):
				if grid.get_mat(x, y, z) == _rock:
					grid.set_mat(x, y, z, VoxelGrid.AIR)
			if grid.get_mat(x, MineMap.FLOOR, z) == VoxelGrid.AIR and c != goods_cell:
				for y in high:
					if grid.get_mat(x, MineMap.FLOOR + y, z) == VoxelGrid.AIR:
						grid.set_mat(x, MineMap.FLOOR + y, z, rubble)
			touched.append(Vector3i(x, 0, z))
	walk.update_voxels(touched)
	mid = mid / cells.size() + Vector2(0.5, 0.5)
	var ev: Array = [{"t": "group"}, {"t": "collapse", "cells": cells, "at": Vector3(mid.x, 1.5, mid.y)}, {"t": "walls"},
		{"t": "log", "text": "The roof comes down!"}]
	for x in units:
		if x.active() and cells.has(x.cell):
			ev.append_array(_wound(x, int(data.mine["collapse"]["wound"]), living(HOUSE)[0] if x.side == ENEMY and not living(HOUSE).is_empty() else x))
			if x.active():
				ev.append_array(add_suppression(x, ceili(x.nerve_max * x.steadiness)))
	for x in units:
		if x.active():
			_update_crouch(x)
	return ev


## The prop on this cell, by number, or -1.
func prop_at(c: Vector2i) -> int:
	for n in standing_props.size():
		if standing_props[n] and Vector2i(layout["props"][n].x / 2, layout["props"][n].y / 2) == c and seen(c):
			return n
	return -1


## The cells whose roof hangs on this prop alone.
func held_by(n: int) -> Array:
	var p: Vector2i = layout["props"][n]
	return _cells_of(_loose(Rect2i(p.x / 2, p.y / 2, 1, 1).grow(ceili(float(data.mine["collapse"]["reach_m"])) + 1), n))


## Who stands under that, as far as the player can know.
func under(cells: Array) -> Array:
	return units.filter(func(x): return x.active() and not x.hidden and cells.has(x.cell))


## Why he can't shoot this prop out now, or "".
func prop_problem(u: Unit, n: int) -> String:
	if not _can_act(u) or n < 0 or not standing_props[n]:
		return "not now"
	if u.weapons.is_empty() or u.weapon()["w"].get("sidearm", false) or u.weapon()["key"] == "helical_pistol":
		return "a pistol won't do it"
	if u.weapon()["mag"] <= 0:
		return "reload first"
	if u.ap < int(data.mine["collapse"]["ap"]):
		return "not enough AP"
	var at := _prop_point(n)
	var from := eye(u)
	if from.distance_to(at) > float(data.mine["collapse"]["range_m"]):
		return "too far (%d m at most)" % int(data.mine["collapse"]["range_m"])
	return "" if bal.clear_line(from, at - (at - from).normalized() * 0.5) else "no clear shot at it"


## Free cells round a place, the nearest first.
func _scan_round(c: Vector2i, far: int) -> Array:
	var out: Array = []
	for z in range(-far, far + 1):
		for x in range(-far, far + 1):
			if walk.walkable(c + Vector2i(x, z)) and unit_at(c + Vector2i(x, z)) == null:
				out.append(c + Vector2i(x, z))
	out.sort_custom(func(a, b): return Vector2(a - c).length_squared() < Vector2(b - c).length_squared())
	return out


func _prop_point(n: int) -> Vector3:
	var p: Vector2i = layout["props"][n]
	return Vector3((p.x + 0.5) * 0.5, MineMap.FLOOR * 0.5 + 1.2, (p.y + 0.5) * 0.5)


func shoot_prop(u: Unit, n: int) -> Array:
	if prop_problem(u, n) != "":
		return []
	u.ap -= int(data.mine["collapse"]["ap"])
	u.weapon()["mag"] -= 1
	u.aimed = false
	shot_counter += 1
	var p: Vector2i = layout["props"][n]
	var ev: Array = [{"t": "prop", "id": u.id, "n": n, "from": eye(u), "to": _prop_point(n)},
		{"t": "log", "text": "%s shoots out a pit prop." % u.name}]
	grid.damage(p.x, MineMap.FLOOR + 2, p.y, 9999)
	ev = _aftermath(ev)
	ev.append_array(_check_morale())
	_check_outcome()
	return ev


# --- men down -----------------------------------------------------------------------------------------

func _wound(victim: Unit, dmg: int, by: Unit, part := "") -> Array:
	var was := victim.active()
	var ev := super(victim, dmg, by, part)
	if was and not victim.alive and victim.side == HOUSE:
		var wound: Dictionary = {} if real.is_empty() else real["wounds"]["parts"][victim.felled_by]
		if not wound.is_empty() and SimRng.for_shot(seed_value ^ INJURY_SALT, shot_counter * 37 + victim.id).range_int(100) < int(wound["dead_at_once_pct"]) and not victim.perks.get("survives", false):
			dead[victim.id] = true
			ev.append({"t": "bled", "id": victim.id, "at_once": true})
			ev.append({"t": "log", "text": "%s was dead before he hit the ground." % victim.name})
		else:
			bleeding[victim.id] = int(wound.get("bleed_turns", hard["bleed_turns"]))
			ev.append({"t": "log", "text": "He is bleeding: somebody has %d turns to check on him." % bleeding[victim.id]})
		if carrier == victim.id:
			carrier = -1
			goods_cell = victim.cell
			ev.append({"t": "dropped", "cell": goods_cell})
			ev.append({"t": "log", "text": "He has dropped the strongbox."})
	return ev


func beside_goods(u: Unit) -> bool:
	return carrier < 0 and Vector2(u.cell - goods_cell).length() <= float(data.abilities["take_goods"]["range_m"])


func ability_problem(u: Unit, key: String) -> String:
	if key == "take_goods" and not beside_goods(u):
		return "not beside it"
	if key == "check_on" and not bleeding.keys().any(func(id): return distance_m(u, units[id]) <= ability_range(u, key)):
		return "nobody beside him is bleeding"
	return super(u, key)


func ability_target_problem(u: Unit, key: String, target: Unit) -> String:
	var why := super(u, key, target)
	if why == "" and key == "check_on" and not bleeding.has(target.id):
		return "nothing more to be done for him" if dead.has(target.id) else "he is safe already"
	return why


func use_ability(u: Unit, key: String, target: Unit = null) -> Array:
	var ev := super(u, key, target)
	if ev.is_empty():
		return ev
	match key:
		"check_on":
			bleeding.erase(target.id)
			target.saved += 1
			ev.append({"t": "saved", "id": target.id, "by": u.id})
			ev.append({"t": "log", "text": "%s stops %s's bleeding. He is out of the fight, but safe." % [u.name, target.name]})
		"take_goods":
			carrier = u.id
			ev.append({"t": "goods", "id": u.id})
			if not taken:
				taken = true
				ev.append({"t": "log", "text": "%s has the strongbox. The whole gang is coming, and more of them by the second shaft. Get out!" % u.name})
				for room in range(1, layout["rooms"].size()):
					ev.append_array(_wake(room, true))
				for b in bands:
					if b.enter_turn == NEVER:
						b.enter_turn = turn + 1
				plan_enemy()
			_check_outcome()
	return ev


func move_now(u: Unit) -> float:
	return super(u) * (int(data.mine["carry_move_pct"]) / 100.0 if u.id == carrier else 1.0)


# --- how it ends -----------------------------------------------------------------------------------------

func everyone_out() -> bool:
	return living(HOUSE).all(func(u): return layout["exit"].has_point(u.cell))


## Anybody left of the gang, here or still to come?
func _gang_left() -> bool:
	return units.any(func(x): return x.side == ENEMY and x.alive and not x.fled)


## Goes home without the goods. Only from the way in.
func call_off() -> bool:
	if outcome != ONGOING or not everyone_out():
		return false
	called_off = true
	outcome = LOST
	return true


func _check_outcome() -> void:
	if outcome != ONGOING:
		return
	if living(HOUSE).is_empty():
		outcome = LOST
	elif taken and (not _gang_left() or carrier >= 0 and everyone_out()):
		outcome = WON


## How each man comes out of it, once it is over: unit id -> {state: "fit", "wounded",
## "injured" or "dead", injury: an entry of mine.json or {}}. Whoever was seen to is safe,
## save for what the harder difficulties do to him; so is whoever was still bleeding when
## no enemy was left. The same mine played the same way always gives the same answer.
func own_fates() -> Dictionary:
	var out := {}
	if outcome == ONGOING:
		return out
	for id in roster:
		var u: Unit = units[id]
		var fate := {"state": "fit", "injury": {}}
		out[id] = fate
		var rng := SimRng.for_shot(seed_value ^ INJURY_SALT, shot_counter * 31 + id)
		if not real.is_empty():
			_real_fate(u, fate, rng)
			continue
		if u.alive:
			continue
		var seen_to := _seen_to(u)
		fate["state"] = "wounded"
		var roll := rng.range_int(100)
		var dies := int(hard["checked_death_pct" if seen_to else "left_death_pct"])
		if roll < dies and not u.perks.get("survives", false):
			fate["state"] = "dead"
		elif seen_to and roll < dies + int(hard["checked_injury_pct"]):
			fate["state"] = "injured"
			var all: Array = data.mine["injuries"]
			fate["injury"] = all[rng.range_int(all.size())]
	return out


func _seen_to(u: Unit) -> bool:
	return u.saved > 0 or bleeding.has(u.id) and outcome == WON and not _gang_left()


## With real wounds: what becomes of a man depends on where he was hit, and he can carry
## a wound home on his own feet.
func _real_fate(u: Unit, fate: Dictionary, rng: SimRng) -> void:
	var rule: Dictionary = real["wounds"]
	var roll := rng.range_int(100)
	if u.alive:
		if u.hurt_arms + u.hurt_legs == 0:
			return
		fate["state"] = "wounded"
		if roll < int(rule["walking_injury_pct"]):
			_maim(fate, rule["parts"]["leg" if u.hurt_legs > 0 else "arm"]["injury"])
		return
	var part: Dictionary = rule["parts"][u.felled_by]
	if u.perks.get("survives", false):
		fate["state"] = "wounded"
	elif dead.has(u.id) or not _seen_to(u) or roll < int(part["dies_pct"]):
		fate["state"] = "dead"
		return
	else:
		fate["state"] = "wounded"
	if rng.range_int(100) < int(part["injury_pct"]):
		_maim(fate, part["injury"])


func _maim(fate: Dictionary, injury: String) -> void:
	for i in data.mine["injuries"]:
		if i["name"] == injury:
			fate["state"] = "injured"
			fate["injury"] = i
