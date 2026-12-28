extends VehicleBody3D

# Bus bilkul seedhi (+Z) chal rahi hai; agar kabhi ulta dikhe toh 180.0 karna
const BUS_EXTRA_YAW_DEG: float = 0.0

const MAX_ENGINE_FORCE: float = 3400.0
const REVERSE_ENGINE_FORCE: float = 2100.0
const MAX_BRAKE_FORCE: float = 110.0
const MAX_STEER_ANGLE: float = 0.45
const MAX_SPEED_KMH: float = 85.0

var steer_input: float = 0.0
var throttle_input: float = 0.0
var brake_input: float = 0.0
var reverse_gear: bool = false

var _camera_mode: int = 0 # 0 = Chase Cam, 1 = Driver/Bonnet Cam
var _cam_orbit_yaw: float = 0.0
var _cam_orbit_pitch: float = 0.0
var _camera: Camera3D

var _headlights: Array[SpotLight3D] = []
var _left_ind_mats: Array[StandardMaterial3D] = []
var _right_ind_mats: Array[StandardMaterial3D] = []
var _brake_mats: Array[StandardMaterial3D] = []
var _smoke_particles: CPUParticles3D
var _wheel_meshes: Array[Node3D] = []

var _ind_timer: float = 0.0
var _ind_blink_on: bool = false
var _air_brake_cooldown: float = 0.0
var _crash_cooldown: float = 0.0
var _was_moving_fast: bool = false

func _ready() -> void:
	mass = 1200.0
	linear_damp = 0.06
	angular_damp = 0.45
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0.0, 0.35, 0.0)
	contact_monitor = true
	max_contacts_reported = 4
	body_entered.connect(_on_body_entered)

	_setup_collision()
	_setup_wheels()
	_setup_bus_visual()
	_setup_lights_and_smoke()
	_setup_camera()
	_snap_camera_immediately()

func _setup_collision() -> void:
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.42, 2.55, 9.6)
	col.shape = box
	# Bottom of collider = 1.98 - 1.275 = 0.705m (kabhi road se nahi ghisega)
	col.position = Vector3(0.0, 1.98, 0.0)
	add_child(col)

func _setup_wheels() -> void:
	var wheel_specs: Array = [
		{"name": "FL", "pos": Vector3(1.16, 0.78, 3.15), "steer": true, "drive": false},
		{"name": "FR", "pos": Vector3(-1.16, 0.78, 3.15), "steer": true, "drive": false},
		{"name": "RL", "pos": Vector3(1.16, 0.78, -3.05), "steer": false, "drive": true},
		{"name": "RR", "pos": Vector3(-1.16, 0.78, -3.05), "steer": false, "drive": true}
	]
	for spec in wheel_specs:
		var w := VehicleWheel3D.new()
		w.name = "Wheel_" + String(spec["name"])
		w.position = spec["pos"]
		w.use_as_steering = bool(spec["steer"])
		w.use_as_traction = bool(spec["drive"])
		w.wheel_radius = 0.52
		w.wheel_rest_length = 0.26
		w.suspension_travel = 0.24
		w.suspension_stiffness = 48.0
		w.suspension_max_force = 18000.0
		w.damping_compression = 3.2
		w.damping_relaxation = 4.2
		w.wheel_friction_slip = 3.4
		w.wheel_roll_influence = 0.10
		add_child(w)

func _setup_bus_visual() -> void:
	var visual_root := Node3D.new()
	visual_root.name = "BusVisual"
	add_child(visual_root)

	var bus_path: String = "res://assets/models/bus.glb"
	if ResourceLoader.exists(bus_path):
		var packed: PackedScene = load(bus_path)
		if packed != null:
			var inst: Node = packed.instantiate()
			if inst is Node3D:
				var bus_node: Node3D = inst as Node3D
				visual_root.add_child(bus_node)
				_normalize_bus_model(visual_root, bus_node)
				_collect_wheel_nodes(bus_node)
				return

	_build_fallback_bus(visual_root)

func _normalize_bus_model(holder: Node3D, model: Node3D) -> void:
	var aabb: AABB = _get_hierarchy_aabb(holder)
	if aabb.size.length() < 0.001:
		return

	var yaw_deg: float = BUS_EXTRA_YAW_DEG
	if aabb.size.x > aabb.size.z * 1.15:
		yaw_deg += 90.0
	model.rotation_degrees.y = yaw_deg

	var longest_horiz: float = maxf(aabb.size.x, aabb.size.z)
	var scale_factor: float = 10.2 / longest_horiz
	model.scale = Vector3.ONE * scale_factor

	# Holder ke hisaab se exact scaled AABB nikalo taaki tyres bilkul road par tikein
	var scaled_aabb: AABB = _get_hierarchy_aabb(holder)
	var center: Vector3 = scaled_aabb.get_center()
	model.position = Vector3(-center.x, -scaled_aabb.position.y + 0.06, -center.z)

