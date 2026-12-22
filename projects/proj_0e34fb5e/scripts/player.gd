extends CharacterBody3D

@export var speed: float = 7.5
@export var jump_velocity: float = 6.5
@export var gravity: float = 18.0

var move_dir: Vector3 = Vector3.ZERO
var time_accum: float = 0.0

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta

	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity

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
		var target_angle = atan2(-direction.x, -direction.z)
		rotation.y = lerp_angle(rotation.y, target_angle, 0.2)
		
		# Bobbing run animation effect
		time_accum += delta * 14.0
		$MeshInstance3D.position.y = 0.9 + sin(time_accum) * 0.08
	else:
		velocity.x = move_toward(velocity.x, 0, speed)
		velocity.z = move_toward(velocity.z, 0, speed)
		$MeshInstance3D.position.y = lerp($MeshInstance3D.position.y, 0.9, 0.15)

	move_and_slide()

func set_move_vector(dir: Vector3):
	move_dir = dir

func trigger_jump():
	if is_on_floor():
		velocity.y = jump_velocity