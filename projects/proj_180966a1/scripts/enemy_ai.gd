extends CharacterBody3D
## Smart Hunting Ghost AI (Bhootni) with Waypoint Graph BFS, LOS, Sound Investigation & Jumpscare.

const AssetHelper = preload("res://scripts/asset_helper.gd")

enum State { IDLE, PATROL, INVESTIGATE_SOUND, CHASE, JUMPSCARE }

@export var patrol_speed: float = 1.85
@export var investigate_speed: float = 2.65
@export var chase_speed: float = 3.22
@export var sight_range: float = 10.5
@export var catch_distance: float = 1.48

var state: State = State.IDLE
var model: Node3D
var anim_player: AnimationPlayer
var eye_light: OmniLight3D
var player: Node3D = null

var waypoints: Array[Vector3] = []
var adjacency: Dictionary = {} # int -> Array[int]
var current_wp: int = 0
var path_queue: Array[int] = []
var investigate_target: Vector3 = Vector3.ZERO
var investigate_timer: float = 0.0
var chase_lost_timer: float = 0.0
var step_timer: float = 0.0
var active: bool = false
var spotted_cooldown: float = 0.0
var sway_time: float = 0.0

signal player_caught()
signal player_spotted()
signal player_lost()
signal ghost_step(dist: float)
signal distance_updated(dist: float, is_chasing: bool)

func _ready() -> void:
	collision_layer = 4 # Enemy
	collision_mask = 1  # World

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.36
	cap.height = 1.9
	col.shape = cap
	col.position.y = 0.98
	add_child(col)

	model = AssetHelper.load_glb_or_fallback("res://assets/models/enemy_monster.glb", _build_fallback_bhootni)
	AssetHelper.fit_to_height(model, 2.05, true)
	add_child(model)

	anim_player = AssetHelper.find_animation_player(model)
	_play_anim_matching("walk")

	# Eerie faint red glow eyes/aura so silhouette reads ominously in dark fog
	eye_light = OmniLight3D.new()
	eye_light.light_color = Color(0.95, 0.14, 0.14)
	eye_light.light_energy = 1.65
	eye_light.omni_range = 4.2
	eye_light.position = Vector3(0.0, 1.65, 0.25)
	add_child(eye_light)


func _build_fallback_bhootni() -> Node3D:
	var root := Node3D.new()
	# Torn saree-like dark robe cone
	var body := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.22
	cyl.bottom_radius = 0.48
	cyl.height = 1.55
	body.mesh = cyl
	body.position.y = 0.78
	body.material_override = AssetHelper.make_material(Color(0.12, 0.06, 0.08), 0.92)
	root.add_child(body)

	# Pale head
	var head := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.21
	sph.height = 0.46
	head.mesh = sph
	head.position.y = 1.72
	head.material_override = AssetHelper.make_material(Color(0.68, 0.65, 0.62), 0.7)
	root.add_child(head)

	# Long black hair silhouette
	var hair := MeshInstance3D.new()
	var hbox := BoxMesh.new()
	hbox.size = Vector3(0.42, 0.65, 0.26)
	hair.mesh = hbox
	hair.position = Vector3(0.0, 1.55, -0.09)
	hair.material_override = AssetHelper.make_material(Color(0.03, 0.02, 0.03), 0.95)
	root.add_child(hair)

	# Glowing red eyes
	var eye_mat := AssetHelper.make_material(Color(1.0, 0.08, 0.08), 0.1, 0.0, Color(1.0, 0.05, 0.05), 5.0)
	for side in [-0.075, 0.075]:
		var eye := MeshInstance3D.new()
		var es := SphereMesh.new()
		es.radius = 0.032
		eye.mesh = es
		eye.position = Vector3(side, 1.74, 0.18)
		eye.material_override = eye_mat
		root.add_child(eye)

	# Reaching arms
	for side in [-0.32, 0.32]:
		var arm := MeshInstance3D.new()
		var ac := CylinderMesh.new()
		ac.top_radius = 0.055
		ac.bottom_radius = 0.038
		ac.height = 0.68
		arm.mesh = ac
		arm.position = Vector3(side, 1.38, 0.24)
		arm.rotation_degrees = Vector3(72.0, 0.0, -10.0 if side < 0 else 10.0)
		arm.material_override = AssetHelper.make_material(Color(0.56, 0.52, 0.49), 0.8)
		root.add_child(arm)
	return root


