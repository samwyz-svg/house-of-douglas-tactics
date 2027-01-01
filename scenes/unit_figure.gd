## One soldier, rider or horse on the battlefield: a rigged prototype model,
## the weapon in his right hand, his Idle / Walk / Run clips and the fighting
## clips shared by every body (art/units/clips, see docs/art/characters.md).
## Presentation only: the battle scene moves the node; this picks the clip,
## turns the figure to face where it is going, and shows shots, blows, hits and
## deaths.
##
## Models face +Z once placed here. Characters are Meshy prototypes (see
## art/CREDITS.md); clip speeds below were measured from the clips' foot travel.
class_name UnitFigure
extends Node3D

const MODELS := {
	"house_rifleman": "res://art/units/house_rifleman.glb",
	"house_officer": "res://art/units/house_officer.glb",
	"house_big_man": "res://art/units/house_big_man.glb",
	"house_rifleman_headless": "res://art/units/house_rifleman_headless.glb",
	"house_officer_headless": "res://art/units/house_officer_headless.glb",
	"enemy_spear": "res://art/units/enemy_spear.glb",
	"enemy_rifle": "res://art/units/enemy_rifle.glb",
	"enemy_rider": "res://art/units/enemy_rider.glb",
	"horse": "res://art/units/enemy_horse.glb",
	"texan": "res://art/units/texan.glb",
	"british_private": "res://art/units/british_private.glb",
	"texan_two": "res://art/units/texan_two.glb",
	"house_man": "res://art/units/house_man.glb",
	"frenchman": "res://art/units/frenchman.glb",
}

## The Texan mercenaries' coats and long guns (tools/assets/fit_kit). texan.glb holds
## every coat, each with the part of the body that shows round it; dress() picks one.
const TEXAN_COATS := ["khaki", "canvas", "blue", "tunic98"]
## Height of the forend's middle where the left hand holds it, for guns unlike the rifles.
const FOREND_Y := {"pump_1893": 0.055, "coach_gun": 0.055, "springfield_carbine": 0.045, "gras_1874": 0.045, "winchester_1873": 0.048}
## The mercenaries an art test puts in place of the House, in turn by team.
const MERCS := ["texan", "texan_two", "house_man", "frenchman"]
const FRENCH_HEADS := ["head_kepi", "head_pith", "head_bare"]
const TEXAN_HATS := ["hat", "hat_feather", "hat_battered", "hat_sombrero"]
const TEXAN_GUNS := ["winchester_1873", "springfield_carbine", "coach_gun", "pump_1893"]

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
	"broadsword": "broadsword",
	"express_mk1": "lee_enfield",
	"express_mk3": "lee_enfield",
	"express_lmg": "lee_enfield",
	"spats_25a": "lee_enfield",
	"dsl_cx": "dsl_cx",
	"hand_axe": "hand_axe",
	"thrown_axe": "hand_axe",
	"lee_enfield": "lee_enfield",
	"muzzle_loader": "remington_rolling_block",
	"helical_pistol": "helical_pistol",
	"pistol_50": "pistol_50",
	"enfield_revolver": "service_revolver",
}
const PISTOLS := ["helical_pistol", "pistol_50", "service_revolver"]

## Weapons that cut rather than stab.
const SWORDS := ["sword", "broadsword", "hand_axe", "thrown_axe"]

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
	# Broadsword: grip at the origin, blade +Y, edges to +-X. Held low, point forward and a little out.
	# Hand axe: grip at the origin, haft +Y, edge +X. Head up and forward, edge to the front.
	"hand_axe": {"grip": Vector3.ZERO, "front": Vector3(0, 1, 0), "up": Vector3(1, 0, 0), "fwd": Vector3(0, 0.55, 1), "upv": Vector3(0, -1, 0.6)},
	"broadsword": {"grip": Vector3.ZERO, "front": Vector3(0, 1, 0), "up": Vector3(1, 0, 0), "fwd": Vector3(-0.15, -0.45, 1), "upv": Vector3(0, 1, 0)},
}

const WALK_SPEED := 1.42   # m/s the Walk clip covers at speed 1 (measured)
const RUN_SPEED := 2.6     # m/s for Run

## Fighting clips (tools/assets/fight_clips.json). Strikes: seconds until the
## blow lands. Deaths: seconds until the body is on the ground.
const THRUST := {"fight/Thrust": 0.26}
const SLASHES := {"fight/Slash": 0.26, "fight/Cut": 0.27}
const HITS := ["fight/HitWaist", "fight/HitStagger", "fight/HitChest"]
const DIE_BACK := {"fight/DieBack": 0.65, "fight/DieSink": 0.55, "fight/DieCrumple": 0.65}
const DIE_FORWARD := {"fight/DieForward": 0.65, "fight/DieKnees": 1.0, "fight/DieFace": 0.65}
const DIE_BLOWN := {"fight/DieBlown": 0.45}
# A kneeling man starts these part-way, already low: seconds into the clip.
const LOW_START := {"fight/DieSink": 0.29, "fight/DieKnees": 0.56, "fight/DieFace": 0.35}
const TOPPLE_S := 0.4              # a horse, or a man on one
const AIM_HOLD_S := 0.7            # keeps the rifle up this long after a shot
const LEG_BONES := ["Hips", "LeftUpLeg", "LeftLeg", "LeftFoot", "LeftToeBase", "RightUpLeg", "RightLeg", "RightFoot", "RightToeBase"]
const CARRY_R_WRIST := Vector3(-0.15, 1.03, 0.14)   # right wrist at the ready (figure space)
const CARRY_L_WRIST := Vector3(0.07, 1.07, 0.34)    # left wrist on the forend
const SATCHEL_AT := Vector3(0.17, -0.06, 0.0)       # from the hips (figure space)
const SHIELD_AT := Vector3(0.12, -0.12, 0.36)       # its middle from the chest bone (figure space)
const BACK_SHIELD_AT := Vector3(0, -0.02, -0.36)     # slung over his pack, from the chest bone (figure space)
const BELT_AXE_AT := Vector3(-0.19, 0.02, 0.02)     # from the hips
const PATCH_OUT := 0.066                            # from the middle of the arm to the sleeve
const SHIELD_YAW := 0.25                            # turned a little to his left
const ARMBAND_R := 0.078                            # radius over the sleeve
const SEAT := Vector3(0, 1.70, -0.12)   # rider's hips on the horse (horse space, after turning it to +Z)

static var _scenes: Dictionary = {}
static var _hand_cache: Dictionary = {}
static var _fight_clips: Dictionary = {}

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
var _stance := 0                        # BattleSim.STAND, KNEEL or PRONE
var _crouched := false                  # kneeling
var _low: LowPose = null
var _shield: ShieldArm = null
var _speed := 0.0
var _acting := false                    # a blow or a hit is playing
var _aim_left := 0.0                    # seconds the rifle stays at the shoulder
var _jolt: Jolt = null
var _point: WeaponPoint = null
var _flash_tw: Tween
var _nudge_tw: Tween
var _nudge_home := Vector2.ZERO
var _spread_tw: Tween
var _to_model := Transform3D()
var _carry: ArmCarry = null
var _pistol: OffHandArm = null            # in the left hand
var pistol_key := ""
var own_gun := ""                         # a Texan's long gun, shown instead of the stand-in rifle
var figure_kind := ""                    # the body asked for in setup
var team_no := 0                          # so that teams do not dress alike
var gun_key := ""                         # what a mate carries when nothing else is in his hands
var _back_shield: Node3D = null           # a scout's shield when it is slung
var _belt_axe: Node3D = null
var mates: Array[UnitFigure] = []       # the rest of the team, still standing

