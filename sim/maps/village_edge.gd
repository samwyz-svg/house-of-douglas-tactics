## The first battle map: the edge of a Sudanese village.
## North (z = 0) is open ground and dunes where the enemy forms up; a dry
## stream bed (khor) crosses the map; the village is in the middle; the House
## holds a thorn hedge (zariba) and sandbags near the south edge.
## Built only from integer maths, so every machine builds the identical map.
class_name VillageEdgeMap
extends RefCounted

const GROUND := 4          # voxels of earth; the walkable surface is at y = 4 (2 m)

var g: VoxelGrid
var m: Dictionary          # material key -> id


static func build(data: GameData) -> VoxelGrid:
	var b := VillageEdgeMap.new()
	b.g = VoxelGrid.from_data(data)
	for k in data.material_by_key:
		b.m[k] = int(data.material_by_key[k]["id"])
	b._build()
	b.g.dirty_chunks.clear()
	return b.g


func _build() -> void:
	var earth: int = m["earth"]
	g.fill_box(0, 0, 0, g.sx - 1, GROUND - 1, g.sz - 1, earth)
	_dunes()
	_khor()
	_houses()
	_compound()
	_well(90, 126)
	_ruin_wall()
	_shed(150, 118)
	_zariba(96, 178, 30)
	_sandbag_ring(96, 162, 4)
	_sandbag_ring(70, 166, 3)
	_sandbag_ring(122, 166, 3)


# --- terrain -----------------------------------------------------------------

func _dunes() -> void:
	# [centre x, centre z, radius, height] in voxels.
	for d in [[30, 18, 22, 5], [80, 8, 18, 3], [150, 22, 26, 6], [178, 60, 16, 3], [12, 70, 14, 3], [118, 40, 12, 2]]:
		var cx: int = d[0]
		var cz: int = d[1]
		var r: int = d[2]
		var h: int = d[3]
		for z in range(cz - r, cz + r + 1):
			for x in range(cx - r, cx + r + 1):
				var d2 := (x - cx) * (x - cx) + (z - cz) * (z - cz)
				if d2 > r * r:
					continue
				var top := (h * (r * r - d2)) / (r * r)
				if top > 0:
					g.fill_box(x, GROUND, z, x, GROUND + top - 1, z, m["earth"])


## Dry stream bed about 1.5 m deep and 4 m wide that meanders east-west.
## Mobs can hide in it, as at Omdurman.
func _khor() -> void:
	for x in g.sx:
		var tri := absi((x % 64) - 32)          # 0..32 triangle wave
		var cz := 62 + tri / 3                  # meanders between z 62 and 72
		for z in range(cz - 6, cz + 7):
			var off := absi(z - cz)
			var depth := 3                      # floor at y = 1
			if off >= 5:
				depth = 1                       # sloped banks
			elif off >= 4:
				depth = 2
			g.fill_box(x, GROUND - depth, z, x, g.sy - 1, z, VoxelGrid.AIR)


# --- buildings ---------------------------------------------------------------

func _houses() -> void:
	# [x0, z0, width, depth, wall height, door side]
	_house(56, 96, 14, 12, 6, "south")
	_house(78, 100, 12, 10, 6, "west")
	_house(60, 116, 10, 10, 5, "east")
	_house(128, 98, 12, 12, 6, "south")
	_house(134, 120, 10, 9, 5, "west")
	# Ruined house: a broken corner and half the roof gone.
	_house(36, 120, 12, 10, 6, "east")
	g.fill_box(36, GROUND + 2, 120, 41, GROUND + 7, 123, VoxelGrid.AIR)
	g.fill_box(36, GROUND + 6, 120, 47, GROUND + 6, 125, VoxelGrid.AIR)


func _house(x0: int, z0: int, w: int, d: int, h: int, door: String) -> void:
	var mud: int = m["mud_brick"]
	var x1 := x0 + w - 1
	var z1 := z0 + d - 1
	var y0 := GROUND
	var y1 := GROUND + h - 1
	# Walls 2 voxels (1 m) thick.
	g.fill_box(x0, y0, z0, x1, y1, z1, mud)
	g.fill_box(x0 + 2, y0, z0 + 2, x1 - 2, y1, z1 - 2, VoxelGrid.AIR)
	# Flat roof of mud over timber beams, beam ends showing on two sides.
	g.fill_box(x0, y1 + 1, z0, x1, y1 + 1, z1, mud)
	for x in range(x0 + 1, x1, 3):
		g.fill_box(x, y1, z0 - 1, x, y1, z1 + 1, m["timber"])
		g.fill_box(x, y1, z0 + 2, x, y1, z1 - 2, VoxelGrid.AIR)
	# Door: 2 wide, 4 tall (2 m), timber door in the outer half of the wall.
	var mx := x0 + w / 2 - 1
	var mz := z0 + d / 2 - 1
	match door:
		"south":
			g.fill_box(mx, y0, z1 - 1, mx + 1, y0 + 3, z1, VoxelGrid.AIR)
			g.fill_box(mx, y0, z1, mx + 1, y0 + 3, z1, m["timber"])
		"north":
			g.fill_box(mx, y0, z0, mx + 1, y0 + 3, z0 + 1, VoxelGrid.AIR)
			g.fill_box(mx, y0, z0, mx + 1, y0 + 3, z0, m["timber"])
		"west":
			g.fill_box(x0, y0, mz, x0 + 1, y0 + 3, mz + 1, VoxelGrid.AIR)
			g.fill_box(x0, y0, mz, x0, y0 + 3, mz + 1, m["timber"])
		"east":
			g.fill_box(x1 - 1, y0, mz, x1, y0 + 3, mz + 1, VoxelGrid.AIR)
			g.fill_box(x1, y0, mz, x1, y0 + 3, mz + 1, m["timber"])
	# Small windows (1 voxel) at chest height on the north wall: firing slits.
	for x in range(x0 + 3, x1 - 2, 4):
		g.fill_box(x, y0 + 3, z0, x, y0 + 3, z0 + 1, VoxelGrid.AIR)


