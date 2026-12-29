## The night raid: what guards see and hear, takedowns and bodies, the alarm, and
## what the campaign makes of it.
extends TestBase

const Solver := preload("res://tools/raid_solver.gd")

var data: GameData


func _raid(number := 1, men := 3) -> StealthSim:
	if data == null:
		data = GameData.load_all()
	var party: Array = [{"unit": "nco_ozaawindib", "name": "Sgt Ozaawindib"}]
	for i in men - 1:
		party.append({"unit": "raider", "name": "Man %d" % i})
	var made := StealthSim.prepare(data, {"map": number, "party": party})
	return StealthSim.open(data, made["grid"], made["layout"])


## A guard alone on open ground in the south-east, looking west; every other one gone.
func _one_guard(s: StealthSim) -> int:
	var keep: int = s.guards.keys()[0]
	for id in s.guards.keys():
		if id != keep:
			s.units[id].fled = true
			s.guards.erase(id)
	s.units[keep].cell = Vector2i(60, 66)
	s.guards[keep].merge({"dir": 1, "beat": [Vector2i(60, 66)], "at": 0, "look": [1]}, true)
	for z in range(60, 72):                          # nothing in the way
		for x in range(40, 75):
			for y in range(4, 10):
				s.grid.set_mat(x * 2, y, z * 2, 0)
				s.grid.set_mat(x * 2 + 1, y, z * 2, 0)
				s.grid.set_mat(x * 2, y, z * 2 + 1, 0)
				s.grid.set_mat(x * 2 + 1, y, z * 2 + 1, 0)
	s.walk = WalkGrid.build(s.grid, data)
	s._views.clear()
	s._lit.clear()
	return keep


## One of ours, no stealthier than most.
func _man(s: StealthSim, i := 0) -> BattleSim.Unit:
	var u: BattleSim.Unit = s.living(BattleSim.HOUSE)[i]
	u.stats["stealth"] = 12
	return u


func test_sight() -> void:
	var s := _raid()
	var g := _one_guard(s)
	var level := func(x: int, z: int) -> int: return s.view(s.units[g].cell, 1).get(s.walk.idx(Vector2i(x, z)), 0)
	check_eq([level.call(55, 66), level.call(50, 66), level.call(45, 66)], [StealthSim.SEEN, StealthSim.NOTICED, 0], "near, far, too far")
	check_eq([level.call(62, 66), level.call(60, 61)], [0, 0], "not behind or beside him")
	s._lit[s.walk.idx(Vector2i(50, 66))] = true
	s._views.clear()
	check_eq(s.view(s.units[g].cell, 1)[s.walk.idx(Vector2i(50, 66))], StealthSim.SEEN, "firelight gives a man away")
	s._lit.clear()
	s.grid.fill_box(112, 4, 126, 113, 6, 139, int(data.material_by_key["scrub"]["id"]))
	s.walk = WalkGrid.build(s.grid, data)
	s._views.clear()
	check(s.in_scrub(Vector2i(56, 66)) and level.call(56, 66) == 0, "scrub hides him")
	check_eq(level.call(54, 66), 0, "and what is behind it")


func test_moving_into_view() -> void:
	var s := _raid()
	var g := _one_guard(s)
	var u := _man(s)
	u.cell = Vector2i(51, 72)
	s.move_to(u, Vector2i(51, 66))
	check_eq(s.guards[g]["state"], StealthSim.SUSPICIOUS, "noticed at 9 m")
	check_eq([s.detections, s.guards[g]["spot"]], [0, Vector2i(51, 66)], "which is not a detection")
	u.ap = 4
	s.move_to(u, Vector2i(58, 66))
	check_eq([s.detections, s.guards[g]["state"]], [1, StealthSim.ALERT], "spotted nearer in")
	check_eq(u.cell, Vector2i(53, 66), "and stopped there")
	check(not s.alarm, "he has not shouted yet")
	s.end_turn()
	check(s.alarm, "he shouts on his turn")
	check(s.results()["bonuses"].is_empty(), "nothing earned")


