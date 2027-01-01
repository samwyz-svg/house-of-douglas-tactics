## One difficulty for the whole game (data/difficulty.json).
extends TestBase

const KEYS := ["easy", "normal", "hard", "brutal"]


func _at(key: String) -> GameData:
	var d := GameData.load_all()
	d.difficulty = key
	return d


func test_levels() -> void:
	var d := GameData.load_all()
	check_eq(d.level()["key"], "normal", "unless told otherwise")
	check_eq(d.difficulties["levels"].map(func(l): return l["key"]), KEYS)
	for l in d.difficulties["levels"]:
		check_eq(d.difficulties["levels"][0].keys().filter(func(k): return not l.has(k)), [], "%s says everything" % l["key"])
		check(SettingsMenu.changes(l).size() == 2, "and can be explained")
	d.difficulty = "no such thing"
	check_eq(d.level()["key"], "normal")
	GameData.chosen = "hard"
	check_eq(GameData.load_all().level()["key"], "hard", "what the player picks holds for all that is loaded later")
	GameData.chosen = ""


func test_every_kind_of_battle_follows_it() -> void:
	var points := {}
	for key in KEYS:
		var d := _at(key)
		var c := Campaign.start(d, 5, "")
		var out: Array = [Skirmish.make(d, {"seed": 4, "limit": 180})["battle"]["enemy_points"], Missions.points(d, {"limit": 180, "mission": "stronghold"}), c.enemy_points()]
		c.s["battle"] = 1                       # Tofrek, built by hand
		out.append(c.enemy_points())
		var k := Contracts.fresh(d, 5, "")
		out.append(k.enemy_for(k.s["offers"].filter(func(o): return o.get("mission", "") != MineSim.KEY)[0]))
		points[key] = out
	for i in points["easy"].size():
		check(points["easy"][i] < points["normal"][i] and points["normal"][i] < points["hard"][i] and points["hard"][i] < points["brutal"][i], "kind %d: %s" % [i, KEYS.map(func(k): return points[k][i])])


func test_their_health_and_aim() -> void:
	var hp := {}
	var wide := {}
	for key in KEYS:
		var d := _at(key)
		var s := BattleSim.create(d, Skirmish.KEY, Skirmish.make(d, {"seed": 4, "limit": 120})["grid"])
		var foe := s._make_enemy_unit(d.units["mahdist_rifle_mob"], s.bands[0], 0)
		hp[key] = foe.hp_max
		wide[key] = s.scatter(foe, Vector3.RIGHT, 0, SimRng.new(3)).angle_to(Vector3.RIGHT)
		var ours: BattleSim.Unit = s.living(BattleSim.HOUSE)[0]
		check_eq(ours.hp_per_man, 100, "ours are who they are")
		check_eq(s.real.is_empty(), key != "brutal", "real bullets on Brutal alone")
	check(hp["easy"] < hp["normal"] and hp["normal"] < hp["hard"] and hp["brutal"] <= 100, "health: %s" % hp)
	check(wide["easy"] > wide["normal"] and wide["normal"] > wide["hard"], "aim: %s" % wide)


func test_the_fallen() -> void:
	var dead := {}
	var hurt := {}
	var saved_dead := {}
	for key in KEYS:
		dead[key] = 0
		hurt[key] = 0
		saved_dead[key] = 0
		for sd in 12:
			var d := _at(key)
			var c := Campaign.start(d, sd + 1, "")
			var grid: VoxelGrid = Skirmish.make(d, c.options())["grid"]
			c.set_up(Skirmish.KEY)
			var s := BattleSim.create(d, Skirmish.KEY, grid)
			c.send(s)
			var teams := s.living(BattleSim.HOUSE).filter(func(u): return u.kind == "team")
			for i in teams.size():
				for n in 9:
					s._wound(teams[i], 999 if n == 8 else 100, s.units.filter(func(x): return x.side == BattleSim.ENEMY)[0], "body")
			teams[0].saved = teams[0].members
			var first: Array = c._sent[teams[0].id].duplicate()
			s.outcome = BattleSim.WON
			var r := c.finish(s)
			dead[key] += r["dead"].size()
			hurt[key] += c.s["people"].filter(func(p): return p.has("injuries")).size()
			saved_dead[key] += first.filter(func(p): return p["dead"]).size()
			if sd > 5 and key != "normal":
				break
	check(dead["easy"] == 0 and dead["normal"] > 0 and dead["hard"] > 0 and dead["brutal"] > dead["hard"], "dead: %s" % dead)
	check(hurt["easy"] == 0 and hurt["normal"] == 0 and hurt["hard"] > 0 and hurt["brutal"] > 0, "injured for good: %s" % hurt)
	check(saved_dead["normal"] == 0 and saved_dead["hard"] == 0 and saved_dead["brutal"] > 0, "the medic's word holds, but for Brutal: %s" % saved_dead)


func test_nobody_walks_off_a_bullet() -> void:
	for key in ["hard", "brutal"]:
		var d := _at(key)
		var c := Campaign.start(d, 3, "")
		var grid: VoxelGrid = Skirmish.make(d, c.options())["grid"]
		c.set_up(Skirmish.KEY)
		var s := BattleSim.create(d, Skirmish.KEY, grid)
		c.send(s)
		var u: BattleSim.Unit = s.living(BattleSim.HOUSE).filter(func(x): return x.kind == "team")[0]
		s._wound(u, 30, s.units.filter(func(x): return x.side == BattleSim.ENEMY)[0], "leg")
		s.outcome = BattleSim.WON
		check_eq(c.finish(s)["wounded"].size(), 1 if key == "brutal" else 0, key)
