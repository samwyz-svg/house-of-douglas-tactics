## What a mission asks for besides breaking the enemy, and whether it has been done.
## Kept by BattleSim, which asks it after every action. No scene tree.
##
## Kinds (the "goal" block of a battle):
##   take    hold every zone at once at the end of an enemy turn: a House unit in it and
##           no enemy who is still fighting. Breaking every band also wins.
##   clear   each zone counts for good as soon as a House unit is in it and no enemy is.
##   fetch   bring the people out through the exit; save: how many are enough.
##   scout   get within sight of every spot, then someone back out through the exit.
##   kill    the leader of band "band" dies; lost if he gets away.
##   relieve a unit that came with the player reaches the zone; lost if the garrison falls.
##   sack    burn some of the enemy's stores ("burn" of them) and bring "save" captives out
##           through the exit, by the end of turn "by". A captive follows orders once a fighter has reached him.
##   guard   the stores must not burn: lost once "lose" of them have. Won at dawn.
class_name Goal
extends RefCounted

const FREE_M := 2.3                   # how near a man must be to cut a captive loose

var sim: BattleSim
var def: Dictionary
var kind: String
var zones: Array[Rect2i] = []
var done: Array[bool] = []           # zones taken or spots seen, by number
var exit := Rect2i()
var out: Array[int] = []             # unit ids that got away
var burnt: Array[bool] = []          # stores, by number
var stores: Array = []               # their cells


func _init(s: BattleSim, d: Dictionary) -> void:
	sim = s
	def = d
	kind = d["kind"]
	for z in d.get("zones", []):
		zones.append(Rect2i(int(z[0]), int(z[1]), int(z[2]) - int(z[0]) + 1, int(z[3]) - int(z[1]) + 1))
		done.append(false)
	for c in d.get("stores", []):
		stores.append(Vector2i(int(c[0]), int(c[1])))
		burnt.append(false)
	if d.has("exit"):
		var z: Array = d["exit"]
		exit = Rect2i(int(z[0]), int(z[1]), int(z[2]) - int(z[0]) + 1, int(z[3]) - int(z[1]) + 1)


## The middle of a zone.
func spot(n: int) -> Vector2i:
	return zones[n].get_center()


func _fighters() -> Array:
	return sim.living(BattleSim.HOUSE).filter(func(u): return u.fights())


func _people() -> Array:
	return sim.units.filter(func(u): return u.side == BattleSim.HOUSE and u.kind == "civilian")


func _guests() -> Array:
	return sim.living(BattleSim.HOUSE).filter(func(u): return u.kind == "guest")


## Enemies in a zone who have not broken.
func holders(n: int) -> Array:
	return sim.living(BattleSim.ENEMY).filter(func(u): return zones[n].has_point(u.cell) and not sim.bands[u.band].broken)


func _ours(n: int) -> bool:
	return _fighters().any(func(u): return zones[n].has_point(u.cell)) and holders(n).is_empty()


func _mark(n: int) -> Array:
	done[n] = true
	var names: Array = def.get("names", [])
	var what: String = names[n] if n < names.size() else "The place"
	return [{"t": "seen" if kind == "scout" else "taken", "n": n},
		{"t": "log", "text": "%s: %s." % [what, "seen" if kind == "scout" else "taken"]}]


## The number of a store still standing beside this unit, for him to set alight, or -1.
func store_beside(u: BattleSim.Unit) -> int:
	if kind != "sack" or not u.fights():
		return -1
	for n in stores.size():
		if not burnt[n] and Rect2i(stores[n] - Vector2i.ONE, Vector2i(4, 4)).has_point(u.cell):
			return n
	return -1


func burn(n: int) -> Array:
	burnt[n] = true
	return [{"t": "store", "n": n}, {"t": "log", "text": "A store is burning: %d of the %d needed." % [_burnt(), int(def["burn"])]}]


## The enemy's stores within reach of a big enough charge.
func blown(at: Vector3, reach: float) -> Array:
	var ev: Array = []
	if kind == "sack":
		for n in stores.size():
			if not burnt[n] and Vector2(stores[n] + Vector2i.ONE).distance_to(Vector2(at.x, at.z)) <= reach + 1.0:
				ev.append_array(burn(n))
	return ev


