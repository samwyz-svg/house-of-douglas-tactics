## Plays whole campaigns with the simple computer player, to tune pay, prices and
## the size of the battles. Between battles it hires a surgeon, buys stores while
## it has the men for them, and hires men with the rest. Everyone
## trains himself on the usual path for his specialty (train=0: nobody trains). arms=1: it buys weapon upgrades first, those for rifles and machine
## guns before the rest; it knows how to use Burst.
## Usage: godot --headless --path . --script res://tools/campaign_report.gd -- from=1 to=4
extends SceneTree

const AutoPlayer := preload("res://sim/auto_player.gd")
const MissionPlayer := preload("res://sim/mission_player.gd")


func _init() -> void:
	var o := {"from": "1", "to": "4", "train": "1", "arms": "0"}
	for a in OS.get_cmdline_user_args():
		o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	GameData.chosen = o.get("level", "")      # level=hard: see data/difficulty.json
	var data := GameData.load_all()
	for sd in range(int(o["from"]), int(o["to"]) + 1):
		var c := Campaign.start(data, sd, "")
		while not c.over():
			_fight(c, data, o["train"] == "1", o["arms"] == "1")
		print("campaign %d: %d won%s, £%d left" % [sd, c.s["wins"], ", BROKEN" if c.s["broken"] else "", c.s["money"]])
	quit()


## Everyone follows the usual path; with train=0 nobody learns anything.
func _train(c: Campaign, on: bool) -> void:
	for p in c.s["people"]:
		p["alone"] = on


func _fight(c: Campaign, data: GameData, train: bool, arms: bool) -> void:
	var before: int = c.s["money"]
	if arms:
		for k in data.upgrades:
			c.fit(k)
		print("  fitted: %s" % ", ".join(c.s["upgrades"]))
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
	_train(c, train)
	c.set_up(key)
	var s := BattleSim.create(data, key, grid)
	c.send(s)
	MissionPlayer.man_guns(s)
	s.start_battle()
	while s.outcome == BattleSim.ONGOING and s.turn <= 25:
		if s.goal != null:
			MissionPlayer.play_turn(s)
			s.end_turn()
			continue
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