func _get_hierarchy_aabb(root_holder: Node3D) -> AABB:
	var info: Dictionary = {"has": false, "aabb": AABB()}
	for child in root_holder.get_children():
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

func _collect_wheel_nodes(node: Node) -> void:
	var lname: String = node.name.to_lower()
	if node is Node3D and ("wheel" in lname or "tyre" in lname or "tire" in lname):
		_wheel_meshes.append(node as Node3D)
	for child in node.get_children():
		_collect_wheel_nodes(child)

func _build_fallback_bus(parent: Node3D) -> void:
	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = Color(0.08, 0.56, 0.88)
	body_mat.roughness = 0.35

	var saffron_mat := StandardMaterial3D.new()
	saffron_mat.albedo_color = Color(0.96, 0.50, 0.12)

	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.12, 0.22, 0.32, 0.85)
	glass_mat.roughness = 0.1
	glass_mat.metallic = 0.4

	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(2.45, 2.55, 10.0)
	body.mesh = bm
	body.material_override = body_mat
	body.position = Vector3(0.0, 1.85, 0.0)
	parent.add_child(body)

	var stripe := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(2.49, 0.45, 10.04)
	stripe.mesh = sm
	stripe.material_override = saffron_mat
	stripe.position = Vector3(0.0, 1.3, 0.0)
	parent.add_child(stripe)

	var windshield := MeshInstance3D.new()
	var wm := BoxMesh.new()
	wm.size = Vector3(2.25, 1.05, 0.12)
	windshield.mesh = wm
	windshield.material_override = glass_mat
	windshield.position = Vector3(0.0, 2.25, 4.98)
	parent.add_child(windshield)

func _setup_lights_and_smoke() -> void:
	for x_pos in [0.85, -0.85]:
		var spot := SpotLight3D.new()
		spot.position = Vector3(x_pos, 1.15, 5.05)
		spot.rotation_degrees = Vector3(-8.0, 180.0, 0.0)
		spot.light_color = Color(1.0, 0.95, 0.8)
		spot.light_energy = 5.5
		spot.spot_range = 52.0
		spot.spot_angle = 38.0
		spot.visible = false
		add_child(spot)
		_headlights.append(spot)

	for z_pos in [5.02, -5.02]:
		var l_mat := StandardMaterial3D.new()
		l_mat.albedo_color = Color(0.6, 0.35, 0.05)
		l_mat.emission = Color(1.0, 0.65, 0.05)
		l_mat.emission_enabled = false
		_left_ind_mats.append(l_mat)
		_add_light_bulb(Vector3(1.10, 1.05, z_pos), l_mat)

		var r_mat := StandardMaterial3D.new()
		r_mat.albedo_color = Color(0.6, 0.35, 0.05)
		r_mat.emission = Color(1.0, 0.65, 0.05)
		r_mat.emission_enabled = false
		_right_ind_mats.append(r_mat)
		_add_light_bulb(Vector3(-1.10, 1.05, z_pos), r_mat)

	for x_pos in [0.78, -0.78]:
		var b_mat := StandardMaterial3D.new()
		b_mat.albedo_color = Color(0.5, 0.05, 0.05)
		b_mat.emission = Color(1.0, 0.1, 0.08)
		b_mat.emission_enabled = false
		_brake_mats.append(b_mat)
		_add_light_bulb(Vector3(x_pos, 1.08, -5.02), b_mat)

	_smoke_particles = CPUParticles3D.new()
	_smoke_particles.position = Vector3(0.0, 1.5, 4.4)
	_smoke_particles.emitting = false
	_smoke_particles.amount = 18
	_smoke_particles.lifetime = 1.4
	_smoke_particles.direction = Vector3(0.0, 1.0, 0.0)
	_smoke_particles.spread = 28.0
	_smoke_particles.gravity = Vector3(0.0, 1.6, 0.0)
	_smoke_particles.initial_velocity_min = 0.8
	_smoke_particles.initial_velocity_max = 2.0
	_smoke_particles.scale_amount_min = 0.35
	_smoke_particles.scale_amount_max = 1.15
	var sm_mesh := SphereMesh.new()
	sm_mesh.radius = 0.32
	sm_mesh.height = 0.64
	var sm_mat := StandardMaterial3D.new()
	sm_mat.albedo_color = Color(0.18, 0.18, 0.2, 0.65)
	sm_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm_mesh.material = sm_mat
	_smoke_particles.mesh = sm_mesh
	add_child(_smoke_particles)

