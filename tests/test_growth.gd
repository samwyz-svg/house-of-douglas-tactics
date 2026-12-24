## Stats and skills of the NCOs and teams: what they do in a battle, and buying them in camp.
extends TestBase

const PATH := "user://test_growth.json"

var data: GameData


## Tofrek under way with one NCO and one team of two, side by side, having learned this.
func _pair(nco_key: String, team_key: String, nco_skills := [], team_skills := [], stats := {}) -> Array:
	data = GameData.load_all()
	for h in data.battles["tofrek"]["house"]:
		for who in [[nco_key, nco_skills], [team_key, team_skills]]:
			if h["unit"] == who[0]:
				h["skills"] = who[1]
				h["stats"] = data.base_stats(h["unit"])
				h["stats"].merge(stats, true)
	var s := BattleSim.create(data, "tofrek", MapLibrary.for_battle("tofrek", data))
	s.budget = 0
	var got: Array = [s]
	for key in [nco_key, team_key]:
		got.append(s.units[s.roster.filter(func(id): return s.units[id].key == key)[0]])
	s.set_lineup({got[1].id: 1, got[2].id: s.min_men(got[2])})
	got[2].cell = s._free_cell_near(got[1].cell)
	s.start_battle()
	return got


## The men of band 0 in a knot this far from the unit, where it can see them all.
func _foes(s: BattleSim, u: BattleSim.Unit, metres: int) -> Array:
	for x in s.units:
		if x.side != BattleSim.HOUSE:
			x.waiting = true
	var out: Array = s.bands[0].members.map(func(id): return s.units[id])
	for x in range(15, 80, 5):
		for z in range(20, 80, 5):
			u.cell = Vector2i(x, z)
			if not s.walk.walkable(u.cell):
				continue
			s._update_crouch(u)
			for f in out:
				f.waiting = true
				f.cell = s._free_cell_near(u.cell + Vector2i(0, -metres))
				f.waiting = false
				s._update_crouch(f)
			if out.all(func(f): return s.can_see(u, f)):
				return out
	runner.fail("no open ground")
	return out


func test_data() -> void:
	data = GameData.load_all()
	for key in data.growth["trees"]:
		check(data.units.has(key), "%s is a unit" % key)
		var seen := {}
		for row in data.growth["trees"][key]:
			for k in row:
				check(data.skills.has(k) and not seen.has(k), "%s: %s" % [key, k])
				seen[k] = true
	for k in data.skills.values():
		check(data.growth["trees"].values().any(func(t): return t.any(func(r): return r.has(k["key"]))), "somebody can learn %s" % k["key"])
		check(data.abilities.has(k["effect"].get("grants", "aim")), "%s gives a real ability" % k["key"])
	for u in data.units.values():
		if u.get("nco", false) or (u["kind"] == "team" and u.has("abilities")):
			check(data.growth["trees"].has(u["key"]), "%s has a tree" % u["key"])
		if u.get("nco", false):
			check_eq(data.base_stats(u["key"]).values().reduce(func(a, b): return a + b), 12, "%s starts level with the others" % u["name"])


func test_stats() -> void:
	var p := _pair("nco_bell", "rifle_team")
	check_eq(p[2].hp_max, 200, "an average team is as it was")
	var move: float = p[2].move_m
	var miss := func(q: Array) -> float:
		return q[0].scatter(q[2], Vector3.RIGHT, 0, SimRng.new(3)).angle_to(Vector3.RIGHT)
	var wide: float = miss.call(p)
	p = _pair("nco_bell", "rifle_team", [], [], {"marksmanship": 6, "toughness": 5, "fitness": 4, "leadership": 5})
	check_eq([p[2].hp_max, p[2].hp, p[2].move_m], [240, 240, move + 1], "tougher and faster")
	check(absf(miss.call(p) / wide - 0.76) < 0.02, "24% tighter")
	check_eq(p[0].squad_range(p[1]), 16.0, "Bell is heard further off")
	p[2].cell = p[1].cell + Vector2i(0, 15)
	check(p[0].led_by(p[2]) == p[1], "15 m away")


