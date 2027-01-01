## The night raid: a few men slip into a camp, lay a charge against the
## ammunition store and get out again. Until the alarm is raised the guards walk
## their rounds and only see and hear; after it this is an ordinary battle, with
## every rule of BattleSim. Settings: data/stealth.json. No scene tree.
##
## The rules before the alarm:
## - A guard sees a cone in front of him. A man seen near by, or in firelight, is
##   spotted; further off the guard only notices something. Scrub hides a man from
##   all but a guard who all but treads on him.
## - It counts for every step of a move, theirs and ours. A man who is spotted stops.
## - A guard who has noticed or heard something goes to look on his turn, then goes
##   back to his round. One who has spotted a man or a body raises the alarm on his
##   next turn, unless he is silenced first.
## - Any shot but a crossbow's or a silenced rifle's raises the alarm at once. The
##   rifle is quieter, not silent: guards near the man who fires, or near where the
##   bullet strikes, come to look.
## - A body in scrub or in a box is never found. A box holds one.
## The raid is won when the charge is set and everyone still on his feet is back in
## the scrub; whether the alarm was raised on the way is in results().
##
## Events besides BattleSim's: {t: "guard", id, state}, {t: "noise", at: Vector2i, radius},
## {t: "take", id, body}, {t: "lay", id, body, cell, hidden, box: its number or -1}, {t: "charge", id}, {t: "alarm"}
class_name StealthSim
extends BattleSim

const KEY := "raid"
enum { CALM, SUSPICIOUS, ALERT }
const ROUND := -1                       # looking all about him, near by only
const NOTICED := 1
const SEEN := 2
const NEVER := 9999

var layout: Dictionary
var alarm := false
var charge_set := false
var called_off := false
var detections := 0                     # times a guard spotted one of our men
var attacks := 0                        # shots and takedowns by our men
var body_found := false
## Guard's unit id -> {state, dir, beat: the cells of his round, at: where on it he
## is, look: directions of a man who stands, spot: what he goes to look at}.
var guards: Dictionary = {}
var bodies: Dictionary = {}             # dead guard's id -> {cell, hidden, by: who carries him, or -1}
var boxes: Array = []                   # for each of layout.boxes: the dead guard in it, or -1
var running: Dictionary = {}            # unit id -> true: runs instead of sneaking
var _views: Dictionary = {}             # [cell index, direction] -> what is seen from there
var _lit: Dictionary = {}               # cell index -> true


## Builds the map and registers the battle. options: {map: a map number, party:
## [{name, unit}], unit = an NCO's key or "raider", upgrades: weapon upgrades (may be left out)}. Returns {grid, layout}.
static func prepare(d: GameData, options: Dictionary) -> Dictionary:
	var made := NightCamp.build(d, int(options["map"]))
	var lay: Dictionary = made["layout"]
	var house: Array = []
	for p in options["party"]:
		var c: Vector2i = lay["starts"][house.size()]
		house.append({"unit": p["unit"], "name": p["name"], "at": [c.x, c.y]})
		for k in ["stats", "skills"]:
			if p.has(k):
				house[-1][k] = p[k]
	var bands: Array = []
	for kind in [["mahdist_spear_mob", "Spear guard", "#c9452e"], ["mahdist_rifle_mob", "Rifle guard", "#d9a22b"]]:
		var n: int = lay["guards"].filter(func(gd): return gd["unit"] == kind[0]).size()
		bands.append({"unit": kind[0], "name": kind[1], "count": n, "at": [48, 40], "color": kind[2]})
	for i in lay["sleepers"].size():
		var c: Vector2i = lay["sleepers"][i]
		bands.append({"unit": "mahdist_spear_mob", "name": ["Men from the huts", "More men from the huts"][i], "count": 8,
			"at": [c.x, c.y], "enter_turn": NEVER, "color": ["#e07b39", "#8b5a2b"][i]})
	d.battles[KEY] = {"key": KEY, "name": d.stealth["name"], "seed": int(options["map"]), "house": house, "bands": bands, "upgrades": options.get("upgrades", []), "briefing": d.stealth["text"]}
	return made


