extends Node3D

const VEHICLE_COUNT: int = 14
const FORWARD_LANES: Array[float] = [7.6, 2.8]    # Left side (+X): Slow & Overtake lane
const ONCOMING_LANES: Array[float] = [-7.6, -2.8] # Right side (-X): Oncoming Slow & Fast lane

var _player: Node3D
var _world: Node3D
var _scene_cache: Dictionary = {}
var _vehicles: Array[Dictionary] = []

const GLB_SPECS := [
	{"type": "auto", "path": "res://assets/models/auto_1.glb", "len": 2.8, "speed": 11.5, "horn": "npc_horn_1", "size": Vector3(1.5, 1.8, 2.8)},
	{"type": "auto", "path": "res://assets/models/auto_2.glb", "len": 2.8, "speed": 11.0, "horn": "npc_horn_1", "size": Vector3(1.5, 1.8, 2.8)},
	{"type": "truck", "path": "res://assets/models/truck_1.glb", "len": 7.6, "speed": 13.5, "horn": "npc_horn_2", "size": Vector3(2.3, 3.0, 7.6)},
	{"type": "bike", "path": "res://assets/models/bike_1.glb", "len": 2.2, "speed": 15.0, "horn": "npc_horn_1", "size": Vector3(0.9, 1.4, 2.2)}
]

const PROC_SPECS := [
	{"type": "car", "len": 4.0, "speed": 16.5, "horn": "npc_horn_2", "size": Vector3(1.75, 1.45, 4.0)},
	{"type": "suv", "len": 4.6, "speed": 17.5, "horn": "npc_horn_2", "size": Vector3(1.95, 1.85, 4.6)},
	{"type": "npc_bus", "len": 9.4, "speed": 14.0, "horn": "npc_horn_2", "size": Vector3(2.4, 2.9, 9.4)}
]

func setup(player_ref: Node3D, world_ref: Node3D) -> void:
	_player = player_ref
	_world = world_ref
	_spawn_initial_traffic()

func _spawn_initial_traffic() -> void:
	for i in range(VEHICLE_COUNT):
		var is_forward: bool = (i % 2 == 0)
		var dir_z: float = 1.0 if is_forward else -1.0
		var lane_idx: int = i % 2
		var lane_x: float = FORWARD_LANES[lane_idx] if is_forward else ONCOMING_LANES[lane_idx]
		var start_z: float = 95.0 + float(i) * 42.0

		var use_glb: bool = (i % 3 != 0)
		var spec: Dictionary
		if use_glb:
			spec = GLB_SPECS[i % GLB_SPECS.size()]
		else:
			spec = PROC_SPECS[i % PROC_SPECS.size()]

		var vdata := _create_vehicle(spec, use_glb, dir_z, lane_idx, lane_x, start_z)
		_vehicles.append(vdata)

