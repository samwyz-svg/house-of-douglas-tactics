## Enemy turn v2: each band makes a plan at the start of the player's turn, the
## player sees it, and the band keeps to it.
## - charge:  spearmen within two moves run at one House unit (double move, all
##            AP) and strike on contact; riders do so within one gallop.
## - shoot:   riflemen who can see their man stand and fire at him, reloading as
##            needed. If he has got out of sight they walk toward him instead.
##            Old guns fire once, then fight as spearmen.
## - advance: everyone walks toward the nearest of the House and does not attack.
## - waver:   a band whose leader has just been killed stands where it is.
## - enter:   a band about to step out of the scrub, which then walks forward.
## Whatever the plan, a man already in contact strikes. If the unit a band was
## after is gone, the band turns on the nearest one left.
## - A man stepping into view of a House unit on overwatch is shot at there. If
##   he is killed or pinned he goes no further.
## - Suppressed men advance but do not charge; pinned men lie flat for a turn, then
##   come on again. A band gone wild at its leader's death charges, suppressed or not.
## - A broken band runs for its own map edge (north at Tofrek) and leaves the map, but
##   most turn round after a turn and come back once (BattleSim.regroup_bands).
## - In a big battle the commander stays out of it until a band has broken. Then he
##   comes to where he can see the House and, before anyone moves on the turn after,
##   brings that band back (BattleSim.rally_band). He does not run with his own band.
## Every member is still a separate body that bullets can hit.
##
## In a mission a band can have orders (Band.orders):
##   hold       it stays at its posts. Riflemen fire at whoever comes within fire_m and
##              anyone who has hurt them; spearmen run at whoever comes within sally_m.
##   until      after this turn its orders lapse and it comes on like any other.
##   stand      it never breaks.
##   asleep     nothing until the alarm, and then wake_after turns more.
##   alarm      what it does wake_after turns after the alarm: "hunt" comes for the House,
##              "bolt" makes for its map edge.
##   crew       the fixed gun it serves (number): if the gunner falls the next man steps up.
##   sneak      raiders in the dark: they make for the stores and set them on fire.
## Plans for these: hold, asleep, bolt and sneak.
class_name EnemyAI
extends RefCounted

var sim: BattleSim
# One band's step, in the order it is played back: moves up to the point where
# overwatch opens up, that fire, then the rest.
var _pre: Array = []
var _reaction: Array = []
var _post: Array = []
var _occupied := {}      # cell index -> unit id
var _flee_fields := {}   # map edge -> distance field
var _fields := {}        # House unit id -> distance field, -1 = to the nearest of them


func _init(s: BattleSim) -> void:
	sim = s


## Whoever of the House is worth fighting. Captives are left where they are.
func _foes() -> Array:
	return sim.living(BattleSim.HOUSE).filter(func(h): return not h.bound)


## Decides what every band will do on the coming enemy turn.
func make_plans() -> void:
	for b in sim.bands:
		plan_band(b)


func plan_band(b: BattleSim.Band) -> void:
	b.plan = {}
	if sim.turn > int(b.orders.get("until", 999)):
		b.orders = {}
	var house: Array = _foes()
	if house.is_empty() or b.broken:
		return
	if b.enter_turn == sim.turn and b.members.any(func(id): return sim.units[id].waiting):
		b.plan = {"kind": "enter", "target": -1}
		return
	var men: Array = b.members.map(func(id): return sim.units[id]).filter(func(u): return u.active())
	for order in ["asleep", "bolt", "sneak"]:
		if not men.is_empty() and (b.asleep if order == "asleep" else b.orders.get(order, false)):
			b.plan = {"kind": order, "target": -1}
			return
	if not men.is_empty():
		b.plan = {"kind": "waver", "target": -1} if sim.mood(b) == "waver" else _plan_for(b, men, house)


