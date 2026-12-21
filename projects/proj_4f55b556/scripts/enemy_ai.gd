extends CharacterBody3D
## Patrolling red enemy cube using NavigationAgent3D with smart arena fallback & chase mode.

@export var patrol_speed: float = 3.6
@export var chase_speed: float = 5.0
@export var detection_range: float = 4.6
@export var waypoints: PackedVector3Array = PackedVector3Array()

var _current_wp_idx: int = 0
var _gravity: float = 24.0
var _player: CharacterBody3D = null
var _alerted: bool = false
var _eye_mat: StandardMaterial3D = null
var _body_mat: StandardMaterial3D = null
var _pulse_time: float = 0.0
var _repath_timer: float = 0.0
var _active: bool = true

@onready var _nav_agent: NavigationAgent3D = $NavigationAgent3D
@onready var _hitbox: Area3D = $Hitbox
@onready var _mesh: MeshInstance3D = $BodyMesh


func _ready() -> void:
	_gravity = ProjectSettings.get_setting("physics/3d/default_gravity", 24.0)
	add_to_group("enemies")
	if _hitbox:
		_hitbox.body_entered.connect(_on_hitbox_body_entered)

	if _mesh and _mesh.material_override is StandardMaterial3D:
		_body_mat = _mesh.material_override.duplicate() as StandardMaterial3D
		_mesh.material_override = _body_mat

	var eye_l := get_node_or_null("BodyMesh/EyeLeft") as MeshInstance3D
	if eye_l and eye_l.material_override is StandardMaterial3D:
		_eye_mat = eye_l.material_override.duplicate() as StandardMaterial3D
		eye_l.material_override = _eye_mat
		var eye_r := get_node_or_null("BodyMesh/EyeRight") as MeshInstance3D
		if eye_r:
			eye_r.material_override = _eye_mat

	if waypoints.is_empty():
		waypoints = PackedVector3Array([
			global_position + Vector3(-5.0, 0.0, 0.0),
			global_position + Vector3(5.0, 0.0, 0.0),
		])

	call_deferred("_init_nav_target")


func _init_nav_target() -> void:
	var players := get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		_player = players[0] as CharacterBody3D
	if _nav_agent and waypoints.size() > 0:
		_nav_agent.target_position = waypoints[_current_wp_idx]


func set_active(enabled: bool) -> void:
	_active = enabled
	if not enabled:
		velocity = Vector3.ZERO


func _physics_process(delta: float) -> void:
	if not _active:
		return

	_pulse_time += delta
	if not is_on_floor():
		velocity.y -= _gravity * delta
	elif velocity.y < 0.0:
		velocity.y = 0.0

	var target_pos: Vector3 = _get_current_goal()
	var move_speed: float = chase_speed if _alerted else patrol_speed

	_repath_timer -= delta
	if _repath_timer <= 0.0 and _nav_agent:
		_nav_agent.target_position = target_pos
		_repath_timer = 0.25

	var dir: Vector3 = Vector3.ZERO
	if _nav_agent and not _nav_agent.is_navigation_finished():
		var next_path_pos: Vector3 = _nav_agent.get_next_path_position()
		var to_next: Vector3 = next_path_pos - global_position
		to_next.y = 0.0
		if to_next.length_squared() > 0.04:
			dir = to_next.normalized()
	else:
		# Reliable fallback if NavigationMesh is still baking on first frame
		var fallback: Vector3 = target_pos - global_position
		fallback.y = 0.0
		if fallback.length_squared() > 0.04:
			dir = fallback.normalized()

	velocity.x = lerpf(velocity.x, dir.x * move_speed, clampf(10.0 * delta, 0.0, 1.0))
	velocity.z = lerpf(velocity.z, dir.z * move_speed, clampf(10.0 * delta, 0.0, 1.0))

	if dir.length_squared() > 0.01:
		var target_yaw: float = atan2(dir.x, dir.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, clampf(8.5 * delta, 0.0, 1.0))

	# Subtle menacing hover/hop bob on visual mesh
	if _mesh:
		var bob_speed: float = 11.0 if _alerted else 6.0
		_mesh.position.y = absf(sin(_pulse_time * bob_speed)) * 0.09
		var squash: float = 1.0 + sin(_pulse_time * bob_speed) * 0.04
		_mesh.scale = Vector3(1.0 / sqrt(squash), squash, 1.0 / sqrt(squash))

	# Update eye/body glow when chasing
	if _eye_mat:
		_eye_mat.emission_energy_multiplier = 3.2 if _alerted else 1.4
	if _body_mat:
		_body_mat.emission_energy_multiplier = 0.45 if _alerted else 0.16

	move_and_slide()

	# Advance patrol waypoint when reached
	if not _alerted and waypoints.size() > 0:
		var wp_dist: Vector2 = Vector2(
			global_position.x - waypoints[_current_wp_idx].x,
			global_position.z - waypoints[_current_wp_idx].z
		)
		if wp_dist.length() < 1.1:
			_current_wp_idx = (_current_wp_idx + 1) % waypoints.size()
			if _nav_agent:
				_nav_agent.target_position = waypoints[_current_wp_idx]

	# Keep safely inside arena walls
	global_position.x = clampf(global_position.x, -11.9, 11.9)
	global_position.z = clampf(global_position.z, -11.9, 11.9)
	if global_position.y < -2.0:
		global_position = Vector3(waypoints[0].x, 1.0, waypoints[0].z)


func _get_current_goal() -> Vector3:
	if _player and is_instance_valid(_player):
		var dist: float = global_position.distance_to(_player.global_position)
		if dist <= detection_range and _player.global_position.y < 2.2:
			_alerted = true
			return _player.global_position
		elif _alerted and dist > detection_range * 1.45:
			_alerted = false
	if waypoints.size() > 0:
		return waypoints[_current_wp_idx]
	return global_position


func _on_hitbox_body_entered(body: Node3D) -> void:
	if not _active:
		return
	if not body.is_in_group("player"):
		return
	# If player lands clearly from above, playful bounce without damage!
	if body.global_position.y > global_position.y + 0.85 and body.velocity.y <= 0.5:
		if body.has_method("bounce_up"):
			body.bounce_up(11.5)
		return
	if body.has_method("take_damage"):
		var knock_dir: Vector3 = body.global_position - global_position
		knock_dir.y = 0.0
		if knock_dir.length_squared() < 0.01:
			knock_dir = Vector3.BACK
		body.take_damage(knock_dir.normalized())