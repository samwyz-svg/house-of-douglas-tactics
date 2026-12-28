## The missions besides holding a camp: their maps, goals, fixed guns, explosives, and
## enemies who hold, sleep, creep or bolt.
extends TestBase

static var _data: GameData
static var _maps := {}             # mission and seed -> what Skirmish.make gave, unplayed
var data: GameData


func _made(key: String, sd := 1) -> Dictionary:
	if _data == null:
		_data = GameData.load_all()
	data = _data
	var id := "%s %d" % [key, sd]
	if not _maps.has(id):
		_maps[id] = Skirmish.make(data, {"seed": sd, "limit": 180, "enemy_pct": 100, "mission": key})
	return _maps[id]


## The battle, on its own copy of the map.
func _sim(key: String, start := true) -> BattleSim:
	var made := _made(key)
	data.battles[Skirmish.KEY] = made["battle"].duplicate(true)
	var g: VoxelGrid = made["grid"]
	var mine := VoxelGrid.from_data(data)
	mine.mat = g.mat.duplicate()
	mine.hp = g.hp.duplicate()
	var s := BattleSim.create(data, Skirmish.KEY, mine)
	if start:
		s.start_battle()
	return s


func _put(s: BattleSim, u: BattleSim.Unit, c: Vector2i) -> void:
	u.cell = c
	s._update_crouch(u)


func _one(s: BattleSim, key: String) -> BattleSim.Unit:
	return s.living(BattleSim.HOUSE).filter(func(u): return u.key == key)[0]


## Every enemy gone, except those of one band.
func _only(s: BattleSim, band := -1) -> void:
	for u in s.units:
		if u.side == BattleSim.ENEMY and u.band != band:
			u.alive = false


func test_every_mission_can_be_set_up() -> void:
	for ms in GameData.load_all().missions["missions"]:
		for sd in [1, 2, 3]:
			var made := _made(ms["key"], sd)
			if not check(not made.is_empty(), "%s, map %d" % [ms["key"], sd]):
				continue
			data.battles[Skirmish.KEY] = made["battle"].duplicate(true)
			var s := BattleSim.create(data, Skirmish.KEY, made["grid"])
			var picks := {}
			for u in s.living(BattleSim.HOUSE):
				if s.roster.has(u.id):
					picks[u.id] = u.members
			check_eq(s.lineup_problem(picks), "", "%s has a line-up that can go" % ms["key"])
			var taken := {}
			for u in s.units:
				if u.waiting:
					continue
				check(s.walk.walkable(u.cell), "%s: %s stands on open ground" % [ms["key"], u.name])
				check(not taken.has(u.cell), "%s: one man to a cell" % ms["key"])
				taken[u.cell] = true
			for gun in s.guns:
				check(s.walk.walkable(gun.cell), "%s: somebody can serve the gun" % ms["key"])


func test_the_fort_keeps_men_out() -> void:
	var made := _made("fort")
	var s := _sim("fort", false)
	check_eq(s.guns.filter(func(g): return g.key == "corner_mg").size(), 4, "a machine gun on every corner")
	var c: Array = made["layout"]["camp"]
	var inside := Rect2i(c[0] + 1, c[1] + 1, c[2] - c[0] - 1, c[3] - c[1] - 1)
	var from: Vector2i = made["layout"]["spawns"][made["layout"]["main"]][0]
	var r := s.walk.search([from], WalkGrid.INF - 1, {})
	var ways := {}
	for z in range(inside.position.y, inside.end.y):
		for x in range(inside.position.x, inside.end.x):
			var path := s.route(r, Vector2i(x, z))
			for p in path:
				if Rect2i(c[0], c[1], c[2] - c[0] + 1, c[3] - c[1] + 1).has_point(p):
					ways[p] = true
					break
	check(not ways.is_empty() and ways.size() <= 6, "in only at the gate and the weak stretch: %d cells" % ways.size())


