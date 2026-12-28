extends Node3D

const TOTAL_VEHICLES: int = 18
const HIGHWAY_ACTIVE_COUNT: int = 12
const ROUTE_LIMIT_Z: float = 3130.0
const FORWARD_LANES: Array[float] = [7.6, 2.8]    # Left side (+X): Slow & Overtake lane
const ONCOMING_LANES: Array[float] = [-7.6, -2.8] # Right side (-X): Oncoming lanes

var _player: Node3D
var _world: Node3D
var _vehicles: Array[Dictionary] = []

const VEHICLE_SPECS: Array = [
	{"type": "auto", "len": 2.85, "w": 1.48, "h": 1.85, "speed": 11.8, "horn": "npc_horn_1", "w_rad": 0.28},
	{"type": "bike", "len": 2.15, "w": 0.85, "h": 1.48, "speed": 15.8, "horn": "npc_horn_1", "w_rad": 0.30},
	{"type": "car", "len": 4.25, "w": 1.78, "h": 1.48, "speed": 17.0, "horn": "npc_horn_2", "w_rad": 0.32},
	{"type": "suv", "len": 4.65, "w": 1.94, "h": 1.86, "speed": 18.0, "horn": "npc_horn_2", "w_rad": 0.38},
	{"type": "truck", "len": 7.60, "w": 2.38, "h": 3.25, "speed": 13.0, "horn": "npc_horn_2", "w_rad": 0.46},
	{"type": "npc_bus", "len": 9.40, "w": 2.40, "h": 3.05, "speed": 14.2, "horn": "npc_horn_2", "w_rad": 0.48}
]

func setup(player_ref: Node3D, world_ref: Node3D) -> void:
	_player = player_ref
	_world = world_ref
	_spawn_initial_traffic()

func _spawn_initial_traffic() -> void:
	for i in range(TOTAL_VEHICLES):
		var is_forward: bool = (i % 2 == 0)
		var dir_z: float = 1.0 if is_forward else -1.0
		var lane_idx: int = (i / 2) % 2
		var lane_x: float = FORWARD_LANES[lane_idx] if is_forward else ONCOMING_LANES[lane_idx]
		var start_z: float = 95.0 + float(i) * 34.0

		var spec: Dictionary = VEHICLE_SPECS[i % VEHICLE_SPECS.size()]
		var active_now: bool = i < HIGHWAY_ACTIVE_COUNT
		var vdata: Dictionary = _create_vehicle(spec, dir_z, lane_idx, lane_x, start_z, active_now)
		_vehicles.append(vdata)

func _create_vehicle(spec: Dictionary, dir_z: float, lane_idx: int, lane_x: float, start_z: float, is_active: bool) -> Dictionary:
	var body := AnimatableBody3D.new()
	body.sync_to_physics = false
	body.position = Vector3(lane_x, 0.04, start_z if is_active else -400.0)
	body.rotation_degrees.y = 0.0 if dir_z > 0.0 else 180.0
	body.visible = is_active
	add_child(body)

	var v_len: float = float(spec["len"])
	var v_w: float = float(spec["w"])
	var v_h: float = float(spec["h"])

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(v_w, v_h, v_len)
	col.shape = box
	col.position = Vector3(0.0, v_h * 0.5 + 0.10, 0.0)
	col.disabled = not is_active
	body.add_child(col)

	var head_mat := StandardMaterial3D.new()
	head_mat.albedo_color = Color(1.0, 0.98, 0.86)
	head_mat.emission = Color(1.0, 0.95, 0.78)
	head_mat.emission_enabled = true
	head_mat.emission_energy_multiplier = 1.0

	var tail_mat := StandardMaterial3D.new()
	tail_mat.albedo_color = Color(0.68, 0.08, 0.08)
	tail_mat.emission = Color(1.0, 0.10, 0.08)
	tail_mat.emission_enabled = true
	tail_mat.emission_energy_multiplier = 0.7

	var l_ind := StandardMaterial3D.new()
	l_ind.albedo_color = Color(0.55, 0.35, 0.05)
	l_ind.emission = Color(1.0, 0.65, 0.05)
	l_ind.emission_enabled = false
	l_ind.emission_energy_multiplier = 2.2

	var r_ind := StandardMaterial3D.new()
	r_ind.albedo_color = Color(0.55, 0.35, 0.05)
	r_ind.emission = Color(1.0, 0.65, 0.05)
	r_ind.emission_enabled = false
	r_ind.emission_energy_multiplier = 2.2

	var wheels: Array[Node3D] = []
	var vtype: String = String(spec["type"])
	_build_vehicle_mesh(body, vtype, Vector3(v_w, v_h, v_len), float(spec["w_rad"]), head_mat, tail_mat, l_ind, r_ind, wheels)

	return {
		"body": body,
		"col": col,
		"active": is_active,
		"type": vtype,
		"dir": dir_z,
		"lane_idx": lane_idx,
		"target_x": lane_x,
		"max_speed": float(spec["speed"]) + randf_range(-1.2, 1.8),
		"speed": float(spec["speed"]) * 0.75,
		"len": v_len,
		"w": v_w,
		"w_rad": float(spec["w_rad"]),
		"wheels": wheels,
		"horn": String(spec["horn"]),
		"horn_cd": randf_range(1.5, 4.5),
		"overtake_cd": 0.0,
		"ind_dir": 0,
		"ind_timer": 0.0,
		"flash_timer": 0.0,
		"blocked_by_player": false,
		"head_mat": head_mat,
		"tail_mat": tail_mat,
		"l_ind": l_ind,
		"r_ind": r_ind
	}

