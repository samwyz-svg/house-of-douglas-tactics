## Generated maps, the enemy's points list, and points battles.
extends TestBase

const SEEDS := 24

var data: GameData


func _data() -> GameData:
	if data == null:
		data = GameData.load_all()
	return data


func _make(seed_value: int, limit := 240, pct := 100) -> Dictionary:
	return Skirmish.make(_data(), {"seed": seed_value, "limit": limit, "enemy_pct": pct})


func test_same_number_same_battle() -> void:
	var a := _make(7)
	var b := _make(7)
	check_eq(a["grid"].checksum(), b["grid"].checksum(), "same map")
	check_eq(str(a["battle"]), str(b["battle"]), "same forces")
	check(a["grid"].checksum() != _make(8)["grid"].checksum(), "another number is another map")


## Nothing about a map may leave a battle unplayable.
func test_maps_are_playable_first_half() -> void:
	_check_maps(range(1, SEEDS / 2 + 1))


func test_maps_are_playable_second_half() -> void:
	_check_maps(range(SEEDS / 2 + 1, SEEDS + 1))


## Map numbers chosen so that each of the region's places comes up.
func test_every_kind_of_place_is_playable() -> void:
	var found := _check_maps([1, 2, 3, 6, 7, 8, 9, 10, 13, 21, 26, 30, 34, 56])
	for s in _data().skirmish["regions"]["sudan"]["sites"]:
		check(found.has(s["key"]), "%s turns up" % s["key"])


func _check_maps(seeds: Array) -> Dictionary:
	var sites := {}
	for sd in seeds:
		var made := _make(sd)
		if not check(not made.is_empty(), "map %d could be made" % sd):
			continue
		var layout: Dictionary = made["layout"]
		sites[layout["site"]] = true
		check(layout["edges"].size() >= 2, "map %d: attacked from two sides or more" % sd)
		var g: VoxelGrid = made["grid"]
		for i in g.sx:
			for p in [Vector2i(i, 0), Vector2i(i, g.sz - 1), Vector2i(0, i), Vector2i(g.sx - 1, i)]:
				var y := g.column_top(p.x, p.y)
				while y >= 0 and g.get_mat(p.x, y, p.y) == int(_data().material_by_key["scrub"]["id"]):
					y -= 1
				if y != RegionMap.GROUND - 1:
					check(false, "map %d: the edge is not level at %s" % [sd, p])
		var s := BattleSim.create(_data(), Skirmish.KEY, g)
		var dist: PackedInt32Array = s.walk.search([s.units[0].cell], WalkGrid.INF - 1, {})["dist"]
		var cells := {}
		for u in s.units:
			if u.side == BattleSim.HOUSE:
				check(s.deploy_camp.has_point(u.cell), "map %d: %s starts in the camp" % [sd, u.name])
				check(u.waiting or not cells.has(u.cell), "map %d: %s has a cell of its own" % [sd, u.name])
				if not u.waiting:
					cells[u.cell] = true
				check(dist[s.walk.idx(u.cell)] < WalkGrid.INF, "map %d: %s can be reached" % [sd, u.name])
		for b in s.bands:
			check(b.enter_turn >= 1, "map %d: %s waits in the scrub" % [sd, b.name])
			check(dist[s.walk.idx(b.spawn)] < WalkGrid.INF, "map %d: %s can reach the camp" % [sd, b.name])
			check(layout["edges"].has(b.exit), "map %d: %s runs back the way it came" % [sd, b.name])
		var names := s.bands.map(func(b): return b.name)
		for n in names:
			check_eq(names.count(n), 1, "map %d: one band called %s;" % [sd, n])
	return sites


func test_all_bands_step_onto_the_map() -> void:
	for sd in [3, 11, 21]:
		var made := _make(sd, 240, 150)
		var s := BattleSim.create(_data(), Skirmish.KEY, made["grid"])
		s.start_battle()
		for t in range(1, 6):
			s.turn = t
			s._bring_in_waves()
		var cells := {}
		for u in s.living(BattleSim.ENEMY):
			check(s.walk.walkable(u.cell), "map %d: %s stands on the ground" % [sd, u.name])
			check(not cells.has(u.cell), "map %d: %s has a cell of its own" % [sd, u.name])
			cells[u.cell] = true
		check(not s.units.any(func(u): return u.side == BattleSim.ENEMY and u.waiting), "map %d: nobody left behind" % sd)