func test_a_gun_belongs_to_whoever_stands_at_it() -> void:
	var s := _sim("fort", false)
	var gun: BattleSim.FixedGun = s.guns[0]
	var u := _one(s, "nco_bell")
	var own := u.weapons.size()
	s.deploy_place(u, gun.cell)
	check_eq(u.weapon()["key"], "corner_mg", "he has it in hand")
	s.start_battle()
	u.weapon()["mag"] = 50
	var away: Vector2i = WalkGrid.DIRS.map(func(d): return gun.cell + d).filter(func(c): return s.walk.walkable(c) and s.unit_at(c) == null)[0]
	_put(s, u, away)
	check(u.weapons.size() == own and u.weapon()["key"] != "corner_mg", "and leaves it there")
	_put(s, _one(s, "nco_pike"), gun.cell)
	check_eq(_one(s, "nco_pike").weapon()["mag"], 50, "with the rounds that are left")


func test_only_the_bundle_brings_down_a_wall() -> void:
	var s := _sim("stronghold")
	var e := _one(s, "engineer")
	var main: Vector2i = {"n": Vector2i(0, 1), "s": Vector2i(0, -1), "w": Vector2i(1, 0), "e": Vector2i(-1, 0)}[_made("stronghold")["layout"]["main"]]   # towards the House
	_only(s, 6)
	var wall := s.goal.spot(0) + Vector2i(main.y, main.x) * 5 + main * 3            # out from the yard, beside the gate
	var brick := int(data.material_by_key["mud_brick"]["id"])
	var up := func(c: Vector2i) -> int:                                             # bricks above the ground there
		return range(s.grid.sy).filter(func(y): return s.grid.get_mat(c.x * 2, y, c.y * 2) == brick).size()
	while up.call(wall) == 0 and s.walk.in_bounds(wall):
		wall += main
	var solid := func() -> int:
		var n := 0
		for z in range(-3, 4):
			for x in range(-3, 4):
				n += up.call(wall + Vector2i(x, z))
		return n
	var before: int = solid.call()
	check(before >= 5, "there is a wall: %d" % before)
	_put(s, e, wall + main * 7)
	check_eq(e.sticks, 6)
	check(not s.throw_at(e, "dynamite", wall).is_empty(), "one stick")
	check_eq(solid.call(), before, "does nothing to it")
	e.ap = 4
	var ev := s.throw_at(e, "bundle", wall)
	check(ev.any(func(x): return x["t"] == "blast") and up.call(wall) == 0, "three sticks do")
	check_eq(e.sticks, 2)
	e.ap = 4
	e.used.clear()
	check_eq(s.ability_problem(e, "bundle"), "not enough dynamite")
	check(s.throw_at(e, "grenade", wall + main * 40).is_empty() and e.grenades == 3, "too far for a grenade")


func test_a_blast_spares_nobody() -> void:
	var s := _sim("stronghold")
	var e := _one(s, "engineer")
	var bell := _one(s, "nco_bell")
	_put(s, bell, e.cell + Vector2i(3, 0) if s.walk.walkable(e.cell + Vector2i(3, 0)) else e.cell + Vector2i(-3, 0))
	var hp := bell.hp
	check(s.in_blast("grenade", bell.cell).has(bell), "the player is warned")
	s.throw_at(e, "grenade", bell.cell)
	check(bell.hp < hp, "and it hurts him")