func _physics_process(delta: float) -> void:
	if _player == null or _world == null:
		return

	var player_pos: Vector3 = _player.global_position
	var player_z: float = player_pos.z
	var in_city_zone: bool = player_z > 1920.0
	var desired_active: int = TOTAL_VEHICLES if in_city_zone else HIGHWAY_ACTIVE_COUNT
	var p_bounds: Dictionary = _compute_player_footprint()

	for i in range(_vehicles.size()):
		var v: Dictionary = _vehicles[i]
		var body: AnimatableBody3D = v["body"] as AnimatableBody3D
		var col: CollisionShape3D = v["col"] as CollisionShape3D

		# Activate extra traffic smoothly as player enters Bhopal outskirts & main city
		var should_be_active: bool = i < desired_active
		if should_be_active and not bool(v["active"]):
			v["active"] = true
			body.visible = true
			col.disabled = false
			_recycle_vehicle(i, v, player_z, in_city_zone, p_bounds)
			continue
		elif not should_be_active:
			if bool(v["active"]):
				v["active"] = false
				body.visible = false
				col.disabled = true
				body.position = Vector3(0.0, 0.04, -400.0)
			continue

		var dir_z: float = float(v["dir"])
		var pos: Vector3 = body.position
		v["horn_cd"] = maxf(0.0, float(v["horn_cd"]) - delta)
		v["overtake_cd"] = maxf(0.0, float(v["overtake_cd"]) - delta)

		# Recycle far behind, far ahead, or beyond terminal
		var rel_z: float = pos.z - player_z
		var max_ahead: float = 250.0 if in_city_zone else 310.0
		if rel_z < -85.0 or rel_z > max_ahead or pos.z > ROUTE_LIMIT_Z or pos.z < 20.0:
			_recycle_vehicle(i, v, player_z, in_city_zone, p_bounds)
			continue

		var city_speed_cap: float = 12.5 if in_city_zone else 22.0
		var target_speed: float = minf(float(v["max_speed"]), city_speed_cap)

		var obs: Dictionary = _scan_ahead(i, v, pos, dir_z, p_bounds)
		var blocked_dist: float = float(obs["dist"])
		var is_player_obs: bool = bool(obs["is_player"])
		var obs_speed: float = float(obs["obs_speed"])
		v["blocked_by_player"] = false

		# 1. Main City Traffic Light check
		if _world.has_method("is_red_light_ahead") and _world.is_red_light_ahead(pos.z, dir_z):
			target_speed = 0.0
		# 2. Smart Obstacle & Road-Block Reaction
		elif blocked_dist < 28.0:
			if blocked_dist < 9.5:
				target_speed = 0.0
			elif blocked_dist < 16.5:
				target_speed = minf(target_speed, maxf(0.0, obs_speed * 0.75))
			else:
				target_speed = minf(target_speed, maxf(4.5, obs_speed + 1.5))

			var switched: bool = false
			if float(v["overtake_cd"]) <= 0.0 and blocked_dist > 5.0:
				switched = _try_switch_lane(i, v, p_bounds)

			# If blocked by player bus and cannot overtake (e.g. horizontal road block), stop cleanly, flash lights & honk!
			if is_player_obs and not switched and blocked_dist < 18.0:
				v["blocked_by_player"] = true
				if blocked_dist < 12.0:
					target_speed = 0.0
				if float(v["horn_cd"]) <= 0.0 and absf(pos.z - player_z) < 46.0:
					SoundManager.play_sfx(String(v["horn"]), -8.5)
					v["horn_cd"] = randf_range(3.2, 6.0)
			elif not is_player_obs and blocked_dist < 14.0 and float(v["horn_cd"]) <= 0.0 and absf(pos.z - player_z) < 38.0:
				SoundManager.play_sfx(String(v["horn"]), -12.0)
				v["horn_cd"] = randf_range(5.0, 9.0)

		var cur_speed: float = float(v["speed"])
		var decel_rate: float = 7.2 if target_speed < cur_speed else 2.8
		cur_speed = lerpf(cur_speed, target_speed, clampf(delta * decel_rate, 0.0, 1.0))
		if target_speed <= 0.05 and cur_speed < 0.35:
			cur_speed = 0.0
		v["speed"] = cur_speed

		# Smooth lateral lane switch
		var tx: float = float(v["target_x"])
		var dx: float = tx - pos.x
		var move_x: float = 0.0
		if absf(dx) > 0.08:
			# Only steer laterally if moving or creeping safely
			var lat_spd: float = 2.8 if cur_speed > 2.5 else 1.4
			move_x = clampf(dx, -lat_spd * delta, lat_spd * delta)
		else:
			pos.x = tx
			v["ind_dir"] = 0

		pos.x += move_x
		pos.z += dir_z * cur_speed * delta

		var base_yaw: float = 0.0 if dir_z > 0.0 else 180.0
		var tilt: float = clampf(dx * 5.2, -11.0, 11.0) * dir_z
		body.rotation_degrees.y = lerpf(body.rotation_degrees.y, base_yaw + tilt, clampf(delta * 6.5, 0.0, 1.0))
		body.position = pos

		# Spin tyres realistically according to speed
		var w_rad: float = maxf(0.15, float(v["w_rad"]))
		var spin_step: float = (cur_speed * delta) / w_rad
		var wheels: Array = v["wheels"]
		for wp in wheels:
			(wp as Node3D).rotate_x(spin_step)

		_update_vehicle_lights(v, target_speed < cur_speed - 0.8 or cur_speed < 0.5, delta)