func _add_light_bulb(pos: Vector3, mat: StandardMaterial3D) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.24, 0.16, 0.08)
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	add_child(mi)

func _setup_camera() -> void:
	_camera = Camera3D.new()
	_camera.top_level = true
	_camera.current = true
	_camera.fov = 66.0
	_camera.far = 480.0
	add_child(_camera)

func _snap_camera_immediately() -> void:
	if _camera == null:
		return
	var desired_pos: Vector3 = global_position - global_transform.basis.z * 13.8 + Vector3(0.0, 5.4, 0.0)
	_camera.global_position = desired_pos
	var look_target: Vector3 = global_position + global_transform.basis.z * 6.0 + Vector3(0.0, 2.2, 0.0)
	_camera.look_at(look_target, Vector3.UP)

func _physics_process(delta: float) -> void:
	_air_brake_cooldown = maxf(0.0, _air_brake_cooldown - delta)
	_crash_cooldown = maxf(0.0, _crash_cooldown - delta)

	var kb_steer: float = Input.get_axis("ui_right", "ui_left")
	var kb_accel: float = 1.0 if Input.is_action_pressed("ui_up") else 0.0
	var kb_brake: float = 1.0 if Input.is_action_pressed("ui_down") else 0.0

	var final_steer: float = clampf(steer_input + kb_steer, -1.0, 1.0)
	var final_accel: float = clampf(throttle_input + kb_accel, 0.0, 1.0)
	var final_brake: float = clampf(brake_input + kb_brake, 0.0, 1.0)

	var forward_vel: float = linear_velocity.dot(global_transform.basis.z)
	var speed_kmh: float = absf(linear_velocity.length()) * 3.6
	GameState.speed_kmh = speed_kmh
	GameState.distance_remaining = clampf(2400.0 - global_position.z, 0.0, 2400.0)

	if speed_kmh > 22.0:
		_was_moving_fast = true

	var speed_factor: float = clampf(1.0 - (speed_kmh / 125.0), 0.32, 1.0)
	steering = lerpf(steering, final_steer * MAX_STEER_ANGLE * speed_factor, clampf(delta * 6.2, 0.0, 1.0))

	var damage_mult: float = 1.0 if GameState.health > 35.0 else 0.70
	var locked_by_activity: bool = GameState.door_open or GameState.is_refueling or GameState.is_boarding or GameState.trip_completed
	var can_drive: bool = GameState.fuel > 0.0 and not locked_by_activity

	if can_drive and final_accel > 0.05:
		if reverse_gear:
			if speed_kmh < 28.0:
				engine_force = -REVERSE_ENGINE_FORCE * final_accel * damage_mult
			else:
				engine_force = 0.0
		else:
			var top_spd: float = MAX_SPEED_KMH * damage_mult
			if speed_kmh < top_spd:
				# Strong low-end diesel pickup + smooth top-end highway cruise
				var torque_curve: float = lerpf(1.22, 0.72, clampf(speed_kmh / top_spd, 0.0, 1.0))
				engine_force = MAX_ENGINE_FORCE * torque_curve * final_accel * damage_mult
			else:
				engine_force = 0.0
		GameState.consume_fuel(delta * (0.12 + speed_kmh * 0.0038) * final_accel)
	else:
		engine_force = 0.0

	if final_brake > 0.05 or locked_by_activity:
		if not reverse_gear and forward_vel < 0.8 and final_brake > 0.6 and can_drive:
			brake = 0.0
			engine_force = -REVERSE_ENGINE_FORCE * 0.75
		else:
			brake = MAX_BRAKE_FORCE * maxf(final_brake, 1.0 if locked_by_activity else 0.0)
			if _was_moving_fast and speed_kmh < 10.0 and _air_brake_cooldown <= 0.0:
				SoundManager.play_sfx("air_brake", -3.0)
				_air_brake_cooldown = 2.0
				_was_moving_fast = false
	else:
		brake = 10.0 if speed_kmh < 1.0 and final_accel < 0.05 else 0.0

	for bm in _brake_mats:
		bm.emission_enabled = final_brake > 0.1
	_smoke_particles.emitting = GameState.health < 55.0

	for wm in _wheel_meshes:
		wm.rotate_x(forward_vel * delta * 1.45)

	SoundManager.update_engine_pitch(speed_kmh, final_accel)
	_update_indicators(delta)
	_update_camera(delta)

