## Plays whole campaigns with the simple computer player, to tune pay, prices and
## the size of the battles. Between battles it hires a surgeon, buys stores while
## it has the men for them, and hires men with the rest. XP goes on skills as soon as
## they can be had (train=0 leaves it unspent), then on marksmanship.
## Usage: godot --headless --path . --script res://tools/campaign_report.gd -- from=1 to=4
extends SceneTree

const AutoPlayer := preload("res://tools/auto_player.gd")


func _init() -> void:
	var o := {"from": "1", "to": "4", "train": "1"}
	for a in OS.get_cmdline_user_args():
		o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var data := GameData.load_all()
	for sd in range(int(o["from"]), int(o["to"]) + 1):
		var c := Campaign.start(data, sd, "")
		while not c.over():
			if o["train"] == "1":
				_train(c)
			print("  known: ", c.trainees().map(func(t): return t["skills"]))
			_fight(c, data)
		print("campaign %d: %d won%s, £%d left" % [sd, c.s["wins"], ", BROKEN" if c.s["broken"] else "", c.s["money"]])
	quit()


func _train(c: Campaign) -> void:
	for t in c.trainees():
		for row in c.tree(t):
			for skill in row:
				c.learn(t, skill)
		while c.raise_stat(t, "marksmanship"):
			pass


func _fight(c: Campaign, data: GameData) -> void:
	var before: int = c.s["money"]
	if c.s["battle"] > 0:
		c.buy("surgeon")
	while c.people("man", "fit").size() * 12 < c.limit() - 60 and c.buy("man"):
		pass
	while c.buy("stores") or c.buy("man"):
		pass
	var options := c.options()
	var key := "tofrek"
	var grid: VoxelGrid
	if options.is_empty():
		grid = MapLibrary.for_battle(key, data)
	else:
		key = Skirmish.KEY
		grid = Skirmish.make(data, options)["grid"]
	c.set_up(key)
	var s := BattleSim.create(data, key, grid)
	c.send(s)
	s.start_battle()
	while s.outcome == BattleSim.ONGOING and s.turn <= 25:
		for u in s.living(BattleSim.HOUSE):
			if key == "tofrek" and u.cell.x < 23:
				AutoPlayer.run_in(s, u)
			AutoPlayer.play(s, u, true)
		s.end_turn()
	var sent := 0
	for u in s.units:
		if u.side == BattleSim.HOUSE and not u.waiting:
			sent += u.members
	var points := c.limit()
	if s.outcome == BattleSim.ONGOING:
		print("  STUCK")
		s.outcome = BattleSim.LOST
	var r := c.finish(s)
	print("  %s: spent £%d, %d men for %d points, %s turn %d, %d dead, %d wounded, £%d, fit after: %d men, %d NCOs" % [r["name"], before - (c.s["money"] - r["pay"] + r["wages"]),
		sent, points, "won" if r["won"] else "LOST", s.turn, r["dead"].size(), r["wounded"].size(), c.s["money"], c.people("man", "fit").size(), c.people("nco", "fit").size()])