func test_silenced_in_time() -> void:
	var s := _raid()
	var g := _one_guard(s)
	var u := _man(s)
	var other := _man(s, 1)
	other.cell = Vector2i(61, 67)
	u.cell = Vector2i(54, 71)
	s.move_to(u, Vector2i(54, 66))
	check_eq(s.guards[g]["state"], StealthSim.ALERT)
	check(not s.use_ability(other, "takedown", s.units[g]).is_empty(), "taken from behind")
	s.end_turn()
	check(not s.alarm and not s.bonus_kept("unseen") and not s.bonus_kept("no_combat"), "quiet, but seen and fought")
	check(s.bonus_kept("no_bodies"), "a body in the open that nobody has found")
	other.ap = 4
	check(not s.use_ability(other, "body").is_empty(), "picked up")
	check_eq(s.leg_cost(other), 20, "slow under the weight")
	check(s.ability_problem(other, "pebble") != "", "hands full")
	other.cell = s.layout["starts"][0]
	for c in s._cells_round(other.cell, 6):
		if s.in_scrub(c):
			other.cell = c
	s.use_ability(other, "body")
	check(s.bonus_kept("no_bodies"), "hidden in the scrub")


func test_a_body_is_found() -> void:
	var s := _raid()
	var g := _one_guard(s)
	var fallen: int = s.units.filter(func(x): return x.side == BattleSim.ENEMY and x.id != g)[0].id
	s.bodies[fallen] = {"cell": Vector2i(55, 66), "hidden": false, "by": -1}
	s.end_turn()
	check(s.body_found and s.guards[g]["state"] == StealthSim.ALERT, "he finds it")
	check_eq(s.detections, 0, "nobody was seen")
	s.end_turn()
	check(s.alarm, "and shouts")


## Silencing the man who finds a body saves the main objective, but not this bonus.
func test_a_found_body_costs_its_own_bonus() -> void:
	for found in [false, true]:
		var s := _raid()
		var g := _one_guard(s)
		var fallen: int = s.units.filter(func(x): return x.side == BattleSim.ENEMY and x.id != g)[0].id
		s.bodies[fallen] = {"cell": Vector2i(55, 66) if found else Vector2i(2, 2), "hidden": false, "by": -1}
		s.end_turn()
		check_eq(s.body_found, found)
		if found:
			var u := _man(s)
			u.cell = s.units[g].cell - WalkGrid.DIRS[s.guards[g]["dir"]]
			check(not s.use_ability(u, "takedown", s.units[g]).is_empty(), "silences the finder")
		for id in s.roster:
			s.units[id].cell = s.layout["starts"][s.roster.find(id)]
		s.end_turn()
		s.charge_set = true
		s._check_outcome()
		var r := s.results()
		check(r["quiet"], "no alarm")
		check_eq(r["bonuses"].has("no_bodies"), not found, "found: %s" % found)


func test_a_box_hides_a_body() -> void:
	var s := _raid()
	var g := _one_guard(s)
	var dead: Array = s.units.filter(func(x): return x.side == BattleSim.ENEMY and x.id != g).slice(0, 2).map(func(x): return x.id)
	var u := _man(s)
	check_eq(s.boxes.size(), 5)
	var box: Array = s.layout["boxes"][0]
	for c in s._cells_round(box[0], 1.5):
		if s.walk.walkable(c):
			u.cell = c
	for id in dead:
		s.bodies[id] = {"cell": u.cell, "hidden": false, "by": u.id}
		u.ap = 4
		var ev := s.use_ability(u, "body")
		check_eq(ev[-1]["box"], 0 if id == dead[0] else -1, "one in the box, the next on the ground")
	check(s.bodies[dead[0]]["hidden"] and not s.bodies[dead[1]]["hidden"], "only the first is hidden")
	check_eq(s._body_beside(u), dead[1], "the one in the box stays there")