static func open(d: GameData, map: VoxelGrid, lay: Dictionary) -> StealthSim:
	var s := StealthSim.new()
	s.layout = lay
	s._setup(d, KEY, map)
	s.open_battle = false
	s.boxes = lay["boxes"].map(func(_b): return -1)
	for u in s.units:
		u.shield = {}             # sentries and sleepers leave them by the fire
	s._light()
	s._post_guards()
	for u in s.living(HOUSE):
		s.set_running(u, false)
	return s


func _vision(key: String) -> float:
	return float(data.stealth["vision"][key]) * (int(hard["guard_sight_pct"]) / 100.0 if key in ["near_m", "far_m"] else 1.0)


# --- setting up ------------------------------------------------------------------------

## Whoever he is, he carries the raid's kit.
func _make_house_unit(def: Dictionary) -> Unit:
	var kit: Dictionary = data.units["raider"]
	var u := super(kit)
	u.weapons.append(_weapon_entry(kit["loud_weapon"], data.weapons[kit["loud_weapon"]]["ammo"][0]))
	u.key = def["key"]
	return u


## A raider has the raid's own abilities, whatever he has learned to do in a battle.
func _grant(_u: Unit, _ability: String) -> void:
	pass


func kits() -> Array:
	return data.stealth["kits"]


## Which of kits() he carries.
func kit_of(u: Unit) -> int:
	for i in kits().size():
		if kits()[i]["weapons"][0] == u.weapons[0]["key"]:
			return i
	return 0


## Fits a man out before anything has happened. False if no more may carry that.
func set_kit(u: Unit, which: int) -> bool:
	var kit: Dictionary = kits()[which]
	if turn > 1 or alarm or attacks > 0:
		return false
	if living(HOUSE).filter(func(x): return x != u and kit_of(x) == which).size() >= int(kit["max"]):
		return false
	u.weapons.assign(kit["weapons"].map(func(k): return _weapon_entry(k, data.weapons[k].get("ammo", [""])[0])))
	u.wi = 0
	return true


## Can the weapon in his hands be fired without raising the alarm?
func is_quiet(u: Unit) -> bool:
	var w: Dictionary = u.weapon()["w"]
	return w.get("silent", false) or w.get("suppressed", false)


func shot_ap(u: Unit) -> int:
	return int(data.stealth["quiet_rifle_ap"]) if not alarm and u.side == HOUSE and u.weapon()["w"].get("suppressed", false) else super(u)


func _light() -> void:
	for f in layout["fires"]:
		var from := walk.world_pos(f[0]) + Vector3(0, 0.8, 0)
		for c in _cells_round(f[0], f[1]):
			if bal.clear_line(from, _spot_point(c)):
				_lit[walk.idx(c)] = true


func _post_guards() -> void:
	var men := {}
	for b in bands:
		men[b.key] = men.get(b.key, []) + b.members.filter(func(id): return not units[id].waiting)
	for gd in layout["guards"]:
		var u: Unit = units[men[gd["unit"]].pop_front()]
		var stops: Array = gd["route"].map(func(c): return _open_cell(c))
		var beat: Array = [stops[0]]
		for i in stops.size() if stops.size() > 1 else 0:
			var leg := _way(stops[i], stops[(i + 1) % stops.size()])
			beat.append_array(leg.slice(1))
		if beat.size() > 1:
			beat.pop_back()                            # the round ends where it began
		var at: int = gd["phase"] % beat.size()
		u.cell = beat[at]
		var look: Array = gd.get("look", [])
		var dir := _octant(beat[at], beat[(at + 1) % beat.size()]) if look.is_empty() else int(look[gd["phase"] % look.size()])
		guards[u.id] = {"state": CALM, "dir": dir, "beat": beat, "at": at, "look": look, "turn": gd["phase"], "spot": u.cell}
	for id in guards:
		_update_crouch(units[id])


## The shortest way between two cells. Looks no further out than it has to, as a
## search of the whole map takes half a second.
func _way(from: Vector2i, to: Vector2i) -> Array:
	var far := ceili(Vector2(to - from).length() * 14.0) + 60
	while far < 8000:
		var path := walk.path_to(walk.search([from], far, {}), to)
		if not path.is_empty():
			return path
		far *= 3
	return []


