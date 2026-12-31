extends VehicleBody3D

const BUS_GLB_PATH: String = "res://assets/models/Rajasthan_Roadways_Bus.glb"
const MAX_ENGINE_FORCE: float = 520.0
const MAX_REVERSE_FORCE: float = 300.0
const MAX_BRAKE_FORCE: float = 42.0
const MAX_STEER_RAD: float = 0.44
const MAX_SPEED_MPS: float = 24.0 # ~86 km/h

# Touch / keyboard control inputs set by HUD
var input_steer: float = 0.0     # -1 = right, +1 = left
var input_throttle: float = 0.0  # 0..1
var input_brake: float = 0.0     # 0..1

var speed_kmh: float = 0.0
var gear_text: String = "N"
var doors_open: bool = false
var wipers_on: bool = false
var lights_on: bool = false
var camera_mode: int = 0 # 0 = Chase, 1 = Driver Interior, 2 = Roof

var _model_wrap: Node3D
var _chase_cam: Camera3D
var _driver_cam: Camera3D
var _roof_cam: Camera3D
var _headlights: Array[SpotLight3D] = []

var _anim_players: Array[AnimationPlayer] = []
var _door_anim_player: AnimationPlayer = null
var _door_anim_name: String = ""
var _wiper_anim_player: AnimationPlayer = null
var _wiper_anim_name: String = ""

var _steering_node: Node3D = null
var _steering_base_rot: Vector3 = Vector3.ZERO
var _front_wheel_nodes: Array[Dictionary] = []
var _rear_wheel_nodes: Array[Dictionary] = []
var _wheel_spin: float = 0.0

var _spawn_pos: Vector3 = Vector3(0.0, 0.85, 0.0)

func _ready() -> void:
	_spawn_pos = position
	mass = 120.0
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0.0, 0.45, 0.0) # Low CoM keeps tall bus super stable

	_setup_physics_body_and_wheels()
	_load_bus_glb()
	_setup_cameras_and_lights()
	set_camera_mode(0)

func _setup_physics_body_and_wheels() -> void:
	# Clean single box collider for bus chassis
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.45, 2.65, 10.2)
	col.shape = box
	col.position = Vector3(0.0, 1.80, 0.0)
	add_child(col)

	# 4 VehicleWheel3D nodes (VehicleBody3D drives forward along +Z)
	_make_wheel("Wheel_FL", Vector3(1.12, 0.54, 3.25), true, false)
	_make_wheel("Wheel_FR", Vector3(-1.12, 0.54, 3.25), true, false)
	_make_wheel("Wheel_RL", Vector3(1.12, 0.54, -3.15), false, true)
	_make_wheel("Wheel_RR", Vector3(-1.12, 0.54, -3.15), false, true)

func _make_wheel(wname: String, pos: Vector3, is_steer: bool, is_drive: bool) -> void:
	var w := VehicleWheel3D.new()
	w.name = wname
	w.position = pos
	w.use_as_steering = is_steer
	w.use_as_traction = is_drive
	w.wheel_radius = 0.52
	w.wheel_rest_length = 0.28
	w.wheel_friction_slip = 3.6
	w.suspension_travel = 0.24
	w.suspension_stiffness = 26.0
	w.suspension_max_force = 6000.0
	w.damping_compression = 1.9
	w.damping_relaxation = 2.4
	add_child(w)

func _load_bus_glb() -> void:
	_model_wrap = Node3D.new()
	_model_wrap.name = "BusVisualWrap"
	add_child(_model_wrap)

	if ResourceLoader.exists(BUS_GLB_PATH):
		var res: Resource = load(BUS_GLB_PATH)
		if res is PackedScene:
			var inst: Node = (res as PackedScene).instantiate()
			if inst is Node3D:
				var bus_model: Node3D = inst as Node3D
				_model_wrap.add_child(bus_model)
				_align_and_normalize_bus(bus_model)
				_discover_glb_rig_and_anims(bus_model)
				return

	# Fallback bus mesh only if .glb is missing
	_build_fallback_bus()

