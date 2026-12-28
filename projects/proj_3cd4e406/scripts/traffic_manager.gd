extends Node3D

const VEHICLE_COUNT: int = 14
const FORWARD_LANES: Array[float] = [7.6, 2.8]    # Left side (+X): Slow & Overtake lane
const ONCOMING_LANES: Array[float] = [-7.6, -2.8] # Right side (-X): Oncoming Slow & Fast lane

var _player: Node3D
var _world: Node3D
var _scene_cache: Dictionary = {}
var _vehicles: Array[Dictionary] = []

const GLB_SPECS: Array = [
	{"type": "auto", "path": "res://assets/models/auto_1.glb", "len": 2.9, "w": 1.65, "h": 1.95, "speed": 11.5, "horn": "npc_horn_1", "size": Vector3(1.55, 1.85, 2.9)},
	{"type": "auto", "path": "res://assets/models/auto_2.glb", "len": 2.9, "w": 1.65, "h": 1.95, "speed": 11.0, "horn": "npc_horn_1", "size": Vector3(1.55, 1.85, 2.9)},
	{"type": "truck", "path": "res://assets/models/truck_1.glb", "len": 7.8, "w": 2.45, "h": 3.35, "speed": 13.5, "horn": "npc_horn_2", "size": Vector3(2.35, 3.1, 7.8)},
	{"type": "bike", "path": "res://assets/models/bike_1.glb", "len": 2.2, "w": 1.05, "h": 1.55, "speed": 15.0, "horn": "npc_horn_1", "size": Vector3(0.95, 1.45, 2.2)}
]

