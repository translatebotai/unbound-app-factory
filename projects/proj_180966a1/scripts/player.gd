extends CharacterBody3D
## First-Person Horror Controller with Mobile Touch Joystick, Swipe Look, Flashlight, Hide & Inventory.

const AssetHelper = preload("res://scripts/asset_helper.gd")

@export var move_speed: float = 3.55
@export var crouch_speed: float = 1.95
@export var look_sensitivity: float = 0.0055
@export var gravity: float = 18.0

var head: Node3D
var camera: Camera3D
var flashlight_pivot: Node3D
var flashlight: SpotLight3D
var flashlight_mesh: Node3D
var interact_ray: RayCast3D

var yaw: float = 0.0
var pitch: float = 0.0
var controls_enabled: bool = false
var is_hidden: bool = false
var is_crouching: bool = false
var flashlight_on: bool = true

var active_hide_obj: Node = null
var saved_pos_before_hide: Vector3 = Vector3.ZERO
var saved_yaw_before_hide: float = 0.0
var target_cam_local_y: float = 1.56
var head_bob_time: float = 0.0
var step_timer: float = 0.0
var shake_intensity: float = 0.0

# Inventory
var inventory: Array[String] = [] # Holds "hammer", "fuse", "master_key"
var selected_slot: int = 0
var coins_collected: int = 0

# Input state
var touch_move_vec: Vector2 = Vector2.ZERO
var touch_look_delta: Vector2 = Vector2.ZERO
var current_interactable: Node = null

signal interactable_changed(obj)
signal inventory_changed(items: Array[String], selected: int)
signal flashlight_changed(is_on: bool)
signal hidden_changed(hidden: bool)
signal interact_pressed(obj)
signal step_made()
signal noise_made(pos: Vector3, loudness: float)

func _ready() -> void:
	collision_layer = 2 # Player
	collision_mask = 1  # World

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.34
	cap.height = 1.65
	col.shape = cap
	col.position.y = 0.85
	add_child(col)

	head = Node3D.new()
	head.position = Vector3(0.0, 1.56, 0.0)
	add_child(head)

	camera = Camera3D.new()
	camera.fov = 74.0
	camera.near = 0.08
	camera.far = 65.0
	camera.current = true
	head.add_child(camera)

	# Handheld 3D flashlight mounted slightly right & below camera
	flashlight_pivot = Node3D.new()
	flashlight_pivot.position = Vector3(0.28, -0.24, -0.34)
	camera.add_child(flashlight_pivot)

	flashlight_mesh = AssetHelper.load_glb_or_fallback("res://assets/models/flashlight.glb", _build_fallback_flashlight)
	AssetHelper.fit_to_height(flashlight_mesh, 0.14, false)
	flashlight_mesh.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	flashlight_pivot.add_child(flashlight_mesh)

	flashlight = SpotLight3D.new()
	flashlight.light_color = Color(1.0, 0.94, 0.78)
	flashlight.light_energy = 7.2
	flashlight.spot_range = 17.5
	flashlight.spot_angle = 30.0
	flashlight.spot_angle_attenuation = 1.6
	flashlight.shadow_enabled = false
	flashlight.shadow_bias = 0.04
	flashlight.position = Vector3(-0.08, 0.08, -0.06)
	flashlight_pivot.add_child(flashlight)

	# Raycast for contextual interaction
	interact_ray = RayCast3D.new()
	interact_ray.target_position = Vector3(0.0, 0.0, -3.2)
	interact_ray.collision_mask = 8 # Layer 4: Interactable
	interact_ray.collide_with_areas = true
	interact_ray.collide_with_bodies = false
	camera.add_child(interact_ray)

	# Small close ambient fill so player can read near props even if flashlight is off
	var player_fill := OmniLight3D.new()
	player_fill.light_color = Color(0.25, 0.30, 0.44)
	player_fill.light_energy = 0.35
	player_fill.omni_range = 3.2
	player_fill.position = Vector3(0.0, 0.2, 0.0)
	head.add_child(player_fill)


func _build_fallback_flashlight() -> Node3D:
	var root := Node3D.new()
	var body := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.025
	cyl.bottom_radius = 0.02
	cyl.height = 0.22
	body.mesh = cyl
	body.material_override = AssetHelper.make_material(Color(0.14, 0.14, 0.16), 0.35, 0.8)
	root.add_child(body)
	var lens := MeshInstance3D.new()
	var lens_mesh := CylinderMesh.new()
	lens_mesh.top_radius = 0.032
	lens_mesh.bottom_radius = 0.026
	lens_mesh.height = 0.04
	lens.mesh = lens_mesh
	lens.position.y = 0.12
	lens.material_override = AssetHelper.make_material(Color(1.0, 0.95, 0.8), 0.1, 0.1, Color(1.0, 0.95, 0.78), 2.5)
	root.add_child(lens)
	return root


func set_look_angles(new_yaw: float, new_pitch: float) -> void:
	yaw = new_yaw
	pitch = clampf(new_pitch, -1.25, 1.25)
	rotation.y = yaw
	head.rotation.x = pitch


