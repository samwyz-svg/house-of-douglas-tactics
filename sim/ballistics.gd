## Bullets and lines of sight traced through the voxel grid, plus hits on
## figures (upright cylinders). Simulation code, no scene tree.
## Energy rule (combat doc): each solid voxel entered takes its material's
## resistance off the bullet's energy; a body takes BODY_RESISTANCE.
class_name Ballistics
extends RefCounted

const BODY_RESISTANCE := 60       # assumed: Lee-Enfield (100) passes through one man
const SIGHT_BLOCK_RESISTANCE := 20  # thorn hedges (3) can be seen through

var g: VoxelGrid
var voxel_m := 0.5
var resistance: PackedInt32Array
var no_bullet_damage: PackedByteArray   # materials bullets cannot chip (earth)
var blocks_sight: PackedByteArray


func _init(grid: VoxelGrid, data: GameData) -> void:
	g = grid
	voxel_m = float(data.rule("voxel_size_mm")) / 1000.0
	resistance.resize(data.materials.size())
	no_bullet_damage.resize(data.materials.size())
	blocks_sight.resize(data.materials.size())
	for m in data.materials:
		resistance[int(m["id"])] = int(m["resistance"])
		no_bullet_damage[int(m["id"])] = 1 if m["key"] == "earth" else 0
		blocks_sight[int(m["id"])] = 1 if (int(m["resistance"]) >= SIGHT_BLOCK_RESISTANCE or bool(m.get("blocks_sight", false))) else 0


## Distance along the unit ray (o, d) to where it enters an upright cylinder
## standing on base, or -1.
static func cylinder_hit(o: Vector3, d: Vector3, base: Vector3, radius: float, height: float) -> float:
	var ox := o.x - base.x
	var oz := o.z - base.z
	var a := d.x * d.x + d.z * d.z
	if a < 1e-9:
		return -1.0
	var b := 2.0 * (ox * d.x + oz * d.z)
	var c := ox * ox + oz * oz - radius * radius
	var disc := b * b - 4.0 * a * c
	if disc < 0.0:
		return -1.0
	var sq := sqrt(disc)
	var t0 := (-b - sq) / (2.0 * a)
	var t1 := (-b + sq) / (2.0 * a)
	if t1 < 0.0:
		return -1.0
	t0 = maxf(t0, 0.0)
	var y0 := o.y + d.y * t0 - base.y
	var y1 := o.y + d.y * t1 - base.y
	if (y0 < 0.0 and y1 < 0.0) or (y0 > height and y1 > height):
		return -1.0
	if y0 >= 0.0 and y0 <= height:
		return t0
	var cap := height if y0 > height else 0.0
	return (cap - (o.y - base.y)) / d.y


## Traces one bullet. bodies: Array of [id, base: Vector3, radius, height].
## Returns {end: Vector3, hits: [[id, energy_on_arrival]], voxels: [Vector3i destroyed],
## energy_left: int}. With apply = false nothing is damaged (used for hit chance).
func trace(origin: Vector3, dir: Vector3, energy: int, max_m: float, bodies: Array, apply: bool) -> Dictionary:
	var d := dir.normalized()
	var body_hits: Array = []
	for b in bodies:
		var t := cylinder_hit(origin, d, b[1], b[2], b[3])
		if t >= 0.0 and t <= max_m:
			body_hits.append([t, b[0]])
	body_hits.sort_custom(func(x, y): return x[0] < y[0])
	var hits: Array = []
	var destroyed: Array = []
	var bi := 0
	# Voxel walk (Amanatides and Woo) in voxel units.
	var o := origin / voxel_m
	var p := Vector3i(floori(o.x), floori(o.y), floori(o.z))
	var step := Vector3i(int(signf(d.x)), int(signf(d.y)), int(signf(d.z)))
	var t_max := Vector3.ZERO
	var t_delta := Vector3.ZERO
	for i in 3:
		if d[i] == 0.0:
			t_max[i] = INF
			t_delta[i] = INF
		else:
			t_max[i] = (float(p[i] + (1 if d[i] > 0 else 0)) - o[i]) / d[i]
			t_delta[i] = absf(1.0 / d[i])
	var t_enter := 0.0     # in metres
	var max_t := max_m
	while t_enter <= max_t:
		while bi < body_hits.size() and body_hits[bi][0] <= t_enter:
			hits.append([body_hits[bi][1], energy])
			energy -= BODY_RESISTANCE
			bi += 1
			if energy <= 0:
				return {"end": origin + d * body_hits[bi - 1][0], "hits": hits, "voxels": destroyed, "energy_left": 0}
		if not g.in_bounds(p.x, p.y, p.z):
			if p.y < 0 or p.y >= g.sy + 8:
				break
		else:
			var m: int = g.mat[g.idx(p.x, p.y, p.z)]
			if m != VoxelGrid.AIR:
				var r: int = resistance[m]
				var absorbed := mini(r, energy)
				energy -= absorbed
				if apply and no_bullet_damage[m] == 0:
					if g.damage(p.x, p.y, p.z, maxi(1, absorbed / 2)):
						destroyed.append(p)
				if energy <= 0:
					return {"end": origin + d * t_enter, "hits": hits, "voxels": destroyed, "energy_left": 0}
		var axis := 0
		if t_max.y < t_max[axis]:
			axis = 1
		if t_max.z < t_max[axis]:
			axis = 2
		t_enter = t_max[axis] * voxel_m
		t_max[axis] += t_delta[axis]
		p[axis] += step[axis]
	while bi < body_hits.size():
		hits.append([body_hits[bi][1], energy])
		energy -= BODY_RESISTANCE
		bi += 1
		if energy <= 0:
			return {"end": origin + d * body_hits[bi - 1][0], "hits": hits, "voxels": destroyed, "energy_left": 0}
	return {"end": origin + d * minf(max_t, t_enter), "hits": hits, "voxels": destroyed, "energy_left": energy}


## True if nothing that blocks sight lies between a and b.
func clear_line(a: Vector3, b: Vector3) -> bool:
	var v := b - a
	var length := v.length()
	if length < 0.01:
		return true
	var d := v / length
	var o := a / voxel_m
	var p := Vector3i(floori(o.x), floori(o.y), floori(o.z))
	var step := Vector3i(int(signf(d.x)), int(signf(d.y)), int(signf(d.z)))
	var t_max := Vector3.ZERO
	var t_delta := Vector3.ZERO
	for i in 3:
		if d[i] == 0.0:
			t_max[i] = INF
			t_delta[i] = INF
		else:
			t_max[i] = (float(p[i] + (1 if d[i] > 0 else 0)) - o[i]) / d[i]
			t_delta[i] = absf(1.0 / d[i])
	var t := 0.0
	var max_t := length / voxel_m
	while t < max_t:
		if g.in_bounds(p.x, p.y, p.z):
			if blocks_sight[g.mat[g.idx(p.x, p.y, p.z)]] == 1:
				return false
		var axis := 0
		if t_max.y < t_max[axis]:
			axis = 1
		if t_max.z < t_max[axis]:
			axis = 2
		t = t_max[axis]
		t_max[axis] += t_delta[axis]
		p[axis] += step[axis]
	return true
