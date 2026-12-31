## Weapon upgrades: buying them in camp, and what they do to the guns in battle.
extends TestBase

var data: GameData


func _sim(upgrades: Array) -> BattleSim:
	data = GameData.load_all()
	data.battles["tofrek"]["upgrades"] = upgrades
	var s := BattleSim.create(data, "tofrek", MapLibrary.for_battle("tofrek", data))
	s.start_battle()
	return s


func _unit(s: BattleSim, key: String) -> BattleSim.Unit:
	for id in s.roster:
		if s.units[id].key == key:
			return s.units[id]
	return null


## Puts the unit on open ground with an enemy in plain sight, and returns him.
func _foe(s: BattleSim, u: BattleSim.Unit) -> BattleSim.Unit:
	var foe: BattleSim.Unit = s.bands[0].members.map(func(id): return s.units[id]).filter(func(x): return x.alive)[0]
	foe.waiting = false
	u.waiting = false
	for x in range(30, 70, 4):
		for z in range(30, 76, 4):
			u.cell = Vector2i(x, z)
			foe.cell = Vector2i(x + 8, z)
			if s.walk.walkable(u.cell) and s.walk.walkable(foe.cell) and s.can_see(u, foe):
				return foe
	return null


func _rich(battle := 0) -> Campaign:
	data = GameData.load_all()
	var c := Campaign.start(data, 5, "")
	c.s["money"] = 2000
	c.s["battle"] = battle
	return c


func test_data_is_sound() -> void:
	data = GameData.load_all()
	check(data.ok(), str(data.errors))
	var guns: Array = data.guns.map(func(g): return g["key"])
	for key in data.upgrades:
		var up: Dictionary = data.upgrades[key]
		check(guns.has(up["gun"]), "%s: has a heading" % key)
		check(not up.has("needs") or data.upgrades.has(up["needs"]), "%s: needs one that exists" % key)
		check(not up.has("grants") or data.abilities.has(up["grants"]), "%s: grants one that exists" % key)
		for w in up["weapons"]:
			check(data.weapons.has(w), "%s: changes a weapon that exists" % key)


func test_buying() -> void:
	var c := _rich()
	check_eq(c.upgrade_problem("rifle_burst"), "needs the Mk2 Bulldog first", "burst is for the Mk2")
	check(c.fit("rifle_mk2"), "the Mk2 can be bought")
	check_eq(c.s["money"], 2000 - int(data.upgrades["rifle_mk2"]["cost"]), "and is paid for")
	check(not c.fit("rifle_mk2"), "only once")
	check_eq(c.upgrade_problem("rifle_burst"), "after the next battle", "burst has to wait")
	c.s["battle"] = 1
	check(c.fit("rifle_burst"), "until a battle has been fought")
	c.s["money"] = 5
	check_eq(c.upgrade_problem("lmg_box"), "not enough money", "no credit")


func test_kept_in_the_save() -> void:
	const PATH := "user://test_upgrades.json"
	data = GameData.load_all()
	var c := Campaign.start(data, 5, PATH)
	c.fit("rifle_mk2")
	check_eq(Campaign.load_saved(data, PATH).s["upgrades"], ["rifle_mk2"], "loaded again")
	c.s.erase("upgrades")
	c.save()
	check_eq(Campaign.load_saved(data, PATH).s["upgrades"], [], "a save from before there were any")
	DirAccess.remove_absolute(PATH)


func test_reach_the_battle_and_the_raid() -> void:
	var c := _rich(1)
	for key in data.upgrades:
		if not c.fit(key):
			check(false, "%s: %s" % [key, c.upgrade_problem(key)])
	c.set_up("tofrek")
	var s := BattleSim.create(data, "tofrek", MapLibrary.for_battle("tofrek", data))
	c.send(s)
	check_eq(_unit(s, "rifle_team").weapon()["mag_max"], 31, "30-round magazine")
	check(_unit(s, "rifle_team").abilities.has("burst"), "burst")
	check(_unit(s, "nco_bell").abilities.has("burst"), "Bell too")
	check(not _unit(s, "spats_team").abilities.has("burst"), "not the Spats loader")
	check_eq(int(data.weapons["express_mk1"]["magazine"]), 11, "the weapon file is as it was")
	var o := c.raid_options(3)
	var made := StealthSim.prepare(data, o)
	var raid := StealthSim.open(data, made["grid"], made["layout"])
	check_eq(raid.units[raid.roster[0]].weapon()["mag_max"], 10, "the big cassette goes on the raid")
	check(not raid.units[raid.roster[0]].abilities.has("burst"), "no burst on the raid")


