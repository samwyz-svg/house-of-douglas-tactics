## One soldier, rider or horse on the battlefield: a rigged prototype model,
## the weapon in his right hand, and Idle / Walk / Run clips.
## Presentation only: the battle scene moves the node; this picks the clip,
## turns the figure to face where it is going, and shows hits and deaths.
##
## Models face +Z once placed here. Characters are Meshy prototypes (see
## art/CREDITS.md); clip speeds below were measured from the clips' foot travel.
class_name UnitFigure
extends Node3D

const MODELS := {
	"house_rifleman": "res://art/units/house_rifleman.glb",
	"house_officer": "res://art/units/house_officer.glb",
	"enemy_spear": "res://art/units/enemy_spear.glb",
	"enemy_rifle": "res://art/units/enemy_rifle.glb",
	"enemy_rider": "res://art/units/enemy_rider.glb",
	"horse": "res://art/units/enemy_horse.glb",
}

## Weapon model per weapon key. House weapons have no models yet, so the
## House carries stand-in rifles (see docs/art/characters.md, asset gaps).
const WEAPON_MODELS := {
	"remington_rolling_block": "remington_rolling_block",
	"martini_henry": "martini_henry",
	"spear": "spear_thrusting",
	"throwing_spear": "spear_throwing",
	"sword": "kaskara",
	"express_mk1": "martini_henry",
	"express_mk3": "martini_henry",
	"express_lmg": "remington_rolling_block",
	"spats_25a": "remington_rolling_block",
	"dsl_cx": "martini_henry",
	"lee_enfield": "martini_henry",
	"muzzle_loader": "remington_rolling_block",
}

## How each weapon sits in the right hand, in the figure's own space at the
## first frame of Idle (x = figure's left, y = up, z = forward):
## grip = point on the weapon model held in the hand (model space),
## fwd = where the weapon's "front" axis points, front = that axis in the model.
const HOLDS := {
	# Rifles: muzzle is model -X, sights +Y. Carried at the trail, muzzle forward and a little down.
	"rifle": {"grip": Vector3(0.02, -0.02, 0.0), "front": Vector3(-1, 0, 0), "up": Vector3(0, 1, 0), "fwd": Vector3(0, -0.12, 1), "upv": Vector3(0, 1, 0)},
	# Spears: blade is model +Y. Held upright, leaning forward, butt near the ground.
	"spear_thrusting": {"grip": Vector3(0, -0.62, 0), "front": Vector3(0, 1, 0), "up": Vector3(0, 0, 1), "fwd": Vector3(0, 1, 0.22), "upv": Vector3(0, 0, 1)},
	"spear_throwing": {"grip": Vector3(0, -0.05, 0), "front": Vector3(0, 1, 0), "up": Vector3(0, 0, 1), "fwd": Vector3(0, 1, 0.35), "upv": Vector3(0, 0, 1)},
	# Kaskara: hilt is model +X (grip near x = 0.4), blade -X. Point forward and down.
	"kaskara": {"grip": Vector3(0.4, 0, 0), "front": Vector3(-1, 0, 0), "up": Vector3(0, 1, 0), "fwd": Vector3(0, -0.8, 1), "upv": Vector3(0, 1, 0)},
}

const WALK_SPEED := 1.42   # m/s the Walk clip covers at speed 1 (measured)
const RUN_SPEED := 2.6     # m/s for Run
const CROUCH_DROP := 0.34
const SEAT := Vector3(0, 1.47, -0.08)   # rider's hips on the horse (horse space, after turning it to +Z)

static var _scenes: Dictionary = {}
static var _hand_cache: Dictionary = {}

var model: Node3D
var anim: AnimationPlayer
var skel: Skeleton3D
var held: Node3D
var held_key := ""
var horse: Node3D
var _meshes: Array[MeshInstance3D] = []
var _overlay: StandardMaterial3D
var _yaw_target := 0.0
var _moving := false
var _dead := false
var _bob_t := 0.0
var _crouch: LegPose = null
var _flash_tw: Tween


static func _scene(path: String) -> PackedScene:
	if not _scenes.has(path):
		_scenes[path] = load(path)
	return _scenes[path]