func _align_and_normalize_bus(model: Node3D) -> void:
	var bounds: AABB = _get_hierarchy_aabb(model, Transform3D.IDENTITY)
	if bounds.size == Vector3.ZERO:
		return

	# If model length is along X instead of Z, rotate 90 degrees
	if bounds.size.x > bounds.size.z * 1.25:
		model.rotation_degrees.y = 90.0
		bounds = _get_hierarchy_aabb(model, Transform3D.IDENTITY)

	# Normalize scale only if model is way too small or way too large
	var length_z: float = bounds.size.z
	var scale_f: float = 1.0
	if length_z > 0.01 and (length_z < 6.0 or length_z > 14.5):
		scale_f = 10.6 / length_z
		model.scale = Vector3.ONE * scale_f

	# Center X/Z and snap bottom of wheels to Y = 0.02
	var cx: float = (bounds.position.x + bounds.size.x * 0.5) * scale_f
	var cz: float = (bounds.position.z + bounds.size.z * 0.5) * scale_f
	var bot_y: float = bounds.position.y * scale_f
	model.position = Vector3(-cx, -bot_y + 0.02, -cz)

	# Smart Front Detection: DriverCameraPoint sits in the FRONT (+Z) half of the bus
	var driver_pt: Node3D = _find_node_by_keywords(model, ["drivercamera", "driver_cam", "driverview"])
	if driver_pt != null:
		var rel_xf: Transform3D = _get_relative_transform(driver_pt, _model_wrap)
		if rel_xf.origin.z < 0.0:
			_model_wrap.rotation_degrees.y = 180.0

func _discover_glb_rig_and_anims(root_node: Node) -> void:
	_scan_nodes_recursive(root_node)

	# Identify door & wiper animations from any AnimationPlayer inside the .glb
	for ap in _anim_players:
		for a_name in ap.get_animation_list():
			var low: String = a_name.to_lower()
			if low == "reset":
				continue
			if _door_anim_player == null and (low.contains("door") or low.contains("gate")):
				_door_anim_player = ap
				_door_anim_name = a_name
			elif _wiper_anim_player == null and low.contains("wiper"):
				_wiper_anim_player = ap
				_wiper_anim_name = a_name

	# Fallback if animation names are generic
	if _door_anim_player == null and not _anim_players.is_empty():
		var list: PackedStringArray = _anim_players[0].get_animation_list()
		for a_name in list:
			if a_name.to_lower() != "reset" and a_name != _wiper_anim_name:
				_door_anim_player = _anim_players[0]
				_door_anim_name = a_name
				break

func _scan_nodes_recursive(node: Node) -> void:
	if node is AnimationPlayer:
		_anim_players.append(node as AnimationPlayer)

	if node is Node3D:
		var n3d: Node3D = node as Node3D
		var low: String = n3d.name.to_lower()

		if _steering_node == null and low.contains("steer"):
			_steering_node = n3d
			_steering_base_rot = n3d.rotation
		elif (low.contains("wheel") or low.contains("tyre") or low.contains("tire")) and not low.contains("steer") and not low.contains("arch") and not low.contains("well"):
			var rel: Transform3D = _get_relative_transform(n3d, self)
			var info: Dictionary = {"node": n3d, "base_rot": n3d.rotation}
			if rel.origin.z > 0.2:
				_front_wheel_nodes.append(info)
			else:
				_rear_wheel_nodes.append(info)

	for c in node.get_children():
		_scan_nodes_recursive(c)