func _plan_for(b: BattleSim.Band, men: Array, house: Array) -> Dictionary:
	# Riflemen first: whoever most of them can see. Men gone wild don't stop to shoot.
	var guns: Array = men.filter(func(u): return b.kind != "riders" and sim.mood(b) != "fury" and _can_fire(u))
	var best := -1
	var best_score := 0.0
	# A stealthy man draws less attention: they would rather go for somebody else.
	var draws := func(h) -> float: return 1.0 - sim.stat_points(h, "stealth") * sim.data.stat("stealth")["draws_pct"] / 100.0
	if b.holds():                        # and people lying low go unnoticed until the bands arrive
		house = house.filter(func(h): return h.fights() and _provoked(b, men, h))
	var hard := 1.0 - float(sim.data.abilities["take_cover"]["dodge_pct"]) / 100.0
	for h in house:
		var n := 0
		var worth := 0.0          # men behind cover make a poor target
		var near := INF
		for u in guns:
			if _in_sight(u, h):
				n += 1
				worth += (3.0 if u.weapon()["w"].has("blast") and h.weapons.any(func(e): return e.has("gun")) else 1.0) * draws.call(h) * (hard if sim.covered_from(h, u) else 1.0)
				near = minf(near, sim.distance_m(u, h))
		if n * 3 >= guns.size() and n > 0 and worth - near / 1000.0 > best_score:
			best = h.id
			best_score = worth - near / 1000.0
	if best >= 0:
		return {"kind": "shoot", "target": best}
	if not guns.is_empty():
		return {"kind": "hold" if b.holds() else "advance", "target": -1}
	# Everyone else: whoever the most men can run down.
	var most := 0.0
	var least := INF
	for h in house:
		if b.holds() and men.all(func(u): return sim.distance_m(u, h) > float(b.orders.get("sally_m", 8))):
			continue
		if men.all(func(u): return sim.distance_m(u, h) * 10.0 > _charge_reach(u)):
			continue
		var dist: PackedInt32Array = _field(h.id)["dist"]
		var n := 0
		var total := 0.0
		for u in men:
			var here := dist[sim.walk.idx(u.cell)]
			total += minf(here, 1.0e5)
			if here <= _charge_reach(u):
				n += 1
		var worth: float = n * draws.call(h)
		if n * 3 >= men.size() and n > 0 and (worth > most or (worth == most and total < least)):
			most = worth
			least = total
			best = h.id
	return {"kind": "charge" if most > 0 else ("hold" if b.holds() else "advance"), "target": best}


## A band that holds its ground lets the House come on until it is close, unless it has
## already been hurt.
func _provoked(b: BattleSim.Band, men: Array, h: BattleSim.Unit) -> bool:
	var near := float(b.orders.get("fire_m", 30))
	return sim.band_alive(b) < b.start_count or men.any(func(u): return u.hp < u.hp_max or sim.distance_m(u, h) <= near)


## How far a man can run and still strike: two moves, or one gallop.
func _charge_reach(u: BattleSim.Unit) -> int:
	return sim.ap_per_turn * sim.leg_cost(u) * (1 if u.kind == "riders" else 2)


## A muzzle-loader takes several turns to load, so after his one shot a man with an
## old gun goes in with the spear instead of standing there with it empty.
func _can_fire(u: BattleSim.Unit) -> bool:
	return not u.weapons.is_empty() and (u.weapon()["mag"] > 0 or not sim.out_of_rounds(u.weapon())) and (u.weapon()["mag"] > 0 or sim.reload_ap(u) <= sim.ap_per_turn)


func _in_sight(u: BattleSim.Unit, h: BattleSim.Unit) -> bool:
	return sim.distance_m(u, h) <= float(u.weapon()["w"].get("effective_range_m", 300)) and sim.can_see(u, h)


## The unit the band is after; the nearest one left if that one is gone.
func _quarry(b: BattleSim.Band, u: BattleSim.Unit) -> BattleSim.Unit:
	var id: int = b.plan.get("target", -1)
	if id >= 0 and sim.units[id].active():
		return sim.units[id]
	var best: BattleSim.Unit = null
	for h in _foes():
		if best == null or sim.distance_m(u, h) < sim.distance_m(u, best):
			best = h
	if best != null and id >= 0:
		b.plan["target"] = best.id
	return best