## Courtyard wall, 2 m high, with a gate facing north.
func _compound() -> void:
	var mud: int = m["mud_brick"]
	var x0 := 96
	var x1 := 122
	var z0 := 104
	var z1 := 130
	g.fill_box(x0, GROUND, z0, x1, GROUND + 3, z1, mud)
	g.fill_box(x0 + 2, GROUND, z0 + 2, x1 - 2, GROUND + 3, z1 - 2, VoxelGrid.AIR)
	g.fill_box(107, GROUND, z0, 110, GROUND + 3, z0 + 1, VoxelGrid.AIR)   # gate
	g.fill_box(107, GROUND, z0, 110, GROUND + 3, z0, m["timber"])
	g.fill_box(96, GROUND, 116, 97, GROUND + 3, 118, VoxelGrid.AIR)       # west gap
	_house(100, 108, 12, 10, 7, "south")


func _well(cx: int, cz: int) -> void:
	for z in range(cz - 3, cz + 4):
		for x in range(cx - 3, cx + 4):
			var d2 := (x - cx) * (x - cx) + (z - cz) * (z - cz)
			if d2 <= 9 and d2 >= 4:
				g.fill_box(x, GROUND, z, x, GROUND + 1, z, m["stone"])
			elif d2 < 4:
				g.fill_box(x, 0, z, x, GROUND + 1, z, VoxelGrid.AIR)


## An old stone wall in the open, with gaps: hard cover for whoever gets there.
func _ruin_wall() -> void:
	var stone: int = m["stone"]
	g.fill_box(140, GROUND, 82, 170, GROUND + 2, 83, stone)
	g.fill_box(148, GROUND, 82, 150, GROUND + 2, 83, VoxelGrid.AIR)
	g.fill_box(160, GROUND + 1, 82, 163, GROUND + 2, 83, VoxelGrid.AIR)
	g.fill_box(170, GROUND, 84, 171, GROUND + 2, 92, stone)


## A small sheet iron store shed: stops pistol rounds, not rifle rounds.
func _shed(x0: int, z0: int) -> void:
	var iron: int = m["sheet_iron"]
	var x1 := x0 + 10
	var z1 := z0 + 8
	g.fill_box(x0, GROUND, z0, x1, GROUND + 4, z1, iron)
	g.fill_box(x0 + 1, GROUND, z0 + 1, x1 - 1, GROUND + 4, z1 - 1, VoxelGrid.AIR)
	g.fill_box(x0 + 4, GROUND, z1, x0 + 6, GROUND + 3, z1, VoxelGrid.AIR)


# --- the House's position ----------------------------------------------------

## Thorn hedge arc, 1.5 m high, facing north, with two narrow gaps.
func _zariba(cx: int, cz: int, r: int) -> void:
	var thorn: int = m["thorn"]
	for z in range(cz - r - 1, cz + 1):
		for x in range(cx - r - 1, cx + r + 2):
			var d2 := (x - cx) * (x - cx) + (z - cz) * (z - cz)
			if d2 < (r - 1) * (r - 1) or d2 > (r + 1) * (r + 1):
				continue
			if absi(x - (cx - 14)) <= 1 or absi(x - (cx + 14)) <= 1:
				continue    # gaps
			g.fill_box(x, GROUND, z, x, GROUND + 2, z, thorn)


func _sandbag_ring(cx: int, cz: int, r: int) -> void:
	var bag: int = m["sandbag"]
	for z in range(cz - r, cz + 1):
		for x in range(cx - r, cx + r + 1):
			var d2 := (x - cx) * (x - cx) + (z - cz) * (z - cz)
			if d2 <= r * r and d2 >= (r - 1) * (r - 1):
				g.fill_box(x, GROUND, z, x, GROUND + 1, z, bag)