func test_enemy_points_are_spent_and_never_overspent() -> void:
	for limit in _data().skirmish["limits"]:
		for level in _data().difficulties["levels"]:
			var allowed := roundi(int(limit) * int(level["enemy_pct"]) / 100.0)
			for sd in range(1, SEEDS + 1):
				var f := Skirmish.buy_force(_data(), "sudan", allowed, SimRng.new(sd))
				var men := 0
				var cost := 0
				for b in f["bands"]:
					men += b["count"]
					cost += Skirmish.band_cost(_data(), b["unit"], b["count"], b["leader"])
				check_eq(cost, f["points"], "the bands add up")
				check(cost <= allowed and cost >= allowed * 0.94, "%d of %d points spent (dice %d)" % [cost, allowed, sd])
				check(men <= int(_data().skirmish["max_enemy_bodies"]), "%d men is too many" % men)


func test_every_enemy_unit_has_points() -> void:
	for u in _data().units.values():
		if String(u["key"]).begins_with("mahdist_"):
			check(int(u.get("points", {}).get("cost", 0)) > 0, "%s has a price" % u["key"])
	check_eq(Skirmish.band_cost(_data(), "mahdist_spear_mob", 12), 30, "12 spearmen")
	check_eq(Skirmish.battle_cost(_data(), _data().battles["tofrek"]), 178, "Tofrek's enemy")


func test_default_lineups_fit_their_limit() -> void:
	for limit in _data().skirmish["limits"]:
		var s := BattleSim.create(_data(), Skirmish.KEY, _make(4, int(limit))["grid"])
		var picks := {}
		for u in s.living(BattleSim.HOUSE):
			picks[u.id] = u.members
		check_eq(s.lineup_problem(picks), "", "%d points: the default line-up" % limit)
		check_eq(s.lineup_cost(picks), int(limit), "%d points: all of them spent" % limit)


func test_nobody_deploys_on_a_roof() -> void:
	for sd in range(1, SEEDS + 1):
		var made := _make(sd)
		if made["layout"]["site"] != "farm":
			continue
		var s := BattleSim.create(_data(), Skirmish.KEY, made["grid"])
		for c in s.deploy_cells(s.units[0]):
			check(s.walk.floor_y[s.walk.idx(c)] <= RegionMap.GROUND + 4, "map %d: %s is up on something" % [sd, c])
		return
	check(false, "no farm among the test maps")


func test_broken_band_runs_to_its_own_edge() -> void:
	var s := BattleSim.create(_data(), Skirmish.KEY, _make(5)["grid"])
	s.start_battle()
	s._bring_in_waves()
	var b: BattleSim.Band = s.bands[0]
	b.broken = true
	b.broke_turn = s.turn         # too soon for the commander to call them back
	for t in 3:
		s._start_turn(BattleSim.ENEMY)
		EnemyAI.new(s).run()
	check(b.members.all(func(id): return s.units[id].fled or id == s.commander), "%s has left by the %s edge" % [b.name, b.exit])


## Two running men and a band charging in once held each other up for good in a
## gap between wagons.
func test_running_men_push_past_a_charge() -> void:
	var s := BattleSim.create(_data(), Skirmish.KEY, _make(9, 120)["grid"])
	var a: BattleSim.Unit = s.units.filter(func(u): return u.side == BattleSim.ENEMY)[0]
	var row: Array = s.units.filter(func(u): return u.side == BattleSim.ENEMY).slice(1, 4)
	var ai := EnemyAI.new(s)
	var dist: PackedInt32Array = ai._field_to_edge("n")["dist"]
	var start := Vector2i(48, 48)
	a.cell = start
	var free: Array = ai._step_down(a, dist, 60)
	check(free.size() > 4, "a clear run")
	for i in 3:
		ai._occupied[s.walk.idx(free[i + 1])] = row[i].id
	var path: Array = ai._step_down(a, dist, 60, true)
	check_eq(path, free, "straight through his own side")
	ai._occupied[s.walk.idx(free[-1])] = row[0].id
	check(not ai._occupied.has(s.walk.idx(ai._step_down(a, dist, 60, true)[-1])), "he stops on a free cell")


## They once stood where they were for good, planning a shot that never came.
func test_old_guns_do_not_wait_on_an_empty_gun() -> void:
	var s := BattleSim.create(_data(), Skirmish.KEY, _make(9, 120)["grid"])
	var u: BattleSim.Unit = s.units.filter(func(e): return e.side == BattleSim.ENEMY)[0]
	var ai := EnemyAI.new(s)
	for kind in [["muzzle_loader", false], ["remington_rolling_block", true]]:
		u.weapons = [{"w": _data().weapons[kind[0]], "mag": 1, "mag_max": 1, "men": 1}]
		check(ai._can_fire(u), "%s, loaded" % kind[0])
		u.weapons[0]["mag"] = 0
		check_eq(ai._can_fire(u), kind[1], "%s, empty" % kind[0])


