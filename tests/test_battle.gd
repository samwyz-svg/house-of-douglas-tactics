## Walk grid, ballistics and the battle rules, run headless.
extends TestBase

var data: GameData
var _grid: VoxelGrid


func _data() -> GameData:
	if data == null:
		data = GameData.load_all()
	return data


func _sim() -> BattleSim:
	return BattleSim.create(_data(), "village_edge", VillageEdgeMap.build(_data()))


func _mat(key: String) -> int:
	return int(_data().material_by_key[key]["id"])


func test_walk_grid_open_ground_and_walls() -> void:
	var g := VillageEdgeMap.build(_data())
	var w := WalkGrid.build(g, _data())
	check_eq([w.w, w.h], [96, 96], "1 m cells")
	check(w.walkable(Vector2i(10, 45)), "open ground is walkable")
	check_eq(w.floor_y[w.idx(Vector2i(10, 45))], VillageEdgeMap.GROUND, "floor at ground level")
	# Inside house wall at voxel (56..57, 96..107) -> cell (28, 50) is wall.
	check(not w.walkable(Vector2i(28, 50)) or w.floor_y[w.idx(Vector2i(28, 50))] > VillageEdgeMap.GROUND + 2, "a 3 m wall is not ground")
	check(w.walkable(Vector2i(31, 52)), "inside a house is walkable")


func test_path_goes_round_a_wall() -> void:
	var g := VoxelGrid.new(40, 12, 40, 8, _data().materials)
	g.fill_box(0, 0, 0, 39, 1, 39, _mat("earth"))
	g.fill_box(10, 2, 0, 11, 6, 31, _mat("mud_brick"))   # wall along z, gap at the far end
	var w := WalkGrid.build(g, _data())
	var r := w.search([Vector2i(2, 2)], WalkGrid.INF - 1, {})
	var p := w.path_to(r, Vector2i(10, 2))
	check(p.size() > 0, "far side reachable")
	var went_round := false
	for c in p:
		if c.y >= 16:
			went_round = true
	check(went_round, "path goes round the end of the wall")
	check(r["dist"][w.idx(Vector2i(10, 2))] > 280, "longer than the straight line")


func test_bullet_loses_energy_in_mud_brick() -> void:
	var g := VoxelGrid.new(40, 8, 8, 8, _data().materials)
	g.fill_box(10, 0, 0, 11, 7, 7, _mat("mud_brick"))   # 1 m wall
	var b := Ballistics.new(g, _data())
	var lee := b.trace(Vector3(1, 2, 2), Vector3.RIGHT, 100, 30.0, [], false)
	check_eq(lee["energy_left"], 10, "Lee-Enfield: 100 - 2 x 45")
	var weak := b.trace(Vector3(1, 2, 2), Vector3.RIGHT, 80, 30.0, [], false)
	check_eq(weak["energy_left"], 0, "80 energy is stopped by 1 m of mud brick")
	var body := b.trace(Vector3(1, 2, 2), Vector3.RIGHT, 209, 30.0, [[7, Vector3(3, 1.0, 2), 0.3, 1.8]], true)
	check_eq(body["hits"].size(), 1, "the figure in front is hit")
	check_eq(body["energy_left"], 209 - 60 - 90, "through a man and the wall")
	check(g.hp[g.idx(10, 4, 4)] < 60, "the wall took damage")


func test_battle_setup() -> void:
	var s := _sim()
	check_eq(s.living(BattleSim.HOUSE).size(), 5, "5 House units")
	check_eq(s.living(BattleSim.ENEMY).size(), 49, "49 enemies in 6 bands")
	for u in s.units:
		check(s.walk.walkable(u.cell), "%s stands on walkable ground" % u.name)
	var ft: BattleSim.Unit = s.units[2]
	check_eq(ft.key, "fire_team", "fire team")
	check_eq(ft.move_m, 12.0, "the LMG load slows the fire team to 12 m")


func test_move_costs_ap() -> void:
	var s := _sim()
	var u: BattleSim.Unit = s.units[0]
	var dest := u.cell + Vector2i(0, 3)
	var r := s.reachable(u)
	var cost := s.move_ap(u, r, dest)
	check(cost >= 1, "a 3 m move costs AP")
	var ev := s.move_to(u, dest)
	check_eq(ev.size(), 1, "move event")
	check_eq(u.cell, dest, "moved")
	check_eq(u.ap, 4 - cost, "AP spent")


func test_shoot_is_deterministic() -> void:
	var a := _sim()
	var b := _sim()
	var target_a: BattleSim.Unit = a.units[20]
	var target_b: BattleSim.Unit = b.units[20]
	var ea := a.shoot(a.units[0], target_a)
	var eb := b.shoot(b.units[0], target_b)
	check_eq(str(ea), str(eb), "same events from the same state")
	check_eq(a.units[0].ap, 3, "a Mk3 shot costs 1 AP")


func test_a_shaky_band_breaks_early() -> void:
	var s := _sim()
	var band: BattleSim.Band = s.bands[3]   # rifle mob of 10
	for i in 4:
		s.units[band.members[i]].alive = false
	s._check_morale()
	check(not band.broken, "four of ten lost: still coming")
	s.units[band.members[4]].alive = false
	s._check_morale()
	check(band.broken, "five lost: the riflemen break")


func test_each_kind_of_band_holds_in_its_own_way() -> void:
	var s := _sim()
	var band: BattleSim.Band = s.bands[0]
	var stands := {}
	for key in ["mahdist_old_gun_mob", "mahdist_spear_mob", "mahdist_veteran_mob"]:
		band.key = key
		stands[key] = [s.breaks_at(band), s.regroup_pct(band)]
	check_eq(band.start_count, 12, "twelve men")
	check_eq(stands["mahdist_old_gun_mob"], [6, 40], "old guns run first")
	check_eq(stands["mahdist_spear_mob"], [4, 60], "spearmen later")
	check_eq(stands["mahdist_veteran_mob"], [1, 90], "veterans hardly ever")
	band.regrouped = true
	check_eq(s.breaks_at(band), 6, "all alike once they have come back")
	for u in s.data.units.values():
		if u.has("points") and u["kind"] != "leader":
			check(u.has("resolve"), "%s has its resolve" % u["key"])
	var price := func(key): return Skirmish.band_cost(s.data, key, 8)
	check(price.call("mahdist_veteran_mob") > price.call("mahdist_spear_mob") and price.call("mahdist_spear_mob") > price.call("mahdist_old_gun_mob"), "and the steadier cost more")


func test_the_last_man_of_a_pair_runs() -> void:
	var s := _sim()
	var band: BattleSim.Band = s.bands[3]
	band.members = band.members.slice(0, 2)
	band.start_count = 2
	s._check_morale()
	check(not band.broken, "both alive")
	s.units[band.members[0]].alive = false
	s._check_morale()
	check(band.broken, "one left")


## Tofrek with band 1 broken a turn ago, n men left, and the seed set so that it does or doesn't regroup.
func _runners(n: int, regroups: bool) -> BattleSim:
	var s := _rout(n)
	s.commander = -1
	while s.will_regroup(s.bands[1]) != regroups and s.seed_value < 2100:
		s.seed_value += 1
	return s


func test_a_broken_band_turns_round_once() -> void:
	var s := _runners(4, true)
	var b: BattleSim.Band = s.bands[1]
	check_eq(s.intent(b)["kind"], "regroup", "the player is told a turn ahead")
	b.broke_turn = s.turn
	check(not s.will_regroup(b), "it runs for a turn first")
	b.broke_turn = s.turn - 1
	var back := s.end_turn().filter(func(e): return e["t"] == "regroup")
	check_eq(back.size(), 1, "it turns round")
	check(not b.broken and s.band_alive(b) == 4, "with the men it had left")
	for i in 2:
		s.units[b.members[i]].alive = false
	s._check_morale()
	check(b.broken, "half of those lost: it breaks again")
	s.turn += 1
	check(not s.will_regroup(b), "and this time for good")
	check(not _runners(1, true).will_regroup(_runners(1, true).bands[1]), "one man alone keeps running")
	s = _runners(4, false)
	s.end_turn()
	check(s.bands[1].broken, "some bands never turn round")


func test_killing_the_commander_keeps_more_bands_away() -> void:
	var s := _rout(4)
	var alive := 0
	var dead := 0
	for sd in 200:
		s.seed_value = sd
		s.units[s.commander].alive = true
		alive += 1 if s.will_regroup(s.bands[1]) else 0
		s.units[s.commander].alive = false
		dead += 1 if s.will_regroup(s.bands[1]) else 0
	check(alive > 95 and dead < 90 and dead > 30, "%d of 200 come back with him, %d without" % [alive, dead])