# --- ORIENTED PLAYER BUS FOOTPRINT (DETECTS HORIZONTAL ROAD BLOCKS!) ---

func _compute_player_footprint() -> Dictionary:
	var xf: Transform3D = _player.global_transform
	var half_w: float = 1.38
	var half_l: float = 5.25
	var corners: Array[Vector3] = [
		xf * Vector3(half_w, 0.0, half_l),
		xf * Vector3(-half_w, 0.0, half_l),
		xf * Vector3(half_w, 0.0, -half_l),
		xf * Vector3(-half_w, 0.0, -half_l)
	]
	var min_x: float = corners[0].x
	var max_x: float = corners[0].x
	var min_z: float = corners[0].z
	var max_z: float = corners[0].z
	for c in corners:
		min_x = minf(min_x, c.x)
		max_x = maxf(max_x, c.x)
		min_z = minf(min_z, c.z)
		max_z = maxf(max_z, c.z)
	return {
		"min_x": min_x,
		"max_x": max_x,
		"min_z": min_z,
		"max_z": max_z,
		"speed": GameState.speed_kmh / 3.6
	}

func _scan_ahead(self_idx: int, v: Dictionary, pos: Vector3, dir_z: float, p_bounds: Dictionary) -> Dictionary:
	var min_d: float = 999.0
	var is_player_hit: bool = false
	var obs_spd: float = 20.0

	var half_w: float = float(v["w"]) * 0.5 + 0.55
	var half_l: float = float(v["len"]) * 0.5

	# 1. Check Player Bus rotated world footprint (catches straight, diagonal, or full horizontal roadblock!)
	var p_min_x: float = float(p_bounds["min_x"])
	var p_max_x: float = float(p_bounds["max_x"])
	if pos.x + half_w > p_min_x and pos.x - half_w < p_max_x:
		var gap_p: float = 999.0
		if dir_z > 0.0:
			gap_p = float(p_bounds["min_z"]) - (pos.z + half_l)
		else:
			gap_p = (pos.z - half_l) - float(p_bounds["max_z"])
		if gap_p > -1.5 and gap_p < min_d:
			min_d = maxf(0.0, gap_p)
			is_player_hit = true
			obs_spd = float(p_bounds["speed"])

	# 2. Check all other active NPC vehicles in front
	for j in range(_vehicles.size()):
		if j == self_idx:
			continue
		var other: Dictionary = _vehicles[j]
		if not bool(other["active"]):
			continue
		var opos: Vector3 = (other["body"] as AnimatableBody3D).position
		var comb_w: float = (float(v["w"]) + float(other["w"])) * 0.5 + 0.45
		if absf(pos.x - opos.x) < comb_w:
			var dz: float = (opos.z - pos.z) * dir_z
			var gap: float = dz - (half_l + float(other["len"]) * 0.5)
			if gap > -1.0 and gap < min_d:
				min_d = maxf(0.0, gap)
				is_player_hit = false
				obs_spd = float(other["speed"]) if float(other["dir"]) == dir_z else 0.0

	return {"dist": min_d, "is_player": is_player_hit, "obs_speed": obs_spd}

func _try_switch_lane(self_idx: int, v: Dictionary, p_bounds: Dictionary) -> bool:
	var dir_z: float = float(v["dir"])
	var lanes: Array[float] = FORWARD_LANES if dir_z > 0.0 else ONCOMING_LANES
	var new_idx: int = 1 - int(v["lane_idx"])
	var cand_x: float = lanes[new_idx]
	var pos: Vector3 = (v["body"] as AnimatableBody3D).position
	var half_w: float = float(v["w"]) * 0.5 + 0.65

	# Check if the candidate lane is ALSO blocked by the player's horizontal bus!
	if cand_x + half_w > float(p_bounds["min_x"]) and cand_x - half_w < float(p_bounds["max_x"]):
		var p_center_z: float = (float(p_bounds["min_z"]) + float(p_bounds["max_z"])) * 0.5
		if absf(pos.z - p_center_z) < 28.0:
			return false

	# Check other NPC vehicles in the candidate lane
	for j in range(_vehicles.size()):
		if j == self_idx:
			continue
		var other: Dictionary = _vehicles[j]
		if not bool(other["active"]):
			continue
		var opos: Vector3 = (other["body"] as AnimatableBody3D).position
		if absf(cand_x - opos.x) < 2.5 and absf(pos.z - opos.z) < 20.0:
			return false

	v["lane_idx"] = new_idx
	v["target_x"] = cand_x
	v["overtake_cd"] = 6.5
	v["ind_dir"] = 1 if new_idx == 1 else -1
	return true

