extends CharacterBody3D
## Third-person Temple Explorer controller with solid ground physics, virtual joystick, jump, dash & smooth camera follow.

signal health_changed(current_hp: int, max_hp: int)
signal died
signal jumped
signal bounced
signal dashed
signal damaged

@export var move_speed: float = 8.4
@export var dash_speed: float = 16.5
@export var acceleration: float = 16.0
@export var jump_velocity: float = 10.6
@export var max_hp: int = 3
@export var camera_distance: float = 10.8
@export var camera_pitch_deg: float = -29.0

var hp: int = 3
var _gravity: float = 24.0
var _joy_input: Vector2 = Vector2.ZERO
var _jump_buffered: float = 0.0
var _coyote_timer: float = 0.0
var _invuln_timer: float = 0.0
var _dash_timer: float = 0.0
var _dash_cooldown: float = 0.0
var _dash_dir: Vector3 = Vector3.FORWARD
var _cam_yaw: float = 0.0
var _was_on_floor: bool = true
var _active: bool = true
var _flash_timer: float = 0.0
var _body_mat: StandardMaterial3D = null
var _spawn_pos: Vector3 = Vector3(0.0, 1.2, 9.2)

@onready var _visual: Node3D = $Visual
@onready var _body_mesh: MeshInstance3D = $Visual/BodyMesh
@onready var _cam_pivot: Node3D = $CameraPivot
@onready var _spring_arm: SpringArm3D = $CameraPivot/SpringArm3D


func _ready() -> void:
	add_to_group("player")
	_gravity = ProjectSettings.get_setting("physics/3d/default_gravity", 24.0)
	hp = max_hp
	_spawn_pos = global_position

	if _body_mesh and _body_mesh.material_override is StandardMaterial3D:
		_body_mat = _body_mesh.material_override.duplicate() as StandardMaterial3D
		_body_mesh.material_override = _body_mat

	if _cam_pivot:
		_cam_pivot.top_level = true
		_cam_pivot.global_position = global_position + Vector3(0.0, 1.6, 0.0)
		_cam_pivot.rotation = Vector3(deg_to_rad(camera_pitch_deg), _cam_yaw, 0.0)
	if _spring_arm:
		_spring_arm.spring_length = camera_distance

	health_changed.emit(hp, max_hp)


func set_active(enabled: bool) -> void:
	_active = enabled
	if not enabled:
		_joy_input = Vector2.ZERO
		velocity.x = 0.0
		velocity.z = 0.0


func set_virtual_joystick(vec: Vector2) -> void:
	_joy_input = vec.limit_length(1.0)


func trigger_jump() -> void:
	if not _active:
		return
	_jump_buffered = 0.14


func trigger_dash() -> void:
	if not _active or _dash_cooldown > 0.0:
		return
	var dir: Vector3 = _get_wish_direction()
	if dir.length_squared() < 0.01:
		dir = Vector3(sin(_visual.rotation.y), 0.0, cos(_visual.rotation.y))
	_dash_dir = dir.normalized()
	_dash_timer = 0.18
	_dash_cooldown = 1.25
	_visual_squash(Vector3(0.82, 0.85, 1.28))
	dashed.emit()


func get_dash_cooldown_ratio() -> float:
	if _dash_cooldown <= 0.0:
		return 0.0
	return clampf(_dash_cooldown / 1.25, 0.0, 1.0)


func add_camera_yaw(delta_radians: float) -> void:
	_cam_yaw += delta_radians


func bounce_up(power: float = 11.5) -> void:
	velocity.y = power
	_coyote_timer = 0.0
	_visual_squash(Vector3(0.78, 1.28, 0.78))
	bounced.emit()


func take_damage(knock_dir: Vector3) -> void:
	if not _active or _invuln_timer > 0.0:
		return
	hp = maxi(hp - 1, 0)
	_invuln_timer = 1.35
	_flash_timer = 1.35
	velocity.x = knock_dir.x * 10.5
	velocity.z = knock_dir.z * 10.5
	velocity.y = 6.2
	damaged.emit()
	health_changed.emit(hp, max_hp)
	if hp <= 0:
		_active = false
		died.emit()


