## Plays contracts campaigns with the simple computer player, to tune pay, prices and
## favor. It takes the first offer on fair terms, sinks a well when it is rich, and hires
## men while it is short of them.
## Usage: godot --headless --path . --script res://tools/contracts_report.gd -- seed=1 battles=6
extends SceneTree

const AutoPlayer := preload("res://sim/auto_player.gd")
const MissionPlayer := preload("res://sim/mission_player.gd")


func _init() -> void:
	var o := {"seed": "1", "battles": "6"}
	for a in OS.get_cmdline_user_args():
		o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	GameData.chosen = o.get("level", "")      # level=hard: see data/difficulty.json
	var data := GameData.load_all()
	var c := Contracts.fresh(data, int(o["seed"]), "")
	var rng := SimRng.new(int(o["seed"]))
	while not c.over() and c.s["battle"] < int(o["battles"]):
		if c.people("nco", "fit").size() < 2 or c.people("man", "fit").size() < 8:
			c.wait()
			print("  waited, £%d" % c.s["money"])
			continue
		c.accept(rng.range_int(c.s["offers"].size()), "fair")
		if c.s["money"] > 250:
			c.dig_well()
		for i in range(c.s["board"].size() - 1, -1, -1):
			if c.s["money"] > 120 and (c.s["board"][i]["trade"] != "man" or c.people("man", "fit").size() < 14):
				c.hire(i)
		_fight(c, data)
	print("seed %s: %d battles, %d won, £%d, favor %s, renown %d, wells %d%s" % [o["seed"], c.s["battle"], c.s["wins"], c.s["money"], c.s["favor"], c.s["renown"], c.s["wells"], ", " + c.s["why"] if c.over() else ""])
	quit()


func _fight(c: Contracts, data: GameData) -> void:
	var s: BattleSim = preload("res://sim/mine_bot.gd").contract(c, data) if c.in_mine() else _battle(c, data)
	if s.outcome == BattleSim.ONGOING:
		s.outcome = BattleSim.LOST
	var key: String = c.s["contract"]["key"]
	var r := c.finish(s)
	print("  %s: %s turn %d, %d dead, %d wounded, pay £%d, wages £%d, chest £%d" % [key, "won" if r["won"] else "LOST", s.turn, r["dead"].size(), r["wounded"].size(), r["pay"], r["wages"], c.s["money"]])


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