func _recycle_vehicle(self_idx: int, v: Dictionary, player_z: float, in_city: bool, p_bounds: Dictionary) -> void:
	var dir_z: float = float(v["dir"])
	var lanes: Array[float] = FORWARD_LANES if dir_z > 0.0 else ONCOMING_LANES
	var lane_idx: int = randi() % 2
	var lane_x: float = lanes[lane_idx]

	var min_ahead: float = 115.0 if in_city else 160.0
	var max_ahead: float = 225.0 if in_city else 290.0
	var new_z: float = player_z + randf_range(min_ahead, max_ahead)
	if new_z > ROUTE_LIMIT_Z - 35.0:
		new_z = maxf(70.0, player_z - randf_range(45.0, 75.0))

	# Avoid spawning inside another vehicle or player
	for j in range(_vehicles.size()):
		if j == self_idx or not bool(_vehicles[j]["active"]):
			continue
		var opos: Vector3 = (_vehicles[j]["body"] as AnimatableBody3D).position
		if absf(lane_x - opos.x) < 2.6 and absf(new_z - opos.z) < 18.0:
			new_z += 22.0

	if absf(new_z - ((float(p_bounds["min_z"]) + float(p_bounds["max_z"])) * 0.5)) < 24.0:
		new_z += 35.0

	var body: AnimatableBody3D = v["body"] as AnimatableBody3D
	body.position = Vector3(lane_x, 0.04, clampf(new_z, 40.0, ROUTE_LIMIT_Z - 20.0))
	v["lane_idx"] = lane_idx
	v["target_x"] = lane_x
	v["speed"] = float(v["max_speed"]) * 0.72
	v["ind_dir"] = 0
	v["blocked_by_player"] = false

func _update_vehicle_lights(v: Dictionary, braking: bool, delta: float) -> void:
	var tail_mat: StandardMaterial3D = v["tail_mat"] as StandardMaterial3D
	tail_mat.emission_energy_multiplier = 2.6 if braking else 0.7

	# Flash headlights rapidly when blocked by a road-blocking player bus!
	var head_mat: StandardMaterial3D = v["head_mat"] as StandardMaterial3D
	if bool(v["blocked_by_player"]):
		v["flash_timer"] = fmod(float(v["flash_timer"]) + delta, 0.55)
		head_mat.emission_energy_multiplier = 3.5 if float(v["flash_timer"]) < 0.25 else 0.8
	else:
		head_mat.emission_energy_multiplier = 1.1

	var ind_dir: int = int(v["ind_dir"])
	var l_mat: StandardMaterial3D = v["l_ind"] as StandardMaterial3D
	var r_mat: StandardMaterial3D = v["r_ind"] as StandardMaterial3D
	if ind_dir == 0:
		l_mat.emission_enabled = false
		r_mat.emission_enabled = false
		return
	v["ind_timer"] = fmod(float(v["ind_timer"]) + delta, 0.6)
	var blink: bool = float(v["ind_timer"]) < 0.3
	l_mat.emission_enabled = blink and ind_dir == -1
	r_mat.emission_enabled = blink and ind_dir == 1

# --- DETAILED PURE-CODE INDIAN VEHICLE BUILDERS (ALL FACING +Z) ---

