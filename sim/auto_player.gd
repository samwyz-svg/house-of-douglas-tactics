## A simple computer player for the House, for test battles and auto battles. It stands its
## ground: shoots the nearest enemy it can see, reloads, and (smart) uses
## abilities, heroic moves and overwatch.
extends RefCounted


## Spends one unit's turn. Returns {shots, hits, kills}.
static func play(s: BattleSim, u: BattleSim.Unit, smart: bool, verbose := false) -> Dictionary:
	var out := {"shots": 0, "hits": 0, "kills": 0}
	if u.axes > 0:
		_axes(s, u, smart, out)
	elif not u.melee.is_empty():
		_fence(s, u, smart, out)
	var guard := 0
	if u.dressings > 0:
		_tend(s, u)
	while u.ap > 0 and guard < 8 and s.outcome == BattleSim.ONGOING:
		guard += 1
		var t: BattleSim.Unit = null
		for e in s.living(BattleSim.ENEMY):
			if (t == null or s.distance_m(u, e) < s.distance_m(u, t)) and s.can_see(u, e) and s.friend_in_line(u, e) == null:
				t = e
		if smart and t != null and u.heroic != "" and s.ability_target_problem(u, u.heroic, t) == "" and not s.use_ability(u, u.heroic, t).is_empty():
			if verbose:
				print("heroic %s on turn %d" % [u.heroic, s.turn])
		elif smart and _pistol(s, u, out):
			pass
		elif u.weapon()["mag"] <= 0:
			if s.reload(u).is_empty():
				break
		elif smart and t != null and (u.ap - 1) / s.shot_ap(u) == u.ap / s.shot_ap(u) and not s.use_ability(u, "aim").is_empty():
			pass                      # an AP that would not buy another shot
		elif smart and t != null and u.abilities.has("pepper_balls") and s._in_front(u, t, 15.0, 25.0).size() >= 3 and not s.use_ability(u, "pepper_balls", t).is_empty():
			pass
		elif smart and t != null and u.abilities.has("birdshot") and s._in_front(u, t, 8.0, 12.0).size() >= 3 and not s.use_ability(u, "birdshot", t).is_empty():
			pass
		elif smart and t != null and u.abilities.has("stopping_blast") and not s.use_ability(u, "stopping_blast", t).is_empty():
			pass
		elif smart and t != null and u.abilities.has("burst") and not s.use_ability(u, "burst", t).is_empty():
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
		if s.use_ability(u, "take_cover").is_empty():      # an AP overwatch could not use
			if u.posture() == BattleSim.STAND:
				s.set_stance(u, BattleSim.KNEEL)
			else:
				s.use_ability(u, "aim")
	if smart and s.ability_problem(u, "overwatch") == "":
		s.use_ability(u, "overwatch")
	return out


## The scouts: strike whoever is in reach, and throw what they can spare at men about to be.
static func _axes(s: BattleSim, u: BattleSim.Unit, smart: bool, out: Dictionary) -> void:
	for i in 4:
		if s.outcome != BattleSim.ONGOING or not u.active():
			return
		var near := s.foes_in_reach(u)
		var ev: Array = []
		if not near.is_empty():
			ev = s.strike(u, near[0])
		elif smart and u.axes > 1:
			var foes := s.living(BattleSim.ENEMY).filter(func(e): return s.distance_m(u, e) <= 8.0 and s.friend_in_line(u, e) == null)
			foes.sort_custom(func(a, b): return s.distance_m(u, a) < s.distance_m(u, b))
			if not foes.is_empty():
				ev = s.use_ability(u, "throw_axe", foes[0])
		if ev.is_empty():
			return
		out["kills"] += ev.filter(func(e): return e["t"] == "death").size()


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


## Fires the pistol where the gun in hand can't fire: it is empty, blocked by a
## comrade, or needs more AP than is left. False if there is no call for it.
static func _pistol(s: BattleSim, u: BattleSim.Unit, out: Dictionary) -> bool:
	var i := u.weapons.size() - 1
	if i == 0 or not u.has_sidearm(i):
		return false
	var gun := u.wi
	var foes := s.living(BattleSim.ENEMY).filter(func(e): return s.distance_m(u, e) <= 12.0)
	foes.sort_custom(func(a, b): return s.distance_m(u, a) < s.distance_m(u, b))
	if u.weapon()["mag"] > 0 and u.ap >= s.shot_ap(u) and foes.any(func(e): return s.can_see(u, e) and s.friend_in_line(u, e) == null):
		return false
	u.wi = i
	for e in foes:
		if s.can_see(u, e) and s.friend_in_line(u, e) == null:
			var ev := s.shoot(u, e)
			out["shots"] += ev.filter(func(x): return x["t"] == "shot").size()
			out["hits"] += ev.filter(func(x): return x["t"] == "hit").size()
			out["kills"] += ev.filter(func(x): return x["t"] == "death").size()
			u.wi = gun
			return not ev.is_empty()
	u.wi = gun
	return false


## The medic goes to the nearest man he can help and still have 2 AP for, and helps.
static func _tend(s: BattleSim, u: BattleSim.Unit) -> void:
	for round in 2:
		var r := s.reachable(u)
		var best := {}
		for x in s.units:
			if x.side != BattleSim.HOUSE or x.waiting:
				continue
			var key := "save_life" if x.men_down() > 0 else "patch_up"
			if s.ability_problem(u, key) != "" or (key == "patch_up" and s._mendable(x) < 40):
				continue
			for dz in range(-1, 2):
				for dx in range(-1, 2):
					var c: Vector2i = x.cell + Vector2i(dx, dz)
					var cost := 0 if c == u.cell else s.move_ap(u, r, c) if s.walk.walkable(c) else -1
					if cost >= 0 and cost + 2 <= u.ap and (best.is_empty() or cost < best["cost"]):
						best = {"cost": cost, "cell": c, "key": key, "who": x}
		if best.is_empty():
			return
		if best["cost"] > 0:
			s.move_to(u, best["cell"])
		if s.use_ability(u, best["key"], best["who"]).is_empty():
			return
