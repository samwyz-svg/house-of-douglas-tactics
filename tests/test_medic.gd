## The medic and the pistols.
extends TestBase

var data: GameData


## Bare ground with only the units the test puts there. men: unit key -> cell.
func _field(men: Dictionary, foes: Array) -> BattleSim:
	if data == null:
		data = GameData.load_all()
	var g := VoxelGrid.new(96, 12, 96, 8, data.materials)
	g.fill_box(0, 0, 0, 95, 1, 95, int(data.material_by_key["earth"]["id"]))
	var house: Array = []
	for key in men:
		house.append({"unit": key, "at": [men[key].x, men[key].y]})
	data.battles["medic_test"] = {"key": "medic_test", "name": "", "seed": 3, "house": house,
		"bands": foes.map(func(c): return {"unit": "mahdist_spear_mob", "name": "Foe", "count": 1, "at": [c.x, c.y]})}
	return BattleSim.create(data, "medic_test", g)


func _pistol(u: BattleSim.Unit) -> int:
	for i in u.weapons.size():
		if u.has_sidearm(i):
			return i
	return -1


func test_a_pistol_round_stops_in_the_first_man() -> void:
	var s := _field({"hero_marksman": Vector2i(5, 20)}, [Vector2i(10, 20), Vector2i(12, 20)])
	var u: BattleSim.Unit = s.units[0]
	var behind := {"rifle": 0, "pistol": 0}
	for name in behind:
		u.wi = 0 if name == "rifle" else _pistol(u)
		for i in 40:
			for res in s._fire_round(u, s.units[1], 0, SimRng.new(i), false):
				if res["hits"].size() > 1:
					behind[name] += 1
	check(behind["rifle"] > 20, "a rifle round goes through to the next man (%d)" % behind["rifle"])
	check_eq(behind["pistol"], 0, "a pistol round does not")


func test_comrades_behind_the_target_are_safe_from_a_pistol() -> void:
	var s := _field({"hero_marksman": Vector2i(5, 20), "rifle_team": Vector2i(13, 20), "spats_team": Vector2i(8, 20)}, [Vector2i(10, 20)])
	var u: BattleSim.Unit = s.units[0]
	var foe: BattleSim.Unit = s.units[3]
	s.units[2].cell = Vector2i(8, 30)
	check_eq(s.friend_in_line(u, foe), s.units[1], "a rifle endangers the team behind him")
	u.wi = _pistol(u)
	check_eq(s.friend_in_line(u, foe), null, "a pistol does not")
	for i in 200:
		check(not s._comrades_caught(u, foe, SimRng.new(i)).has(1), "never")
	s.units[2].cell = Vector2i(8, 20)
	check_eq(s.friend_in_line(u, foe), s.units[2], "a comrade in between is still in the way")


func test_pistol_drawn_on_overwatch() -> void:
	var s := _field({"hero_marksman": Vector2i(5, 20), "rifle_team": Vector2i(13, 20)}, [Vector2i(10, 20)])
	var u: BattleSim.Unit = s.units[0]
	var foe: BattleSim.Unit = s.units[2]
	u.watch_ap = 1
	var ev := s.react_to(foe)
	check(not ev.is_empty() and ev.filter(func(e): return e["t"] == "shot").all(func(e): return e["weapon"] == "pistol_50"), "his rifle is blocked, so he draws")
	check_eq([u.wi, u.watch_ap], [0, 0], "and holds the rifle again")
	s.units[1].cell = Vector2i(13, 40)
	foe.alive = true
	foe.hp = foe.hp_max
	u.watch_ap = 1
	check_eq(s._reaction_weapon(u, foe, 1), 0, "with a clear line he uses the rifle")
	u.weapons[0]["mag"] = 0
	check_eq(s._reaction_weapon(u, foe, 1), _pistol(u), "an empty rifle, and he draws")
	foe.cell = Vector2i(5, 45)
	check_eq(s._reaction_weapon(u, foe, 1), -1, "but not for a man far off")


func test_only_the_leader_fires_the_pistol() -> void:
	var s := _field({"fire_team": Vector2i(5, 20)}, [Vector2i(10, 20)])
	var u: BattleSim.Unit = s.units[0]
	u.wi = _pistol(u)
	var rifle: int = u.weapons[1]["mag"]
	check_eq(s.shot_ap(u), 1, "1 AP")
	var shots := s.shoot(u, s.units[1]).filter(func(e): return e["t"] == "shot")
	check_eq(shots.size(), 2, "two quick rounds")
	check(shots.all(func(e): return e["man"] == 0), "both from the gunner")
	check_eq([u.weapons[2]["mag"], u.weapons[1]["mag"]], [38, rifle], "out of the pistol alone")
	s = _field({"hero_marksman": Vector2i(5, 20)}, [Vector2i(10, 20)])
	s.shoot(s.units[0], s.units[1])
	check_eq(s.units[0].weapons[1]["mag"], 12, "and a lone officer does not fire it along with his rifle")