func _field(id: int) -> Dictionary:
	if not _fields.has(id):
		_fields[id] = _field_to_house(id)
	return _fields[id]


func run() -> Array:
	var events: Array = []
	for u in sim.units:
		if u.active():
			_occupied[sim.walk.idx(u.cell)] = u.id
	var house: Array = _foes()
	if house.is_empty():
		return events
	events.append_array(sim.rally_band())
	events.append_array(sim.regroup_bands())
	for b in sim.bands:
		if sim.band_alive(b) == 0:
			continue
		_pre = []
		_reaction = []
		_post = []
		for id in b.members:
			var u: BattleSim.Unit = sim.units[id]
			if not u.active() or u.ap <= 0:
				continue
			if b.asleep:
				continue
			if b.broken and u.id != sim.commander:
				_post.append_array(_flee(u, b.exit))
			else:
				_post.append_array(_act(u, b))
			if _foes().is_empty():
				break
		events.append_array(_pre)
		if not _reaction.is_empty():
			events.append_array(_reaction)
			events.append({"t": "group"})
		events.append_array(_post)
		events.append_array(_summary(b, _reaction + _post))
		events.append_array(sim._check_morale())
		events.append({"t": "group"})
		if _foes().is_empty():
			break
	return events


func _act(u: BattleSim.Unit, b: BattleSim.Band) -> Array:
	var ev: Array = []
	# Already in contact: strike twice.
	var foe := null if u.asleep else _foe_in_reach(u)
	if foe != null:
		for i in 2:
			if foe == null or u.ap <= 0:
				break
			ev.append_array(_attack(u, foe))
			if not u.alive:
				return ev
			foe = _foe_in_reach(u)
		return ev
	if u.id == sim.commander:
		return _command(u)
	var kind: String = b.plan.get("kind", "advance")
	if kind == "bolt":
		return _flee(u, b.exit)
	if kind == "sneak":
		return _sneak(u)
	if b.orders.has("crew") and _serve(u, b, ev):
		return ev
	if kind in ["waver", "asleep", "hold"] or kind == "enter" and b.orders.has("crew"):
		u.ap = 0
		return ev
	var quarry := _quarry(b, u)
	if kind == "shoot":
		if u.weapons.is_empty():      # the leader stays with his riflemen
			u.ap = 0
			return ev
		if quarry != null and _can_fire(u) and _in_sight(u, quarry):
			var e: Dictionary = u.weapon()
			if e["mag"] <= 0 and sim.reload_ap(u) <= u.ap:
				u.ap -= sim.reload_ap(u)
				sim.load_weapon(e)
			if e["mag"] > 0 and u.ap >= sim.shot_ap(u):
				ev.append_array(_shoot(u, quarry))
			return ev
		if b.holds():
			u.ap = 0
			return ev
	# Walk or run at the one they are after, or at anyone if he can't be reached.
	var dist: PackedInt32Array = _field(quarry.id if kind == "charge" and quarry != null else -1)["dist"]
	if dist[sim.walk.idx(u.cell)] >= WalkGrid.INF:
		dist = _field(-1)["dist"]
	var budget := u.ap * sim.leg_cost(u)
	var charging := kind == "charge" and sim.will_charge(u, u.held_back)
	if charging and b.kind != "riders":
		budget *= 2
	var path := _step_down(u, dist, budget)
	if path.size() > 1:
		ev.append_array(_advance(u, path))
	u.ap = 0
	if not u.active() or sim.suppression_level(u) == BattleSim.PINNED:
		return ev
	foe = _foe_in_reach(u)
	if foe != null and charging:
		u.ap = 1
		ev.append_array(_attack(u, foe))
	return ev