func _setup_cameras_and_lights() -> void:
	# 1. Exterior Chase Camera (behind bus at -Z, looking forward toward +Z)
	_chase_cam = Camera3D.new()
	_chase_cam.position = Vector3(0.0, 5.2, -11.8)
	_chase_cam.fov = 60.0
	_chase_cam.far = 380.0
	add_child(_chase_cam)
	_chase_cam.look_at(Vector3(0.0, 2.2, 10.0), Vector3.UP)

	# 2. Interior Driver Seat Camera (Right-Hand Drive default or exact DriverCameraPoint)
	_driver_cam = Camera3D.new()
	_driver_cam.fov = 68.0
	_driver_cam.far = 360.0
	var driver_pos := Vector3(-0.78, 2.38, 4.15) # Indian RHD default (right side when facing +Z is -X)
	var d_pt: Node3D = _find_node_by_keywords(_model_wrap, ["drivercamera", "driver_cam", "driverview"])
	if d_pt != null:
		driver_pos = _get_relative_transform(d_pt, self).origin
	_driver_cam.position = driver_pos
	add_child(_driver_cam)
	_driver_cam.look_at(driver_pos + Vector3(0.0, -0.35, 16.0), Vector3.UP)

	# 3. High Roof / Traffic Camera
	_roof_cam = Camera3D.new()
	_roof_cam.position = Vector3(0.0, 10.5, -16.0)
	_roof_cam.fov = 56.0
	_roof_cam.far = 400.0
	add_child(_roof_cam)
	_roof_cam.look_at(Vector3(0.0, 1.5, 14.0), Vector3.UP)

	# Front Headlights (SpotLight3D points along -Z, so rotate 180 deg to shine toward +Z)
	for lx in [-0.92, 0.92]:
		var sl := SpotLight3D.new()
		sl.position = Vector3(lx, 1.05, 5.25)
		sl.rotation_degrees = Vector3(-8.0, 180.0, 0.0)
		sl.light_color = Color(1.0, 0.95, 0.78)
		sl.light_energy = 7.0
		sl.spot_range = 42.0
		sl.spot_angle = 36.0
		sl.visible = false
		add_child(sl)
		_headlights.append(sl)

func _physics_process(delta: float) -> void:
	# Merge keyboard + mobile touch inputs
	var kb_steer: float = Input.get_axis("ui_right", "ui_left")
	var kb_gas: float = 1.0 if Input.is_action_pressed("ui_up") else 0.0
	var kb_brk: float = 1.0 if Input.is_action_pressed("ui_down") else 0.0

	var steer_in: float = clampf(input_steer + kb_steer, -1.0, 1.0)
	var gas_in: float = clampf(maxf(input_throttle, kb_gas), 0.0, 1.0)
	var brk_in: float = clampf(maxf(input_brake, kb_brk), 0.0, 1.0)

	var fwd_dir: Vector3 = global_transform.basis.z
	var forward_spd: float = linear_velocity.dot(fwd_dir)
	speed_kmh = absf(forward_spd) * 3.6

	# Speed-sensitive steering so highway turns stay smooth
	var spd_factor: float = clampf(1.0 - (speed_kmh / 120.0), 0.42, 1.0)
	var target_steer: float = steer_in * MAX_STEER_RAD * spd_factor
	steering = lerpf(steering, target_steer, clampf(delta * 7.0, 0.0, 1.0))

	# Engine, Brake & Auto-Reverse logic
	if gas_in > 0.05:
		brake = 0.0
		if forward_spd < MAX_SPEED_MPS:
			engine_force = gas_in * MAX_ENGINE_FORCE
		else:
			engine_force = 0.0
		gear_text = "D"
	elif brk_in > 0.05:
		if forward_spd > 1.2:
			engine_force = 0.0
			brake = brk_in * MAX_BRAKE_FORCE
			gear_text = "BRK"
		else:
			brake = 0.0
			if forward_spd > -8.5:
				engine_force = -brk_in * MAX_REVERSE_FORCE
			else:
				engine_force = 0.0
			gear_text = "R"
	else:
		engine_force = 0.0
		brake = 2.5 # Gentle rolling resistance
		gear_text = "N" if speed_kmh < 1.5 else ("D" if forward_spd >= 0.0 else "R")

	_animate_wheels_and_steering(delta, forward_spd)

func _animate_wheels_and_steering(delta: float, forward_spd: float) -> void:
	_wheel_spin += (forward_spd / 0.52) * delta

	if _steering_node != null:
		_steering_node.rotation = _steering_base_rot + Vector3(0.0, 0.0, -steering * 4.5)

	for w in _front_wheel_nodes:
		var n: Node3D = w["node"] as Node3D
		if is_instance_valid(n):
			var br: Vector3 = w["base_rot"] as Vector3
			n.rotation = Vector3(br.x + _wheel_spin, br.y + steering, br.z)

	for w in _rear_wheel_nodes:
		var n: Node3D = w["node"] as Node3D
		if is_instance_valid(n):
			var br: Vector3 = w["base_rot"] as Vector3
			n.rotation = Vector3(br.x + _wheel_spin, br.y, br.z)

func cycle_camera() -> String:
	set_camera_mode((camera_mode + 1) % 3)
	match camera_mode:
		1:
			return "DRIVER"
		2:
			return "ROOF"
		_:
			return "OUTSIDE"