func _update_indicators(delta: float) -> void:
	if GameState.indicator_state == 0:
		for m in _left_ind_mats:
			m.emission_enabled = false
		for m in _right_ind_mats:
			m.emission_enabled = false
		return

	_ind_timer += delta
	if _ind_timer >= 0.45:
		_ind_timer = 0.0
		_ind_blink_on = not _ind_blink_on
		if _ind_blink_on:
			SoundManager.play_sfx("indicator_tick", -10.0)

	for m in _left_ind_mats:
		m.emission_enabled = _ind_blink_on and GameState.indicator_state == -1
	for m in _right_ind_mats:
		m.emission_enabled = _ind_blink_on and GameState.indicator_state == 1

func _update_camera(delta: float) -> void:
	if _camera == null:
		return
	if _camera_mode == 0:
		var yaw_rot := Basis(Vector3.UP, _cam_orbit_yaw)
		var behind_dir: Vector3 = (global_transform.basis * yaw_rot).z
		var desired_pos: Vector3 = global_position - behind_dir * 13.8 + Vector3(0.0, 5.4 + _cam_orbit_pitch * 2.5, 0.0)
		if desired_pos.y < 1.6:
			desired_pos.y = 1.6
		_camera.global_position = _camera.global_position.lerp(desired_pos, clampf(delta * 8.5, 0.0, 1.0))
		var look_target: Vector3 = global_position + global_transform.basis.z * 6.0 + Vector3(0.0, 2.2, 0.0)
		_camera.look_at(look_target, Vector3.UP)
	else:
		var hood_pos: Vector3 = global_position + global_transform.basis.z * 4.4 + Vector3(0.0, 2.45, 0.0)
		_camera.global_position = hood_pos
		var look_ahead: Vector3 = hood_pos + global_transform.basis.z * 26.0 + Vector3(0.0, -0.5, 0.0)
		_camera.look_at(look_ahead, Vector3.UP)

func _on_body_entered(body: Node) -> void:
	if _crash_cooldown > 0.0:
		return
	var impact_speed: float = linear_velocity.length() * 3.6
	if impact_speed > 14.0 and not body.is_in_group("road"):
		_crash_cooldown = 1.0
		var dmg: float = clampf((impact_speed - 12.0) * 0.42, 4.0, 22.0)
		GameState.apply_damage(dmg)
		SoundManager.play_sfx("crash_hit", -2.0)

func get_door_world_position() -> Vector3:
	return global_transform * Vector3(1.55, 0.0, 3.2)

func set_steer_input(val: float) -> void:
	steer_input = clampf(val, -1.0, 1.0)

func set_throttle_input(val: float) -> void:
	throttle_input = clampf(val, 0.0, 1.0)

func set_brake_input(val: float) -> void:
	brake_input = clampf(val, 0.0, 1.0)

func add_camera_drag(dx: float, dy: float) -> void:
	if _camera_mode != 0:
		return
	_cam_orbit_yaw = clampf(_cam_orbit_yaw - dx * 0.005, -1.2, 1.2)
	_cam_orbit_pitch = clampf(_cam_orbit_pitch + dy * 0.004, -0.35, 0.65)

func toggle_reverse() -> void:
	reverse_gear = not reverse_gear
	GameState.show_toast("Reverse Gear ON" if reverse_gear else "Drive Gear ON")

func toggle_headlights() -> void:
	GameState.headlights_on = not GameState.headlights_on
	for spot in _headlights:
		spot.visible = GameState.headlights_on
	GameState.state_changed.emit()

func toggle_door() -> void:
	if GameState.speed_kmh > 6.0:
		GameState.show_toast("Bus roko pehle! Chalti bus mein door nahi khulega.")
		return
	GameState.door_open = not GameState.door_open
	SoundManager.play_sfx("door_open", -3.0)
	GameState.state_changed.emit()

func toggle_indicator(dir: int) -> void:
	if GameState.indicator_state == dir:
		GameState.indicator_state = 0
	else:
		GameState.indicator_state = dir
	_ind_timer = 0.45
	GameState.state_changed.emit()

func cycle_camera() -> void:
	_camera_mode = (_camera_mode + 1) % 2
	_cam_orbit_yaw = 0.0
	_cam_orbit_pitch = 0.0
	if _camera_mode == 0:
		_snap_camera_immediately()

func reset_bus_position(pos: Vector3) -> void:
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	global_transform = Transform3D(Basis.IDENTITY, pos)
	_cam_orbit_yaw = 0.0
	_cam_orbit_pitch = 0.0
	_snap_camera_immediately()
