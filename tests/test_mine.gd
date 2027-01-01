## The one-squad contract in the old mine: the maps, the dark, the roof, blowing a way
## in, the strongbox, and what becomes of a man who goes down.
extends TestBase

const Bot := preload("res://sim/mine_bot.gd")

var data: GameData


func _mine(number := 1, level := "normal") -> MineSim:
	if data == null:
		data = GameData.load_all()
	data.difficulty = level
	var made := MineSim.prepare(data, {"map": number, "party": Bot.party(data)})
	return MineSim.open(data, made["grid"], made["layout"])


func _light(s: MineSim) -> void:
	s.explored.fill(1)


## Stands a man somewhere, no questions asked.
func _put(s: MineSim, u: BattleSim.Unit, c: Vector2i) -> void:
	u.cell = c
	s._update_crouch(u)


func _gang(s: MineSim, room: int) -> Array:
	return s._bands_in(room).map(func(b): return b.members.map(func(id): return s.units[id])).reduce(func(a, b): return a + b, [])


func _event(ev: Array, kind: String) -> bool:
	return ev.any(func(e): return e["t"] == kind)


func test_maps() -> void:
	data = GameData.load_all()
	var sizes := {}
	for number in range(1, 13):
		var made := MineMap.build(data, number)
		check(not made.is_empty(), "mine %d can be dug" % number)
		var lay: Dictionary = made["layout"]
		var n: int = lay["rooms"].size()
		sizes[n] = true
		check(n >= 5 and n <= 8, "5 to 8 rooms")
		check(lay["goods_room"] != 0 and lay["shaft_room"] != lay["goods_room"], "the goods, the shaft and the way in are apart")
		var rock := int(data.material_by_key["mine_rock"]["id"])
		check(MineMap.loose_roof(made["grid"], rock, lay["props"], {}, Rect2i(0, 0, 64, 64), 6.0).is_empty(), "every roof is held up at first")
	check(sizes.size() > 1, "not always as many rooms")
	check_eq(MineMap.build(data, 3)["grid"].checksum(), MineMap.build(data, 3)["grid"].checksum(), "the same number digs the same mine")


func test_the_dark() -> void:
	var s := _mine()
	check_eq(s.living(BattleSim.HOUSE).size(), 6, "six men")
	check(s.units.filter(func(u): return u.side == BattleSim.HOUSE and not u.nco).all(func(u): return s.led_by(u) != null), "the sergeant leads them all")
	check(s.living(BattleSim.ENEMY).all(func(e): return e.hidden), "nobody in sight at the start")
	var goal: Rect2i = s.layout["rooms"][s.layout["goods_room"]]["rect"]
	check(not s.seen(goal.get_center()), "nor the goods room")
	check(s.move_to(s.living(BattleSim.HOUSE)[0], goal.get_center()).is_empty(), "nobody walks where he has not looked")


func test_door() -> void:
	var s := _mine()
	_light(s)
	var n: int = s.layout["doors"].find_custom(func(x): return x["shut"] and x["rooms"].has(0))
	var d: Dictionary = s.layout["doors"][n]
	var u: BattleSim.Unit = s.living(BattleSim.HOUSE)[0]
	var c: Vector2i = d["cells"][0]
	_put(s, u, c + Vector2i(0, 2))
	var ev := s.move_to(u, c + Vector2i(0, -2))
	check(_event(ev, "door"), "the door is thrown open")
	check_eq(u.cell, c, "and he stops in the doorway")
	check(not d["shut"] and s.bal.clear_line(s.eye(u), s.eye(u) + Vector3(1.0, 0, 0)), "both leaves are out of the way")


func test_roof() -> void:
	var s := _mine()
	_light(s)
	var n: int = range(s.layout["props"].size()).filter(func(k): return s.held_by(k).size() >= 4)[0]
	var cells: Array = s.held_by(n).filter(func(c): return s.walk.walkable(c))
	var e: BattleSim.Unit = s.living(BattleSim.ENEMY)[0]
	_put(s, e, cells[0])
	e.hidden = false
	check(s.under(s.held_by(n)).has(e), "the player can tell who stands under it")
	var u: BattleSim.Unit = s.living(BattleSim.HOUSE)[0]
	var p: Vector2i = s.layout["props"][n]
	var at := Vector2i(-1, -1)
	for c in s._scan_round(Vector2i(p.x / 2, p.y / 2), 8):
		_put(s, u, c)
		if not cells.has(c) and s.prop_problem(u, n) == "":
			at = c
			break
	check(at.x >= 0, "the prop can be shot at from somewhere")
	var ev := s.shoot_prop(u, n)
	check(_event(ev, "collapse") and not e.alive, "down comes the roof on him")
	check_eq(u.ap, 2, "for 2 AP")
	check(s.held_by(n).is_empty() and s.prop_at(Vector2i(p.x / 2, p.y / 2)) < 0, "only once")
	check(cells.filter(func(c): return s.walk.walkable(c)).size() >= cells.size() / 2, "the rubble can be walked over")