# Where the rest of a team stands around its leader (figure space, +Z is forward).
# Lying down they spread out in a line, or they would lie on each other's legs.
const PRONE_SPOTS := [Vector3(-0.8, 0, -0.10), Vector3(0.8, 0, -0.15), Vector3(-1.6, 0, -0.25), Vector3(1.6, 0, -0.3)]
const LIE_DOWN_S := 0.45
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
	figure_kind = kind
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
	_add_fight_clips(kind)
	if not own_head:
		_fit_head(head)             # before _collect_meshes, so hits and deaths tint it too
	_collect_meshes(model)
	anim.animation_finished.connect(_clip_done)
	if not mounted:
		_low = LowPose.new()
		skel.add_child(_low)        # before the arms reach for the rifle
	_jolt = Jolt.new()
	skel.add_child(_jolt)
	if mounted:
		model.position = SEAT - Vector3(0, 0.93, 0)
		skel.add_child(LegPose.new())
	anim.play("Idle")
	# Spread the idle cycles so a band doesn't breathe in step.
	anim.seek(randf() * anim.current_animation_length, true)


## Shares the fighting clips made for this body (tools/assets/bake_fight_clips.mjs).
func _add_fight_clips(kind: String) -> void:
	if not _fight_clips.has(kind):
		var from: Node = _scene("res://art/units/clips/%s.glb" % kind).instantiate()
		var lib := (from.get_node("AnimationPlayer") as AnimationPlayer).get_animation_library("")
		from.free()
		lib.get_animation("Kneel").loop_mode = Animation.LOOP_PINGPONG
		lib.get_animation("Aim").loop_mode = Animation.LOOP_PINGPONG
		_fight_clips[kind] = lib
	if horse == null:
		anim.add_animation_library("fight", _fight_clips[kind])
		return
	# In the saddle only the upper body fights.
	if not _fight_clips.has(kind + ":mounted"):
		var upper := AnimationLibrary.new()
		for n in _fight_clips[kind].get_animation_list():
			var a: Animation = _fight_clips[kind].get_animation(n).duplicate()
			for t in range(a.get_track_count() - 1, -1, -1):
				if a.track_get_path(t).get_concatenated_subnames() in LEG_BONES:
					a.remove_track(t)
			upper.add_animation(n, a)
		_fight_clips[kind + ":mounted"] = upper
	anim.add_animation_library("fight", _fight_clips[kind + ":mounted"])


## Texans only: his coat, his own long gun, and whether he wears a bandolier.
func dress(n: int) -> void:
	team_no = n
	var shown := {}                         # piece name -> worn; pieces not named are always worn
	match figure_kind:
		"texan":
			var coat: String = TEXAN_COATS[n % TEXAN_COATS.size()]
			own_gun = TEXAN_GUNS[(n + n / TEXAN_COATS.size()) % TEXAN_GUNS.size()]
			var poncho := coat == "canvas" and n % 8 < 4
			var hat: String = TEXAN_HATS[n % TEXAN_HATS.size()]
			for c in TEXAN_COATS:
				shown["body_" + c] = c == coat
				shown["coat_" + c] = c == coat and not poncho
			for h in TEXAN_HATS:
				shown[h] = h == hat
			shown["poncho"] = poncho
			shown["coat_poncho"] = poncho
			shown["scarf"] = not poncho and n % 2 == 0
			shown["bandolier"] = not poncho and n % 3 != 1
		"texan_two":
			own_gun = TEXAN_GUNS[(n + 1) % TEXAN_GUNS.size()]
		"frenchman":
			own_gun = "gras_1874"
			var head: String = FRENCH_HEADS[n % FRENCH_HEADS.size()]
			for h in FRENCH_HEADS:
				shown[h] = h == head
		"house_man":
			shown["pack"] = n % 2 == 0
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		if shown.has(str(mi.name)):
			mi.visible = shown[str(mi.name)]


func add_mate(kind: String, weapon_key: String, head := "") -> void:
	var m := UnitFigure.new()
	m.position = MATE_SPOTS[mates.size() % MATE_SPOTS.size()]
	add_child(m)
	m.setup(kind, false, head)
	if kind in MERCS:
		m.dress(team_no + mates.size() + 1)
	m.hold(weapon_key)
	m.gun_key = weapon_key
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
	if own_gun != "" and wm == "lee_enfield":
		wm = own_gun
	if weapon_key == held_key or skel == null:
		return
	if held != null:
		held.get_parent().queue_free()
		held = null
	held_key = weapon_key
	if _carry != null:
		_carry.queue_free()
		_carry = null
	if _point != null:
		_point.queue_free()
		_point = null
	if wm == "":
		return
	var hold_kind := wm if HOLDS.has(wm) else "rifle"
	if wm in PISTOLS:
		_hold_pistol(wm)
		return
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
	_point = WeaponPoint.new()
	_point.weapon = held
	_point.hold = held.transform
	_point.grip = h["grip"]
	_point.front = front
	_point.upright = _to_model.basis.inverse() * fwd
	_point.forward = _to_model.basis.inverse() * Vector3(0, -0.08, 1).normalized()
	skel.add_child(_point)


## A pistol in the left hand, hanging at his side until he aims it.
func hold_pistol(weapon_key: String) -> void:
	if weapon_key == pistol_key or skel == null:
		return
	pistol_key = weapon_key
	if _pistol != null:
		_pistol.holder.queue_free()
		_pistol.queue_free()
		_pistol = null
	var pm: String = WEAPON_MODELS.get(weapon_key, "")
	if not PISTOLS.has(pm):
		return
	_idle_hand()                            # works out _to_model
	_pistol = OffHandArm.new()
	_pistol.holder = Node3D.new()
	skel.add_child(_pistol.holder)
	_pistol.rifle = _scene("res://art/units/%s.glb" % pm).instantiate()
	_pistol.holder.add_child(_pistol.rifle)
	_collect_meshes(_pistol.rifle)
	_pistol.per_metre = 1.0 / _to_model.basis.get_scale().x
	skel.add_child(_pistol)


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
	_carry.grip_l = Vector3(-0.06, FOREND_Y.get(wm, 0.085), 0.0) # forend, ahead of the action
	skel.add_child(_carry)


## A pistol in the right hand: muzzle down at his side, out at arm's length to fire.
func _hold_pistol(wm: String) -> void:
	_idle_hand()                       # works out _to_model
	var att := Node3D.new()            # placed each frame by PistolArm
	skel.add_child(att)
	held = _scene("res://art/units/%s.glb" % wm).instantiate()
	att.add_child(held)
	_collect_meshes(held)
	_carry = PistolArm.new()
	_carry.rifle = held
	_carry.holder = att
	_carry.scale_up = 1.0 / _to_model.basis.x.length()
	skel.add_child(_carry)