func _play_anim_matching(keyword: String) -> void:
	if anim_player == null:
		return
	var anims := anim_player.get_animation_list()
	for a in anims:
		if keyword.to_lower() in a.to_lower():
			if anim_player.current_animation != a:
				anim_player.play(a)
			return
	if anims.size() > 0 and anim_player.current_animation != anims[0]:
		anim_player.play(anims[0])


func setup_waypoints(pts: Array[Vector3], adj: Dictionary, start_wp: int, target_player: Node3D) -> void:
	waypoints = pts
	adjacency = adj
	current_wp = start_wp
	player = target_player
	global_position = waypoints[start_wp]
	path_queue.clear()


func activate() -> void:
	active = true
	state = State.PATROL
	_pick_next_patrol_path()


func reset_to_spawn(start_wp: int) -> void:
	active = false
	state = State.IDLE
	current_wp = start_wp
	global_position = waypoints[start_wp]
	path_queue.clear()
	velocity = Vector3.ZERO
	chase_lost_timer = 0.0
	investigate_timer = 0.0


func alert_sound(sound_pos: Vector3, loudness: float = 12.0) -> void:
	if not active or state == State.JUMPSCARE:
		return
	var dist := global_position.distance_to(sound_pos)
	if dist <= loudness + 4.5 and state != State.CHASE:
		state = State.INVESTIGATE_SOUND
		investigate_target = sound_pos
		investigate_timer = 5.5
		var nearest := _nearest_waypoint(sound_pos)
		path_queue = _bfs_path(_nearest_waypoint(global_position), nearest)


func _physics_process(delta: float) -> void:
	sway_time += delta * (7.5 if state == State.CHASE else 3.2)
	if model != null:
		model.rotation.z = sin(sway_time) * (0.07 if state == State.CHASE else 0.03)
		model.position.y = abs(sin(sway_time * 0.5)) * 0.06

	if not active or player == null or state == State.JUMPSCARE:
		return

	spotted_cooldown = maxf(0.0, spotted_cooldown - delta)
	var dist_to_player := global_position.distance_to(player.global_position)
	distance_updated.emit(dist_to_player, state == State.CHASE)

	# Eye light pulse intensifies during chase
	eye_light.light_energy = 2.6 + sin(sway_time * 2.0) * 0.8 if state == State.CHASE else 1.4

	# Check catch condition
	if not player.is_hidden and dist_to_player <= catch_distance:
		state = State.JUMPSCARE
		velocity = Vector3.ZERO
		_play_anim_matching("attack")
		player_caught.emit()
		return

	# Check line of sight
	var sees_player := _can_see_player(dist_to_player)
	if sees_player:
		if state != State.CHASE:
			state = State.CHASE
			_play_anim_matching("run")
			if spotted_cooldown <= 0.0:
				player_spotted.emit()
				spotted_cooldown = 7.0
		chase_lost_timer = 4.2
		investigate_target = player.global_position

	match state:
		State.PATROL:
			_play_anim_matching("walk")
			_follow_path(delta, patrol_speed)
			if path_queue.is_empty():
				_pick_next_patrol_path()

		State.INVESTIGATE_SOUND:
			_play_anim_matching("walk")
			investigate_timer -= delta
			if not path_queue.is_empty():
				_follow_path(delta, investigate_speed)
			else:
				_move_towards(investigate_target, investigate_speed * 0.8, delta)
			if investigate_timer <= 0.0:
				state = State.PATROL
				_pick_next_patrol_path()

		State.CHASE:
			chase_lost_timer -= delta
			if sees_player:
				_move_towards(player.global_position, chase_speed, delta)
			else:
				# Follow waypoint graph toward last seen spot
				if path_queue.is_empty():
					var target_wp := _nearest_waypoint(investigate_target)
					path_queue = _bfs_path(_nearest_waypoint(global_position), target_wp)
				if not path_queue.is_empty():
					_follow_path(delta, chase_speed * 0.92)
				else:
					_move_towards(investigate_target, chase_speed * 0.82, delta)

			if chase_lost_timer <= 0.0:
				state = State.PATROL
				player_lost.emit()
				_pick_next_patrol_path()

	# Footsteps cadence
	var flat_spd := Vector2(velocity.x, velocity.z).length()
	if flat_spd > 0.3:
		step_timer -= delta
		if step_timer <= 0.0:
			step_timer = 0.36 if state == State.CHASE else 0.58
			ghost_step.emit(dist_to_player)