func _create_vehicle(spec: Dictionary, use_glb: bool, dir_z: float, lane_idx: int, lane_x: float, start_z: float) -> Dictionary:
	var body := AnimatableBody3D.new()
	body.sync_to_physics = false
	body.position = Vector3(lane_x, 0.05, start_z)
	body.rotation_degrees.y = 0.0 if dir_z > 0.0 else 180.0
	add_child(body)

	var sz: Vector3 = spec["size"]
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = sz
	col.shape = box
	col.position = Vector3(0.0, sz.y * 0.5 + 0.15, 0.0)
	body.add_child(col)

	var loaded_glb: bool = false
	if use_glb:
		var path: String = spec["path"]
		if ResourceLoader.exists(path):
			var packed: PackedScene
			if _scene_cache.has(path):
				packed = _scene_cache[path]
			else:
				packed = load(path)
				if packed != null:
					_scene_cache[path] = packed
			if packed != null:
				var inst := packed.instantiate()
				body.add_child(inst)
				_normalize_vehicle_glb(inst, spec["len"])
				loaded_glb = true

	if not loaded_glb:
		_build_procedural_vehicle(body, spec["type"], sz)

	# Indicator bulbs (Local +X = Left, Local -X = Right)
	var l_ind := StandardMaterial3D.new()
	l_ind.albedo_color = Color(0.55, 0.35, 0.05)
	l_ind.emission = Color(1.0, 0.65, 0.05)
	l_ind.emission_enabled = false

	var r_ind := StandardMaterial3D.new()
	r_ind.albedo_color = Color(0.55, 0.35, 0.05)
	r_ind.emission = Color(1.0, 0.65, 0.05)
	r_ind.emission_enabled = false

	_add_bulb(body, Vector3(sz.x * 0.45, 0.7, sz.z * 0.48), l_ind)
	_add_bulb(body, Vector3(sz.x * 0.45, 0.7, -sz.z * 0.48), l_ind)
	_add_bulb(body, Vector3(-sz.x * 0.45, 0.7, sz.z * 0.48), r_ind)
	_add_bulb(body, Vector3(-sz.x * 0.45, 0.7, -sz.z * 0.48), r_ind)

	return {
		"body": body,
		"dir": dir_z,
		"lane_idx": lane_idx,
		"target_x": lane_x,
		"max_speed": float(spec["speed"]) + randf_range(-1.2, 1.8),
		"speed": float(spec["speed"]) * 0.7,
		"len": float(spec["len"]),
		"horn": String(spec["horn"]),
		"horn_cd": randf_range(1.0, 4.0),
		"overtake_cd": 0.0,
		"ind_dir": 0, # -1 Left, 1 Right
		"ind_timer": 0.0,
		"l_ind": l_ind,
		"r_ind": r_ind
	}

func _physics_process(delta: float) -> void:
	if _player == null or _world == null:
		return

	var player_z: float = _player.global_position.z
	var player_x: float = _player.global_position.x

	for i in range(_vehicles.size()):
		var v: Dictionary = _vehicles[i]
		var body: AnimatableBody3D = v["body"]
		var dir_z: float = v["dir"]
		var pos: Vector3 = body.position

		v["horn_cd"] = maxf(0.0, float(v["horn_cd"]) - delta)
		v["overtake_cd"] = maxf(0.0, float(v["overtake_cd"]) - delta)

		# Recycle traffic far behind or too far ahead of player
		var rel_z: float = pos.z - player_z
		if (dir_z > 0.0 and (rel_z < -90.0 or rel_z > 320.0)) or (dir_z < 0.0 and (rel_z < -95.0 or rel_z > 340.0)):
			_recycle_vehicle(v, player_z)
			continue

		var target_speed: float = v["max_speed"]
		var blocked_dist: float = _get_obstacle_distance(i, pos, dir_z, player_x, player_z)

		# 1. Check Red Light
		if _world.has_method("is_red_light_ahead") and _world.is_red_light_ahead(pos.z, dir_z):
			target_speed = 0.0
		# 2. Check Vehicle / Player Bus Ahead
		elif blocked_dist < 22.0:
			if blocked_dist < 11.5:
				target_speed = 0.0
			else:
				target_speed = minf(target_speed, 5.5)

			# Honk when close to player bus
			if float(v["horn_cd"]) <= 0.0 and absf(pos.z - player_z) < 42.0:
				SoundManager.play_sfx(v["horn"], -10.0)
				v["horn_cd"] = randf_range(4.5, 8.0)

			# Attempt smart overtake into adjacent lane
			if float(v["overtake_cd"]) <= 0.0 and blocked_dist > 8.5:
				_try_switch_lane(i, v, player_x, player_z)

		v["speed"] = lerpf(float(v["speed"]), target_speed, clampf(delta * 3.8, 0.0, 1.0))

		# Smooth lateral lane change
		var tx: float = v["target_x"]
		var dx: float = tx - pos.x
		var move_x: float = 0.0
		if absf(dx) > 0.08:
			move_x = clampf(dx, -2.6 * delta, 2.6 * delta)
		else:
			pos.x = tx
			v["ind_dir"] = 0

		pos.x += move_x
		pos.z += dir_z * float(v["speed"]) * delta

		# Slight yaw tilt while changing lanes
		var base_yaw: float = 0.0 if dir_z > 0.0 else 180.0
		var tilt: float = clampf(dx * 5.0, -10.0, 10.0) * dir_z
		body.rotation_degrees.y = lerpf(body.rotation_degrees.y, base_yaw + tilt, delta * 6.0)
		body.position = pos

		_update_npc_indicators(v, delta)