## A shield on the left arm, held out in front of him.
func carry_shield(model_name := "hide_shield") -> void:
	var chest := _idle_bone("Spine")                     # works out _to_model
	var to_sk := _to_model.affine_inverse()
	_shield = ShieldArm.new()
	_shield.rifle = _scene("res://art/units/%s.glb" % model_name).instantiate()
	_shield.holder = Node3D.new()
	skel.add_child(_shield.holder)
	_shield.holder.add_child(_shield.rifle)
	_collect_meshes(_shield.rifle)
	_shield.rifle_rest = to_sk * Transform3D(Basis(Vector3.UP, SHIELD_YAW), chest.origin + SHIELD_AT)
	_shield.spine_rest = to_sk * chest
	skel.add_child(_shield)


## An Ottawa Scout's shield on his back, axe on his belt and orange maple leaf on both sleeves.
func add_scout_kit() -> void:
	_idle_hand()
	_back_shield = _pin_to("Spine", "leather_shield", func(at: Vector3) -> Transform3D:
		return Transform3D(Basis(Vector3.UP, PI), at + BACK_SHIELD_AT), true)
	_belt_axe = _pin_to("Hips", "hand_axe", func(at: Vector3) -> Transform3D:
		return Transform3D(Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0)) * Basis(Vector3.BACK, 0.2), at + BELT_AXE_AT + Vector3(0, -0.24, 0)))
	for side in ["Left", "Right"]:
		var elbow := _to_model * skel.get_bone_global_rest(skel.find_bone(side + "ForeArm")).origin
		_pin_to(side + "Arm", "maple_patch", func(at: Vector3) -> Transform3D:
			var down := (elbow - at).normalized()
			var out := Vector3.UP.slide(down).normalized()          # arms are out to the sides in the rest pose
			return Transform3D(Basis((-down).cross(out), -down, out), at.lerp(elbow, 0.42) + out * PATCH_OUT))


## Fixes a small model to a bone. place: from the bone's rest position to where the
## model goes, both in figure space. idle: from where the bone is as he stands about instead.
func _pin_to(bone: String, model_name: String, place: Callable, idle := false) -> Node3D:
	var att := BoneAttachment3D.new()
	skel.add_child(att)
	att.bone_name = bone
	var rest := skel.get_bone_global_rest(skel.find_bone(bone))
	var thing: Node3D = _scene("res://art/units/%s.glb" % model_name).instantiate()
	att.add_child(thing)
	var from := _idle_bone(bone) if idle else _to_model * rest
	thing.transform = from.affine_inverse() * place.call(from.origin)
	_collect_meshes(thing)
	return thing


## What a scout has where. gun: what he holds when the shield is slung or he has a pistol out.
func scout_arms(gun: String, shield_up: bool, has_axe: bool) -> void:
	var axe_in_hand: bool = shield_up and not WEAPON_MODELS.get(gun, "") in PISTOLS
	hold(("hand_axe" if has_axe else "") if axe_in_hand else gun)
	_belt_axe.visible = has_axe and held_key != "hand_axe"
	_back_shield.visible = not shield_up
	if shield_up and _shield == null:
		carry_shield("leather_shield")
	elif not shield_up and _shield != null:
		for m in _shield.rifle.find_children("*", "MeshInstance3D", true, false):
			_meshes.erase(m)
		_shield.holder.queue_free()
		_shield.queue_free()
		_shield = null


## It falls flat beside him.
func _drop_shield() -> void:
	if _shield == null:
		return
	var thing := _shield.rifle
	_shield.weight = 0.0
	_shield.rifle = null
	_shield = null
	thing.reparent(self)
	var from := thing.transform
	var size := from.basis.get_scale()
	var to := Vector3(from.origin.x + 0.25, 0.05, from.origin.z + 0.1)
	var a := from.basis.get_rotation_quaternion()
	var b := Quaternion(Vector3.UP, randf() * TAU) * Quaternion(Vector3.RIGHT, -PI / 2.0)
	create_tween().tween_method(func(w: float):
		var p := from.origin.lerp(to, w)
		p.y = lerpf(from.origin.y, to.y, w * w)
		thing.transform = Transform3D(Basis(a.slerp(b, w)).scaled_local(size), p), 0.0, 1.0, 0.4)


## The medic's satchel on his left hip and plain white band on his left arm.
func add_medic_kit() -> void:
	_idle_hand()
	var to_sk := _to_model.affine_inverse()
	var bag := BoneAttachment3D.new()
	skel.add_child(bag)
	bag.bone_name = "Hips"
	var hips := skel.get_bone_global_rest(skel.find_bone("Hips"))
	var satchel: Node3D = _scene("res://art/units/medic_satchel.glb").instantiate()
	bag.add_child(satchel)
	satchel.transform = hips.affine_inverse() * to_sk * Transform3D(Basis(), _to_model * hips.origin + SATCHEL_AT)
	var sleeve := BoneAttachment3D.new()
	skel.add_child(sleeve)
	sleeve.bone_name = "LeftArm"
	var arm := skel.get_bone_global_rest(skel.find_bone("LeftArm"))
	var a := _to_model * arm.origin
	var b := _to_model * skel.get_bone_global_rest(skel.find_bone("LeftForeArm")).origin
	var y := (b - a).normalized()
	var x := y.cross(Vector3.BACK).normalized()
	var band: Node3D = _scene("res://art/units/medic_armband.glb").instantiate()
	sleeve.add_child(band)
	band.transform = arm.affine_inverse() * to_sk * Transform3D(Basis(x * ARMBAND_R, y, x.cross(y) * ARMBAND_R), a.lerp(b, 0.55))
	_collect_meshes(satchel)
	_collect_meshes(band)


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
	var was := _moving
	_speed = speed
	_moving = speed > 0.01
	if _moving:
		_aim_left = 0.0
		_acting = false
	if _moving or was:
		_settle(0.12 if _moving else 0.2)


## Plays the clip for what he is doing when no blow or hit is playing.
func _settle(blend: float) -> void:
	if anim == null or _dead or _acting:
		return
	var clip := "Idle"
	var rate := 1.0
	if _moving:
		clip = "Walk" if _speed < WALK_SPEED * 1.4 else "Run"
		rate = clampf(_speed / WALK_SPEED, 0.6, 1.4) if clip == "Walk" else clampf(_speed / RUN_SPEED, 0.8, 4.0)
	elif _stance == BattleSim.PRONE:
		clip = "Idle"               # LowPose lays him down
	elif horse == null and _crouched:
		clip = "fight/Kneel"
	elif horse == null and _aim_left > 0.0 and _carry != null:
		clip = "fight/Aim"
	if _carry is PistolArm:
		_carry.low = clip == "fight/Kneel"
	if _point != null:
		_point.aim_at(_point.upright, 1.0 if clip == "fight/Kneel" else 0.0)
	anim.play(clip, blend)
	anim.speed_scale = rate


## Plays a blow or a hit once, then goes back to what he was doing.
func _act(clip: String) -> void:
	_acting = true
	_aim_left = 0.0
	anim.stop(true)                    # the same clip twice running starts afresh
	anim.play(clip, 0.08)
	anim.speed_scale = 1.0


