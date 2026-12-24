## A simple computer player for the House, for test battles. It stands its
## ground: shoots the nearest enemy it can see, reloads, and (smart) uses
## abilities, heroic moves and overwatch.
extends RefCounted


## Spends one unit's turn. Returns {shots, hits, kills}.
static func play(s: BattleSim, u: BattleSim.Unit, smart: bool, verbose := false) -> Dictionary:
	var out := {"shots": 0, "hits": 0, "kills": 0}
	if not u.melee.is_empty():
		_fence(s, u, smart, out)
	var guard := 0
	while u.ap > 0 and guard < 8 and s.outcome == BattleSim.ONGOING:
		guard += 1
		var t: BattleSim.Unit = null
		for e in s.living(BattleSim.ENEMY):
			if (t == null or s.distance_m(u, e) < s.distance_m(u, t)) and s.can_see(u, e) and s.friend_in_line(u, e) == null:
				t = e
		if smart and t != null and u.heroic != "" and s.ability_target_problem(u, u.heroic, t) == "" and not s.use_ability(u, u.heroic, t).is_empty():
			if verbose:
				print("heroic %s on turn %d" % [u.heroic, s.turn])
		elif u.weapon()["mag"] <= 0:
			if s.reload(u).is_empty():
				break
		elif smart and t != null and u.abilities.has("stopping_blast") and not s.use_ability(u, "stopping_blast", t).is_empty():
			pass
		elif smart and t != null and u.key == "rifle_team" and not s.use_ability(u, "rapid_volley", t).is_empty():
			pass
		elif smart and t != null and u.key == "fire_team" and not s.use_ability(u, "suppress", t).is_empty():
			pass
		elif smart and t != null and u.abilities.has("hold_line") and s.distance_m(u, t) < 10.0 and not s.use_ability(u, "hold_line").is_empty():
			pass
		elif t != null and u.ap >= s.shot_ap(u):
			for e in s.shoot(u, t):
				if e["t"] == "shot": out["shots"] += 1
				if e["t"] == "hit": out["hits"] += 1
				if e["t"] == "death": out["kills"] += 1
		else:
			break
	if smart and u.weapon()["mag"] * 2 < u.weapon()["mag_max"]:
		s.reload(u)
	if smart and u.ap % 2 == 1:
		s.use_ability(u, "take_cover")             # an AP overwatch could not use
	if smart and s.ability_problem(u, "overwatch") == "":
		s.use_ability(u, "overwatch")
	return out


## The swordsman: cuts down whoever is in reach, and steps up to a man standing
## within half a move. He does not run out to meet a band.
static func _fence(s: BattleSim, u: BattleSim.Unit, smart: bool, out: Dictionary) -> void:
	for i in 8:
		if s.outcome != BattleSim.ONGOING or not u.active():
			return
		var near := s.foes_in_reach(u)
		if smart and near.size() >= 2 and not s.use_ability(u, u.heroic).is_empty():
			continue
		if not near.is_empty():
			var ev := s.strike(u, near[0])
			if ev.is_empty():
				return
			out["kills"] += ev.filter(func(e): return e["t"] == "death").size()
			continue
		if u.ap < 2:
			return
		if smart and s.living(BattleSim.ENEMY).any(func(e): return s.distance_m(u, e) < 10.0):
			s.use_ability(u, "headlong")
		var r: Dictionary = s.reachable(u)
		var best := u.cell
		var least := 999
		for e in s.living(BattleSim.ENEMY):
			if s.distance_m(u, e) > 10.0:
				continue
			for d in WalkGrid.DIRS:
				var c: Vector2i = e.cell + d
				var cost: int = s.move_ap(u, r, c) if s.walk.walkable(c) else -1
				if cost > 0 and cost < least and cost < u.ap + u.free_move_ap and s.unit_at(c) == null:
					least = cost
					best = c
		if best == u.cell or s.move_to(u, best).is_empty():
			return


## Tofrek: a team caught outside the redoubt runs back in.
static func run_in(s: BattleSim, u: BattleSim.Unit) -> void:
	var r: Dictionary = s.reachable(u)
	var best: Vector2i = u.cell
	for dz in range(-6, 7):
		for dx in range(0, 20):
			var c: Vector2i = Vector2i(24 + dx % 6, u.cell.y + dz)
			var cost: int = s.move_ap(u, r, c)
			if cost > 0 and cost <= u.ap and (best == u.cell or c.x > best.x):
				best = c
	if best != u.cell:
		s.move_to(u, best)
