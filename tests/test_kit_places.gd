extends TestBase
# The places put together from the building kits (data/kit.json, data/kit_places.json).


func _data() -> GameData:
	return GameData.load_all()


func test_every_piece_has_a_model_and_a_wall_plan_of_its_size() -> void:
	var data := _data()
	for key in data.kit["pieces"]:
		var p: Dictionary = data.kit["pieces"][key]
		check(ResourceLoader.exists("res://art/kit/%s.glb" % key), "%s: there is a model" % key)
		check(data.material_by_key.has(p["material"]), "%s: its material is known" % key)
		check_eq(p["rows"].size(), int(p["size"][1]), "%s: as many rows as it is deep" % key)
		for row in p["rows"]:
			check_eq(row.length(), int(p["size"][0]), "%s: every row as long as it is wide" % key)


func test_no_two_pieces_stand_in_the_same_spot() -> void:
	var data := _data()
	for key in data.kit_places["places"]:
		var used := {}
		for entry in data.kit_places["places"][key]["pieces"]:
			check(data.kit["pieces"].has(entry[0]), "%s: %s is a piece" % [key, entry[0]])
			var lift: int = int(entry[4]) if entry.size() > 4 else 0
			var clash := ""
			for v in KitPlaces.walls(data, entry):
				for y in range(lift, lift + v[2]):
					var c := Vector3i(v[0], y, v[1])
					if used.has(c):
						clash = used[c]
					used[c] = entry[0]
			check_eq(clash, "", "%s: %s at %d, %d stands clear" % [key, entry[0], entry[1], entry[2]])


func test_men_can_reach_every_place_they_should() -> void:
	var data := _data()
	for key in data.kit_places["places"]:
		for sd in [3, 4]:
			var made := RegionMap.build(data, sd, "sudan", key)
			check(not made.is_empty(), "%s %d: it makes a map" % [key, sd])
			if made.is_empty():
				continue
			var l: Dictionary = made["layout"]
			var walk := WalkGrid.build(made["grid"], data)
			var dist: PackedInt32Array = walk.search([l["spawns"][l["main"]][0]], WalkGrid.INF - 1, {})["dist"]
			for p in data.kit_places["places"][key]["inside"]:
				var c: Vector2i = l["middle"] + Vector2i(floori(p[0] / 2.0), floori(p[1] / 2.0))
				check(walk.walkable(c) and dist[walk.idx(c)] < WalkGrid.INF, "%s %d: a man can walk to %s" % [key, sd, p])
			for entry in data.kit_places["places"][key]["pieces"]:
				if entry.size() > 4:
					continue
				var v: Array = KitPlaces.walls(data, entry)[0]
				var at: Vector2i = l["middle"] * 2 + Vector2i(v[0], v[1])
				check(not walk.walkable(at / 2), "%s %d: nobody walks through the %s" % [key, sd, entry[0]])


static var _tower := {}


func _raid() -> BattleSim:
	var data := _data()
	if _tower.is_empty():
		_tower = Skirmish.make(data, {"seed": 1, "limit": 180, "enemy_pct": 100, "mission": "tower"})
	data.battles[Skirmish.KEY] = _tower["battle"].duplicate(true)
	var g: VoxelGrid = _tower["grid"]
	var mine := VoxelGrid.from_data(data)
	mine.mat = g.mat.duplicate()
	mine.hp = g.hp.duplicate()
	var s := BattleSim.create(data, Skirmish.KEY, mine)
	s.start_battle()
	return s


func test_the_tower_has_a_room_men_can_walk_into() -> void:
	var s := _raid()
	var held: Array = s.units.filter(func(u): return u.bound)
	check_eq(held.size(), 2, "two captives")
	var from: Vector2i = s.living(BattleSim.HOUSE).filter(func(u): return u.fights())[0].cell
	var dist: PackedInt32Array = s.walk.search([from], WalkGrid.INF - 1, {})["dist"]
	for u in held:
		check(dist[s.walk.idx(u.cell)] < WalkGrid.INF, "there is a way to him")
		check_eq(s.walk.floor_y[s.walk.idx(u.cell)], RegionMap.GROUND, "he is on the ground floor, not on the roof")