func _clip_done(_clip: StringName) -> void:
	if _acting and not _dead:
		_acting = false
		_settle(0.25)


## Brings the rifles to the shoulder, toward dir. They stay up for a moment
## after the last shot.
func aim(dir: Vector3, hold_s := AIM_HOLD_S) -> void:
	for m in mates:
		m.aim(dir, hold_s)
	var arm: ArmCarry = _carry if _carry != null else _pistol
	if _dead or arm == null or _moving:
		return
	var was := _aim_left
	_aim_left = maxf(_aim_left, hold_s)
	arm.pitch = clampf(atan2(dir.y, Vector2(dir.x, dir.z).length()), -0.6, 0.6)
	if was <= 0.0:
		_settle(0.15)


## Works fresh rounds into the rifle (all the team).
func reload() -> void:
	for m in mates:
		m.reload()
	if not _dead and _carry != null:
		_aim_left = 0.0
		_carry.reload_t = 0.0
		_settle(0.2)
	if not _dead and _pistol != null:
		_aim_left = 0.0
		_pistol.reload_t = 0.0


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
	if _aim_left > 0.0:
		_aim_left -= delta
		if _aim_left <= 0.0:
			_settle(0.25)
	if _carry != null:
		_carry.advance(delta, (_aim_left > 0.0 or _stance == BattleSim.PRONE) and not _acting)
	if _low != null:
		_low.advance(delta, _stance, _speed if _moving else 0.0)
	if _pistol != null:
		_pistol.advance(delta, (_aim_left > 0.0 or _stance == BattleSim.PRONE) and not _acting)
	if _point != null:
		_point.advance(delta)
	if _jolt != null:
		_jolt.advance(delta)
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


func set_crouch(on: bool) -> void:
	set_stance(BattleSim.KNEEL if on else BattleSim.STAND)


## Stand, kneel or lie down (on foot only).
func set_stance(stance: int) -> void:
	for m in mates:
		m.set_stance(stance)
	if skel == null or horse != null or stance == _stance or _dead:
		return
	var spread := stance == BattleSim.PRONE
	if spread != (_stance == BattleSim.PRONE) and not mates.is_empty():
		if _spread_tw != null:
			_spread_tw.kill()
		_spread_tw = create_tween().set_parallel()
		for i in mates.size():
			var spots := PRONE_SPOTS if spread else MATE_SPOTS
			_spread_tw.tween_property(mates[i], "position", spots[i % spots.size()], LIE_DOWN_S)
	_stance = stance
	_crouched = stance == BattleSim.KNEEL
	_settle(0.25)


## Already flat on the ground, without going down first.
func lie_now() -> void:
	if _low != null:
		_low.advance(LIE_DOWN_S, BattleSim.PRONE, 0.0)


## The overlay costs a draw per mesh, so it is only on while it shows.
func _set_overlay(on: bool) -> void:
	_meshes = _meshes.filter(func(m): return is_instance_valid(m))     # a changed weapon is gone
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


## Reels from a hit, away from where it came from. A man who is down, or on a
## horse, stays so and is only jolted.
func flinch(dir: Vector3) -> void:
	if _dead:
		return
	_nudge(dir, 0.10, 0.05, 0.22)
	if skel == null:
		return
	_jolt.hit(global_basis.inverse() * dir)
	if horse == null and _stance == BattleSim.STAND and not _moving:
		if _point != null and not held_key in SWORDS:
			_point.aim_at(_point.upright, 1.0)     # or the clip's wrists wave the spear about
		_act(HITS[randi() % HITS.size()])


## Recoil: the rifle jumps and pushes him back.
func kick(heavy := false) -> void:
	if _dead:
		return
	_nudge(-global_basis.z, 0.08 if heavy else 0.03, 0.03, 0.10)
	if _carry != null:
		_carry.kick = 1.6 if heavy else 1.0
	if _pistol != null:
		_pistol.kick = 1.0


## Stabs or cuts at a man in that direction. Returns the seconds until it lands.
func strike(dir: Vector3) -> float:
	if _dead or skel == null:
		return 0.0
	var blows := SLASHES if held_key in SWORDS else THRUST
	var clip: String = blows.keys()[randi() % blows.size()]
	if _point != null and not held_key in SWORDS:
		_point.aim_at(_point.forward, 1.0)
	if horse != null:
		_nudge(dir, 0.3, 0.2, 0.25)
	_act(clip)
	return blows[clip]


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


## Kills him: he goes down the way the shot or blow (along dir) sends him.
## Returns the seconds until he is on the ground.
func fall(dir := Vector3.ZERO, heavy := false) -> float:
	if _dead:
		return 0.0
	_dead = true
	if _flash_tw != null:
		_flash_tw.kill()
	_set_overlay(true)
	_overlay.albedo_color = Color(0.1, 0.08, 0.06, 0.0)
	create_tween().tween_property(_overlay, "albedo_color:a", 0.35, 1.2)
	if horse != null:
		if anim != null:
			anim.pause()
		create_tween().tween_property(self, "rotation_degrees:z", 80.0, TOPPLE_S).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		return TOPPLE_S
	if _stance == BattleSim.PRONE:
		_drop_weapon()
		anim.pause()
		create_tween().tween_property(_low, "limp", 1.0, 0.35).set_ease(Tween.EASE_IN)
		return 0.3
	# Hit from the front he goes over backwards, from behind onto his face; some
	# go the other way.
	var forwards := global_basis.z.dot(dir) > 0.1 if dir.length() > 0.01 else randf() < 0.5
	if not heavy and randf() < 0.2:
		forwards = not forwards
	var ways := DIE_FORWARD if forwards else (DIE_BLOWN if heavy else DIE_BACK)
	var clips := ways.keys()
	if _crouched:
		clips = clips.filter(func(c): return LOW_START.has(c))
		if clips.is_empty():
			ways = DIE_BACK
			clips = ["fight/DieSink"]
	var clip: String = clips[randi() % clips.size()]
	var start: float = LOW_START[clip] if _crouched else 0.0
	var rate := randf_range(0.92, 1.12)          # so a band doesn't fall in step
	if _pistol != null:                          # stays in his fist, arm down
		_pistol.relax()
	_drop_weapon()
	anim.play(clip, 0.2 if _crouched else 0.1)
	anim.seek(start)
	anim.speed_scale = rate
	create_tween().tween_property(self, "rotation:y", rotation.y + randf_range(-0.5, 0.5), 0.5)
	return (ways[clip] - start) / rate


