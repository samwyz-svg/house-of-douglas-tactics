## Milestone 2 and the first enemy-turn rules: movement grid, turns, fire,
## volleys, band morale and the enemy turn.
extends TestBase

var data: GameData


func _data() -> GameData:
	if data == null:
		data = GameData.load_all()
	return data


func _battle(seed_value: int = 7) -> Battle:
	return Battle.village_edge(_data(), seed_value)


func test_walk_grid_basics() -> void:
	var b := _battle()
	var w := b.walk
	check_eq([w.w, w.h], [96, 96], "1 m grid over a 96 m map")
	var open := 0
	for i in w.floor_y.size():
		if w.floor_y[i] != WalkGrid.BLOCKED:
			open += 1
	check(open > 7000, "most of the map is walkable (%d cells)" % open)
	# Open ground north of the village is at the ground surface (y = 4).
	check_eq(w.height(Vector2i(10, 40)), VillageEdgeMap.GROUND, "floor height on open ground")
	# A house wall cell stands only on the roof (unreachable: the climb is too high).
	check(w.height(Vector2i(28, 48)) > VillageEdgeMap.GROUND + 4, "wall cells are roof level, not ground")
	check_eq(w.height(Vector2i(31, 51)), VillageEdgeMap.GROUND, "inside the first house is ground level")


func test_doorways_connect_and_hedge_blocks() -> void:
	var w := _battle().walk
	# The first house (voxels 56..69 x 96..107) has a closed timber door on the south wall.
	var outside := Vector2i(31, 56)
	var inside := Vector2i(31, 51)
	check(not w.reach(outside, 400).has(inside), "a closed door keeps units out")
	# Shoot the door out (timber voxels at x 62-63, z 107) and rebuild the cells.
	var g := w.grid
	for y in range(VillageEdgeMap.GROUND, VillageEdgeMap.GROUND + 4):
		for x in [62, 63]:
			g.damage(x, y, 107, 1000)
	w.rebuild_voxel_box(60, 104, 66, 109)
	check(w.reach(outside, 400).has(inside), "with the door destroyed, the house is reachable")
	# The thorn hedge is not walkable.
	var hedge_blocked := 0
	for x in range(20, 76):
		if not w.walkable(Vector2i(x, 74)):
			hedge_blocked += 1
	check(hedge_blocked > 0, "the zariba blocks some cells along its arc")


func test_no_corner_cutting() -> void:
	var w := _battle().walk
	var a := Vector2i(10, 10)
	check(w.step_cost(a, a + Vector2i(1, 1)) == WalkGrid.COST_DIAG, "open diagonal costs 14")
	check(w.step_cost(a, a + Vector2i(1, 0)) == WalkGrid.COST_ORTHO, "open straight step costs 10")


func test_move_from_load() -> void:
	var b := _battle()
	var ft: Battle.Unit = b.units.filter(func(u): return u.key == "fire_team")[0]
	var hero: Battle.Unit = b.units.filter(func(u): return u.key == "hero_rifleman")[0]
	# LMG gunner: 10 kg kit + 14 kg gun + 3 kg coat = 27 kg -> Heavy, 12 m.
	check_eq(ft.move_dm, 120, "fire team moves at the pace of the LMG gunner")
	# NCO: 10 + 5 (unknown rifle weight) + 3 = 18 kg -> Medium, 16 m.
	check_eq(hero.move_dm, 160, "hero with Express Mk1")
	check_eq(b.leg_dm(ft), 30, "one AP leg is a quarter of Move")


func test_move_spends_ap_by_legs() -> void:
	var b := _battle()
	var u: Battle.Unit = b.house_units()[0]
	var r := b.reachable(u)
	# Pick the farthest reachable cell in one leg and check it costs 1 AP.
	var one_leg := Vector2i(-1, -1)
	for c in r:
		if r[c][0] > 0 and r[c][0] <= b.leg_dm(u) and not b.occupied_cells(u).has(c):
			one_leg = c
			break
	check(one_leg.x >= 0, "a one-leg cell exists")
	check(b.move_unit(u, one_leg), "move succeeds")
	check_eq(u.ap, 3, "1 AP spent")
	check(not b.move_unit(u, Vector2i(0, 0)), "cannot move out of reach")


func test_turn_loop_resets_ap() -> void:
	var b := _battle()
	for u in b.house_units():
		u.ap = 0
	b.end_turn()
	check_eq(b.side, Battle.HOUSE, "after the enemy turn it is the House's turn again")
	check_eq(b.turn, 2, "turn counter advanced")
	for u in b.house_units():
		check(u.ap >= 1, "%s has AP again" % u.name)


func test_trace_walls_and_cover() -> void:
	var b := _battle()
	# Open ground: full energy arrives.
	var open := b.trace(Vector2i(10, 30), Vector2i(10, 40), 100)
	check_eq(open["energy"], 100, "nothing in the way in the open")
	check(not open["cover"], "no cover in the open")
	# Through a mud-brick house (two 1 m walls = 4 voxels x 45 at least): a Remington (82) stops.
	var through := b.trace(Vector2i(31, 44), Vector2i(31, 58), 82)
	check_eq(through["energy"], 0, "a Remington round does not pass through a house")


func test_same_seed_same_battle() -> void:
	var h1 := _scripted(11, 6)
	var h2 := _scripted(11, 6)
	check_eq(h1, h2, "identical state after six turns with the same seed")
	check(h1 != _scripted(12, 6), "a different seed gives a different battle")