func _open_cell(c: Vector2i) -> Vector2i:
	for r in 6:
		for near in _cells_round(c, r):
			if walk.walkable(near) and walk.cell_mult[walk.idx(near)] == 1:
				return near
	return c


static func _octant(from: Vector2i, to: Vector2i) -> int:
	var best := 0
	var best_dot := -INF
	for i in 8:
		var dot := Vector2(to - from).dot(Vector2(WalkGrid.DIRS[i]).normalized())
		if dot > best_dot:
			best_dot = dot
			best = i
	return best


func _cells_round(c: Vector2i, r: float) -> Array:
	var out: Array = []
	var n := ceili(r)
	for z in range(maxi(0, c.y - n), mini(walk.h, c.y + n + 1)):
		for x in range(maxi(0, c.x - n), mini(walk.w, c.x + n + 1)):
			if Vector2(x - c.x, z - c.y).length() <= r:
				out.append(Vector2i(x, z))
	return out


# --- what the guards see ------------------------------------------------------------------

func _spot_point(c: Vector2i) -> Vector3:
	return Vector3(c.x + 0.5, maxi(walk.floor_y[walk.idx(c)], 0) * 0.5 + _vision("target_height_m"), c.y + 0.5)


## What a guard standing at c and facing dir sees: cell index -> NOTICED or SEEN.
## far_off: how many metres further away than he is the man looked for seems, see hush.
func view(c: Vector2i, dir: int, far_off := 0.0) -> Dictionary:
	var key := [walk.idx(c), dir, far_off]
	if _views.has(key):
		return _views[key]
	var out := {}
	if far_off != 0.0:
		var plain := view(c, dir)
		for i in plain:
			var d := Vector2(walk.cell_of(i) - c).length()
			if d <= _vision("touch_m") or _lit.has(i) or d + far_off <= _vision("near_m"):
				out[i] = SEEN
			elif d + far_off <= _vision("far_m"):
				out[i] = NOTICED
		_views[key] = out
		return out
	var near := _vision("near_m")
	var eyes := walk.world_pos(c) + Vector3(0, 1.65, 0)
	var ahead := Vector2.ZERO if dir == ROUND else Vector2(WalkGrid.DIRS[dir]).normalized()
	var least := cos(deg_to_rad(_vision("half_angle_deg")))
	for t in _cells_round(c, near if dir == ROUND else _vision("far_m")):
		var i := walk.idx(t)
		var off := Vector2(t - c)
		var d := off.length()
		if not walk.walkable(t) or (dir != ROUND and d > 0.0 and off.dot(ahead) < least * d - 0.001):
			continue
		if d <= _vision("touch_m") or bal.clear_line(eyes, _spot_point(t)):
			out[i] = SEEN if d <= near or _lit.has(i) else NOTICED
	_views[key] = out
	return out


## Metres nearer than an average man a guard has to be to spot this one; less than 0
## for a clumsy one.
func hush(u: Unit) -> float:
	return stat_bonus(u, "stealth") if u != null else 0.0


## What all the guards see where they stand now, looking for this man (or an average one).
func watched(u: Unit = null) -> Dictionary:
	var steps: Array = []
	for id in guards:
		if _on_guard(id) and guards[id]["state"] != ALERT:
			steps.append([units[id].cell, guards[id]["dir"]])
	return _merge(steps, hush(u))


## What they will see on their coming turn if nothing disturbs them.
func watched_next(u: Unit = null) -> Dictionary:
	var steps: Array = []
	for id in guards:
		if _on_guard(id):
			steps.append_array(steps_of(id))
	return _merge(steps, hush(u))


func _merge(steps: Array, far_off: float) -> Dictionary:
	var out := {}
	for s in steps:
		var v := view(s[0], s[1], far_off)
		for i in v:
			if v[i] > out.get(i, 0):
				out[i] = v[i]
	return out


func _on_guard(id: int) -> bool:
	return not alarm and units[id].active()


