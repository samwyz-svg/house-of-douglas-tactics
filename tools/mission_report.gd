## Plays missions with a simple computer player, one line per battle.
## Usage: godot --headless --path . --script res://tools/mission_report.gd -- mission=hill from=1 to=3 [limit=180] [pct=100] [shells=3] [v]
extends SceneTree

const MissionPlayer := preload("res://sim/mission_player.gd")


func _init() -> void:
	var o := {"mission": "hill", "from": "1", "to": "3", "limit": "180", "pct": "100"}
	for a in OS.get_cmdline_user_args():
		o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	GameData.chosen = o.get("level", "")      # level=hard: see data/difficulty.json
	var data := GameData.load_all()
	var wins := 0
	var n := 0
	for sd in range(int(o["from"]), int(o["to"]) + 1):
		var t := Time.get_ticks_msec()
		var options := {"seed": sd, "limit": int(o["limit"]), "enemy_pct": int(o["pct"]), "mission": o["mission"]}
		if o.has("shells"):
			options["shells"] = int(o["shells"])
		var made := Skirmish.make(data, options)
		var s := BattleSim.create(data, Skirmish.KEY, made["grid"])
		MissionPlayer.man_guns(s)
		s.start_battle()
		var slowest := 0
		var blasts := 0
		var trail: Array = []
		while s.outcome == BattleSim.ONGOING and s.turn <= 25:
			MissionPlayer.play_turn(s)
			var t0 := Time.get_ticks_msec()
			var ev := s.end_turn()
			slowest = maxi(slowest, Time.get_ticks_msec() - t0)
			blasts += ev.filter(func(e): return e["t"] == "blast").size()
			trail.append("%d:%dv%d" % [s.turn, s.living(0).reduce(func(a, u): return a + u.standing(), 0), s.living(1).size()])
			if o.has("v"):
				print("--- ", s.turn, " ", s.goal.status() if s.goal != null else "")
				for e in ev:
					if e["t"] == "log":
						print("   ", e["text"])
		var men := 0
		var left := 0
		for u in s.units:
			if u.side == BattleSim.HOUSE and not u.waiting:
				men += u.members
				left += u.standing()
		n += 1
		wins += 1 if s.outcome == BattleSim.WON else 0
		print("%s seed %d: %s turn %d, men %d/%d, %d points, enemy shells %d, slowest enemy turn %d ms, %d s | %s | %s" % [o["mission"], sd,
			["STUCK", "WON", "LOST"][s.outcome], s.turn, left, men, made["battle"]["enemy_points"], blasts, slowest, (Time.get_ticks_msec() - t) / 1000,
			s.goal.status() if s.goal != null else "", " ".join(trail)])
	print("%s: %d of %d won" % [o["mission"], wins, n])
	quit()