func test_passive_skills() -> void:
	var p := _pair("nco_hesketh", "rifle_team")
	var reload: int = p[0].reload_ap(p[2])
	p = _pair("nco_hesketh", "rifle_team", ["cool_head", "inspiring", "drill_sergeant"], ["steady_shot", "quick_hands"])
	var s: BattleSim = p[0]
	check_eq(p[1].steadiness, 1.5, "Cool Head")
	check_eq(s.reload_ap(p[2]), maxi(1, reload - 2), "Quick Hands, and Hesketh drills riflemen too")
	p[2].nerve = 5
	s._start_unit_turn(p[2])
	check_eq(p[2].nerve, 7, "Inspiring")
	var miss := func() -> float:
		return s.scatter(p[2], Vector3.RIGHT, 0, SimRng.new(3)).angle_to(Vector3.RIGHT)
	var plain: float = miss.call()
	p[2].aimed = true
	check(absf(miss.call() / plain - 0.4) < 0.02, "Steady Shot")
	p = _pair("nco_ozaawindib", "scout_pair", ["light_feet"], ["ghost", "light_feet"])
	check_eq([p[1].free_move_ap, p[2].free_move_ap], [1, 2], "Light Feet, on top of his bonus")
	p[2].nerve = 0
	check(not p[0].use_ability(p[2], "slip_away").is_empty() and p[2].free_move_ap == 4, "Ghost")
	p = _pair("nco_hesketh", "fire_team", [], ["traverse", "braced_gun"])
	check_eq(p[0].ability_ap(p[2], "suppress"), 2, "Traverse")
	check_eq(p[2].perks["recoil_mult"], 0.5, "Braced Gun")
	p = _pair("nco_bell", "spats_team", [], ["stand_fast"])
	var foe: BattleSim.Unit = p[0].units[p[0].bands[0].members[0]]
	var hurt: int = p[0].melee_damage(foe, p[2])
	p[2].perks = {}
	check(hurt < p[0].melee_damage(foe, p[2]) * 0.65, "Stand Fast")


func test_new_abilities_can_be_used() -> void:
	var p := _pair("nco_hesketh", "rifle_team", ["rallying_voice"])
	check(not p[0].use_ability(p[1], "rally").is_empty(), "Rally")
	check(not data.units["nco_hesketh"]["abilities"].has("rally"), "only for the one who learned it")
	p = _pair("nco_bell", "rifle_team", ["fire_control_nco"])
	check(not p[0].use_ability(p[1], "fire_control", p[2]).is_empty() and p[2].ap == 6, "Fire Control")


func test_standing_watch() -> void:
	var fired := []
	for skills in [[], ["standing_watch"]]:
		var p := _pair("nco_bell", "rifle_team", [], skills)
		var s: BattleSim = p[0]
		var foes := _foes(s, p[2], 10)
		p[1].cell = p[2].cell + Vector2i(0, 5)
		s.use_ability(p[2], "overwatch")
		var n := 0
		for f in foes:
			f.hp = 9999
			n += 1 if not s.react_to(f).is_empty() else 0
		fired.append(n)
	check_eq(fired, [2, 4], "volleys from 4 AP")


func test_birdshot() -> void:
	var p := _pair("nco_bell", "spats_team", [], ["birdshot"])
	var s: BattleSim = p[0]
	var gun: BattleSim.Unit = p[2]
	var foes := _foes(s, gun, 8)
	foes.sort_custom(func(a, b): return s.distance_m(gun, a) < s.distance_m(gun, b))
	gun.support_fire = false
	var touched := {}
	var on_target := {}
	for key in ["", "birdshot"]:
		touched[key] = 0
		on_target[key] = 0
		for i in 10:
			for f in foes:
				f.hp = 9999
			gun.ap = 4
			gun.weapon()["mag"] = gun.weapon()["mag_max"]
			var fired := s.shoot(gun, foes[0]) if key == "" else s.use_ability(gun, key, foes[0])
			check(not fired.is_empty(), "fires, as often as he likes")
			touched[key] += foes.filter(func(f): return f.hp < 9999).size()
			on_target[key] += 9999 - foes[0].hp
	check_eq(gun.weapon()["mag"], gun.weapon()["mag_max"] - 1, "one shell each time")
	check_eq(gun.weapon()["ammo"]["key"], "spats25_canister", "canister again after it")
	check(touched["birdshot"] > touched[""] * 3, "birdshot touches more men: %s" % [touched])
	check(on_target["birdshot"] < on_target[""] / 2, "and hurts each less: %s" % [on_target])


func test_pepper_makes_them_run() -> void:
	var p := _pair("nco_bell", "spats_team", [], ["pepper_balls"])
	var s: BattleSim = p[0]
	var foes := _foes(s, p[2], 10)
	var b: BattleSim.Band = s.bands[0]
	for f in foes.slice(1, 1 + foes.size() / 4):        # not the leader
		f.alive = false
		f.hp = 0
	s._check_morale()
	check(not b.broken, "a quarter down, still coming")
	var target: BattleSim.Unit = foes[-1]
	var hp := target.hp
	check(not s.use_ability(p[2], "pepper_balls", target).is_empty(), "fires")
	check_eq(target.hp, hp - 2, "hardly hurt")
	check(b.broken, "but they run")
	check(s.use_ability(p[2], "pepper_balls", target).is_empty(), "once a turn")

	p = _pair("nco_bell", "spats_team", [], ["pepper_balls"])
	s = p[0]
	foes = _foes(s, p[2], 10)
	s.use_ability(p[2], "pepper_balls", foes[0])
	check(s._choking(s.bands[0]) > 0 and s.suppression_level(foes[0]) != BattleSim.STEADY, "he will not charge")
	s.turn += 1
	check_eq(s._choking(s.bands[0]), 0, "it blows away")