func test_the_silenced_rifle() -> void:
	var s := _raid()
	var g := _one_guard(s)
	var u := _man(s)
	check(s.set_kit(u, 1) and s.set_kit(_man(s, 1), 1) and not s.set_kit(_man(s, 2), 1), "two at most")
	check_eq([s.kit_of(u), s.shot_ap(u), s.is_quiet(u)], [1, 2, true])
	# A second guard stands within hearing of the strike, a third is out of it.
	var more: Array = s.units.filter(func(x): return x.side == BattleSim.ENEMY and x.id != g).slice(0, 2)
	for i in 2:
		more[i].fled = false
		more[i].waiting = false
		more[i].cell = Vector2i(62, 71) if i == 0 else Vector2i(66, 77)      # out of the bullet's way
		s.guards[more[i].id] = {"state": StealthSim.CALM, "dir": 0, "beat": [more[i].cell], "at": 0, "look": [0], "turn": 0, "spot": more[i].cell}
	u.cell = Vector2i(43, 66)
	check_eq(s.hear_shot(u, s.units[g]), [more[0].id])
	check(s.kill_chance(u, s.units[g]) > 0.5, "a rifle kills")
	var ev := s.shoot(u, s.units[g])
	check(not ev.is_empty() and not s.alarm and s.attacks == 1, "no alarm")
	check(s.guards[more[0].id]["state"] != StealthSim.CALM and s.guards[more[1].id]["state"] == StealthSim.CALM, "one hears it, one does not")
	s._raise_alarm([])
	check_eq([u.weapon()["key"], s.shot_ap(u)], ["express_mk3", 1], "and he fights on with it")


func test_noise_draws_him_and_he_goes_back() -> void:
	var s := _raid()
	var g := _one_guard(s)
	var u := _man(s)
	u.cell = Vector2i(72, 66)
	check(not s.throw_pebble(u, Vector2i(60, 60)).is_empty(), "thrown")
	check_eq(s.guards[g]["state"], StealthSim.SUSPICIOUS)
	s.end_turn()
	check_eq(s.units[g].cell, Vector2i(60, 60), "he goes to look")
	check_eq(s.guards[g]["state"], StealthSim.CALM, "finds nothing")
	s.end_turn()
	s.end_turn()
	check_eq(s.units[g].cell, Vector2i(60, 66), "and is back at his post")
	u.ap = 4
	s.set_running(u, true)
	s.move_to(u, Vector2i(67, 66))
	check_eq(s.guards[g]["state"], StealthSim.SUSPICIOUS, "running is heard")
	check_eq(s.detections, 0)


func test_the_crossbow_is_quiet_and_the_rifle_is_not() -> void:
	var s := _raid()
	var g := _one_guard(s)
	var u := _man(s)
	u.cell = Vector2i(66, 66)
	check(s.units.all(func(x): return x.shield.is_empty()), "no shields on sentry duty")
	check(s.kill_chance(u, s.units[g]) > 0.6, "a likely kill at 6 m: %.2f" % s.kill_chance(u, s.units[g]))
	s.shoot(u, s.units[g])
	check(not s.alarm and s.attacks == 1, "no alarm")
	check(s.reload(u).is_empty(), "one cassette only")
	s = _raid()
	g = _one_guard(s)
	u = _man(s)
	u.cell = Vector2i(66, 66)
	s.switch_weapon(u)
	s.shoot(u, s.units[g])
	check(s.alarm, "a rifle wakes the camp")
	check(u.abilities.has("overwatch") and not u.abilities.has("takedown"), "now it is a battle")
	for i in 3:
		s.end_turn()
	check(s.living(BattleSim.ENEMY).size() >= 10, "the men from the huts come out")