## The gunner stays at his gun, and if there is none the next man steps up to it. True
## if that was this man's turn.
func _serve(u: BattleSim.Unit, b: BattleSim.Band, ev: Array) -> bool:
	var gun: BattleSim.FixedGun = sim.guns[int(b.orders["crew"])]
	if gun.wrecked or not gun.here or u.cell == gun.cell or _occupied.has(sim.walk.idx(gun.cell)):
		return false
	var dist: PackedInt32Array = sim.walk.search([gun.cell], 200, {})["dist"]
	if dist[sim.walk.idx(u.cell)] >= WalkGrid.INF:
		return false
	var path := _step_down(u, dist, u.ap * sim.leg_cost(u), true)
	if path.size() > 1:
		ev.append_array(_advance(u, path))
	u.ap = 0
	return true


## A raider makes for the nearest store that still stands and sets it alight on the turn
## after he reaches it. Nobody hears or sees of it until he shows himself.
func _sneak(u: BattleSim.Unit) -> Array:
	var ev: Array = []
	var left: Array = range(sim.goal.stores.size()).filter(func(n): return not sim.goal.burnt[n])
	var beside: Array = left.filter(func(n): return Vector2(sim.goal.stores[n] - u.cell).length() <= 2.3)
	if not beside.is_empty():
		u.ap = 0
		sim.goal.burnt[beside[0]] = true
		if u.hidden:
			u.hidden = false
			ev.append({"t": "reveal", "id": u.id, "cell": u.cell})
		sim.night["fires"].append([sim.goal.stores[beside[0]], 7.0])
		ev.append({"t": "store", "n": beside[0]})
		ev.append({"t": "log", "text": "The raiders have set a store on fire!"})
		return ev
	if not _fields.has("stores"):
		var sources: Array = []
		for n in left:
			for z in range(-2, 3):
				for x in range(-2, 3):
					var c: Vector2i = sim.goal.stores[n] + Vector2i(x, z)
					if sim.walk.walkable(c):
						sources.append(c)
		_fields["stores"] = sim.walk.search(sources, WalkGrid.INF - 1, {})
	var path := _step_down(u, _fields["stores"]["dist"], u.ap * sim.leg_cost(u))
	u.ap = 0
	var shown := 0
	if u.hidden:
		for i in range(1, path.size()):
			_move(u, [path[i]])
			shown = i
			var seen := sim.look_round()
			if not seen.is_empty():
				_pre.append_array(seen)
				break
		if u.hidden:
			return ev
	if shown < path.size() - 1:
		ev.append_array(_advance(u, path.slice(shown)))
	else:
		_reaction.append_array(sim.react_to(u))
		if not u.alive:
			_occupied.erase(sim.walk.idx(u.cell))
	return ev


## The answer to a blow that missed may be the end of him.
func _attack(u: BattleSim.Unit, foe: BattleSim.Unit) -> Array:
	var ev := sim.melee_attack(u, foe)
	if not u.alive:
		_occupied.erase(sim.walk.idx(u.cell))
	return ev


## The commander stays where he came on until he has a broken band to bring back.
## Then he comes forward until he can see the House, which he needs to do to command.
func _command(u: BattleSim.Unit) -> Array:
	var ev: Array = []
	if sim.rally_wanted() and not sim.in_view(u):
		var path := _until_in_view(u, _step_down(u, _field(-1)["dist"], u.ap * sim.leg_cost(u), true))
		if path.size() > 1:
			ev.append_array(_advance(u, path))
	u.ap = 0
	return ev


## The path as far as the first free cell a House unit can see, and no nearer to the
## House than his stand-off distance.
func _until_in_view(u: BattleSim.Unit, path: Array) -> Array:
	var gap := float(sim.data.rule("commander_standoff_m"))
	var from := u.cell
	var last := 0
	for i in range(1, path.size()):
		u.cell = path[i]
		if _foes().any(func(h): return sim.distance_m(u, h) < gap):
			break
		if not _occupied.has(sim.walk.idx(path[i])):
			last = i
			if sim.in_view(u):
				break
	u.cell = from
	return path.slice(0, last + 1)


