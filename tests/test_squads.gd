## Squads: named NCOs, the teams under them and what they do for those teams.
extends TestBase

var data: GameData


## Tofrek in deployment, with no points limit.
func _sim() -> BattleSim:
	if data == null:
		data = GameData.load_all()
	var s := BattleSim.create(data, "tofrek", MapLibrary.for_battle("tofrek", data))
	s.budget = 0
	return s


func _id(s: BattleSim, name: String) -> int:
	for id in s.roster:
		if s.units[id].name == name:
			return id
	runner.fail("no %s on the roster" % name)
	return -1


## A battle under way with this NCO and one team of two or more, side by side.
func _pair(nco_name: String, team_name: String) -> Array:
	var s := _sim()
	var nco: BattleSim.Unit = s.units[_id(s, nco_name)]
	var team: BattleSim.Unit = s.units[_id(s, team_name)]
	s.set_lineup({nco.id: 1, team.id: s.min_men(team)})
	team.cell = s._free_cell_near(nco.cell)
	s.start_battle()
	return [s, nco, team]


func _far(s: BattleSim, nco: BattleSim.Unit, team: BattleSim.Unit) -> void:
	team.cell = s._free_cell_near(nco.cell + Vector2i(0, -20))
	check(s.distance_m(nco, team) > float(data.rule("squad_range_m")), "out of his reach")


func test_nco_data() -> void:
	var s := _sim()
	var heads := {}
	var ncos := 0
	for u in data.units.values():
		if not u.get("nco", false):
			continue
		ncos += 1
		check(ResourceLoader.exists("res://art/units/%s.glb" % u["head"]), "%s has a head" % u["name"])
		check(ResourceLoader.exists("res://art/portraits/%s.png" % u["key"]), "%s has a portrait" % u["name"])
		check(not heads.has(u["head"]), "%s has a face of his own" % u["name"])
		heads[u["head"]] = true
		check(Color.html_is_valid(u["color"]), "%s has a colour" % u["name"])
		for k in u["leads"]["units"]:
			check(data.units.has(k), "%s leads a known unit" % u["name"])
		_id(s, u["name"])
	check_eq(ncos, 4, "NCOs")


func test_every_team_needs_an_nco() -> void:
	var s := _sim()
	var rifles := _id(s, "Rifle team")
	var bell := _id(s, "Sgt Bell")
	check(s.lineup_problem({rifles: 2}) != "", "nobody leads it")
	check_eq(s.lineup_problem({rifles: 2, bell: 1}), "", "Bell does")
	check_eq(s.lineup_problem({_id(s, "Officer"): 1}), "", "the officer needs nobody")
	var four := {bell: 1}
	for name in ["Rifle team", "Second rifle team", "LMG team", "Spats team"]:
		four[_id(s, name)] = 2
	check(s.lineup_problem(four) != "", "four teams are too many for one man")
	four[_id(s, "Sgt Pike")] = 1
	check_eq(s.lineup_problem(four), "", "but not for two")


func test_teams_go_where_the_player_puts_them() -> void:
	var s := _sim()
	var rifles := _id(s, "Rifle team")
	var lmg := _id(s, "LMG team")
	var bell := _id(s, "Sgt Bell")
	var hesketh := _id(s, "CSM Hesketh")
	var picks := {bell: 1, hesketh: 1, rifles: 2, lmg: 2}
	check_eq(s.squads_for(picks), {rifles: bell, lmg: hesketh}, "each to the NCO of its kind")
	s.set_lineup(picks, {rifles: hesketh, lmg: hesketh})
	check_eq([s.units[rifles].squad, s.units[lmg].squad], [hesketh, hesketh], "unless the player says otherwise")
	picks.erase(hesketh)
	s.set_lineup(picks, {rifles: hesketh, lmg: hesketh})
	check_eq([s.units[rifles].squad, s.units[lmg].squad], [bell, bell], "an NCO who stays behind leads nobody")


func test_steadier_near_their_own_nco() -> void:
	var p := _pair("Sgt Bell", "LMG team")
	var s: BattleSim = p[0]
	var team: BattleSim.Unit = p[2]
	check_eq(s.led_by(team), p[1], "Bell leads it")
	team.suppression = team.nerve_max
	check_eq(s.suppression_level(team), BattleSim.SUPPRESSED, "enough to pin it, but Bell is there")
	team.nerve = 5
	s._start_unit_turn(team)
	check_eq(team.nerve, 6, "and it gets its Nerve back")
	_far(s, p[1], team)
	check(s.led_by(team) == null, "too far away")
	team.suppression = team.nerve_max
	check_eq(s.suppression_level(team), BattleSim.PINNED, "alone, it is pinned")


func test_pinned_team_stands_up_when_its_nco_arrives() -> void:
	var p := _pair("Sgt Bell", "LMG team")
	var s: BattleSim = p[0]
	var nco: BattleSim.Unit = p[1]
	var team: BattleSim.Unit = p[2]
	_far(s, nco, team)
	team.suppression = team.nerve_max
	s._update_crouch(team)
	check(team.crouched, "down")
	var level := s.suppression_level(team)
	nco.cell = s._free_cell_near(team.cell)
	s._squad_changed(nco)
	check(level == BattleSim.PINNED and s.suppression_level(team) == BattleSim.SUPPRESSED, "no longer pinned beside him")