func test_the_last_handful_gives_up() -> void:
	var s := _tofrek()                       # 63 men: three are a handful
	var b: BattleSim.Band = s.bands[2]       # five rifles
	for x in s.bands:
		x.broken = x != b
	s.units[b.members[0]].alive = false
	s.units[b.members[1]].alive = false
	s._check_morale()
	check(not b.broken, "not while there are more to come")
	for u in s.units:
		u.waiting = false
	s.units[b.members[1]].alive = true
	s._check_morale()
	check(not b.broken, "four fight on")
	s.units[b.members[1]].alive = false
	s._check_morale()
	check(b.broken, "three give up")


func test_the_leaders_death_wavers_or_enrages() -> void:
	var seen := {}
	for sd in 12:
		var s := _rout(12)
		s.commander = -1
		s.seed_value = sd
		var b: BattleSim.Band = s.bands[0]
		s._wound(s.units[b.leader], 9999, _house(s, "hero_marksman"))
		var ev := s._check_morale()
		check(not b.broken, "it does not break")
		check_eq(ev.filter(func(e): return e["t"] == "mood").size(), 1, "but it shows")
		check(s._check_morale().is_empty(), "once")
		var foe: BattleSim.Unit = s.units[b.members[1]]
		seen[b.mood] = true
		if b.mood == "waver":
			check_eq(s.intent(b)["kind"], "waver", "the player sees it")
			var at := foe.cell
			s._start_turn(BattleSim.ENEMY)
			EnemyAI.new(s)._act(foe, b)
			check_eq(foe.cell, at, "it stands still")
			s.turn += 1
			check_eq(s.mood(b), "", "for one turn")
		else:
			check(s.will_charge(foe, true), "suppression won't stop a charge")
			foe.peppered = s.turn
			check(not s.will_charge(foe, false), "pepper will")
			s.turn += 2
			check_eq(s.mood(b), "", "for two turns")
			check(not s.will_charge(foe, true), "then it is as before")
	check_eq(seen.size(), 2, "both happen")


func test_a_pinned_enemy_goes_flat_then_comes_on() -> void:
	var d := _duel("hero_marksman", 12)
	var s: BattleSim = d[0]
	var foe: BattleSim.Unit = d[2]
	var tall := foe.height
	s.add_suppression(foe, foe.nerve_max)
	check_eq(foe.posture(), BattleSim.PRONE, "flat on the ground")
	check(foe.height < tall * 0.5, "and harder to hit")
	s._start_unit_turn(foe)
	check_eq(foe.ap, 0, "he loses his turn")
	check_eq(foe.posture(), BattleSim.STAND, "then he is up")
	s._start_unit_turn(foe)
	check(foe.ap == s.ap_per_turn and not foe.held_back, "and comes on again")


func test_a_shamming_man_gets_up_when_passed() -> void:
	var d := _duel("nco_bell", 12)
	var s: BattleSim = d[0]
	var u: BattleSim.Unit = d[1]
	var foe: BattleSim.Unit = d[2]
	var r := s.reachable(u)
	var goal := Vector2i(-1, -1)
	for c in [Vector2i(3, 0), Vector2i(-3, 0), Vector2i(0, 3), Vector2i(0, -3)]:
		if s.walk.walkable(u.cell + c) and s.move_ap(u, r, u.cell + c) > 0:
			goal = u.cell + c
			break
	check(goal.x >= 0, "room to walk")
	var path := s.route(r, goal)
	s._wound(foe, 9999, u)
	foe.shamming = false
	foe.cell = s._free_cell_near(path[1])
	if foe.cell in path:
		foe.cell = path[1]
	var start := u.cell
	check(s.move_to(u, goal).all(func(e): return e["t"] != "sham"), "the dead stay dead")
	u.cell = start
	u.ap = s.ap_per_turn
	foe.shamming = true
	var ev := s.move_to(u, goal)
	var order := ev.map(func(e): return e["t"]).filter(func(t): return t in ["move", "sham", "melee"])
	check_eq(order.slice(0, 3), ["move", "sham", "melee"], "he gets up in mid-move and strikes")
	check_eq(ev.filter(func(e): return e["t"] == "sham").size(), 1, "once")
	check(foe.hp <= ceili(foe.hp_max * 0.5), "hurt already")
	check_eq(u.cell, goal, "the unit still gets where it was going")
	foe.alive = true
	s._wound(foe, 9999, u)
	check(not foe.shamming, "he can't do it twice")


## Plays whole battles with a simple House player. Each must end in a win or
## a loss within 25 turns, and an enemy turn must stay fast.
func test_full_battle_ends() -> void:
	var s := _sim()
	var worst_ms := 0
	while s.outcome == BattleSim.ONGOING and s.turn <= 25:
		for u in s.living(BattleSim.HOUSE):
			var guard := 0
			while u.ap > 0 and guard < 8 and s.outcome == BattleSim.ONGOING:
				guard += 1
				var t := _nearest_visible(s, u)
				if u.weapon()["mag"] <= 0:
					if s.reload(u).is_empty():
						break
				elif t != null and u.ap >= s.shot_ap(u):
					s.shoot(u, t)
				else:
					break
		var t0 := Time.get_ticks_msec()
		s.end_turn()
		worst_ms = maxi(worst_ms, Time.get_ticks_msec() - t0)
	print("    battle ended on turn %d, outcome %d, House left %d, enemies left %d, slowest enemy turn %d ms" % [
		s.turn, s.outcome, s.living(BattleSim.HOUSE).size(), s.living(BattleSim.ENEMY).size(), worst_ms])
	check(s.outcome != BattleSim.ONGOING, "the battle ends")
	check(worst_ms < 3000, "enemy turn under 3 s of thinking")


func _nearest_visible(s: BattleSim, u: BattleSim.Unit) -> BattleSim.Unit:
	var best: BattleSim.Unit = null
	for e in s.living(BattleSim.ENEMY):
		if s.can_see(u, e) and (best == null or s.distance_m(u, e) < s.distance_m(u, best)):
			best = e
	return best


## Tofrek with deployment already finished (the battle under way).
func _tofrek() -> BattleSim:
	var s := _tofrek_deploying()
	s.start_battle()
	return s


## Tofrek as it opens: in the deployment phase.
func _tofrek_deploying() -> BattleSim:
	return BattleSim.create(_data(), "tofrek", MapLibrary.for_battle("tofrek", _data()))


func _house(s: BattleSim, key: String) -> BattleSim.Unit:
	for u in s.living(BattleSim.HOUSE):
		if u.key == key:
			return u
	return null


func test_deploy_phase_opens_tofrek() -> void:
	var s := _tofrek_deploying()
	check(s.deploying, "Tofrek opens in deployment")
	check_eq(s.living(BattleSim.ENEMY).size(), 0, "no enemy on the map while deploying")
	var u := _house(s, "nco_bell")
	var ap := u.ap
	check(s.move_to(u, u.cell + Vector2i(1, 0)).is_empty(), "no normal moves while deploying")
	check(s.reload(u).is_empty(), "no reloading while deploying")
	check(s.end_turn().is_empty(), "the turn cannot end while deploying")
	check_eq(s.turn, 1, "still turn 1")
	check_eq(u.ap, ap, "AP untouched")
	check(not _village_deploys(), "battles without a deploy block skip the phase")


func _village_deploys() -> bool:
	return _sim().deploying


func test_deploy_camp_units_stay_in_camp() -> void:
	var s := _tofrek_deploying()
	var u := _house(s, "nco_bell")
	check(s.deploys_in_camp(u), "the rifleman starts inside the redoubt")
	var cells := s.deploy_cells(u)
	check(cells.size() > 300, "plenty of room in the redoubt (%d cells)" % cells.size())
	for c in cells:
		check(s.deploy_camp.has_point(c) and s.walk.walkable(c), "camp cell %s is inside and walkable" % c)
	# Pick a free camp cell away from everyone and place him there.
	var dest := Vector2i(-1, -1)
	for c in cells:
		if s.unit_at(c) == null and Vector2(c - u.cell).length() > 10:
			dest = c
			break
	var ev := s.deploy_place(u, dest)
	check_eq(ev.size(), 1, "placed")
	check_eq(u.cell, dest, "moved without a path or AP")
	check_eq(u.ap, s.ap_per_turn, "deployment costs no AP")
	check(s.deploy_place(u, Vector2i(10, 55)).is_empty(), "cannot leave the redoubt")
	check(s.deploy_place(u, Vector2i(80, 80)).is_empty(), "cannot go to the far side of the map")


