extends CharacterBody3D
class_name HaveliEnemy

enum State { PATROL, INVESTIGATE_NOISE, CHASE, SEARCH, ATTACK }
var state := State.PATROL
var player: HaveliPlayer
var game: Node
var points: Array[Vector3] = []
var point_index := 0
var speed := 1.65
var timer := 0.0
var bob := 0.0
var torso: MeshInstance3D
var head: MeshInstance3D
var arm_l: Node3D
var arm_r: Node3D
var target_position := Vector3.ZERO

func _ready() -> void:
	var body_shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 1.8
	body_shape.shape = capsule
	body_shape.position.y = 0.9
	add_child(body_shape)
	torso = _mesh(CapsuleMesh.new(), Vector3(0, 1.12, 0), Color(0.075, 0.045, 0.045), Vector3(0.8, 1.1, 0.65))
	_mesh(SphereMesh.new(), Vector3(0, 2.05, 0), Color(0.65, 0.57, 0.48), Vector3(0.55, 0.62, 0.52))
	head = get_child(get_child_count() - 1) as MeshInstance3D
	_mesh(SphereMesh.new(), Vector3(-0.17, 2.1, -0.235), Color(0.9, 0.025, 0.015), Vector3(0.09, 0.07, 0.045), false, true)
	_mesh(SphereMesh.new(), Vector3(0.17, 2.1, -0.235), Color(0.9, 0.025, 0.015), Vector3(0.09, 0.07, 0.045), false, true)
	arm_l = Node3D.new()
	arm_l.position = Vector3(-0.48, 1.55, 0)
	add_child(arm_l)
	_make_arm(arm_l, -1)
	arm_r = Node3D.new()
	arm_r.position = Vector3(0.48, 1.55, 0)
	add_child(arm_r)
	_make_arm(arm_r, 1)

func _mesh(mesh: Mesh, pos: Vector3, color: Color, scale_v: Vector3, collision := false, emissive := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.scale = scale_v
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	if emissive:
		mat.emission_enabled = true
		mat.emission = color
	mi.material_override = mat
	add_child(mi)
	return mi

func _make_arm(parent: Node3D, side: float) -> void:
	var mi := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.13
	mesh.height = 0.9
	mi.mesh = mesh
	mi.position = Vector3(side * 0.12, -0.42, 0)
	mi.rotation.z = -side * 0.18
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.16, 0.09, 0.075)
	mi.material_override = mat
	parent.add_child(mi)

func _physics_process(delta: float) -> void:
	if not is_instance_valid(player) or not player:
		return
	timer += delta
	bob += delta * (8.0 if state == State.CHASE else 4.0)
	arm_l.rotation.x = sin(bob) * 0.35
	arm_r.rotation.x = -sin(bob) * 0.35
	var distance := global_position.distance_to(player.global_position)
	var can_see := distance < 11.0 and _has_line_of_sight()
	if can_see and not player.hidden:
		state = State.CHASE
		target_position = player.global_position
	elif state == State.CHASE and (distance > 14.0 or player.hidden):
		state = State.SEARCH
		timer = 0.0
	match state:
		State.PATROL:
			if points.size() > 0:
				target_position = points[point_index]
				if global_position.distance_to(target_position) < 0.7:
					point_index = (point_index + 1) % points.size()
			speed = 1.35
		State.INVESTIGATE_NOISE:
			speed = 2.0
			if global_position.distance_to(target_position) < 0.8:
				state = State.SEARCH
				timer = 0.0
		State.CHASE:
			target_position = player.global_position
			speed = 3.15
			if distance < 1.35:
				state = State.ATTACK
		State.SEARCH:
			speed = 1.0
			if timer > 4.0:
				state = State.PATROL
		State.ATTACK:
			if distance > 1.8:
				state = State.CHASE
			else:
				if game and game.has_method("player_caught"):
					game.player_caught()
				state = State.SEARCH
				timer = 0.0
	var flat := target_position - global_position
	flat.y = 0
	if flat.length() > 0.15:
		velocity.x = flat.normalized().x * speed
		velocity.z = flat.normalized().z * speed
		look_at(Vector3(target_position.x, global_position.y, target_position.z), Vector3.UP)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 5.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 5.0 * delta)
	velocity.y = -0.1
	move_and_slide()

func _has_line_of_sight() -> bool:
	var from := global_position + Vector3.UP * 1.7
	var to := player.global_position + Vector3.UP * 1.2
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [self]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or hit.get("collider") == player

func investigate(pos: Vector3) -> void:
	if state != State.CHASE:
		target_position = pos
		state = State.INVESTIGATE_NOISE