func test_anyone_can_cut_a_way_through_the_thorn() -> void:
	var s := _sim("stronghold")
	var thorn := int(data.material_by_key["thorn"]["id"])
	var e := _one(s, "engineer")
	var bell := _one(s, "nco_bell")
	check_eq(s.ability_problem(bell, "cut_thorn"), "no thorn beside them")
	var spot := Vector2i(-1, -1)
	for z in s.walk.h:
		for x in s.walk.w:
			if spot.x < 0 and s.walk.walkable(Vector2i(x, z)) and s.grid.get_mat(x * 2 + 2, 4, z * 2) == thorn and s.unit_at(Vector2i(x, z)) == null:
				spot = Vector2i(x, z)
	if spot.x < 0:
		for z in range(1, s.walk.h):
			for x in s.walk.w:
				if spot.x < 0 and s.walk.walkable(Vector2i(x, z)) and s.grid.get_mat(x * 2, 4, z * 2 - 2) == thorn:
					spot = Vector2i(x, z)
	_put(s, bell, spot)
	check_eq([s.ability_ap(bell, "cut_thorn"), s.ability_ap(e, "cut_thorn")], [3, 1], "an engineer is quicker")
	check(not s.use_ability(bell, "cut_thorn").is_empty() and s.thorn_beside(bell).is_empty(), "gone")


func test_men_in_a_trench_wait_until_you_are_close() -> void:
	var s := _sim("stronghold")
	var b: BattleSim.Band = s.bands[0]
	check_eq(b.plan["kind"], "hold")
	var at: Array = b.members.map(func(id): return s.units[id].cell)
	s.end_turn()
	check_eq(b.members.map(func(id): return s.units[id].cell), at, "nobody leaves his place")
	s.units[b.members[0]].hp -= 5
	s.plan_enemy()
	check(b.plan["kind"] in ["shoot", "hold"], "hurt, they shoot back at whoever they can see")
	var guard: BattleSim.Band = s.bands[6]
	for id in guard.members.slice(1):
		s.units[id].alive = false
	s._check_morale()
	check(not guard.broken, "the bodyguard fights to the last man")


func test_taking_a_place() -> void:
	var s := _sim("stronghold")
	_only(s, 6)
	_put(s, _one(s, "nco_bell"), s.goal.spot(0) + Vector2i(0, 1))
	check(s.goal.after_enemy().is_empty(), "not while they stand in it")
	_only(s, 0)
	s.goal.after_enemy()
	s._check_outcome()
	check_eq(s.outcome, BattleSim.WON, "taken")


func test_the_village_is_cleared_house_by_house() -> void:
	var s := _sim("village")
	_only(s, 6)
	for n in s.goal.zones.size():
		check_eq(s.goal.judge(), BattleSim.ONGOING, "house %d still to do" % (n + 1))
		_put(s, _one(s, "nco_bell"), s.goal.spot(n))
	check_eq(s.goal.judge(), BattleSim.WON)


func test_a_sleeping_camp_wakes_a_few_at_a_time() -> void:
	var s := _sim("dawn")
	var asleep := func() -> int: return s.bands.filter(func(b): return b.asleep).size()
	check_eq(asleep.call(), 5)
	s.end_turn()
	check_eq(asleep.call(), 5, "as long as it is quiet")
	s.raise_alarm()
	s.end_turn()
	var first: int = asleep.call()
	s.end_turn()
	check(first == 5 and asleep.call() == 3, "the nearest a turn after the alarm: %d, %d" % [first, asleep.call()])
	s.end_turn()
	s.end_turn()
	check_eq(asleep.call(), 0, "and then the rest")


func test_raiders_in_the_dark() -> void:
	var s := _sim("raiders")
	s.end_turn()
	var men: Array = s.living(BattleSim.ENEMY)
	check(not men.is_empty() and men.all(func(u): return u.hidden), "nobody sees them come")
	var u: BattleSim.Unit = men[0]
	var bell := _one(s, "nco_bell")
	check(not s.can_see(bell, u) and s.shoot(bell, u).is_empty(), "nor can shoot them")
	_put(s, u, s.living(BattleSim.HOUSE)[0].cell + Vector2i(0, 2))
	s.look_round()
	check(not u.hidden, "until they are close")
	s = _sim("raiders")
	for h in s.living(BattleSim.HOUSE):                                   # nobody on watch
		h.cell = Vector2i(1 + h.id % 5, 90)
	for i in 9:
		if s.outcome == BattleSim.ONGOING:
			s.end_turn()
	check(s.goal.burnt.count(true) >= 3 and s.outcome == BattleSim.LOST, "left alone they burn the stores: %s" % s.goal.status())


