## Tactics camera: orbit around a point on the ground.
## WASD / arrows pan, Q/E rotate, mouse wheel zooms, right or middle drag
## rotates and tilts, Home resets.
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

var _home: Array


func _ready() -> void:
	_home = [target, yaw_deg, pitch_deg, distance]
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
	if Input.is_key_pressed(KEY_Q):
		yaw_deg += 70.0 * delta
	if Input.is_key_pressed(KEY_E):
		yaw_deg -= 70.0 * delta
	if move != Vector2.ZERO:
		var speed := pan_speed * (0.4 + distance / max_distance)
		var fwd := Vector3(-sin(deg_to_rad(yaw_deg)), 0, -cos(deg_to_rad(yaw_deg)))
		var right := Vector3(-fwd.z, 0, fwd.x)
		target += (right * move.x - fwd * move.y) * speed * delta
	target.x = clampf(target.x, bounds.position.x, bounds.end.x)
	target.z = clampf(target.z, bounds.position.z, bounds.end.z)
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
		target = _home[0]
		yaw_deg = _home[1]
		pitch_deg = _home[2]
		distance = _home[3]


func _apply() -> void:
	var yaw := deg_to_rad(yaw_deg)
	var pitch := deg_to_rad(pitch_deg)
	var offset := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * distance
	position = target + offset
	look_at(target, Vector3.UP)