func test_deploy_outside_teams_keep_to_their_ring() -> void:
	var s := _tofrek_deploying()
	var ft := _house(s, "fire_team")
	check(not s.deploys_in_camp(ft), "the fire team starts outside, cutting scrub")
	var home := ft.cell
	var cells := s.deploy_cells(ft)
	check(cells.size() > 20, "some room around the working party")
	for c in cells:
		check(Vector2(c - home).length() <= s.deploy_ring_m and not s.deploy_camp.has_point(c), "ring cell %s" % c)
	check(s.deploy_place(ft, Vector2i(30, 55)).is_empty(), "cannot come inside the hedge by default")
	s.deploy_outside_may_enter = true
	var inside := Vector2i(-1, -1)
	for c in s.deploy_cells(_house(s, "nco_bell")):
		if s.unit_at(c) == null:
			inside = c
			break
	check(not s.deploy_place(ft, inside).is_empty(), "with outside_may_enter on, it may come inside")
	check(s.deploy_camp.has_point(ft.cell), "now inside the hedge")


func test_deploy_no_stacking_and_swaps() -> void:
	var s := _tofrek_deploying()
	var a := _house(s, "nco_bell")
	var b := _house(s, "hero_marksman")
	var ca := a.cell
	var cb := b.cell
	var ev := s.deploy_place(a, cb)
	check_eq(ev.size(), 2, "dropping on a comrade swaps the two")
	check_eq([a.cell, b.cell], [cb, ca], "swapped")
	var seen := {}
	for u in s.living(BattleSim.HOUSE):
		check(not seen.has(u.cell), "no two units share a cell")
		seen[u.cell] = true
	# An outside team cannot be swapped into the camp.
	var ft := _house(s, "fire_team")
	check(s.deploy_place(a, ft.cell).is_empty(), "camp unit cannot take an outside team's cell")
	# A horse blocks its cell.
	var horse: BattleSim.Unit = s.living(BattleSim.NEUTRAL)[0]
	check(s.deploy_place(a, horse.cell).is_empty(), "cannot stand on a horse")
	# Walls and thorn hedge are not walkable, so never offered.
	for c in s.deploy_cells(a):
		check(s.walk.walkable(c), "only walkable cells offered")


func test_deploy_then_battle_runs_normally() -> void:
	var s := _tofrek_deploying()
	var u := _house(s, "nco_bell")
	var cells := s.deploy_cells(u)
	var dest: Vector2i = cells[cells.size() / 2]
	if s.unit_at(dest) == null:
		s.deploy_place(u, dest)
	var ev := s.start_battle()
	check(not s.deploying, "deployment over")
	check(ev.size() == 1, "one log line")
	check(s.deploy_place(u, cells[0]).is_empty(), "no deploying once the battle starts")
	check(s.start_battle().is_empty(), "start only once")
	check_eq(u.ap, s.ap_per_turn, "full AP on turn 1")
	var r := s.reachable(u)
	var step := Vector2i(-1, -1)
	for c in cells:
		if s.move_ap(u, r, c) == 1:
			step = c
			break
	check(not s.move_to(u, step).is_empty(), "normal moves allowed after deployment")
	s.end_turn()
	check_eq(s.living(BattleSim.ENEMY).size(), 29, "the west wave arrives on enemy turn 1 as before")


func test_tofrek_map_and_waves() -> void:
	var s := _tofrek()
	check_eq(s.living(BattleSim.HOUSE).size(), 5, "5 House units")
	check_eq(s.living(BattleSim.ENEMY).size(), 0, "no enemy on the map before the first enemy turn")
	for u in s.living(BattleSim.HOUSE):
		check(s.walk.walkable(u.cell), "%s stands on walkable ground" % u.name)
	# Scrub: walkable but slow, and it hides men.
	var bush := Vector2i(4, 50)
	check(s.walk.walkable(bush), "men can push through scrub")
	check_eq(s.walk.cell_mult[s.walk.idx(bush)], 2, "scrub doubles the cost of moving")
	check(not s.bal.clear_line(Vector3(20, 3.5, 50.5), Vector3(1, 3.5, 50.5)), "you cannot see into the scrub")
	s.end_turn()
	var on_map := s.living(BattleSim.ENEMY).size()
	check_eq(on_map, 29, "the west wave (12 + 12 + 5) is on the map after enemy turn 1")
	check(s.outcome == BattleSim.ONGOING, "later waves keep the battle going")


func test_tofrek_full_battle_ends() -> void:
	var s := _tofrek()
	while s.outcome == BattleSim.ONGOING and s.turn <= 30:
		for u in s.living(BattleSim.HOUSE):
			var guard := 0
			while u.ap > 0 and guard < 8 and s.outcome == BattleSim.ONGOING:
				guard += 1
				var t := _nearest_visible(s, u)
				if u.weapon()["mag"] <= 0:
					if s.reload(u).is_empty():
						break
				elif t != null and u.ap >= s.shot_ap(u):
					s.shoot(u, t)
				else:
					break
		s.end_turn()
	print("    Tofrek ended on turn %d, outcome %d, House left %d" % [s.turn, s.outcome, s.living(BattleSim.HOUSE).size()])
	check(s.outcome != BattleSim.ONGOING, "the battle ends")


func test_tofrek_transport_and_stampede() -> void:
	var s := _tofrek()
	var horses := s.living(BattleSim.NEUTRAL)
	check_eq(horses.size(), 10, "10 horses in the camp")
	for h in horses:
		check(s.walk.walkable(h.cell), "horse stands on walkable ground")
	# The truck east of the redoubt: its engine block stops a rifle round,
	# its sheet iron cab does not stop an Express round.
	var cast := _mat("cast_iron")
	var found := false
	for x in range(100, 104):
		for z in range(108, 111):
			if s.grid.get_mat(x, VillageEdgeMap.GROUND + 1, z) == cast:
				found = true
	check(found, "the truck has a cast iron engine block")
	check(not s.herd_panicked, "calm before any shooting")
	# A shot from near the herd scares it.
	var u: BattleSim.Unit = s.units[0]
	u.cell = s._free_cell_near(horses[0].cell + Vector2i(4, 0))
	var target: BattleSim.Unit = horses[1]
	s.shoot(u, target)
	check(s.herd_panicked, "shooting next to the horses panics them")
	var before: Vector2i = horses[2].cell
	s.end_turn()
	check(horses[2].cell != before or horses[2].fled or not horses[2].alive, "a panicked horse bolts on the enemy turn")
	check(horses[2].cell.y <= before.y or horses[2].fled, "it runs north")


## House riflemen hit a standing man about 9 times in 10 at 40 m and about 7 in
## 10 right across the map (Samuel, 22 Dec 2026). Nothing in the way.
func test_house_rifle_accuracy() -> void:
	var s := _tofrek()
	var nco := _house(s, "nco_bell")
	nco.crouched = false
	nco.stats = {}                    # the rifle in average hands
	var pct := {}
	var where := {}
	for d in [40, 90]:
		var hits := 0
		for i in 2000:
			var dir := s.scatter(nco, Vector3.RIGHT, 0, SimRng.new(i * 7919 + d))
			# A man 1.8 m tall, aimed at 65% of his height.
			var hit := Ballistics.part_hit(Vector3.ZERO, dir, [0, Vector3(d, -1.17, 0), 0.3, 1.8])
			if not hit.is_empty():
				hits += 1
				where[hit[1]] = where.get(hit[1], 0) + 1
		pct[d] = hits / 20.0
	print("    Express Mk1 hits: %.0f%% at 40 m, %.0f%% at 90 m, %s" % [pct[40], pct[90], where])
	check(pct[40] >= 86.0 and pct[40] <= 95.0, "about 90% at 40 m")
	check(pct[90] >= 64.0 and pct[90] <= 76.0, "about 70% at 90 m")
	var all: int = where.values().reduce(func(a, b): return a + b)
	check(where["body"] > all * 0.4 and where["head"] < all * 0.15, "mostly in the body, seldom in the head")


## The battle scene groups pellets by round and needs to know who was aimed at.
## A band on the map a given distance west of a unit, with a fresh plan.
func _band_near(s: BattleSim, b: BattleSim.Band, u: BattleSim.Unit, metres: int) -> void:
	for id in b.members:
		s.units[id].waiting = false
		s.units[id].cell = s._free_cell_near(u.cell + Vector2i(-metres, 0))
	b.enter_turn = 0
	s.plan_enemy()


func _first_band(s: BattleSim, guns: bool) -> BattleSim.Band:
	for b in s.bands:
		if b.kind != "riders" and s.units[b.members[-1]].weapons.is_empty() != guns:
			return b
	return null