## Walks the path, drawing overwatch fire at the first step where someone can
## shoot. Returns the events that come after that fire.
func _advance(u: BattleSim.Unit, path: Array) -> Array:
	for i in range(1, path.size()):
		_move(u, [path[i]])
		var fire := sim.react_to(u)
		if fire.is_empty():
			continue
		_pre.append({"t": "move", "id": u.id, "path": path.slice(0, i + 1)})
		_reaction.append_array(fire.filter(func(e): return e["t"] != "log" or e["text"].ends_with("!")))
		if not u.alive:
			_occupied.erase(sim.walk.idx(u.cell))
			return []
		if sim.suppression_level(u) == BattleSim.PINNED or i == path.size() - 1:
			return []
		_move(u, path)
		return [{"t": "move", "id": u.id, "path": path.slice(i)}]
	_pre.append({"t": "move", "id": u.id, "path": path})
	return []


## Panicked horses bolt for a quiet edge (at Tofrek north, toward the coast, as the
## real transport animals did), weaving round anything in the way, and leave the map.
func stampede() -> Array:
	for u in sim.units:
		if u.active():
			_occupied[sim.walk.idx(u.cell)] = u.id
	var ev: Array = []
	for u in sim.living(BattleSim.NEUTRAL):
		ev.append_array(_flee(u, sim.herd_exit, u.move_m * 10.0))
	return ev


func _summary(b: BattleSim.Band, ev: Array) -> Array:
	var shots := 0
	var hits := 0
	var where := {}           # part hit -> how often
	var strikes := 0
	var answers := 0          # blows that missed and were paid back
	var downs := 0
	var watch_rounds := 0
	var watch_kills := 0
	var by_hand := false
	for e in ev:
		if e["t"] in ["shot", "melee"]:
			by_hand = e["t"] == "melee"
		match e["t"]:
			"shot":
				if sim.units[e["id"]].side == BattleSim.HOUSE:
					watch_rounds += 1
				else:
					shots += 1
			"melee":
				if e["back"]:
					answers += 0 if e["miss"] else 1
				else:
					strikes += 1
			"hit":
				if sim.units[e["id"]].side == BattleSim.HOUSE:
					hits += 1
					if e["part"] != "":
						where[e["part"]] = where.get(e["part"], 0) + 1
			"death":
				if sim.units[e["id"]].side == BattleSim.HOUSE:
					downs += 1
				elif not by_hand:
					watch_kills += 1
	var out: Array = []
	if watch_rounds > 0:
		out.append({"t": "log", "text": "Overwatch opens up on %s: %d down." % [b.name, watch_kills]})
	if shots > 0:
		out.append({"t": "log", "text": "%s fires %d shots." % [b.name, shots]})
	if strikes > 0:
		out.append({"t": "log", "text": "%s strikes %d time%s in close combat." % [b.name, strikes, "" if strikes == 1 else "s"]})
	if answers > 0:
		out.append({"t": "log", "text": "The House strikes back %d time%s." % [answers, "" if answers == 1 else "s"]})
	if hits > 0:
		out.append({"t": "log", "text": "The House takes %d wound%s%s." % [hits, "" if hits == 1 else "s",
			"" if where.is_empty() else ": " + ", ".join(where.keys().map(func(p): return p if hits == 1 else "%s %d" % [p, where[p]]))]})
	return out


func _shoot(u: BattleSim.Unit, target: BattleSim.Unit) -> Array:
	# The sim's shoot() requires it to be this side's turn; it is.
	var ev := sim.shoot(u, target)
	# Shots can destroy walls: occupancy stays valid, the field is rebuilt next turn.
	return ev.filter(func(e): return e["t"] != "log")


func _flee(u: BattleSim.Unit, edge: String, budget := -1.0) -> Array:
	if not _flee_fields.has(edge):
		_flee_fields[edge] = _field_to_edge(edge)
	var dist: PackedInt32Array = _flee_fields[edge]["dist"]
	var path := _step_down(u, dist, int(budget) if budget >= 0.0 else u.ap * sim.leg_cost(u), true)
	var ev: Array = []
	if path.size() > 1:
		_move(u, path)
		ev.append({"t": "move", "id": u.id, "path": path})
	u.ap = 0
	if _from_edge(u.cell, edge) <= 1:
		u.fled = true
		_occupied.erase(sim.walk.idx(u.cell))
		ev.append({"t": "fled", "id": u.id})
	return ev


