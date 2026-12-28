## Stats and skills: what they do in a battle, rolling them, and training each man in camp.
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
		if u.get("cost", 0) > 0 and u["kind"] in ["team", "hero"]:
			check(data.growth["trees"].has(u["key"]), "%s has a tree" % u["key"])
		if u.get("nco", false):
			check_eq(data.base_stats(u["key"]).values().reduce(func(a, b): return a + b), 130, "%s starts level with the others" % u["name"])
	for key in data.growth["paths"]:
		for k in data.growth["paths"][key]:
			check(data.stats.has(k) or data.growth["trees"][key].any(func(row): return row.has(k)), "%s can take the step %s" % [key, k])


func test_average_men_are_as_they_were() -> void:
	var p := _pair("nco_bell", "rifle_team")
	check_eq([p[2].hp_max, p[2].nerve_max], [200, 14])
	check(not p[2].stats.has("leadership") and p[1].stats["leadership"] == 15, "a team leads nobody")


func test_stats() -> void:
	var p := _pair("nco_bell", "rifle_team")
	var move: float = p[2].move_m
	var miss := func(q: Array) -> float:
		return q[0].scatter(q[2], Vector3.RIGHT, 0, SimRng.new(3)).angle_to(Vector3.RIGHT)
	var wide: float = miss.call(p)
	p[0].side_to_move = BattleSim.ENEMY
	var watch: float = miss.call(p)
	p = _pair("nco_bell", "rifle_team", [], [], {"ranged_accuracy": 18, "toughness": 17, "stamina": 16, "grit": 18, "leadership": 18, "awareness": 17})
	check_eq([p[2].hp_max, p[2].hp, p[2].move_m, p[2].nerve_max], [240, 240, move + 2, 17], "tougher, faster and steadier")
	check(absf(miss.call(p) / wide - 0.76) < 0.02, "24% tighter")
	p[0].side_to_move = BattleSim.ENEMY
	check(absf(miss.call(p) / watch - 0.76 * 0.8) < 0.02, "and another fifth on overwatch")
	check_eq(p[0].squad_range(p[1]), 15.0, "Bell is heard further off")
	p[2].cell = p[1].cell + Vector2i(0, 14)
	check(p[0].led_by(p[2]) == p[1], "14 m away")
	check_eq(p[0].ability_range(p[1], "hold_line"), 11.0, "so are his orders")


func test_ranged_defense() -> void:
	var p := _pair("nco_bell", "rifle_team", [], [], {"ranged_defense": 20})
	var foe: BattleSim.Unit = p[0].units.filter(func(x): return x.side == BattleSim.ENEMY and not x.weapons.is_empty())[0]
	var wide := func() -> float:
		return p[0]._bodies(foe, {}, SimRng.new(1)).filter(func(b): return b[0] == p[2].id)[0][2]
	check(absf(wide.call() - p[2].radius * 0.76) < 0.001, "less of him to hit")
	foe.weapon()["ammo"] = data.ammo["spats25_canister"]
	check_eq(wide.call(), p[2].radius, "but no help against canister")


func test_blows_can_miss_and_be_answered() -> void:
	var landed := {}
	for stat in [3, 12, 20]:
		var p := _pair("nco_bell", "rifle_team", [], [], {"melee_defense": stat})
		var s: BattleSim = p[0]
		var foe: BattleSim.Unit = s.units[s.bands[0].members[0]]
		foe.cell = s._free_cell_near(p[2].cell)
		var hits := 0
		var answers := 0
		for i in 200:
			p[2].hp = p[2].hp_max
			foe.hp = 9999
			var ev := s.melee_attack(foe, p[2])
			hits += 0 if ev[0]["miss"] else 1
			answers += ev.filter(func(e): return e["t"] == "melee" and e["back"]).size()
		check_eq(answers, 200 - hits, "every miss is answered")
		check(absi(hits - 2 * s.melee_chance(foe, p[2])) < 20, "%d of 200 at %d%%" % [hits, s.melee_chance(foe, p[2])])
		landed[stat] = hits
	check(landed[3] > landed[12] and landed[12] > landed[20], "%s" % landed)


