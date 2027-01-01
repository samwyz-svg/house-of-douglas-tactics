## Dogs in the camp and round the houses (RegionMap._dogs picks the spots). Presentation only:
## nobody shoots at them, they stop no bullet, and they block no one. The rigged ones sit, stand
## about, wag, take short walks and now and then race about; the others lie or sit where they are.
class_name Dogs
extends Node3D

## Model, scale (model metres to game metres), and its moves.
## The rigged models are 0.75 high to the ears with their feet at 0, but for the maremma (1.6 high,
## feet that far below 0: the third number); the lying and sitting ones are in their own units.
const KINDS := {
	"village_dog": [0.90, ["idle", "sit", "walk"]],
	"collie": [0.92, ["idle", "sit", "wag", "walk", "run"]],
	"pup": [0.58, ["idle", "sit", "wag", "walk", "run"]],
	"labrador": [0.60, []],
	"bernese": [0.47, []],
	"maremma": [0.50, ["idle", "sit", "wag", "walk", "run"], 0.785],
}
const WALK_M_S := 0.9
const RUN_M_S := 3.0
const ROAM_M := 2.5                    # how far a dog strays from its spot, twice that at a run

## Says whether a man stands near a point (Vector3) -> bool. Without it dogs ask nobody.
var busy: Callable
var props: Array[Rect2] = []           # sacks, boxes and the like on the ground, in metres
var _grid: VoxelGrid
var _earth := 1
var _vm := 0.5
var _rng := RandomNumberGenerator.new()
var _dogs: Array = []                  # {node, anim, home, left, to, moves, walking, legs}


func build(list: Array, grid: VoxelGrid, earth: int, voxel_m: float) -> void:
	_grid = grid
	_earth = earth
	_vm = voxel_m
	_rng.seed = 1885 + list.size()
	for d in list:
		var kind: String = d["kind"]
		var scene: PackedScene = load("res://art/dogs/%s.glb" % kind)
		if scene == null:
			continue
		var node := Node3D.new()
		node.name = kind
		add_child(node)
		var model: Node3D = scene.instantiate()
		node.add_child(model)
		node.scale = Vector3.ONE * KINDS[kind][0]
		var at := Vector3(d["at"].x + 0.5, (d["floor"] + 1) * _vm, d["at"].y + 0.5)
		node.rotation.y = _rng.randf() * TAU
		var moves: Array = KINDS[kind][1]
		var anim: AnimationPlayer = model.get_node_or_null("AnimationPlayer")
		if moves.is_empty() or anim == null:
			model.position.y = -_lowest(model)
		elif KINDS[kind].size() > 2:
			model.position.y = KINDS[kind][2]
		node.position = at
		if moves.is_empty() or anim == null:
			props.append(Rect2(at.x - 0.45, at.z - 0.45, 0.9, 0.9))      # the others step round it
			continue
		for m in moves:
			anim.get_animation(m).loop_mode = Animation.LOOP_LINEAR
		var dog := {"node": node, "anim": anim, "home": at, "left": 0.0, "to": at, "moves": moves, "walking": false, "legs": 0}
		_dogs.append(dog)
		_rest(dog)
		anim.seek(_rng.randf() * 2.0, true)


func _process(delta: float) -> void:
	for d in _dogs:
		if d["walking"]:
			var node: Node3D = d["node"]
			var way: Vector3 = d["to"] - node.position
			var running: bool = d["legs"] > 0
			if way.length() < 0.08:
				d["legs"] -= 1
				if d["legs"] <= 0 or not _set_off(d):
					_rest(d)
				continue
			node.rotation.y = lerp_angle(node.rotation.y, atan2(way.x, way.z), minf(1.0, delta * (10.0 if running else 6.0)))
			node.position += way.normalized() * minf(way.length(), (RUN_M_S if running else WALK_M_S) * delta)
			continue
		d["left"] -= delta
		if d["left"] <= 0.0 or (busy.is_valid() and busy.call(d["node"].position)):
			d["legs"] = _rng.randi_range(4, 7) if d["moves"].has("run") and _rng.randf() < 0.45 else 0
			if _set_off(d):
				continue
			if d["left"] <= 0.0:
				_rest(d)


func _rest(d: Dictionary) -> void:
	d["walking"] = false
	d["legs"] = 0
	var moves: Array = d["moves"].filter(func(m): return m != "walk" and m != "run")
	(d["anim"] as AnimationPlayer).play(moves[_rng.randi() % moves.size()], 0.35)
	d["left"] = _rng.randf_range(5.0, 14.0)


## Starts for a free spot near home, at a run while it has legs of one left, if one turns up in a few tries.
func _set_off(d: Dictionary) -> bool:
	var from: Vector3 = d["node"].position
	var running: bool = d["legs"] > 0
	var roam := ROAM_M * (2.0 if running else 1.0)
	for i in (12 if running else 4):
		var to: Vector3 = d["home"] + Vector3(_rng.randf_range(-roam, roam), 0, _rng.randf_range(-roam, roam))
		if from.distance_to(to) < (2.0 if running else 1.0) or not _clear(from, to):
			continue
		d["to"] = to
		d["walking"] = true
		(d["anim"] as AnimationPlayer).play("run" if running else "walk", 0.25)
		return true
	return false


## Level bare earth all the way, with nobody and nothing standing there.
func _clear(from: Vector3, to: Vector3) -> bool:
	var a := Vector2(from.x, from.z)
	var b := Vector2(to.x, to.z)
	var near := Rect2(a, Vector2.ZERO).expand(b).grow(0.3)
	var in_the_way := props.filter(func(r): return r.intersects(near) and not r.grow(0.3).has_point(a))
	var steps := ceili(from.distance_to(to) / 0.3)
	for k in range(1, steps + 1):
		var p := from.lerp(to, float(k) / steps)
		for side in [Vector3(0.25, 0, 0.25), Vector3(-0.25, 0, 0.25), Vector3(0.25, 0, -0.25), Vector3(-0.25, 0, -0.25)]:
			var x := floori((p.x + side.x) / _vm)
			var z := floori((p.z + side.z) / _vm)
			var top := _grid.column_top(x, z)
			if top < 0 or _grid.get_mat(x, top, z) != _earth or absf((top + 1) * _vm - from.y) > 0.01:
				return false
		if in_the_way.any(func(r): return r.grow(0.3).has_point(Vector2(p.x, p.z))):
			return false
		if k * 0.3 > 0.9 and busy.is_valid() and busy.call(p):
			return false
	return true


static func _lowest(node: Node3D) -> float:
	var low := INF
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		low = minf(low, (mi.transform * mi.mesh.get_aabb()).position.y)
	return low if low < INF else 0.0
