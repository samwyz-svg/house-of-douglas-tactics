## Looks for a way through each night-raid map that nobody sees or hears: one man
## sneaking from the start to the store, two AP to lay the charge, and back, never
## in any guard's sight. Prints the turns it takes and how much room it leaves.
##   godot --headless --path . --script res://tools/raid_solver.gd -- from=1 to=20
extends SceneTree


func _init() -> void:
	var o := {"from": "1", "to": "20"}
	for a in OS.get_cmdline_user_args():
		o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	GameData.chosen = o.get("level", "")      # level=hard: see data/difficulty.json
	var data := GameData.load_all()
	for n in range(int(o["from"]), int(o["to"]) + 1):
		var t0 := Time.get_ticks_msec()
		print("map %d: %s (%d ms)" % [n, solve(data, n), Time.get_ticks_msec() - t0])
	quit()


## {ways_in, turns}: the turn he is home, or -1 if there is no such way.
static func solve(data: GameData, number: int, limit := 60) -> Dictionary:
	var made := StealthSim.prepare(data, {"map": number, "party": [{"unit": "raider", "name": "A"}]})
	var s := StealthSim.open(data, made["grid"], made["layout"])
	var u: BattleSim.Unit = s.living(BattleSim.HOUSE)[0]
	var step := s.leg_cost(u)
	var before := {s.walk.idx(u.cell): true}      # where he can be with the charge still to set
	var after := {}                                # and with it set
	u.cell = Vector2i(0, 95)                       # out of the way: the guards see nobody
	var set_on := -1
	for t in range(1, limit + 1):
		var now := s.watched()
		var next := s.watched_next()
		var near := {}
		for i in _reach(s, before, now, step * 2):
			if s.by_store(s.walk.cell_of(i)):
				near[i] = true
		before = _keep(_reach(s, before, now, step * 4), next)
		after = _reach(s, after, now, step * 4)
		after.merge(near)
		for i in after:
			if s.layout["exit"].has_point(s.walk.cell_of(i)):
				return {"set_on": set_on, "turns": t}
		after = _keep(after, next)
		if set_on < 0 and not after.is_empty():
			set_on = t
		s.end_turn()
	return {"set_on": set_on, "turns": -1}


static func _reach(s: StealthSim, from: Dictionary, shut: Dictionary, cost: int) -> Dictionary:
	var out := {}
	if from.is_empty():
		return out
	var dist: PackedInt32Array = s.walk.search(from.keys().map(func(i): return s.walk.cell_of(i)), cost, shut)["dist"]
	for i in dist.size():
		if dist[i] < WalkGrid.INF:
			out[i] = true
	return out


static func _keep(cells: Dictionary, unsafe: Dictionary) -> Dictionary:
	var out := {}
	for i in cells:
		if not unsafe.has(i):
			out[i] = true
	return out
