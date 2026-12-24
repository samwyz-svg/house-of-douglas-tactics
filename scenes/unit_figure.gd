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
	"house_rifleman_headless": "res://art/units/house_rifleman_headless.glb",
	"house_officer_headless": "res://art/units/house_officer_headless.glb",
	"enemy_spear": "res://art/units/enemy_spear.glb",
	"enemy_rifle": "res://art/units/enemy_rifle.glb",
	"enemy_rider": "res://art/units/enemy_rider.glb",
	"horse": "res://art/units/enemy_horse.glb",
}

## Swappable House heads: separate pieces in metres, origin at the Head bone,
## facing +Z. A figure given a head wears it, and the slouch hat, on the
## headless copy of its body; without one it keeps the head it was made with.
const HOUSE_HEADS := ["house_head_01", "house_head_02", "house_head_03", "house_head_04", "house_head_05",
	"house_head_06", "house_head_07", "house_head_08", "house_head_09", "house_head_10"]
const OFFICER_HEAD := "house_officer_head"        # optional: without it the officer keeps his own
const HEAD_LIFT := {"house_officer_head": Vector3(0, 0.018, 0.016)}   # clears the scarf
const HAT := "slouch_hat"
const HAT_SCALE := Vector3(1.08, 1.05, 1.08)
const HAT_OFFSET := Vector3(0, 0, -0.005)

## Weapon model per weapon key. House weapons have no models yet, so the
## House carries stand-in rifles (see docs/art/characters.md, asset gaps).
const WEAPON_MODELS := {
	"remington_rolling_block": "remington_rolling_block",
	"martini_henry": "martini_henry",
	"spear": "spear_thrusting",
	"rider_spear": "spear_thrusting",
	"throwing_spear": "spear_throwing",
	"sword": "kaskara",
	"express_mk1": "lee_enfield",
	"express_mk3": "lee_enfield",
	"express_lmg": "lee_enfield",
	"spats_25a": "lee_enfield",
	"dsl_cx": "dsl_cx",
	"lee_enfield": "lee_enfield",
	"muzzle_loader": "remington_rolling_block",
}

## How each weapon sits in the right hand, in the figure's own space at the
## first frame of Idle (x = figure's left, y = up, z = forward):
## grip = point on the weapon model held in the hand (model space),
## fwd = where the weapon's "front" axis points, front = that axis in the model.
## Weapon models are built at one size; this scales them to the length in the
## weapon's data (the thrusting spear model is 3.0 m long).
## Spear lengths: docs/reference/research_notes/spear_lengths.md
const WEAPON_SCALE := {
	"spear": 2.2 / 3.0,
	"rider_spear": 2.9 / 3.0,
}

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
const CARRY_R_WRIST := Vector3(-0.15, 1.03, 0.14)   # right wrist at the ready (figure space)
const CARRY_L_WRIST := Vector3(0.07, 1.07, 0.34)    # left wrist on the forend
const SEAT := Vector3(0, 1.70, -0.12)   # rider's hips on the horse (horse space, after turning it to +Z)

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
var _nudge_tw: Tween
var _nudge_home := Vector2.ZERO
var _to_model := Transform3D()
var _carry: ArmCarry = null
var mates: Array[UnitFigure] = []       # the rest of the team, still standing

# Where the rest of a team stands around its leader (figure space, +Z is forward).
const MATE_SPOTS := [Vector3(-0.55, 0, -0.30), Vector3(0.55, 0, -0.35), Vector3(-0.30, 0, -0.95), Vector3(0.35, 0, -1.0)]


static func _scene(path: String) -> PackedScene:
	if not _scenes.has(path):
		_scenes[path] = load(path)
	return _scenes[path]


## Is this separate head in the project?
static func has_head(head: String) -> bool:
	return head != "" and ResourceLoader.exists("res://art/units/%s.glb" % head)