func set_camera_mode(mode: int) -> void:
	camera_mode = mode
	if _chase_cam != null:
		_chase_cam.current = (mode == 0)
	if _driver_cam != null:
		_driver_cam.current = (mode == 1)
	if _roof_cam != null:
		_roof_cam.current = (mode == 2)

func toggle_doors() -> bool:
	doors_open = not doors_open
	if _door_anim_player != null and _door_anim_name != "":
		var anim: Animation = _door_anim_player.get_animation(_door_anim_name)
		if anim != null:
			anim.loop_mode = Animation.LOOP_NONE
		if doors_open:
			_door_anim_player.play(_door_anim_name)
		else:
			_door_anim_player.play_backwards(_door_anim_name)
	return doors_open

func toggle_wipers() -> bool:
	wipers_on = not wipers_on
	if _wiper_anim_player != null and _wiper_anim_name != "":
		var anim: Animation = _wiper_anim_player.get_animation(_wiper_anim_name)
		if wipers_on:
			if anim != null:
				anim.loop_mode = Animation.LOOP_LINEAR
			_wiper_anim_player.play(_wiper_anim_name)
		else:
			_wiper_anim_player.stop()
	return wipers_on

func toggle_lights() -> bool:
	lights_on = not lights_on
	for sl in _headlights:
		sl.visible = lights_on
	return lights_on

func reset_bus_position() -> void:
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	rotation = Vector3.ZERO
	position = _spawn_pos

# --- UTILITY HELPERS ---

func _find_node_by_keywords(root_node: Node, keywords: Array[String]) -> Node3D:
	if root_node is Node3D:
		var low: String = root_node.name.to_lower()
		for kw in keywords:
			if low.contains(kw):
				return root_node as Node3D
	for c in root_node.get_children():
		var found: Node3D = _find_node_by_keywords(c, keywords)
		if found != null:
			return found
	return null

func _get_relative_transform(node: Node3D, ancestor: Node3D) -> Transform3D:
	var xf: Transform3D = Transform3D.IDENTITY
	var cur: Node = node
	while cur != null and cur != ancestor:
		if cur is Node3D:
			xf = (cur as Node3D).transform * xf
		cur = cur.get_parent()
	return xf

func _get_hierarchy_aabb(node: Node, parent_xf: Transform3D) -> AABB:
	var xf: Transform3D = parent_xf
	if node is Node3D:
		xf = parent_xf * (node as Node3D).transform
	var combined := AABB()
	var has_any: bool = false

	if node is MeshInstance3D:
		var mi: MeshInstance3D = node as MeshInstance3D
		if mi.mesh != null:
			var world_aabb: AABB = _transform_aabb(mi.mesh.get_aabb(), xf)
			combined = world_aabb
			has_any = true

	for c in node.get_children():
		var ca: AABB = _get_hierarchy_aabb(c, xf)
		if ca.size != Vector3.ZERO:
			if not has_any:
				combined = ca
				has_any = true
			else:
				combined = combined.merge(ca)

	return combined if has_any else AABB()

func _transform_aabb(aabb: AABB, xf: Transform3D) -> AABB:
	var p: Vector3 = aabb.position
	var s: Vector3 = aabb.size
	var corners: Array[Vector3] = [
		xf * Vector3(p.x, p.y, p.z),
		xf * Vector3(p.x + s.x, p.y, p.z),
		xf * Vector3(p.x, p.y + s.y, p.z),
		xf * Vector3(p.x, p.y, p.z + s.z),
		xf * Vector3(p.x + s.x, p.y + s.y, p.z),
		xf * Vector3(p.x + s.x, p.y, p.z + s.z),
		xf * Vector3(p.x, p.y + s.y, p.z + s.z),
		xf * Vector3(p.x + s.x, p.y + s.y, p.z + s.z)
	]
	var min_v: Vector3 = corners[0]
	var max_v: Vector3 = corners[0]
	for c in corners:
		min_v = min_v.min(c)
		max_v = max_v.max(c)
	return AABB(min_v, max_v - min_v)

func _build_fallback_bus() -> void:
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(2.45, 2.7, 10.2)
	body.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.82, 0.14, 0.12)
	body.material_override = m
	body.position = Vector3(0.0, 1.85, 0.0)
	_model_wrap.add_child(body)
