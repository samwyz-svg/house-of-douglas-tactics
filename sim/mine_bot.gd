## A simple computer player for the old mine, for tests and balance runs: keeps together,
## shoots what it sees, sees to whoever is bleeding, fetches the strongbox and walks out.
## It knows the way but never blows a wall in or brings a roof down, so a player has more to win with.
extends RefCounted

const AutoPlayer := preload("res://sim/auto_player.gd")


## A party to go in with outside any campaign: [{unit, name}], the sergeant first.
static func party(d: GameData) -> Array:
	var out: Array = []
	for key in ["nco_bell", "engineer", "medic", "pit_rifleman", "pit_rifleman", "pit_shotgun"]:
		out.append({"unit": key, "name": "%s %d" % [d.units[key]["name"], out.size() + 1]})
	return out


## One whole game, at most this many turns. Returns the sim.
static func play(d: GameData, number: int, level: String, turns := 50) -> MineSim:
	var made := MineSim.prepare(d, {"map": number, "party": party(d), "difficulty": level})
	var s := MineSim.open(d, made["grid"], made["layout"])
	while s.outcome == BattleSim.ONGOING and s.turn <= turns:
		turn(s)
		s.end_turn()
	return s


## The mine a campaign has signed for, played out and ready for Campaign.finish.
static func contract(c: Campaign, d: GameData, turns := 45) -> MineSim:
	var o := c.mine_options()
	var made := MineSim.prepare(d, o)
	var s := MineSim.open(d, made["grid"], made["layout"])
	c.send_down(s, o["party"])
	while s.outcome == BattleSim.ONGOING and s.turn <= turns:
		turn(s)
		s.end_turn()
	return s


static func turn(s: MineSim) -> void:
	var goal: Array = [s.layout["exit"].get_center()] if s.taken and s.carrier >= 0 else []
	if goal.is_empty():
		for d in WalkGrid.DIRS.slice(0, 4):
			if s.walk.walkable(s.goods_cell + d):
				goal.append(s.goods_cell + d)
	var far := s.walk.distances_to(goal)
	var men := s.living(BattleSim.HOUSE)
	men.sort_custom(func(a, b): return far[s.walk.idx(a.cell)] < far[s.walk.idx(b.cell)])
	for u in men:
		if not u.active() or s.outcome != BattleSim.ONGOING:
			continue
		_tend(s, u)
		if not s.taken or s.carrier < 0:
			s.use_ability(u, "take_goods")
		for step in 3:
			if not u.active() or s.outcome != BattleSim.ONGOING or u.ap <= 0:
				break
			var foes := s.living(BattleSim.ENEMY).filter(func(e): return s.can_see(u, e))
			if not foes.is_empty():
				_grenade(s, u, foes)
				AutoPlayer.play(s, u, true)
				break
			if u.weapon()["mag"] * 2 < u.weapon()["mag_max"] and not s.reload(u).is_empty():
				continue
			if not _forward(s, u, far, u.ap if s.taken else u.ap - 2):
				break
		if u.active() and u.ap >= 2:
			s.use_ability(u, "overwatch")


static func _forward(s: MineSim, u: BattleSim.Unit, far: PackedInt32Array, ap: int) -> bool:
	if ap <= 0:
		return false
	# Nobody runs more than a few metres ahead of the third man.
	var others: Array = s.living(BattleSim.HOUSE).filter(func(x): return x != u).map(func(x): return far[s.walk.idx(x.cell)])
	others.sort()
	var least: int = 0 if others.size() < 2 or s.taken else others[1] - 60
	var r := s.reachable(u)
	var best := u.cell
	var best_d := far[s.walk.idx(u.cell)]
	for i in r["dist"].size():
		if r["dist"][i] < WalkGrid.INF and far[i] < best_d and far[i] >= least:
			var c := s.walk.cell_of(i)
			var cost := s.move_ap(u, r, c)
			if cost > 0 and cost <= ap and s.unit_at(c) == null:
				best = c
				best_d = far[i]
	return best != u.cell and not s.move_to(u, best).is_empty()


static func _tend(s: MineSim, u: BattleSim.Unit) -> void:
	for id in s.bleeding.keys():
		var x: BattleSim.Unit = s.units[id]
		var near := s.living(BattleSim.HOUSE).all(func(o): return s.distance_m(o, x) >= s.distance_m(u, x) or o.ap < 2)
		if not near:
			continue
		var r := s.reachable(u)
		var best := u.cell
		var least := 0 if s.distance_m(u, x) <= 1.5 else 99
		for d in WalkGrid.DIRS + [Vector2i.ZERO]:
			var c: Vector2i = x.cell + d
			var cost := s.move_ap(u, r, c) if s.walk.walkable(c) else -1
			if cost > 0 and cost < least and s.unit_at(c) == null:
				best = c
				least = cost
		if best != u.cell:
			s.move_to(u, best)
		s.use_ability(u, "check_on", x)


static func _grenade(s: MineSim, u: BattleSim.Unit, foes: Array) -> void:
	if u.grenades <= 0:
		return
	for e in foes:
		var caught := s.in_blast("grenade", e.cell)
		if caught.size() >= 2 and caught.all(func(x): return x.side == BattleSim.ENEMY):
			s.throw_at(u, "grenade", e.cell)
			return
