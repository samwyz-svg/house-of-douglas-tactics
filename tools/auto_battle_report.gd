## Fights one contract as an auto battle, with a fresh company each time, to tune
## "auto_battle" in data/campaign.json. wound= tries another wound_pct.
## Usage: godot --headless --path . --script res://tools/auto_battle_report.gd -- offer=british_hill seeds=1,2,3 wound=130
extends SceneTree


func _init() -> void:
	var o := {"offer": "british_convoy", "seeds": "1,2,3", "wound": ""}
	for a in OS.get_cmdline_user_args():
		o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	GameData.chosen = o.get("level", "")      # level=hard: see data/difficulty.json
	var data := GameData.load_all()
	for sd in o["seeds"].split(","):
		var c := Contracts.fresh(data, int(sd), "")
		var offer: Dictionary = Contracts._whole(c.def["offers"].filter(func(x): return x["key"] == o["offer"])[0].duplicate(true))
		for i in maxi(0, (int(offer["limit"]) - 120) / 15):        # a company that has grown to suit such work
			c._add(c._new_name("man"), "man")
		c.s["offers"] = [offer]
		c.accept(0, "fair")
		if o["wound"] != "":
			c.def["auto_battle"]["wound_pct"] = int(o["wound"])
		var t0 := Time.get_ticks_msec()
		var a := AutoBattle.new(c)
		a.fight()
		var stuck := a.sim.outcome == BattleSim.ONGOING
		var r := a.book()
		print("RUN %s wound %s seed %s: %s turn %d, sent %d units, %d dead, %d wounded, %d ms" % [o["offer"], c.def["auto_battle"]["wound_pct"], sd, "STUCK" if stuck else "won" if r["won"] else "LOST", a.sim.turn, a.went.size(), r["dead"].size(), r["wounded"].size(), Time.get_ticks_msec() - t0])
	quit()
