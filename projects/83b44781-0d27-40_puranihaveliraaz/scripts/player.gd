class_name PlayerController
extends CharacterBody3D

## First-person mobile CharacterBody3D controller with gravity (9.8),
## smooth analog joystick movement, right-half look swipe, SpotLight3D flashlight,
## almirah hiding state, and effortless contextual interaction detection.

signal interact_target_changed(target: Dictionary)
signal torch_toggled(is_on: bool)
signal hidden_state_changed(is_hidden: bool)

const WALK_SPEED := 5.0
const GRAVITY := 9.8
const LOOK_SENSITIVITY := 0.0048
const PITCH_MIN := deg_to_rad(-72.0)
const PITCH_MAX := deg_to_rad(72.0)

var is_hidden: bool = false
var current_almirah_id: String = ""
var torch_on: bool = true
var input_enabled: bool = true

var _head: Node3D
var _camera: Camera3D
var _torch: SpotLight3D
var _world_builder: WorldBuilder
var _sfx: AudioSFX

var _move_vec: Vector2 = Vector2.ZERO
var _yaw: float = 0.0
var _pitch: float = 0.0
var _saved_pos: Vector3 = Vector3.ZERO
var _step_accum: float = 0.0
var _bob_phase: float = 0.0
var _current_target: Dictionary = {}


func setup(world_builder: WorldBuilder, sfx: AudioSFX) -> void:
	_world_builder = world_builder
	_sfx = sfx


func _ready() -> void:
	floor_max_angle = deg_to_rad(52.0)
	floor_snap_length = 0.35

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.38
	cap.height = 1.68
	col.shape = cap
	col.position = Vector3(0.0, 0.84, 0.0)
	add_child(col)

	_head = Node3D.new()
	_head.name = "Head"
	_head.position = Vector3(0.0, 1.54, 0.0)
	add_child(_head)

	_camera = Camera3D.new()
	_camera.current = true
	_camera.fov = 70.0
	_camera.near = 0.08
	_camera.far = 48.0
	_head.add_child(_camera)

	# Handheld flashlight tuned specifically for gl_compatibility mobile zero-flicker
	_torch = SpotLight3D.new()
	_torch.name = "Torch"
	_torch.light_color = Color(1.0, 0.91, 0.74)
	_torch.light_energy = 3.2
	_torch.spot_range = 17.0
	_torch.spot_angle = 34.0
	_torch.spot_attenuation = 1.15
	_torch.shadow_enabled = true
	_torch.shadow_bias = 0.05
	_torch.shadow_normal_bias = 2.0
	_torch.position = Vector3(0.18, -0.14, -0.10)
	_head.add_child(_torch)

	_yaw = rotation.y


func set_spawn(pos: Vector3, yaw_rad: float) -> void:
	global_position = pos
	_yaw = yaw_rad
	_pitch = 0.0
	rotation.y = _yaw
	_head.rotation.x = _pitch
	velocity = Vector3.ZERO


func set_move_input(vec: Vector2) -> void:
	_move_vec = vec


func apply_look_delta(delta: Vector2) -> void:
	if not input_enabled:
		return
	_yaw -= delta.x * LOOK_SENSITIVITY
	_pitch = clampf(_pitch - delta.y * LOOK_SENSITIVITY, PITCH_MIN, PITCH_MAX)
	if is_hidden:
		# Subtle peek clamp inside almirah
		rotation.y = _yaw
	else:
		rotation.y = _yaw
	_head.rotation.x = _pitch


func toggle_torch() -> void:
	torch_on = not torch_on
	_torch.visible = torch_on
	if _sfx != null:
		_sfx.play_torch()
	torch_toggled.emit(torch_on)


func enter_almirah(id: String, hide_pos: Vector3, exit_pos: Vector3, look_yaw: float) -> void:
	is_hidden = true
	current_almirah_id = id
	_saved_pos = exit_pos
	velocity = Vector3.ZERO
	global_position = Vector3(hide_pos.x, hide_pos.y - 1.54, hide_pos.z)
	_yaw = look_yaw
	_pitch = 0.0
	rotation.y = _yaw
	_head.rotation.x = 0.0
	torch_on = false
	_torch.visible = false
	torch_toggled.emit(false)
	if _sfx != null:
		_sfx.play_hide()
	hidden_state_changed.emit(true)


