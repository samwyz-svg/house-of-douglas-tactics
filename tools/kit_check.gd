extends SceneTree
# Every place made from the kits: does it stand on eight different maps, do pieces run into each other,
# can a man walk to the places marked "inside" (voxels from the middle)?   -- [place ..]
func _initialize() -> void:
	var data := GameData.load_all()
	var keys: Array = OS.get_cmdline_user_args()
	if keys.is_empty():
		keys = data.kit_places["places"].keys()
	for key in keys:
		var used := {}
		for entry in data.kit_places["places"][key]["pieces"]:
			for v in KitPlaces.walls(data, entry):
				var lift: int = int(entry[4]) if entry.size() > 4 else 0
				for y in range(lift, lift + v[2]):
					var c := Vector3i(v[0], y, v[1])
					if used.has(c) and used[c] != entry and not used.has([used[c], entry]):
						used[[used[c], entry]] = true
						print("MEET %s: %s and %s at %s" % [key, used[c], entry, c])
					used[c] = entry
		for sd in range(1, 9):
			var made := RegionMap.build(data, sd, "sudan", key)
			if made.is_empty():
				print("BAD %s %d: no map" % [key, sd])
				continue
			var l: Dictionary = made["layout"]
			var walk := WalkGrid.build(made["grid"], data)
			var dist: PackedInt32Array = walk.search([l["spawns"][l["main"]][0]], WalkGrid.INF - 1, {})["dist"]
			var mid: Vector2i = l["middle"]
			for p in data.kit_places["places"][key].get("inside", []):
				var c := mid + Vector2i(floori(p[0] / 2.0), floori(p[1] / 2.0))
				if not walk.walkable(c) or dist[walk.idx(c)] >= WalkGrid.INF:
					print("BAD %s %d: cannot reach %s" % [key, sd, p])
			var shut: Array = l["homes"].filter(func(c): return dist[walk.idx(c)] >= WalkGrid.INF)
			if not shut.is_empty():
				print("BAD %s %d: men shut in at %s" % [key, sd, shut])
		print("CHECKED %s" % key)
	quit()