## kind: a key of MODELS. mounted: put the man on a horse.
## head: a separate head to wear (see HOUSE_HEADS), or none.
func setup(kind: String, mounted := false, head := "") -> void:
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
	var own_head := not (has_head(head) and MODELS.has(kind + "_headless"))
	model = _scene(MODELS[kind if own_head else kind + "_headless"]).instantiate()
	add_child(model)
	anim = model.get_node("AnimationPlayer")
	skel = model.find_child("Skeleton3D", true, false)
	for a in ["Idle", "Walk", "Run"]:
		anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	if not own_head:
		_fit_head(head)             # before _collect_meshes, so hits and deaths tint it too
	_collect_meshes(model)
	if mounted:
		model.position = SEAT - Vector3(0, 0.93, 0)
		skel.add_child(LegPose.new())
	anim.play("Idle")
	# Spread the idle cycles so a mob doesn't breathe in step.
	anim.seek(randf() * anim.current_animation_length, true)


func add_mate(kind: String, weapon_key: String, head := "") -> void:
	var m := UnitFigure.new()
	m.position = MATE_SPOTS[mates.size() % MATE_SPOTS.size()]
	add_child(m)
	m.setup(kind, false, head)
	m.hold(weapon_key)
	mates.append(m)


## Drops men until this many of the team stand. The fallen stay where they lie.
func set_men(count: int, dir := Vector3.ZERO) -> void:
	while mates.size() > maxi(0, count - 1):
		var m: UnitFigure = mates.pop_back()
		m.reparent(get_parent())
		m.fall(dir)


## The figure of the nth man, or the leader if he is gone.
func man(n: int) -> UnitFigure:
	return mates[n - 1] if n > 0 and n <= mates.size() else self


## Puts a separate head and the slouch hat on the Head bone, upright in the rest pose.
func _fit_head(head: String) -> void:
	var att := BoneAttachment3D.new()
	skel.add_child(att)
	att.bone_name = "Head"
	var to_model := Transform3D()
	var n: Node = skel
	while n != model:
		to_model = (n as Node3D).transform * to_model
		n = n.get_parent()
	var rest := to_model * skel.get_bone_global_rest(skel.find_bone("Head"))
	var at: Vector3 = rest.origin + HEAD_LIFT.get(head, Vector3.ZERO)
	var face: Node3D = _scene("res://art/units/%s.glb" % head).instantiate()
	att.add_child(face)
	face.transform = rest.affine_inverse() * Transform3D(Basis(), at)
	var hat: Node3D = _scene("res://art/units/%s.glb" % HAT).instantiate()
	att.add_child(hat)
	hat.transform = rest.affine_inverse() * Transform3D(Basis.from_scale(HAT_SCALE), at + HAT_OFFSET)
	# The head's "hat" shape tucks the hair in, or it pokes through the crown.
	for mi in face.find_children("*", "MeshInstance3D", true, false):
		var shape := (mi as MeshInstance3D).find_blend_shape_by_name("hat")
		if shape >= 0:
			(mi as MeshInstance3D).set_blend_shape_value(shape, 1.0)


func _collect_meshes(n: Node) -> void:
	if n is MeshInstance3D:
		_meshes.append(n)
	for c in n.get_children():
		_collect_meshes(c)


## Put a weapon model in the right hand (or none for an empty key).
func hold(weapon_key: String) -> void:
	var wm: String = WEAPON_MODELS.get(weapon_key, "")
	if weapon_key == held_key or skel == null:
		return
	if held != null:
		held.get_parent().queue_free()
		held = null
	held_key = weapon_key
	if _carry != null:
		_carry.queue_free()
		_carry = null
	if wm == "":
		return
	var hold_kind := wm if HOLDS.has(wm) else "rifle"
	if hold_kind == "rifle":
		_hold_two_handed(wm)
		return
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
	var ws: float = WEAPON_SCALE.get(weapon_key, 1.0)
	wb = wb.scaled_local(Vector3(ws, ws, ws))
	var grip_pt := hand.origin + Vector3(0, -0.07, 0.02)   # palm, a little below the wrist
	var wanted := Transform3D(wb, grip_pt - wb * (h["grip"] as Vector3))
	# hand: figure-space transform of the hand bone; the attachment follows the
	# bone, so the weapon's offset is hand^-1 * wanted (with the armature's 0.01 scale).
	held.transform = hand.affine_inverse() * wanted


