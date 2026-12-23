extends CharacterBody3D

@export var move_speed: float = 2.8
@export var detection_range: float = 12.0
@export var attack_range: float = 1.8

@onready var nav_agent: NavigationAgent3D = $NavigationAgent3D
@onready var player: CharacterBody3D = get_tree().get_first_node_in_group("player")

var patrol_points: Array[Vector3] = [
	Vector3(0, 0, -5),
	Vector3(8, 0, -5),
	Vector3(8, 0, -18),
	Vector3(-6, 0, -18)
]
var current_patrol_idx: int = 0
var state: String = "patrol" # patrol, chase

func _ready() -> void:
	call_deferred("setup_ai")

func setup_ai() -> void:
	await get_tree().create_timer(1.0).timeout
	if not player:
		player = get_tree().get_first_node_in_group("player")

func _physics_process(delta: float) -> void:
	if GameManager.is_game_over: return
	if not player:
		player = get_tree().get_first_node_in_group("player")
		return

	var dist_to_player = global_position.distance_to(player.global_position)

	# If player is hiding, ghost loses player and returns to patrol
	if GameManager.is_hiding:
		state = "patrol"
	elif dist_to_player <= detection_range:
		state = "chase"
	elif dist_to_player > detection_range * 1.5 and state == "chase":
		state = "patrol"

	if state == "chase":
		nav_agent.target_position = player.global_position
		if dist_to_player <= attack_range:
			GameManager.trigger_game_over()
	else:
		# Patrol
		if nav_agent.is_navigation_finished() or global_position.distance_to(patrol_points[current_patrol_idx]) < 2.0:
			current_patrol_idx = (current_patrol_idx + 1) % patrol_points.size()
			nav_agent.target_position = patrol_points[current_patrol_idx]

	var next_pos = nav_agent.get_next_path_position()
	var velocity_dir = (next_pos - global_position).normalized()
	velocity.x = velocity_dir.x * move_speed
	velocity.z = velocity_dir.z * move_speed
	
	if not is_on_floor():
		velocity.y -= 9.8 * delta

	if velocity_dir.length() > 0.1:
		look_at(Vector3(player.global_position.x if state == "chase" else next_pos.x, global_position.y, player.global_position.z if state == "chase" else next_pos.z), Vector3.UP)

	move_and_slide()
