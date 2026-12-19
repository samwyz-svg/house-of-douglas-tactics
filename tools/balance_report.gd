## Prints a turn-by-turn report of auto-played battles, for tuning.
## Usage: godot --headless --path . --script res://tools/balance_report.gd
extends SceneTree


func _init() -> void:
	var data := GameData.load_all()
	var s := BattleSim.create(data, "village_edge", VillageEdgeMap.build(data))
	while s.outcome == BattleSim.ONGOING and s.turn <= 25:
		var shots := 0
		var hits := 0
		var kills := 0
		for u in s.living(BattleSim.HOUSE):
			var guard := 0
			while u.ap > 0 and guard < 8 and s.outcome == BattleSim.ONGOING:
				guard += 1
				var t: BattleSim.Unit = null
				for e in s.living(BattleSim.ENEMY):
					if s.can_see(u, e) and (t == null or s.distance_m(u, e) < s.distance_m(u, t)):
						t = e
				if u.weapon()["mag"] <= 0:
					if s.reload(u).is_empty():
						break
				elif t != null and u.ap >= s.shot_ap(u):
					for e in s.shoot(u, t):
						if e["t"] == "shot": shots += 1
						if e["t"] == "hit": hits += 1
						if e["t"] == "death": kills += 1
				else:
					break
		var ev := s.end_turn()
		var eh := 0
		var es := 0
		var em := 0
		for e in ev:
			if e["t"] == "shot": es += 1
			if e["t"] == "melee": em += 1
			if e["t"] == "hit" and s.units[e["id"]].side == BattleSim.HOUSE: eh += 1
		var hp := []
		for u in s.units:
			if u.side == BattleSim.HOUSE: hp.append(u.hp)
		var nearest := 999.0
		for e in s.living(BattleSim.ENEMY):
			for h in s.living(BattleSim.HOUSE):
				nearest = minf(nearest, s.distance_m(e, h))
		print("turn %d: House %d rounds, %d hits, %d kills | enemy %d shots, %d strikes, %d wounds | House hp %s | enemies %d | nearest %.0f m | broken %s" % [
			s.turn - 1, shots, hits, kills, es, em, eh, hp, s.living(BattleSim.ENEMY).size(), nearest, s.bands.map(func(b): return b.broken)])
	print("outcome ", s.outcome)
	quit()