## The guard's coming turn: [[cell, direction he looks there], ...].
func steps_of(id: int) -> Array:
	var gd: Dictionary = guards[id]
	var u: Unit = units[id]
	if gd["state"] == ALERT:
		return []
	var out: Array = []
	var budget := int(float(data.stealth["guard_move"]["search_m" if gd["state"] == SUSPICIOUS else "patrol_m"]) * 10)
	var way: Array = []
	if gd["state"] == SUSPICIOUS or u.cell != gd["beat"][gd["at"]]:
		var goal: Vector2i = gd["spot"] if gd["state"] == SUSPICIOUS else gd["beat"][gd["at"]]
		way = _way(u.cell, goal)
	elif gd["beat"].size() > 1:
		for k in budget / 10 + 2:
			way.append(gd["beat"][(gd["at"] + k) % gd["beat"].size()])
	for i in range(1, way.size()):
		budget -= walk.edge_cost(way[i - 1], way[i])
		if budget < 0:
			break
		out.append([way[i], _octant(way[i - 1], way[i])])
	while not out.is_empty() and _taken(out[-1][0], u):        # nobody stops on top of another
		out.pop_back()
	var end: Vector2i = out[-1][0] if not out.is_empty() else u.cell
	if gd["state"] == SUSPICIOUS:
		if way.size() < 2 or end == way[-1] or out.is_empty():
			out.append([end, ROUND])
	elif end == gd["beat"][gd["at"]] and not gd["look"].is_empty():
		out.append([end, int(gd["look"][(int(gd["turn"]) + 1) % gd["look"].size()])])
	elif out.is_empty():
		out.append([end, gd["dir"]])
	return out


func _taken(c: Vector2i, but: Unit) -> bool:
	return units.any(func(x): return x != but and x.active() and x.cell == c)


# --- our men's moves -------------------------------------------------------------------------

func carried_by(u: Unit) -> int:
	for id in bodies:
		if bodies[id]["by"] == u.id:
			return id
	return -1


## Sneaking makes no noise, running does. After the alarm everyone runs.
func set_running(u: Unit, on: bool) -> void:
	on = on and carried_by(u) < 0
	running[u.id] = on or alarm
	u.move_m = float(data.stealth["house_move"]["carry_m" if carried_by(u) >= 0 else ("run_m" if running[u.id] else "sneak_m")]) + stat_bonus(u, "stamina")


func in_scrub(c: Vector2i) -> bool:
	return walk.cell_mult[walk.idx(c)] > 1


## Before the alarm a man goes round what the guards are watching wherever he can;
## "safe" holds the cells he reaches that way.
func reachable(u: Unit) -> Dictionary:
	var any := super(u)
	if alarm:
		return any
	var shut := _occupied_except(u)
	shut.merge(watched(u))
	shut.erase(walk.idx(u.cell))
	var safe := walk.search([u.cell], move_budget(u) * leg_cost(u), shut)
	var dist: PackedInt32Array = any["dist"].duplicate()
	for i in dist.size():
		if safe["dist"][i] < WalkGrid.INF:
			dist[i] = safe["dist"][i]
	return {"dist": dist, "prev": any["prev"], "plain": any, "safe": safe}


func route(result: Dictionary, c: Vector2i) -> Array:
	if not result.has("safe"):
		return super(result, c)
	return walk.path_to(result["safe"] if result["safe"]["dist"][walk.idx(c)] < WalkGrid.INF else result["plain"], c)


## What walking this path would bring: {seen: step at which he is spotted, or -1,
## by: that guard's id, noticed: [guards who notice him first], heard: [guards]}.
func risk(u: Unit, path: Array) -> Dictionary:
	var out := {"seen": -1, "by": -1, "noticed": [], "heard": []}
	if alarm:
		return out
	for k in range(1, path.size()):
		var i := walk.idx(path[k])
		for id in guards:
			if not _on_guard(id) or guards[id]["state"] == ALERT:
				continue
			var level: int = view(units[id].cell, guards[id]["dir"], hush(u)).get(i, 0)
			if level == SEEN and out["by"] < 0:
				out["seen"] = k
				out["by"] = id
			elif level == NOTICED and not out["noticed"].has(id):
				out["noticed"].append(id)
			if running[u.id] and not out["heard"].has(id) and Vector2(units[id].cell - path[k]).length() <= float(data.stealth["noise"]["run"]):
				out["heard"].append(id)
		if out["by"] >= 0:
			break
	return out


