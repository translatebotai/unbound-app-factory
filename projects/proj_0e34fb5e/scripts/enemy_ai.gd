extends CharacterBody3D

@export var patrol_speed: float = 3.5
@export var gravity: float = 18.0

var waypoints: Array[Vector3] = [
	Vector3(-12, 1, -12),
	Vector3(12, 1, -12),
	Vector3(12, 1, 12),
	Vector3(-12, 1, 12)
]
var current_target_idx: int = 0

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta

	var target = waypoints[current_target_idx]
	target.y = global_position.y
	var direction = (target - global_position)
	
	if direction.length() < 1.5:
		current_target_idx = (current_target_idx + 1) % waypoints.size()
	
	direction = direction.normalized()
	if direction != Vector3.ZERO:
		velocity.x = direction.x * patrol_speed
		velocity.z = direction.z * patrol_speed
		rotate_y(deg_to_rad(180) * delta)
	else:
		velocity.x = 0
		velocity.z = 0

	move_and_slide()

	for i in range(get_slide_collision_count()):
		var collision = get_slide_collision(i)
		if collision.get_collider().is_in_group("player"):
			var hud = get_node_or_null("/root/Main/HUD")
			if hud:
				hud.trigger_game_over()