func test_patch_up() -> void:
	var s := _field({"medic": Vector2i(5, 20), "rifle_team": Vector2i(6, 20)}, [Vector2i(40, 40)])
	var m: BattleSim.Unit = s.units[0]
	var team: BattleSim.Unit = s.units[1]
	check(s.ability_target_problem(m, "patch_up", team) != "", "nobody is hurt")
	team.hp = 130
	check(not s.use_ability(m, "patch_up", team).is_empty(), "patched")
	check_eq([team.hp, m.ap, m.dressings], [190, 2, 3], "60 HP, 2 AP, a dressing")
	team.hp = 80
	m.used.clear()
	s.use_ability(m, "patch_up", team)
	check_eq([team.hp, team.standing()], [100, 1], "the fallen man stays down")
	m.used.clear()
	m.ap = 4
	m.hp = 50
	check_eq(s.ability_target_problem(m, "patch_up", m), "", "he can see to himself")
	m.dressings = 0
	check_eq(s.ability_problem(m, "patch_up"), "no dressings left")


func test_save_a_life() -> void:
	var s := _field({"medic": Vector2i(5, 20), "rifle_team": Vector2i(6, 20), "nco_bell": Vector2i(5, 21)}, [Vector2i(40, 40)])
	var m: BattleSim.Unit = s.units[0]
	var team: BattleSim.Unit = s.units[1]
	var bell: BattleSim.Unit = s.units[2]
	check(s.ability_target_problem(m, "save_life", team) != "", "nobody is down")
	team.hp = 90
	s._wound(bell, 999, s.units[3])
	check(s.ability_target_problem(m, "patch_up", bell) != "", "a fallen man can't be patched up")
	team.nerve = 5
	check(not s.use_ability(m, "save_life", bell).is_empty(), "Bell is saved")
	check(not bell.alive and team.nerve == 7, "still out of it, but his men take heart")
	check(s.ability_target_problem(m, "save_life", bell) != "", "once is enough")
	m.used.clear()
	check(not s.use_ability(m, "save_life", team).is_empty() and team.men_down() == 0, "and one of the team")
	for i in 60:
		s.outcome = BattleSim.LOST
		s.shot_counter = i
		check_eq(s.nco_fates()[bell.id], "wounded", "never dead")


func test_no_man_left_behind() -> void:
	var s := _field({"medic": Vector2i(5, 20), "rifle_team": Vector2i(9, 20), "nco_bell": Vector2i(5, 24)}, [Vector2i(40, 40)])
	var m: BattleSim.Unit = s.units[0]
	s.units[1].hp = 40
	s._wound(s.units[2], 999, s.units[3])
	check(s.use_ability(m, "no_man_left").is_empty(), "needs full momentum")
	s.momentum = s.momentum_max()
	s.use_ability(m, "no_man_left")
	check_eq([s.units[1].hp, s.units[1].saved, s.units[2].saved, m.dressings], [100, 1, 1, 4])


func test_campaign_medic() -> void:
	data = GameData.load_all()
	var c := Campaign.start(data, 5, "")
	check_eq(c.people("medic").size(), 1, "the company has one")
	c.s["money"] = 100
	check(not c.can_buy("medic"), "and needs no other")
	Skirmish.make(data, c.options())
	c.set_up(Skirmish.KEY)
	var s := BattleSim.create(data, Skirmish.KEY, MapLibrary.for_battle("tofrek", data))
	var fresh := JSON.stringify(c.s)
	var died := [0, 0]
	for saved in 2:
		for i in 30:
			c.s = JSON.parse_string(fresh)
			c.s["battle"] = 0                         # JSON has no whole numbers
			s.outcome = BattleSim.ONGOING
			for id in s.roster:
				var u: BattleSim.Unit = s.units[id]
				if not u.waiting:
					u.alive = true
					u.hp = u.hp_max
			c.send(s)
			for u in s.living(BattleSim.HOUSE):
				if u.kind == "team":
					u.hp = 0
					u.alive = false
					u.saved = u.members * saved
			s.outcome = BattleSim.LOST
			s.shot_counter = i
			died[saved] += c.finish(s)["dead"].size()
	check(died[0] > 20, "men die (%d)" % died[0])
	check_eq(died[1], 0, "but not those he got to")
	c = Campaign.start(data, 5, "")
	c.people("medic")[0]["dead"] = true
	c.s["money"] = 100
	check(c.buy("medic") and c.s["money"] == 60, "another can be hired")
	check_eq(c.s["people"].filter(func(p): return p["unit"] == "medic").size(), 1, "who takes his place")
	c.set_up(Skirmish.KEY)
	for h in data.battles[Skirmish.KEY]["house"]:
		check(h["unit"] != "medic" or not h.has("out"), "and can come")