## kind: a key of MODELS. mounted: put the man on a horse.
func setup(kind: String, mounted := false) -> void:
	_overlay = StandardMaterial3D.new()
	_overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_overlay.albedo_color = Color(1, 0.15, 0.1, 0.0)
	if kind == "horse" or mounted:
		horse = _scene(MODELS["horse"]).instantiate()
		horse.rotation_degrees.y = 180.0   # the horse model faces -Z
		add_child(horse)
		_collect_meshes(horse)
	if kind == "horse":
		return
	model = _scene(MODELS[kind]).instantiate()
	add_child(model)
	anim = model.get_node("AnimationPlayer")
	skel = model.find_child("Skeleton3D", true, false)
	for a in ["Idle", "Walk", "Run"]:
		anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	_collect_meshes(model)
	if mounted:
		model.position = SEAT - Vector3(0, 0.93, 0)
		skel.add_child(LegPose.new())
	anim.play("Idle")
	# Spread the idle cycles so a mob doesn't breathe in step.
	anim.seek(randf() * anim.current_animation_length, true)


func _collect_meshes(n: Node) -> void:
	if n is MeshInstance3D:
		_meshes.append(n)
	for c in n.get_children():
		_collect_meshes(c)


## Put a weapon model in the right hand (or none for an empty key).
func hold(weapon_key: String) -> void:
	var wm: String = WEAPON_MODELS.get(weapon_key, "")
	if wm == held_key or skel == null:
		return
	if held != null:
		held.get_parent().queue_free()
		held = null
	held_key = wm
	if wm == "":
		return
	var hold_kind := wm if HOLDS.has(wm) else "rifle"
	var h: Dictionary = HOLDS[hold_kind]
	var att := BoneAttachment3D.new()
	skel.add_child(att)
	att.bone_name = "RightHand"
	held = _scene("res://art/units/%s.glb" % wm).instantiate()
	att.add_child(held)
	_collect_meshes(held)
	# Wanted weapon transform in figure space: its front axis along fwd, grip in the hand.
	var hand := _idle_hand()
	var fwd: Vector3 = (h["fwd"] as Vector3).normalized()
	var upv: Vector3 = h["upv"]
	var side := upv.cross(fwd).normalized()
	upv = fwd.cross(side).normalized()
	var want := Basis(side, upv, fwd)          # columns: figure-space images of side/up/front
	var front: Vector3 = h["front"]
	var up: Vector3 = h["up"]
	var mside := up.cross(front).normalized()
	var mbasis := Basis(mside, up, front)       # weapon model's own side/up/front
	var wb := want * mbasis.inverse()
	var grip_pt := hand.origin + Vector3(0, -0.07, 0.02)   # palm, a little below the wrist
	var wanted := Transform3D(wb, grip_pt - wb * (h["grip"] as Vector3))
	# hand: figure-space transform of the hand bone; the attachment follows the
	# bone, so the weapon's offset is hand^-1 * wanted (with the armature's 0.01 scale).
	held.transform = hand.affine_inverse() * wanted


## The right hand's transform in figure (model-root) space at Idle frame 0, per model.
func _idle_hand() -> Transform3D:
	var key := model.scene_file_path
	if _hand_cache.has(key):
		return _hand_cache[key]
	# Read the pose straight from the Idle clip's first keys (the player may not
	# have posed the skeleton yet when the figure is built).
	var clip := anim.get_animation("Idle")
	var base := str(model.get_path_to(skel)) + ":"
	var chain: Array[int] = []
	var b := skel.find_bone("RightHand")
	while b >= 0:
		chain.push_front(b)
		b = skel.get_bone_parent(b)
	var pose := Transform3D()
	for bi in chain:
		var rest := skel.get_bone_rest(bi)
		var path := NodePath(base + skel.get_bone_name(bi))
		var pos := rest.origin
		var rot := rest.basis.get_rotation_quaternion()
		var tp := clip.find_track(path, Animation.TYPE_POSITION_3D)
		if tp >= 0:
			pos = clip.position_track_interpolate(tp, 0.0)
		var tr := clip.find_track(path, Animation.TYPE_ROTATION_3D)
		if tr >= 0:
			rot = clip.rotation_track_interpolate(tr, 0.0)
		pose = pose * Transform3D(Basis(rot), pos)
	# Skeleton space to model-root space (the armature carries a 0.01 scale).
	var to_model := Transform3D()
	var n: Node = skel
	while n != model:
		to_model = (n as Node3D).transform * to_model
		n = n.get_parent()
	var t := to_model * pose
	_hand_cache[key] = t
	return t


## Darken the horse's coat (0..1 brightness) so a herd isn't all one bay.
func tint_horse(v: float) -> void:
	if horse == null:
		return
	for m in horse.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		var mat := mi.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
		if mat != null:
			mat.albedo_color = Color(v, v * 0.97, v * 0.95)
			mi.set_surface_override_material(0, mat)


