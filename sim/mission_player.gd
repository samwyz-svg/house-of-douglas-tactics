## A simple computer player that goes after what a mission asks for, for test battles and auto battles.
## It shoots at what it can see and walks toward the goal when it sees nothing worth it.
## It uses no feints and no ground, so a person should do rather better.
extends RefCounted

const AutoPlayer := preload("res://sim/auto_player.gd")


## Plays one House turn.
static func play_turn(s: BattleSim) -> void:
	var kind := s.goal.kind if s.goal != null else ""
	var units := s.living(BattleSim.HOUSE)
	if kind == "scout":
		_scout(s, units)
		return
	for u in units:
		if not u.active() or s.outcome != BattleSim.ONGOING:
			continue
		if u.bound:
			continue
		if u.kind == "civilian":
			if s.turn >= 2:
				_go(s, u, _cells(s, s.goal.exit), u.ap)
			continue
		if kind == "" or kind == "guard" or u.kind == "guest":
			AutoPlayer.play(s, u, true)
			continue
		if s.ability_problem(u, "set_fire") == "":
			s.use_ability(u, "set_fire")
		_attack(s, u, _wanted(s, u, kind))


## Puts the best shots on the fixed guns before the battle.
static func man_guns(s: BattleSim) -> void:
	var free := s.living(BattleSim.HOUSE).filter(func(u): return u.key in ["rifle_team", "fire_team", "spats_team", "nco_bell", "nco_pike", "hero_marksman"])
	free.reverse()
	for gun in s.guns:
		if gun.band < 0 and not free.is_empty():
			s.deploy_place(free.pop_back(), gun.cell)


static func _cells(s: BattleSim, r: Rect2i) -> Array:
	var out: Array = []
	for z in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if s.walk.walkable(Vector2i(x, z)):
				out.append(Vector2i(x, z))
	return out


static func _wanted(s: BattleSim, u: BattleSim.Unit, kind: String) -> Array:
	match kind:
		"fetch":
			var bound := s.units.filter(func(x): return x.active() and x.bound)
			if not bound.is_empty():
				return _cells(s, Rect2i(bound[0].cell - Vector2i.ONE, Vector2i(3, 3)))
			return _cells(s, s.goal.exit.grow(16))
		"sack":                                                  # half of them to the pen, half to the stores
			var held := s.units.filter(func(x): return x.active() and x.bound)
			var left := range(s.goal.stores.size()).filter(func(n): return not s.goal.burnt[n])
			var enough: bool = s.goal.burnt.count(true) >= int(s.goal.def["burn"])
			if not held.is_empty() and (u.id % 2 == 0 or enough):
				return _cells(s, Rect2i(held[0].cell - Vector2i.ONE, Vector2i(3, 3)))
			if enough:
				return _cells(s, s.goal.exit.grow(16))
			left.sort_custom(func(a, b): return Vector2(s.goal.stores[a] - u.cell).length() < Vector2(s.goal.stores[b] - u.cell).length())
			return _cells(s, Rect2i(s.goal.stores[left[0]] - Vector2i.ONE, Vector2i(4, 4)))
		"kill":
			return [s.units[s.bands[int(s.goal.def["band"])].leader].cell]
		"clear":
			var best := -1
			for n in s.goal.zones.size():
				if not s.goal.done[n] and (best < 0 or Vector2(s.goal.spot(n) - u.cell).length() < Vector2(s.goal.spot(best) - u.cell).length()):
					best = n
			return _cells(s, s.goal.zones[maxi(best, 0)])
	return _cells(s, s.goal.zones[0])


## Walks at most ap points' worth toward the cells.
## shy: keeping this far from every enemy, if it can.
static func _go(s: BattleSim, u: BattleSim.Unit, to: Array, ap: int, shy := 0.0) -> bool:
	if to.is_empty() or ap <= 0:
		return false
	var dist: PackedInt32Array = s.walk.distances_to(to)
	var r := s.reachable(u)
	var best := u.cell
	var foes := s.living(BattleSim.ENEMY)
	var worth := func(c: Vector2i) -> float:
		var fear := 0.0
		if shy > 0.0:
			for e in foes:
				fear = maxf(fear, shy - Vector2(e.cell - c).length())
		return dist[s.walk.idx(c)] + fear * 60.0
	var least: float = worth.call(best)
	for i in r["dist"].size():
		var c := Vector2i(i % s.walk.w, i / s.walk.w)
		if r["dist"][i] < WalkGrid.INF and (shy > 0.0 or dist[i] < least) and worth.call(c) < least:
			var cost := s.move_ap(u, r, c)
			if cost > 0 and cost <= ap and s.unit_at(c) == null:
				best = c
				least = worth.call(c)
	return best != u.cell and not s.move_to(u, best).is_empty()


static func _bomb(s: BattleSim, u: BattleSim.Unit) -> bool:
	for key in ["bundle", "grenade", "dynamite"]:
		if not u.abilities.has(key) or s.ability_problem(u, key) != "":
			continue
		var best := Vector2i(-1, -1)
		var most := 1
		for e in s.living(BattleSim.ENEMY):
			if s.throw_problem(u, key, e.cell) != "" or not s.can_see(u, e):
				continue
			var hit := s.in_blast(key, e.cell)
			if hit.any(func(x): return x.side == BattleSim.HOUSE):
				continue
			if hit.size() > most:
				most = hit.size()
				best = e.cell
		if best.x >= 0:
			return not s.throw_at(u, key, best).is_empty()
	return false


static func _attack(s: BattleSim, u: BattleSim.Unit, to: Array) -> void:
	while u.active() and u.ap > 0 and _bomb(s, u):
		pass
	if not u.active() or s.outcome != BattleSim.ONGOING:
		return
	var seen := s.living(BattleSim.ENEMY).filter(func(e): return s.distance_m(u, e) < 45.0 and s.can_see(u, e))
	var close := seen.any(func(e): return s.distance_m(u, e) < 14.0)
	if seen.is_empty():
		_go(s, u, to, maxi(1, u.ap - 1))
	elif not close and (u.id + s.turn) % 2 == 0:          # by turns, half of them move up
		_go(s, u, to, 2)
	if u.active() and s.outcome == BattleSim.ONGOING and u.ap > 0:
		AutoPlayer.play(s, u, true)


## Everyone creeps from bush to bush to the next thing to look at, then home. No shooting
## before the alarm.
static func _scout(s: BattleSim, units: Array) -> void:
	var left := range(s.goal.zones.size()).filter(func(n): return not s.goal.done[n])
	for i in units.size():
		var u: BattleSim.Unit = units[i]
		if not u.active() or s.outcome != BattleSim.ONGOING:
			continue
		if s.alarm_turn >= 0 and i > 0 and s.living(BattleSim.ENEMY).any(func(e): return s.distance_m(u, e) < 25.0 and s.can_see(u, e)):
			AutoPlayer.play(s, u, true)
			continue
		if left.is_empty():
			_go(s, u, _cells(s, s.goal.exit), u.ap)
		else:
			_go(s, u, _cells(s, s.goal.zones[left[i % left.size()]]), u.ap, 15.0)