func test_each_man_shoots_for_himself() -> void:
	var p := _pair("nco_bell", "rifle_team")
	var s: BattleSim = p[0]
	var good := data.base_stats("rifle_team").merged({"ranged_accuracy": 20, "toughness": 18}, true)
	var poor := data.base_stats("rifle_team").merged({"ranged_accuracy": 4, "toughness": 8}, true)
	s.set_crew(p[2], [{"name": "A", "stats": good}, {"name": "B", "stats": poor}], ["steady_shot"], 2)
	check_eq([p[2].stats["ranged_accuracy"], p[2].hp_per_man, p[2].nerve_max], [12.0, 104, 16], "the rest is the team's average")
	check(p[2].skills == ["steady_shot"] and p[2].perks.has("aim_spread_pct"), "the lead man's skills")
	var miss := func(man: int) -> float: return s.scatter(p[2], Vector3.RIGHT, 0, SimRng.new(3), man).angle_to(Vector3.RIGHT)
	check(absf(miss.call(1) / miss.call(0) - 1.32 / 0.68) < 0.03, "B shoots worse than A")
	s.set_crew(p[2], [{"name": "A", "stats": good}, {"name": "B", "stats": poor}], [], 2)
	check(p[2].nerve_max == 16 and p[2].hp_per_man == 104 and p[2].perks.is_empty(), "no harm in doing it twice")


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
	b.key = "mahdist_spear_mob"                        # veterans would stand it
	for f in foes.slice(1, 1 + foes.size() / 2):        # not the leader
		f.alive = false
		f.hp = 0
	s._check_morale()
	check(not b.broken, "half down, still coming")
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


func test_everyone_rolls() -> void:
	var c := _campaign()
	c.s["money"] = 100000
	for i in 300:
		c.buy("man")
	var sum := 0
	var n := 0
	for p in c.people("man"):
		check_eq(p["stats"].size(), 9, "all but leadership")
		for v in p["stats"].values():
			check(v >= 3 and v <= 18, "3d6")
			sum += v
			n += 1
	check(absf(float(sum) / n - 12.2) < 0.15, "the best of two: %.2f" % (float(sum) / n))
	check(c.people("man")[0]["stats"] != c.people("man")[1]["stats"], "no two alike")
	check_eq(c.holder("nco_bell")["stats"], data.base_stats("nco_bell"), "a named man is who he is")
	check_eq(JSON.stringify(_campaign().s), JSON.stringify(_campaign().s), "the same campaign rolls the same men")
	data.growth["named_roll"] = true
	check(Campaign.start(data, 5, "").holder("nco_bell")["stats"] != data.base_stats("nco_bell"), "unless told to roll")


func test_xp_is_earned_and_spent() -> void:
	var c := _campaign()
	var bell := c.holder("nco_bell")
	for p in c.s["people"]:
		check_eq(c.free_xp(p), 0 if p["trade"] in ["man", "scout"] else 20, "%s: leaders can be shaped from the first day" % p["name"])
		if c.free_xp(p) > 0:
			check(c.needs_orders(p) and c.raise_stat(p, "grit"), "%s's stats can be raised" % p["name"])
		p["start"] = 0
		p["spent"] = 0
	check(not c.raise_stat(bell, "stamina") and not c.learn(bell, "steady_shot"), "nothing to spend")
	var s := _fight(c)
	var earned: int = 10 + c.s["last"]["bonus"]["xp"]
	var out: Array = s.living(BattleSim.HOUSE).map(func(u): return u.men.map(func(m): return m["name"])).reduce(func(a, b): return a + b)
	for p in c.s["people"]:
		check_eq(c.free_xp(p), earned if out.has(p["name"]) else 0, "%s: only those who fought" % p["name"])
	check(c.needs_orders(bell), "Bell waits to be told")
	check_eq(c.skill_problem(bell, "standing_watch"), "needs one from the row above")
	check(c.learn(bell, "steady_shot") and not c.learn(bell, "steady_shot"), "once")
	check_eq([c.free_xp(bell), bell["xp"]], [earned - 10, earned], "spent, but he still has the experience")
	bell["xp"] = 500
	check(c.learn(bell, "drill_sergeant"), "now he can")
	while c.raise_stat(bell, "stamina"):
		pass
	check_eq(bell["stats"]["stamina"], 20, "up to a point")
	s = _fight(c)
	for u in s.units:
		if u.key == "nco_bell":
			check(u.skills == ["steady_shot", "drill_sergeant"] and u.stats["stamina"] == 20, "he takes it into battle")
	bell["dead"] = true
	check(not c.can_improve(bell), "the dead learn nothing")


