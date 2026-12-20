extends CharacterBody3D

@export var speed: float = 3.6
@export var mouse_sensitivity: float = 0.003

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var torch: SpotLight3D = $Head/Camera3D/Torch

var is_hidden: bool = false
var footstep_timer: float = 0.0
var touch_look_delta: Vector2 = Vector2.ZERO


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if is_hidden:
		return
	if event is InputEventMouseMotion:
		_apply_look(-event.relative * mouse_sensitivity)


func _apply_look(delta_look: Vector2) -> void:
	rotate_y(delta_look.x)
	head.rotate_x(delta_look.y)
	head.rotation.x = clamp(head.rotation.x, deg_to_rad(-80.0), deg_to_rad(80.0))


func add_touch_look(delta: Vector2) -> void:
	if is_hidden:
		return
	_apply_look(delta * 0.004)


func toggle_torch() -> void:
	if torch:
		torch.visible = not torch.visible
		AudioManager.play_sfx("torch_click", 0.05)


func set_hidden_state(hidden: bool) -> void:
	is_hidden = hidden
	collision_layer = 2 if hidden else 1
	visible = not hidden
	if hidden:
		velocity = Vector3.ZERO


func _physics_process(delta: float) -> void:
	if is_hidden:
		return

	if not is_on_floor():
		velocity.y -= 9.8 * delta
	else:
		velocity.y = -0.1

	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var dir := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()

	if dir:
		velocity.x = dir.x * speed
		velocity.z = dir.z * speed
		footstep_timer += delta * speed
		if footstep_timer >= 0.55:
			footstep_timer = 0.0
			AudioManager.play_footstep()
	else:
		velocity.x = move_toward(velocity.x, 0, speed)
		velocity.z = move_toward(velocity.z, 0, speed)

	move_and_slide()