func test_a_band_charges_whom_it_said_it_would() -> void:
	var s := _tofrek()
	var u := _house(s, "fire_team")
	var b := _first_band(s, false)
	_band_near(s, b, u, 9)
	check_eq(s.intent(b)["kind"], "charge", "spearmen 9 m off mean to charge")
	var whom: int = s.intent(b)["target"]
	var struck := {}
	for e in s.end_turn():
		if e["t"] == "melee":
			struck[e["target"]] = true
	check(struck.has(whom), "and they strike that unit")


func test_an_advancing_band_does_not_attack() -> void:
	var s := _tofrek()
	var u := _house(s, "fire_team")
	var b := _first_band(s, false)
	_band_near(s, b, u, 9)
	b.plan = {"kind": "advance", "target": -1}
	for e in s.end_turn():
		check(e["t"] != "melee" or not b.members.has(e["id"]), "no blow from a band that only advances")


func test_a_volley_goes_where_it_was_aimed() -> void:
	var s := _tofrek()
	var u := _house(s, "hero_marksman")
	var b := _first_band(s, true)
	_band_near(s, b, u, -8)
	check_eq(s.intent(b)["kind"], "shoot", "riflemen in sight mean to fire")
	var whom: int = s.intent(b)["target"]
	s.units[whom].hp = 100000      # if he fell, the men still to fire would pick someone else
	var n := 0
	for e in s.end_turn():
		if e["t"] == "shot" and b.members.has(e["id"]):
			n += 1
			check_eq(e["target"], whom, "aimed at the unit they picked")
	check(n > 0, "they fire")


func test_suppression_changes_a_plan() -> void:
	var s := _tofrek()
	var b := _first_band(s, false)
	_band_near(s, b, _house(s, "fire_team"), 9)
	for id in b.members:
		s.add_suppression(s.units[id], ceili(s.units[id].nerve_max * 0.5))
	check_eq(s.intent(b)["kind"], "advance", "a suppressed band won't charge")
	for id in b.members:
		s.add_suppression(s.units[id], 100)
	check_eq(s.intent(b)["kind"], "pinned", "a pinned one does nothing")


func test_momentum_pays_for_one_heroic_move() -> void:
	var s := _tofrek()
	var officer := _house(s, "hero_marksman")
	var foe: BattleSim.Unit = s.units[_first_band(s, false).members[-1]]
	foe.waiting = false
	s._wound(foe, 999, officer)
	check_eq(s.momentum, int(s.data.rule("momentum_per_kill")), "a kill builds momentum")
	check(s.use_ability(officer, "follow_me").is_empty(), "no heroics without a full bar")
	s.momentum = s.momentum_max()
	check_eq(s._gain_momentum(5), [], "a full bar banks no more")
	var before := officer.ap
	check(not s.use_ability(officer, "follow_me").is_empty(), "a full bar pays")
	check_eq(officer.ap, before + 2, "2 extra AP")
	check_eq(s.momentum, 0, "and the bar is spent")


func test_every_house_unit_has_a_heroic_move_that_works() -> void:
	var probe := _tofrek_deploying()
	for id in probe.roster:
		var s := _tofrek_deploying()
		s.budget = 0
		s.set_lineup(_with_nco(s, id, s.min_men(s.units[id])))
		s.start_battle()
		var u: BattleSim.Unit = s.units[id]
		var foe: BattleSim.Unit = s.units[_first_band(s, false).members[-1]]
		foe.waiting = false
		foe.cell = s._free_cell_near(u.cell + Vector2i(-1 if u.heroic == "clear_a_space" else -3, 0))
		s.momentum = s.momentum_max()
		check(not s.use_ability(u, u.heroic, foe).is_empty(), "%s: %s works" % [u.name, u.heroic])


func test_every_weapon_and_sound_has_a_file() -> void:
	var d := GameData.load_all()
	for key in d.sounds["levels"]:
		check(not BattleSound.versions(key).is_empty(), "no file for the sound " + key)
	for key in d.weapons:
		if d.weapons[key].has("reload"):
			check(d.sounds["levels"].has(d.sounds["weapons"].get(key, "")), "no sound for " + key)


func test_shot_events_name_the_gun_that_fired() -> void:
	var s := _tofrek()
	var spats := _house(s, "spats_team")
	var foe: BattleSim.Unit = s.units[s.bands[0].members[1]]
	foe.waiting = false
	foe.cell = spats.cell + Vector2i(4, 0)
	var guns := {}
	for e in s.shoot(spats, foe):
		if e["t"] == "shot":
			guns[e["weapon"]] = true
	check(guns.has("spats_25a"), "the Spats gun is named")
	check(guns.has("express_mk1"), "the loader's rifle is named, not the Spats gun")


func test_shot_events_carry_round_and_target() -> void:
	var s := _tofrek()
	var spats := _house(s, "spats_team")
	var foe: BattleSim.Unit = s.units[s.bands[0].members[1]]
	foe.waiting = false
	foe.cell = spats.cell + Vector2i(4, 0)
	var rounds := {}
	var pellets := 0
	for e in s.shoot(spats, foe):
		if e["t"] == "shot" and e["man"] == 0:      # not the loader's rifle
			rounds[e["round"]] = true
			pellets += 1
			check_eq(e["target"], foe.id, "target")
	check(pellets > 1, "canister throws several pellets")
	check_eq(rounds.size(), 1, "one trigger pull, one round number")


## A House unit and one lone enemy on open ground, everyone else off the map.
func _duel(key: String, gap: int) -> Array:
	var s := _tofrek()
	var u := _house(s, key)
	var foe: BattleSim.Unit = null
	for x in s.units:
		if x.side == BattleSim.ENEMY and x.kind == "mob" and x.weapons.is_empty() and foe == null:
			foe = x
		elif x != u:
			x.waiting = true
	check(foe != null, "found a spearman")
	foe.waiting = false
	var spot := _open_strip(s, gap)
	u.cell = spot
	foe.cell = spot + Vector2i(gap, 0)
	return [s, u, foe]


func _open_strip(s: BattleSim, length: int) -> Vector2i:
	for z in range(4, s.walk.h - 4):
		for x in range(4, s.walk.w - length - 4):
			var clear := true
			for i in length + 1:
				if not s.walk.walkable(Vector2i(x + i, z)):
					clear = false
					break
			if clear and s.bal.clear_line(s.walk.world_pos(Vector2i(x, z)) + Vector3(0, 1.0, 0), s.walk.world_pos(Vector2i(x + length, z)) + Vector3(0, 1.0, 0)):
				return Vector2i(x, z)
	return Vector2i(-1, -1)


func test_every_unit_has_known_abilities() -> void:
	var s := _tofrek()
	for u in s.living(BattleSim.HOUSE):
		check(u.abilities.size() >= 2, "%s has an ability besides overwatch" % u.name)
		for key in u.abilities:
			check(s.data.abilities.has(key), "%s is defined" % key)


func test_overwatch_holds_ap_and_fires_once_per_man() -> void:
	var d := _duel("hero_marksman", 12)
	var s: BattleSim = d[0]
	var u: BattleSim.Unit = d[1]
	var foe: BattleSim.Unit = d[2]
	check(s.react_to(foe).is_empty(), "no reaction without overwatch")
	check(not s.use_ability(u, "overwatch").is_empty(), "overwatch set")
	check_eq(u.ap, 0, "all AP is held")
	var before := u.watch_ap
	var ev := s.react_to(foe)
	check(not ev.is_empty() and ev[0]["t"] == "react", "fires at a man who steps into view")
	check_eq(u.watch_ap, before - s.shot_ap(u), "each shot uses up held AP")
	var mate: BattleSim.Unit = null
	for x in s.units:
		if x.side == BattleSim.HOUSE and x != u:
			mate = x
			break
	mate.waiting = false
	mate.cell = u.cell + Vector2i(6, 0)
	s._update_crouch(mate)            # on his feet
	u.watch_ap = 4
	check(s.react_to(foe).is_empty(), "holds fire when a comrade is in the way")
	mate.waiting = true
	u.watch_ap = 0
	check(s.react_to(foe).is_empty(), "stops when the AP runs out")


func test_suppression_slows_then_pins_then_fades() -> void:
	var d := _duel("hero_marksman", 12)
	var s: BattleSim = d[0]
	var foe: BattleSim.Unit = d[2]
	var half := foe.nerve_max / 2
	s.add_suppression(foe, half)
	check_eq(s.suppression_level(foe), BattleSim.SUPPRESSED, "half his nerve: suppressed")
	s.add_suppression(foe, half)
	check_eq(s.suppression_level(foe), BattleSim.PINNED, "all his nerve: pinned")
	s._start_unit_turn(foe)
	check_eq(foe.ap, 0, "a pinned enemy loses his turn")
	check_eq(foe.suppression, 0, "and has had enough of the ground")
	s.add_suppression(foe, half)
	s._start_unit_turn(foe)
	check_eq(foe.suppression, half / 2, "suppression halves")
	check_eq(foe.ap, s.ap_per_turn - 1, "a suppressed enemy loses 1 AP")
	check(foe.held_back, "and does not charge")
	s._start_unit_turn(foe)
	check_eq(foe.ap, s.ap_per_turn, "then he is steady again")


