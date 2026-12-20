class_name EnemyPret
extends CharacterBody3D

## Glowing-eyed 3D Haveli Pret (Ghost) AI.
## Patrols cleanly between Hall, Kitchen archway, and Basement (once unlocked).
## Seeing player triggers heartbeat warning + chase; hiding inside any Almirah
## makes the Pret lose sight after 3.0 seconds and walk away.

signal player_spotted()
signal player_caught()
signal danger_level_changed(level: float)

enum State { PATROL, CHASE, SEARCH_HIDDEN }

const PATROL_SPEED := 2.45
const CHASE_SPEED := 3.45
const DETECT_RANGE := 11.2
const CATCH_RANGE := 1.48
const HIDE_LOSE_TIME := 3.0

var state: State = State.PATROL
var ai_active: bool = true
var basement_open: bool = false

var _player: PlayerController
var _sfx: AudioSFX
var _nav_agent: NavigationAgent3D
var _visual_root: Node3D
var _grace_timer: float = 4.2
var _hidden_timer: float = 0.0
var _heartbeat_timer: float = 0.0

var _patrol_index: int = 0
var _ground_patrol: Array[Vector3] = [
	Vector3(8.0, 0.0, 0.2),
	Vector3(3.5, 0.0, 0.0),
	Vector3(-2.6, 0.0, -2.5),
	Vector3(-3.2, 0.0, 2.2),
	Vector3(2.8, 0.0, -3.5)
]
var _basement_patrol: Array[Vector3] = [
	Vector3(0.0, 0.0, -4.6),
	Vector3(0.0, -1.7, -9.4),
	Vector3(0.0, -3.4, -14.2),
	Vector3(3.4, -3.4, -16.8),
	Vector3(-3.4, -3.4, -16.8),
	Vector3(0.0, -3.4, -14.2),
	Vector3(0.0, -1.7, -9.4),
	Vector3(0.0, 0.0, -4.6)
]
var _current_route: Array[Vector3] = []
var _last_seen_pos: Vector3 = Vector3.ZERO


func setup(player: PlayerController, sfx: AudioSFX) -> void:
	_player = player
	_sfx = sfx


func _ready() -> void:
	floor_max_angle = deg_to_rad(52.0)

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.42
	cap.height = 1.9
	col.shape = cap
	col.position = Vector3(0.0, 0.95, 0.0)
	add_child(col)

	_nav_agent = NavigationAgent3D.new()
	_nav_agent.path_desired_distance = 0.6
	_nav_agent.target_desired_distance = 0.9
	add_child(_nav_agent)

	_build_ghost_mesh()
	_rebuild_route()


func _build_ghost_mesh() -> void:
	_visual_root = Node3D.new()
	_visual_root.name = "GhostVisual"
	add_child(_visual_root)

	var robe_mat := StandardMaterial3D.new()
	robe_mat.albedo_color = Color(0.06, 0.05, 0.08, 0.92)
	robe_mat.roughness = 0.95
	robe_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	# Shroud body
	var body := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.28
	bm.bottom_radius = 0.62
	bm.height = 1.65
	body.mesh = bm
	body.material_override = robe_mat
	body.position = Vector3(0.0, 0.92, 0.0)
	_visual_root.add_child(body)

	# Shoulders & draped sleeves
	var shoulders := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.44
	sm.height = 0.56
	shoulders.mesh = sm
	shoulders.material_override = robe_mat
	shoulders.position = Vector3(0.0, 1.56, 0.0)
	shoulders.scale = Vector3(1.22, 0.9, 0.85)
	_visual_root.add_child(shoulders)

	# Hooded head
	var head := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.30
	hm.height = 0.60
	head.mesh = hm
	head.material_override = robe_mat
	head.position = Vector3(0.0, 1.92, 0.02)
	_visual_root.add_child(head)

	# Two intensely glowing crimson-red eyes
	var eye_mat := StandardMaterial3D.new()
	eye_mat.albedo_color = Color(1.0, 0.22, 0.12)
	eye_mat.emission_enabled = true
	eye_mat.emission = Color(1.0, 0.14, 0.08)
	eye_mat.emission_energy_multiplier = 4.2

	for ex in [-0.10, 0.10]:
		var eye := MeshInstance3D.new()
		var em := SphereMesh.new()
		em.radius = 0.048
		em.height = 0.075
		eye.mesh = em
		eye.material_override = eye_mat
		eye.position = Vector3(ex, 1.95, 0.27)
		_visual_root.add_child(eye)

	# Eerie local aura light (no shadows for smooth 60FPS mobile)
	var aura := OmniLight3D.new()
	aura.light_color = Color(1.0, 0.22, 0.18)
	aura.light_energy = 1.45
	aura.omni_range = 4.8
	aura.shadow_enabled = false
	aura.position = Vector3(0.0, 1.85, 0.35)
	_visual_root.add_child(aura)


func reset_enemy(spawn_pos: Vector3) -> void:
	global_position = spawn_pos
	velocity = Vector3.ZERO
	state = State.PATROL
	ai_active = true
	basement_open = false
	_grace_timer = 4.2
	_hidden_timer = 0.0
	_patrol_index = 0
	_rebuild_route()
	danger_level_changed.emit(0.0)


func on_basement_unlocked() -> void:
	basement_open = true
	_rebuild_route()


