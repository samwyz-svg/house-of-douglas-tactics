## How hard the old mine is for a simple computer player, by difficulty.
##   godot --headless --path . --script res://tools/mine_report.gd -- normal 1 12
extends SceneTree

const Bot := preload("res://sim/mine_bot.gd")


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	GameData.chosen = a[0]
	var d := GameData.load_all()
	var won := 0
	var down := 0
	var dead := 0
	var turns := 0
	var n := 0
	for number in range(int(a[1]), int(a[2]) + 1):
		var t := Time.get_ticks_msec()
		var s := Bot.play(d, number)
		var fates := s.own_fates().values()
		n += 1
		won += 1 if s.outcome == BattleSim.WON else 0
		down += 6 - s.living(BattleSim.HOUSE).size()
		dead += fates.filter(func(f): return f["state"] == "dead").size()
		turns += s.turn
		print("%s mine %d: %s, turn %d, %d rooms, gang %d, left %d, ours up %d, dead %d, taken %s, %d s" % [a[0], number, ["?", "won", "lost"][s.outcome], s.turn, s.layout["rooms"].size(),
			s.units.filter(func(x): return x.side == BattleSim.ENEMY).size(), s.living(BattleSim.ENEMY).size(), s.living(BattleSim.HOUSE).size(), fates.filter(func(f): return f["state"] == "dead").size(), s.taken, (Time.get_ticks_msec() - t) / 1000])
	print("== %s: won %d of %d, men down %.1f, dead %.1f, turns %.0f" % [a[0], won, n, float(down) / n, float(dead) / n, float(turns) / n])
	quit()
