## The sword and pistol fighter: his blade on the House's own turn, his size, and
## where he can be picked.
extends TestBase

var data: GameData


## A points battle with only the swordsman fielded, nobody else on the map near him.
func _alone() -> Array:
	if data == null:
		data = GameData.load_all()
	var made := Skirmish.make(data, {"seed": 4, "limit": 120, "enemy_pct": 100})
	var s := BattleSim.create(data, Skirmish.KEY, made["grid"])
	var id: int = s.roster.filter(func(i): return s.units[i].key == "swordsman")[0]
	check_eq(s.lineup_problem({id: 1}), "", "he needs no NCO")
	s.set_lineup({id: 1})
	s.start_battle()
	return [s, s.units[id]]


## Puts n enemies of the first band beside him and the rest far off.
func _beside(s: BattleSim, u: BattleSim.Unit, n: int) -> Array:
	for x in s.living(BattleSim.ENEMY):
		x.waiting = true
	var men: Array = s.bands[0].members.slice(0, n).map(func(i): return s.units[i])
	var spots := WalkGrid.DIRS.map(func(d): return u.cell + d).filter(func(c): return s.walk.walkable(c) and s.unit_at(c) == null)
	check(spots.size() >= n, "room for %d beside him" % n)
	for i in n:
		men[i].waiting = false
		men[i].cell = spots[i]
	return men


func test_he_is_big() -> void:
	var p := _alone()
	var u: BattleSim.Unit = p[1]
	check(u.hp_max > int(data.rule("house_hp_per_body")), "tougher than one man")
	for x in range(4, 90):               # stand him in the open, or he kneels behind cover
		var c := Vector2i(x, 48)
		if p[0].walk.walkable(c) and p[0].cover_at(c).is_empty():
			u.cell = c
			break
	p[0]._update_crouch(u)
	check(u.height > 1.8, "taller")
	check_eq(u.members, 1, "one man")
	u.suppression = 999
	p[0]._update_crouch(u)
	var low := u.height
	u.suppression = 0
	p[0]._update_crouch(u)
	check(low < u.stand_height and u.height == u.stand_height, "back to his own height after kneeling")


func test_a_blow_costs_ap_and_needs_reach() -> void:
	var p := _alone()
	var s: BattleSim = p[0]
	var u: BattleSim.Unit = p[1]
	var foe: BattleSim.Unit = _beside(s, u, 1)[0]
	var hp := foe.hp
	var home := foe.cell
	foe.cell = home + (home - u.cell) * 3
	check(s.strike(u, foe).is_empty() and foe.hp == hp, "out of reach")
	foe.cell = home
	u.ap = 0
	check(s.strike(u, foe).is_empty() and foe.hp == hp, "no AP")
	u.ap = 2
	var ev := s.strike(u, foe)
	check_eq(ev[0]["t"], "melee", "strikes")
	check_eq(u.ap, 1, "for 1 AP")
	check(not foe.alive, "one blow kills a footman")
	check(u.weapon()["mag"] == u.weapon()["mag_max"], "no round spent")


func test_his_sword_parries() -> void:
	var p := _alone()
	var foe: BattleSim.Unit = _beside(p[0], p[1], 1)[0]
	var armed: int = p[0].melee_damage(foe, p[1])
	p[1].melee = {}
	check(armed < p[0].melee_damage(foe, p[1]), "less harm hand to hand")


func test_lying_down_he_has_only_the_pistol() -> void:
	var p := _alone()
	var s: BattleSim = p[0]
	var u: BattleSim.Unit = p[1]
	var foe: BattleSim.Unit = _beside(s, u, 1)[0]
	check(s.uses_blade(u, foe), "standing, the sword")
	s.set_stance(u, BattleSim.PRONE)
	check(not s.uses_blade(u, foe) and s.strike(u, foe).is_empty(), "no blow lying down")
	check(not s.shoot(u, foe).is_empty(), "but he can shoot the same man")


func test_his_blows_break_a_band_and_win_the_battle() -> void:
	var p := _alone()
	var s: BattleSim = p[0]
	var u: BattleSim.Unit = p[1]
	var men := _beside(s, u, 1)
	var b: BattleSim.Band = s.bands[0]
	var other: int = b.members.filter(func(i): return i != men[0].id)[0]
	b.members = [men[0].id, other]
	b.start_count = 9                    # he is the eighth to fall; the last man runs
	for x in s.bands.slice(1):
		x.broken = true
	var ev := s.strike(u, men[0])
	check(ev.any(func(e): return e["t"] == "broken"), "the band breaks")
	check_eq(s.outcome, BattleSim.WON, "and the battle is won at once")


func test_clear_a_space() -> void:
	var p := _alone()
	var s: BattleSim = p[0]
	var u: BattleSim.Unit = p[1]
	s.momentum = s.momentum_max()
	for x in s.living(BattleSim.ENEMY):
		x.waiting = true
	check_eq(s.ability_problem(u, "clear_a_space"), "nobody within reach")
	var men := _beside(s, u, 3)
	men[2].hp = 500
	var ap := u.ap
	check(not s.use_ability(u, "clear_a_space").is_empty(), "used")
	check_eq([men[0].alive, men[1].alive, men[2].alive], [false, false, true], "the first two fall")
	check_eq(s.suppression_level(men[2]), BattleSim.PINNED, "the third is pinned")
	check_eq([u.ap, s.momentum < s.momentum_max()], [ap, true], "costs momentum, not AP")


func test_headlong_gives_free_steps() -> void:
	var p := _alone()
	var u: BattleSim.Unit = p[1]
	check(not p[0].use_ability(u, "headlong").is_empty(), "used")
	check_eq([u.ap, u.free_move_ap], [p[0].ap_per_turn, 2], "moves free, AP kept for the sword")


func test_only_in_points_battles() -> void:
	var p := _alone()
	for limit in data.skirmish["lineups"]:
		for i in data.skirmish["lineups"][limit]:
			check(data.skirmish["roster"][int(i)]["unit"] != "swordsman", "he is a choice, never a default")
	var c := Campaign.start(data, 7, "")
	Skirmish.make(data, c.options())
	c.set_up(Skirmish.KEY)
	check(not data.battles[Skirmish.KEY]["house"].any(func(h): return h["unit"] == "swordsman"), "not one of the company until he is hired")
	c.s["money"] = 100
	check(c.buy("fighter") and not c.buy("fighter"), "once")
	Skirmish.make(data, c.options())
	c.set_up(Skirmish.KEY)
	check(data.battles[Skirmish.KEY]["house"].any(func(h): return h["unit"] == "swordsman" and h["stats"]["melee_accuracy"] == 18), "then he is")
