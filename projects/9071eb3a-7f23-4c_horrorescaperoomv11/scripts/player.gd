class_name PlayerController
extends CharacterBody3D

## First-person mobile horror player controller.
## Features capsule collision on CharacterBody3D, smooth acceleration/gravity,
## head-bobbing footsteps, independent joystick + swipe look, and a hand-held
## 3D SpotLight3D torch with subtle inertial sway & flicker.

@export var walk_speed: float = 3.85
@export var accel: float = 11.0
@export var decel: float = 13.0
@export var gravity_strength: float = 18.0
@export var look_sensitivity: float = 0.0042

var can_control: bool = false
var torch_on: bool = true
var move_input: Vector2 = Vector2.ZERO

var _yaw: float = 0.0
var _pitch: float = 0.0
var _bob_time: float = 0.0
var _last_step_phase: float = 0.0
var _torch_base_energy: float = 4.2
var _flicker_timer: float = 0.0
var _flicker_dip: float = 1.0
var _head_base_y: float = 1.60
var _rng := RandomNumberGenerator.new()

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var torch_rig: Node3D = $Head/TorchRig
@onready var spot_light: SpotLight3D = $Head/TorchRig/SpotLight3D
@onready var torch_model: Node3D = $Head/TorchRig/FlashlightModel


func _ready() -> void:
	_rng.randomize()
	_head_base_y = head.position.y
	_yaw = rotation.y
	_pitch = head.rotation.x
	_update_torch_visuals()


func reset_to(spawn_pos: Vector3, yaw_rad: float = 0.0, pitch_rad: float = -0.05) -> void:
	global_position = spawn_pos
	velocity = Vector3.ZERO
	move_input = Vector2.ZERO
	_yaw = yaw_rad
	_pitch = pitch_rad
	rotation.y = _yaw
	head.rotation.x = _pitch
	head.position.y = _head_base_y
	torch_rig.rotation = Vector3.ZERO
	torch_on = true
	_update_torch_visuals()


func set_move_input(vec: Vector2) -> void:
	move_input = vec.limit_length(1.0)


func apply_look_delta(pixel_delta: Vector2) -> void:
	if not can_control:
		return
	_yaw -= pixel_delta.x * look_sensitivity
	_pitch = clampf(_pitch - pixel_delta.y * look_sensitivity, deg_to_rad(-72.0), deg_to_rad(72.0))
	rotation.y = _yaw
	head.rotation.x = _pitch


func toggle_torch() -> bool:
	torch_on = not torch_on
	_update_torch_visuals()
	AudioManager.play_sfx("torch_click", 0.06)
	return torch_on


func _update_torch_visuals() -> void:
	if spot_light:
		spot_light.visible = torch_on
		spot_light.light_energy = _torch_base_energy if torch_on else 0.0


func _physics_process(delta: float) -> void:
	# Always keep grounded with proper gravity so player never floats or clips
	if not is_on_floor():
		velocity.y -= gravity_strength * delta
	elif velocity.y < 0.0:
		velocity.y = -0.1

	var combined_input := Vector2.ZERO
	if can_control:
		combined_input = move_input
		# Desktop keyboard fallback for fast testing
		var kb := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
		if kb.length_squared() > 0.01:
			combined_input = kb.limit_length(1.0)

	var forward := -global_transform.basis.z
	var right := global_transform.basis.x
	forward.y = 0.0
	right.y = 0.0
	forward = forward.normalized()
	right = right.normalized()

	var desired_dir := (right * combined_input.x + forward * (-combined_input.y))
	if desired_dir.length_squared() > 0.001:
		desired_dir = desired_dir.normalized()

	var target_vx := desired_dir.x * walk_speed * combined_input.length()
	var target_vz := desired_dir.z * walk_speed * combined_input.length()
	var rate := accel if desired_dir.length_squared() > 0.01 else decel

	velocity.x = lerpf(velocity.x, target_vx, minf(1.0, rate * delta))
	velocity.z = lerpf(velocity.z, target_vz, minf(1.0, rate * delta))

	move_and_slide()

	# Failsafe: never drop below floor plane
	if global_position.y < -0.5:
		global_position.y = 0.05
		velocity.y = 0.0

	_update_head_bob_and_torch(delta)


func _update_head_bob_and_torch(delta: float) -> void:
	var horiz_speed := Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and horiz_speed > 0.35 and can_control:
		var freq := 8.8 * clampf(horiz_speed / walk_speed, 0.55, 1.15)
		_bob_time += delta * freq
		var bob_y := sin(_bob_time) * 0.048
		var bob_x := cos(_bob_time * 0.5) * 0.025
		head.position.y = lerpf(head.position.y, _head_base_y + bob_y, minf(1.0, delta * 14.0))
		head.position.x = lerpf(head.position.x, bob_x, minf(1.0, delta * 12.0))

		# Trigger footstep audio at each trough of bob cycle
		var step_phase := sin(_bob_time - 0.6)
		if _last_step_phase >= 0.0 and step_phase < 0.0:
			AudioManager.play_footstep()
		_last_step_phase = step_phase

		# Hand-held torch sways naturally while walking
		torch_rig.position = torch_rig.position.lerp(
			Vector3(0.24 + bob_x * 0.85, -0.22 + bob_y * 0.9, -0.34),
			minf(1.0, delta * 11.0)
		)
	else:
		# Subtle breathing sway while standing still
		_bob_time += delta * 1.45
		head.position.y = lerpf(head.position.y, _head_base_y + sin(_bob_time) * 0.010, minf(1.0, delta * 5.0))
		head.position.x = lerpf(head.position.x, 0.0, minf(1.0, delta * 6.0))
		torch_rig.position = torch_rig.position.lerp(
			Vector3(0.24, -0.22 + sin(_bob_time) * 0.006, -0.34),
			minf(1.0, delta * 6.0)
		)

	# Atmospheric subtle torch flicker
	if torch_on and spot_light:
		_flicker_timer -= delta
		if _flicker_timer <= 0.0:
			_flicker_timer = _rng.randf_range(0.08, 0.42)
			if _rng.randf() < 0.06:
				_flicker_dip = _rng.randf_range(0.62, 0.84)
			else:
				_flicker_dip = 1.0
		var target_energy := _torch_base_energy * _flicker_dip
		spot_light.light_energy = lerpf(spot_light.light_energy, target_energy, minf(1.0, delta * 22.0))