func move_to(u: Unit, c: Vector2i) -> Array:
	if alarm:
		var fight := super(u, c)
		_check_outcome()
		return fight
	if not _can_act(u):
		return []
	var r := reachable(u)
	var cost := move_ap(u, r, c)
	if cost < 0 or cost > move_budget(u):
		return []
	var path := route(r, c)
	var why := risk(u, path)
	if why["seen"] >= 0:
		path = path.slice(0, why["seen"] + 1)
		var spent := 0
		for k in range(1, path.size()):
			spent += walk.edge_cost(path[k - 1], path[k])
		cost = ceili(float(spent) / leg_cost(u))
	u.ap -= cost
	u.cell = path[-1]
	_update_crouch(u)
	var ev: Array = [{"t": "move", "id": u.id, "path": path}]
	if running[u.id]:
		ev.append({"t": "noise", "at": u.cell, "radius": int(data.stealth["noise"]["run"])})
	for id in why["noticed"] + why["heard"]:
		if id != why["by"]:
			_make_suspicious(id, u.cell, ev)
	if why["by"] >= 0:
		_spot(why["by"], u, ev)
	_check_outcome()
	return ev


# --- guards' states -------------------------------------------------------------------------

func _make_suspicious(id: int, spot: Vector2i, ev: Array) -> void:
	var gd: Dictionary = guards[id]
	if not _on_guard(id) or gd["state"] == ALERT:
		return
	gd["spot"] = spot
	if gd["state"] == CALM:
		gd["state"] = SUSPICIOUS
		ev.append({"t": "guard", "id": id, "state": SUSPICIOUS})


## what: the man of ours or the body he has seen.
func _spot(id: int, what: Unit, ev: Array) -> void:
	var gd: Dictionary = guards[id]
	gd["state"] = ALERT
	gd["dir"] = _octant(units[id].cell, bodies[what.id]["cell"] if what.side == ENEMY else what.cell)
	if what.side == HOUSE:
		detections += 1
	else:
		body_found = true
	ev.append({"t": "guard", "id": id, "state": ALERT})
	ev.append({"t": "log", "text": "%s has %s! Silence him this turn, or he raises the alarm." % [units[id].name, ("spotted %s" % what.name) if what.side == HOUSE else "found a body"]})


func _noise(at: Vector2i, radius: float, ev: Array, spot := Vector2i(-1, -1)) -> void:
	ev.append({"t": "noise", "at": at, "radius": radius})
	for id in guards:
		if Vector2(units[id].cell - at).length() <= radius:
			_make_suspicious(id, at if spot.x < 0 else spot, ev)


## Newly dead guards leave bodies, and any guard looking that way sees one fall.
func _collect_bodies(ev: Array) -> void:
	for id in guards:
		var u: Unit = units[id]
		if u.alive or bodies.has(id):
			continue
		bodies[id] = {"cell": u.cell, "hidden": in_scrub(u.cell), "by": -1}
		for other in guards:
			if _on_guard(other) and guards[other]["state"] != ALERT and not bodies[id]["hidden"] \
					and view(units[other].cell, guards[other]["dir"]).get(walk.idx(u.cell), 0) == SEEN:
				_spot(other, u, ev)


func _entry_words() -> String:
	return "tumble out into the open"


func _raise_alarm(ev: Array) -> void:
	if alarm:
		return
	alarm = true
	for id in bodies:
		if bodies[id]["by"] >= 0:
			_lay(id, ev)
	for b in bands:
		b.start_count = band_alive(b)
		if b.enter_turn == NEVER:
			b.enter_turn = turn + (1 if b.id == bands.size() - 2 else 2)
	for u in units:
		if u.side == HOUSE:
			u.abilities = data.units["raider"]["loud_abilities"]
			set_running(u, true)
			if u.weapons.size() > 1 and u.weapon()["w"].get("silent", false):
				switch_weapon(u)
		if u.active():
			_update_crouch(u)
	ev.append({"t": "alarm"})
	ev.append({"t": "log", "text": "The alarm is up! Every man in the camp is awake. Set the charge if you still can, and get out."})


