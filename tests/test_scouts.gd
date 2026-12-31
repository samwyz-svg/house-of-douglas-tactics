## The Ottawa Scouts: ambush, strike and withdraw, hand axe and leather shield.
extends TestBase

const AT := Vector2i(20, 20)

var data: GameData


## Bare ground, the scouts at AT and spearmen (one band) where the test wants them.
## wall: a stone wall across the field at this x (cells), too high to see over.
func _field(foes: Array, wall := -1, key := "scout_pair") -> BattleSim:
	if data == null:
		data = GameData.load_all()
	var g := VoxelGrid.new(128, 12, 96, 8, data.materials)
	g.fill_box(0, 0, 0, 127, 1, 95, int(data.material_by_key["earth"]["id"]))
	if wall >= 0:
		g.fill_box(wall * 2, 2, 0, wall * 2 + 1, 8, 95, int(data.material_by_key["stone"]["id"]))
	data.battles["scout_test"] = {"key": "scout_test", "name": "", "seed": 3, "house": [{"unit": key, "at": [AT.x, AT.y]}],
		"bands": [{"unit": "mahdist_spear_mob", "name": "Foe", "count": foes.size(), "at": [40, 20]}]}
	var s := BattleSim.create(data, "scout_test", g)
	for i in foes.size():
		s.units[1 + i].cell = foes[i]
		s.units[1 + i].shield = {}
		s._update_crouch(s.units[1 + i])
	s._start_turn(BattleSim.HOUSE)
	return s


func test_unseen_only_out_of_sight_or_far_off() -> void:
	check(not _field([Vector2i(35, 20)]).units[0].unseen, "15 m in the open: seen")
	check(_field([Vector2i(55, 20)]).units[0].unseen, "35 m: not noticed")
	check(_field([Vector2i(35, 20)], 28).units[0].unseen, "behind a wall: not seen")
	var s := _field([Vector2i(41, 20)])
	check(not s.units[0].unseen, "21 m standing: seen")
	s.units[0].stance = BattleSim.PRONE
	s._update_crouch(s.units[0])
	s._start_turn(BattleSim.HOUSE)
	check(s.units[0].unseen, "21 m lying down: not noticed")
	check(not _field([Vector2i(55, 20)], -1, "rifle_team").units[0].unseen, "riflemen are no scouts")


func test_ambush_is_tighter_and_shakes_the_band() -> void:
	var s := _field([Vector2i(30, 20), Vector2i(31, 21), Vector2i(31, 28)])
	var u: BattleSim.Unit = s.units[0]
	var wide := 0.0
	var tight := 0.0
	for i in 60:
		u.unseen = false
		wide += s.scatter(u, Vector3.RIGHT, 0, SimRng.new(i)).angle_to(Vector3.RIGHT)
		u.unseen = true
		tight += s.scatter(u, Vector3.RIGHT, 0, SimRng.new(i)).angle_to(Vector3.RIGHT)
	check(absf(tight / wide - 0.6) < 0.02, "60%% of the spread (%.2f)" % (tight / wide))
	var ev := s._after_attack(u, s.units[1], true)
	check(ev.any(func(e): return e["t"] == "state"), "somebody is shaken")
	check(s.suppression_level(s.units[2]) != BattleSim.STEADY, "the man beside him")
	check_eq(s.suppression_level(s.units[3]), BattleSim.STEADY, "not one 8 m off")
	check(not u.unseen, "the next shot is no ambush")
	u.unseen = true
	s.units[3].suppression = 0
	s._after_attack(u, s.units[3], false)
	check_eq(s.units[3].suppression, 0, "a miss shakes nobody")


func test_strike_and_withdraw_once_a_turn() -> void:
	var s := _field([Vector2i(32, 20)])
	var u: BattleSim.Unit = s.units[0]
	s.shoot(u, s.units[1])
	check_eq([u.ap, u.free_move_ap], [2, 1], "1 AP of free movement after the first shot")
	if s.units[1].active():
		s.shoot(u, s.units[1])
		check_eq(u.free_move_ap, 1, "but not after the second")


