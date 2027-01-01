## Plays generated points battles with the simple computer player, one line per
## battle, for checking the map generator and tuning enemy points.
## Usage: godot --headless --path . --script res://tools/skirmish_report.gd -- from=1 to=10 [limit=240] [pct=100]
##   [only=mahdist_rider men=5 bands=4]   replaces the bought force: that many bands of one kind
##   [plus=mahdist_rifle_mob plus_men=8 plus_bands=3]   and these on top
##   [picks=hero_marksman:1,nco_bell:1,swordsman:1]   fields these instead of the usual line-up (unit:men, the first of its kind)
##   [tofrek]                             plays Tofrek with these shot seeds instead
extends SceneTree

const AutoPlayer := preload("res://sim/auto_player.gd")


func _init() -> void:
	var o := {"from": "1", "to": "10", "limit": "240", "pct": "100"}
	for a in OS.get_cmdline_user_args():
		o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	GameData.chosen = o.get("level", "")      # level=hard: see data/difficulty.json
	var data := GameData.load_all()
	var wins := 0
	var tally := {"broken": 0, "regroup": 0, "rally": 0, "mood": 0, "sham": 0}
	var chiefs := 0
	var firm := 0          # bands that fought to the last man
	var hosts := 0
	var n := 0
	var tam := 0
	var tam_down := 0
	var men_left := 0
	for sd in range(int(o["from"]), int(o["to"]) + 1):
		var s: BattleSim
		var label := "Tofrek"
		var points := 0
		if o.has("tofrek"):
			s = BattleSim.create(data, "tofrek", MapLibrary.for_battle("tofrek", data))
			s.seed_value = sd
			points = Skirmish.battle_cost(data, data.battles["tofrek"])
		else:
			var made := Skirmish.make(data, {"seed": sd, "limit": int(o["limit"]), "enemy_pct": int(o["pct"])})
			var b: Dictionary = made["battle"]
			if o.has("only"):
				_replace(data, b, made["layout"], o, sd)
			points = Skirmish.battle_cost(data, b)
			label = "%s %s/%s" % [made["layout"]["site"], "".join(made["layout"]["edges"].keys()), b["warband"]]
			s = BattleSim.create(data, Skirmish.KEY, made["grid"])
		if o.has("picks"):
			var picks := {}
			for part in o["picks"].split(","):
				picks[s.roster.filter(func(i): return s.units[i].key == part.get_slice(":", 0) and not picks.has(i))[0]] = int(part.get_slice(":", 1))
			if s.lineup_problem(picks) != "":
				print("can't field that: ", s.lineup_problem(picks))
				break
			s.set_lineup(picks)
		s.start_battle()
		var slowest := 0
		while s.outcome == BattleSim.ONGOING and s.turn <= 25:
			for u in s.living(BattleSim.HOUSE):
				if o.has("tofrek") and u.cell.x < 23:
					AutoPlayer.run_in(s, u)
				AutoPlayer.play(s, u, true)
			var t0 := Time.get_ticks_msec()
			for e in s.end_turn():
				if tally.has(e["t"]):
					tally[e["t"]] += 1
			slowest = maxi(slowest, Time.get_ticks_msec() - t0)
		var men := 0
		var left := 0
		var bodies := 0
		for u in s.units:
			if u.side == BattleSim.HOUSE and not u.waiting:
				men += u.members
				left += u.standing()
			elif u.side == BattleSim.ENEMY:
				bodies += 1
		if s.outcome == BattleSim.ONGOING:
			for x in s.bands:
				if not x.broken and s.band_alive(x) > 0:
					print("  still there: %s, plan %s, at %s" % [x.name, x.plan, x.members.filter(func(i): return s.units[i].active()).map(func(i): return s.units[i].cell)])
			for u in s.living(BattleSim.HOUSE):
				print("  %s at %s, magazines %s" % [u.name, u.cell, u.weapons.map(func(w): return w["mag"])])
		chiefs += 1 if s.commander >= 0 and not s.units[s.commander].alive else 0
		n += 1
		men_left += left
		wins += 1 if s.outcome == BattleSim.WON else 0
		for u in s.units:
			if u.key == "swordsman" and not u.waiting:
				tam += 1
				tam_down += 0 if u.alive else 1
		print("seed %d %s: %s turn %d, men left %d/%d, enemy %d bodies %d points, slowest enemy turn %d ms" % [sd, label,
			["STUCK", "WON", "LOST"][s.outcome], s.turn, left, men, bodies, points, slowest])
		for b in s.bands:
			firm += 0 if b.broken else 1
			hosts += 1
	print("ON ENEMY TURNS %s, commander killed in %d" % [tally, chiefs])
	print("BANDS %d of %d never broken at the end" % [firm, hosts])
	print("TOTAL %d of %d won, %d men left, swordsman down in %d of %d" % [wins, n, men_left, tam_down, tam])
	quit()


## The same map and waves, but every band is one kind of unit.
func _replace(data: GameData, b: Dictionary, layout: Dictionary, o: Dictionary, sd: int) -> void:
	var force: Array = []
	for i in int(o["bands"]):
		force.append({"unit": o["only"], "count": int(o["men"]), "leader": o.has("leader")})
	for i in int(o.get("plus_bands", 0)):
		force.insert(mini(1 + i * 2, force.size()), {"unit": o["plus"], "count": int(o["plus_men"]), "leader": false})
	b["bands"] = Skirmish._place_bands(data, force, layout, SimRng.new(sd))