func test_nobody_is_freed_through_a_wall() -> void:
	var s := _raid()
	var held: BattleSim.Unit = s.units.filter(func(u): return u.bound)[0]
	var man: BattleSim.Unit = s.living(BattleSim.HOUSE).filter(func(u): return u.fights())[0]
	man.cell = held.cell + Vector2i(-2, 0)                          # outside, right behind the side wall
	check(s.walk.walkable(man.cell), "room to stand")
	s.goal.after_house(man)
	check(held.bound, "not through the wall")
	man.cell = held.cell + Vector2i(1, 0)
	s.goal.after_house(man)
	check(not held.bound, "but at his side")


func test_the_penetrator_goes_through_the_tower_wall() -> void:
	var s := _raid()
	var gun: BattleSim.Unit = s.living(BattleSim.HOUSE).filter(func(u): return u.key == "spats_team")[0]
	var foe: BattleSim.Unit = s.units[s.bands[0].members[0]]
	var held: BattleSim.Unit = s.units.filter(func(u): return u.bound)[0]
	for u in s.units:
		if u != gun and u != foe:
			u.alive = false
	foe.cell = held.cell + Vector2i(0, 1)
	gun.cell = foe.cell + Vector2i(-4, 0)
	check(s.walk.walkable(gun.cell), "room to stand")
	check(not s.can_see(gun, foe), "he is out of sight")
	check_eq(s.ability_target_problem(gun, "penetrator", foe), "", "and can be shot at all the same")
	check(s.ability_target_problem(gun, "stopping_blast", foe) != "", "but not with canister")
	var at := s.eye(gun)
	var aim := s.aim_point(foe)
	var bodies := [[foe.id, s.feet(foe), foe.radius, foe.height]]
	var left := {}
	for key in ["spats25_slug", "express_type_a", "spats25_penetrator"]:
		var a: Dictionary = s.data.ammo[key]
		var res := s.bal.trace(at, aim - at, int(a["energy"]), 30.0, bodies, false, int(a.get("bore_pct", 100)))
		left[key] = res["hits"][0][1] if not res["hits"].is_empty() else 0
	print("    energy left behind the wall: %s" % [left])
	check(left["spats25_penetrator"] > left["express_type_a"] and left["express_type_a"] > left["spats25_slug"], "it beats a rifle there, and a rifle beats the slug")
	foe.hp = 9999
	for i in 10:
		s.outcome = BattleSim.ONGOING                                # he is the only one left
		gun.ap = 4
		gun.weapon()["mag"] = gun.weapon()["mag_max"]
		check(not s.use_ability(gun, "penetrator", foe).is_empty(), "fires")
	check(foe.hp < 9999, "and hurts him")
	check_eq(gun.weapon()["ammo"]["key"], "spats25_canister", "canister again after it")


func test_earth_stops_the_penetrator() -> void:
	var data := _data()
	var g := VoxelGrid.from_data(data)
	var a: Dictionary = data.ammo["spats25_penetrator"]
	for key in ["earth", "sandbag", "adobe_house", "coral_house"]:
		g.fill_box(10, 0, 0, 11, 9, 9, int(data.material_by_key[key]["id"]))
		var left: int = Ballistics.new(g, data).trace(Vector3(1, 2, 2), Vector3.RIGHT, int(a["energy"]), 20.0, [], false, int(a["bore_pct"]))["energy_left"]
		print("    a metre of %s leaves %d" % [key, left])
		check_eq(left > 0, key.ends_with("house"), key)


func test_the_penetrator_bores_with_brutal_bullets_too() -> void:
	var data := _data()
	var g := VoxelGrid.from_data(data)
	g.fill_box(10, 0, 0, 11, 9, 9, int(data.material_by_key["adobe_house"]["id"]))
	var left := {}
	for bore in [100, 35]:
		left[bore] = Ballistics.new(g, data).trace_real(Vector3(1, 2, 2), Vector3.RIGHT, 160, 20.0, [], false, SimRng.new(1), data.realism["bullets"], 300.0, bore)["energy_left"]
	print("    brutal: a metre of adobe leaves %s" % [left])
	check(left[35] > left[100] + 40, "it keeps more than a plain bullet")