const PROC_SPECS: Array = [
	{"type": "car", "len": 4.2, "w": 1.8, "h": 1.5, "speed": 16.5, "horn": "npc_horn_2", "size": Vector3(1.8, 1.5, 4.2)},
	{"type": "suv", "len": 4.6, "w": 1.95, "h": 1.85, "speed": 17.5, "horn": "npc_horn_2", "size": Vector3(1.95, 1.85, 4.6)},
	{"type": "npc_bus", "len": 9.5, "w": 2.42, "h": 3.0, "speed": 14.0, "horn": "npc_horn_2", "size": Vector3(2.42, 3.0, 9.5)}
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
		var start_z: float = 105.0 + float(i) * 44.0

		var use_glb: bool = (i % 2 == 0)
		var spec: Dictionary
		if use_glb:
			spec = GLB_SPECS[(i / 2) % GLB_SPECS.size()]
		else:
			spec = PROC_SPECS[(i / 2) % PROC_SPECS.size()]

		var vdata: Dictionary = _create_vehicle(spec, use_glb, dir_z, lane_idx, lane_x, start_z)
		_vehicles.append(vdata)

func _create_vehicle(spec: Dictionary, use_glb: bool, dir_z: float, lane_idx: int, lane_x: float, start_z: float) -> Dictionary:
	var body := AnimatableBody3D.new()
	body.sync_to_physics = false
	body.position = Vector3(lane_x, 0.04, start_z)
	body.rotation_degrees.y = 0.0 if dir_z > 0.0 else 180.0
	add_child(body)

	var sz: Vector3 = spec["size"]
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = sz
	col.shape = box
	col.position = Vector3(0.0, sz.y * 0.5 + 0.12, 0.0)
	body.add_child(col)

	var loaded_glb: bool = false
	if use_glb:
		var path: String = String(spec["path"])
		if ResourceLoader.exists(path):
			var packed: PackedScene
			if _scene_cache.has(path):
				packed = _scene_cache[path] as PackedScene
			else:
				packed = load(path)
				if packed != null:
					_scene_cache[path] = packed
			if packed != null:
				var pivot := Node3D.new()
				body.add_child(pivot)
				var inst: Node = packed.instantiate()
				pivot.add_child(inst)
				if _normalize_vehicle_glb(pivot, float(spec["len"]), float(spec["w"]), float(spec["h"])):
					loaded_glb = true
				else:
					pivot.queue_free()

	if not loaded_glb:
		_build_procedural_vehicle(body, String(spec["type"]), sz)

	# Indicator bulbs mounted cleanly on corners
	var l_ind := StandardMaterial3D.new()
	l_ind.albedo_color = Color(0.55, 0.35, 0.05)
	l_ind.emission = Color(1.0, 0.65, 0.05)
	l_ind.emission_enabled = false

	var r_ind := StandardMaterial3D.new()
	r_ind.albedo_color = Color(0.55, 0.35, 0.05)
	r_ind.emission = Color(1.0, 0.65, 0.05)
	r_ind.emission_enabled = false

	var ix: float = sz.x * 0.44
	var iz: float = sz.z * 0.48
	_add_bulb(body, Vector3(ix, 0.62, iz), l_ind)
	_add_bulb(body, Vector3(ix, 0.62, -iz), l_ind)
	_add_bulb(body, Vector3(-ix, 0.62, iz), r_ind)
	_add_bulb(body, Vector3(-ix, 0.62, -iz), r_ind)

	return {
		"body": body,
		"dir": dir_z,
		"lane_idx": lane_idx,
		"target_x": lane_x,
		"max_speed": float(spec["speed"]) + randf_range(-1.2, 1.8),
		"speed": float(spec["speed"]) * 0.75,
		"len": float(spec["len"]),
		"horn": String(spec["horn"]),
		"horn_cd": randf_range(1.2, 4.5),
		"overtake_cd": 0.0,
		"ind_dir": 0,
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
		var dir_z: float = float(v["dir"])
		var pos: Vector3 = body.position

		v["horn_cd"] = maxf(0.0, float(v["horn_cd"]) - delta)
		v["overtake_cd"] = maxf(0.0, float(v["overtake_cd"]) - delta)

		var rel_z: float = pos.z - player_z
		if (dir_z > 0.0 and (rel_z < -85.0 or rel_z > 320.0)) or (dir_z < 0.0 and (rel_z < -90.0 or rel_z > 340.0)):
			_recycle_vehicle(v, player_z)
			continue

		var target_speed: float = float(v["max_speed"])
		var blocked_dist: float = _get_obstacle_distance(i, pos, dir_z, player_x, player_z)

		if _world.has_method("is_red_light_ahead") and _world.is_red_light_ahead(pos.z, dir_z):
			target_speed = 0.0
		elif blocked_dist < 22.0:
			if blocked_dist < 11.5:
				target_speed = 0.0
			else:
				target_speed = minf(target_speed, 5.5)

			if float(v["horn_cd"]) <= 0.0 and absf(pos.z - player_z) < 42.0:
				SoundManager.play_sfx(String(v["horn"]), -10.0)
				v["horn_cd"] = randf_range(4.5, 8.0)

			if float(v["overtake_cd"]) <= 0.0 and blocked_dist > 8.5:
				_try_switch_lane(i, v, player_x, player_z)

		v["speed"] = lerpf(float(v["speed"]), target_speed, clampf(delta * 3.8, 0.0, 1.0))

		var tx: float = float(v["target_x"])
		var dx: float = tx - pos.x
		var move_x: float = 0.0
		if absf(dx) > 0.08:
			move_x = clampf(dx, -2.6 * delta, 2.6 * delta)
		else:
			pos.x = tx
			v["ind_dir"] = 0

		pos.x += move_x
		pos.z += dir_z * float(v["speed"]) * delta

		var base_yaw: float = 0.0 if dir_z > 0.0 else 180.0
		var tilt: float = clampf(dx * 5.0, -10.0, 10.0) * dir_z
		body.rotation_degrees.y = lerpf(body.rotation_degrees.y, base_yaw + tilt, clampf(delta * 6.0, 0.0, 1.0))
		body.position = pos

		_update_npc_indicators(v, delta)

func _get_obstacle_distance(self_idx: int, pos: Vector3, dir_z: float, player_x: float, player_z: float) -> float:
	var min_d: float = 999.0

	if absf(pos.x - player_x) < 2.6:
		var dz_p: float = (player_z - pos.z) * dir_z
		if dz_p > 0.0 and dz_p < min_d:
			min_d = dz_p - 5.4

	for j in range(_vehicles.size()):
		if j == self_idx:
			continue
		var other: Dictionary = _vehicles[j]
		var obody: AnimatableBody3D = other["body"]
		if absf(pos.x - obody.position.x) < 2.2:
			var dz: float = (obody.position.z - pos.z) * dir_z
			if dz > 0.0 and dz < min_d:
				min_d = dz - (float(other["len"]) * 0.5 + 2.1)

	return maxf(0.0, min_d)

func _try_switch_lane(self_idx: int, v: Dictionary, player_x: float, player_z: float) -> void:
	var dir_z: float = float(v["dir"])
	var lanes: Array[float] = FORWARD_LANES if dir_z > 0.0 else ONCOMING_LANES
	var new_idx: int = 1 - int(v["lane_idx"])
	var cand_x: float = lanes[new_idx]
	var pos: Vector3 = (v["body"] as AnimatableBody3D).position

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
	v["ind_dir"] = 1 if new_idx == 1 else -1

func _recycle_vehicle(v: Dictionary, player_z: float) -> void:
	var dir_z: float = float(v["dir"])
	var lanes: Array[float] = FORWARD_LANES if dir_z > 0.0 else ONCOMING_LANES
	var lane_idx: int = randi() % 2
	var lane_x: float = lanes[lane_idx]
	var new_z: float = player_z + randf_range(165.0, 290.0)
	if new_z > 2360.0:
		new_z = maxf(65.0, player_z - randf_range(40.0, 75.0))

	var body: AnimatableBody3D = v["body"]
	body.position = Vector3(lane_x, 0.04, new_z)
	v["lane_idx"] = lane_idx
	v["target_x"] = lane_x
	v["speed"] = float(v["max_speed"]) * 0.75
	v["ind_dir"] = 0

func _update_npc_indicators(v: Dictionary, delta: float) -> void:
	var ind_dir: int = int(v["ind_dir"])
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
	bm.size = Vector3(0.16, 0.12, 0.06)
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)

# --- DETAILED PROCEDURAL INDIAN VEHICLES (CAR, SUV, STATE BUS) ---

func _build_procedural_vehicle(parent: Node3D, vtype: String, sz: Vector3) -> void:
	var car_colors: Array[Color] = [
		Color(0.94, 0.94, 0.96), # Pearl White
		Color(0.76, 0.14, 0.16), # Crimson Red
		Color(0.12, 0.34, 0.68), # Royal Blue
		Color(0.32, 0.35, 0.40), # Metallic Grey
		Color(0.88, 0.64, 0.14)  # Taxi Yellow-Gold
	]
	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = car_colors[randi() % car_colors.size()]
	body_mat.roughness = 0.28
	body_mat.metallic = 0.35

	var trim_mat := StandardMaterial3D.new()
	trim_mat.albedo_color = Color(0.12, 0.13, 0.15)
	trim_mat.roughness = 0.75

	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.08, 0.16, 0.24)
	glass_mat.roughness = 0.10
	glass_mat.metallic = 0.65

	var head_mat := StandardMaterial3D.new()
	head_mat.albedo_color = Color(1.0, 0.98, 0.85)
	head_mat.emission = Color(1.0, 0.96, 0.80)
	head_mat.emission_enabled = true

	var tail_mat := StandardMaterial3D.new()
	tail_mat.albedo_color = Color(0.85, 0.08, 0.08)
	tail_mat.emission = Color(1.0, 0.10, 0.08)
	tail_mat.emission_enabled = true

	if vtype == "npc_bus":
		body_mat.albedo_color = Color(0.86, 0.24, 0.12) # Classic Indian Roadways Orange-Red
		var stripe_mat := StandardMaterial3D.new()
		stripe_mat.albedo_color = Color(0.96, 0.86, 0.22)

		_add_part(parent, Vector3(sz.x, sz.y * 0.86, sz.z), Vector3(0.0, sz.y * 0.43 + 0.34, 0.0), body_mat)
		_add_part(parent, Vector3(sz.x + 0.04, 0.32, sz.z + 0.04), Vector3(0.0, 1.15, 0.0), stripe_mat)
		# Front & side windows
		_add_part(parent, Vector3(sz.x * 0.88, 0.95, 0.10), Vector3(0.0, 2.15, sz.z * 0.5 + 0.02), glass_mat)
		_add_part(parent, Vector3(sz.x + 0.04, 0.85, sz.z * 0.84), Vector3(0.0, 2.15, -0.1), glass_mat)
		# Roof carrier & bumpers
		_add_part(parent, Vector3(sz.x * 0.86, 0.14, sz.z * 0.72), Vector3(0.0, sz.y + 0.38, -0.3), trim_mat)
		_add_part(parent, Vector3(sz.x + 0.08, 0.26, 0.22), Vector3(0.0, 0.52, sz.z * 0.5 + 0.08), trim_mat)
		_add_part(parent, Vector3(sz.x + 0.08, 0.26, 0.22), Vector3(0.0, 0.52, -sz.z * 0.5 - 0.08), trim_mat)
	elif vtype == "suv":
		# Lower chassis + prominent front bonnet + tall cabin + roof rails + rear spare wheel
		_add_part(parent, Vector3(sz.x, sz.y * 0.46, sz.z), Vector3(0.0, sz.y * 0.23 + 0.32, 0.0), body_mat)
		_add_part(parent, Vector3(sz.x * 0.90, sz.y * 0.44, sz.z * 0.64), Vector3(0.0, sz.y * 0.66 + 0.30, -sz.z * 0.14), body_mat)
		# Angled windshield + cabin glass
		var ws := _add_part(parent, Vector3(sz.x * 0.84, sz.y * 0.42, 0.10), Vector3(0.0, sz.y * 0.65 + 0.30, sz.z * 0.19), glass_mat)
		ws.rotation_degrees.x = -22.0
		_add_part(parent, Vector3(sz.x * 0.92, sz.y * 0.34, sz.z * 0.56), Vector3(0.0, sz.y * 0.66 + 0.30, -sz.z * 0.15), glass_mat)
		# Front grille & bumpers
		_add_part(parent, Vector3(sz.x * 0.56, 0.34, 0.10), Vector3(0.0, 0.82, sz.z * 0.5 + 0.03), trim_mat)
		_add_part(parent, Vector3(sz.x + 0.06, 0.22, 0.20), Vector3(0.0, 0.44, sz.z * 0.5 + 0.06), trim_mat)
		_add_part(parent, Vector3(sz.x + 0.06, 0.22, 0.20), Vector3(0.0, 0.44, -sz.z * 0.5 - 0.06), trim_mat)
		# Rear tailgate spare tyre
		var spare := MeshInstance3D.new()
		var scy := CylinderMesh.new()
		scy.top_radius = 0.34
		scy.bottom_radius = 0.34
		scy.height = 0.20
		spare.mesh = scy
		spare.material_override = trim_mat
		spare.rotation_degrees.x = 90.0
		spare.position = Vector3(0.0, 1.05, -sz.z * 0.5 - 0.10)
		parent.add_child(spare)
	else:
		# Sleek Indian Sedan/Hatchback
		_add_part(parent, Vector3(sz.x, sz.y * 0.46, sz.z), Vector3(0.0, sz.y * 0.23 + 0.28, 0.0), body_mat)
		_add_part(parent, Vector3(sz.x * 0.86, sz.y * 0.42, sz.z * 0.50), Vector3(0.0, sz.y * 0.64 + 0.26, -sz.z * 0.04), body_mat)
		var ws_c := _add_part(parent, Vector3(sz.x * 0.82, sz.y * 0.42, 0.10), Vector3(0.0, sz.y * 0.63 + 0.26, sz.z * 0.24), glass_mat)
		ws_c.rotation_degrees.x = -32.0
		var rw_c := _add_part(parent, Vector3(sz.x * 0.82, sz.y * 0.40, 0.10), Vector3(0.0, sz.y * 0.63 + 0.26, -sz.z * 0.31), glass_mat)
		rw_c.rotation_degrees.x = 30.0
		_add_part(parent, Vector3(sz.x * 0.88, sz.y * 0.32, sz.z * 0.42), Vector3(0.0, sz.y * 0.64 + 0.26, -sz.z * 0.04), glass_mat)
		# Grille & bumpers
		_add_part(parent, Vector3(sz.x * 0.52, 0.24, 0.08), Vector3(0.0, 0.68, sz.z * 0.5 + 0.02), trim_mat)
		_add_part(parent, Vector3(sz.x + 0.06, 0.20, 0.18), Vector3(0.0, 0.38, sz.z * 0.5 + 0.05), trim_mat)
		_add_part(parent, Vector3(sz.x + 0.06, 0.20, 0.18), Vector3(0.0, 0.38, -sz.z * 0.5 - 0.05), trim_mat)

	# Headlights & Taillights
	var lx: float = sz.x * 0.35
	var ly: float = 0.72 if vtype != "npc_bus" else 0.92
	_add_part(parent, Vector3(0.28, 0.16, 0.06), Vector3(lx, ly, sz.z * 0.5 + 0.03), head_mat)
	_add_part(parent, Vector3(0.28, 0.16, 0.06), Vector3(-lx, ly, sz.z * 0.5 + 0.03), head_mat)
	_add_part(parent, Vector3(0.28, 0.16, 0.06), Vector3(lx, ly, -sz.z * 0.5 - 0.03), tail_mat)
	_add_part(parent, Vector3(0.28, 0.16, 0.06), Vector3(-lx, ly, -sz.z * 0.5 - 0.03), tail_mat)

	# 4 Wheels with Silver Alloy Rims
	var rim_mat := StandardMaterial3D.new()
	rim_mat.albedo_color = Color(0.82, 0.85, 0.88)
	rim_mat.metallic = 0.75
	rim_mat.roughness = 0.25

	var w_rad: float = 0.46 if vtype == "npc_bus" else (0.38 if vtype == "suv" else 0.33)
	var wx: float = sz.x * 0.48
	var wz: float = sz.z * 0.32
	for x_s in [-1.0, 1.0]:
		for z_s in [-1.0, 1.0]:
			var w := MeshInstance3D.new()
			var cy := CylinderMesh.new()
			cy.top_radius = w_rad
			cy.bottom_radius = w_rad
			cy.height = 0.24
			w.mesh = cy
			w.material_override = trim_mat
			w.rotation_degrees.z = 90.0
			w.position = Vector3(x_s * wx, w_rad, z_s * wz)
			parent.add_child(w)

			var rim := MeshInstance3D.new()
			var rcy := CylinderMesh.new()
			rcy.top_radius = w_rad * 0.56
			rcy.bottom_radius = w_rad * 0.56
			rcy.height = 0.26
			rim.mesh = rcy
			rim.material_override = rim_mat
			rim.rotation_degrees.z = 90.0
			rim.position = Vector3(x_s * wx, w_rad, z_s * wz)
			parent.add_child(rim)