func _get_obstacle_distance(self_idx: int, pos: Vector3, dir_z: float, player_x: float, player_z: float) -> float:
	var min_d: float = 999.0

	# Check player bus
	if absf(pos.x - player_x) < 2.6:
		var dz_p: float = (player_z - pos.z) * dir_z
		if dz_p > 0.0 and dz_p < min_d:
			min_d = dz_p - 5.2

	# Check other NPC vehicles
	for j in range(_vehicles.size()):
		if j == self_idx:
			continue
		var other: Dictionary = _vehicles[j]
		var obody: AnimatableBody3D = other["body"]
		if absf(pos.x - obody.position.x) < 2.2:
			var dz: float = (obody.position.z - pos.z) * dir_z
			if dz > 0.0 and dz < min_d:
				min_d = dz - (float(other["len"]) * 0.5 + 2.0)

	return maxf(0.0, min_d)

func _try_switch_lane(self_idx: int, v: Dictionary, player_x: float, player_z: float) -> void:
	var dir_z: float = v["dir"]
	var lanes: Array[float] = FORWARD_LANES if dir_z > 0.0 else ONCOMING_LANES
	var new_idx: int = 1 - int(v["lane_idx"])
	var cand_x: float = lanes[new_idx]
	var pos: Vector3 = (v["body"] as AnimatableBody3D).position

	# Ensure candidate lane is clear near this vehicle
	if absf(cand_x - player_x) < 2.8 and absf(pos.z - player_z) < 22.0:
		return
	for j in range(_vehicles.size()):
		if j == self_idx:
			continue
		var opos: Vector3 = (_vehicles[j]["body"] as AnimatableBody3D).position
		if absf(cand_x - opos.x) < 2.2 and absf(pos.z - opos.z) < 18.0:
			return

	v["lane_idx"] = new_idx
	v["target_x"] = cand_x
	v["overtake_cd"] = 6.0
	# Local right (+1) when moving toward center divider, local left (-1) when moving back
	v["ind_dir"] = 1 if new_idx == 1 else -1

func _recycle_vehicle(v: Dictionary, player_z: float) -> void:
	var dir_z: float = v["dir"]
	var lanes: Array[float] = FORWARD_LANES if dir_z > 0.0 else ONCOMING_LANES
	var lane_idx: int = randi() % 2
	var lane_x: float = lanes[lane_idx]
	var new_z: float = player_z + randf_range(165.0, 290.0)
	if new_z > 2360.0:
		new_z = maxf(60.0, player_z - randf_range(40.0, 75.0))

	var body: AnimatableBody3D = v["body"]
	body.position = Vector3(lane_x, 0.05, new_z)
	v["lane_idx"] = lane_idx
	v["target_x"] = lane_x
	v["speed"] = float(v["max_speed"]) * 0.75
	v["ind_dir"] = 0

func _update_npc_indicators(v: Dictionary, delta: float) -> void:
	var ind_dir: int = v["ind_dir"]
	var l_mat: StandardMaterial3D = v["l_ind"]
	var r_mat: StandardMaterial3D = v["r_ind"]
	if ind_dir == 0:
		l_mat.emission_enabled = false
		r_mat.emission_enabled = false
		return
	v["ind_timer"] = fmod(float(v["ind_timer"]) + delta, 0.6)
	var blink: bool = float(v["ind_timer"]) < 0.3
	l_mat.emission_enabled = blink and ind_dir == -1
	r_mat.emission_enabled = blink and ind_dir == 1

func _add_bulb(parent: Node3D, pos: Vector3, mat: StandardMaterial3D) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.18, 0.14, 0.08)
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)

# --- PROCEDURAL INDIAN VEHICLES (SUV, CAR, STATE BUS) ---