## His weapon slips from his hands and lands beside him.
func _drop_weapon() -> void:
	_drop_shield()
	if _carry != null:
		create_tween().tween_property(_carry, "weight", 0.0, 0.15)
	if held == null:
		return
	var at := global_transform.affine_inverse() * held.global_transform
	if _carry != null:
		_carry.rifle = null
	if _point != null:
		_point.weapon = null
	held.reparent(self)
	var size := at.basis.get_scale()
	var rifle := _carry != null
	# Flat on the ground, pointing roughly where it already pointed.
	var long := at.basis.orthonormalized() * (Vector3(-1, 0, 0) if rifle or held_key == "sword" else Vector3(0, 1, 0))
	var yaw := atan2(long.x, long.z) if Vector2(long.x, long.z).length() > 0.2 else randf() * TAU
	yaw += randf_range(-0.5, 0.5)
	var ahead := Vector3(sin(yaw), 0, cos(yaw))
	var flat := Basis(-ahead, ahead.cross(Vector3.UP), Vector3.UP).orthonormalized() if rifle or held_key == "sword" \
		else Basis(ahead.cross(Vector3.UP), ahead, -Vector3.UP).orthonormalized()
	if flat.determinant() < 0.0:
		flat.z = -flat.z
	var middle := at.origin + Vector3(randf_range(-0.25, 0.25), 0, randf_range(-0.1, 0.3))
	middle.y = 0.04
	var a := at.basis.get_rotation_quaternion()
	var b := flat.get_rotation_quaternion()
	var thing := held
	held = null
	var tw := create_tween()
	tw.tween_method(func(w: float):
		var p := at.origin.lerp(middle, w)
		p.y = lerpf(at.origin.y, middle.y, w * w)
		thing.transform = Transform3D(Basis(a.slerp(b, w)).scaled_local(size), p), 0.0, 1.0, 0.45)


## Bends the hips and knees after the clip has posed the legs, to sit a horse.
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