func test_specialties() -> void:
	var p := _pair("CSM Hesketh", "LMG team")
	var s: BattleSim = p[0]
	var near := s.reload_ap(p[2])
	_far(s, p[1], p[2])
	check_eq(s.reload_ap(p[2]), near + 1, "Hesketh saves the gun 1 AP")
	p = _pair("CSM Hesketh", "Rifle team")
	check(p[0]._specialty(p[2]).is_empty(), "riflemen are not his trade")

	p = _pair("Sgt Bell", "Rifle team")
	s = p[0]
	var dir := func() -> float:
		return s.scatter(p[2], Vector3.RIGHT, 0, SimRng.new(3)).angle_to(Vector3.RIGHT)
	p[2].crouched = true               # the same stance both times
	var tight: float = dir.call()
	_far(s, p[1], p[2])
	check(tight < dir.call() * 0.85, "Bell's riflemen shoot tighter")

	p = _pair("Sgt Ozaawindib", "Scout pair")
	check_eq(p[2].free_move_ap, 1, "scouts start the turn with a free move")

	p = _pair("Sgt Pike", "Spats team")
	s = p[0]
	var foe: BattleSim.Unit = s.units[s.bands[0].members[-1]]
	foe.waiting = false
	foe.cell = s._free_cell_near(p[2].cell)
	var hurt := func() -> int:
		return s.melee_attack(foe, p[2])[0]["dmg"]
	var led: int = hurt.call()
	p[1].cell = s._free_cell_near(p[2].cell + Vector2i(0, -20))
	check(led < hurt.call(), "Pike's men know how to take a blade")


func test_squad_abilities() -> void:
	var p := _pair("CSM Hesketh", "LMG team")
	var s: BattleSim = p[0]
	var team: BattleSim.Unit = p[2]
	check(s.ability_target_problem(p[1], "ammunition_up", team) != "", "nothing to reload")
	team.weapon()["mag"] = 0
	team.squad = -1
	check(s.use_ability(p[1], "ammunition_up", team).is_empty(), "not his team")
	team.squad = p[1].id
	check(not s.use_ability(p[1], "ammunition_up", team).is_empty(), "his own")
	check_eq(team.weapon()["mag"], team.weapon()["mag_max"], "loaded")
	check_eq(team.ap, s.ap_per_turn, "for free")
	p = _pair("Sgt Ozaawindib", "Rifle team")
	check(not p[0].use_ability(p[1], "on_me").is_empty(), "On Me")
	check_eq(p[2].free_move_ap, 2, "his team moves for free")


func test_losing_the_nco_shakes_his_squad() -> void:
	var p := _pair("Sgt Bell", "Rifle team")
	var s: BattleSim = p[0]
	var nerve: int = p[2].nerve
	s._wound(p[1], 999, s.units[s.bands[0].members[0]])
	check(not p[1].alive, "Bell is down")
	check_eq(p[2].nerve, nerve - int(data.rule("nco_down_nerve_loss")), "his team loses heart")
	check(s.led_by(p[2]) == null, "and his bonuses")


func test_downed_ncos_are_usually_wounded() -> void:
	var p := _pair("Sgt Bell", "Rifle team")
	var s: BattleSim = p[0]
	check(s.nco_fates().is_empty(), "nobody knows until it is over")
	s.outcome = BattleSim.WON
	check_eq(s.nco_fates(), {p[1].id: "fit"}, "only those who came, and he is well")
	p[1].alive = false
	for won in [true, false]:
		s.outcome = BattleSim.WON if won else BattleSim.LOST
		var dead := 0
		for i in 1000:
			s.shot_counter = i
			var fate: String = s.nco_fates()[p[1].id]
			check_eq(fate, s.nco_fates()[p[1].id], "asked twice, the same answer")
			dead += 1 if fate == "dead" else 0
		var pct := int(data.rule("nco_death_pct_won" if won else "nco_death_pct_lost"))
		check(absi(dead / 10 - pct) <= 4, "%d%% dead, not %d%%" % [dead / 10, pct])


## On generated maps a squad starts together, inside the camp, whoever is brought in.
func test_squads_start_together() -> void:
	_sim()
	for sd in range(1, 9):
		var made := Skirmish.make(data, {"seed": sd, "limit": 240, "enemy_pct": 100})
		var s := BattleSim.create(data, Skirmish.KEY, made["grid"])
		_check_together(s, sd)
		s.budget = 0
		var all := {}
		for id in s.roster:
			all[id] = s.min_men(s.units[id])
		check(not s.set_lineup(all).is_empty(), "map %d: everyone comes" % sd)
		_check_together(s, sd)


func _check_together(s: BattleSim, sd: int) -> void:
	var cells := {}
	var led := 0
	var teams := 0
	for u in s.living(BattleSim.HOUSE):
		check(s.deploy_camp.has_point(u.cell), "map %d: %s is in the camp" % [sd, u.name])
		check(not cells.has(u.cell), "map %d: %s has a cell of its own" % [sd, u.name])
		cells[u.cell] = true
		if u.squad >= 0:
			teams += 1
			led += 1 if s.led_by(u) != null else 0
	check(led * 3 >= teams * 2, "map %d: only %d of %d teams start near their NCO" % [sd, led, teams])
