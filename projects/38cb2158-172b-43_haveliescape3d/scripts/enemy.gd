extends CharacterBody3D

var player: CharacterBody3D
var game: Node
var waypoints := [Vector3(0, 0.1, -12), Vector3(-5, 0.1, -7), Vector3(5, 0.1, -16), Vector3(0, 0.1, -22)]
var waypoint_index := 0
var chasing := false
var hidden := false
var lost_sight_time := 0.0
var speed := 2.0
var gravity := 9.8
var eye_light: OmniLight3D

func _ready() -> void:
	game = get_parent()
	player = game.get_node_or_null("Player")
	var body_mesh := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.42
	capsule.height = 1.9
	body_mesh.mesh = capsule
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.025, 0.018, 0.04)
	material.roughness = 0.9
	body_mesh.material_override = material
	body_mesh.position.y = 0.95
	add_child(body_mesh)
	var col := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.42
	shape.height = 1.9
	col.shape = shape
	col.position.y = 0.95
	add_child(col)
	eye_light = OmniLight3D.new()
	eye_light.position = Vector3(0, 1.35, -0.35)
	eye_light.light_color = Color(1, 0.01, 0.01)
	eye_light.light_energy = 1.8
	eye_light.omni_range = 2.5
	eye_light.shadow_enabled = false
	add_child(eye_light)

func _physics_process(delta: float) -> void:
	if player == null or game.game_state != "playing":
		return
	if hidden or player.is_hidden:
		lost_sight_time += delta
		if lost_sight_time >= 3.0:
			chasing = false
	else:
		lost_sight_time = 0.0
		var distance := global_position.distance_to(player.global_position)
		var to_player := (player.global_position - global_position).normalized()
		var facing := -global_transform.basis.z
		var in_cone := facing.dot(to_player) > 0.25
		if distance < 2.6 or (distance < 11.0 and in_cone):
			chasing = true
	if chasing and not player.is_hidden:
		speed = 3.7
		_move_toward(player.global_position, delta)
		if global_position.distance_to(player.global_position) < 1.15:
			game.game_over()
	else:
		speed = 1.65
		_move_toward(waypoints[waypoint_index], delta)
		if global_position.distance_to(waypoints[waypoint_index]) < 0.8:
			waypoint_index = (waypoint_index + 1) % waypoints.size()

func _move_toward(target: Vector3, delta: float) -> void:
	var flat := target - global_position
	flat.y = 0
	if flat.length() > 0.1:
		velocity.x = flat.normalized().x * speed
		velocity.z = flat.normalized().z * speed
		look_at(Vector3(target.x, global_position.y, target.z), Vector3.UP)
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = -0.1
	move_and_slide()

func set_player_hidden(value: bool) -> void:
	hidden = value