func test_abilities_cost_nerve_and_work_once_a_turn() -> void:
	var s := _tofrek()
	var officer := _house(s, "hero_marksman")
	var nco := _house(s, "nco_bell")
	for c in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
		if s.walk.walkable(officer.cell + c):
			nco.cell = officer.cell + c
			break
	var nerve := officer.nerve
	check(not s.use_ability(officer, "fire_control", nco).is_empty(), "fire control works on a comrade")
	check_eq(nco.ap, s.ap_per_turn + 2, "who gains 2 AP")
	check_eq(officer.nerve, nerve - 3, "it costs nerve")
	check(s.use_ability(officer, "fire_control", nco).is_empty(), "only once a turn")
	check(not s.use_ability(nco, "hold_line").is_empty(), "hold the line works")
	check(officer.guarded and nco.guarded, "for everyone close by")
	check(s.add_suppression(officer, 99).is_empty(), "who can't be suppressed")
	nco.nerve = 1
	s.use_ability(officer, "rally")
	check_eq(nco.nerve, 5, "rally gives nerve back")


func test_stopping_blast_pins_survivors() -> void:
	var d := _duel("spats_team", 8)
	var s: BattleSim = d[0]
	var u: BattleSim.Unit = d[1]
	var foe: BattleSim.Unit = d[2]
	foe.hp = 9999
	check(not s.use_ability(u, "stopping_blast", foe).is_empty(), "blast fired")
	check_eq(s.suppression_level(foe), BattleSim.PINNED, "the survivor is pinned")


func test_slip_away_moves_for_free() -> void:
	var s := _tofrek()
	var u := _house(s, "scout_pair")
	u.ap = 0
	check(not s.use_ability(u, "slip_away").is_empty(), "works with no AP left")
	var r := s.reachable(u)
	for c in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
		if s.move_ap(u, r, u.cell + c) > 0:
			check(not s.move_to(u, u.cell + c).is_empty(), "moved")
			break
	check_eq(u.ap, 0, "no AP spent")
	check_eq(u.free_move_ap, 1, "one leg of free movement used")


func test_suppress_sweeps_and_pins() -> void:
	var d := _duel("fire_team", 14)
	var s: BattleSim = d[0]
	var u: BattleSim.Unit = d[1]
	var foe: BattleSim.Unit = d[2]
	foe.hp = 9999
	check(not s.use_ability(u, "suppress", foe).is_empty(), "suppress fired")
	check(s.suppression_level(foe) == BattleSim.PINNED, "a man under the sweep is pinned")


func _roster_id(s: BattleSim, name: String) -> int:
	for id in s.roster:
		if s.units[id].name == name:
			return id
	return -1


func _default_picks(s: BattleSim) -> Dictionary:
	var out := {}
	for u in s.living(BattleSim.HOUSE):
		out[u.id] = u.members
	return out


## A line-up of one unit, and Sgt Bell to lead it if it is a team.
func _with_nco(s: BattleSim, id: int, men: int) -> Dictionary:
	var out := {id: men}
	if s.units[id].kind == "team":
		out[_roster_id(s, "Sgt Bell")] = 1
	return out


func test_lineup_budget_and_swaps() -> void:
	var s := _tofrek_deploying()
	var picks := _default_picks(s)
	check_eq(picks.size(), 5, "five units come by default")
	check(s.lineup_cost(picks) <= s.budget, "the default fits the budget")
	check(s.set_lineup({}).is_empty(), "somebody has to come")
	var scouts := _roster_id(s, "Scout pair")
	var rifles := _roster_id(s, "Rifle team")
	var all := {}
	for id in s.roster:
		all[id] = s.max_men(s.units[id])
	check_eq(s.lineup_problem(all), "over budget", "everyone is too many")
	picks.erase(scouts)
	picks[rifles] = 2
	check_eq(s.set_lineup(picks).size(), 2, "scouts out, riflemen in")
	check(not s.units[scouts].active() and s.units[rifles].active(), "the scouts stay behind")
	check(s.deploy_allowed(s.units[rifles], s.units[rifles].cell), "the rifle team stands in its zone")
	picks[rifles] = 6
	check(s.set_lineup(picks).is_empty(), "six riflemen are over the cap")
	s.start_battle()
	check(s.set_lineup(_default_picks(s)).is_empty(), "no changes once the battle starts")
	s.end_turn()
	check(not s.units[scouts].active(), "and the scouts never turn up")


func test_team_caps() -> void:
	var s := _tofrek_deploying()
	var caps := {"Officer": 3, "Sgt Bell": 1, "Spats team": 3, "LMG team": 3, "Scout pair": 2, "Rifle team": 5}
	for name in caps:
		check_eq(s.max_men(s.units[_roster_id(s, name)]), caps[name], "%s cap" % name)


func _team_duel(name: String, men: int) -> Array:
	var s := _tofrek_deploying()
	var id := _roster_id(s, name)
	s.set_lineup(_with_nco(s, id, men))
	s.start_battle()
	var u: BattleSim.Unit = s.units[id]
	var foe: BattleSim.Unit = null
	for x in s.units:
		if x.side == BattleSim.ENEMY and x.kind == "mob" and foe == null:
			foe = x
		elif x != u:
			x.waiting = true
	foe.waiting = false
	foe.hp = 9999
	u.cell = _open_strip(s, 12)
	foe.cell = u.cell + Vector2i(12, 0)
	return [s, u, foe]


func _count_shots(ev: Array) -> int:
	return ev.filter(func(e): return e["t"] == "shot").size()


func test_volley_fires_one_round_per_standing_man() -> void:
	var d := _team_duel("Rifle team", 5)
	var s: BattleSim = d[0]
	var u: BattleSim.Unit = d[1]
	check_eq(u.hp_max, 500, "five men, 500 HP")
	check_eq(_count_shots(s.shoot(u, d[2])), 5, "five rounds")
	check_eq(u.ap, s.ap_per_turn - 2, "for 2 AP")
	check_eq(u.weapon()["mag"], 11, "one round from each rifle")
	s._wound(u, 250, d[2])
	check_eq(u.standing(), 3, "250 damage leaves three standing")
	check_eq(_count_shots(s.shoot(u, d[2])), 3, "who fire three rounds")
	s._wound(u, 200, d[2])
	check_eq(s.shot_ap(u), 1, "a last man fires for 1 AP")


func test_escort_supports_first_shot_of_the_turn() -> void:
	var d := _team_duel("Officer", 3)
	var s: BattleSim = d[0]
	var u: BattleSim.Unit = d[1]
	check_eq(_count_shots(s.shoot(u, d[2])), 3, "the officer and two riflemen")
	check_eq(_count_shots(s.shoot(u, d[2])), 1, "then the officer alone")
	check_eq(u.wi, 0, "still holding his own rifle")


# --- the enemy commander ---

## Tofrek with its enemy counted as a big battle: the commander stands west of the
## officer in plain sight, and the band after his has broken and run for a turn, n men left near him.
func _rout(n: int) -> BattleSim:
	var s := _tofrek()
	s.commander = s.bands[0].leader
	var officer := _house(s, "hero_marksman")
	for b in [s.bands[0], s.bands[1]]:
		for id in b.members:
			s.units[id].waiting = false
			s.units[id].cell = s._free_cell_near(Vector2i(maxi(2, officer.cell.x - 35), officer.cell.y))
		b.enter_turn = 0
	var chief: BattleSim.Unit = s.units[s.commander]
	for d in range(35, 11, -1):
		chief.cell = s._free_cell_near(Vector2i(maxi(2, officer.cell.x - d), officer.cell.y))
		if s.in_view(chief):
			break
	var runners: BattleSim.Band = s.bands[1]
	for id in runners.members.slice(n):
		s.units[id].alive = false
	runners.broken = true
	runners.broke_turn = s.turn
	while SimRng.for_shot(s.seed_value ^ BattleSim.REGROUP_SALT, 1).range_int(100) < s.regroup_pct(s.bands[1]):
		s.seed_value += 1               # it won't turn round by itself
	s.turn += 1
	s.plan_enemy()
	return s