func test_breach() -> void:
	# A bundle against the rock between two rooms: the gang behind it lose their turn.
	for number in range(1, 9):
		var s := _mine(number)
		_light(s)
		for d in s.layout["doors"]:
			var room: int = maxi(d["rooms"][0], d["rooms"][1])
			var mid: Vector2i = d["cells"][0]
			var side: bool = s.layout["rooms"][d["rooms"][0]]["slot"].x != s.layout["rooms"][d["rooms"][1]]["slot"].x
			var at := mid + (Vector2i(0, 5) if side else Vector2i(5, 0))
			if s.walk.walkable(at) or _gang(s, room).is_empty() or not _gang(s, room).any(func(e): return Vector2(e.cell - at).length() < 7.0):
				continue
			var u: BattleSim.Unit = s.living(BattleSim.HOUSE).filter(func(x): return x.key == "engineer")[0]
			_put(s, u, s._free_cell_near(at + (Vector2i(-6, 0) if side else Vector2i(0, 6))))
			if s.layout["room_of"][s.walk.idx(u.cell)] == room:
				continue
			var ev := s.throw_at(u, "bundle", at)
			check(s.walk.walkable(at), "there is a way through the rock")
			check_eq(s.stunned.get(room, -1), s.turn, "they are stunned")
			s._wake(room)
			check(s._bands_in(room).filter(func(b): return s.band_alive(b) > 0).all(func(b): return b.plan.get("kind", "waver") == "waver"), "and do nothing on their turn")
			check(not ev.is_empty() and s.watching.is_empty(), "nobody is watching either")
			return
	check(false, "no wall to try it on")


func test_found_by_the_door() -> void:
	var s := _mine()
	s._wake(1)
	check(s.awake.has(1) and s._bands_in(1).all(func(b): return b.orders.is_empty()), "they come on like anybody")
	var rifles: Array = _gang(s, 1).filter(func(e): return not e.weapons.is_empty())
	check(rifles.all(func(e): return s.watching.has(e.id)), "the riflemen watch for who comes")
	var x: BattleSim.Unit = rifles[0]
	var u: BattleSim.Unit = s.living(BattleSim.HOUSE)[0]
	_light(s)
	for c in s._scan_round(x.cell, 6):
		_put(s, u, c)
		if s.unit_at(c) == u and s.can_see(x, u) and s.distance_m(x, u) > 2.0:
			break
	var ev := s._watchers_fire(u)
	check(_event(ev, "shot") and not s.watching.has(x.id) or ev.is_empty() and rifles.size() > 1, "one shot each")


func test_goods() -> void:
	var s := _mine()
	_light(s)
	var u: BattleSim.Unit = s.living(BattleSim.HOUSE)[1]
	check(s.ability_problem(u, "take_goods") != "", "not from here")
	for d in MineMap.STEPS:
		if s.walk.walkable(s.goods_cell + d) and s.unit_at(s.goods_cell + d) == null:
			_put(s, u, s.goods_cell + d)
	var fast := s.move_now(u)
	check(_event(s.use_ability(u, "take_goods"), "goods"), "he has it")
	check(s.move_now(u) < fast, "and it weighs")
	check(range(1, s.layout["rooms"].size()).all(func(r): return s.awake.has(r)), "the whole gang is up")
	check_eq(s.bands[-1].enter_turn, s.turn + 1, "and more are on their way")
	s._wound(u, 999, s.living(BattleSim.ENEMY)[0])
	check(s.carrier < 0 and s.goods_cell == u.cell, "a man who falls drops it")
	var v: BattleSim.Unit = s.living(BattleSim.HOUSE)[1]
	_put(s, v, s._free_cell_near(u.cell))
	s.use_ability(v, "take_goods")
	check_eq(s.carrier, v.id, "the next man takes it up")
	for x in s.living(BattleSim.HOUSE):
		_put(s, x, s._free_cell_near(s.layout["exit"].get_center()))
	s._check_outcome()
	check_eq(s.outcome, BattleSim.WON, "everyone back at the way in with it: won")
	check_eq(s.own_fates()[u.id]["state"], "dead", "the man nobody saw to is left behind")