func _add_part(parent: Node3D, sz: Vector3, pos: Vector3, mat: StandardMaterial3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi

# --- SAFE HIERARCHY-AWARE GLB NORMALIZER ---

func _normalize_vehicle_glb(pivot: Node3D, target_len: float, max_width: float, max_height: float) -> bool:
	var raw_aabb: AABB = _get_hierarchy_aabb(pivot)
	if raw_aabb.size.length() < 0.001:
		return false

	if raw_aabb.size.x > raw_aabb.size.z * 1.15:
		pivot.rotation_degrees.y = 90.0

	var rot_aabb: AABB = _get_hierarchy_aabb(pivot)
	var longest_z: float = maxf(rot_aabb.size.z, 0.01)
	var sf: float = clampf(target_len / longest_z, 0.001, 50.0)
	pivot.scale = Vector3.ONE * sf

	var scaled_aabb: AABB = _get_hierarchy_aabb(pivot)
	if scaled_aabb.size.x > max_width and scaled_aabb.size.x > 0.01:
		pivot.scale *= (max_width / scaled_aabb.size.x)
		scaled_aabb = _get_hierarchy_aabb(pivot)
	if scaled_aabb.size.y > max_height and scaled_aabb.size.y > 0.01:
		pivot.scale *= (max_height / scaled_aabb.size.y)
		scaled_aabb = _get_hierarchy_aabb(pivot)

	var center: Vector3 = scaled_aabb.get_center()
	pivot.position = Vector3(-center.x, -scaled_aabb.position.y, -center.z)
	return true

func _get_hierarchy_aabb(root_pivot: Node3D) -> AABB:
	var info: Dictionary = {"has": false, "aabb": AABB()}
	for child in root_pivot.get_children():
		_accumulate_aabb(child, Transform3D.IDENTITY, info)
	return info["aabb"]

func _accumulate_aabb(node: Node, parent_xform: Transform3D, info: Dictionary) -> void:
	var cur_xform: Transform3D = parent_xform
	if node is Node3D:
		cur_xform = parent_xform * (node as Node3D).transform
	if node is MeshInstance3D:
		var mi: MeshInstance3D = node as MeshInstance3D
		if mi.mesh != null:
			var box: AABB = cur_xform * mi.mesh.get_aabb()
			if not bool(info["has"]):
				info["aabb"] = box
				info["has"] = true
			else:
				info["aabb"] = (info["aabb"] as AABB).merge(box)
	for child in node.get_children():
		_accumulate_aabb(child, cur_xform, info)