func test_bringing_people_out() -> void:
	var s := _sim("rescue")
	_only(s, 0)
	var people: Array = s.units.filter(func(u): return u.kind == "civilian")
	check_eq(people.size(), 5)
	check_eq(s.ability_problem(people[0], "aim"), "not armed")
	people[0].alive = false
	people[1].alive = false
	check_eq(s.goal.judge(), BattleSim.ONGOING, "three are enough")
	for i in range(2, 5):
		check_eq(s.outcome, BattleSim.ONGOING, "")
		_put(s, people[i], s.goal.exit.get_center())
		s.goal.after_house(people[i])
		s._check_outcome()
	check_eq(s.outcome, BattleSim.WON, "all out")
	s = _sim("rescue")
	for u in s.units.filter(func(x): return x.kind == "civilian").slice(0, 3):
		u.alive = false
	check_eq(s.goal.judge(), BattleSim.LOST, "too few left")


func test_burning_a_depot_and_freeing_the_captives() -> void:
	var s := _sim("sack")
	_only(s, 6)                                                     # the last relief, not here yet
	var bell := _one(s, "nco_bell")
	var held: Array = s.units.filter(func(u): return u.bound)
	check_eq([held.size(), s.goal.stores.size()], [5, 4])
	check(WalkGrid.DIRS.all(func(d): return s.move_to(held[0], held[0].cell + d).is_empty()), "a captive goes nowhere")
	check_eq(s.ability_problem(bell, "set_fire"), "no enemy stores beside them")
	var beside := func(n: int) -> Vector2i:
		for z in range(-1, 3):
			for x in range(-1, 3):
				var c: Vector2i = s.goal.stores[n] + Vector2i(x, z)
				if s.walk.walkable(c) and not Rect2i(s.goal.stores[n], Vector2i(2, 2)).has_point(c):
					return c
		return Vector2i(-1, -1)
	for n in 2:
		_put(s, bell, beside.call(n))
		bell.ap = 4
		bell.used.clear()
		check(s.use_ability(bell, "set_fire").any(func(e): return e["t"] == "store"), "set alight")
	var e := _one(s, "engineer")
	_put(s, e, beside.call(2))
	e.ap = 4
	s.throw_at(e, "dynamite", s.goal.stores[2])
	check_eq(s.goal.burnt.count(true), 3, "dynamite does it too")
	check_eq(s.outcome, BattleSim.ONGOING, "the captives are still in there")
	_put(s, bell, held[0].cell + Vector2i(1, 0))
	s.goal.after_house(bell)
	check(not held[0].bound, "free once he is reached")
	for u in held.slice(0, 3):
		u.bound = false
		_put(s, u, s.goal.exit.get_center())
		s.goal.after_house(u)
	s._check_outcome()
	check_eq(s.outcome, BattleSim.WON, "stores burnt and three away")


func test_a_quick_win_earns_a_bonus_in_three_stages() -> void:
	var s := _sim("sack")
	var stages: Array = data.battles[Skirmish.KEY]["stages"]
	check_eq(stages.size(), 3)
	var pays: Array = []
	for n in 3:
		s.turn = int(stages[n])
		var b: Dictionary = Bonus.all(s)[0]
		check(b["key"] == "speed" and b["stage"] == n and b["open"] and not b["earned"], "stage %d can still be had on its last turn" % n)
		pays.append(b["pay_pct"])
	check(pays[0] > pays[1] and pays[1] > pays[2] and pays[2] > 0, "each pays less than the one before")
	s.turn = int(stages[1])
	s.outcome = BattleSim.WON
	check(Bonus.all(s)[0]["earned"] and Bonus.earned(s)["names"].has(data.missions["bonuses"]["speed"][1]["name"]), "the second stage")
	s.turn = int(stages[2]) + 1
	check(not Bonus.all(s)[0]["earned"] and not Bonus.earned(s)["names"].is_empty(), "too late, but nobody is down")
	s.turn = 1
	s.outcome = BattleSim.LOST
	check_eq(Bonus.earned(s), {"pay_pct": 0, "xp": 0, "names": []}, "nothing for a defeat")