func test_bleeding() -> void:
	var s := _mine(1, "normal")
	var foe: BattleSim.Unit = s.living(BattleSim.ENEMY)[0]
	var men := s.living(BattleSim.HOUSE)
	s._wound(men[3], 999, foe)
	s._wound(men[4], 999, foe)
	_put(s, men[0], s._free_cell_near(men[3].cell))
	check(not s.use_ability(men[0], "check_on", men[3]).is_empty(), "anyone can check on him")
	check_eq(men[0].ap, 2, "for 2 AP")
	check_eq(s.ability_ap(men[2], "check_on"), 1, "the medic for 1")
	check(s.ability_target_problem(men[0], "check_on", men[3]) != "", "once is enough")
	for k in int(s.hard["bleed_turns"]):
		check(not s.dead.has(men[4].id), "still bleeding")
		s.end_turn()
	check(s.dead.has(men[4].id), "nobody came")
	s.outcome = BattleSim.LOST
	var fates := s.own_fates()
	check_eq([fates[men[3].id]["state"], fates[men[4].id]["state"], fates[men[0].id]["state"]], ["wounded", "dead", "fit"], "safe, dead and sound")


## What the same man, seen to or not, comes out of it with, over many mines.
func test_difficulty() -> void:
	var s := _mine(1, "easy")
	var men := s.living(BattleSim.HOUSE)
	var foe: BattleSim.Unit = s.living(BattleSim.ENEMY)[0]
	s._wound(men[3], 999, foe)
	s._wound(men[4], 999, foe)
	men[3].saved = 1
	s.outcome = BattleSim.LOST
	var got := {}
	for level in data.difficulties["levels"]:
		s.hard = level
		var seen := {"seen": {}, "left": {}}
		for k in 60:
			s.shot_counter = k
			var f := s.own_fates()
			for pair in [["seen", 3], ["left", 4]]:
				var st: String = f[men[pair[1]].id]["state"]
				seen[pair[0]][st] = seen[pair[0]].get(st, 0) + 1
				check(st != "injured" or data.stats.has(f[men[pair[1]].id]["injury"]["stat"]), "an injury costs him a stat there is")
		got[level["key"]] = seen
	check_eq([got["easy"]["seen"].keys(), got["easy"]["left"].keys()], [["wounded"], ["wounded"]], "easy: nobody dies")
	check_eq([got["normal"]["seen"].keys(), got["normal"]["left"].keys()], [["wounded"], ["dead"]], "normal: seen to is safe")
	check(got["hard"]["seen"].has("injured") and not got["hard"]["seen"].has("dead"), "hard: he may never be the same")
	check(got["brutal"]["seen"].has("injured") and got["brutal"]["seen"].has("dead"), "brutal: or die of it")


func test_played_through() -> void:
	data = GameData.load_all()
	data.difficulty = "easy"
	var s := Bot.play(data, 2)
	check_eq(s.outcome, BattleSim.WON, "a simple computer player gets the goods on Easy")
	var again := Bot.play(data, 2)
	check_eq([again.turn, again.shot_counter, again.grid.checksum()], [s.turn, s.shot_counter, s.grid.checksum()], "and the same way each time")


# --- as a contract ---------------------------------------------------------------------------

func _with_contract() -> Contracts:
	var c := Contracts.fresh(GameData.load_all(), 7, "")
	c.s["offers"] = [Contracts._whole(c.def["offers"].filter(func(o): return o["key"] == "merchant_mine")[0].duplicate(true))]
	check(c.accept(0, "fair"), "signed")
	return c


func _go_down(c: Contracts, party := []) -> MineSim:
	var o := c.mine_options(party)
	var made := MineSim.prepare(c.data, o)
	var s := MineSim.open(c.data, made["grid"], made["layout"])
	c.send_down(s, o["party"])
	return s


func test_contract_party() -> void:
	var c := _with_contract()
	check(c.in_mine(), "not a battle in the open")
	var party := c.mine_party()
	check_eq(party.size(), 6)
	check_eq(party.map(func(p): return p["trade"]).slice(0, 3), ["nco", "engineer", "medic"])
	c.people("engineer")[0]["back"] = c.now() + 1
	check(not c.mine_party().any(func(p): return p["trade"] == "engineer"), "he is not fit")
	check_eq(c.mine_party().size(), 6, "so someone else goes")
	var s := _go_down(c)
	check_eq(s.living(BattleSim.HOUSE).size(), 6)
	check_eq(s.units[s.roster[0]].name, party[0]["name"])
	for p in c.people("nco"):
		p["back"] = c.now() + 1
	check(c.mine_party().is_empty(), "nobody to lead them")


