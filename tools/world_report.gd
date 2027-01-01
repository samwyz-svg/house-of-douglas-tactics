## Plays the campaign on the map with the simple computer player, to tune pay, distances,
## food and wages. It signs for the nearest work, marches there, fights, and goes to town
## when it is short of food or people.
## Usage: godot --headless --path . --script res://tools/world_report.gd -- seed=1 days=60 secs=50
extends SceneTree

const AutoPlayer := preload("res://sim/auto_player.gd")
const MissionPlayer := preload("res://sim/mission_player.gd")


func _init() -> void:
	var o := {"seed": "1", "days": "60", "secs": "50"}
	for a in OS.get_cmdline_user_args():
		o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	GameData.chosen = o.get("level", "")      # level=hard: see data/difficulty.json
	var data := GameData.load_all()
	var c := WorldCampaign.start_world(data, int(o["seed"]), "")
	var j := c.journey
	while not c.over() and c.day() < int(o["days"]) and Time.get_ticks_msec() < int(o["secs"]) * 1000:
		if j.market():
			j.buy(14)
		c.trade(14 if c.s["map"]["supplies"] < 5 else 0)
		if c.in_town():
			for i in range(c.s["board"].size() - 1, -1, -1):
				if c.s["money"] > 200 and (c.s["board"][i]["trade"] != "man" or c.people("man").filter(func(p): return not p["dead"]).size() < 14):
					c.hire(i)
		if c.can_march() and c.people("nco", "fit").size() >= 2 and c.people("man", "fit").size() >= 6:
			_fight(c, data)
			continue
		if c.s["contract"].is_empty() and not c.s["offers"].is_empty() and c.s["map"]["supplies"] >= 5:
			var best := 0
			for i in c.s["offers"].size():
				if j.days_to(c.s["offers"][i]["at"]) < j.days_to(c.s["offers"][best]["at"]):
					best = i
			c.accept(best, "fair")
			j.set_goal(j.place_at(c.s["contract"]["at"]))
			continue
		if c.s["contract"].is_empty() and j.route().is_empty() and c.s["map"]["supplies"] < 5:
			j.set_goal(j.place_at("suakin"))
		c.end_day()
		for n in c.s["map"]["news"]:
			if n.contains("no water") or n.contains("no food") or n.contains("died") or n.contains("passed"):
				print("  day %d: %s" % [c.day(), n])
	print("seed %s: day %d, %d battles, %d won, £%d, %d of %d fit, favor %s, renown %d%s" % [o["seed"], c.day(), c.s["battle"], c.s["wins"], c.s["money"], c.fit_count(), c.headcount(), c.s["favor"], c.s["renown"], ", " + c.s["why"] if c.over() else ""])
	quit()


func _fight(c: WorldCampaign, data: GameData) -> void:
	var s: BattleSim = preload("res://sim/mine_bot.gd").contract(c, data) if c.in_mine() else _battle(c, data)
	if s.outcome == BattleSim.ONGOING:
		s.outcome = BattleSim.LOST
	var key: String = c.s["contract"]["key"]
	var r := c.finish(s)
	print("  day %d, %s: %s turn %d, %d dead, %d wounded, pay £%d, wages £%d, chest £%d" % [c.day(), key, "won" if r["won"] else "LOST", s.turn, r["dead"].size(), r["wounded"].size(), r["pay"], r["wages"], c.s["money"]])


func _battle(c: Contracts, data: GameData) -> BattleSim:
	var made := Skirmish.make(data, c.options())
	c.set_up(Skirmish.KEY)
	var s := BattleSim.create(data, Skirmish.KEY, made["grid"])
	c.send(s)
	MissionPlayer.man_guns(s)
	s.start_battle()
	while s.outcome == BattleSim.ONGOING and s.turn <= 25:
		if s.goal != null:
			MissionPlayer.play_turn(s)
		else:
			for u in s.living(BattleSim.HOUSE):
				AutoPlayer.play(s, u, true)
		s.end_turn()
	return s