## Rifles: carried across the body at the ready, right hand on the wrist of
## the stock, left hand on the forend. The rifle rides on the chest bone and
## ArmCarry reaches both arms to it after the clip has played.
func _hold_two_handed(wm: String) -> void:
	var att := Node3D.new()      # placed each frame by ArmCarry
	skel.add_child(att)
	held = _scene("res://art/units/%s.glb" % wm).instantiate()
	att.add_child(held)
	_collect_meshes(held)
	# Wrist targets in figure space (x = his left, z = forward), measured
	# against the clips' 0.24 m upper arm and forearm.
	var r_wrist := CARRY_R_WRIST
	var l_wrist := CARRY_L_WRIST
	var d := (l_wrist - r_wrist).normalized()          # toward the muzzle
	var side := Vector3.UP.cross(d).normalized()
	var up := d.cross(side).normalized()
	# Rifle model: muzzle -X, sights +Y; grips at x = +0.30 (wrist) and -0.02 (forend).
	var wb := Basis(side, up, d) * Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0)).inverse()
	# The rifle lies in the palms: a little below and ahead of the wrists.
	var origin := r_wrist + Vector3(0, -0.03, 0) + d * 0.06 - wb * Vector3(0.30, 0, 0)
	var rifle_m := Transform3D(wb, origin)
	var spine := _idle_bone("Spine")
	var to_sk := _to_model.affine_inverse()
	_carry = ArmCarry.new()
	_carry.rifle = held
	_carry.holder = att
	_carry.rifle_rest = to_sk * rifle_m
	_carry.spine_rest = to_sk * spine
	# The model's origin sits low: the barrel and forend run about 0.1 m above it.
	_carry.grip_r = Vector3(0.30, 0.03, 0.0)   # wrist of the stock
	_carry.grip_l = Vector3(-0.06, 0.085, 0.0) # forend, ahead of the action
	skel.add_child(_carry)


## The right hand's transform in figure (model-root) space at Idle frame 0, per model.
func _idle_hand() -> Transform3D:
	return _idle_bone("RightHand")


## A bone's transform in model-root space at Idle frame 0, per model.
func _idle_bone(bone_name: String) -> Transform3D:
	var key := model.scene_file_path + ":" + bone_name
	# Skeleton space to model-root space (the armature carries a 0.01 scale).
	_to_model = Transform3D()
	var n0: Node = skel
	while n0 != model:
		_to_model = (n0 as Node3D).transform * _to_model
		n0 = n0.get_parent()
	if _hand_cache.has(key):
		return _hand_cache[key]
	# Read the pose straight from the Idle clip's first keys (the player may not
	# have posed the skeleton yet when the figure is built).
	var clip := anim.get_animation("Idle")
	var base := str(model.get_path_to(skel)) + ":"
	var chain: Array[int] = []
	var b := skel.find_bone(bone_name)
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
	for m in mates:
		m.set_moving(speed)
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
	for m in mates:
		m.set_crouch(on)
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


## Rocks the body back for a moment, away from where the blow came from.
func flinch(dir: Vector3) -> void:
	if _dead:
		return
	_nudge(dir, 0.16, 0.05, 0.22)


## Recoil: a small push back from the shot.
func kick() -> void:
	if not _dead:
		_nudge(-global_basis.z, 0.05, 0.03, 0.10)


## A quick step into a blow and back.
func lunge(dir: Vector3) -> void:
	if not _dead:
		_nudge(dir, 0.55, 0.12, 0.2)


## Moves the model, not the figure, so the unit's place on the grid is untouched.
func _nudge(dir: Vector3, dist: float, out_s: float, back_s: float) -> void:
	var body := _body_root()
	if body == null or Vector2(dir.x, dir.z).length() < 0.01:
		return
	if _nudge_tw != null:
		_nudge_tw.kill()
	else:
		_nudge_home = Vector2(body.position.x, body.position.z)
	var local := global_basis.inverse() * Vector3(dir.x, 0, dir.z).normalized() * dist
	_nudge_tw = create_tween()
	_nudge_tw.tween_method(_set_body_xz.bind(body), _nudge_home, _nudge_home + Vector2(local.x, local.z), out_s)
	_nudge_tw.tween_method(_set_body_xz.bind(body), _nudge_home + Vector2(local.x, local.z), _nudge_home, back_s)