## After a House unit has moved.
func after_house(u: BattleSim.Unit) -> Array:
	var ev: Array = []
	if kind == "scout":
		for n in zones.size():
			if not done[n] and Vector2(spot(n) - u.cell).length() <= float(def["see_m"]) \
					and sim.bal.clear_line(sim.eye(u), sim.walk.world_pos(spot(n)) + Vector3(0, 1.4, 0)):
				ev.append_array(_mark(n))
	if u.active() and u.fights():
		for x in _people():
			if x.active() and x.bound and Vector2(x.cell - u.cell).length() <= FREE_M:
				x.bound = false
				ev.append({"t": "freed", "id": x.id})
				ev.append({"t": "log", "text": "%s is free." % x.name})
	if u.active() and exit.has_point(u.cell) and (kind in ["fetch", "sack"] and u.kind == "civilian" or kind == "scout" and not done.has(false)):
		u.fled = true
		out.append(u.id)
		ev.append({"t": "out", "id": u.id})
		ev.append({"t": "log", "text": "%s is away safely." % u.name})
	return ev


## At the end of an enemy turn.
func after_enemy() -> Array:
	var ev: Array = []
	if kind == "take":
		for n in zones.size():
			if _ours(n) != done[n]:
				if done[n]:
					done[n] = false
				else:
					ev.append_array(_mark(n))
	return ev


func _all_broken() -> bool:
	return not sim.bands.any(func(b): return not b.broken and sim.band_alive(b) > 0)


func _burnt() -> int:
	return burnt.count(true)


## BattleSim.ONGOING, WON or LOST as things stand.
func judge() -> int:
	if kind == "clear":
		for n in zones.size():
			if not done[n] and _ours(n):
				done[n] = true
	if kind == "scout" and not done.has(false) and not out.is_empty():
		return BattleSim.WON if sim.living(BattleSim.HOUSE).is_empty() else BattleSim.ONGOING
	if kind == "fetch":
		var left := _people().filter(func(u): return u.active()).size()
		if out.size() + left < int(def["save"]):
			return BattleSim.LOST
		if left == 0 or (_all_broken() and left > 0):
			return BattleSim.WON
	if kind == "sack":
		var alive := _people().filter(func(u): return u.active()).size()
		if out.size() + alive < int(def["save"]):
			return BattleSim.LOST
		if _burnt() >= int(def["burn"]) and out.size() >= int(def["save"]):
			return BattleSim.WON
		if sim.turn >= int(def["by"]) and sim.side_to_move == BattleSim.ENEMY:
			return BattleSim.LOST
	if _fighters().is_empty():
		return BattleSim.LOST
	match kind:
		"take", "clear":
			return BattleSim.WON if not done.has(false) or _all_broken() else BattleSim.ONGOING
		"kill":
			var chief: BattleSim.Unit = sim.units[sim.bands[int(def["band"])].leader]
			if not chief.alive:
				return BattleSim.WON
			return BattleSim.LOST if chief.fled else BattleSim.ONGOING
		"relieve":
			if _guests().is_empty():
				return BattleSim.LOST
			if _all_broken() or holders(0).is_empty() and _fighters().any(func(u): return u.kind != "guest" and zones[0].has_point(u.cell)):
				return BattleSim.WON
		"guard":
			if _burnt() >= int(def["lose"]):
				return BattleSim.LOST
			if _all_broken() or sim.turn >= int(def["dawn"]) and sim.side_to_move == BattleSim.ENEMY:
				return BattleSim.WON
	return BattleSim.ONGOING


## One line for the top of the screen.
func status() -> String:
	var n := done.count(true)
	match kind:
		"take":
			return String(def["text"]) if done.size() == 1 else "%s: %d of %d" % [def["text"], n, done.size()]
		"clear":
			return "%s: %d of %d" % [def["text"], n, done.size()]
		"scout":
			return "%s: %d of %d" % [def["text"], n, done.size()] if done.has(false) else "Everything seen. Get back to where you came in"
		"fetch":
			var people := _people()
			return "%s: %d of %d out, %d needed" % [def["text"], out.size(), people.size(), int(def["save"])]
		"sack":
			return "Stores burnt: %d of %d. Captives out: %d of %d. Be done by turn %d" % [_burnt(), int(def["burn"]), out.size(), int(def["save"]), int(def["by"])]
		"relieve":
			return "%s: %d garrison teams still fighting" % [def["text"], _guests().size()]
		"guard":
			return "%s: %d of %d left, dawn after turn %d" % [def["text"], stores.size() - _burnt(), stores.size(), int(def["dawn"])]
	return def["text"]