func test_points_battle_plays_to_an_end() -> void:
	var player := preload("res://sim/auto_player.gd")
	var s := BattleSim.create(_data(), Skirmish.KEY, _make(9, 120)["grid"])
	s.start_battle()
	while s.outcome == BattleSim.ONGOING and s.turn < 25:
		for u in s.living(BattleSim.HOUSE):
			player.play(s, u, true)
		s.end_turn()
	check(s.outcome != BattleSim.ONGOING, "someone wins")


func test_a_big_force_has_a_commander() -> void:
	for sd in range(1, SEEDS + 1):
		var f := Skirmish.buy_force(_data(), "sudan", 360, SimRng.new(sd))
		if f["bands"].any(func(b): return _data().units[b["unit"]]["kind"] == "mob"):
			check(f["bands"].any(func(b): return b["leader"]), "dice %d: somebody leads" % sd)


func test_looms_and_stalls_stand_by_the_houses() -> void:
	var seen := {}
	for sd in range(1, 21):
		var made := RegionMap.build(_data(), sd, "sudan", ["zariba", "farm", "wells", "rise", "convoy"][sd % 5])     # the kit places have none
		var g: VoxelGrid = made["grid"]
		var walk := WalkGrid.build(g, _data())
		for h in made["layout"]["household"]:
			seen[h["kind"]] = true
			var r: Rect2i = h["at"]
			check_eq(g.get_mat(r.position.x, h["floor"] + 1, r.position.y), int(_data().material_by_key["household"]["id"]), "map %d: %s is there" % [sd, h["kind"]])
			check(not walk.walkable(r.position / 2), "map %d: nobody walks through the %s" % [sd, h["kind"]])
	check(seen.has("loom") and seen.has("market_stall"), "both turn up")


func test_the_bunkhouse_stands_in_the_house_camp() -> void:
	for sd in range(1, 4):
		var made := RegionMap.build(_data(), sd, "sudan", "depot")
		var layout: Dictionary = made["layout"]
		check(layout.has("bunkhouse"), "map %d: there is a bunkhouse" % sd)
		var r: Rect2i = layout["bunkhouse"]["at"]
		var walk := WalkGrid.build(made["grid"], _data())
		check(not walk.walkable((r.position + r.size / 2) / 2), "map %d: nobody walks through it" % sd)


func test_dogs_keep_off_the_mens_posts() -> void:
	var kinds := {}
	for site in ["", "depot", "farm"]:
		for sd in range(1, 4):
			var made := RegionMap.build(_data(), sd, "sudan", site)
			var layout: Dictionary = made["layout"]
			var walk := WalkGrid.build(made["grid"], _data())
			for d in layout["dogs"]:
				kinds[d["kind"]] = true
				check(Dogs.KINDS.has(d["kind"]), "%s is a dog we have" % d["kind"])
				check(walk.walkable(d["at"]), "%s %d: the %s is on open ground" % [site, sd, d["kind"]])
				check(not layout["homes"].has(d["at"]), "%s %d: the %s is on nobody's post" % [site, sd, d["kind"]])
	check(kinds.has("village_dog") and kinds.has("labrador") and kinds.has("collie"), "several kinds turn up")


func test_the_adobe_homestead_is_solid_and_open_where_it_should_be() -> void:
	var seen := {}
	for site in ["farm", "depot", "wells"]:
		for sd in range(1, 9):
			var made := RegionMap.build(_data(), sd, "sudan", site)
			var g: VoxelGrid = made["grid"]
			var walk := WalkGrid.build(g, _data())
			var layout: Dictionary = made["layout"]
			check(site != "wells" or layout["homestead"].is_empty(), "no homestead by the wells")
			for h in layout["homestead"]:
				seen[h["kind"]] = true
				var r: Rect2i = h["at"]
				var solid := 0
				for z in range(r.position.y, r.end.y):
					for x in range(r.position.x, r.end.x):
						if g.get_mat(x, h["floor"] + 3, z) == int(_data().material_by_key["adobe_house"]["id"]):
							solid += 1
							check(not walk.walkable(Vector2i(x, z) / 2), "%s %d: nobody walks through the %s" % [site, sd, h["kind"]])
				var want := 0
				for row: String in RegionMap.HOMESTEAD[h["kind"]]:
					for c in row:
						want += 1 if c != "." and c.hex_to_int() >= 3 else 0
				check_eq(solid, want, "%s %d: all the walls of the %s stand" % [site, sd, h["kind"]])
				for c in layout["homes"]:
					check(not Rect2i(r.position / 2, r.size / 2).has_point(c), "%s %d: nobody starts in the %s" % [site, sd, h["kind"]])
	check(seen.has("hacienda") and seen.has("adobe_stable"), "both turn up")