func _build_procedural_vehicle(parent: Node3D, vtype: String, sz: Vector3) -> void:
	var colors := [
		Color(0.92, 0.92, 0.94),
		Color(0.78, 0.14, 0.14),
		Color(0.14, 0.34, 0.68),
		Color(0.24, 0.26, 0.30),
		Color(0.88, 0.62, 0.12)
	]
	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = colors[randi() % colors.size()]
	body_mat.roughness = 0.35
	body_mat.metallic = 0.25

	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.12, 0.18, 0.26)
	glass_mat.roughness = 0.15

	var wheel_mat := StandardMaterial3D.new()
	wheel_mat.albedo_color = Color(0.1, 0.1, 0.12)

	var lower := MeshInstance3D.new()
	var lm := BoxMesh.new()
	if vtype == "npc_bus":
		body_mat.albedo_color = Color(0.86, 0.24, 0.14) # Classic Indian Red/Orange State Bus
		lm.size = Vector3(sz.x, sz.y * 0.88, sz.z)
		lower.mesh = lm
		lower.material_override = body_mat
		lower.position = Vector3(0.0, sz.y * 0.44 + 0.32, 0.0)
		parent.add_child(lower)

		var win := MeshInstance3D.new()
		var wm := BoxMesh.new()
		wm.size = Vector3(sz.x + 0.04, 0.95, sz.z * 0.86)
		win.mesh = wm
		win.material_override = glass_mat
		win.position = Vector3(0.0, sz.y * 0.68 + 0.32, 0.0)
		parent.add_child(win)
	else:
		lm.size = Vector3(sz.x, sz.y * 0.48, sz.z)
		lower.mesh = lm
		lower.material_override = body_mat
		lower.position = Vector3(0.0, sz.y * 0.24 + 0.3, 0.0)
		parent.add_child(lower)

		var cabin := MeshInstance3D.new()
		var cm := BoxMesh.new()
		var cab_len: float = sz.z * (0.68 if vtype == "suv" else 0.54)
		cm.size = Vector3(sz.x * 0.88, sz.y * 0.46, cab_len)
		cabin.mesh = cm
		cabin.material_override = glass_mat
		cabin.position = Vector3(0.0, sz.y * 0.66 + 0.28, -0.25)
		parent.add_child(cabin)

	# 4 Wheels
	var wx: float = sz.x * 0.48
	var wz: float = sz.z * 0.32
	for x_s in [-1.0, 1.0]:
		for z_s in [-1.0, 1.0]:
			var w := MeshInstance3D.new()
			var cy := CylinderMesh.new()
			cy.top_radius = 0.34
			cy.bottom_radius = 0.34
			cy.height = 0.22
			w.mesh = cy
			w.material_override = wheel_mat
			w.rotation_degrees.z = 90.0
			w.position = Vector3(x_s * wx, 0.34, z_s * wz)
			parent.add_child(w)

func _normalize_vehicle_glb(model: Node3D, target_len: float) -> void:
	var aabb := _compute_aabb(model)
	if aabb.size.length() < 0.001:
		return
	if aabb.size.x > aabb.size.z * 1.15:
		model.rotation_degrees.y = 90.0
	var longest: float = maxf(aabb.size.x, aabb.size.z)
	var sf: float = target_len / longest
	model.scale = Vector3.ONE * sf

	var new_aabb := _compute_aabb(model)
	var center := new_aabb.get_center()
	model.position = Vector3(-center.x, -new_aabb.position.y, -center.z)

func _compute_aabb(node: Node3D) -> AABB:
	var result := AABB()
	var has_any: bool = false
	var stack: Array[Node] = [node]
	while stack.size() > 0:
		var curr: Node = stack.pop_back()
		if curr is MeshInstance3D:
			var mi := curr as MeshInstance3D
			var local_aabb := mi.get_aabb()
			var rel_xform: Transform3D = node.global_transform.affine_inverse() * mi.global_transform
			var world_aabb := rel_xform * local_aabb
			if not has_any:
				result = world_aabb
				has_any = true
			else:
				result = result.merge(world_aabb)
		for child in curr.get_children():
			stack.append(child)
	return result
