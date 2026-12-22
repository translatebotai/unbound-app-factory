extends CharacterBody3D
class_name HaveliPlayer

const WALK_SPEED := 3.8
const SNEAK_SPEED := 2.4
const GRAVITY := 18.0
const LOOK_SENSITIVITY := 0.0042

var yaw: float = -PI * 0.5
var pitch: float = 0.0
var is_hidden: bool = false
var torch_on: bool = true
var has_fuse: bool = false
var has_key: bool = false
var current_day: int = 1
var max_days: int = 5
var is_dead_or_won: bool = false
var wakeup_anim_time: float = 0.0

var move_input: Vector2 = Vector2.ZERO
var current_interactable: Interactable = null
var current_hide_spot: Interactable = null
var _spawn_pos: Vector3 = Vector3(-3.2, 0.1, 0.0)
var _spawn_yaw: float = -PI * 0.5
var _head_bob_t: float = 0.0
var _base_head_y: float = 1.62

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var ray: RayCast3D = $Head/Camera3D/InteractRay
@onready var torch_holder: Node3D = $Head/Camera3D/TorchHolder
@onready var spot_light: SpotLight3D = $Head/Camera3D/TorchHolder/SpotLight3D

var hud: Node = null

func _ready() -> void:
	add_to_group("player")
	_spawn_pos = global_position
	_spawn_yaw = yaw
	_apply_rotation()
	_update_torch_visuals()
	# Wakeup tilt animation from dark bedroom
	wakeup_anim_time = 1.35
	if camera != null:
		camera.rotation.z = deg_to_rad(-14.0)

func set_hud(hud_node: Node) -> void:
	hud = hud_node
	if hud != null and hud.has_method("update_inventory"):
		hud.update_inventory(has_fuse, has_key)
	if hud != null and hud.has_method("update_day"):
		hud.update_day(current_day, max_days)

func _physics_process(delta: float) -> void:
	if is_dead_or_won:
		return

	if wakeup_anim_time > 0.0:
		wakeup_anim_time = maxf(0.0, wakeup_anim_time - delta)
		if camera != null:
			var t := wakeup_anim_time / 1.35
			camera.rotation.z = lerpf(0.0, deg_to_rad(-14.0), t)

	if is_hidden:
		velocity = Vector3.ZERO
		_scan_interactables()
		return

	# Gravity
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0

	# Combine keyboard + virtual joystick input
	var kb_dir := Vector2.ZERO
	kb_dir.x = Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
	kb_dir.y = Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")

	var combined := move_input + kb_dir
	if combined.length() > 1.0:
		combined = combined.normalized()

	var forward := -transform.basis.z
	var right := transform.basis.x
	var move_dir := (right * combined.x - forward * combined.y)
	move_dir.y = 0.0
	if move_dir.length() > 0.001:
		move_dir = move_dir.normalized()

	velocity.x = move_dir.x * WALK_SPEED
	velocity.z = move_dir.z * WALK_SPEED
	move_and_slide()

	# Subtle head bob & torch sway
	if move_dir.length() > 0.1 and is_on_floor():
		_head_bob_t += delta * 8.2
		if head != null:
			head.position.y = _base_head_y + sin(_head_bob_t) * 0.035
		if torch_holder != null:
			torch_holder.position.x = 0.24 + cos(_head_bob_t * 0.5) * 0.015
			torch_holder.position.y = -0.18 + sin(_head_bob_t) * 0.015
	else:
		if head != null:
			head.position.y = lerpf(head.position.y, _base_head_y, delta * 8.0)

	_scan_interactables()

func _unhandled_input(event: InputEvent) -> void:
	if is_dead_or_won:
		return
	if event.is_action_pressed("toggle_torch"):
		toggle_torch()
	elif event.is_action_pressed("interact"):
		trigger_interact()
	elif event.is_action_pressed("hide_action"):
		trigger_hide_button()
	elif event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		add_look_delta(event.relative)

func add_look_delta(delta_px: Vector2) -> void:
	if is_dead_or_won:
		return
	if is_hidden:
		yaw -= delta_px.x * LOOK_SENSITIVITY * 0.35
		pitch = clampf(pitch - delta_px.y * LOOK_SENSITIVITY * 0.35, deg_to_rad(-25.0), deg_to_rad(25.0))
	else:
		yaw -= delta_px.x * LOOK_SENSITIVITY
		pitch = clampf(pitch - delta_px.y * LOOK_SENSITIVITY, deg_to_rad(-72.0), deg_to_rad(72.0))
	_apply_rotation()

func _apply_rotation() -> void:
	rotation.y = yaw
	if head != null:
		head.rotation.x = pitch

func _scan_interactables() -> void:
	var found: Interactable = null
	if ray != null and ray.is_colliding():
		var col := ray.get_collider()
		if col is Interactable:
			found = col
	if is_hidden and current_hide_spot != null:
		found = current_hide_spot
	current_interactable = found
	if hud != null and hud.has_method("update_context_prompt"):
		hud.update_context_prompt(found, self)