## The guards' turn while the camp is quiet: each walks a stretch of his round, or
## goes to look at what he noticed.
func end_turn() -> Array:
	if alarm:
		return super()
	if outcome != ONGOING or side_to_move != HOUSE:
		return []
	_start_turn(ENEMY)
	var walks: Array = []
	var ev: Array = []
	var shout: Unit = null
	for id in guards:
		if shout == null and _on_guard(id) and guards[id]["state"] == ALERT:
			shout = units[id]
	if shout != null:
		ev.append({"t": "log", "text": "%s shouts!" % shout.name})
		_raise_alarm(ev)
	else:
		for id in guards:
			if _on_guard(id):
				_take_turn(id, walks, ev)
	turn += 1
	_start_turn(HOUSE)
	plan_enemy()
	if not walks.is_empty():
		walks.append({"t": "group"})
	return walks + ev


func _take_turn(id: int, walks: Array, ev: Array) -> void:
	var gd: Dictionary = guards[id]
	var u: Unit = units[id]
	var was: int = gd["state"]
	var steps := steps_of(id)
	var path: Array = [u.cell]
	var arrived := false
	var stopped := false
	for s in steps:
		if s[0] != u.cell:
			u.cell = s[0]
			path.append(u.cell)
		arrived = s[1] == ROUND
		if not arrived:
			gd["dir"] = s[1]
		var v := view(u.cell, s[1])
		for b in bodies:
			if gd["state"] != ALERT and not bodies[b]["hidden"] and bodies[b]["by"] < 0 and v.get(walk.idx(bodies[b]["cell"]), 0) == SEEN:
				_spot(id, units[b], ev)
		for h in living(HOUSE):
			var level: int = view(u.cell, s[1], hush(h)).get(walk.idx(h.cell), 0)
			if gd["state"] == ALERT or level == 0:
				continue
			if level == SEEN:
				_spot(id, h, ev)
			else:
				stopped = true
				_make_suspicious(id, h.cell, ev)
		if gd["state"] == ALERT or (stopped and was == CALM):
			break
	# He may have been stopped where a comrade stands, who had not moved on yet.
	while path.size() > 1 and _taken(u.cell, u):
		path.pop_back()
		u.cell = path[-1]
	if path.size() > 1:
		walks.append({"t": "move", "id": id, "path": path})
	gd["turn"] += 1
	if was == CALM:
		var on: int = gd["beat"].find(u.cell)
		for k in gd["beat"].size():                    # the round may cross itself: the next time round
			if gd["beat"][(gd["at"] + k) % gd["beat"].size()] == u.cell:
				on = (gd["at"] + k) % gd["beat"].size()
				break
		if on >= 0:
			gd["at"] = on
	elif arrived and not stopped and gd["state"] == SUSPICIOUS:
		gd["state"] = CALM
		ev.append({"t": "guard", "id": id, "state": CALM})


# --- fighting ------------------------------------------------------------------------------------

func shoot(u: Unit, target: Unit) -> Array:
	if alarm:
		return super(u, target)
	if carried_by(u) >= 0:
		return []
	var before := {}
	for id in guards:
		before[id] = units[id].hp
	var ev := super(u, target)
	if ev.is_empty() or u.side != HOUSE:
		return ev
	attacks += 1
	if not is_quiet(u):
		_collect_bodies([])
		_raise_alarm(ev)
		plan_enemy()
		return ev
	for n in _shot_noises(u, target):
		_noise(n[0], n[1], ev, n[2])
	for id in guards:                                     # a rifle bullet may go on into a second man
		if _on_guard(id) and units[id].hp < before[id] and guards[id]["state"] != ALERT:
			_spot(id, u, ev)
	_collect_bodies(ev)
	return ev


## What a quiet shot sounds like: [[where, how far it is heard, where that sends them]].
func _shot_noises(u: Unit, target: Unit) -> Array:
	var n: Dictionary = data.stealth["noise"]
	if u.weapon()["w"].get("silent", false):
		return [[target.cell, float(n["crossbow"]), u.cell]]
	return [[target.cell, float(n["rifle_strike"]), target.cell], [u.cell, float(n["rifle_shot"]), u.cell]]


