extends CharacterBody3D
class_name HaveliPlayer

signal caught
var game: Node
var speed := 3.25
var crouched := false
var hidden := false
var held_item := ""
var look_sensitivity := 0.0025
var joy := Vector2.ZERO
var look_delta := Vector2.ZERO
var touch_look_id := -1
var touch_move_id := -1
var camera: Camera3D
var ray: RayCast3D
var flashlight: SpotLight3D
var gravity := 9.8

func _ready() -> void:
	var col := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.32
	capsule.height = 1.65
	col.shape = capsule
	col.position.y = 0.83
	add_child(col)
	camera = Camera3D.new()
	camera.position = Vector3(0, 1.48, 0)
	camera.current = true
	add_child(camera)
	ray = RayCast3D.new()
	ray.target_position = Vector3(0, 0, -2.7)
	ray.collide_with_areas = true
	camera.add_child(ray)
	flashlight = SpotLight3D.new()
	flashlight.light_color = Color(0.88, 0.82, 0.66)
	flashlight.light_energy = 4.2
	flashlight.spot_range = 19.0
	flashlight.spot_angle = 48.0
	flashlight.shadow_enabled = true
	flashlight.shadow_bias = 0.08
	camera.add_child(flashlight)
	flashlight.position = Vector3(0.18, -0.12, -0.12)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < get_viewport().size.x * 0.43 and touch_move_id == -1:
				touch_move_id = event.index
			elif touch_look_id == -1:
				touch_look_id = event.index
		else:
			if event.index == touch_move_id:
				touch_move_id = -1
				joy = Vector2.ZERO
			if event.index == touch_look_id:
				touch_look_id = -1
				look_delta = Vector2.ZERO
	elif event is InputEventScreenDrag:
		if event.index == touch_move_id:
			var center := Vector2(get_viewport().size.x * 0.18, get_viewport().size.y * 0.78)
			joy = ((event.position - center) / 90.0).limit_length(1.0)
		elif event.index == touch_look_id:
			look_delta += event.relative
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		look_delta += event.relative

func _physics_process(delta: float) -> void:
	if hidden:
		velocity = Vector3.ZERO
		return
	var input := Vector2.ZERO
	if touch_move_id != -1:
		input = joy
	else:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	rotation.y -= look_delta.x * look_sensitivity
	camera.rotation.x = clamp(camera.rotation.x - look_delta.y * look_sensitivity, -1.25, 1.25)
	look_delta = Vector2.ZERO
	var dir := (transform.basis * Vector3(input.x, 0, input.y)).normalized()
	var target_speed := speed * (0.52 if crouched else 1.0)
	velocity.x = dir.x * target_speed
	velocity.z = dir.z * target_speed
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = -0.1
	move_and_slide()
	ray.force_raycast_update()
	if game and game.has_method("set_target"):
		game.set_target(ray.get_collider() if ray.is_colliding() else null)

func has_item(id: String) -> bool:
	return held_item == id

func remove_item(id: String) -> void:
	if held_item == id:
		held_item = ""

func set_crouch(value: bool) -> void:
	crouched = value
	camera.position.y = 1.05 if crouched else 1.48

func set_hidden(value: bool, spot: Node3D = null) -> void:
	hidden = value
	if value and spot:
		global_position = spot.global_position
		camera.rotation = Vector3.ZERO
		if game: game.show_hint("अलमारी में छुप गए...")
	elif game:
		game.show_hint("बाहर आ गए")

func drop_item() -> void:
	if held_item == "":
		return
	if game and game.has_method("spawn_dropped_item"):
		game.spawn_dropped_item(held_item, global_position - transform.basis.z * 0.8)
	held_item = ""
