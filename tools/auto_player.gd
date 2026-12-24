## A simple computer player for the House, for test battles. It stands its
## ground: shoots the nearest enemy it can see, reloads, and (smart) uses
## abilities, heroic moves and overwatch.
extends RefCounted


## Spends one unit's turn. Returns {shots, hits, kills}.
static func play(s: BattleSim, u: BattleSim.Unit, smart: bool, verbose := false) -> Dictionary:
	var out := {"shots": 0, "hits": 0, "kills": 0}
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
		if s.use_ability(u, "take_cover").is_empty() and u.posture() == BattleSim.STAND:
			s.set_stance(u, BattleSim.KNEEL)      # an AP overwatch could not use
	if smart and s.ability_problem(u, "overwatch") == "":
		s.use_ability(u, "overwatch")
	return out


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
