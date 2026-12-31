## Tofrek, 22 March 1885: a camp being built in a clearing in mimosa scrub
## about 6 miles from Suakin. Sources: docs/reference/research_notes/tofrek_1885.md.
##
## The real camp was three thorn enclosures (a stores square of about 120 yd
## with two 65 yd redoubts at its south-west and north-east corners). That is
## far bigger than this 96 m map, so the map shows the south-west corner,
## compressed: the half-built south-west redoubt that the House holds, the
## corner of the stores enclosure to the north-east, and the scrub to the west
## and south that the attack came out of. North is z = 0, west is x = 0.
## Built only from integer maths, so every machine builds the identical map.
class_name TofrekMap
extends RefCounted

const GROUND := 4

var g: VoxelGrid
var m: Dictionary


static func build(data: GameData) -> VoxelGrid:
	var b := TofrekMap.new()
	b.g = VoxelGrid.from_data(data)
	for k in data.material_by_key:
		b.m[k] = int(data.material_by_key[k]["id"])
	b._build()
	b.g.dirty_chunks.clear()
	return b.g


## Deterministic 0..255 noise per 1 m cell.
static func hash8(x: int, z: int, salt: int) -> int:
	var h := (x * 73856093) ^ (z * 19349663) ^ (salt * 83492791)
	h = (h ^ (h >> 13)) * 1274126177
	return (h >> 7) & 0xFF


func _build() -> void:
	g.fill_box(0, 0, 0, g.sx - 1, GROUND - 1, g.sz - 1, m["earth"])
	_rises()
	_scrub()
	_stores_enclosure()
	_redoubt()
	_trucks()
	_rocks()


## Stony desert, nearly flat: two low rises.
func _rises() -> void:
	for d in [[150, 150, 18, 1], [60, 20, 22, 1]]:
		for z in range(d[1] - d[2], d[1] + d[2] + 1):
			for x in range(d[0] - d[2], d[0] + d[2] + 1):
				var d2: int = (x - d[0]) * (x - d[0]) + (z - d[1]) * (z - d[1])
				if d2 <= d[2] * d[2]:
					g.fill_box(x, GROUND, z, x, GROUND + d[3] - 1, z, m["earth"])


## Dense scrub west of x = 12 m and south of z = 80 m, thinning at its edge,
## with a few lone bushes (1 to 1.5 m) left standing in the clearing. The
## thicket is head height or a little more (2 to 2.5 m).
func _scrub() -> void:
	for cz in g.sz / 2:
		for cx in g.sx / 2:
			var depth := maxi(12 - cx, cz - 80)     # metres into the scrub (negative = clearing)
			var dense := 0
			if depth >= 3:
				dense = 230
			elif depth >= 0:
				dense = 150
			elif depth >= -5:
				dense = 14
			else:
				dense = 3
			if (cx > 50 and cz < 40) or (cx >= 21 and cx <= 49 and cz >= 41 and cz <= 69):
				dense = 0                            # inside the enclosures
			if hash8(cx, cz, 1) >= dense:
				continue
			var x := cx * 2
			var z := cz * 2
			var y_floor := g.column_top(x, z) + 1
			var tall := 3 + (hash8(cx, cz, 2) & 1)          # 2 to 2.5 m in the thicket
			if depth < 0:
				tall = 1 + (hash8(cx, cz, 2) & 1)           # lone bushes, 1 to 1.5 m
			g.fill_box(x, y_floor, z, x + 1, y_floor + tall, z + 1, m["scrub"])


## Corner of the stores enclosure, finished: thorn hedge 1.5 m high, stacked
## crates and sacks inside.
func _stores_enclosure() -> void:
	var thorn: int = m["thorn"]
	var x0 := 104
	var z1 := 72
	g.fill_box(x0, GROUND, 0, x0 + 1, GROUND + 2, z1, thorn)          # west hedge
	g.fill_box(x0, GROUND, z1 - 1, g.sx - 1, GROUND + 2, z1, thorn)   # south hedge
	g.fill_box(x0, GROUND, 30, x0 + 1, GROUND + 2, 33, VoxelGrid.AIR)  # west gate
	g.fill_box(150, GROUND, z1 - 1, 153, GROUND + 2, z1, VoxelGrid.AIR) # south gate
	# Stores in rows: crates (timber) and sacks of grain (sandbag material).
	for row in 2:
		for k in 6:
			var x := 116 + k * 12
			var z := 10 + row * 14
			if hash8(k, row, 9) < 60:
				continue
			var mat: int = m["timber"] if (k + row) % 2 == 0 else m["sandbag"]
			var hgt := 1 + (hash8(k, row, 4) % 3)
			g.fill_box(x, GROUND, z, x + 3, GROUND + hgt, z + 2, mat)