func _can_see_player(dist: float) -> bool:
	if player.is_hidden:
		return false
	if dist > sight_range:
		return false
	# Raycast against World layer (layer 1)
	var space := get_world_3d().direct_space_state
	var from := global_position + Vector3(0.0, 1.5, 0.0)
	var to := player.global_position + Vector3(0.0, 1.25, 0.0)
	var query := PhysicsRayQueryParameters3D.create(from, to, 1)
	var hit := space.intersect_ray(query)
	if not hit.is_empty():
		return false
	# Front cone check or very close awareness
	if dist < 3.2:
		return true
	var to_dir := (player.global_position - global_position).normalized()
	var fwd := global_transform.basis.z
	return fwd.dot(to_dir) > 0.25


func _move_towards(target: Vector3, spd: float, delta: float) -> void:
	var dir := target - global_position
	dir.y = 0.0
	if dir.length_squared() < 0.08:
		velocity = Vector3.ZERO
		return
	dir = dir.normalized()
	var desired_yaw := atan2(dir.x, dir.z)
	rotation.y = lerp_angle(rotation.y, desired_yaw, minf(delta * 7.5, 1.0))
	velocity.x = dir.x * spd
	velocity.z = dir.z * spd
	velocity.y = 0.0
	move_and_slide()


func _follow_path(delta: float, spd: float) -> void:
	if path_queue.is_empty():
		return
	var next_wp: int = path_queue[0]
	var target: Vector3 = waypoints[next_wp]
	var dist := Vector2(target.x - global_position.x, target.z - global_position.z).length()
	if dist < 0.55:
		current_wp = next_wp
		path_queue.pop_front()
		return
	_move_towards(target, spd, delta)


func _pick_next_patrol_path() -> void:
	if waypoints.is_empty():
		return
	var cur := _nearest_waypoint(global_position)
	var dest := randi() % waypoints.size()
	if dest == cur:
		dest = (cur + 2) % waypoints.size()
	path_queue = _bfs_path(cur, dest)


func _nearest_waypoint(pos: Vector3) -> int:
	var best_idx := 0
	var best_d := 99999.0
	for i in range(waypoints.size()):
		var d := waypoints[i].distance_squared_to(pos)
		if d < best_d:
			best_d = d
			best_idx = i
	return best_idx


func _bfs_path(start_id: int, goal_id: int) -> Array[int]:
	var result: Array[int] = []
	if start_id == goal_id:
		result.append(goal_id)
		return result
	var visited: Dictionary = {start_id: true}
	var parent: Dictionary = {}
	var queue: Array[int] = [start_id]
	while queue.size() > 0:
		var u: int = queue.pop_front()
		if u == goal_id:
			break
		var neighbors: Array = adjacency.get(u, [])
		for v in neighbors:
			if not visited.has(v):
				visited[v] = true
				parent[v] = u
				queue.append(v)
	if not parent.has(goal_id):
		return result
	var cur := goal_id
	while cur != start_id:
		result.push_front(cur)
		cur = parent[cur]
	return result