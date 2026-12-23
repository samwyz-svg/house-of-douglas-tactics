## Prints a turn-by-turn report of auto-played battles, for tuning.
## Usage: godot --headless --path . --script res://tools/balance_report.gd [-- tofrek smart "Officer=3,Rifle team=5" seed7]
extends SceneTree


func _init() -> void:
	var smart := "smart" in OS.get_cmdline_user_args()   # also use overwatch and abilities
	var data := GameData.load_all()
	var key: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "tofrek"
	var s := BattleSim.create(data, key, MapLibrary.for_battle(key, data))
	# "Officer=3,Rifle team=5" brings that line-up instead of the default, budget or not.
	for a in OS.get_cmdline_user_args():
		if a.contains("="):
			var picks := {}
			for part in a.split(","):
				for id in s.roster:
					if s.units[id].name == part.get_slice("=", 0):
						picks[id] = int(part.get_slice("=", 1))
			s.budget = 0
			print("cost ", s.lineup_cost(picks))
			s.set_lineup(picks)
		elif a.begins_with("seed"):
			s.seed_value = int(a.trim_prefix("seed"))
	s.start_battle()      # keep the scripted start positions
	while s.outcome == BattleSim.ONGOING and s.turn <= 25:
		var shots := 0
		var hits := 0
		var kills := 0
		for u in s.living(BattleSim.HOUSE):
			# Teams caught outside the Tofrek redoubt run back in first.
			if key == "tofrek" and u.cell.x < 23:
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
			var guard := 0
			while u.ap > 0 and guard < 8 and s.outcome == BattleSim.ONGOING:
				guard += 1
				var t: BattleSim.Unit = null
				for e in s.living(BattleSim.ENEMY):
					if s.can_see(u, e) and s.friend_in_line(u, e) == null and (t == null or s.distance_m(u, e) < s.distance_m(u, t)):
						t = e
				if smart and t != null and u.heroic != "" and s.ability_target_problem(u, u.heroic, t) == "" and not s.use_ability(u, u.heroic, t).is_empty():
					print("heroic %s on turn %d" % [u.heroic, s.turn])
				elif u.weapon()["mag"] <= 0:
					if s.reload(u).is_empty():
						break
				elif smart and t != null and u.key == "spats_team" and not s.use_ability(u, "stopping_blast", t).is_empty():
					pass
				elif smart and t != null and u.key == "rifle_team" and not s.use_ability(u, "rapid_volley", t).is_empty():
					pass
				elif smart and t != null and u.key == "fire_team" and not s.use_ability(u, "suppress", t).is_empty():
					pass
				elif smart and t != null and u.key == "hero_rifleman" and s.distance_m(u, t) < 10.0 and not s.use_ability(u, "hold_line").is_empty():
					pass
				elif t != null and u.ap >= s.shot_ap(u):
					for e in s.shoot(u, t):
						if e["t"] == "shot": shots += 1
						if e["t"] == "hit": hits += 1
						if e["t"] == "death": kills += 1
				else:
					break
			if smart and u.weapon()["mag"] * 2 < u.weapon()["mag_max"]:
				s.reload(u)
			if smart and s.ability_problem(u, "overwatch") == "":
				s.use_ability(u, "overwatch")
		var ev := s.end_turn()
		var eh := 0
		var es := 0
		var em := 0
		var watch_shots := 0
		var watch_kills := 0
		for e in ev:
			if e["t"] == "shot":
				if s.units[e["id"]].side == BattleSim.HOUSE: watch_shots += 1
				else: es += 1
			if e["t"] == "death" and s.units[e["id"]].side == BattleSim.ENEMY: watch_kills += 1
			if e["t"] == "melee": em += 1
			if e["t"] == "hit" and s.units[e["id"]].side == BattleSim.HOUSE: eh += 1
		var hp := []
		for u in s.units:
			if u.side == BattleSim.HOUSE: hp.append(u.hp)
		var nearest := 999.0
		for e in s.living(BattleSim.ENEMY):
			for h in s.living(BattleSim.HOUSE):
				nearest = minf(nearest, s.distance_m(e, h))
		print("turn %d: House %d rounds, %d hits, %d kills, overwatch %d rounds %d kills | enemy %d shots, %d strikes, %d wounds | House hp %s | enemies %d | nearest %.0f m | broken %s" % [
			s.turn - 1, shots, hits, kills, watch_shots, watch_kills, es, em, eh, hp, s.living(BattleSim.ENEMY).size(), nearest, s.bands.map(func(b): return b.broken)])
	var men := 0
	var lost := 0
	for u in s.units:
		if u.side == BattleSim.HOUSE and not u.waiting:
			men += u.members
			lost += u.members - u.standing()
	print("outcome %d on turn %d, men lost %d of %d" % [s.outcome, s.turn, lost, men])
	quit()
