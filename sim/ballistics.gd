## Bullets and lines of sight traced through the voxel grid, plus hits on the
## parts of a figure. Simulation code, no scene tree.
## Energy rule (combat doc): each solid voxel entered takes its material's
## resistance off the bullet's energy; a man takes what the part of him that is
## hit stops (body_parts in rules.json), and his shield what the shield stops.
class_name Ballistics
extends RefCounted

const SIGHT_BLOCK_RESISTANCE := 20  # thorn hedges (3) can be seen through

## What there is to hit of a figure, as a flat outline turned to face the shot:
## [part, from, to (shares of his height), half its width in metres]. The first that
## fits is hit. Widths are for a single man; a team is wider in proportion.
## Lying down he is seen from the front, his legs behind him.
const MAN_RADIUS := 0.3
const RIDER_RADIUS := 0.6
const OUTLINES := {
	"stand": [["head", 0.85, 1.0, 0.13], ["body", 0.47, 0.85, 0.23], ["arm", 0.45, 0.83, 0.31], ["leg", 0.0, 0.47, 0.22]],
	"kneel": [["head", 0.79, 1.0, 0.13], ["body", 0.32, 0.86, 0.2], ["arm", 0.3, 0.82, 0.27], ["leg", 0.0, 0.32, 0.22]],
	"prone": [["head", 0.45, 1.0, 0.13], ["body", 0.0, 0.75, 0.25], ["arm", 0.0, 0.7, 0.36]],
	"rider": [["head", 0.9, 1.0, 0.13], ["body", 0.62, 0.9, 0.25], ["arm", 0.6, 0.87, 0.36], ["horse", 0.0, 0.63, 0.6]],
	"beast": [["body", 0.0, 1.0, 0.5]],
}
const MAX_LEGS := 24                # turns one bullet can take
const SHIELD_AT := {"stand": 0.66, "kneel": 0.6}   # its middle, as a share of his height

var g: VoxelGrid
var parts: Dictionary              # body_parts in rules.json
var voxel_m := 0.5
var resistance: PackedInt32Array
var bored: PackedByteArray           # materials a hard dart goes through more easily
var hardness_deg: PackedFloat32Array    # below this angle to its face a real bullet skips off it
var no_bullet_damage: PackedByteArray   # materials bullets cannot chip (earth, rock in a mine)
var blocks_sight: PackedByteArray


func _init(grid: VoxelGrid, data: GameData) -> void:
	g = grid
	parts = data.rule("body_parts")
	voxel_m = float(data.rule("voxel_size_mm")) / 1000.0
	resistance.resize(data.materials.size())
	bored.resize(data.materials.size())
	hardness_deg.resize(data.materials.size())
	no_bullet_damage.resize(data.materials.size())
	blocks_sight.resize(data.materials.size())
	for m in data.materials:
		resistance[int(m["id"])] = int(m["resistance"])
		bored[int(m["id"])] = 1 if bool(m.get("bored", false)) else 0
		hardness_deg[int(m["id"])] = float(m.get("hardness_deg", 0))
		no_bullet_damage[int(m["id"])] = 1 if m["key"] == "earth" or m.get("no_bullet_damage", false) else 0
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


## Where the unit ray (o, d) hits a figure: [distance, part, behind his shield?], or [].
## body: as for trace(). A shield covers only the side he faces.
static func part_hit(o: Vector3, d: Vector3, body: Array) -> Array:
	var base: Vector3 = body[1]
	var flat := d.x * d.x + d.z * d.z
	if flat < 1e-9:
		return []
	var t := ((base.x - o.x) * d.x + (base.z - o.z) * d.z) / flat      # where it passes closest to his middle
	if t < 0.0:
		return []
	var up := (o.y + d.y * t - base.y) / float(body[3])
	if up < 0.0 or up > 1.0:
		return []
	var aside := Vector2(o.x + d.x * t - base.x, o.z + d.z * t - base.z).length()
	var shape: String = body[4] if body.size() > 4 else "stand"
	var wide: float = body[2] / (RIDER_RADIUS if shape == "rider" else (0.5 if shape == "beast" else MAN_RADIUS))
	for p in OUTLINES[shape]:
		if up >= p[1] and up <= p[2] and aside <= p[3] * wide:
			return [t, p[0], body.size() > 6 and _shielded(d, up, aside, float(body[3]), shape, body[5], body[6])]
	return []


