## Enemy turn v1: simple rules per band, the same every time for the same state.
## - Spear mobs and the leader advance on the House; within two moves they
##   charge (double move, all AP) and strike on contact.
## - Rifle mobs and marksmen stand and fire a volley when they can see a House
##   unit in range, reloading as needed; otherwise they advance.
## - Riders gallop straight at the nearest House unit and strike.
## - A band that has just stepped onto the map does not charge that turn.
## - A man stepping into view of a House unit on overwatch is shot at there. If
##   he is killed or pinned he goes no further.
## - Suppressed men advance but do not charge; pinned men do nothing.
## - A broken band runs for the north edge and leaves the map.
## Every member is still a separate body that bullets can hit.
class_name EnemyAI
extends RefCounted

var sim: BattleSim
# One band's step, in the order it is played back: moves up to the point where
# overwatch opens up, that fire, then the rest.
var _pre: Array = []
var _reaction: Array = []
var _post: Array = []
var _occupied := {}      # cell index -> unit id


func _init(s: BattleSim) -> void:
	sim = s


func run() -> Array:
	var events: Array = []
	for u in sim.units:
		if u.active():
			_occupied[sim.walk.idx(u.cell)] = u.id
	var house: Array = sim.living(BattleSim.HOUSE)
	if house.is_empty():
		return events
	var field := _field_to_house(house)
	var flee := _field_to_north()
	for b in sim.bands:
		if sim.band_alive(b) == 0:
			continue
		_pre = []
		_reaction = []
		_post = []
		for id in b.members:
			var u: BattleSim.Unit = sim.units[id]
			if not u.active() or u.ap <= 0:
				continue
			if b.broken:
				_post.append_array(_flee(u, flee))
			else:
				_post.append_array(_act(u, b, field))
			if sim.living(BattleSim.HOUSE).is_empty():
				break
		events.append_array(_pre)
		if not _reaction.is_empty():
			events.append_array(_reaction)
			events.append({"t": "group"})
		events.append_array(_post)
		events.append_array(_summary(b, _reaction + _post))
		events.append_array(sim._check_morale())
		events.append({"t": "group"})
		if sim.living(BattleSim.HOUSE).is_empty():
			break
	return events


func _act(u: BattleSim.Unit, b: BattleSim.Band, field: Dictionary) -> Array:
	var ev: Array = []
	# Already in contact: strike twice.
	var foe := _foe_in_reach(u)
	if foe != null:
		for i in 2:
			if foe == null or u.ap <= 0:
				break
			ev.append_array(sim.melee_attack(u, foe))
			foe = _foe_in_reach(u)
		return ev
	var shooter := not u.weapons.is_empty() and b.kind != "riders"
	if shooter:
		var target := _visible_target(u)
		if target != null:
			var e: Dictionary = u.weapon()
			if e["mag"] <= 0:
				var cost := sim.reload_ap(u)
				if cost + sim.shot_ap(u) > u.ap:
					cost = 0
				u.ap -= cost
				e["mag"] = e["mag_max"] if cost > 0 else e["mag"]
			if e["mag"] > 0 and u.ap >= sim.shot_ap(u):
				ev.append_array(_shoot(u, target))
				return ev
	# Advance or charge.
	var dist: PackedInt32Array = field["dist"]
	var here: int = dist[sim.walk.idx(u.cell)]
	var budget := u.ap * sim.leg_cost(u)
	var fresh := b.enter_turn == sim.turn      # a band just out of the scrub forms up first
	var charging := not fresh and not u.held_back and (b.kind == "riders" or (u.weapons.is_empty() and here <= budget * 2))
	if charging and b.kind != "riders":
		budget *= 2
	var path := _step_down(u, dist, budget)
	if path.size() > 1:
		ev.append_array(_advance(u, path))
	u.ap = 0
	if not u.active() or sim.suppression_level(u) == BattleSim.PINNED:
		return ev
	foe = _foe_in_reach(u)
	if foe != null and charging:
		u.ap = 1
		ev.append_array(sim.melee_attack(u, foe))
	return ev


## Walks the path, drawing overwatch fire at the first step where someone can
## shoot. Returns the events that come after that fire.
func _advance(u: BattleSim.Unit, path: Array) -> Array:
	for i in range(1, path.size()):
		_move(u, [path[i]])
		var fire := sim.react_to(u)
		if fire.is_empty():
			continue
		_pre.append({"t": "move", "id": u.id, "path": path.slice(0, i + 1)})
		_reaction.append_array(fire.filter(func(e): return e["t"] != "log" or e["text"].ends_with("!")))
		if not u.alive:
			_occupied.erase(sim.walk.idx(u.cell))
			return []
		if sim.suppression_level(u) == BattleSim.PINNED or i == path.size() - 1:
			return []
		_move(u, path)
		return [{"t": "move", "id": u.id, "path": path.slice(i)}]
	_pre.append({"t": "move", "id": u.id, "path": path})
	return []


## Panicked horses bolt for the north edge (toward the coast, as the real
## transport animals did), weaving round anything in the way, and leave the map.
func stampede() -> Array:
	for u in sim.units:
		if u.active():
			_occupied[sim.walk.idx(u.cell)] = u.id
	var flee := _field_to_north()
	var ev: Array = []
	for u in sim.living(BattleSim.NEUTRAL):
		ev.append_array(_flee(u, flee, u.move_m * 10.0))
	return ev