func test_axe_in_the_hand_and_thrown() -> void:
	var s := _field([Vector2i(21, 20), Vector2i(26, 20), Vector2i(40, 20)])
	var u: BattleSim.Unit = s.units[0]
	check_eq([u.axes, u.melee["key"]], [2, "hand_axe"], "an axe each")
	check(s.uses_blade(u, s.units[1]), "a man beside them gets the axe")
	check(not s.strike(u, s.units[1]).is_empty(), "a blow")
	check_eq(u.ap, 3, "for 1 AP")
	check_eq(s.ability_target_problem(u, "throw_axe", s.units[3]), "too far (10 m at most)")
	var ev := s.use_ability(u, "throw_axe", s.units[2])
	check(ev.any(func(e): return e["t"] == "shot" and e["weapon"] == "thrown_axe"), "it flies")
	check_eq([u.axes, u.ap, u.weapons.size(), u.weapon()["key"]], [1, 2, 2, "dsl_cx"], "one left, crossbow in hand")
	if not s.units[2].active():
		s.units[2].alive = true
		s.units[2].hp = 60
	s.outcome = BattleSim.ONGOING
	s.use_ability(u, "throw_axe", s.units[2])
	s.outcome = BattleSim.ONGOING
	check_eq([u.axes, u.melee.is_empty()], [0, true], "none left to strike with")
	check_eq(s.ability_problem(u, "throw_axe"), "no axes left")


func test_a_thrown_axe_hurts_and_makes_no_noise() -> void:
	var hits := 0
	for sd in 30:
		var s := _field([Vector2i(26, 20)])
		s.seed_value = sd
		s.bands[0].asleep = true
		var ev := s.use_ability(s.units[0], "throw_axe", s.units[1])
		hits += 1 if ev.any(func(e): return e["t"] == "hit") else 0
		check_eq(s.alarm_turn, -1, "no alarm")
	check(hits >= 25, "hardly ever misses a sleeping man at 6 m (%d of 30)" % hits)


func test_shield_up_and_slung() -> void:
	var s := _field([Vector2i(30, 20), Vector2i(21, 20)])
	var u: BattleSim.Unit = s.units[0]
	var foe: BattleSim.Unit = s.units[1]
	var open := s.melee_chance(foe, u)
	check(u.shield.is_empty(), "slung to begin with")
	s.use_ability(u, "shield")
	check_eq([u.ap, u.shield["key"]], [3, "leather_shield"], "1 AP to ready")
	check_eq(open - s.melee_chance(foe, u), 35, "fewer blows land")
	check_eq(s.shot_problem(u, foe), "sling the shield first")
	check(s.shoot(u, foe).is_empty(), "no crossbow with it on the arm")
	check_eq(s.ability_problem(u, "overwatch"), "sling the shield first")
	check_eq(s.strike_problem(u, s.units[2]), "", "the axe is free")
	check(u.facing.x > 0.9, "toward the enemy")
	s.use_ability(u, "shield")
	check(u.shield.is_empty(), "slung again")
	check_eq(s.shot_problem(u, foe), "")
	var nco := _field([Vector2i(30, 20)], -1, "nco_lavalley")
	nco.use_ability(nco.units[0], "shield")
	nco.switch_weapon(nco.units[0])
	check_eq(nco.shot_problem(nco.units[0], nco.units[1]), "", "the sergeant can use his pistol behind it")
	var line := _field([Vector2i(30, 20)], -1, "rifle_team")
	check(line.ability_problem(line.units[0], "shield") != "", "riflemen have none")


func test_shield_stops_bolts_and_not_rifles() -> void:
	var s := _field([Vector2i(30, 20)])
	var u: BattleSim.Unit = s.units[0]
	s.use_ability(u, "shield")
	for energy in [4, 6, 40]:
		var at := s.feet(u) + Vector3(5, u.height * 0.66, 0)
		var res := s.bal.trace(at, Vector3.LEFT, energy, 20.0, [[0, s.feet(u), u.radius, u.height, "stand", u.facing, u.shield]], false)
		check_eq(res["hits"][0][2] == "shield", energy < 8, "energy %d" % energy)


func test_light_enough_and_cheap_thorn() -> void:
	var s := _field([Vector2i(40, 20)])
	check_eq(s.units[0].move_m >= 16.0, true, "the axe and shield don't slow them (%s m)" % s.units[0].move_m)
	check_eq(s.ability_ap(s.units[0], "cut_thorn"), 1, "an axe makes short work of thorn")


func test_old_saves_keep_the_sergeant() -> void:
	data = GameData.load_all()
	var path := "user://test_scouts_old_save.json"
	var c := Campaign.start(data, 5, path)
	c.holder("nco_lavalley")["xp"] = 7
	c.save()
	var f := FileAccess.open(path, FileAccess.READ_WRITE)
	var old := FileAccess.get_file_as_string(path).replace("nco_lavalley", "nco_ozaawindib").replace("Lavalley", "Ozaawindib")
	f.resize(0)
	f.store_string(old)
	f.close()
	var back := Campaign.load_saved(data, path)
	DirAccess.remove_absolute(path)
	check_eq([back.holder("nco_lavalley")["name"], back.holder("nco_lavalley")["xp"]], ["Sgt Lavalley", 7], "same man, new name")