func _build_vehicle_mesh(parent: Node3D, vtype: String, sz: Vector3, w_rad: float, head_mat: StandardMaterial3D, tail_mat: StandardMaterial3D, l_ind: StandardMaterial3D, r_ind: StandardMaterial3D, wheels: Array[Node3D]) -> void:
	var trim_mat := _mat(Color(0.11, 0.12, 0.14), 0.78, 0.15)
	var chrome_mat := _mat(Color(0.84, 0.87, 0.90), 0.20, 0.82)
	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.08, 0.18, 0.28, 0.78)
	glass_mat.roughness = 0.08
	glass_mat.metallic = 0.58
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	match vtype:
		"auto":
			# Classic Indian Green & Yellow Auto-Rickshaw (3 Wheels)
			var auto_green := _mat(Color(0.06, 0.44, 0.20), 0.34, 0.22)
			var auto_yellow := _mat(Color(0.96, 0.78, 0.08), 0.36, 0.18)
			var canopy_black := _mat(Color(0.12, 0.13, 0.15), 0.88, 0.05)

			# Lower body & yellow waist band
			_box(parent, Vector3(1.36, 0.62, 2.20), Vector3(0.0, 0.60, -0.18), auto_green)
			_box(parent, Vector3(1.38, 0.24, 2.22), Vector3(0.0, 0.94, -0.18), auto_yellow)
			# Rounded front cowling & fender over single front wheel
			_box(parent, Vector3(0.86, 0.78, 0.78), Vector3(0.0, 0.76, 1.02), auto_yellow)
			_box(parent, Vector3(0.32, 0.16, 0.56), Vector3(0.0, 0.56, 1.24), auto_green)
			# Sloped windshield frame & glass
			var ws := _box(parent, Vector3(1.06, 0.58, 0.06), Vector3(0.0, 1.32, 0.98), glass_mat)
			ws.rotation_degrees.x = -16.0
			# Black soft-top canopy + steel corner pillars + rear engine cover
			_box(parent, Vector3(1.32, 0.14, 2.18), Vector3(0.0, 1.78, -0.12), canopy_black)
			_box(parent, Vector3(1.30, 0.68, 0.12), Vector3(0.0, 1.38, -1.24), canopy_black)
			for px in [-0.62, 0.62]:
				_cyl(parent, 0.025, 0.025, 0.82, Vector3(px, 1.38, 0.72), chrome_mat)
				_cyl(parent, 0.025, 0.025, 0.82, Vector3(px, 1.38, -0.25), chrome_mat)
				_cyl(parent, 0.025, 0.025, 0.82, Vector3(px, 1.38, -1.20), chrome_mat)
			# Driver & passenger bench inside open auto
			_box(parent, Vector3(1.18, 0.38, 0.44), Vector3(0.0, 0.92, -0.82), _mat(Color(0.32, 0.18, 0.12), 0.8))
			_box(parent, Vector3(0.45, 0.34, 0.36), Vector3(0.0, 0.90, 0.32), trim_mat)

			# Single central round headlight + rear taillights + indicators
			_cyl(parent, 0.11, 0.11, 0.08, Vector3(0.0, 0.82, 1.43), head_mat).rotation_degrees.x = 90.0
			_box(parent, Vector3(0.20, 0.12, 0.06), Vector3(0.48, 0.66, -1.30), tail_mat)
			_box(parent, Vector3(0.20, 0.12, 0.06), Vector3(-0.48, 0.66, -1.30), tail_mat)
			_box(parent, Vector3(0.14, 0.10, 0.06), Vector3(0.46, 0.92, 1.40), l_ind)
			_box(parent, Vector3(0.14, 0.10, 0.06), Vector3(-0.46, 0.92, 1.40), r_ind)

			# 3 Wheels (1 front center, 2 rear)
			_add_wheel(parent, Vector3(0.0, w_rad, 1.15), w_rad, 0.18, trim_mat, chrome_mat, wheels)
			_add_wheel(parent, Vector3(0.68, w_rad, -0.88), w_rad, 0.18, trim_mat, chrome_mat, wheels)
			_add_wheel(parent, Vector3(-0.68, w_rad, -0.88), w_rad, 0.18, trim_mat, chrome_mat, wheels)

		"bike":
			# Indian Commuter Motorcycle + Helmeted Rider
			var tank_cols: Array[Color] = [Color(0.78, 0.12, 0.14), Color(0.12, 0.32, 0.72), Color(0.16, 0.18, 0.22)]
			var tank_mat := _mat(tank_cols[randi() % tank_cols.size()], 0.25, 0.45)
			var jacket_mat := _mat(Color(0.18, 0.24, 0.34), 0.8)
			var helm_mat := _mat(Color(0.92, 0.92, 0.94), 0.25, 0.2)

			# Frame, engine block, fuel tank, seat & exhaust
			_box(parent, Vector3(0.28, 0.38, 1.25), Vector3(0.0, 0.56, 0.0), trim_mat)
			_box(parent, Vector3(0.34, 0.28, 0.56), Vector3(0.0, 0.86, 0.32), tank_mat)
			_box(parent, Vector3(0.28, 0.16, 0.78), Vector3(0.0, 0.82, -0.32), trim_mat)
			_cyl(parent, 0.055, 0.065, 0.95, Vector3(-0.22, 0.40, -0.45), chrome_mat).rotation_degrees.x = 90.0
			# Front forks & handlebar
			var fork := _box(parent, Vector3(0.26, 0.76, 0.08), Vector3(0.0, 0.72, 0.66), chrome_mat)
			fork.rotation_degrees.x = -18.0
			_box(parent, Vector3(0.74, 0.05, 0.06), Vector3(0.0, 1.06, 0.52), trim_mat)
			# Headlight, taillight & indicators
			_box(parent, Vector3(0.20, 0.16, 0.12), Vector3(0.0, 0.96, 0.84), head_mat)
			_box(parent, Vector3(0.16, 0.12, 0.08), Vector3(0.0, 0.80, -0.82), tail_mat)
			_box(parent, Vector3(0.10, 0.08, 0.06), Vector3(0.24, 0.92, 0.78), l_ind)
			_box(parent, Vector3(0.10, 0.08, 0.06), Vector3(-0.24, 0.92, 0.78), r_ind)
			# Rider torso + helmet leaning slightly forward
			var torso := _box(parent, Vector3(0.36, 0.52, 0.24), Vector3(0.0, 1.18, -0.18), jacket_mat)
			torso.rotation_degrees.x = 18.0
			var head := MeshInstance3D.new()
			var hs := SphereMesh.new()
			hs.radius = 0.15
			hs.height = 0.30
			head.mesh = hs
			head.material_override = helm_mat
			head.position = Vector3(0.0, 1.54, -0.06)
			parent.add_child(head)
			# 2 Wheels
			_add_wheel(parent, Vector3(0.0, w_rad, 0.76), w_rad, 0.12, trim_mat, chrome_mat, wheels)
			_add_wheel(parent, Vector3(0.0, w_rad, -0.74), w_rad, 0.12, trim_mat, chrome_mat, wheels)

		"truck":
			# Classic Painted Indian Highway Truck ("HORN OK PLEASE")
			var cab_mat := _mat(Color(0.92, 0.44, 0.08), 0.34, 0.25)
			var wood_mat := _mat(Color(0.58, 0.30, 0.12), 0.80, 0.05)
			var stripe_y := _mat(Color(0.96, 0.80, 0.12), 0.45)
			var stripe_g := _mat(Color(0.10, 0.52, 0.22), 0.45)

			# Steel Chassis & Front Cab (Nose + Cabin + Crown)
			_box(parent, Vector3(2.10, 0.32, 7.20), Vector3(0.0, 0.72, 0.0), trim_mat)
			_box(parent, Vector3(2.26, 1.65, 2.05), Vector3(0.0, 1.72, 2.52), cab_mat)
			_box(parent, Vector3(1.96, 0.92, 0.72), Vector3(0.0, 1.35, 3.68), cab_mat)
			_box(parent, Vector3(2.30, 0.30, 2.15), Vector3(0.0, 2.66, 2.52), stripe_y)
			# Front windshield & grille
			_box(parent, Vector3(2.04, 0.72, 0.08), Vector3(0.0, 2.08, 3.55), glass_mat)
			_box(parent, Vector3(1.32, 0.52, 0.08), Vector3(0.0, 1.32, 4.05), trim_mat)
			_box(parent, Vector3(2.38, 0.30, 0.24), Vector3(0.0, 0.68, 4.08), chrome_mat)

			# Wooden Rear Cargo Body with Decorative Indian Stripes & Tarp Top
			_box(parent, Vector3(2.34, 2.15, 5.15), Vector3(0.0, 1.98, -1.18), wood_mat)
			_box(parent, Vector3(2.38, 0.28, 5.20), Vector3(0.0, 1.40, -1.18), stripe_y)
			_box(parent, Vector3(2.38, 0.24, 5.20), Vector3(0.0, 2.55, -1.18), stripe_g)
			_box(parent, Vector3(2.28, 0.34, 5.05), Vector3(0.0, 3.16, -1.18), _mat(Color(0.16, 0.36, 0.64), 0.85))

			var t_lbl := Label3D.new()
			t_lbl.text = "HORN OK PLEASE"
			t_lbl.font_size = 28
			t_lbl.outline_size = 5
			t_lbl.modulate = Color(1.0, 0.88, 0.18)
			t_lbl.position = Vector3(0.0, 1.55, -3.79)
			t_lbl.rotation_degrees.y = 180.0
			parent.add_child(t_lbl)

			# Lights
			for sx in [-0.82, 0.82]:
				_box(parent, Vector3(0.28, 0.18, 0.06), Vector3(sx, 1.02, 4.06), head_mat)
				_box(parent, Vector3(0.28, 0.18, 0.06), Vector3(sx, 0.92, -3.78), tail_mat)
			_box(parent, Vector3(0.18, 0.14, 0.06), Vector3(1.05, 1.24, 3.96), l_ind)
			_box(parent, Vector3(0.18, 0.14, 0.06), Vector3(-1.05, 1.24, 3.96), r_ind)
			_box(parent, Vector3(0.18, 0.14, 0.06), Vector3(1.05, 0.92, -3.78), l_ind)
			_box(parent, Vector3(0.18, 0.14, 0.06), Vector3(-1.05, 0.92, -3.78), r_ind)

			# 6 Heavy Wheels (2 front + 4 tandem rear)
			for sx in [-1.10, 1.10]:
				_add_wheel(parent, Vector3(sx, w_rad, 2.75), w_rad, 0.28, trim_mat, chrome_mat, wheels)
				_add_wheel(parent, Vector3(sx, w_rad, -1.45), w_rad, 0.30, trim_mat, chrome_mat, wheels)
				_add_wheel(parent, Vector3(sx, w_rad, -2.55), w_rad, 0.30, trim_mat, chrome_mat, wheels)

		"npc_bus":
			# State Roadways NPC Bus
			var b_cols: Array[Color] = [Color(0.84, 0.22, 0.12), Color(0.12, 0.42, 0.76), Color(0.12, 0.54, 0.32)]
			var body_mat := _mat(b_cols[randi() % b_cols.size()], 0.28, 0.28)
			var cream_mat := _mat(Color(0.95, 0.93, 0.85), 0.35)

			_box(parent, Vector3(sz.x, 1.10, sz.z), Vector3(0.0, 1.02, 0.0), body_mat)
			_box(parent, Vector3(sz.x + 0.04, 0.22, sz.z + 0.04), Vector3(0.0, 1.46, 0.0), cream_mat)
			_box(parent, Vector3(sz.x * 0.94, 1.08, sz.z * 0.94), Vector3(0.0, 2.08, 0.0), glass_mat)
			_box(parent, Vector3(sz.x, 0.34, sz.z * 0.98), Vector3(0.0, 2.78, 0.0), body_mat)
			_box(parent, Vector3(sz.x * 0.86, 0.14, sz.z * 0.68), Vector3(0.0, 3.04, -0.35), trim_mat)
			_box(parent, Vector3(sz.x + 0.08, 0.26, 0.22), Vector3(0.0, 0.56, sz.z * 0.5 + 0.06), trim_mat)
			_box(parent, Vector3(sz.x + 0.08, 0.26, 0.22), Vector3(0.0, 0.56, -sz.z * 0.5 - 0.06), trim_mat)

			for sx in [-0.88, 0.88]:
				_box(parent, Vector3(0.30, 0.18, 0.06), Vector3(sx, 0.92, sz.z * 0.5 + 0.04), head_mat)
				_box(parent, Vector3(0.30, 0.20, 0.06), Vector3(sx, 0.92, -sz.z * 0.5 - 0.04), tail_mat)
			_box(parent, Vector3(0.18, 0.14, 0.06), Vector3(1.06, 1.12, sz.z * 0.5 + 0.04), l_ind)
			_box(parent, Vector3(0.18, 0.14, 0.06), Vector3(-1.06, 1.12, sz.z * 0.5 + 0.04), r_ind)
			_box(parent, Vector3(0.18, 0.14, 0.06), Vector3(1.06, 1.12, -sz.z * 0.5 - 0.04), l_ind)
			_box(parent, Vector3(0.18, 0.14, 0.06), Vector3(-1.06, 1.12, -sz.z * 0.5 - 0.04), r_ind)

			for sx in [-1.14, 1.14]:
				_add_wheel(parent, Vector3(sx, w_rad, 3.0), w_rad, 0.28, trim_mat, chrome_mat, wheels)
				_add_wheel(parent, Vector3(sx, w_rad, -3.0), w_rad, 0.28, trim_mat, chrome_mat, wheels)

		"suv":
			# Indian SUV (Scorpio / Bolero style)
			var suv_cols: Array[Color] = [Color(0.95, 0.95, 0.97), Color(0.16, 0.18, 0.22), Color(0.58, 0.12, 0.14), Color(0.24, 0.32, 0.42)]
			var body_mat := _mat(suv_cols[randi() % suv_cols.size()], 0.24, 0.42)

			# Lower body + tall prominent front hood + boxy greenhouse cabin
			_box(parent, Vector3(sz.x, 0.72, sz.z), Vector3(0.0, 0.74, 0.0), body_mat)
			_box(parent, Vector3(sz.x * 0.90, 0.76, sz.z * 0.62), Vector3(0.0, 1.44, -0.58), body_mat)
			# Sloped windshield + side windows + roof rails
			var ws := _box(parent, Vector3(sz.x * 0.84, 0.74, 0.08), Vector3(0.0, 1.42, 0.92), glass_mat)
			ws.rotation_degrees.x = -22.0
			_box(parent, Vector3(sz.x * 0.92, 0.56, sz.z * 0.54), Vector3(0.0, 1.46, -0.60), glass_mat)
			for rx in [-0.72, 0.72]:
				_box(parent, Vector3(0.06, 0.08, 2.3), Vector3(rx, 1.86, -0.58), trim_mat)
			# Front grille, chrome bar & bumpers
			_box(parent, Vector3(1.12, 0.34, 0.08), Vector3(0.0, 0.86, sz.z * 0.5 + 0.03), trim_mat)
			_box(parent, Vector3(1.04, 0.06, 0.06), Vector3(0.0, 0.86, sz.z * 0.5 + 0.07), chrome_mat)
			_box(parent, Vector3(sz.x + 0.06, 0.22, 0.20), Vector3(0.0, 0.48, sz.z * 0.5 + 0.06), trim_mat)
			_box(parent, Vector3(sz.x + 0.06, 0.22, 0.20), Vector3(0.0, 0.48, -sz.z * 0.5 - 0.06), trim_mat)
			# Tailgate spare tyre
			_cyl(parent, 0.36, 0.36, 0.22, Vector3(0.0, 1.12, -sz.z * 0.5 - 0.12), trim_mat).rotation_degrees.x = 90.0

			for sx in [-0.70, 0.70]:
				_box(parent, Vector3(0.30, 0.16, 0.06), Vector3(sx, 0.88, sz.z * 0.5 + 0.04), head_mat)
				_box(parent, Vector3(0.24, 0.26, 0.06), Vector3(sx, 0.92, -sz.z * 0.5 - 0.04), tail_mat)
			_box(parent, Vector3(0.16, 0.12, 0.06), Vector3(0.86, 0.88, sz.z * 0.5 + 0.04), l_ind)
			_box(parent, Vector3(0.16, 0.12, 0.06), Vector3(-0.86, 0.88, sz.z * 0.5 + 0.04), r_ind)
			_box(parent, Vector3(0.16, 0.12, 0.06), Vector3(0.86, 0.72, -sz.z * 0.5 - 0.04), l_ind)
			_box(parent, Vector3(0.16, 0.12, 0.06), Vector3(-0.86, 0.72, -sz.z * 0.5 - 0.04), r_ind)

			for sx in [-0.94, 0.94]:
				_add_wheel(parent, Vector3(sx, w_rad, 1.46), w_rad, 0.24, trim_mat, chrome_mat, wheels)
				_add_wheel(parent, Vector3(sx, w_rad, -1.46), w_rad, 0.24, trim_mat, chrome_mat, wheels)

		_:
			# Sleek Indian Sedan / Taxi
			var car_cols: Array[Color] = [
				Color(0.95, 0.95, 0.97),
				Color(0.76, 0.14, 0.16),
				Color(0.12, 0.36, 0.72),
				Color(0.32, 0.35, 0.40),
				Color(0.90, 0.66, 0.12)
			]
			var body_mat := _mat(car_cols[randi() % car_cols.size()], 0.22, 0.45)

			_box(parent, Vector3(sz.x, 0.62, sz.z), Vector3(0.0, 0.62, 0.0), body_mat)
			_box(parent, Vector3(sz.x * 0.86, 0.56, sz.z * 0.48), Vector3(0.0, 1.18, -0.16), body_mat)
			var ws_c := _box(parent, Vector3(sz.x * 0.82, 0.58, 0.08), Vector3(0.0, 1.16, 0.96), glass_mat)
			ws_c.rotation_degrees.x = -34.0
			var rw_c := _box(parent, Vector3(sz.x * 0.82, 0.54, 0.08), Vector3(0.0, 1.16, -1.26), glass_mat)
			rw_c.rotation_degrees.x = 32.0
			_box(parent, Vector3(sz.x * 0.88, 0.44, sz.z * 0.42), Vector3(0.0, 1.18, -0.16), glass_mat)
			# Side mirrors
			_box(parent, Vector3(0.16, 0.10, 0.12), Vector3(sz.x * 0.52, 0.98, 0.68), body_mat)
			_box(parent, Vector3(0.16, 0.10, 0.12), Vector3(-sz.x * 0.52, 0.98, 0.68), body_mat)
			# Front grille & bumpers
			_box(parent, Vector3(0.96, 0.24, 0.08), Vector3(0.0, 0.68, sz.z * 0.5 + 0.02), trim_mat)
			_box(parent, Vector3(sz.x + 0.05, 0.20, 0.18), Vector3(0.0, 0.40, sz.z * 0.5 + 0.05), trim_mat)
			_box(parent, Vector3(sz.x + 0.05, 0.20, 0.18), Vector3(0.0, 0.40, -sz.z * 0.5 - 0.05), trim_mat)

			for sx in [-0.64, 0.64]:
				_box(parent, Vector3(0.28, 0.14, 0.06), Vector3(sx, 0.72, sz.z * 0.5 + 0.03), head_mat)
				_box(parent, Vector3(0.28, 0.14, 0.06), Vector3(sx, 0.74, -sz.z * 0.5 - 0.03), tail_mat)
			_box(parent, Vector3(0.14, 0.10, 0.06), Vector3(0.80, 0.72, sz.z * 0.5 + 0.03), l_ind)
			_box(parent, Vector3(0.14, 0.10, 0.06), Vector3(-0.80, 0.72, sz.z * 0.5 + 0.03), r_ind)
			_box(parent, Vector3(0.14, 0.10, 0.06), Vector3(0.80, 0.74, -sz.z * 0.5 - 0.03), l_ind)
			_box(parent, Vector3(0.14, 0.10, 0.06), Vector3(-0.80, 0.74, -sz.z * 0.5 - 0.03), r_ind)

			for sx in [-0.86, 0.86]:
				_add_wheel(parent, Vector3(sx, w_rad, 1.32), w_rad, 0.20, trim_mat, chrome_mat, wheels)
				_add_wheel(parent, Vector3(sx, w_rad, -1.32), w_rad, 0.20, trim_mat, chrome_mat, wheels)

