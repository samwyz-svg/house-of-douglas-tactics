## Tactics camera: orbit around a point on the ground.
## WASD / arrows pan, Q/E rotate, mouse wheel zooms, right or middle drag
## rotates and tilts, Home resets.
## The battle can also glide it to the action, cut to a close-up and back, and
## shake it. Any pan by the player cancels a glide.
class_name OrbitCamera
extends Camera3D

@export var target := Vector3(48, 2, 70)
@export var yaw_deg := 0.0
@export var pitch_deg := 52.0
@export var distance := 60.0
@export var min_distance := 6.0
@export var max_distance := 140.0
@export var pan_speed := 30.0
@export var bounds := AABB(Vector3(0, 0, 0), Vector3(96, 16, 96))

const CLOSE_FOV := 48.0
const SHAKE_DECAY := 5.5           # per second

## True once the player has panned since the last call to allow_glide().
var player_took_over := false

var _home: Array
var _wide_fov := 75.0
var _glide: Tween
var _close := false
var _close_pos := Vector3.ZERO
var _close_look := Vector3.ZERO
var _shake := 0.0
var _shake_t := 0.0


func _ready() -> void:
	_home = [target, yaw_deg, pitch_deg, distance]
	_wide_fov = fov
	_apply()


func _process(delta: float) -> void:
	var move := Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		move.y -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		move.y += 1
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		move.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		move.x += 1
	# The player's own camera keys ignore slow motion and fast forward.
	var real := delta / maxf(Engine.time_scale, 0.001)
	if Input.is_key_pressed(KEY_Q):
		yaw_deg += 70.0 * real
	if Input.is_key_pressed(KEY_E):
		yaw_deg -= 70.0 * real
	if move != Vector2.ZERO:
		player_took_over = true
		_stop_glide()
		var speed := pan_speed * (0.4 + distance / max_distance)
		var fwd := Vector3(-sin(deg_to_rad(yaw_deg)), 0, -cos(deg_to_rad(yaw_deg)))
		var right := Vector3(-fwd.z, 0, fwd.x)
		target += (right * move.x - fwd * move.y) * speed * real
	_shake = maxf(0.0, _shake - SHAKE_DECAY * _shake * real - 0.02 * real)
	_shake_t += real
	_apply()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			distance = maxf(min_distance, distance * 0.9)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			distance = minf(max_distance, distance * 1.1)
	elif event is InputEventMouseMotion and (event.button_mask & (MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_MIDDLE)):
		yaw_deg -= event.relative.x * 0.3
		pitch_deg = clampf(pitch_deg + event.relative.y * 0.3, 15.0, 85.0)
	elif event is InputEventKey and event.pressed and event.keycode == KEY_HOME:
		_stop_glide()
		target = _home[0]
		yaw_deg = _home[1]
		pitch_deg = _home[2]
		distance = _home[3]


func allow_glide() -> void:
	player_took_over = false


## Slides the view to a point on the ground, keeping the player's angle and zoom.
func glide_to(point: Vector3, seconds := 0.45) -> void:
	if player_took_over:
		return
	_stop_glide()
	_glide = create_tween()
	_glide.tween_property(self, "target", point, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Cuts to a fixed close view until end_close_up().
func close_up(from: Vector3, look: Vector3) -> void:
	_close = true
	_close_pos = from
	_close_look = look
	fov = CLOSE_FOV
	_apply()


func end_close_up() -> void:
	_close = false
	fov = _wide_fov
	_apply()


func in_close_up() -> bool:
	return _close


## strength 1 is a heavy jolt. Repeated calls keep the strongest, not the sum.
func shake(strength: float) -> void:
	_shake = maxf(_shake, strength)


func _stop_glide() -> void:
	if _glide != null:
		_glide.kill()
		_glide = null


func _apply() -> void:
	target.x = clampf(target.x, bounds.position.x, bounds.end.x)
	target.z = clampf(target.z, bounds.position.z, bounds.end.z)
	var reach := distance
	if _close:
		position = _close_pos
		look_at(_close_look, Vector3.UP)
		reach = 9.0
	else:
		var yaw := deg_to_rad(yaw_deg)
		var pitch := deg_to_rad(pitch_deg)
		var offset := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * distance
		position = target + offset
		look_at(target, Vector3.UP)
	# Shake by shifting the frame, so aim and mouse picking stay put. Scaled with
	# distance to look the same size on screen at any zoom.
	var amp := _shake * reach * 0.012
	h_offset = sin(_shake_t * 71.0) * amp
	v_offset = sin(_shake_t * 53.0 + 1.3) * amp