## Ground speed in m/s; 0 = standing.
func set_moving(speed: float) -> void:
	if _dead:
		return
	_moving = speed > 0.01
	if anim == null:
		return
	if not _moving:
		anim.play("Idle", 0.2)
		anim.speed_scale = 1.0
	elif speed < WALK_SPEED * 1.4:
		anim.play("Walk", 0.12)
		anim.speed_scale = clampf(speed / WALK_SPEED, 0.6, 1.4)
	else:
		anim.play("Run", 0.12)
		anim.speed_scale = clampf(speed / RUN_SPEED, 0.8, 4.0)


func face_dir(d: Vector3) -> void:
	if Vector2(d.x, d.z).length() < 0.01:
		return
	_yaw_target = atan2(d.x, d.z)


func face_now(d: Vector3) -> void:
	face_dir(d)
	rotation.y = _yaw_target


func _process(delta: float) -> void:
	if _dead:
		return
	rotation.y = lerp_angle(rotation.y, _yaw_target, minf(1.0, delta * 12.0))
	if horse != null:
		# The horse has no rig: a small bob while it moves.
		if _moving:
			_bob_t += delta * 9.0
			horse.position.y = absf(sin(_bob_t)) * 0.08
			horse.rotation_degrees.x = sin(_bob_t * 2.0) * 2.0
		else:
			horse.position.y = lerpf(horse.position.y, 0.0, minf(1.0, delta * 8.0))
			horse.rotation_degrees.x = 0.0
		if model != null:
			model.position.y = SEAT.y - 0.93 + horse.position.y


## Kneel behind cover (on foot only).
func set_crouch(on: bool) -> void:
	if skel == null or horse != null or on == (_crouch != null):
		return
	if on:
		_crouch = LegPose.new()
		_crouch.thigh_deg = -55.0
		_crouch.shin_deg = 100.0
		_crouch.spread_deg = 6.0
		skel.add_child(_crouch)
		model.position.y = -CROUCH_DROP
	else:
		_crouch.queue_free()
		_crouch = null
		model.position.y = 0.0


## The overlay costs a draw per mesh, so it is only on while it shows.
func _set_overlay(on: bool) -> void:
	for m in _meshes:
		m.material_overlay = _overlay if on else null


func flash() -> void:
	if _dead:
		return
	if _flash_tw != null:
		_flash_tw.kill()
	_set_overlay(true)
	_overlay.albedo_color = Color(1, 0.15, 0.1, 0.75)
	_flash_tw = create_tween()
	_flash_tw.tween_property(_overlay, "albedo_color:a", 0.0, 0.4)
	_flash_tw.tween_callback(_set_overlay.bind(false))


func die() -> void:
	_dead = true
	if _flash_tw != null:
		_flash_tw.kill()
	if anim != null:
		anim.pause()
	_set_overlay(true)
	_overlay.albedo_color = Color(0.1, 0.08, 0.06, 0.35)


## Bends the hips and knees after the clip has posed the legs: seated on a
## horse, or crouched behind cover (the clips have no crouch).
class LegPose:
	extends SkeletonModifier3D
	var thigh_deg := -62.0
	var shin_deg := 75.0
	var spread_deg := 30.0

	func _process_modification() -> void:
		var sk := get_skeleton()
		if sk == null:
			return
		for side in [["LeftUpLeg", "LeftLeg", 1.0], ["RightUpLeg", "RightLeg", -1.0]]:
			var thigh := sk.find_bone(side[0])
			var shin := sk.find_bone(side[1])
			_turn(sk, thigh, Basis().rotated(Vector3.RIGHT, deg_to_rad(thigh_deg)).rotated(Vector3.BACK, deg_to_rad(spread_deg) * side[2]))
			_turn(sk, shin, Basis().rotated(Vector3.RIGHT, deg_to_rad(shin_deg)))

	## Rotate a bone by r in skeleton space, about its own origin.
	func _turn(sk: Skeleton3D, b: int, r: Basis) -> void:
		var g := sk.get_bone_global_pose(b)
		var p := sk.get_bone_parent(b)
		var pg := sk.get_bone_global_pose(p) if p >= 0 else Transform3D()
		var ng := Transform3D(r * g.basis, g.origin)
		var local := pg.affine_inverse() * ng
		sk.set_bone_pose_rotation(b, local.basis.get_rotation_quaternion())