func _move(u: BattleSim.Unit, path: Array) -> void:
	_occupied.erase(sim.walk.idx(u.cell))
	var from: Vector2i = path[-2] if path.size() > 1 else u.cell
	u.cell = path[-1]
	sim.turn_to(u, from)
	_occupied[sim.walk.idx(u.cell)] = u.id
	sim._update_crouch(u)


## Greedy walk downhill on a distance field, avoiding occupied cells. through:
## push past men of the same side, stopping only on a free cell. Men who run must:
## in a narrow gap they and the band charging in would otherwise block each other
## for good.
func _step_down(u: BattleSim.Unit, dist: PackedInt32Array, budget: int, through := false) -> Array:
	var path: Array = [u.cell]
	var c := u.cell
	var spent := 0
	var walk := sim.walk
	while true:
		var here: int = dist[walk.idx(c)]
		if here == 0:
			break
		var best := Vector2i(-1, -1)
		var best_d := here
		var best_cost := 0
		for d in WalkGrid.DIRS:
			var nb: Vector2i = c + d
			if not walk.in_bounds(nb):
				continue
			var j := walk.idx(nb)
			if dist[j] >= best_d or (_occupied.has(j) and not (through and sim.units[_occupied[j]].side == u.side)):
				continue
			var e := walk.edge_cost(c, nb)
			if e < 0:
				continue
			best = nb
			best_d = dist[j]
			best_cost = e
		if best.x < 0 or spent + best_cost > budget:
			break
		spent += best_cost
		c = best
		path.append(c)
		if u.side == BattleSim.ENEMY and _foe_in_reach_at(u, c):
			break
	while path.size() > 1 and _occupied.has(walk.idx(path[-1])):
		path.pop_back()
	return path


## Walking distance to the cells round one House unit, no further out than any
## enemy can charge, or round all of them from everywhere (-1).
func _field_to_house(id: int) -> Dictionary:
	var sources: Array = []
	var blocked := {}
	var house: Array = _foes()
	for h in sim.living(BattleSim.HOUSE):
		blocked[sim.walk.idx(h.cell)] = true
	for h in house if id < 0 else [sim.units[id]]:
		for d in WalkGrid.DIRS:
			var c: Vector2i = h.cell + d
			if sim.walk.walkable(c) and not blocked.has(sim.walk.idx(c)):
				sources.append(c)
	var furthest := WalkGrid.INF - 1
	if id >= 0:
		furthest = 0
		for u in sim.living(BattleSim.ENEMY):
			furthest = maxi(furthest, _charge_reach(u))
	return sim.walk.search(sources, furthest, blocked)


func _from_edge(c: Vector2i, edge: String) -> int:
	match edge:
		"s":
			return sim.walk.h - 1 - c.y
		"w":
			return c.x
		"e":
			return sim.walk.w - 1 - c.x
	return c.y


func _field_to_edge(edge: String) -> Dictionary:
	var sources: Array = []
	for i in sim.walk.w * sim.walk.h:
		var c := sim.walk.cell_of(i)
		if _from_edge(c, edge) == 0 and sim.walk.walkable(c):
			sources.append(c)
	return sim.walk.search(sources, WalkGrid.INF - 1, {})


func _foe_in_reach(u: BattleSim.Unit) -> BattleSim.Unit:
	var best: BattleSim.Unit = null
	for h in _foes():
		if sim.in_reach(u, h) and (best == null or h.hp < best.hp):
			best = h
	return best


func _foe_in_reach_at(u: BattleSim.Unit, c: Vector2i) -> bool:
	var reach := 1.5 if u.melee.is_empty() else float(u.melee["reach_m"]) + 0.5
	for h in _foes():
		if Vector2(h.cell - c).length() <= reach:
			return true
	return false