## Guards besides the target who would hear it.
func hear_shot(u: Unit, target: Unit) -> Array:
	var noises := _shot_noises(u, target)
	return guards.keys().filter(func(id): return id != target.id and _on_guard(id) \
			and noises.any(func(x): return Vector2(units[id].cell - x[0]).length() <= x[1]))


## Nobody ducks from shots he does not hear.
func _suppress_along(by_side: int, from: Vector3, to: Vector3, points: int) -> Array:
	return super(by_side, from, to, points) if alarm else []


## Chance (0 to 1) that the next shot from the weapon in hand kills.
func kill_chance(u: Unit, target: Unit) -> float:
	var kills := 0
	for s in HIT_SAMPLES:
		var hp := target.hp
		var caught := _comrades_caught(u, target, SimRng.new(COMRADE_SALT + s * 131 + u.id * 1009 + target.id * 17))
		for shot in _shots_for(u):
			var rng := SimRng.new(0x51A7 + s * 131 + shot["r"] * 7 + u.id * 1009 + target.id * 17)
			for res in _fire_round(u, target, shot["r"], rng, false, caught, shot["man"]):
				for h in res["hits"]:
					if h[0] == target.id and h[2] != "shield":
						hp -= _bullet_wound(u.weapon(), h, target)
		kills += 1 if hp <= 0 else 0
	return float(kills) / HIT_SAMPLES


func reload(u: Unit) -> Array:
	return [] if u.weapon()["w"].get("silent", false) else super(u)      # one cassette each


# --- what our men can do besides ---------------------------------------------------------------

func ability_problem(u: Unit, key: String) -> String:
	if key == "aim" and carried_by(u) >= 0:
		return "his hands are full: put the body down first"
	if key in ["aim", "overwatch", "take_cover"] or data.abilities[key]["target"] == "enemy" and key != "takedown":
		return super(u, key)
	if not _can_act(u) or not u.abilities.has(key):
		return "not now"
	if u.ap < int(data.abilities[key]["ap"]):
		return "not enough AP"
	if key in ["takedown", "pebble", "set_charge"] and carried_by(u) >= 0:
		return "his hands are full: put the body down first"
	if key == "body" and carried_by(u) < 0 and _body_beside(u) < 0:
		return "no body within reach"
	if key == "set_charge":
		if charge_set:
			return "it is set already"
		if not by_store(u.cell):
			return "stand next to the ammunition crates"
	return ""


func by_store(c: Vector2i) -> bool:
	return layout["store"].any(func(s): return Vector2(s - c).length() <= float(data.abilities["set_charge"]["range_m"]))


## An empty box within his reach, or -1.
func box_beside(u: Unit) -> int:
	for i in boxes.size():
		if boxes[i] < 0 and layout["boxes"][i].any(func(c): return Vector2(c - u.cell).length() <= float(data.abilities["body"]["range_m"])):
			return i
	return -1


func box_at(c: Vector2i) -> int:
	for i in boxes.size():
		if layout["boxes"][i].has(c):
			return i
	return -1


func _body_beside(u: Unit) -> int:
	for id in bodies:
		if bodies[id]["by"] < 0 and not boxes.has(id) and Vector2(bodies[id]["cell"] - u.cell).length() <= float(data.abilities["body"]["range_m"]):
			return id
	return -1


func use_ability(u: Unit, key: String, target: Unit = null) -> Array:
	if key in ["aim", "overwatch", "take_cover"]:
		return super(u, key, target)
	if ability_problem(u, key) != "" or ability_target_problem(u, key, target) != "" or data.abilities[key]["target"] == "cell":
		return []
	u.ap -= int(data.abilities[key]["ap"])
	var ev: Array = [{"t": "ability", "id": u.id, "key": key, "target": target.id if target != null else -1}]
	match key:
		"takedown":
			attacks += 1
			ev.append({"t": "melee", "id": u.id, "target": target.id, "dmg": 0})
			target.hp = 0
			target.alive = false
			ev.append({"t": "death", "id": target.id})
			ev.append({"t": "log", "text": "%s silences %s." % [u.name, target.name]})
			_noise(target.cell, float(data.stealth["noise"]["takedown"]), ev)
			_collect_bodies(ev)
		"body":
			var id := carried_by(u)
			if id >= 0:
				_lay(id, ev, box_beside(u))
			else:
				id = _body_beside(u)
				bodies[id]["by"] = u.id
				bodies[id]["hidden"] = false
				ev.append({"t": "take", "id": u.id, "body": id})
			set_running(u, false)
		"set_charge":
			charge_set = true
			ev.append({"t": "charge", "id": u.id})
			ev.append({"t": "log", "text": "The charge is set, on a long fuse. Now get everyone back to the scrub."})
	return ev


