extends CharacterBody3D
class_name HaveliMonster

enum State { PATROL, INVESTIGATE, CHASE, JUMPSCARE }

const PATROL_SPEED := 2.15
const INVESTIGATE_SPEED := 2.75
const CHASE_SPEED := 3.65
const CATCH_DISTANCE := 1.45
const SIGHT_RANGE := 11.5
const GRAVITY := 18.0

var state: State = State.PATROL
var patrol_points: Array[Vector3] = []
var current_wp_idx: int = 0
var investigate_target: Vector3 = Vector3.ZERO
var investigate_timer: float = 0.0
var alert_cooldown: float = 0.0
var jumpscare_timer: float = 0.0
var _spawn_pos: Vector3 = Vector3(11.0, 0.05, 0.0)
var _anim_player: AnimationPlayer = null
var _bob_time: float = 0.0

@onready var model_root: Node3D = $ModelRoot

func _ready() -> void:
	add_to_group("monster")
	_spawn_pos = global_position
	_find_animation_player(self)

func set_patrol_points(points: Array[Vector3]) -> void:
	patrol_points = points
	current_wp_idx = 0

func _find_animation_player(node: Node) -> void:
	if node is AnimationPlayer:
		_anim_player = node
		var anims := _anim_player.get_animation_list()
		if anims.size() > 0:
			var chosen := anims[0]
			for a in anims:
				var lower := a.to_lower()
				if "walk" in lower or "run" in lower or "idle" in lower:
					chosen = a
					break
			_anim_player.play(chosen)
		return
	for c in node.get_children():
		_find_animation_player(c)

func _physics_process(delta: float) -> void:
	if alert_cooldown > 0.0:
		alert_cooldown -= delta

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0

	var player := _get_player()

	if state == State.JUMPSCARE:
		velocity.x = 0.0
		velocity.z = 0.0
		jumpscare_timer -= delta
		if jumpscare_timer <= 0.0:
			_reset_to_patrol()
			if player != null and player.has_method("respawn_next_day"):
				player.respawn_next_day()
		return

	# Check player visibility if not hidden
	if player != null and not player.get("is_hidden") and not player.get("is_dead_or_won"):
		if _can_see_player(player):
			if state != State.CHASE:
				state = State.CHASE
				if alert_cooldown <= 0.0:
					alert_cooldown = 7.0
					if player.hud != null and player.hud.has_method("play_voice_line"):
						player.hud.play_voice_line("monster_spot")
	elif player != null and player.get("is_hidden") and state == State.CHASE:
		# Player hid in Almirah! Return to patrol immediately
		state = State.PATROL

	match state:
		State.PATROL:
			_process_patrol(delta)
		State.INVESTIGATE:
			_process_investigate(delta)
		State.CHASE:
			_process_chase(player, delta)

	# Creepy stalker walk bob if no skeletal animation
	if model_root != null and _anim_player == null:
		var spd := Vector2(velocity.x, velocity.z).length()
		if spd > 0.2:
			_bob_time += delta * (spd * 3.0)
			model_root.position.y = absf(sin(_bob_time)) * 0.07
			model_root.rotation.z = sin(_bob_time * 0.5) * 0.05

func _process_patrol(delta: float) -> void:
	if patrol_points.is_empty():
		return
	var target := patrol_points[current_wp_idx]
	_move_towards(target, PATROL_SPEED, delta)
	var flat_dist := Vector2(target.x - global_position.x, target.z - global_position.z).length()
	if flat_dist < 0.65:
		current_wp_idx = (current_wp_idx + 1) % patrol_points.size()

func _process_investigate(delta: float) -> void:
	investigate_timer -= delta
	var step_target := _steer_through_doorways(investigate_target)
	_move_towards(step_target, INVESTIGATE_SPEED, delta)
	var flat_dist := Vector2(investigate_target.x - global_position.x, investigate_target.z - global_position.z).length()
	if flat_dist < 0.9 or investigate_timer <= 0.0:
		state = State.PATROL

func _process_chase(player: Node3D, delta: float) -> void:
	if player == null or player.get("is_hidden") or player.get("is_dead_or_won"):
		state = State.PATROL
		return
	var dist := global_position.distance_to(player.global_position)
	if dist <= CATCH_DISTANCE:
		state = State.JUMPSCARE
		jumpscare_timer = 2.1
		if player.has_method("on_caught_by_monster"):
			player.on_caught_by_monster(global_position + Vector3(0, 1.45, 0))
		return

	var target := _steer_through_doorways(player.global_position)
	_move_towards(target, CHASE_SPEED, delta)

	if not _can_see_player(player) and dist > 9.0:
		investigate_target = player.global_position
		investigate_timer = 4.0
		state = State.INVESTIGATE

func _steer_through_doorways(dest: Vector3) -> Vector3:
	# Smart room-doorway routing across Bedroom (X<3), Corridor (3..15, Z -2.5..2.5), Store (Z<-2.5), Main Hall (X>15)
	var my_pos := global_position
	# Bedroom doorway is at (3.0, 0, 0.0)
	if my_pos.x < 2.8 and dest.x >= 3.0:
		return Vector3(3.2, 0.0, 0.0)
	if my_pos.x > 3.2 and dest.x < 2.8:
		return Vector3(2.8, 0.0, 0.0)
	# Store room doorway is at (9.0, 0, -2.5)
	if my_pos.z < -2.7 and dest.z >= -2.5:
		return Vector3(9.0, 0.0, -2.2)
	if my_pos.z > -2.3 and dest.z < -2.7:
		return Vector3(9.0, 0.0, -2.8)
	# Main Exit Hall doorway is at (15.0, 0, 0.0)
	if my_pos.x < 14.8 and dest.x >= 15.0:
		return Vector3(15.2, 0.0, 0.0)
	if my_pos.x > 15.2 and dest.x < 14.8:
		return Vector3(14.8, 0.0, 0.0)
	return dest

func _move_towards(target: Vector3, speed: float, delta: float) -> void:
	var dir := target - global_position
	dir.y = 0.0
	if dir.length() > 0.05:
		dir = dir.normalized()
		velocity.x = dir.x * speed
		velocity.z = dir.z * speed
		var target_yaw := atan2(dir.x, dir.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, delta * 7.5)
	else:
		velocity.x = 0.0
		velocity.z = 0.0
	move_and_slide()

func _can_see_player(player: Node3D) -> bool:
	var eye_pos := global_position + Vector3(0, 1.45, 0)
	var player_eye := player.global_position + Vector3(0, 1.35, 0)
	var dist := eye_pos.distance_to(player_eye)
	if dist > SIGHT_RANGE:
		return false
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(eye_pos, player_eye)
	query.exclude = [self.get_rid()]
	query.collision_mask = 1
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		return true
	return hit.get("collider") == player

func hear_sound(sound_pos: Vector3, radius: float) -> void:
	if state == State.CHASE or state == State.JUMPSCARE:
		return
	if global_position.distance_to(sound_pos) <= radius:
		investigate_target = sound_pos
		investigate_timer = 5.0
		state = State.INVESTIGATE

func on_player_hid() -> void:
	if state == State.CHASE or state == State.INVESTIGATE:
		state = State.PATROL

func _reset_to_patrol() -> void:
	state = State.PATROL
	global_position = _spawn_pos
	current_wp_idx = 0

func _get_player() -> Node3D:
	var players := get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		return players[0] as Node3D
	return null