static func _shielded(d: Vector3, up: float, aside: float, height: float, shape: String, facing: Vector2, shield: Dictionary) -> bool:
	if shield.is_empty() or not SHIELD_AT.has(shape):
		return false
	if facing != Vector2.ZERO and absf(facing.angle_to(-Vector2(d.x, d.z))) > deg_to_rad(float(shield["arc_deg"])):
		return false
	return Vector2(aside, (up - SHIELD_AT[shape]) * height).length() <= float(shield["radius_m"])


## Traces one bullet. bodies: Array of [id, base: Vector3, radius, height], and if known
## the outline (a key of OUTLINES), the way he faces (Vector2, zero = toward the shot) and
## his shield (an entry of data/armour, or empty).
## Returns {end: Vector3, hits: [[id, energy, part, share]], voxels: [Vector3i destroyed],
## energy_left: int}. energy = what is left when it reaches him, share = how much of it got
## through his shield (1.0 without one). part is "shield" if that stopped it. With apply = false nothing is damaged (used for hit chance).
## bore_pct: how much of the usual energy it loses in a wall that can be bored.
func trace(origin: Vector3, dir: Vector3, energy: int, max_m: float, bodies: Array, apply: bool, bore_pct := 100) -> Dictionary:
	var d := dir.normalized()
	var body_hits: Array = []
	for b in bodies:
		var hit := part_hit(origin, d, b)
		if not hit.is_empty() and hit[0] <= max_m:
			body_hits.append([hit[0], b[0], hit[1], int(b[6]["resistance"]) if hit[2] else 0])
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
			energy = _strike(body_hits[bi], energy, hits)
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
				energy -= mini(r * bore_pct / 100, energy) if bored[m] == 1 else absorbed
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
		energy = _strike(body_hits[bi], energy, hits)
		bi += 1
		if energy <= 0:
			return {"end": origin + d * body_hits[bi - 1][0], "hits": hits, "voxels": destroyed, "energy_left": 0}
	return {"end": origin + d * minf(max_t, t_enter), "hits": hits, "voxels": destroyed, "energy_left": energy}