func _summary(b: BattleSim.Band, ev: Array) -> Array:
	var shots := 0
	var hits := 0
	var strikes := 0
	var downs := 0
	var watch_rounds := 0
	var watch_kills := 0
	for e in ev:
		match e["t"]:
			"shot":
				if sim.units[e["id"]].side == BattleSim.HOUSE:
					watch_rounds += 1
				else:
					shots += 1
			"melee":
				strikes += 1
			"hit":
				if sim.units[e["id"]].side == BattleSim.HOUSE:
					hits += 1
			"death":
				if sim.units[e["id"]].side == BattleSim.HOUSE:
					downs += 1
				else:
					watch_kills += 1
	var out: Array = []
	if watch_rounds > 0:
		out.append({"t": "log", "text": "Overwatch opens up on %s: %d down." % [b.name, watch_kills]})
	if shots > 0:
		out.append({"t": "log", "text": "%s fires %d shots." % [b.name, shots]})
	if strikes > 0:
		out.append({"t": "log", "text": "%s strikes %d time%s in close combat." % [b.name, strikes, "" if strikes == 1 else "s"]})
	if hits > 0:
		out.append({"t": "log", "text": "The House takes %d wound%s." % [hits, "" if hits == 1 else "s"]})
	return out


func _shoot(u: BattleSim.Unit, target: BattleSim.Unit) -> Array:
	# The sim's shoot() requires it to be this side's turn; it is.
	var ev := sim.shoot(u, target)
	# Shots can destroy walls: occupancy stays valid, the field is rebuilt next turn.
	return ev.filter(func(e): return e["t"] != "log")


func _flee(u: BattleSim.Unit, flee: Dictionary, budget := -1.0) -> Array:
	var dist: PackedInt32Array = flee["dist"]
	var path := _step_down(u, dist, int(budget) if budget >= 0.0 else u.ap * sim.leg_cost(u))
	var ev: Array = []
	if path.size() > 1:
		_move(u, path)
		ev.append({"t": "move", "id": u.id, "path": path})
	u.ap = 0
	if u.cell.y <= 1:
		u.fled = true
		_occupied.erase(sim.walk.idx(u.cell))
		ev.append({"t": "fled", "id": u.id})
	return ev


func _move(u: BattleSim.Unit, path: Array) -> void:
	_occupied.erase(sim.walk.idx(u.cell))
	u.cell = path[-1]
	_occupied[sim.walk.idx(u.cell)] = u.id
	sim._update_crouch(u)


## Greedy walk downhill on a distance field, avoiding occupied cells.
func _step_down(u: BattleSim.Unit, dist: PackedInt32Array, budget: int) -> Array:
	var path: Array = [u.cell]
	var c := u.cell
	var spent := 0
	var walk := sim.walk
	while true:
		var here: int = dist[walk.idx(c)]
		if here == 0:
			break
		var best := Vector2i(-1, -1)
		var best_d := here
		var best_cost := 0
		for d in WalkGrid.DIRS:
			var nb: Vector2i = c + d
			if not walk.in_bounds(nb):
				continue
			var j := walk.idx(nb)
			if _occupied.has(j) or dist[j] >= best_d:
				continue
			var e := walk.edge_cost(c, nb)
			if e < 0:
				continue
			best = nb
			best_d = dist[j]
			best_cost = e
		if best.x < 0 or spent + best_cost > budget:
			break
		spent += best_cost
		c = best
		path.append(c)
		if u.side == BattleSim.ENEMY and _foe_in_reach_at(u, c):
			break
	return path


func _field_to_house(house: Array) -> Dictionary:
	var sources: Array = []
	var blocked := {}
	for h in house:
		blocked[sim.walk.idx(h.cell)] = true
	for h in house:
		for d in WalkGrid.DIRS:
			var c: Vector2i = h.cell + d
			if sim.walk.walkable(c) and not blocked.has(sim.walk.idx(c)):
				sources.append(c)
	return sim.walk.search(sources, WalkGrid.INF - 1, blocked)


func _field_to_north() -> Dictionary:
	var sources: Array = []
	for x in sim.walk.w:
		if sim.walk.walkable(Vector2i(x, 0)):
			sources.append(Vector2i(x, 0))
	return sim.walk.search(sources, WalkGrid.INF - 1, {})


func _foe_in_reach(u: BattleSim.Unit) -> BattleSim.Unit:
	var best: BattleSim.Unit = null
	for h in sim.living(BattleSim.HOUSE):
		if sim.in_reach(u, h) and (best == null or h.hp < best.hp):
			best = h
	return best


func _foe_in_reach_at(u: BattleSim.Unit, c: Vector2i) -> bool:
	var reach := 1.5 if u.melee.is_empty() else float(u.melee["reach_m"]) + 0.5
	for h in sim.living(BattleSim.HOUSE):
		if Vector2(h.cell - c).length() <= reach:
			return true
	return false


func _visible_target(u: BattleSim.Unit) -> BattleSim.Unit:
	var e: Dictionary = u.weapon()
	var range_m := float(e["w"].get("effective_range_m", 300))
	var best: BattleSim.Unit = null
	var best_d := INF
	for h in sim.living(BattleSim.HOUSE):
		var d := sim.distance_m(u, h)
		if d <= range_m and d < best_d and sim.can_see(u, h):
			best = h
			best_d = d
	return best
