## Voxel grid, the village map and the chunk mesher.
extends TestBase

const MAP_CHECKSUM := 598716008   # golden: changes only when the map layout changes

var data: GameData


func _data() -> GameData:
	if data == null:
		data = GameData.load_all()
	return data


func _mat(key: String) -> int:
	return int(_data().material_by_key[key]["id"])


func test_grid_size_from_rules() -> void:
	var g := VoxelGrid.from_data(_data())
	check_eq([g.sx, g.sy, g.sz], [192, 32, 192], "map size")
	check_eq(g.chunk_counts(), Vector3i(12, 2, 12), "chunk counts")


func test_set_get_and_bounds() -> void:
	var g := VoxelGrid.new(8, 8, 8, 4, _data().materials)
	g.set_mat(1, 2, 3, _mat("stone"))
	check_eq(g.get_mat(1, 2, 3), _mat("stone"), "stone placed")
	check_eq(g.hp[g.idx(1, 2, 3)], 300, "stone durability from data")
	check_eq(g.get_mat(-1, 0, 0), 0, "outside the map is air")
	check_eq(g.get_mat(8, 0, 0), 0, "outside the map is air")


func test_damage_removes_voxel_at_zero() -> void:
	var g := VoxelGrid.new(8, 8, 8, 4, _data().materials)
	g.set_mat(2, 2, 2, _mat("mud_brick"))     # durability 60
	g.dirty_chunks.clear()
	check(not g.damage(2, 2, 2, 59), "59 damage leaves it standing")
	check(g.damage(2, 2, 2, 1), "the 60th point destroys it")
	check_eq(g.get_mat(2, 2, 2), 0, "destroyed voxel is air")
	check(not g.dirty_chunks.is_empty(), "destruction marks the chunk for a rebuild")


func test_edge_damage_dirties_neighbour_chunk() -> void:
	var g := VoxelGrid.new(8, 8, 8, 4, _data().materials)
	g.set_mat(3, 1, 1, _mat("timber"))
	g.dirty_chunks.clear()
	g.damage(3, 1, 1, 999)
	check(g.dirty_chunks.has(Vector3i(0, 0, 0)), "own chunk")
	check(g.dirty_chunks.has(Vector3i(1, 0, 0)), "neighbour chunk across the edge")


func test_map_is_deterministic() -> void:
	var a := VillageEdgeMap.build(_data())
	var b := VillageEdgeMap.build(_data())
	check_eq(a.checksum(), b.checksum(), "two builds")
	check_eq(a.checksum(), MAP_CHECKSUM, "golden checksum")


func test_map_has_every_terrain_type() -> void:
	var g := VillageEdgeMap.build(_data())
	for k in ["earth", "mud_brick", "timber", "stone", "sandbag", "sheet_iron", "thorn"]:
		check(g.count_material(_mat(k)) > 20, "map has %s" % k)


func test_khor_and_house_walls() -> void:
	var g := VillageEdgeMap.build(_data())
	check_eq(g.column_top(32, 62), 0, "stream bed floor 1.5 m below ground")
	check_eq(g.column_top(32, 100), VillageEdgeMap.GROUND - 1, "open ground surface")
	# House at x 56..69, z 96..107: south wall is 2 voxels (1 m) of mud brick.
	check_eq(g.get_mat(58, VillageEdgeMap.GROUND, 107), _mat("mud_brick"), "outer wall")
	check_eq(g.get_mat(58, VillageEdgeMap.GROUND, 106), _mat("mud_brick"), "inner wall")
	check_eq(g.get_mat(58, VillageEdgeMap.GROUND, 105), 0, "room inside")


func test_mesher_builds_whole_map() -> void:
	var g := VillageEdgeMap.build(_data())
	var mesher := VoxelMesher.new(g, _data().materials, 0.5)
	var t0 := Time.get_ticks_msec()
	var built := 0
	var tris := 0
	var cc := g.chunk_counts()
	for cy in cc.y:
		for cz in cc.z:
			for cx in cc.x:
				var mesh := mesher.build_chunk(Vector3i(cx, cy, cz))
				if mesh:
					built += 1
					tris += mesh.surface_get_array_len(0) / 3
	var ms := Time.get_ticks_msec() - t0
	print("    meshed %d chunks, %d triangles, %d ms" % [built, tris, ms])
	check_eq(built, 144, "chunks with geometry")
	check(tris > 50000 and tris < 2000000, "triangle count %d" % tris)
	check(ms < 5000, "whole-map mesh took %d ms" % ms)


func test_single_chunk_rebuild_is_fast() -> void:
	var g := VillageEdgeMap.build(_data())
	var mesher := VoxelMesher.new(g, _data().materials, 0.5)
	var t0 := Time.get_ticks_usec()
	for i in 10:
		mesher.build_chunk(Vector3i(4, 0, 6))
	var us := (Time.get_ticks_usec() - t0) / 10
	print("    one village chunk: %d us" % us)
	check(us < 50000, "a chunk rebuild must take under 50 ms, took %d us" % us)