func _physics_process(delta: float) -> void:
	if shake_intensity > 0.0:
		shake_intensity = maxf(shake_intensity - delta * 2.5, 0.0)
		camera.h_offset = randf_range(-1.0, 1.0) * shake_intensity * 0.06
		camera.v_offset = randf_range(-1.0, 1.0) * shake_intensity * 0.06
	else:
		camera.h_offset = 0.0
		camera.v_offset = 0.0

	if not controls_enabled:
		return

	# Process touch swipe camera look
	if touch_look_delta.length_squared() > 0.0001:
		yaw -= touch_look_delta.x * look_sensitivity
		pitch = clampf(pitch - touch_look_delta.y * look_sensitivity, -1.18, 1.18)
		touch_look_delta = Vector2.ZERO
		rotation.y = yaw
		head.rotation.x = pitch

	# Smooth head height for crouch / hide
	if is_hidden:
		target_cam_local_y = 0.72 if (active_hide_obj != null and active_hide_obj.kind == "hide_bed") else 1.48
		head.position.y = lerpf(head.position.y, target_cam_local_y, minf(delta * 7.0, 1.0))
		flashlight_pivot.visible = false
		return

	flashlight_pivot.visible = true
	target_cam_local_y = 1.0 if is_crouching else 1.56
	head.position.y = lerpf(head.position.y, target_cam_local_y, minf(delta * 8.0, 1.0))

	# Movement input (Touch Joystick + Keyboard fallback for desktop testing)
	var input_vec := touch_move_vec
	if input_vec.length_squared() < 0.01:
		var kb := Vector2.ZERO
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
			kb.y -= 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
			kb.y += 1.0
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
			kb.x -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
			kb.x += 1.0
		if kb.length_squared() > 0.0:
			input_vec = kb.normalized()

	var spd := crouch_speed if is_crouching else move_speed
	var forward := -global_transform.basis.z
	var right := global_transform.basis.x
	var move_dir := (right * input_vec.x - forward * input_vec.y)
	if move_dir.length() > 1.0:
		move_dir = move_dir.normalized()

	velocity.x = lerpf(velocity.x, move_dir.x * spd, minf(delta * 10.0, 1.0))
	velocity.z = lerpf(velocity.z, move_dir.z * spd, minf(delta * 10.0, 1.0))

	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0

	move_and_slide()

	# Head bob & footsteps
	var flat_speed := Vector2(velocity.x, velocity.z).length()
	if flat_speed > 0.4 and is_on_floor():
		head_bob_time += delta * (6.2 if is_crouching else 9.8)
		camera.position.y = sin(head_bob_time) * (0.025 if is_crouching else 0.048)
		flashlight_pivot.position.y = -0.24 + cos(head_bob_time * 0.5) * 0.015
		step_timer -= delta
		if step_timer <= 0.0:
			step_timer = 0.62 if is_crouching else 0.42
			step_made.emit()
			if not is_crouching and flat_speed > 2.6:
				noise_made.emit(global_position, 5.5)
	else:
		camera.position.y = lerpf(camera.position.y, 0.0, minf(delta * 6.0, 1.0))
		step_timer = 0.15

	# Check contextual interactable in front
	var found: Node = null
	if interact_ray.is_colliding():
		var col_obj = interact_ray.get_collider()
		if col_obj != null and col_obj.has_method("can_interact") and col_obj.can_interact():
			found = col_obj
	if found != current_interactable:
		current_interactable = found
		interactable_changed.emit(current_interactable)


func _unhandled_input(event: InputEvent) -> void:
	if not controls_enabled:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F:
			toggle_flashlight()
		elif event.keycode == KEY_E:
			trigger_interact()
		elif event.keycode == KEY_C:
			toggle_crouch()


func toggle_flashlight() -> void:
	flashlight_on = not flashlight_on
	flashlight.visible = flashlight_on
	flashlight_changed.emit(flashlight_on)


func toggle_crouch() -> void:
	if is_hidden:
		exit_hide()
		return
	is_crouching = not is_crouching


func trigger_interact() -> void:
	if is_hidden:
		exit_hide()
		return
	if current_interactable != null:
		interact_pressed.emit(current_interactable)


func enter_hide(hide_obj: Node) -> void:
	if is_hidden:
		return
	is_hidden = true
	active_hide_obj = hide_obj
	saved_pos_before_hide = global_position
	saved_yaw_before_hide = yaw
	global_position = hide_obj.hide_cam_point
	velocity = Vector3.ZERO
	# Turn flashlight off automatically while hiding so monster doesn't spot the beam
	if flashlight_on:
		flashlight_on = false
		flashlight.visible = false
		flashlight_changed.emit(false)
	# Look slightly outward from bed/wardrobe
	var out_dir: Vector3 = hide_obj.hide_exit_point - hide_obj.hide_cam_point
	if out_dir.length_squared() > 0.01:
		set_look_angles(atan2(-out_dir.x, -out_dir.z), 0.0)
	hidden_changed.emit(true)


func exit_hide() -> void:
	if not is_hidden:
		return
	is_hidden = false
	if active_hide_obj != null:
		global_position = active_hide_obj.hide_exit_point
	else:
		global_position = saved_pos_before_hide
	active_hide_obj = null
	hidden_changed.emit(false)


func add_item(item_id: String) -> void:
	if item_id == "coin":
		coins_collected += 1
		return
	if not inventory.has(item_id):
		inventory.append(item_id)
		selected_slot = inventory.size() - 1
		inventory_changed.emit(inventory, selected_slot)


func has_item(item_id: String) -> bool:
	return inventory.has(item_id)


func remove_item(item_id: String) -> void:
	var idx := inventory.find(item_id)
	if idx >= 0:
		inventory.remove_at(idx)
		selected_slot = clampi(selected_slot, 0, max(0, inventory.size() - 1))
		inventory_changed.emit(inventory, selected_slot)


func select_slot(idx: int) -> void:
	if idx >= 0 and idx < inventory.size():
		selected_slot = idx
		inventory_changed.emit(inventory, selected_slot)


func add_shake(amount: float) -> void:
	shake_intensity = maxf(shake_intensity, amount)