func exit_almirah() -> void:
	is_hidden = false
	current_almirah_id = ""
	global_position = _saved_pos
	velocity = Vector3.ZERO
	torch_on = true
	_torch.visible = true
	torch_toggled.emit(true)
	if _sfx != null:
		_sfx.play_hide()
	hidden_state_changed.emit(false)


func get_current_target() -> Dictionary:
	return _current_target


func get_eye_position() -> Vector3:
	return _camera.global_position


func _physics_process(delta: float) -> void:
	if not input_enabled:
		return

	if is_hidden:
		velocity = Vector3.ZERO
		var exit_target := {
			"id": current_almirah_id,
			"label": "EXIT",
			"is_almirah": true
		}
		_set_target(exit_target)
		return

	# Gravity
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif velocity.y < 0.0:
		velocity.y = -0.1

	# Keyboard fallback for desktop testing
	var move := _move_vec
	if move.length() < 0.05:
		var kb := Vector2.ZERO
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
			kb.y -= 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
			kb.y += 1.0
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
			kb.x -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
			kb.x += 1.0
		if kb.length() > 0.0:
			move = kb.normalized()

	var forward := -transform.basis.z
	var right := transform.basis.x
	forward.y = 0.0
	right.y = 0.0
	forward = forward.normalized()
	right = right.normalized()

	var wish_dir := (right * move.x + forward * (-move.y))
	if wish_dir.length() > 1.0:
		wish_dir = wish_dir.normalized()

	velocity.x = lerpf(velocity.x, wish_dir.x * WALK_SPEED, minf(1.0, delta * 14.0))
	velocity.z = lerpf(velocity.z, wish_dir.z * WALK_SPEED, minf(1.0, delta * 14.0))
	move_and_slide()

	# Footstep cadence & subtle head bob
	var hspeed := Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and hspeed > 0.8:
		_bob_phase += delta * hspeed * 2.3
		_head.position.y = 1.54 + sin(_bob_phase) * 0.045
		_step_accum += delta * hspeed
		if _step_accum >= 2.25:
			_step_accum = 0.0
			if _sfx != null:
				_sfx.play_footstep()
	else:
		_head.position.y = lerpf(_head.position.y, 1.54, minf(1.0, delta * 8.0))
		_step_accum = 0.8

	# Safety floor guard against unexpected clipping
	if global_position.y < -8.0:
		set_spawn(Vector3(0.0, 0.1, 3.6), 0.0)

	_update_interact_target()


func _update_interact_target() -> void:
	if _world_builder == null:
		_set_target({})
		return

	var cam_pos := _camera.global_position
	var cam_fwd := -_camera.global_transform.basis.z
	var best: Dictionary = {}
	var best_score: float = 9999.0

	for item in _world_builder.interactables:
		if not bool(item.get("enabled", false)):
			continue
		var tpos: Vector3 = item["pos"]
		var dy := absf(tpos.y - cam_pos.y)
		if dy > 2.2:
			continue
		var dist := cam_pos.distance_to(tpos)
		var rad := float(item.get("radius", 2.7))
		if dist > rad:
			continue
		var to_dir := (tpos - cam_pos).normalized()
		var dot := cam_fwd.dot(to_dir)
		# Easy mobile interaction: either close proximity OR looking roughly towards it
		if dist > 1.75 and dot < 0.25:
			continue
		var score := dist - maxf(0.0, dot) * 0.9
		if score < best_score:
			best_score = score
			best = item

	_set_target(best)


func _set_target(t: Dictionary) -> void:
	var old_id := String(_current_target.get("id", ""))
	var old_lbl := String(_current_target.get("label", ""))
	var new_id := String(t.get("id", ""))
	var new_lbl := String(t.get("label", ""))
	_current_target = t
	if old_id != new_id or old_lbl != new_lbl:
		interact_target_changed.emit(_current_target)