## Lays a man on his front, propped on his elbows, and makes him crawl; or keeps
## him low when he walks bent over. There are no clips for these: it works on
## whatever the clip has just posed.
class LowPose:
	extends SkeletonModifier3D
	var limp := 0.0                 # 1: dead, head and chest on the ground
	var _prone := 0.0
	var _stoop := 0.0
	var _crawl := 0.0
	var _phase := 0.0
	const LIE_HIPS := Vector3(0, 0.13, -0.25)     # figure space, metres
	const STOOP_M := 0.34
	const TRUNK := ["Spine02", "Spine01", "Spine", "neck", "Head"]

	func advance(delta: float, stance: int, speed: float) -> void:
		_prone = move_toward(_prone, 1.0 if stance == BattleSim.PRONE else 0.0, delta / LIE_DOWN_S)
		_stoop = move_toward(_stoop, 1.0 if stance == BattleSim.KNEEL and speed > 0.0 else 0.0, delta / 0.25)
		_crawl = move_toward(_crawl, 1.0 if speed > 0.0 else 0.0, delta / 0.2)
		_phase += speed * delta * TAU / 0.9       # a pull of each leg every 0.9 m

	func _process_modification() -> void:
		var sk := get_skeleton()
		if sk == null:
			return
		if _stoop > 0.0:
			_walk_low(sk, _stoop)
		if _prone > 0.0:
			_lie(sk, smoothstep(0.0, 1.0, _prone))

	## Drops the hips, leaves the feet where the clip put them, and leans forward.
	func _walk_low(sk: Skeleton3D, w: float) -> void:
		var feet := {}
		for side in ["Left", "Right"]:
			feet[side] = sk.get_bone_global_pose(sk.find_bone(side + "Foot"))
		var hips := sk.find_bone("Hips")
		var k := _units(sk)
		sk.set_bone_pose_position(hips, sk.get_bone_pose_position(hips) - Vector3(0, STOOP_M * w * k, 0))
		_turn(sk, "Spine02", Basis(Vector3.RIGHT, 0.6 * w))
		_turn(sk, "neck", Basis(Vector3.RIGHT, -0.45 * w))
		for side in feet:
			var foot: Transform3D = feet[side]
			_bend_leg(sk, side, foot.origin)
			var i := sk.find_bone(side + "Foot")
			var up := sk.get_bone_global_pose(sk.get_bone_parent(i))
			sk.set_bone_pose_rotation(i, (up.basis.orthonormalized().inverse() * foot.basis.orthonormalized()).get_rotation_quaternion())

	func _bend_leg(sk: Skeleton3D, side: String, to: Vector3) -> void:
		var a := sk.get_bone_global_pose(sk.find_bone(side + "UpLeg")).origin
		var b := sk.get_bone_global_pose(sk.find_bone(side + "Leg")).origin
		var c := sk.get_bone_global_pose(sk.find_bone(side + "Foot")).origin
		var l1 := a.distance_to(b)
		var l2 := b.distance_to(c)
		var d := clampf(a.distance_to(to), absf(l1 - l2) + 0.01, l1 + l2 - 0.01)
		var dir := (to - a).normalized()
		var along := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
		var ahead := Vector3(0, 0, 1)
		var knee := a + dir * along + (ahead - dir * ahead.dot(dir)).normalized() * sqrt(maxf(0.0, l1 * l1 - along * along))
		_turn(sk, side + "UpLeg", Basis(Quaternion((b - a).normalized(), (knee - a).normalized())))
		var b2 := sk.get_bone_global_pose(sk.find_bone(side + "Leg")).origin
		var c2 := sk.get_bone_global_pose(sk.find_bone(side + "Foot")).origin
		_turn(sk, side + "Leg", Basis(Quaternion((c2 - b2).normalized(), (a + dir * d - b2).normalized())))

	func _lie(sk: Skeleton3D, w: float) -> void:
		var k := _units(sk)
		var hips := sk.find_bone("Hips")
		var up := 1.0 - limp                       # how far he props himself up
		for n in LEG_BONES + TRUNK:                        # not the clip's shifting of weight
			var i := sk.find_bone(n)
			sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i).slerp(sk.get_bone_rest(i).basis.get_rotation_quaternion(), w))
		sk.set_bone_pose_position(hips, sk.get_bone_pose_position(hips).lerp(LIE_HIPS * k, w))
		_turn(sk, "Hips", Basis(Vector3.RIGHT, deg_to_rad(86.0) * w))
		_turn(sk, "Spine02", Basis(Vector3.RIGHT, deg_to_rad(-14.0) * up * w))
		_turn(sk, "Spine01", Basis(Vector3.RIGHT, deg_to_rad(-10.0) * up * w))
		_turn(sk, "neck", Basis(Vector3.RIGHT, deg_to_rad(-25.0) * up * w))
		_turn(sk, "Head", Basis(Vector3.RIGHT, deg_to_rad(-25.0) * up * w))
		for side in [["Left", 1.0, 0.0], ["Right", -1.0, PI]]:
			# Crawling, each leg in turn draws its knee up to the side and pushes.
			var pull := maxf(0.0, sin(_phase + side[2])) * _crawl * up
			_turn(sk, side[0] + "UpLeg", Basis(Vector3.UP, side[1] * -deg_to_rad(10.0 + 45.0 * pull) * w))
			_turn(sk, side[0] + "Leg", Basis(Vector3.UP, side[1] * deg_to_rad(70.0 * pull) * w))
			_turn(sk, side[0] + "Foot", Basis(Vector3.RIGHT, deg_to_rad(60.0) * w))

	## Skeleton units per metre: the armature is scaled down to figure size.
	func _units(sk: Skeleton3D) -> float:
		return 1.0 / (sk.global_basis.get_scale().x / maxf(0.001, _figure_scale(sk)))

	func _figure_scale(sk: Skeleton3D) -> float:
		var n: Node = sk
		while n != null and not n is UnitFigure:
			n = n.get_parent()
		return (n as Node3D).global_basis.get_scale().x if n != null else 1.0

	## Turns a bone by r in skeleton space, about its own origin.
	func _turn(sk: Skeleton3D, bone: String, r: Basis) -> void:
		var b := sk.find_bone(bone)
		var g := sk.get_bone_global_pose(b)
		var p := sk.get_bone_parent(b)
		var pg := sk.get_bone_global_pose(p) if p >= 0 else Transform3D()
		sk.set_bone_pose_rotation(b, (pg.basis.orthonormalized().inverse() * r * g.basis.orthonormalized()).get_rotation_quaternion())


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
	var weight := 1.0              # 0 lets go of the rifle
	var pitch := 0.0               # of the shot, up from level
	var kick := 0.0                # recoil, dies away by itself
	var reload_t := -1.0           # seconds into a reload, or -1
	var _raised := 0.0             # 0 carried, 1 at the shoulder
	var _turn_was := 0.0
	var _last_dir := {}
	const RAISE_S := 0.18
	const LOWER_S := 0.35
	const RELOAD_S := 1.5
	const BUTT := Vector3(0.62, 0.02, 0)          # where the stock meets the shoulder (rifle model)
	const POCKET := Vector3(0.05, 0.03, 0.07)     # of the shoulder, from its joint (figure space, metres)
	const CHEEK := 0.085                          # from the middle of his head to the middle of the stock
	const BONES := ["Spine", "Head", "RightArm", "RightForeArm", "RightHand", "LeftArm", "LeftForeArm", "LeftHand"]
	const MAX_TURN := 0.75             # radians the chest may turn to bring the left hand to the forend
	const MAX_SLIDE := 0.13            # metres the left hand may come back along it

	func advance(delta: float, up: bool) -> void:
		_raised = move_toward(_raised, 1.0 if up else 0.0, delta / (RAISE_S if up else LOWER_S))
		kick = maxf(0.0, kick - delta * 9.0)
		if reload_t >= 0.0:
			reload_t += delta
			if reload_t > RELOAD_S:
				reload_t = -1.0

	## The rifle at the shoulder, sights level with the eye, toward the target.
	func _shouldered(sk: Skeleton3D) -> Transform3D:
		var k := rifle_rest.basis.x.length()
		var tilt := pitch + kick * 0.07
		var d := Vector3(0, sin(tilt), cos(tilt))
		var u := Vector3(0, cos(tilt), -sin(tilt))
		var b := Basis(-d, u, (-d).cross(u))
		var joint := sk.get_bone_global_pose(sk.find_bone("RightArm")).origin
		var butt := joint + (POCKET - d * kick * 0.045) * k
		# Beside his cheek, never through his jaw.
		var head := sk.get_bone_global_pose(sk.find_bone("Head")).origin
		butt.x = minf(butt.x, head.x - CHEEK * k)
		return Transform3D(b.scaled(Vector3.ONE * k), butt - b * BUTT * k)

	## Which way the palm faces in the rest pose (skeleton space); flip to fix palms.
	var palm_rest := Vector3(0, -1, 0)

	func _process_modification() -> void:
		var sk := get_skeleton()
		if sk == null or weight <= 0.0:
			return
		var before := {}
		if weight < 1.0:
			for n in BONES:
				before[n] = sk.get_bone_pose_rotation(sk.find_bone(n))
		# The rifle moves with the chest but only follows part of its turn, so a
		# leaning run doesn't tip the muzzle up.
		var sp := sk.get_bone_global_pose(sk.find_bone("Spine"))
		var turn := Quaternion.IDENTITY.slerp((sp.basis.orthonormalized() * spine_rest.basis.orthonormalized().inverse()).get_rotation_quaternion(), FOLLOW_TURN)
		var rel := rifle_rest.origin - spine_rest.origin
		var to_sk := Transform3D(Basis(turn) * rifle_rest.basis, sp.origin + Basis(turn) * rel)
		var a := smoothstep(0.0, 1.0, _raised)
		var s := to_sk.basis.x.length()
		var q0 := to_sk.basis.get_rotation_quaternion()
		var carried := to_sk.origin
		var slide := 0.0
		# The left arm must reach the forend: he turns that shoulder forward, holds
		# nearer the breech, and at the ready brings the rifle in.
		var turned := 0.0
		var spare := 0.0
		if a > 0.0 and _turn_was > 0.0:              # start from last frame's turn
			turned = _turn_was
			_turn_chest(sk, turned * a)
		for i in 5:
			if a > 0.0:
				var sh := _shouldered(sk)
				to_sk = Transform3D(Basis(q0.slerp(sh.basis.get_rotation_quaternion(), a)).scaled(Vector3.ONE * s), carried.lerp(sh.origin, a))
			else:
				to_sk.origin = carried
			var short := _left_short(sk, to_sk, s, slide)
			if short <= 0.0:
				if i == 0:
					spare = -short - 0.01            # a centimetre of slack, so he holds still
				break
			if a > 0.0 and turned < MAX_TURN:
				var more := minf(short / 0.30, MAX_TURN - turned)
				_turn_chest(sk, more * a)
				turned += more
			if a < 1.0:
				var in_by := (sk.get_bone_global_pose(sk.find_bone("LeftArm")).origin - to_sk * grip_l).normalized()
				carried += in_by * short * s * (1.0 - a) * 0.8
			if i > 0:
				slide = minf(slide + short, MAX_SLIDE)
		_turn_was = maxf(0.0, turned - clampf(spare * 1.5, 0.0, 0.03)) if a > 0.0 else 0.0
		if a > 0.0:
			_sight(sk, a)
		if rifle != null:
			holder.transform = to_sk
		var k := to_sk.basis.x.length()                   # skeleton units per metre
		var ax := (to_sk.basis * Vector3(-1, 0, 0)).normalized()   # toward the muzzle
		var up := (to_sk.basis * Vector3(0, 1, 0)).normalized()
		var left := up.cross(ax).normalized()                     # the rifle's left side
		# Right hand: palm on the right side of the wrist of the stock, fingers
		# down and forward round it. Left hand: forend lying across the palm,
		# fingers across to the right side.
		var fr := (-up * lerpf(0.75, 0.4, a) + ax * lerpf(0.45, 0.85, a) + left * 0.25).normalized()
		var nr := left
		var fl := (-left * 0.65 + ax * 0.6 + up * 0.15).normalized()
		var nl := (up - fl * up.dot(fl)).normalized()
		var gr := to_sk * grip_r
		var gl := to_sk * (grip_l + Vector3(slide, 0, 0))
		var wr := gr - nr * 0.028 * k - fr * 0.065 * k
		var wl := gl - nl * 0.035 * k - fl * 0.045 * k
		if reload_t >= 0.0:
			# Twice from the pouch on his belt to the breech, then back to the stock.
			var w := reload_t / RELOAD_S
			var hip := sk.get_bone_global_pose(sk.find_bone("Hips")).origin + Vector3(-0.17, 0.08, 0.16) * k
			var breech := to_sk * Vector3(0.12, 0.12, 0.0) - fr * 0.065 * k
			var there := (sin(w * TAU * 2.0 - PI / 2.0) + 1.0) * 0.5
			var busy := smoothstep(0.0, 0.12, w) * (1.0 - smoothstep(0.88, 1.0, w))
			wr = wr.lerp(breech.lerp(hip, there), busy)
		# At the shoulder the right elbow comes up and out, so the wrist stays straight.
		var pr := Vector3(-0.6, -1, -0.3).lerp(Vector3(-1, -0.45, -0.1), a)
		_grip(sk, "Right", wr, fr, nr, pr, 0.065 * k)
		_grip(sk, "Left", wl, fl, nl, Vector3(0.6, -1, -0.1), 0.045 * k)
		for n in before:
			var i := sk.find_bone(n)
			sk.set_bone_pose_rotation(i, (before[n] as Quaternion).slerp(sk.get_bone_pose_rotation(i), weight))

	## Metres the left arm falls short of its place on the rifle.
	func _left_short(sk: Skeleton3D, at: Transform3D, s: float, slide: float) -> float:
		var sh := sk.get_bone_global_pose(sk.find_bone("LeftArm")).origin
		var el := sk.get_bone_global_pose(sk.find_bone("LeftForeArm")).origin
		var ha := sk.get_bone_global_pose(sk.find_bone("LeftHand")).origin
		var palm := at * (grip_l + Vector3(slide, -0.035, 0))
		return (sh.distance_to(palm) - sh.distance_to(el) - el.distance_to(ha)) / s - 0.025

	## Eyes along the sights: lifts a bowed head, with the cheek laid a little to the stock.
	func _sight(sk: Skeleton3D, share: float) -> void:
		var h := sk.find_bone("Head")
		var now := sk.get_bone_global_pose(h).basis.orthonormalized()
		var level := Basis(Vector3.RIGHT, -pitch) * Basis(Vector3.BACK, 0.08) * sk.get_bone_global_rest(h).basis.orthonormalized()
		var to := Basis(now.get_rotation_quaternion().slerp(level.get_rotation_quaternion(), share))
		var pg := sk.get_bone_global_pose(sk.get_bone_parent(h)).basis.orthonormalized()
		sk.set_bone_pose_rotation(h, (pg.inverse() * to).get_rotation_quaternion())

	## Brings the left shoulder forward; the face stays on the target.
	func _turn_chest(sk: Skeleton3D, by: float) -> void:
		var c := sk.find_bone("Spine")
		var h := sk.find_bone("Head")
		var face := sk.get_bone_global_pose(h).basis
		for b in [[c, Basis(Vector3.UP, -by) * sk.get_bone_global_pose(c).basis], [h, face]]:
			var pg := sk.get_bone_global_pose(sk.get_bone_parent(b[0])).basis
			sk.set_bone_pose_rotation(b[0], (pg.inverse() * b[1]).get_rotation_quaternion())

	const WRIST_BEND := 0.6           # radians, the most a hand may bend from its forearm
	const FOREARM_TWIST := 0.75        # share of the hand's turn that the forearm takes

	## Puts a hand at wrist, then eases its direction f toward the forearm's until
	## the wrist bends no further than a man's does. The palm stays on the grip.
	func _grip(sk: Skeleton3D, side: String, wrist: Vector3, f: Vector3, n: Vector3, pole: Vector3, palm: float) -> void:
		var fa := sk.find_bone(side + "ForeArm")
		var ha := sk.find_bone(side + "Hand")
		var hold := wrist + f * palm
		var g: Vector3 = _last_dir.get(side, f)      # last frame's answer is nearly right
		for i in 3:
			var was := g
			_reach(sk, side + "Arm", side + "ForeArm", side + "Hand", hold - g * palm, pole)
			var arm := (sk.get_bone_global_pose(ha).origin - sk.get_bone_global_pose(fa).origin).normalized()
			var bend := arm.angle_to(f)
			g = f if bend <= WRIST_BEND else arm.slerp(f, WRIST_BEND / bend).normalized()
			if was.distance_squared_to(g) < 0.0002:
				break
		_last_dir[side] = g
		_orient(sk, side + "ForeArm", side + "Hand", g, n)
		# The forearm rolls with the hand, or the sleeve wrings at the wrist.
		var fg := sk.get_bone_global_pose(fa)
		var hg := sk.get_bone_global_pose(ha)
		var axis := (hg.origin - fg.origin).normalized()
		var rest := fg.basis.orthonormalized() * Basis(sk.get_bone_rest(ha).basis.get_rotation_quaternion())
		var q := (hg.basis.orthonormalized() * rest.inverse()).get_rotation_quaternion()
		var twist := wrapf(2.0 * atan2(Vector3(q.x, q.y, q.z).dot(axis), q.w), -PI, PI)
		var pg := sk.get_bone_global_pose(sk.get_bone_parent(fa))
		var ng := Transform3D(Basis(axis, twist * FOREARM_TWIST) * fg.basis, fg.origin)
		sk.set_bone_pose_rotation(fa, (pg.affine_inverse() * ng).basis.get_rotation_quaternion())
		_orient(sk, side + "ForeArm", side + "Hand", g, n)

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


