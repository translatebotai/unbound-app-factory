extends CharacterBody3D

@export var patrol_speed: float = 3.8
@export var chase_speed: float = 5.0
@export var detection_radius: float = 6.2
@export var waypoint_threshold: float = 0.9
@export var gravity: float = 24.0

@onready var nav_agent: NavigationAgent3D = $NavigationAgent3D
@onready var cube_visual: Node3D = $Visual
@onready var hitbox: Area3D = $Hitbox

var target_player: CharacterBody3D = null
var patrol_points: Array = []
var current_index: int = 0
var active: bool = true
var bob_time: float = 0.0
var spawn_pos: Vector3 = Vector3.ZERO
var nav_ready: bool = false

func _ready() -> void:
	spawn_pos = global_position
	floor_snap_length = 0.3
	nav_agent.path_desired_distance = 0.65
	nav_agent.target_desired_distance = 0.65
	hitbox.body_entered.connect(_on_hitbox_body_entered)
	call_deferred("_enable_nav_agent")

func _enable_nav_agent() -> void:
	await get_tree().physics_frame
	nav_ready = true
	if patrol_points.size() > 0:
		nav_agent.set_target_position(patrol_points[current_index])

func setup(player_ref: CharacterBody3D, route: Array) -> void:
	target_player = player_ref
	patrol_points = route
	current_index = 0
	if patrol_points.size() > 0:
		# Snap near first waypoint's XZ if scene spawn differs
		if is_inside_tree():
			nav_agent.set_target_position(patrol_points[0])

func set_active(is_active: bool) -> void:
	active = is_active
	if not active:
		velocity.x = 0.0
		velocity.z = 0.0

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0

	if not active:
		move_and_slide()
		return

	var chasing := false
	var goal := global_position

	if target_player != null and is_instance_valid(target_player):
		var dist_to_player := global_position.distance_to(target_player.global_position)
		if dist_to_player <= detection_radius and target_player.input_enabled:
			chasing = true
			goal = target_player.global_position

	if not chasing and patrol_points.size() > 0:
		goal = patrol_points[current_index]
		var flat_dist := Vector2(global_position.x - goal.x, global_position.z - goal.z).length()
		if flat_dist <= waypoint_threshold:
			current_index = (current_index + 1) % patrol_points.size()
			goal = patrol_points[current_index]

	var steer_point := goal
	if nav_ready:
		nav_agent.set_target_position(goal)
		if not nav_agent.is_navigation_finished():
			var next_pos := nav_agent.get_next_path_position()
			var next_flat_dist := Vector2(next_pos.x - global_position.x, next_pos.z - global_position.z).length()
			if next_flat_dist > 0.08:
				steer_point = next_pos

	var dir := steer_point - global_position
	dir.y = 0.0
	var speed := chase_speed if chasing else patrol_speed
	if dir.length_squared() > 0.002:
		dir = dir.normalized()
		velocity.x = move_toward(velocity.x, dir.x * speed, 14.0 * delta)
		velocity.z = move_toward(velocity.z, dir.z * speed, 14.0 * delta)
		var target_yaw := atan2(dir.x, dir.z)
		cube_visual.rotation.y = lerp_angle(cube_visual.rotation.y, target_yaw, 8.0 * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 12.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 12.0 * delta)

	move_and_slide()

	# Keep sentinel grounded on the arena even in edge cases.
	if global_position.y < -2.0:
		global_position = spawn_pos + Vector3(0.0, 0.3, 0.0)
		velocity = Vector3.ZERO

	# Check overlapping bodies in case player stays touching sentinel cube.
	for body in hitbox.get_overlapping_bodies():
		if body.is_in_group("player") and body.has_method("take_damage"):
			body.take_damage(global_position)

	bob_time += delta * (10.0 if chasing else 5.5)
	cube_visual.position.y = 0.6 + absf(sin(bob_time)) * 0.1
	cube_visual.rotation.x = sin(bob_time) * 0.06

func _on_hitbox_body_entered(body: Node3D) -> void:
	if not active:
		return
	if body.is_in_group("player") and body.has_method("take_damage"):
		body.take_damage(global_position)