## Prints a turn-by-turn report of auto-played battles, for tuning.
## Usage: godot --headless --path . --script res://tools/balance_report.gd [-- tofrek smart "Officer=3,Sgt Bell=1,Rifle team=5" seed7]
extends SceneTree

const AutoPlayer := preload("res://tools/auto_player.gd")


func _init() -> void:
	var smart := "smart" in OS.get_cmdline_user_args()   # also use overwatch and abilities
	var data := GameData.load_all()
	var key: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "tofrek"
	var s := BattleSim.create(data, key, MapLibrary.for_battle(key, data))
	# "Officer=3,Sgt Bell=1,Rifle team=5" brings that line-up instead of the default, budget or not.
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
				AutoPlayer.run_in(s, u)
			var did: Dictionary = AutoPlayer.play(s, u, smart, true)
			shots += did["shots"]
			hits += did["hits"]
			kills += did["kills"]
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