func test_men_train_themselves_unless_told_otherwise() -> void:
	var c := _campaign()
	var gunner: Dictionary = c.people("man").filter(func(p): return p["job"] == "fire_team")[0]
	var rifle: Dictionary = c.people("man").filter(func(p): return p["job"] == "rifle_team")[0]
	for p in [gunner, rifle]:
		p["xp"] = 24
	var aim: int = gunner["stats"]["ranged_accuracy"]
	check_eq(c.plan(gunner).slice(0, 3), ["quick_hands", "ranged_accuracy", "grit"], "what he has in mind")
	check(gunner["skills"].is_empty() and gunner["spent"] == 0, "nothing done yet")
	c.learn(rifle, "quick_hands")
	c.set_alone(rifle, false)
	c.train_the_rest()
	check(gunner["skills"] == ["quick_hands"] and gunner["stats"]["ranged_accuracy"] > aim and c.free_xp(gunner) == 4, "his own path, saving up for the next skill")
	check(rifle["skills"] == ["quick_hands"] and c.free_xp(rifle) == 14, "told to wait")
	check(not c.needs_orders(gunner) and c.needs_orders(rifle), "only he is on your list")
	check(c.set_job(gunner, "spats_team") and not c.set_job(gunner, "scout_pair"), "a man is no scout")
	check(c.skills_of(gunner) == ["quick_hands"], "both can use that")
	gunner["skills"].append("traverse")
	check(not c.skills_of(gunner).has("traverse"), "a gunner's skill waits until he is one again")


func test_who_goes_where() -> void:
	var c := _campaign()
	var gunners := c.people("man").filter(func(p): return p["job"] == "fire_team")
	gunners[1]["xp"] = 30
	var o := c.options()
	var grid: VoxelGrid = Skirmish.make(data, o)["grid"]
	c.set_up(Skirmish.KEY)
	var s := BattleSim.create(data, Skirmish.KEY, grid)
	c.send(s)
	var names := c.send(s)
	for u in s.living(BattleSim.HOUSE):
		check_eq(u.men.size(), u.members)
		if u.key == "fire_team":
			check_eq(names[u.id][0], gunners[1]["name"], "the old hand has the gun")
			check_eq(u.skills, ["quick_hands", "traverse"], "and brings what he knows")
			break


func test_saved_and_loaded() -> void:
	var c := _campaign(PATH)
	_fight(c)
	c.learn(c.holder("nco_bell"), "steady_shot")
	c.train_the_rest()
	var l := Campaign.load_saved(data, PATH)
	check_eq(JSON.stringify(l.s), JSON.stringify(c.s), "just as it was")
	var old: Dictionary = c.s.duplicate(true)
	old["teams"] = [{"unit": "rifle_team", "xp": 10}]
	for p in old["people"]:
		for key in ["job", "alone", "step", "stats", "skills", "spent", "start"]:
			p.erase(key)
		if p["trade"] == "nco":
			p.merge({"stats": {"marksmanship": 4}, "skills": ["steady_shot"], "spent": 10})
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(old))
	f.close()
	l = Campaign.load_saved(data, PATH)
	check_eq(l.free_xp(l.holder("nco_bell")), 30 + c.s["last"]["bonus"]["xp"], "an older save has its XP to spend")
	check(l.holder("nco_bell")["stats"]["awareness"] == 17 and l.people("man").all(func(p): return p["stats"].size() == 9), "and everyone his stats")
	check(not l.s.has("teams"), "teams no longer learn")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func test_the_raid() -> void:
	var c := _campaign()
	c.s["battle"] = int(c.def["raid"]["before"])
	var oz := c.holder("nco_ozaawindib")
	oz["skills"] = ["light_feet", "fire_control_nco"]
	oz["stats"]["toughness"] = 17
	var o := c.raid_options(3)
	var made := StealthSim.prepare(data, o)
	var s := StealthSim.open(data, made["grid"], made["layout"])
	var u: BattleSim.Unit = s.units[s.roster[0]]
	check_eq([u.key, u.hp, u.free_move_ap], ["nco_ozaawindib", 120, 1], "he brings what he has learned")
	check(not u.abilities.has("fire_control"), "but the raid keeps its own abilities")
	var seen := func(stealth: int) -> int:
		u.stats["stealth"] = stealth
		return s.watched(u).size()
	check(seen.call(20) < seen.call(12) and seen.call(12) < seen.call(3) + 1, "a stealthy man has more room")
	check_eq(seen.call(12), s.watched().size())
	s.outcome = BattleSim.WON
	c.finish_raid(s, o["party"])
	check(c.people("man").all(func(p): return p["xp"] == c.s["raid"]["xp"]), "the raid's XP is for the whole company")
