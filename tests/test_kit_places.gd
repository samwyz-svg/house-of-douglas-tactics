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