func _physics_process(delta: float) -> void:
	if _invuln_timer > 0.0:
		_invuln_timer = maxf(_invuln_timer - delta, 0.0)
	if _dash_cooldown > 0.0:
		_dash_cooldown = maxf(_dash_cooldown - delta, 0.0)
	if _jump_buffered > 0.0:
		_jump_buffered = maxf(_jump_buffered - delta, 0.0)

	# Keyboard fallback for desktop testing
	if Input.is_action_just_pressed("jump"):
		trigger_jump()
	if Input.is_action_just_pressed("dash"):
		trigger_dash()

	var on_floor: bool = is_on_floor()
	if on_floor:
		_coyote_timer = 0.12
		if not _was_on_floor and velocity.y < -4.5:
			_visual_squash(Vector3(1.20, 0.78, 1.20))
	else:
		_coyote_timer = maxf(_coyote_timer - delta, 0.0)
		velocity.y -= _gravity * delta
	_was_on_floor = on_floor

	if _active:
		if _jump_buffered > 0.0 and _coyote_timer > 0.0:
			velocity.y = jump_velocity
			_jump_buffered = 0.0
			_coyote_timer = 0.0
			_visual_squash(Vector3(0.80, 1.24, 0.80))
			jumped.emit()

		if _dash_timer > 0.0:
			_dash_timer = maxf(_dash_timer - delta, 0.0)
			velocity.x = _dash_dir.x * dash_speed
			velocity.z = _dash_dir.z * dash_speed
		else:
			var wish_dir: Vector3 = _get_wish_direction()
			var target_vx: float = wish_dir.x * move_speed
			var target_vz: float = wish_dir.z * move_speed
			var accel: float = acceleration if on_floor else acceleration * 0.6
			velocity.x = lerpf(velocity.x, target_vx, clampf(accel * delta, 0.0, 1.0))
			velocity.z = lerpf(velocity.z, target_vz, clampf(accel * delta, 0.0, 1.0))

			if wish_dir.length_squared() > 0.01 and _visual:
				var desired_yaw: float = atan2(wish_dir.x, wish_dir.z)
				_visual.rotation.y = lerp_angle(_visual.rotation.y, desired_yaw, clampf(12.0 * delta, 0.0, 1.0))
	else:
		velocity.x = lerpf(velocity.x, 0.0, clampf(8.0 * delta, 0.0, 1.0))
		velocity.z = lerpf(velocity.z, 0.0, clampf(8.0 * delta, 0.0, 1.0))

	move_and_slide()

	# Extra safety against unexpected fall-through
	if global_position.y < -3.0:
		global_position = _spawn_pos
		velocity = Vector3.ZERO

	# Smoothly return visual scale to neutral
	if _visual:
		_visual.scale = _visual.scale.lerp(Vector3.ONE, clampf(10.0 * delta, 0.0, 1.0))

	# Invulnerability blink feedback
	if _flash_timer > 0.0:
		_flash_timer = maxf(_flash_timer - delta, 0.0)
		var blink: bool = fmod(_flash_timer * 14.0, 2.0) < 1.0
		if _body_mat:
			_body_mat.emission_enabled = blink
			_body_mat.emission = Color(1.0, 0.3, 0.25, 1.0)
			_body_mat.emission_energy_multiplier = 1.4 if blink else 0.0
	elif _body_mat and _body_mat.emission_enabled:
		_body_mat.emission_enabled = false

	# Smooth third-person camera follow
	if _cam_pivot:
		var follow_target: Vector3 = global_position + Vector3(0.0, 1.55, 0.0)
		_cam_pivot.global_position = _cam_pivot.global_position.lerp(follow_target, clampf(8.5 * delta, 0.0, 1.0))
		var target_rot := Vector3(deg_to_rad(camera_pitch_deg), _cam_yaw, 0.0)
		_cam_pivot.rotation.x = lerp_angle(_cam_pivot.rotation.x, target_rot.x, clampf(8.0 * delta, 0.0, 1.0))
		_cam_pivot.rotation.y = lerp_angle(_cam_pivot.rotation.y, target_rot.y, clampf(8.0 * delta, 0.0, 1.0))


func _get_wish_direction() -> Vector3:
	var input_vec: Vector2 = _joy_input
	if input_vec.length_squared() < 0.01:
		var kx: float = Input.get_axis("move_left", "move_right")
		var ky: float = Input.get_axis("move_forward", "move_back")
		input_vec = Vector2(kx, ky).limit_length(1.0)
	if input_vec.length_squared() < 0.005:
		return Vector3.ZERO
	var cam_basis: Basis = Basis(Vector3.UP, _cam_yaw)
	var forward: Vector3 = -cam_basis.z
	var right: Vector3 = cam_basis.x
	forward.y = 0.0
	right.y = 0.0
	var move_dir: Vector3 = right.normalized() * input_vec.x - forward.normalized() * input_vec.y
	return move_dir.normalized() * input_vec.length()


func _visual_squash(target_scale: Vector3) -> void:
	if _visual:
		_visual.scale = target_scale