## box: the one it goes into, or -1 for the ground at his feet.
func _lay(id: int, ev: Array, box := -1) -> void:
	var b: Dictionary = bodies[id]
	var who: int = b["by"]
	b["by"] = -1
	b["cell"] = units[who].cell if box < 0 else layout["boxes"][box][0]
	b["hidden"] = box >= 0 or in_scrub(b["cell"])
	if box >= 0:
		boxes[box] = id
	ev.append({"t": "lay", "id": who, "body": id, "cell": b["cell"], "hidden": b["hidden"], "box": box})


## Why a pebble can't be thrown there, or "".
func pebble_problem(u: Unit, c: Vector2i) -> String:
	if not walk.walkable(c):
		return "nothing to land on there"
	if Vector2(c - u.cell).length() > float(data.abilities["pebble"]["range_m"]):
		return "too far (%d m at most)" % int(data.abilities["pebble"]["range_m"])
	return ""


func throw_pebble(u: Unit, c: Vector2i) -> Array:
	if ability_problem(u, "pebble") != "" or pebble_problem(u, c) != "":
		return []
	u.ap -= int(data.abilities["pebble"]["ap"])
	var ev: Array = [{"t": "ability", "id": u.id, "key": "pebble", "target": -1}]
	_noise(c, float(data.stealth["noise"]["pebble"]), ev)
	return ev


# --- how it ends ----------------------------------------------------------------------------------

func everyone_out() -> bool:
	return living(HOUSE).all(func(u): return layout["exit"].has_point(u.cell))


## Goes home without setting the charge. Only from the scrub.
func call_off() -> bool:
	if outcome != ONGOING or not everyone_out():
		return false
	called_off = true
	outcome = LOST
	return true


func _check_outcome() -> void:
	if outcome != ONGOING:
		return
	if living(HOUSE).is_empty():
		outcome = LOST
	elif charge_set and everyone_out():
		outcome = WON


## Is this bonus still to be had? (True at the end: it was earned.)
func bonus_kept(key: String) -> bool:
	match key:
		"unseen":
			return detections == 0
		"no_bodies":
			return not body_found             # one that nobody finds costs nothing
		"no_combat":
			return attacks == 0
	return false


## {done, quiet: the store is blown and nobody raised the alarm, bonuses: [keys earned], xp}.
func results() -> Dictionary:
	var out := {"done": outcome == WON, "quiet": outcome == WON and not alarm, "bonuses": [], "xp": 0}
	if out["quiet"]:
		out["xp"] = int(data.stealth["main_xp"])
		for b in data.stealth["bonuses"]:
			if b["on"] and bonus_kept(b["key"]):
				out["bonuses"].append(b["key"])
				out["xp"] += int(b["xp"])
	return out


# --- parts of a battle that wait for the alarm -------------------------------------------------------

func _check_morale() -> Array:
	return super() if alarm else []


func plan_enemy() -> void:
	if alarm:
		super()


func intent(b: Band) -> Dictionary:
	return super(b) if alarm else {"kind": "", "target": -1}


## Until the alarm our men keep low and the guards stand up straight.
func _update_crouch(u: Unit) -> void:
	if alarm or not walk.walkable(u.cell):
		super(u)
		return
	u.crouched = u.side == HOUSE and not running.get(u.id, false) and carried_by(u) < 0
	u.height = u.stand_height * (float(stance_rule(KNEEL)["height_pct"]) / 100.0 if u.crouched else 1.0)


## Sneaking has its own rules; stances are for the fight once the alarm is up.
func stance_problem(u: Unit, to: int) -> String:
	return super(u, to) if alarm else "they already keep low"