## The House's south-west redoubt, still being built when the attack came:
## north and east hedges done, west half done, south side little more than
## piles of cut scrub. A sandbag parapet is started inside.
func _redoubt() -> void:
	var thorn: int = m["thorn"]
	var bag: int = m["sandbag"]
	var x0 := 44
	var x1 := 96
	var z0 := 84
	var z1 := 136
	g.fill_box(x0, GROUND, z0, x1, GROUND + 2, z0 + 1, thorn)          # north
	g.fill_box(x1 - 1, GROUND, z0, x1, GROUND + 2, z1, thorn)          # east
	g.fill_box(x0, GROUND, z0, x0 + 1, GROUND + 2, z0 + 30, thorn)     # west, done part
	g.fill_box(x0, GROUND, z0 + 12, x0 + 1, GROUND + 2, z0 + 15, VoxelGrid.AIR)   # west gap
	for k in 5:                                                           # west, piles
		var z := z0 + 34 + k * 4
		g.fill_box(x0 - (k % 2), GROUND, z, x0 + 1, GROUND, z + 1, thorn)
	for k in 9:                                                           # south, piles
		var x := x0 + 2 + k * 6
		if k % 3 == 1:
			continue
		g.fill_box(x, GROUND, z1 - 1, x + 2, GROUND + (k % 2), z1, thorn)
	g.fill_box(x1 - 14, GROUND, z1 - 1, x1, GROUND + 2, z1, thorn)     # south, a finished stretch
	g.fill_box(x0 + 3, GROUND, z0 + 3, x0 + 14, GROUND + 1, z0 + 3, bag)   # parapet NW
	g.fill_box(x0 + 3, GROUND, z0 + 3, x0 + 3, GROUND + 1, z0 + 22, bag)
	g.fill_box(x0 + 20, GROUND, z1 - 6, x0 + 34, GROUND + 1, z1 - 6, bag)  # parapet S, started
	# Bush cut and dragged in, waiting to be stacked.
	for p in [[30, 100], [34, 118], [26, 126], [70, 146], [84, 150], [56, 144]]:
		g.fill_box(p[0], GROUND, p[1], p[0] + 3, GROUND, p[1] + 2, thorn)


## Transport (alternate history: horses, horse-drawn wagons and one rare
## two-ton truck instead of the real camel train). Trucks are scarce and soft
## sand and scrub suit wagons better, so the camp has three wagons and one
## truck. A truck is 2 m wide, 5.5 m long, 2.5 m high:
## a sheet iron cab and bonnet over a cast iron engine block, a timber cargo
## bed loaded with crates and sacks, cast iron axles. Most of it stops pistol
## rounds only; the engine block and the load stop rifle rounds.
## facing: 0 = bonnet to the north, 1 = bonnet to the east.
func _trucks() -> void:
	_wagon(120, 46, 1)
	_wagon(150, 40, 0)
	_wagon(168, 52, 1)
	_truck(100, 108, 0)       # the one truck, parked just east of the House's redoubt


## A freight wagon: 2 m wide, 4 m long, timber body and wheels with iron
## tyres and axles, loaded with crates and sacks to about 1.5 m.
func _wagon(x0: int, z0: int, facing: int) -> void:
	var wood: int = m["timber"]
	var cast: int = m["cast_iron"]
	var y := GROUND
	for along in 8:
		for across in 4:
			var cells: Array = []
			if (along == 1 or along == 6) and (across == 0 or across == 3):
				cells.append([y, cast])                     # wheel and axle
			cells.append([y + 1, wood])                     # wagon bed
			if across in [0, 3] or along in [0, 7]:
				cells.append([y + 2, wood])                 # sides
			elif (along * 3 + across) % 4 != 0:
				cells.append([y + 2, m["sandbag"] if along % 2 == 0 else wood])   # load
			for c in cells:
				var x := x0 + across if facing == 0 else x0 + along
				var z := z0 + along if facing == 0 else z0 + across
				g.set_mat(x, c[0], z, c[1])


func _truck(x0: int, z0: int, facing: int) -> void:
	# Built in local (across, along) coordinates: across 0..3, along 0..10, bonnet at along 0.
	var iron: int = m["sheet_iron"]
	var cast: int = m["cast_iron"]
	var wood: int = m["timber"]
	var y := GROUND
	for along in 11:
		for across in 4:
			var cells: Array = []
			if along == 1 or along == 8:
				if across == 0 or across == 3:
					cells.append([y, cast])                 # wheels
			if along <= 2:
				cells.append([y + 1, cast if across in [1, 2] else iron])   # engine in the bonnet
				cells.append([y + 2, iron])
			elif along <= 4:
				cells.append([y + 1, iron])                 # cab
				cells.append([y + 2, iron if across in [0, 3] or along == 4 else 0])
				cells.append([y + 3, iron])                 # cab roof
			else:
				cells.append([y + 1, wood])                 # cargo bed
				if across in [0, 3] or along == 10:
					cells.append([y + 2, wood])             # bed sides
				elif (along + across) % 3 != 0:
					cells.append([y + 2, m["sandbag"] if along % 2 == 0 else wood])   # load
					if along % 3 == 0:
						cells.append([y + 3, wood])
			for c in cells:
				if c[1] == 0:
					continue
				var x := x0 + across if facing == 0 else x0 + along
				var z := z0 + along if facing == 0 else z0 + across
				g.set_mat(x, c[0], z, c[1])


func _rocks() -> void:
	for p in [[120, 120], [140, 100], [70, 40], [160, 140], [30, 70]]:
		g.fill_box(p[0], GROUND, p[1], p[0] + 2, GROUND + 1, p[1] + 1, m["stone"])