func set_joystick_vector(vec: Vector2) -> void:
	move_input = vec

func toggle_torch() -> void:
	torch_on = not torch_on
	_update_torch_visuals()
	if hud != null and hud.has_method("update_torch_button"):
		hud.update_torch_button(torch_on)

func _update_torch_visuals() -> void:
	if spot_light != null:
		spot_light.visible = torch_on

func trigger_interact() -> void:
	if is_dead_or_won:
		return
	if is_hidden and current_hide_spot != null:
		toggle_hide(current_hide_spot)
		return
	if current_interactable != null:
		current_interactable.interact(self)

func trigger_hide_button() -> void:
	if is_dead_or_won:
		return
	if is_hidden and current_hide_spot != null:
		toggle_hide(current_hide_spot)
		return
	if current_interactable != null and current_interactable.kind == "hide_spot":
		toggle_hide(current_interactable)
		return
	# Fallback: find nearest hide_spot within 2.5m
	var nearest: Interactable = null
	var best_d := 2.6
	for node in get_tree().get_nodes_in_group("hide_spots"):
		if node is Interactable:
			var d := global_position.distance_to(node.global_position)
			if d < best_d:
				best_d = d
				nearest = node
	if nearest != null:
		toggle_hide(nearest)

func toggle_hide(spot: Interactable) -> void:
	if spot == null:
		return
	if not is_hidden:
		is_hidden = true
		current_hide_spot = spot
		if spot.hide_camera_marker != null:
			global_position = spot.hide_camera_marker.global_position
			yaw = spot.hide_camera_marker.global_rotation.y
			pitch = 0.0
			_apply_rotation()
		if head != null:
			head.position.y = 1.15
		if hud != null and hud.has_method("play_voice_line"):
			hud.play_voice_line("hide_almirah")
		# Immediately make chasing monsters lose player and return to patrol
		for m in get_tree().get_nodes_in_group("monster"):
			if m != null and m.has_method("on_player_hid"):
				m.on_player_hid()
	else:
		is_hidden = false
		if spot.hide_exit_marker != null:
			global_position = spot.hide_exit_marker.global_position
		current_hide_spot = null
		if head != null:
			head.position.y = _base_head_y
	if hud != null and hud.has_method("update_context_prompt"):
		hud.update_context_prompt(current_interactable, self)

func collect_fuse() -> void:
	has_fuse = true
	if hud != null:
		if hud.has_method("update_inventory"):
			hud.update_inventory(has_fuse, has_key)
		if hud.has_method("play_voice_line"):
			hud.play_voice_line("pickup_fuse")

func collect_key() -> void:
	has_key = true
	if hud != null:
		if hud.has_method("update_inventory"):
			hud.update_inventory(has_fuse, has_key)
		if hud.has_method("play_voice_line"):
			hud.play_voice_line("pickup_key")

func try_escape(exit_door: Interactable) -> void:
	if has_fuse and has_key:
		is_dead_or_won = true
		if exit_door != null and exit_door.door_hinge != null:
			var tw := create_tween()
			tw.tween_property(exit_door.door_hinge, "rotation:y", exit_door.door_hinge.rotation.y + deg_to_rad(95.0), 0.7)
		if hud != null:
			if hud.has_method("play_voice_line"):
				hud.play_voice_line("escaped_victory")
			if hud.has_method("show_victory"):
				hud.show_victory(current_day)
	elif not has_fuse and not has_key:
		if hud != null and hud.has_method("play_voice_line"):
			hud.play_voice_line("need_items")
	elif not has_fuse:
		if hud != null and hud.has_method("play_voice_line"):
			hud.play_voice_line("need_fuse")
	else:
		if hud != null and hud.has_method("play_voice_line"):
			hud.play_voice_line("need_key")

func on_caught_by_monster(monster_pos: Vector3) -> void:
	if is_dead_or_won or is_hidden:
		return
	is_dead_or_won = true
	# Turn camera toward monster for jumpscare impact
	var dir := (monster_pos - global_position)
	dir.y = 0.0
	if dir.length() > 0.01:
		yaw = atan2(-dir.x, -dir.z)
		pitch = deg_to_rad(8.0)
		_apply_rotation()
	if hud != null and hud.has_method("show_jumpscare"):
		hud.show_jumpscare(current_day, max_days)

func respawn_next_day() -> void:
	current_day += 1
	if current_day > max_days:
		get_tree().reload_current_scene()
		return
	is_dead_or_won = false
	is_hidden = false
	current_hide_spot = null
	global_position = _spawn_pos
	yaw = _spawn_yaw
	pitch = 0.0
	if head != null:
		head.position.y = _base_head_y
	_apply_rotation()
	wakeup_anim_time = 1.1
	if hud != null:
		if hud.has_method("update_day"):
			hud.update_day(current_day, max_days)
		if hud.has_method("play_voice_line"):
			hud.play_voice_line("day_respawn")