func test_a_bonus_for_losing_nobody() -> void:
	var s := _sim("sack")
	var held: Array = s.units.filter(func(u): return u.bound)
	held[0].alive = false
	s.outcome = BattleSim.WON
	check(Bonus.all(s)[1]["earned"], "captives are not the House's men")
	s.outcome = BattleSim.ONGOING
	var team := _one(s, "rifle_team")
	s._wound(team, 20, s.units[s.bands[0].members[0]])
	check_eq(Bonus.men_down(s), 0, "a scratch is no loss")
	s._wound(team, 110, s.units[s.bands[0].members[0]])
	s.outcome = BattleSim.WON
	check(Bonus.men_down(s) > 0 and not Bonus.all(s)[1]["earned"], "a man down is")


func test_stages_belong_to_missions_where_the_player_sets_the_pace() -> void:
	for ms in GameData.load_all().missions["missions"]:
		var stages: Array = ms.get("stages", [])
		check_eq(stages.is_empty(), ms["key"] in ["fort", "raiders"], ms["key"])
		check(stages.is_empty() or stages.size() == 3 and stages[0] < stages[1] and stages[1] < stages[2], ms["key"])


func test_relief() -> void:
	var s := _sim("relief")
	var garrison: Array = s.units.filter(func(u): return u.kind == "guest")
	check_eq(garrison.size(), 3)
	check(garrison.all(func(u): return not s.roster.has(u.id)), "they are there whoever goes")
	_only(s, 0)
	check_eq(s.goal.judge(), BattleSim.ONGOING, "the garrison alone is no relief")
	_put(s, _one(s, "nco_bell"), s.goal.spot(0))
	check_eq(s.goal.judge(), BattleSim.WON)
	for u in garrison:
		u.alive = false
	check_eq(s.goal.judge(), BattleSim.LOST, "too late")


func test_scouting() -> void:
	var s := _sim("scout")
	check(s.budget < 100, "a few men only")
	_only(s, 3)
	var u: BattleSim.Unit = s.living(BattleSim.HOUSE)[0]
	for n in 3:
		check_eq(s.goal.judge(), BattleSim.ONGOING, "")
		_put(s, u, s._free_cell_near(s.goal.spot(n)))
		s.goal.after_house(u)
	check(not s.goal.done.has(false), "all seen")
	for x in s.living(BattleSim.HOUSE):
		if x != u:
			x.alive = false
	_put(s, u, s.goal.exit.get_center())
	s.goal.after_house(u)
	check_eq(s.goal.judge(), BattleSim.WON, "one man home is enough")


func test_the_leader_bolts() -> void:
	var s := _sim("hunt")
	var chief: BattleSim.Unit = s.units[s.bands[0].leader]
	for h in s.living(BattleSim.HOUSE):
		check(not s.can_see(h, chief), "out of sight at first")
	s.raise_alarm()
	var turns := 0
	while s.outcome == BattleSim.ONGOING and turns < 9:
		s.end_turn()
		turns += 1
	check(chief.fled and s.outcome == BattleSim.LOST and turns >= 3, "gone after %d turns" % turns)
	s = _sim("hunt")
	s._wound(s.units[s.bands[0].leader], 9999, _one(s, "nco_bell"))
	s._check_outcome()
	check_eq(s.outcome, BattleSim.WON, "his death ends it")
