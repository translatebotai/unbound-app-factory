extends CharacterBody3D

var move_input := Vector2.ZERO
var look_input := Vector2.ZERO
var yaw := 0.0
var pitch := 0.0
var speed := 4.0
var acceleration := 13.0
var gravity := 9.8
var is_hidden := false
var hide_position := Vector3.ZERO
var bob_time := 0.0
var camera: Camera3D
var torch: SpotLight3D
var camera_pivot: Node3D

func _ready() -> void:
	collision_layer = 1
	collision_mask = 1
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.65
	var col := CollisionShape3D.new()
	col.shape = capsule
	col.position.y = 0.83
	add_child(col)
	camera_pivot = Node3D.new()
	camera_pivot.position.y = 1.48
	add_child(camera_pivot)
	camera = Camera3D.new()
	camera.current = true
	camera.fov = 76.0
	camera_pivot.add_child(camera)
	torch = SpotLight3D.new()
	torch.position = Vector3(0.15, -0.08, -0.15)
	torch.rotation_degrees.x = -4
	torch.light_color = Color(1.0, 0.9, 0.72)
	torch.light_energy = 2.2
	torch.spot_range = 18.0
	torch.spot_angle = 34.0
	torch.shadow_enabled = true
	torch.shadow_bias = 0.05
	torch.shadow_normal_bias = 2.0
	camera.add_child(torch)

func _physics_process(delta: float) -> void:
	if is_hidden:
		velocity = Vector3.ZERO
		return
	yaw -= look_input.x * 0.0025
	pitch = clamp(pitch - look_input.y * 0.0025, deg_to_rad(-75), deg_to_rad(75))
	rotation.y = yaw
	camera_pivot.rotation.x = pitch
	look_input = Vector2.ZERO
	var direction := (transform.basis * Vector3(move_input.x, 0, move_input.y)).normalized()
	var target := direction * speed
	velocity.x = move_toward(velocity.x, target.x, acceleration * delta)
	velocity.z = move_toward(velocity.z, target.z, acceleration * delta)
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = -0.1
	if direction.length() > 0.1 and is_on_floor():
		bob_time += delta * 10.0
		camera_pivot.position.y = 1.48 + sin(bob_time) * 0.035
	else:
		camera_pivot.position.y = lerp(camera_pivot.position.y, 1.48, delta * 7.0)
	move_and_slide()

func set_move_input(value: Vector2) -> void:
	move_input = value.limit_length(1.0)

func add_look_input(value: Vector2) -> void:
	look_input += value

func toggle_torch() -> void:
	torch.visible = not torch.visible

func enter_hide(pos: Vector3) -> void:
	is_hidden = true
	hide_position = pos
	global_position = pos + Vector3(0, -0.15, 0)
	visible = false

func exit_hide() -> void:
	is_hidden = false
	visible = true
	global_position += Vector3(0, 0, 1.4)