func test_only_a_big_battle_has_a_commander() -> void:
	check_eq(_tofrek().commander, -1, "63 men at Tofrek: none")
	var d := GameData.load_all()
	for bd in d.battles["tofrek"]["bands"]:
		bd["count"] = roundi(int(bd["count"]) * 1.8)
	var s := BattleSim.create(d, "tofrek", MapLibrary.for_battle("tofrek", d))
	check_eq(s.commander, s.bands[0].leader, "the campaign's Tofrek: the leader of West band A")
	check(s.commander >= 0, "and he exists")


func test_commander_rallies_a_running_band() -> void:
	var s := _rout(5)
	var b: BattleSim.Band = s.bands[1]
	b.regrouped = true                     # it has turned round by itself once already
	check_eq(s.intent(b)["kind"], "reform", "the player is told a turn ahead")
	var rallied := s.end_turn().filter(func(e): return e["t"] == "rally")
	check_eq(rallied.size(), 1, "one rally")
	check(not b.broken and b.rallied, "the band fights on")
	check_eq(s.band_alive(b), 5, "with the men it had left")
	check(s.intent(b)["kind"] in ["charge", "advance"], "and has a plan again")
	for i in 3:
		s.units[b.members[i]].alive = false
	s._check_morale()
	check(b.broken, "three of five lost: it breaks again")
	s.turn += 1
	check(s.rally_target() == null, "and this time for good")


func test_a_rally_can_be_stopped() -> void:
	check(_rout(1).rally_target() == null, "one man is past rallying")
	var s := _rout(5)
	s.bands[1].broke_turn = s.turn
	check(s.rally_target() == null, "a band runs for a turn first")
	s = _rout(5)
	var chief: BattleSim.Unit = s.units[s.commander]
	for id in s.bands[1].members:
		s.units[id].cell = Vector2i(chief.cell.x, chief.cell.y + 30)
	check(s.rally_target() == null, "out of earshot")
	for id in s.bands[1].members:
		s.units[id].fled = s.units[id].alive
	check_eq(s.rally_target(), s.bands[1], "but he can call back men who got away off the map")
	s.end_turn()
	check_eq(s.bands[1].members.filter(func(id): return s.units[id].active()).size(), 5, "and they step back on")
	s = _rout(5)
	s.bands[0].broken = true
	s.bands[0].broke_turn = s.turn
	s.add_suppression(s.units[s.commander], 1000)
	check(s.rally_target() == null, "a pinned commander gives no orders")
	check(s.end_turn().all(func(e): return e["t"] != "rally"), "not on his own turn either")
	s = _rout(5)
	s._wound(s.units[s.commander], 9999, _house(s, "hero_marksman"))
	check(s.end_turn().all(func(e): return e["t"] != "rally"), "nor a dead one")
	check(s.bands[1].broken, "the band keeps running")


func test_commander_stops_where_he_can_be_seen() -> void:
	var s := _rout(5)
	var chief: BattleSim.Unit = s.units[s.commander]
	var nearest := func() -> float:
		return s.living(BattleSim.HOUSE).map(func(h): return s.distance_m(chief, h)).min()
	chief.cell = s._free_cell_near(Vector2i(2, 5))
	check(not s.in_view(chief), "he starts out of sight")
	s.bands[1].broken = false
	var home := chief.cell
	s._start_turn(BattleSim.ENEMY)
	EnemyAI.new(s)._act(chief, s.bands[0])
	check_eq(chief.cell, home, "and stays there with nobody to rally")
	s.bands[1].broken = true
	check(s.rally_target() == null, "and cannot command from there")
	s._start_turn(BattleSim.ENEMY)
	for t in 8:
		var ai := EnemyAI.new(s)
		chief.ap = 4
		ai._act(chief, s.bands[0])
		check(nearest.call() >= 11.5, "%.0f m from the nearest" % nearest.call())
	check(s.in_view(chief), "he comes on until he is seen")
	var at := chief.cell
	chief.ap = 4
	EnemyAI.new(s)._act(chief, s.bands[0])
	check_eq(chief.cell, at, "and stops there")


## A duel with a metre-high row of sandbags between the two, right in front of the unit.
func _cover_duel(key: String, gap: int) -> Array:
	var d := _duel(key, gap)
	var s: BattleSim = d[0]
	var u: BattleSim.Unit = d[1]
	var x := (u.cell.x + 1) * 2
	var z := u.cell.y * 2
	var fy: int = s.walk.floor_y[s.walk.idx(u.cell)]
	s.grid.fill_box(x, fy, z, x, fy + 1, z + 1, _mat("sandbag"))
	s.walk.update_voxels([Vector3i(x, fy, z), Vector3i(x, fy, z + 1)])
	s._update_crouch(u)
	return d


func test_take_cover_needs_cover_and_lasts_until_he_moves() -> void:
	var open := _duel("fire_team", 12)
	open[0]._update_crouch(open[1])
	check_eq(open[0].ability_problem(open[1], "take_cover"), "no cover next to them", "not in the open")
	var d := _cover_duel("fire_team", 12)
	var s: BattleSim = d[0]
	var u: BattleSim.Unit = d[1]
	check(not s.use_ability(u, "take_cover").is_empty(), "takes cover at the sandbags")
	check_eq(u.ap, s.ap_per_turn - 1, "for 1 AP")
	s._start_unit_turn(u)
	check(u.in_cover, "still in cover next turn")
	check_eq(s.ability_problem(u, "take_cover"), "already in cover", "nothing to pay twice")
	check(not s.move_to(u, u.cell + Vector2i(-1, 0)).is_empty(), "steps back")
	check(not u.in_cover, "and has left his cover")


func test_cover_ends_when_it_is_shot_away() -> void:
	var d := _cover_duel("fire_team", 12)
	var s: BattleSim = d[0]
	var u: BattleSim.Unit = d[1]
	s.use_ability(u, "take_cover")
	var fy: int = s.walk.floor_y[s.walk.idx(u.cell)]
	var x := (u.cell.x + 1) * 2
	s.grid.fill_box(x, fy, u.cell.y * 2, x, fy + 1, u.cell.y * 2 + 1, VoxelGrid.AIR)
	s._update_crouch(u)
	check(not u.in_cover, "no sandbags, no cover")


## Rounds out of 400 that hit the unit, fired from the foe's cell with an enemy rifle.
func _hits_on(s: BattleSim, u: BattleSim.Unit, foe: BattleSim.Unit, rifle := "martini_henry") -> int:
	foe.weapons = [s._weapon_entry(rifle, "")]
	foe.wi = 0
	s.side_to_move = BattleSim.ENEMY
	var hits := 0
	for i in 400:
		for res in s._fire_round(foe, u, 0, SimRng.new(i * 97 + 5), false):
			hits += res["hits"].filter(func(h): return h[0] == u.id).size()
	s.side_to_move = BattleSim.HOUSE
	return hits


func test_cover_halves_hits_from_its_own_side_only() -> void:
	var d := _cover_duel("fire_team", 12)
	var s: BattleSim = d[0]
	var u: BattleSim.Unit = d[1]
	var foe: BattleSim.Unit = d[2]
	var before := _hits_on(s, u, foe)
	u.in_cover = true
	var after := _hits_on(s, u, foe)
	print("    front: %d hits of 400 before, %d in cover" % [before, after])
	check(before > 100, "he can be hit over the sandbags")
	check(after > before * 0.4 and after < before * 0.6, "about half of them miss now")
	foe.cell = u.cell + Vector2i(0, 5)        # round the flank
	u.in_cover = false
	var flank := _hits_on(s, u, foe)
	u.in_cover = true
	check_eq(_hits_on(s, u, foe), flank, "no help against a man on the flank")


func test_bracing_takes_the_recoil() -> void:
	var d := _cover_duel("fire_team", 60)
	var s: BattleSim = d[0]
	var u: BattleSim.Unit = d[1]
	var foe: BattleSim.Unit = d[2]
	var loose := _hits_per_burst(s, u, foe)
	u.in_cover = true
	var braced := _hits_per_burst(s, u, foe)
	print("    burst at 60 m: %.2f hits, braced %.2f" % [loose, braced])
	check(braced > loose * 1.1, "a braced burst is tighter")
	check(not s.covered_toward(u, Vector2(-1, 0)), "but not when firing away from the cover")


## Over far more bursts than hit_estimate samples: a difference of a tenth is lost in 50.
func _hits_per_burst(s: BattleSim, u: BattleSim.Unit, foe: BattleSim.Unit) -> float:
	var shots := s._shots_for(u)
	var hits := 0
	for i in 1500:
		for r in shots.size():
			for res in s._fire_round(u, foe, r, SimRng.new(i * 7919 + r * 104729 + 5), false, {}, shots[r]["man"]):
				hits += res["hits"].filter(func(h): return h[0] == foe.id and h[2] != "shield").size()
	return hits / 1500.0