## The left arm behind a shield. The shield goes with the chest, not with the swing of the arm.
class ShieldArm:
	extends ArmCarry

	func _process_modification() -> void:
		var sk := get_skeleton()
		if sk == null or rifle == null or weight <= 0.0:
			return
		var sp := sk.get_bone_global_pose(sk.find_bone("Spine"))
		var turn := sp.basis.orthonormalized() * spine_rest.basis.orthonormalized().inverse()
		var at := Transform3D(turn * rifle_rest.basis, sp.origin + turn * (rifle_rest.origin - spine_rest.origin))
		holder.transform = at
		_reach(sk, "LeftArm", "LeftForeArm", "LeftHand", at * Vector3(0, 0, -0.09), Vector3(0.8, -1, 0))


## A pistol: the clip carries the arm, with the muzzle along the fingers, until he
## aims; then the arm goes out toward the target and the left hand steadies it.
## Kneeling he holds it ready in both hands, muzzle down.
class PistolArm:
	extends ArmCarry
	var scale_up := 100.0          # skeleton units per metre
	var low := false               # kneeling
	var _low_w := 0.0

	func advance(delta: float, up: bool) -> void:
		super(delta, up)
		_low_w = move_toward(_low_w, 1.0 if low else 0.0, delta / 0.25)

	func _process_modification() -> void:
		var sk := get_skeleton()
		if sk == null:
			return
		var hand := sk.find_bone("RightHand")
		var up_w := smoothstep(0.0, 1.0, _raised)
		var a := maxf(up_w, _low_w) * weight
		if reload_t >= 0.0:
			up_w = 0.0
			a = maxf(a, sin(clampf(reload_t / RELOAD_S, 0.0, 1.0) * PI))
		if a > 0.0:
			var clip := {}
			for n in BONES:
				clip[n] = sk.get_bone_pose_rotation(sk.find_bone(n))
			var tilt := lerpf(-0.75, pitch + kick * 0.16, up_w)
			var d := Vector3(0, sin(tilt), cos(tilt))
			var joint := sk.get_bone_global_pose(sk.find_bone("RightArm")).origin
			var wrist := joint + (d * lerpf(0.36, 0.42, up_w) + Vector3(0.12, 0.04, 0) - d * kick * 0.04) * scale_up
			_reach(sk, "RightArm", "RightForeArm", "RightHand", wrist, Vector3(-0.5, -1, 0))
			_orient(sk, "RightForeArm", "RightHand", d, Vector3(1, 0, 0))
			# The left hand comes in from below and wraps the right one.
			var in_f := (d * 0.75 + Vector3(-0.65, 0.1, 0)).normalized()
			_reach(sk, "LeftArm", "LeftForeArm", "LeftHand", wrist + (d * 0.02 + Vector3(0.075, -0.035, 0)) * scale_up, Vector3(0.6, -1, 0))
			_orient(sk, "LeftForeArm", "LeftHand", in_f, Vector3(-0.7, 0.3, 0.0))
			for n in clip:
				var i := sk.find_bone(n)
				sk.set_bone_pose_rotation(i, (clip[n] as Quaternion).slerp(sk.get_bone_pose_rotation(i), a))
		if rifle == null:
			return
		# Muzzle (model -X) along the fingers, its left side toward the palm.
		var rest := sk.get_bone_global_rest(hand)
		var rb := rest.basis.orthonormalized()
		var f_rest := (rest.origin - sk.get_bone_global_rest(sk.find_bone("RightForeArm")).origin).normalized()
		var now := sk.get_bone_global_pose(hand)
		var turn := now.basis.orthonormalized() * rb.inverse()
		var f := (turn * f_rest).normalized()
		var palm := turn * (palm_rest - f_rest * palm_rest.dot(f_rest)).normalized()
		var up := f.cross(palm).normalized()
		holder.transform = Transform3D(Basis(-f, up, (-f).cross(up)).scaled(Vector3.ONE * scale_up),
			now.origin + (f * 0.075 + palm * 0.030) * scale_up)


