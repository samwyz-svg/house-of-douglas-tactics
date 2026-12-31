## Bonus objectives, on top of winning: being quick, in stages, and losing nobody.
## Settings: "bonuses" in data/missions.json, and "stages" (last turn of each stage) in a
## mission or a battle. No scene tree, and it changes nothing: whoever pays for a battle
## reads what was earned here.
class_name Bonus
extends RefCounted


## Those on offer in this battle, each {key, name, text, earned, open, pay_pct, xp}.
## pay_pct = share of the pay for a win; xp = for everyone who fought. For speed they are
## those of the stage that was reached or can still be, stage = its number from 0, or -1.
## open = it can still be earned. Nothing is earned before the battle is won.
static func all(sim: BattleSim) -> Array:
	var def: Dictionary = sim.data.missions["bonuses"]
	var won := sim.outcome == BattleSim.WON
	var going := sim.outcome == BattleSim.ONGOING
	var out: Array = []
	var stages := sim.stages
	if not stages.is_empty():
		var n := stage(stages, sim.turn)
		var b := {"key": "speed", "stage": n, "name": "Too slow for a speed bonus", "text": "", "earned": won and n >= 0, "open": going and n >= 0, "pay_pct": 0, "xp": 0}
		if n >= 0:
			var st: Dictionary = def["speed"][n]
			b["name"] = st["name"]
			b["text"] = "%s: win by turn %d" % [st["name"], int(stages[n])]
			b["pay_pct"] = int(st["pay_pct"])
			b["xp"] = int(st["xp"])
		out.append(b)
	var whole := men_down(sim) == 0
	var nl: Dictionary = def["no_losses"]
	out.append({"key": "no_losses", "name": nl["name"], "text": "%s so far" % nl["name"], "earned": won and whole, "open": going and whole,
		"pay_pct": int(nl["pay_pct"]) if whole else 0, "xp": int(nl["xp"]) if whole else 0})
	return out


## The best stage a win on this turn is good for, or -1.
static func stage(stages: Array, turn: int) -> int:
	for n in stages.size():
		if turn <= int(stages[n]):
			return n
	return -1


## Fighting men of the House who have gone down, bandaged or not. The people it has come
## to fetch don't count: the mission itself says how many of them it needs.
static func men_down(sim: BattleSim) -> int:
	var n := 0
	for u in sim.units:
		if u.side == BattleSim.HOUSE and u.fights() and not u.waiting:
			n += u.members - u.standing()
	return n


## The stages in words, for before the battle; "" for a battle without them.
static func offer(data: GameData, turns: Array) -> String:
	var speed: Array = data.missions["bonuses"]["speed"]
	return ", ".join(range(turns.size()).map(func(n): return "%s by turn %d" % [speed[n]["name"], int(turns[n])]))


## What was earned in all: {pay_pct, xp, names}.
static func earned(sim: BattleSim) -> Dictionary:
	var got := all(sim).filter(func(b): return b["earned"])
	return {"pay_pct": got.reduce(func(a, b): return a + b["pay_pct"], 0), "xp": got.reduce(func(a, b): return a + b["xp"], 0),
		"names": got.map(func(b): return b["name"])}


## What can still be earned, for the top of the screen; "" when there is nothing left.
static func status(sim: BattleSim) -> String:
	return "   |   ".join(all(sim).filter(func(b): return b["open"]).map(func(b): return b["text"]))
