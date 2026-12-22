extends CharacterBody3D

@export var patrol_speed: float = 3.0
@export var gravity: float = 18.0

var waypoints: Array[Vector3] = [
	Vector3(-10, 1, -10),
	Vector3(10, 1, -10),
	Vector3(10, 1, 10),
	Vector3(-10, 1, 10)
]
var current_target_idx: int = 0

func _physics_process(delta: float) -> int:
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
	else:
		velocity.x = 0
		velocity.z = 0

	move_and_slide()

	# Check collision with player
	for i in range(get_slide_collision_count()):
		var collision = get_slide_collision(i)
		if collision.get_collider().is_in_group("player"):
			# Restart level on hit
			get_tree().reload_current_scene()

	return 0