func test_enemy_rifles_prefer_a_man_in_the_open() -> void:
	var d := _cover_duel("fire_team", 12)
	var s: BattleSim = d[0]
	var u: BattleSim.Unit = d[1]
	var foe: BattleSim.Unit = d[2]
	foe.weapons = [s._weapon_entry("martini_henry", "")]
	var other: BattleSim.Unit = s.units.filter(func(x): return x.key == "hero_marksman")[0]
	other.waiting = false
	other.stats = {}                           # as stealthy as the gunners
	for i in s.walk.w * s.walk.h:              # somewhat further off, in the open
		other.cell = s.walk.cell_of(i)
		var far := s.distance_m(foe, other)
		if far > 14.0 and far < 30.0 and s.walk.walkable(other.cell) and s.cover_at(other.cell).is_empty() and s.can_see(foe, other):
			break
	check(s.can_see(foe, other), "both are in sight")
	s._update_crouch(other)
	s.bands[foe.band].enter_turn = 0          # not a later wave
	s.plan_enemy()
	check_eq(s.bands[foe.band].plan, {"kind": "shoot", "target": u.id}, "goes for the nearest")
	u.in_cover = true
	s.plan_enemy()
	check_eq(s.bands[foe.band].plan, {"kind": "shoot", "target": other.id}, "unless he has taken cover")


## A House unit that _duel sent off the field, brought back.
func _waiting(s: BattleSim, key: String) -> BattleSim.Unit:
	for x in s.units:
		if x.side == BattleSim.HOUSE and x.key == key:
			x.waiting = false
			return x
	return null


## A comrade in the line of fire is caught now and then, never as a matter of course.
func _comrade_wounds(gap: int, pct: int) -> Array:
	var d := _duel("fire_team", 12)
	var s: BattleSim = d[0]
	var u: BattleSim.Unit = d[1]
	var foe: BattleSim.Unit = d[2]
	var mate := _waiting(s, "hero_marksman")
	mate.cell = u.cell + Vector2i(gap, 0)
	var rule: Dictionary = s.data.rules["friendly_fire_pct"]
	var was = rule["value"]
	rule["value"] = pct
	foe.hp = 1000000
	mate.hp = 1000000
	var bursts_that_hit := 0
	var most := 0
	for i in 200:
		u.ap = 4
		u.weapon()["mag"] = u.weapon()["mag_max"]
		var before := mate.hp
		var wounds := 0
		for e in s.shoot(u, foe):
			if e["t"] == "log" and e["text"].begins_with(mate.name + " is hit by"):
				wounds += 1
		most = maxi(most, wounds)
		if mate.hp < before:
			bursts_that_hit += 1
	rule["value"] = was
	return [bursts_that_hit, most]


func test_friendly_fire_is_not_automatic() -> void:
	var usual := _comrade_wounds(6, int(_data().rule("friendly_fire_pct")))
	check(usual[0] >= 5 and usual[0] <= 35, "about 1 burst in 10 catches him: %d of 200" % usual[0])
	check_eq(usual[1], 1, "and with one round at most")
	check(_comrade_wounds(6, 100)[0] > 150, "he really is in the line of fire")
	check_eq(_comrade_wounds(6, 0)[0], 0, "0 turns it off")
	check_eq(_comrade_wounds(1, 100)[0], 0, "a man at the shooter's elbow is never hit")


func test_warning_skips_men_beside_the_shooter() -> void:
	var d := _duel("hero_marksman", 12)
	var s: BattleSim = d[0]
	var u: BattleSim.Unit = d[1]
	var mate := _waiting(s, "spats_team")
	mate.cell = u.cell + Vector2i(6, 0)
	check_eq(s.friend_in_line(u, d[2]), mate, "warned about a man in the way")
	mate.cell = u.cell + Vector2i(1, 0)
	check_eq(s.friend_in_line(u, d[2]), null, "not about a man alongside")


# --- stances ------------------------------------------------------------------------

func _down(s: BattleSim, u: BattleSim.Unit, stance: int) -> void:
	u.stance = stance
	s._update_crouch(u)


## A duel on ground flat enough that a prone man sees the other.
func _open_duel(key: String, gap: int) -> Array:
	var d := _duel(key, gap)
	var s: BattleSim = d[0]
	for z in range(4, s.walk.h - 4):
		for x in range(4, s.walk.w - gap - 4):
			var flat := true
			var fy: int = s.walk.floor_y[s.walk.idx(Vector2i(x, z))]
			for i in range(-1, gap + 2):
				var c := Vector2i(x + i, z)
				if not s.walk.walkable(c) or s.walk.floor_y[s.walk.idx(c)] != fy or not s.cover_at(c).is_empty():
					flat = false
					break
			if flat:
				d[1].cell = Vector2i(x, z)
				d[2].cell = Vector2i(x + gap, z)
				_down(s, d[1], BattleSim.STAND)
				_down(s, d[2], BattleSim.STAND)
				return d
	check(false, "found flat ground")
	return d


func test_changing_stance_costs_an_ap_and_lasts() -> void:
	var d := _open_duel("fire_team", 12)
	var s: BattleSim = d[0]
	var u: BattleSim.Unit = d[1]
	check_eq(u.posture(), BattleSim.STAND, "on his feet")
	var full := s.leg_cost(u)
	check_eq(s.set_stance(u, BattleSim.PRONE), [{"t": "stance", "id": u.id, "stance": BattleSim.PRONE}], "lies down")
	check_eq(u.ap, s.ap_per_turn - 1, "for 1 AP")
	check(s.set_stance(u, BattleSim.PRONE).is_empty(), "once is enough")
	check(absf(s.leg_cost(u) - full * 0.33) <= 1.0, "crawls at a third of the pace")
	check(not s.move_to(u, u.cell + Vector2i(1, 0)).is_empty(), "crawls")
	check_eq(u.posture(), BattleSim.PRONE, "and is still down")
	s._start_unit_turn(u)
	check_eq(u.posture(), BattleSim.PRONE, "next turn too")
	check(not s.set_stance(u, BattleSim.STAND).is_empty(), "gets up")
	check_eq(s.leg_cost(u), full, "at full pace again")
	u.ap = 0
	check_eq(s.stance_problem(u, BattleSim.KNEEL), "not enough AP", "not for nothing")
	s.deploying = true
	check(not s.set_stance(u, BattleSim.KNEEL).is_empty() and u.ap == 0, "free while deploying")


func test_lower_is_harder_to_hit_and_steadier() -> void:
	var d := _open_duel("fire_team", 25)
	var s: BattleSim = d[0]
	var u: BattleSim.Unit = d[1]
	var foe: BattleSim.Unit = d[2]
	var taken: Array = []
	var common: Array = []
	var given: Array = []
	for st in 3:
		_down(s, u, st)
		check(s.can_see(u, foe), "has a shot")
		taken.append(_hits_on(s, u, foe))
		common.append(_hits_on(s, u, foe, "remington_rolling_block"))
		given.append(s.hit_estimate(u, foe)["expected"])
	print("    standing, kneeling, prone: hit %s of 400 by a marksman, %s by a rifleman; own burst %s hits" % [taken, common, given])
	for t in [taken, common]:
		check(t[1] < t[0] * 0.95 and t[2] < t[1] * 0.9, "harder to hit")
	check(given[1] > given[0] * 1.05 and given[2] > given[1] * 1.05, "and shoots better")


func test_prone_and_take_cover_do_not_add_up() -> void:
	var d := _cover_duel("fire_team", 12)
	var s: BattleSim = d[0]
	var u: BattleSim.Unit = d[1]
	_down(s, u, BattleSim.PRONE)
	var off := func(r: int) -> float:
		return s.scatter(u, Vector3.RIGHT, r, SimRng.new(3)).angle_to(Vector3.RIGHT)
	var alone: float = off.call(14)
	u.in_cover = true
	check(is_equal_approx(off.call(14), alone), "the steadier of the two counts")
	check(alone > off.call(0) * 1.2, "there is still recoil")


func test_prone_cannot_fire_over_cover() -> void:
	var d := _cover_duel("fire_team", 12)
	var s: BattleSim = d[0]
	var u: BattleSim.Unit = d[1]
	check_eq(u.posture(), BattleSim.KNEEL, "ducks behind the sandbags for free")
	check(s.can_see(u, d[2]), "kneeling he fires over them")
	_down(s, u, BattleSim.PRONE)
	check(not s.can_see(u, d[2]), "prone he can't")
	check(s.shoot(u, d[2]).is_empty() and u.ap == s.ap_per_turn, "so he does not fire")
	check_eq(s.shot_problem(u, d[2]), "too low to see over what is in the way", "and is told why")