## A pistol in the left hand. The arm swings with the clip until he aims: then
## it comes up straight from the shoulder. Uses ArmCarry's reaching.
class OffHandArm:
	extends ArmCarry
	var per_metre := 100.0         # skeleton units
	func relax() -> void:
		_raised = 0.0
		reload_t = -1.0

	const SIZE := 1.25                             # a big hand, or it swallows the pistol
	const REACH := Vector3(-0.10, 0.03, 0.47)      # wrist from the shoulder when aiming (figure space)

	func _process_modification() -> void:
		var sk := get_skeleton()
		if sk == null:
			return
		var k := per_metre
		var a := smoothstep(0.0, 1.0, _raised)
		var hand := sk.find_bone("LeftHand")
		if a > 0.0 or reload_t >= 0.0:
			var was := {}
			for n in ["LeftArm", "LeftForeArm", "LeftHand"]:
				was[n] = sk.get_bone_pose_rotation(sk.find_bone(n))
			var tilt := pitch + kick * 0.35
			var f := Vector3(0, sin(tilt), cos(tilt))
			var to := sk.get_bone_global_pose(sk.find_bone("LeftArm")).origin + (Vector3(REACH.x, REACH.y, 0) + f * REACH.z) * k
			if reload_t >= 0.0:
				# Down in front of his belt, muzzle up, while the sword hand feeds it.
				a = smoothstep(0.0, 0.15, reload_t / RELOAD_S) * (1.0 - smoothstep(0.85, 1.0, reload_t / RELOAD_S))
				to = sk.get_bone_global_pose(sk.find_bone("Hips")).origin + Vector3(0.12, 0.22, 0.30) * k
				f = Vector3(-0.35, 0.5, 0.8).normalized()
			_reach(sk, "LeftArm", "LeftForeArm", "LeftHand", to, Vector3(0.5, -1, 0))
			_orient(sk, "LeftForeArm", "LeftHand", f, Vector3(-1, 0, 0))
			for n in was:
				var i := sk.find_bone(n)
				sk.set_bone_pose_rotation(i, (was[n] as Quaternion).slerp(sk.get_bone_pose_rotation(i), a))
		if rifle == null:
			return
		# In the fist: barrel along the fingers' line, sights on the thumb's side.
		var hr := sk.get_bone_global_rest(hand)
		var f_rest := (hr.origin - sk.get_bone_global_rest(sk.find_bone("LeftForeArm")).origin).normalized()
		var turn := sk.get_bone_global_pose(hand).basis.orthonormalized() * hr.basis.orthonormalized().inverse()
		var fwd := (turn * f_rest).normalized()
		var palm := turn * palm_rest
		palm = (palm - fwd * palm.dot(fwd)).normalized()
		var up := palm.cross(fwd)
		# Pistol models: muzzle -X, sights +Y, the grip at the origin.
		var b := Basis(-fwd, up, (-fwd).cross(up))
		var at := sk.get_bone_global_pose(hand).origin + (fwd * 0.085 + palm * 0.03) * k
		holder.transform = Transform3D(b.scaled(Vector3.ONE * k * SIZE), at)


## Points a spear or sword where he means it, whatever the clip does with the
## wrist: the grip stays in the palm.
class WeaponPoint:
	extends SkeletonModifier3D
	var weapon: Node3D
	var hold := Transform3D()      # in the hand, as carried
	var grip := Vector3.ZERO       # weapon model space
	var front := Vector3.UP        # weapon model space
	var upright := Vector3.UP      # directions in skeleton space
	var forward := Vector3.BACK
	var _dir := Vector3.UP
	var _want := 0.0
	var _w := 0.0

	func aim_at(dir: Vector3, w: float) -> void:
		if w > 0.0:
			_dir = dir.normalized()
		_want = w

	func advance(delta: float) -> void:
		_w = move_toward(_w, _want, delta / 0.12)

	func _process_modification() -> void:
		if weapon == null:
			return
		if _w <= 0.0:
			weapon.transform = hold
			return
		var sk := get_skeleton()
		var hand := sk.get_bone_global_pose(sk.find_bone("RightHand"))
		var now := hand * hold
		var q := Quaternion((now.basis * front).normalized(), _dir)
		var b := Basis(Quaternion.IDENTITY.slerp(q, _w)) * now.basis
		weapon.transform = hand.affine_inverse() * Transform3D(b, now * grip - b * grip)


## Snaps the chest away from a hit, on top of whatever clip is playing.
class Jolt:
	extends SkeletonModifier3D
	var _axis := Vector3.RIGHT
	var _w := 0.0

	func hit(dir: Vector3) -> void:       # figure space
		_axis = Vector3.UP.cross(Vector3(dir.x, 0, dir.z)).normalized() if Vector2(dir.x, dir.z).length() > 0.01 else Vector3.RIGHT
		_w = 1.0

	func advance(delta: float) -> void:
		_w = maxf(0.0, _w - delta * 3.5)

	func _process_modification() -> void:
		if _w <= 0.0 or not _axis.is_normalized():
			return
		var sk := get_skeleton()
		var i := sk.find_bone("Spine01")
		var g := sk.get_bone_global_pose(i)
		var pg := sk.get_bone_global_pose(sk.get_bone_parent(i))
		sk.set_bone_pose_rotation(i, (pg.basis.inverse() * Basis(_axis, 0.35 * _w * _w) * g.basis).get_rotation_quaternion())