## x and z only: crouching and riding set the height.
func _set_body_xz(p: Vector2, body: Node3D) -> void:
	body.position.x = p.x
	body.position.z = p.y


func _body_root() -> Node3D:
	return model if model != null else horse


## Drops the figure, pushed along dir when known. There are no death clips yet,
## so the direction, twist and speed vary to keep a mob from falling in step.
func fall(dir := Vector3.ZERO) -> void:
	if _dead:
		return
	_dead = true
	if _flash_tw != null:
		_flash_tw.kill()
	if anim != null:
		anim.pause()
	_set_overlay(true)
	_overlay.albedo_color = Color(0.1, 0.08, 0.06, 0.35)
	var n := int(get_instance_id() >> 4) % 97
	var r := float(n) / 96.0
	var secs := 0.38 + 0.22 * r
	var tw := create_tween().set_parallel(true)
	if horse != null:
		tw.tween_property(self, "rotation_degrees:z", 80.0, secs).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		return
	# Hit from the front he goes over backwards, from behind onto his face.
	var forwards := global_basis.z.dot(dir) > 0.1 if dir.length() > 0.01 else n % 2 == 0
	if n % 5 == 0:
		forwards = not forwards          # some crumple the other way
	var push := Vector3(dir.x, 0, dir.z).normalized() * (0.2 + 0.5 * r) if dir.length() > 0.01 else Vector3.ZERO
	tw.tween_property(self, "rotation_degrees:x", 86.0 if forwards else -86.0, secs).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "rotation_degrees:y", rotation_degrees.y + lerpf(-45.0, 45.0, r), secs)
	tw.tween_property(self, "position", position + push, secs)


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


