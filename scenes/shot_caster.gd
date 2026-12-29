## Resolves free-aim rounds with Godot's ShapeCast3D: a small sphere is swept
## from the muzzle along the line of fire and every body capsule it meets is
## reported in order. After each body the round loses energy and the sweep
## continues past it (over-penetration), so one round can hit several men in a
## crowded mob. Walls are not physics bodies: the Battle sim's voxel trace says
## how far the round gets and with how much energy, and the sweep is cut there.
##
## Note: physics results are not guaranteed identical on every machine, so House
## shots resolved here can differ slightly between PCs (Samuel's choice,
## 2026-12-27). Enemy volleys stay in the deterministic sim.
class_name ShotCaster
extends Node3D

const BODY_LAYER := 2              # collision layer bit for unit body capsules
const MAX_BODIES := 6              # bodies one round can pass through

var _cast: ShapeCast3D
var _sphere: SphereShape3D


func _ready() -> void:
	_sphere = SphereShape3D.new()
	_cast = ShapeCast3D.new()
	_cast.enabled = false
	_cast.shape = _sphere
	_cast.collision_mask = BODY_LAYER
	_cast.collide_with_bodies = true
	_cast.collide_with_areas = false
	_cast.max_results = 8
	add_child(_cast)


## Sweeps one round. Returns the bodies it hits in order along the line:
## [{body, point, energy}] where energy is what the round carries on reaching
## that body. `exclude` holds the shooter's own bodies.
func sweep(origin: Vector3, aim: Vector3, length: float, radius: float, energy: int,
		body_cost: int, exclude: Array = []) -> Array:
	var hits: Array = []
	var dir := (aim - origin).normalized()
	if dir == Vector3.ZERO or length <= 0.0 or energy <= 0:
		return hits
	_sphere.radius = radius
	_cast.global_transform = Transform3D(Basis(), origin)
	_cast.target_position = dir * length
	_cast.clear_exceptions()
	for b in exclude:
		_cast.add_exception(b)
	var e := energy
	for _pass in MAX_BODIES:
		_cast.force_shapecast_update()
		if not _cast.is_colliding():
			break
		# All colliders touching at the first contact, nearest first.
		var found: Array = []
		for i in _cast.get_collision_count():
			var obj := _cast.get_collider(i)
			if obj == null:
				continue
			var pt := _cast.get_collision_point(i)
			found.append([(pt - origin).dot(dir), obj, pt])
		found.sort_custom(func(x, y): return x[0] < y[0])
		var any := false
		for f in found:
			var obj: Object = f[1]
			if exclude.has(obj) or _already(hits, obj):
				continue
			if e <= 0:
				break
			hits.append({"body": obj, "point": f[2], "energy": e})
			e -= body_cost
			_cast.add_exception(obj)
			any = true
		if not any or e <= 0:
			break
	return hits


func _already(hits: Array, obj: Object) -> bool:
	for h in hits:
		if h["body"] == obj:
			return true
	return false


## Hit zone from where the round meets a body capsule standing on its floor.
static func zone_for(body: Node3D, point: Vector3) -> String:
	var local_y := point.y - body.global_position.y      # capsule centre is 0.85 m up
	if local_y > 0.55:
		return "head"
	if local_y < -0.15:
		return "legs"
	return "torso"


## A random point in the spread circle around `aim`, in the plane facing the
## shooter. Uniform over the disc, so about half the rounds fall in 0.7 x radius.
static func spread_point(origin: Vector3, aim: Vector3, radius: float, rng: SimRng) -> Vector3:
	var dir := (aim - origin).normalized()
	var side := dir.cross(Vector3.UP)
	if side.length() < 0.01:
		side = Vector3.RIGHT
	side = side.normalized()
	var up := side.cross(dir).normalized()
	var r := radius * sqrt(float(rng.range_int(10000)) / 10000.0)
	var a := TAU * float(rng.range_int(10000)) / 10000.0
	return aim + (side * cos(a) + up * sin(a)) * r