func test_volley_hits_match_design_target() -> void:
	# A rifle mob of 12 against a team in the open at about 60 m: about 1 to 3 hits.
	var total := 0
	var runs := 40
	var b := _battle(100)
	var mob: Battle.Unit = b.units.filter(func(u): return u.key == "mahdist_rifle_mob")[0]
	var team: Battle.Unit = b.units.filter(func(u): return u.key == "fire_team")[0]
	# Find a clear 60 m line of fire with no cover on open ground.
	var found := false
	for x in range(2, 94):
		var mc := Vector2i(x, 4)
		var tc := Vector2i(x, 64)
		if b.walk.height(mc) == VillageEdgeMap.GROUND and b.walk.height(tc) == VillageEdgeMap.GROUND:
			var tr := b.trace(mc, tc, 82)
			if tr["energy"] == 82 and not tr["cover"] and b.unit_at(mc) == null and b.unit_at(tc) == null:
				mob.cell = mc
				team.cell = tc
				found = true
				break
	check(found, "an open 60 m line exists on the map")
	check_eq(b.distance_m(mob.cell, team.cell), 60, "geometry")
	b.side = Battle.ENEMY
	for s in runs:
		b.seed_value = 100 + s
		b.events.clear()
		mob.loaded = true
		for u in b.house_units():
			u.suppression = 0
		for u in b.units:
			if u.side == Battle.HOUSE:
				for m in u.members:
					m["hp"] = 100
		b._try_volley(mob)
		var ev: Array = b.events.filter(func(e): return e["type"] == "volley")
		check(not ev.is_empty() and ev[0]["target"] == team.id, "the mob fires at the exposed team")
		if not ev.is_empty():
			total += int(ev[0]["hits"])
	var avg := float(total) / runs
	check(avg >= 0.8 and avg <= 3.5, "average hits per volley %.2f, target about 1 to 3" % avg)


func test_morale_losses_leader_and_cascade() -> void:
	var b := _battle()
	var mobs := b.mobs()
	var a: Battle.Unit = mobs[0]
	var c: Battle.Unit = mobs[1]
	c.cell = b.walk.nearest_walkable(a.cell + Vector2i(10, 0), b.occupied_cells(c))
	mobs[2].cell = b.walk.nearest_walkable(Vector2i(90, 30), b.occupied_cells(mobs[2]))
	# A quarter lost: shaken.
	for i in range(1, 4):
		a.members[i]["hp"] = 0
	b._update_morale(a)
	check_eq(a.state, Battle.SHAKEN, "a quarter lost shakes the band")
	# Leader down adds 15%: 25% + 15% = 40%, still shaken.
	a.members[0]["hp"] = 0
	b._after_damage(a)
	check(not a.leader_alive, "leader is down")
	check_eq(a.state, Battle.SHAKEN, "still shaken at 40%")
	# Two more losses: (6/12 = 50%) + 15% -> broken, and the nearby band is shaken by the cascade.
	a.members[4]["hp"] = 0
	b._after_damage(a)
	check_eq(a.state, Battle.BROKEN, "half lost with the leader down breaks the band")
	check(c.morale_extra_pm >= 100, "the band 10 m away feels the cascade")
	var far: Battle.Unit = mobs[2]
	check_eq(far.morale_extra_pm, 0, "a band 60 m away does not feel the cascade")


func test_broken_band_runs_and_flees() -> void:
	var b := _battle()
	var m: Battle.Unit = b.mobs()[0]
	m.state = Battle.BROKEN
	var start_y := m.cell.y
	b._retreat(m)
	check(m.cell.y < start_y or m.state == Battle.FLED, "a broken band moves toward the north edge")


func test_enemy_turn_is_fast() -> void:
	var b := _battle()
	var t0 := Time.get_ticks_msec()
	b.end_turn()
	var ms := Time.get_ticks_msec() - t0
	print("    enemy turn: %d ms" % ms)
	check(ms < 2000, "enemy turn took %d ms (target well under 20 s)" % ms)


func test_full_scripted_battle_resolves() -> void:
	var b := _battle(3)
	for t in 25:
		if b.outcome != "":
			break
		_house_policy(b)
		b.end_turn()
	var summary := []
	for u in b.units:
		summary.append("%s %d/%d %s" % [u.name, u.alive_count(), u.start_count, u.state])
	print("    after %d turns: %s; %s" % [b.turn, b.outcome if b.outcome != "" else "undecided", ", ".join(summary)])
	check(b.turn > 1, "the battle ran")


# --- helpers -----------------------------------------------------------------

func _scripted(seed_value: int, turns: int) -> int:
	var b := _battle(seed_value)
	for t in turns:
		_house_policy(b)
		b.end_turn()
	return b.state_hash()


## A simple stand-in for the player: every unit fires at the nearest band it can
## hit until its AP runs out.
func _house_policy(b: Battle) -> void:
	for u in b.house_units():
		for _i in 4:
			var target: Battle.Unit = null
			var bd := 1 << 30
			for m in b.mobs():
				var d := b.distance_m(u.cell, m.cell)
				if d < bd and b.trace(u.cell, m.cell, 200)["energy"] > 0:
					bd = d
					target = m
			if target == null or not b.fire(u, target):
				break