func test_winning_unseen() -> void:
	var s := _raid()
	var u := _man(s)
	check(s.ability_problem(u, "set_charge") != "", "not from here")
	var home := u.cell
	for c in s._cells_round(s.layout["store"][0], 3):
		if s.by_store(c) and s.walk.walkable(c):
			u.cell = c
	check(not s.use_ability(u, "set_charge").is_empty(), "set")
	check_eq(s.outcome, BattleSim.ONGOING, "he still has to get out")
	check(not s.call_off(), "nor can they leave him")
	u.cell = home
	s._check_outcome()
	check_eq(s.outcome, BattleSim.WON)
	check_eq(s.results(), {"done": true, "quiet": true, "bonuses": ["unseen", "no_bodies", "no_combat"], "xp": 25})
	data.stealth["bonuses"][2]["on"] = false
	check_eq(s.results()["xp"], 20, "a bonus can be switched off")
	data = null
	s = _raid()
	check(s.call_off() and s.outcome == BattleSim.LOST and s.results()["xp"] == 0, "called off")


func test_the_way_a_man_takes_avoids_their_eyes() -> void:
	var s := _raid()
	_one_guard(s)
	var u := _man(s)
	u.cell = Vector2i(44, 62)
	s.view(Vector2i(60, 66), 1)
	var r := s.reachable(u)
	for i in r["dist"].size():
		if r["safe"]["dist"][i] < WalkGrid.INF:
			check(s.risk(u, s.route(r, s.walk.cell_of(i)))["noticed"].is_empty(), "safe means safe")


## The guards never meet our men here: they only have to keep walking their rounds.
func test_the_rounds_go_on() -> void:
	var s := _raid(3)
	var seen := {}
	for t in 40:
		var next := {}
		for id in s.guards:
			next[id] = s.steps_of(id)[-1][0]
		s.end_turn()
		for id in s.guards:
			check_eq(s.guards[id]["state"], StealthSim.CALM, "guard %d turn %d" % [id, t])
			if not s.units.any(func(x): return x.id != id and x.active() and x.cell == next[id]):
				check_eq(s.units[id].cell, next[id], "guard %d went where he was going to" % id)
			seen[id] = seen.get(id, {})
			seen[id][s.units[id].cell] = true
	check(seen.values().filter(func(c): return c.size() >= 6).size() >= 5, "five of them walk")


func test_there_is_an_unseen_way() -> void:
	_raid()
	var r: Dictionary = Solver.solve(data, 1)
	check(r["turns"] > 5 and r["turns"] < 30, "home in %d turns" % r["turns"])


func test_what_the_campaign_makes_of_it() -> void:
	data = GameData.load_all()
	var c := Campaign.start(data, 5, "")
	check(not c.raid_open(), "not before the first battle")
	c.s["battle"] = 2
	check(not c.raid_open(), "nor before the wells")
	c.s["battle"] = 3
	check(c.raid_open(), "before the last")
	var o := c.raid_options(4)
	check_eq(o["party"].map(func(p): return p["unit"]), ["nco_ozaawindib", "raider", "raider", "raider"], "the Scouts first")
	var enemy := func() -> Array:
		Skirmish.make(data, c.options())
		c.set_up(Skirmish.KEY)
		return data.battles[Skirmish.KEY]["bands"].map(func(b): return b["enter_turn"])
	var usual: Array = enemy.call()
	var made := StealthSim.prepare(data, o)
	var s := StealthSim.open(data, made["grid"], made["layout"])
	var money: int = c.s["money"]
	s.charge_set = true
	s.units[s.roster[3]].alive = false
	s._check_outcome()
	var r := c.finish_raid(s, o["party"])
	check(r["quiet"] and r["delay"] == 3 and r["dead"].size() + r["wounded"].size() == 1, "one man down: %s" % r)
	check_eq(c.s["money"], money + 60, "paid")
	check(c.people("man", "fit").size() == 13 and c.people("man", "fit").all(func(p): return p["xp"] == 25), "everyone learns from it")
	check(not c.raid_open(), "once only")
	var held: Array = enemy.call()
	check(usual.any(func(t): return t > 1), "there are reserves")
	for i in usual.size():
		check_eq(held[i], usual[i] + (3 if usual[i] > 1 else 0), "band %d" % i)
	check(data.battles[Skirmish.KEY]["guns"].all(func(g): return g["rounds"] == 3), "and their guns are short of shells")
	c.s["battle"] = 1
	check_eq(c.raid_delay(), 0, "for that battle only")
