## The one-squad contract in the old mine: the maps, the dark, the roof, blowing a way
## in, the strongbox, and what becomes of a man who goes down.
extends TestBase

const Bot := preload("res://sim/mine_bot.gd")

var data: GameData


func _mine(number := 1, level := "normal") -> MineSim:
	if data == null:
		data = GameData.load_all()
	var made := MineSim.prepare(data, {"map": number, "party": Bot.party(data), "difficulty": level})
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
	for level in data.mine["difficulties"]:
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
	var s := Bot.play(data, 2, "easy")
	check_eq(s.outcome, BattleSim.WON, "a simple computer player gets the goods on Easy")
	var again := Bot.play(data, 2, "easy")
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
	c.s["mine_level"] = "brutal"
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
	fates[s.roster[3]] = {"state": "injured", "injury": c.data.mine["injuries"][0]}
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
	var hurt: Dictionary = c.data.mine["injuries"][0]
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