func test_contract_fates() -> void:
	var c := _with_contract()
	c.data.difficulty = "brutal"
	var s := _go_down(c)
	check_eq(s.hard["key"], "brutal")
	var who: Array = s.roster.map(func(id): return c._sent[id][0])
	var was: Dictionary = who[3]["stats"].duplicate()
	s.outcome = BattleSim.WON
	# What the mine decided is what gets booked.
	var fates := {}
	for id in s.roster:
		fates[id] = {"state": "fit", "injury": {}}
	fates[s.roster[2]] = {"state": "dead", "injury": {}}
	fates[s.roster[3]] = {"state": "injured", "injury": c.data.difficulties["injuries"][0]}
	fates[s.roster[4]] = {"state": "wounded", "injury": {}}
	var fake := Judged.new()
	fake.own = fates
	fake.data = s.data
	fake.units = s.units
	fake.roster = s.roster
	fake.outcome = BattleSim.WON
	var money: int = c.s["money"]
	var r := c.finish(fake)
	check(r["won"] and r["pay"] >= 280, "paid for the strongbox")
	check_eq(c.s["money"], money + r["pay"] - r["wages"])
	check_eq(r["dead"], [who[2]["name"]])
	check_eq(r["wounded"].size(), 2)
	check(who[2]["dead"] and c.state(who[4]) == "wounded" and c.state(who[0]) == "fit", "each as it went for him")
	var hurt: Dictionary = c.data.difficulties["injuries"][0]
	check_eq(who[3]["stats"][hurt["stat"]], was[hurt["stat"]] - int(hurt["by"]), "a bad leg stays bad")
	check_eq(who[3]["injuries"], [hurt["name"]])
	check_eq(who[0]["battles"], 1)
	check(c.s["contract"].is_empty(), "the contract is done with")


class Judged extends MineSim:
	var own := {}

	func own_fates() -> Dictionary:
		return own


func test_contract_auto_battle() -> void:
	var c := _with_contract()
	var a := AutoBattle.new(c)
	a.fight()
	check_eq(a.went.size(), 6)
	check(a.sim is MineSim, "the mine itself is played")
	var r := a.book()
	check(r["auto"] and r["pay"] > 0, "booked like any other")


# --- Brutal: real bullets and wounds (data/realism.json) ------------------------------------------

func test_real_bullets() -> void:
	var g := VoxelGrid.new(64, 16, 64, 16, data.materials)
	var rock: int = data.material_by_key["mine_rock"]["id"]
	var brick: int = data.material_by_key["mud_brick"]["id"]
	for x in 64:
		for y in 16:
			g.mat[g.idx(x, y, 40)] = rock                # a rock face along x, at z = 20 m
			g.mat[g.idx(x, y, 4)] = brick                # and a thin brick wall at z = 2 m
	var b := Ballistics.new(g, data)
	var rule: Dictionary = data.realism["bullets"]
	var fly := func(from: Vector3, dir: Vector3, energy: int, bodies: Array, half := 300.0, n := 1) -> Dictionary:
		return b.trace_real(from, dir, energy, 60.0, bodies, false, SimRng.new(n), rule, half)
	# At 8 degrees it skips off and reaches a man farther along the wall; at 45 it stops dead.
	var skip: Dictionary = fly.call(Vector3(2, 2, 19), Vector3(cos(deg_to_rad(8)), 0, sin(deg_to_rad(8))), 200, [])
	check(skip["path"].size() > 2 and absf(skip["path"][1].z - 20.0) < 0.01, "it met the rock")
	check(skip["path"][2].z < 20.0 and skip["end"].x > 12.0, "and flew on along it")
	var flat: Dictionary = fly.call(Vector3(2, 2, 15), Vector3(1, 0, 1), 200, [])
	check(flat["path"].size() == 2 and flat["energy_left"] == 0, "a square hit stops in it")
	# It slows: the same round hits a man less hard far off.
	var near: Dictionary = fly.call(Vector3(1, 1.2, 10), Vector3.RIGHT, 200, [[7, Vector3(3, 0, 10), 0.3, 1.8]], 30.0)
	var far: Dictionary = fly.call(Vector3(1, 1.2, 10), Vector3.RIGHT, 200, [[7, Vector3(31, 0, 10), 0.3, 1.8]], 30.0)
	check(near["hits"][0][1] > 180 and absi(far["hits"][0][1] - 100) <= 2, "half its energy gone: %s" % [far["hits"]])
	# What it goes through turns it aside, a little differently each time, and weakens it.
	var ends := {}
	for n in 12:
		var r: Dictionary = fly.call(Vector3(5, 2, 8), Vector3(0.05, 0, -1), 200, [], 300.0, n)
		check(r["path"].size() >= 3, "through the brick")
		ends[snappedf(r["end"].x, 0.01)] = true
	check(ends.size() > 6, "no two alike")
	check_eq(fly.call(Vector3(5, 2, 8), Vector3(0.05, 0, -1), 200, [], 300.0, 3), fly.call(Vector3(5, 2, 8), Vector3(0.05, 0, -1), 200, [], 300.0, 3), "but the same shot is always the same")


