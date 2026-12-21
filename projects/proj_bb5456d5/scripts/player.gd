extends CharacterBody3D

signal damaged(knockback_dir: Vector3)

@export var move_speed: float = 8.2
@export var acceleration: float = 16.0
@export var friction: float = 14.0
@export var jump_velocity: float = 10.6
@export var gravity: float = 24.0
@export var rotation_speed: float = 12.0
@export var coyote_time: float = 0.14
@export var jump_buffer_time: float = 0.14
@export var invulnerable_duration: float = 1.25

@onready var visual: Node3D = $Visual
@onready var camera_pivot: Node3D = $CameraPivot
@onready var spring_arm: SpringArm3D = $CameraPivot/SpringArm3D

var touch_move: Vector2 = Vector2.ZERO
var input_enabled: bool = true
var coyote_timer: float = 0.0
var jump_buffer_timer: float = 0.0
var invuln_timer: float = 0.0
var run_anim_time: float = 0.0
var spawn_position: Vector3 = Vector3.ZERO
var base_visual_y: float = 0.0

func _ready() -> void:
	spawn_position = global_position
	base_visual_y = visual.position.y
	floor_snap_length = 0.35
	floor_max_angle = deg_to_rad(50.0)

func set_touch_move(vec: Vector2) -> void:
	touch_move = vec.limit_length(1.0)

func request_jump() -> void:
	if input_enabled:
		jump_buffer_timer = jump_buffer_time

func set_input_enabled(enabled: bool) -> void:
	input_enabled = enabled
	if not enabled:
		touch_move = Vector2.ZERO

func take_damage(from_pos: Vector3) -> void:
	if invuln_timer > 0.0 or not input_enabled:
		return
	invuln_timer = invulnerable_duration
	var dir := global_position - from_pos
	dir.y = 0.0
	if dir.length_squared() < 0.001:
		dir = Vector3.BACK
	else:
		dir = dir.normalized()
	damaged.emit(dir)

func apply_hit_knockback(knockback_dir: Vector3) -> void:
	velocity.x = knockback_dir.x * 11.0
	velocity.z = knockback_dir.z * 11.0
	velocity.y = 5.8

func _physics_process(delta: float) -> void:
	if invuln_timer > 0.0:
		invuln_timer -= delta
		# Subtle blink feedback during brief hit invulnerability
		visual.visible = int(invuln_timer * 14.0) % 2 == 0
	else:
		visual.visible = true

	if is_on_floor():
		coyote_timer = coyote_time
	else:
		coyote_timer = max(0.0, coyote_timer - delta)
		velocity.y -= gravity * delta

	if input_enabled and Input.is_action_just_pressed("jump"):
		jump_buffer_timer = jump_buffer_time
	else:
		jump_buffer_timer = max(0.0, jump_buffer_timer - delta)

	if input_enabled and jump_buffer_timer > 0.0 and coyote_timer > 0.0:
		velocity.y = jump_velocity
		jump_buffer_timer = 0.0
		coyote_timer = 0.0

	var input_vec := _get_move_input()
	var move_dir := Vector3(input_vec.x, 0.0, input_vec.y)
	if move_dir.length_squared() > 1.0:
		move_dir = move_dir.normalized()

	var target_vx := move_dir.x * move_speed
	var target_vz := move_dir.z * move_speed
	var rate := acceleration if move_dir.length_squared() > 0.01 else friction
	velocity.x = move_toward(velocity.x, target_vx, rate * delta)
	velocity.z = move_toward(velocity.z, target_vz, rate * delta)

	move_and_slide()

	# Anti-sink safety clamp: never let the character stay lost under the arena.
	if global_position.y < -2.5:
		global_position = spawn_position + Vector3(0.0, 0.5, 0.0)
		velocity = Vector3.ZERO

	_animate_character(move_dir, delta)

func _get_move_input() -> Vector2:
	if not input_enabled:
		return Vector2.ZERO
	var key_vec := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if touch_move.length_squared() > 0.01:
		return touch_move
	return key_vec

func _animate_character(move_dir: Vector3, delta: float) -> void:
	var horiz_speed := Vector2(velocity.x, velocity.z).length()
	if move_dir.length_squared() > 0.01:
		var target_yaw := atan2(move_dir.x, move_dir.z)
		visual.rotation.y = lerp_angle(visual.rotation.y, target_yaw, rotation_speed * delta)

	if is_on_floor() and horiz_speed > 0.45:
		run_anim_time += delta * (7.5 + horiz_speed * 0.7)
		visual.position.y = base_visual_y + absf(sin(run_anim_time)) * 0.14
		visual.rotation.z = sin(run_anim_time) * 0.07
	elif not is_on_floor():
		visual.position.y = move_toward(visual.position.y, base_visual_y, 2.0 * delta)
		visual.rotation.z = move_toward(visual.rotation.z, 0.0, 4.0 * delta)
	else:
		visual.position.y = move_toward(visual.position.y, base_visual_y, 2.5 * delta)
		visual.rotation.z = move_toward(visual.rotation.z, 0.0, 5.0 * delta)