func test_hard_to_kill() -> void:
	var p := _pair("nco_pike", "rifle_team", ["hard_to_kill"])
	p[1].alive = false
	p[0].outcome = BattleSim.LOST
	for i in 50:
		p[0].shot_counter = i
		check_eq(p[0].nco_fates()[p[1].id], "wounded")


# --- in camp --------------------------------------------------------------------------

func _campaign(save_path := "") -> Campaign:
	data = GameData.load_all()
	return Campaign.start(data, 5, save_path)


func _fight(c: Campaign) -> BattleSim:
	var o := c.options()
	var key := "tofrek" if o.is_empty() else Skirmish.KEY
	var grid: VoxelGrid = MapLibrary.for_battle(key, data) if o.is_empty() else Skirmish.make(data, o)["grid"]
	c.set_up(key)
	var s := BattleSim.create(data, key, grid)
	c.send(s)
	s.start_battle()
	s.outcome = BattleSim.WON
	c.finish(s)
	return s


func test_xp_is_earned_and_spent() -> void:
	var c := _campaign()
	var bell := c.trainee("nco_bell")
	var rifles := c.trainee("rifle_team")
	check(not c.raise_stat(bell, "fitness") and not c.learn(bell, "steady_shot"), "nothing to spend yet")
	var s := _fight(c)
	for t in c.trainees():
		var there := s.living(BattleSim.HOUSE).any(func(u): return u.key == t["unit"])
		check_eq(c.free_xp(t), 10 if there else 0, "%s: only those who fought" % t["name"])
	check(c.can_improve(bell) and c.can_improve(rifles), "Bell and the riflemen did")
	check_eq(c.skill_problem(bell, "standing_watch"), "needs one from the row above")
	check(c.learn(bell, "steady_shot") and not c.learn(bell, "steady_shot"), "once")
	check_eq([c.free_xp(bell), bell["xp"]], [0, 10], "spent, but he still has the experience")
	check(c.raise_stat(rifles, "toughness") and c.raise_stat(rifles, "toughness") and not c.raise_stat(rifles, "toughness"), "two points")
	check_eq(c.stat_problem(rifles, "leadership"), "not now", "a team leads nobody")
	bell["xp"] = 500
	check(c.learn(bell, "drill_sergeant"), "now he can")
	while c.raise_stat(bell, "fitness"):
		pass
	check_eq(bell["stats"]["fitness"], int(data.growth["max"]), "up to a point")
	s = _fight(c)
	for u in s.units:
		if u.key == "nco_bell":
			check(u.skills == ["steady_shot", "drill_sergeant"] and u.stats["fitness"] == 6, "he takes it into battle")
		if u.key == "rifle_team":
			check_eq(u.hp_per_man, 120, "so does every rifle team")
	bell["dead"] = true
	check(not c.can_improve(bell), "the dead learn nothing")


func test_saved_and_loaded() -> void:
	var c := _campaign(PATH)
	_fight(c)
	c.learn(c.trainee("nco_bell"), "steady_shot")
	c.raise_stat(c.trainee("rifle_team"), "fitness")
	var l := Campaign.load_saved(data, PATH)
	check_eq(JSON.stringify(l.s), JSON.stringify(c.s), "just as it was")
	var old: Dictionary = c.s.duplicate(true)
	old.erase("teams")
	for p in old["people"]:
		for key in ["spent", "stats", "skills"]:
			p.erase(key)
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(old))
	f.close()
	l = Campaign.load_saved(data, PATH)
	check_eq(l.free_xp(l.trainee("nco_bell")), 10, "an older save has its XP to spend")
	check_eq(l.trainee("rifle_team")["stats"]["fitness"], 3)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func test_the_raid() -> void:
	var c := _campaign()
	c.s["battle"] = int(c.def["raid"]["before"])
	var oz := c.trainee("nco_ozaawindib")
	oz["skills"] = ["light_feet", "fire_control_nco"]
	oz["stats"]["toughness"] = 5
	var o := c.raid_options(3)
	var made := StealthSim.prepare(data, o)
	var s := StealthSim.open(data, made["grid"], made["layout"])
	var u: BattleSim.Unit = s.units[s.roster[0]]
	check_eq([u.key, u.hp, u.free_move_ap], ["nco_ozaawindib", 120, 1], "he brings what he has learned")
	check(not u.abilities.has("fire_control"), "but the raid keeps its own abilities")
	s.outcome = BattleSim.WON
	c.finish_raid(s, o["party"])
	check_eq(c.trainee("fire_team")["xp"], c.s["raid"]["xp"], "the raid's XP is for the whole company")