func test_friends_fire_over_men_who_are_down() -> void:
	var d := _open_duel("fire_team", 12)
	var s: BattleSim = d[0]
	var u: BattleSim.Unit = d[1]
	var foe: BattleSim.Unit = d[2]
	var mate := _waiting(s, "hero_marksman")
	mate.cell = u.cell + Vector2i(6, 0)
	s.data.rules["friendly_fire_pct"]["value"] = 100
	var caught := func() -> int:
		return s._comrades_caught(u, foe, SimRng.new(1)).size()
	check_eq([s.friend_in_line(u, foe), caught.call()], [mate, 1], "standing, he is in the way")
	_down(s, mate, BattleSim.PRONE)
	check_eq([s.friend_in_line(u, foe), caught.call()], [null, 0], "prone, he is not, even with certain friendly fire")
	_down(s, u, BattleSim.PRONE)
	check_eq([s.friend_in_line(u, foe), caught.call()], [mate, 1], "unless the shooter lies down too")
	_down(s, u, BattleSim.STAND)
	_down(s, mate, BattleSim.KNEEL)
	mate.cell = u.cell + Vector2i(3, 0)
	check_eq(s.friend_in_line(u, foe), null, "a standing man fires over one kneeling just ahead")
	mate.cell = u.cell + Vector2i(9, 0)
	check_eq(s.friend_in_line(u, foe), mate, "but not one kneeling near the target")


func test_prone_men_suffer_hand_to_hand() -> void:
	var d := _open_duel("fire_team", 1)
	var s: BattleSim = d[0]
	var u: BattleSim.Unit = d[1]
	var harm: Array = []
	for st in 3:
		_down(s, u, st)
		harm.append(s.melee_damage(d[2], u))
	check_eq(harm[1], harm[0], "kneeling makes no difference")
	check(absi(harm[2] - harm[0] * 2) <= 1, "prone he takes double")


## An open duel for any unit on the roster, those in reserve too. Riflemen come three strong.
func _aim_duel(key: String, gap: int) -> Array:
	var d := _open_duel("fire_team", gap)
	var u := _waiting(d[0], key) if key != "fire_team" else d[1] as BattleSim.Unit
	if u != d[1]:
		u.cell = d[1].cell
		d[1].waiting = true
	if key == "rifle_team":
		d[0]._fit_out(u, 3)
	u.ap = d[0].ap_per_turn
	var foe: BattleSim.Unit = d[2]            # no scrub between them, so they see each other from afar
	foe.build = "average"                     # aim is measured on an ordinary man
	d[0].grid.fill_box(u.cell.x * 2, d[0].walk.floor_y[d[0].walk.idx(u.cell)], u.cell.y * 2 - 1, foe.cell.x * 2 + 1, 15, u.cell.y * 2 + 2, VoxelGrid.AIR)
	d[0]._update_crouch(u)
	return [d[0], u, foe]


func test_aim_lasts_for_one_shot() -> void:
	var d := _aim_duel("rifle_team", 40)
	var s: BattleSim = d[0]
	var u: BattleSim.Unit = d[1]
	check(not s.use_ability(u, "aim").is_empty() and u.aimed, "takes aim")
	check_eq(u.ap, s.ap_per_turn - 1, "for 1 AP")
	check_eq(s.ability_problem(u, "aim"), "already aiming", "nothing to pay twice")
	s._start_unit_turn(u)
	check(u.aimed, "still aiming next turn")
	s.shoot(u, d[2])
	check(not u.aimed, "until he fires")
	check(not s.use_ability(u, "aim").is_empty(), "and can aim again in the same turn")
	u.weapon()["mag"] = 0
	u.aimed = false
	check_eq(s.ability_problem(u, "aim"), "reload first", "not with an empty rifle")
	check_eq(s.ability_problem(d[2], "aim"), "not now", "the enemy has no such order")


func test_what_spoils_the_aim() -> void:
	var d := _open_duel("fire_team", 12)
	var s: BattleSim = d[0]
	var u: BattleSim.Unit = d[1]
	u.weapon()["mag"] -= 15
	for spoil in {
		"moving": func(): s.move_to(u, u.cell + Vector2i(1, 0)),
		"changing stance": func(): s.set_stance(u, BattleSim.KNEEL),
		"reloading": func(): s.reload(u),
		"changing weapon": func(): s.switch_weapon(u),
		"a wound": func(): s._wound(u, 5, d[2]),
		"being pinned": func(): s.add_suppression(u, 99)}.values():
		u.ap = 4
		u.aimed = true
		spoil.call()
		check(not u.aimed, "the aim is lost")


## Aim and the lower stances steady a shot, but not twice over, and a rifleman
## can still pull one wide.
func test_aim_helps_but_makes_nothing_certain() -> void:
	for far in [["rifle_team", 85], ["fire_team", 40], ["medic", 15]]:
		var d := _aim_duel(far[0], far[1])
		var s: BattleSim = d[0]
		var u: BattleSim.Unit = d[1]
		var line := ""
		var per_round: Array = []
		for st in 3:
			_down(s, u, st)
			check(s.can_see(u, d[2]), "has a shot")
			var plain := s.hit_estimate(u, d[2])
			var aimed := s.hit_estimate(u, d[2], true)
			line += "  %.2f > %.2f of %d" % [plain["expected"], aimed["expected"], plain["rounds"]]
			check(aimed["expected"] >= plain["expected"] * (1.2 if st == BattleSim.STAND else 1.0), "%s: aiming helps, most of all on his feet" % far[0])
			per_round.append(aimed["expected"] / aimed["rounds"])
		print("    %s at %d m, standing, kneeling, prone:%s" % [far[0], far[1], line])
		check(per_round.max() < 0.97, "%s: still not certain" % far[0])
		check(not u.aimed, "asking changes nothing")


func test_aim_and_stance_do_not_add_up() -> void:
	var d := _aim_duel("rifle_team", 40)
	var s: BattleSim = d[0]
	var u: BattleSim.Unit = d[1]
	var off := func(seed_n: int) -> float:
		return s.scatter(u, Vector3.RIGHT, 0, SimRng.new(seed_n)).angle_to(Vector3.RIGHT)
	var plain: float = off.call(3)
	u.aimed = true
	var standing: float = off.call(3)
	_down(s, u, BattleSim.PRONE)
	check(absf(standing - plain * 0.6) < plain * 0.02, "four tenths less spread")
	check(is_equal_approx(off.call(3), standing), "the steadier of the two counts")


func test_broad_men_make_bigger_targets() -> void:
	var s := _sim()
	var man: BattleSim.Unit = s.units[s.bands[3].members[0]]
	man.build = "slim"
	var slim := s._build_scale(man)
	man.build = "broad"
	check(s._build_scale(man) > slim, "a broad man is a wider target than a slim one")
	var builds := {}
	for id in s.bands[3].members:
		builds[s.units[id].build] = true
	check(builds.size() >= 2, "the men of a band vary in build")


func test_a_breaking_band_shakes_its_neighbours() -> void:
	var s := _sim()
	var a: BattleSim.Band = s.bands[3]
	var r := float(_data().rule("morale_cascade_radius_m"))
	var near: BattleSim.Band = null
	var far: BattleSim.Band = null
	for b in s.bands:
		if b != a and s.band_alive(b) > 0 and not b.orders.get("stand", false):
			if near == null:
				near = b
			elif far == null:
				far = b
	check(near != null and far != null, "the map has two other bands")
	# Stand one band right beside the first, and keep the other well away.
	for k in near.members.size():
		s.units[near.members[k]].cell = s.units[a.members[k % a.members.size()]].cell + Vector2i(3, 0)
	for k in far.members.size():
		s.units[far.members[k]].cell = s.units[a.members[0]].cell + Vector2i(int(r) + 40, k)
	var lose := a.start_count - s.breaks_at(a)
	for i in lose:
		s.units[a.members[i]].alive = false
	s._check_morale()
	check(a.broken, "the first band breaks")
	check(near.shaken > 0.0, "a band beside it is shaken")
	check_eq(far.shaken, 0.0, "a band more than %d m away is not" % int(r))
	# Shaken, it breaks with fewer men lost than it otherwise would.
	var fresh := near.start_count - s.breaks_at(near)
	near.shaken = 0.3
	var killed := 0
	for id in near.members:
		if killed < fresh - 2 and s.units[id].alive:
			s.units[id].alive = false
			killed += 1
	s._check_morale()
	check(near.broken, "a badly shaken band breaks before its usual losses")
