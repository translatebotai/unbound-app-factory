extends CharacterBody3D

@export var speed: float = 7.0
@export var jump_velocity: float = 6.0
@export var gravity: float = 18.0

var move_dir: Vector3 = Vector3.ZERO

func _physics_process(delta: float) -> int:
	# Add gravity
	if not is_on_floor():
		velocity.y -= gravity * delta

	# Handle Jump
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity

	# Get movement vector from touch joystick or keyboard
	var input_dir = Vector2.ZERO
	input_dir.x = Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
	input_dir.y = Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
	
	if move_dir != Vector3.ZERO:
		input_dir.x = move_dir.x
		input_dir.y = move_dir.z

	var direction = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if direction != Vector3.ZERO:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
		# Face movement direction smoothly
		var target_angle = atan2(-direction.x, -direction.z)
		rotation.y = lerp_angle(rotation.y, target_angle, 0.15)
	else:
		velocity.x = move_toward(velocity.x, 0, speed)
		velocity.z = move_toward(velocity.z, 0, speed)

	move_and_slide()
	return 0

func set_move_vector(dir: Vector3):
	move_dir = dir

func trigger_jump():
	if is_on_floor():
		velocity.y = jump_velocity