## One bullet as it would really fly (data/realism.json): it slows with distance, skips off
## hard faces it meets at a shallow angle, and is turned aside by what it goes through.
## As trace(), and "path": every point from the muzzle to where it ends, and "skipped": whom
## it hit after skipping off something. half_m: metres in
## which it loses half its energy. The same rng always gives the same flight.
func trace_real(origin: Vector3, dir: Vector3, energy: int, max_m: float, bodies: Array, apply: bool, rng: SimRng, rule: Dictionary, half_m: float, bore_pct := 100) -> Dictionary:
	var out := {"end": origin, "hits": [], "voxels": [], "energy_left": 0, "path": [origin], "skipped": []}
	var left := float(energy)
	var at := origin
	var d := dir.normalized()
	var gone := 0.0                         # metres flown
	var struck := {}
	var glanced := false
	var inside := Vector3i(-1, -1, -1)      # the voxel it has just paid for and is flying out of
	for leg in MAX_LEGS:
		var stop := _leg(at, d, max_m - gone, inside)
		var body_hits: Array = []
		for b in bodies:
			if struck.has(b[0]):
				continue
			var hit := part_hit(at, d, b)
			if not hit.is_empty() and hit[0] <= stop["far"]:
				body_hits.append([hit[0], b[0], hit[1], int(b[6]["resistance"]) if hit[2] else 0])
		body_hits.sort_custom(func(x, y): return x[0] < y[0])
		for h in body_hits:
			struck[h[1]] = true
			if glanced:
				out["skipped"].append(h[1])
			var here := left * pow(0.5, h[0] / half_m)
			var after := _strike(h, maxi(1, int(here)), out["hits"])
			if after <= 0:
				out["end"] = at + d * h[0]
				out["path"].append(out["end"])
				return out
			left = after / pow(0.5, h[0] / half_m)
		at += d * stop["far"]
		gone += stop["far"]
		left *= pow(0.5, stop["far"] / half_m)
		out["path"].append(at)
		out["end"] = at
		if not stop.has("voxel"):
			out["energy_left"] = int(left)
			return out
		var p: Vector3i = stop["voxel"]
		var m: int = g.mat[g.idx(p.x, p.y, p.z)]
		var face: Vector3 = stop["face"]
		var angle := rad_to_deg(asin(clampf(-d.dot(face), 0.0, 1.0)))
		if face != Vector3.ZERO and angle < hardness_deg[m]:
			left *= float(rule["glance_keep_pct"]) / 100.0 * (1.0 - 0.5 * angle / hardness_deg[m])
			if left < float(rule["glance_min_energy"]):
				return out
			d = _askew(d.bounce(face), float(rule["glance_scatter_deg"]), rng)
			if d.dot(face) < 0.02:          # never back into the face it came off
				d = (d + face * (0.02 - d.dot(face))).normalized()
			at += face * 0.002
			glanced = true
			inside = Vector3i(-1, -1, -1)
			continue
		var hurt := minf(resistance[m], left)          # what the wall takes
		var absorbed := minf(resistance[m] * (bore_pct / 100.0 if bored[m] == 1 else 1.0), left)
		if apply and no_bullet_damage[m] == 0 and g.damage(p.x, p.y, p.z, maxi(1, int(hurt) / 2)):
			out["voxels"].append(p)
		d = _askew(d, float(rule["turn_deg"]) * absorbed / left, rng)
		left -= absorbed
		if left < 1.0:
			return out
		if face != Vector3.ZERO and d.dot(face) > -0.02:
			d = (d - face * (d.dot(face) + 0.02)).normalized()
		at += d * 0.001
		inside = p
	return out


## How far a straight flight goes before it enters something solid: {far, voxel, face}, or
## only {far} if nothing stops it. skip: a voxel that does not count.
func _leg(from: Vector3, d: Vector3, max_far: float, skip: Vector3i) -> Dictionary:
	var o := from / voxel_m
	var p := Vector3i(floori(o.x), floori(o.y), floori(o.z))
	var step := Vector3i(int(signf(d.x)), int(signf(d.y)), int(signf(d.z)))
	var t_max := Vector3(INF, INF, INF)
	var t_delta := Vector3(INF, INF, INF)
	for i in 3:
		if d[i] != 0.0:
			t_max[i] = (float(p[i] + (1 if d[i] > 0 else 0)) - o[i]) / d[i]
			t_delta[i] = absf(1.0 / d[i])
	var t := 0.0
	var face := Vector3.ZERO
	while t <= max_far:
		if not g.in_bounds(p.x, p.y, p.z):
			if p.y < 0 or p.y >= g.sy + 8:
				return {"far": t}
		elif p != skip and g.mat[g.idx(p.x, p.y, p.z)] != VoxelGrid.AIR:
			return {"far": t, "voxel": p, "face": face}
		var axis := 0
		if t_max.y < t_max[axis]:
			axis = 1
		if t_max.z < t_max[axis]:
			axis = 2
		t = t_max[axis] * voxel_m
		t_max[axis] += t_delta[axis]
		p[axis] += step[axis]
		face = Vector3.ZERO
		face[axis] = -step[axis]
	return {"far": maxf(0.0, max_far)}


## d, turned by up to this many degrees any way.
static func _askew(d: Vector3, most_deg: float, rng: SimRng) -> Vector3:
	var side := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var by := tan(deg_to_rad(most_deg * rng.range_int(1000) / 1000.0))
	return (d + side.rotated(d, rng.range_int(3600) / 3600.0 * TAU) * by).normalized()


## Notes what a bullet does to one figure and returns the energy it goes on with.
func _strike(hit: Array, energy: int, hits: Array) -> int:
	var left: int = energy - hit[3]
	if left <= 0:
		hits.append([hit[1], 0, "shield", 0.0])
		return 0
	hits.append([hit[1], left, hit[2], float(left) / energy])
	return left - int(parts[hit[2]]["stops"])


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