func _add_wheel(parent: Node3D, pos: Vector3, rad: float, width: float, tire_mat: StandardMaterial3D, rim_mat: StandardMaterial3D, wheels: Array[Node3D]) -> void:
	var pivot := Node3D.new()
	pivot.position = pos
	parent.add_child(pivot)

	var tire := _cyl(pivot, rad, rad, width, Vector3.ZERO, tire_mat)
	tire.rotation_degrees.z = 90.0

	var rim := _cyl(pivot, rad * 0.56, rad * 0.56, width + 0.02, Vector3.ZERO, rim_mat)
	rim.rotation_degrees.z = 90.0

	# Cross bar so tyre spin is clearly visible while moving
	_box(pivot, Vector3(width + 0.03, 0.04, rad * 0.95), Vector3.ZERO, tire_mat)
	wheels.append(pivot)

# --- PRIMITIVE HELPERS ---

func _mat(col: Color, rough: float = 0.6, met: float = 0.1) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = met
	return m

func _box(parent: Node3D, sz: Vector3, pos: Vector3, m: StandardMaterial3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	return mi

func _cyl(parent: Node3D, r_top: float, r_bot: float, h: float, pos: Vector3, m: StandardMaterial3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.radial_segments = 14
	mi.mesh = cm
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	return mi
