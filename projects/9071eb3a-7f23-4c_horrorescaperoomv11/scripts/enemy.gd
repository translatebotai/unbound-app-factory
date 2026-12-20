extends CharacterBody3D

@export var player_path: NodePath
var player: Node3D = null
var speed: float = 2.4
var patrol_points: Array[Vector3] = [
	Vector3(0, 0, -5),
	Vector3(0, 0, -22),
	Vector3(-6, 0, -22),
	Vector3(6, 0, -22)
]
var current_target_idx: int = 0
@onready var raycast: RayCast3D = $RayCast3D


func _ready() -> void:
	if not player_path.is_empty():
		player = get_node(player_path)


func _physics_process(delta: float) -> void:
	if not player:
		return

	var dist_to_player := global_position.distance_to(player.global_position)
	
	# Chase player if close or line of sight
	if dist_to_player < 10.0:
		var dir := (player.global_position - global_position).normalized()
		velocity.x = dir.x * (speed * 1.3)
		velocity.z = dir.z * (speed * 1.3)
		look_at(Vector3(player.global_position.x, global_position.y, player.global_position.z), Vector3.UP)
		
		# If caught player
		if dist_to_player < 1.4:
			get_tree().call_group("game_controller", "trigger_game_over")
	else:
		# Patrol
		var target := patrol_points[current_target_idx]
		var dist := global_position.distance_to(target)
		if dist < 1.5:
			current_target_idx = (current_target_idx + 1) % patrol_points.size()
		else:
			var dir := (target - global_position).normalized()
			velocity.x = dir.x * speed
			velocity.z = dir.z * speed
			look_at(Vector3(target.x, global_position.y, target.z), Vector3.UP)

	if not is_on_floor():
		velocity.y -= 9.8 * delta
	else:
		velocity.y = -0.1

	move_and_slide()