## Two-bone IK for both arms onto a carried rifle: right wrist to the stock,
## left wrist to the forend, elbows down and out. Runs after the clip.
class ArmCarry:
	extends SkeletonModifier3D
	var rifle: Node3D
	var holder: Node3D
	var rifle_rest := Transform3D()   # rifle in skeleton space at Idle frame 0
	var spine_rest := Transform3D()   # chest bone at Idle frame 0
	const FOLLOW_TURN := 0.0          # share of the chest turn the rifle follows (run clips twist hard)
	var grip_r := Vector3.ZERO     # in the rifle model's space
	var grip_l := Vector3.ZERO

	## Which way the palm faces in the rest pose (skeleton space); flip to fix palms.
	var palm_rest := Vector3(0, -1, 0)

	func _process_modification() -> void:
		var sk := get_skeleton()
		if sk == null or rifle == null or not is_instance_valid(rifle):
			return
		# The rifle moves with the chest but only follows part of its turn, so a
		# leaning run doesn't tip the muzzle up.
		var sp := sk.get_bone_global_pose(sk.find_bone("Spine"))
		var turn := Quaternion.IDENTITY.slerp((sp.basis.orthonormalized() * spine_rest.basis.orthonormalized().inverse()).get_rotation_quaternion(), FOLLOW_TURN)
		var rel := rifle_rest.origin - spine_rest.origin
		var to_sk := Transform3D(Basis(turn) * rifle_rest.basis, sp.origin + Basis(turn) * rel)
		holder.transform = to_sk
		var k := to_sk.basis.x.length()                   # skeleton units per metre
		var ax := (to_sk.basis * Vector3(-1, 0, 0)).normalized()   # toward the muzzle
		var up := (to_sk.basis * Vector3(0, 1, 0)).normalized()
		var left := up.cross(ax).normalized()                     # the rifle's left side
		# Right hand: palm on the right side of the wrist of the stock, fingers
		# down and forward round it. Left hand: forend lying across the palm,
		# fingers across to the right side.
		var fr := (-up * 0.75 + ax * 0.45 + left * 0.25).normalized()
		var nr := left
		var fl := (-left * 0.65 + ax * 0.6 + up * 0.15).normalized()
		var nl := (up - fl * up.dot(fl)).normalized()
		var gr := to_sk * grip_r
		var gl := to_sk * grip_l
		var wr := gr - nr * 0.028 * k - fr * 0.065 * k
		var wl := gl - nl * 0.035 * k - fl * 0.045 * k
		_reach(sk, "RightArm", "RightForeArm", "RightHand", wr, Vector3(-0.6, -1, -0.3))
		_reach(sk, "LeftArm", "LeftForeArm", "LeftHand", wl, Vector3(0.6, -1, -0.1))
		_orient(sk, "RightForeArm", "RightHand", fr, nr)
		_orient(sk, "LeftForeArm", "LeftHand", fl, nl)

	## Turn the hand so its fingers point along f and its palm faces n.
	func _orient(sk: Skeleton3D, fore_name: String, hand_name: String, f: Vector3, n: Vector3) -> void:
		var fa := sk.find_bone(fore_name)
		var ha := sk.find_bone(hand_name)
		var hr := sk.get_bone_global_rest(ha)
		var f_rest := (hr.origin - sk.get_bone_global_rest(fa).origin).normalized()
		var n_rest := (palm_rest - f_rest * palm_rest.dot(f_rest)).normalized()
		var rb := hr.basis.orthonormalized()
		var fl := rb.inverse() * f_rest
		var nl := rb.inverse() * n_rest
		var lb := Basis(fl, nl, fl.cross(nl).normalized())
		var n2 := (n - f * n.dot(f)).normalized()
		var db := Basis(f, n2, f.cross(n2).normalized())
		var want := db * lb.inverse()
		var g := sk.get_bone_global_pose(ha)
		var pg := sk.get_bone_global_pose(fa)
		var ng := Transform3D(want.scaled(g.basis.get_scale()), g.origin)
		sk.set_bone_pose_rotation(ha, (pg.affine_inverse() * ng).basis.get_rotation_quaternion())
		if OS.has_environment("HOD_DEBUG_HANDS"):
			var g2 := sk.get_bone_global_pose(ha)
			print(hand_name, " want f ", f, " got ", (g2.basis.orthonormalized() * fl).normalized(), " want n ", n2, " got ", (g2.basis.orthonormalized() * nl).normalized())

	func _reach(sk: Skeleton3D, up_name: String, lo_name: String, hand_name: String, target: Vector3, pole: Vector3) -> void:
		var ua := sk.find_bone(up_name)
		var fa := sk.find_bone(lo_name)
		var ha := sk.find_bone(hand_name)
		var a := sk.get_bone_global_pose(ua).origin
		var b := sk.get_bone_global_pose(fa).origin
		var c := sk.get_bone_global_pose(ha).origin
		var l1 := a.distance_to(b)
		var l2 := b.distance_to(c)
		var to_t := target - a
		var d := clampf(to_t.length(), absf(l1 - l2) + 0.01, l1 + l2 - 0.01)
		if OS.has_environment("HOD_DEBUG_HANDS"):
			print(hand_name, " reach need %.1f have %.1f" % [to_t.length(), l1 + l2])
		var dir := to_t.normalized()
		var along := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
		var h := sqrt(maxf(0.0, l1 * l1 - along * along))
		var p := (pole - dir * pole.dot(dir)).normalized()
		var elbow := a + dir * along + p * h
		_aim(sk, ua, b - a, elbow - a)
		var b2 := sk.get_bone_global_pose(fa).origin
		var c2 := sk.get_bone_global_pose(ha).origin
		_aim(sk, fa, c2 - b2, (a + dir * d) - b2)

	## Turn bone b (about its own origin, in skeleton space) so vector v_from points along v_to.
	func _aim(sk: Skeleton3D, b: int, v_from: Vector3, v_to: Vector3) -> void:
		if v_from.length() < 1e-5 or v_to.length() < 1e-5:
			return
		var q := Quaternion(v_from.normalized(), v_to.normalized())
		var g := sk.get_bone_global_pose(b)
		var p := sk.get_bone_parent(b)
		var pg := sk.get_bone_global_pose(p) if p >= 0 else Transform3D()
		var ng := Transform3D(Basis(q) * g.basis, g.origin)
		sk.set_bone_pose_rotation(b, (pg.affine_inverse() * ng).basis.get_rotation_quaternion())