func _rebuild_route() -> void:
	_current_route.clear()
	for p in _ground_patrol:
		_current_route.append(p)
	if basement_open:
		for p in _basement_patrol:
			_current_route.append(p)


func _physics_process(delta: float) -> void:
	# Floating ghostly hover animation
	var t := Time.get_ticks_msec() * 0.001
	_visual_root.position.y = sin(t * 2.6) * 0.14
	_visual_root.rotation.z = sin(t * 1.9) * 0.045

	if not ai_active or _player == null:
		danger_level_changed.emit(0.0)
		return

	if _grace_timer > 0.0:
		_grace_timer -= delta

	var dist_to_player := global_position.distance_to(_player.global_position)
	var dy := absf(global_position.y - _player.global_position.y)
	var can_see := false

	if _grace_timer <= 0.0 and not _player.is_hidden and dist_to_player <= DETECT_RANGE and dy < 2.3:
		can_see = _has_line_of_sight(_player.get_eye_position())
		if dist_to_player < 3.4 and dy < 1.6:
			can_see = true

	# State transitions
	match state:
		State.PATROL:
			if can_see:
				state = State.CHASE
				_last_seen_pos = _player.global_position
				_hidden_timer = 0.0
				player_spotted.emit()
		State.CHASE:
			if _player.is_hidden:
				state = State.SEARCH_HIDDEN
				_hidden_timer = 0.0
			elif can_see:
				_last_seen_pos = _player.global_position
			elif dist_to_player > DETECT_RANGE * 1.35 or dy > 2.8:
				state = State.PATROL
		State.SEARCH_HIDDEN:
			if not _player.is_hidden and can_see:
				state = State.CHASE
				_hidden_timer = 0.0
			else:
				_hidden_timer += delta
				if _hidden_timer >= HIDE_LOSE_TIME:
					state = State.PATROL
					_hidden_timer = 0.0
					# Advance patrol away from player
					_patrol_index = (_patrol_index + 2) % maxi(1, _current_route.size())

	# Danger vignette & heartbeat SFX
	var danger := 0.0
	if state == State.CHASE:
		danger = clampf(1.0 - (dist_to_player / 13.0), 0.35, 1.0)
	elif state == State.SEARCH_HIDDEN:
		danger = clampf(0.65 * (1.0 - _hidden_timer / HIDE_LOSE_TIME), 0.15, 0.65)
	elif dist_to_player < 9.5 and dy < 2.2:
		danger = clampf(1.0 - (dist_to_player / 9.5), 0.0, 0.5)
	danger_level_changed.emit(danger)

	if danger > 0.32:
		_heartbeat_timer -= delta
		if _heartbeat_timer <= 0.0:
			_heartbeat_timer = lerpf(0.98, 0.42, clampf((danger - 0.3) / 0.7, 0.0, 1.0))
			if _sfx != null:
				_sfx.play_heartbeat()

	# Movement target selection
	var move_target := global_position
	var speed := PATROL_SPEED
	match state:
		State.PATROL:
			if _current_route.size() > 0:
				move_target = _current_route[_patrol_index]
				if Vector2(global_position.x - move_target.x, global_position.z - move_target.z).length() < 1.15 and absf(global_position.y - move_target.y) < 1.6:
					_patrol_index = (_patrol_index + 1) % _current_route.size()
					move_target = _current_route[_patrol_index]
		State.CHASE:
			move_target = _last_seen_pos
			speed = CHASE_SPEED
		State.SEARCH_HIDDEN:
			move_target = _last_seen_pos
			speed = PATROL_SPEED * 0.65

	_move_toward_point(move_target, speed, delta)

	# Catch check
	if not _player.is_hidden and _grace_timer <= 0.0 and dist_to_player <= CATCH_RANGE and dy < 1.55:
		ai_active = false
		player_caught.emit()


func _move_toward_point(target: Vector3, speed: float, delta: float) -> void:
	var to_target := target - global_position
	var hvec := Vector2(to_target.x, to_target.z)
	if hvec.length() > 0.25:
		var dir := Vector3(hvec.x, 0.0, hvec.y).normalized()
		velocity.x = lerpf(velocity.x, dir.x * speed, minf(1.0, delta * 7.0))
		velocity.z = lerpf(velocity.z, dir.z * speed, minf(1.0, delta * 7.0))
		var target_yaw := atan2(dir.x, dir.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, minf(1.0, delta * 6.5))
	else:
		velocity.x = lerpf(velocity.x, 0.0, minf(1.0, delta * 8.0))
		velocity.z = lerpf(velocity.z, 0.0, minf(1.0, delta * 8.0))

	# Smooth vertical glide across ramps/stairs
	velocity.y = clampf((target.y - global_position.y) * 3.0, -3.5, 3.5)
	move_and_slide()

	# Simple wall slide recovery while patrolling so ghost never gets stuck on corners
	if state == State.PATROL and is_on_wall() and Vector2(velocity.x, velocity.z).length() < 0.35:
		_patrol_index = (_patrol_index + 1) % maxi(1, _current_route.size())


func _has_line_of_sight(target_pos: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	if space == null:
		return false
	var from := global_position + Vector3(0.0, 1.65, 0.0)
	var query := PhysicsRayQueryParameters3D.create(from, target_pos)
	query.exclude = [get_rid(), _player.get_rid()]
	var hit := space.intersect_ray(query)
	return hit.is_empty()