func test_real_wounds() -> void:
	var s := _mine(1, "brutal")
	check(not s.real.is_empty() and _mine(1, "hard").real.is_empty(), "only Brutal is real")
	check(s.living(BattleSim.ENEMY).all(func(u): return u.hp_max <= 100), "nobody soaks up bullets")
	var men := s.living(BattleSim.HOUSE)
	var foe: BattleSim.Unit = s.living(BattleSim.ENEMY)[0]
	var express: Dictionary = men[3].weapon()
	check(s._bullet_wound(express, [0, 200, "body", 1.0], foe) >= 100, "one rifle bullet in the body is enough")
	check(s._bullet_wound(express, [0, 200, "leg", 1.0], foe) < 100, "in the leg it isn't")
	check(s._bullet_wound(s._weapon_entry("smuggled_repeater", ""), [0, 60, "body", 1.0], men[3]) >= 100, "the same for ours")
	# A leg wound bleeds until he has a moment to tie it off.
	s._wound(men[3], 40, foe, "leg")
	check(men[3].bleeds and "bleeding" in s.wound_words(men[3]), "it shows")
	men[3].ap = 0
	s._bleed(BattleSim.HOUSE)
	check_eq(men[3].hp, 52, "8 a turn")
	men[3].ap = 4
	s._bleed(BattleSim.HOUSE)
	check(not men[3].bleeds and men[3].hp == 52, "tied off")
	men[3].hp = 5
	men[3].bleeds = true
	men[3].ap = 0
	s._bleed(BattleSim.HOUSE)
	check(not men[3].alive and men[3].felled_by == "leg" and s.bleeding.get(men[3].id, 0) == 3, "down from loss of blood")
	# Head, body and the rest.
	var at_once := {"head": 0, "body": 0, "arm": 0}
	for part in at_once:
		for n in 40:
			var m := _mine_ready(n)
			var u: BattleSim.Unit = m.units[m.roster[4]]
			m._wound(u, 999, foe, part)
			at_once[part] += 1 if m.dead.has(u.id) else 0
	check(at_once["head"] > 28 and at_once["body"] in range(1, 20) and at_once["arm"] == 0, "where he is hit decides it: %s" % at_once)


var _ready_mine: MineSim

## The same mine over and over with one man alive again: making one takes a while.
func _mine_ready(n: int) -> MineSim:
	if _ready_mine == null:
		_ready_mine = _mine(2, "brutal")
	var u: BattleSim.Unit = _ready_mine.units[_ready_mine.roster[4]]
	u.hp = u.hp_max
	u.alive = true
	_ready_mine.dead.clear()
	_ready_mine.bleeding.clear()
	_ready_mine.outcome = BattleSim.ONGOING
	_ready_mine.shot_counter = n
	return _ready_mine


func test_real_fates() -> void:
	var s := _mine(1, "brutal")
	var men := s.living(BattleSim.HOUSE)
	for pair in [[2, "leg"], [3, "body"], [4, "arm"]]:
		men[pair[0]].alive = false
		men[pair[0]].saved = 1
		men[pair[0]].felled_by = pair[1]
	men[5].hurt_legs = 1
	s.outcome = BattleSim.LOST
	var got := {2: {}, 3: {}, 4: {}, 5: {}}
	for k in 80:
		s.shot_counter = k
		var f := s.own_fates()
		check_eq(f[men[0].id]["state"], "fit")
		for n in got:
			var x: Dictionary = f[men[n].id]
			var key: String = x["state"] + (" " + x["injury"]["name"] if x["state"] == "injured" else "")
			got[n][key] = got[n].get(key, 0) + 1
	check(got[2].has("injured a bad leg") and got[4].has("injured a shaking hand") and got[3].has("injured a weak chest"), "the injury is where the wound was: %s" % got)
	check(got[3].get("dead", 0) > got[2].get("dead", 0), "a body wound is the worst to have")
	check(got[5].has("wounded") and got[5].has("injured a bad leg") and not got[5].has("dead") and not got[5].has("fit"), "nobody walks off a bullet in the leg")