func test_points_battles_have_none() -> void:
	var s := _sim([])
	check_eq(_unit(s, "rifle_team").weapon()["mag_max"], 12, "standard issue")
	check(not _unit(s, "rifle_team").abilities.has("burst"), "no burst")


func test_guns() -> void:
	var s := _sim(["lmg_rate", "lmg_box", "spats_25b", "spats_tube"])
	var plain := _sim([])
	var lmg := _unit(s, "fire_team")
	check_eq(s._shots_for(lmg).size(), 20, "20 rounds a burst")
	check_eq(lmg.weapon()["mag_max"], 150, "150 in the box")
	check_eq(lmg.move_m, _unit(plain, "fire_team").move_m, "the bigger box does not slow the gunner")
	var spats := _unit(s, "spats_team")
	check_eq(s.shot_ap(spats), 1, "25B: a shot is 1 AP")
	check_eq(plain.shot_ap(_unit(plain, "spats_team")), 2, "25A: fire and pump")
	check_eq(spats.weapon()["mag_max"], 8, "7 in the tube and one up the spout")
	check_eq(s.ability_ap(spats, "stopping_blast"), 2, "the special shells cost what they did")


func test_burst() -> void:
	var s := _sim(["rifle_mk2", "rifle_burst"])
	for key in ["rifle_team", "nco_bell"]:
		var u := _unit(s, key)
		var foe := _foe(s, u)
		u.ap = 4
		var full: int = u.weapon()["mag"]
		var cost := s.shot_ap(u)
		check_eq(s.ability_target_problem(u, "burst", foe), "", "%s has a target" % key)
		var ev := s.use_ability(u, "burst", foe)
		check_eq(ev.filter(func(e): return e["t"] == "shot").size() >= 2 * u.standing(), true, "%s: two rounds a man" % key)
		check_eq(u.weapon()["mag"], full - 2, "%s: two rounds from each magazine" % key)
		check_eq(u.ap, 4 - cost, "%s: the AP of one shot" % key)
		check_eq(s.ability_problem(u, "burst"), "already used this turn", "%s: once a turn" % key)


func test_burst_with_one_round_left() -> void:
	var s := _sim(["rifle_mk2", "rifle_burst"])
	var u := _unit(s, "rifle_team")
	var foe := _foe(s, u)
	u.ap = 4
	u.weapon()["mag"] = 1
	var ev := s.use_ability(u, "burst", foe)
	check_eq(ev.filter(func(e): return e["t"] == "shot").size(), u.standing(), "one round a man")
	check_eq(u.weapon()["mag"], 0, "and empty, not below")


## Average distance from the aim of many rounds, in thousandths.
func _wide(s: BattleSim, u: BattleSim.Unit, shot: int, round_index := 0) -> int:
	u.shots_this_turn = shot
	var sum := 0.0
	for i in 400:
		sum += Vector3.RIGHT.distance_to(s.scatter(u, Vector3.RIGHT, round_index, SimRng.new(i * 77 + 5)))
	return roundi(sum * 1000.0 / 400 * 100)


func test_accuracy() -> void:
	var old := _sim([])
	var mk2 := _sim(["rifle_mk2"])
	var braked := _sim(["rifle_mk2", "rifle_brake"])
	check(_wide(mk2, _unit(mk2, "rifle_team"), 0) < _wide(old, _unit(old, "rifle_team"), 0), "the Mk2's sight")
	check(_wide(braked, _unit(braked, "rifle_team"), 2) < _wide(mk2, _unit(mk2, "rifle_team"), 2), "the compensator helps later shots")
	check_eq(_wide(braked, _unit(braked, "rifle_team"), 0), _wide(mk2, _unit(mk2, "rifle_team"), 0), "but not the first")
	check(_wide(braked, _unit(braked, "rifle_team"), 0, 1) < _wide(mk2, _unit(mk2, "rifle_team"), 0, 1), "and the second round of a burst")
	var b := _sim(["spats_25b"])
	var ported := _sim(["spats_25b", "spats_port"])
	check(_wide(ported, _unit(ported, "spats_team"), 2) < _wide(b, _unit(b, "spats_team"), 2), "the ported barrel")
