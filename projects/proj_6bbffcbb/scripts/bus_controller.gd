extends VehicleBody3D

const MAX_ENGINE_FORCE: float = 3800.0
const REVERSE_ENGINE_FORCE: float = 2200.0
const MAX_BRAKE_FORCE: float = 82.0
const MAX_STEER_ANGLE: float = 0.44
const MAX_SPEED_KMH: float = 86.0

var steer_input: float = 0.0
var throttle_input: float = 0.0
var brake_input: float = 0.0
var reverse_gear: bool = false

var _camera_mode: int = 0 # 0 = Chase, 1 = Driver Cabin, 2 = Bonnet
var _cam_orbit_yaw: float = 0.0
var _cam_orbit_pitch: float = 0.0
var _cabin_look_yaw: float = 0.0
var _cabin_look_pitch: float = 0.0
var _cam_shake: float = 0.0
var _camera: Camera3D

var _body_rig: Node3D
var _bus_shell: Node3D
var _seats_root: Node3D
var _seat_anchors: Array[Node3D] = []
var _seat_occupants: Array[Node3D] = []

var _door_leaf_front: Node3D
var _door_leaf_back: Node3D
var _door_open_amount: float = 0.0

var _wiper_left: Node3D
var _wiper_right: Node3D
var _wiper_phase: float = 0.0

var _steering_wheel_3d: Node3D
var _dash_speed_lbl: Label3D
var _cabin_light: OmniLight3D
var _cabin_strip_mat: StandardMaterial3D

var _mirror_vp_l: SubViewport
var _mirror_vp_r: SubViewport
var _mirror_cam_l: Camera3D
var _mirror_cam_r: Camera3D
var _mirror_mount_l: Node3D
var _mirror_mount_r: Node3D

var _headlights: Array[SpotLight3D] = []
var _headlight_mats: Array[StandardMaterial3D] = []
var _left_ind_mats: Array[StandardMaterial3D] = []
var _right_ind_mats: Array[StandardMaterial3D] = []
var _brake_mats: Array[StandardMaterial3D] = []
var _smoke_particles: CPUParticles3D
var _spark_particles: CPUParticles3D

var _pitch_deg: float = 0.0
var _roll_deg: float = 0.0
var _prev_forward_vel: float = 0.0
var _ind_timer: float = 0.0
var _ind_blink_on: bool = false
var _air_brake_cooldown: float = 0.0
var _crash_cooldown: float = 0.0
var _bump_cooldown: float = 0.0
var _was_moving_fast: bool = false

func _ready() -> void:
	mass = 1350.0
	linear_damp = 0.05
	angular_damp = 0.50
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0.0, 0.42, 0.0)
	contact_monitor = true
	max_contacts_reported = 6
	body_entered.connect(_on_body_entered)

	_body_rig = Node3D.new()
	_body_rig.name = "BodyRig"
	add_child(_body_rig)

	_seats_root = Node3D.new()
	_seats_root.name = "SeatsRoot"
	_body_rig.add_child(_seats_root)

	_setup_collision()
	_setup_wheels()
	_setup_seat_anchors()
	_setup_mirror_viewports()
	_build_bus_model(GameState.bus_type_index)
	_setup_effects()
	_setup_camera()
	_snap_camera_immediately()

	GameState.bus_type_changed.connect(_on_bus_type_changed)

func _setup_collision() -> void:
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.44, 2.58, 10.2)
	col.shape = box
	col.position = Vector3(0.0, 1.98, 0.0)
	add_child(col)

func _setup_wheels() -> void:
	var wheel_specs: Array = [
		{"name": "FL", "pos": Vector3(1.12, 0.72, 3.05), "steer": true, "drive": false},
		{"name": "FR", "pos": Vector3(-1.12, 0.72, 3.05), "steer": true, "drive": false},
		{"name": "RL", "pos": Vector3(1.12, 0.72, -3.05), "steer": false, "drive": true},
		{"name": "RR", "pos": Vector3(-1.12, 0.72, -3.05), "steer": false, "drive": true}
	]
	for spec in wheel_specs:
		var w := VehicleWheel3D.new()
		w.name = "Wheel_" + String(spec["name"])
		w.position = spec["pos"]
		w.use_as_steering = bool(spec["steer"])
		w.use_as_traction = bool(spec["drive"])
		w.wheel_radius = 0.52
		w.wheel_rest_length = 0.28
		w.suspension_travel = 0.28
		w.suspension_stiffness = 44.0
		w.suspension_max_force = 22000.0
		w.damping_compression = 3.0
		w.damping_relaxation = 4.0
		w.wheel_friction_slip = 3.5
		w.wheel_roll_influence = 0.14
		add_child(w)
		_build_wheel_mesh(w, String(spec["name"]).ends_with("L"))

func _build_wheel_mesh(wheel_node: VehicleWheel3D, is_left: bool) -> void:
	var tire_mat := _mat(Color(0.09, 0.09, 0.11), 0.88, 0.05)
	var rim_mat := _mat(Color(0.80, 0.83, 0.88), 0.24, 0.78)
	var hub_mat := _mat(Color(0.22, 0.25, 0.30), 0.4, 0.6)

	var tire := MeshInstance3D.new()
	var tcy := CylinderMesh.new()
	tcy.top_radius = 0.52
	tcy.bottom_radius = 0.52
	tcy.height = 0.30
	tcy.radial_segments = 20
	tire.mesh = tcy
	tire.material_override = tire_mat
	tire.rotation_degrees.z = 90.0
	wheel_node.add_child(tire)

	var rim := MeshInstance3D.new()
	var rcy := CylinderMesh.new()
	rcy.top_radius = 0.30
	rcy.bottom_radius = 0.30
	rcy.height = 0.32
	rcy.radial_segments = 16
	rim.mesh = rcy
	rim.material_override = rim_mat
	rim.rotation_degrees.z = 90.0
	wheel_node.add_child(rim)

	var side_sign: float = 1.0 if is_left else -1.0
	var hub := MeshInstance3D.new()
	var hcy := CylinderMesh.new()
	hcy.top_radius = 0.11
	hcy.bottom_radius = 0.13
	hcy.height = 0.08
	hcy.radial_segments = 12
	hub.mesh = hcy
	hub.material_override = hub_mat
	hub.rotation_degrees.z = 90.0
	hub.position = Vector3(side_sign * 0.15, 0.0, 0.0)
	wheel_node.add_child(hub)

	# Visual spokes so tyre spinning is clearly visible at any speed
	for angle_deg in [0.0, 60.0, 120.0]:
		var spoke := MeshInstance3D.new()
		var sbm := BoxMesh.new()
		sbm.size = Vector3(0.33, 0.04, 0.44)
		spoke.mesh = sbm
		spoke.material_override = hub_mat
		spoke.rotation_degrees.x = angle_deg
		wheel_node.add_child(spoke)

func _setup_seat_anchors() -> void:
	_seat_anchors.clear()
	_seat_occupants.clear()
	# 5 rows x 4 seats = 20 seats inside the cabin (2 left +X, 2 right -X)
	var row_zs: Array[float] = [2.15, 0.85, -0.45, -1.75, -3.05]
	var seat_xs: Array[float] = [0.92, 0.46, -0.46, -0.92]
	var idx: int = 0
	for rz in row_zs:
		for sx in seat_xs:
			var anchor := Node3D.new()
			anchor.name = "SeatAnchor_%d" % idx
			anchor.position = Vector3(sx, 1.32, rz)
			_seats_root.add_child(anchor)
			_seat_anchors.append(anchor)
			_seat_occupants.append(null)
			idx += 1

func _setup_mirror_viewports() -> void:
	_mirror_vp_l = SubViewport.new()
	_mirror_vp_l.size = Vector2i(144, 108)
	_mirror_vp_l.transparent_bg = false
	_mirror_vp_l.msaa_3d = Viewport.MSAA_DISABLED
	_mirror_vp_l.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_mirror_vp_l)

	_mirror_cam_l = Camera3D.new()
	_mirror_cam_l.fov = 52.0
	_mirror_cam_l.far = 150.0
	_mirror_vp_l.add_child(_mirror_cam_l)

	_mirror_vp_r = SubViewport.new()
	_mirror_vp_r.size = Vector2i(144, 108)
	_mirror_vp_r.transparent_bg = false
	_mirror_vp_r.msaa_3d = Viewport.MSAA_DISABLED
	_mirror_vp_r.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_mirror_vp_r)

	_mirror_cam_r = Camera3D.new()
	_mirror_cam_r.fov = 52.0
	_mirror_cam_r.far = 150.0
	_mirror_vp_r.add_child(_mirror_cam_r)

func _on_bus_type_changed(bus_idx: int) -> void:
	_build_bus_model(bus_idx)

func _build_bus_model(bus_idx: int) -> void:
	if _bus_shell != null and is_instance_valid(_bus_shell):
		_bus_shell.queue_free()

	_headlights.clear()
	_headlight_mats.clear()
	_left_ind_mats.clear()
	_right_ind_mats.clear()
	_brake_mats.clear()

	_bus_shell = Node3D.new()
	_bus_shell.name = "BusShell"
	_body_rig.add_child(_bus_shell)

	# 4 Distinct Indian Bus Liveries & Profiles
	var primary_col := Color(0.92, 0.38, 0.08)   # MP Roadways Saffron-Orange
	var secondary_col := Color(0.96, 0.93, 0.84) # Warm Cream
	var accent_col := Color(0.14, 0.28, 0.56)    # Navy Stripe
	var seat_col := Color(0.16, 0.34, 0.62)
	var dest_txt := "MP ROADWAYS • BHOPAL"
	var has_carrier: bool = true
	var has_ac_pod: bool = false
	var roof_h: float = 3.16

	match bus_idx:
		1: # Deluxe AC Volvo Coach
			primary_col = Color(0.94, 0.96, 0.98)
			secondary_col = Color(0.08, 0.34, 0.72)
			accent_col = Color(0.95, 0.72, 0.14)
			seat_col = Color(0.14, 0.22, 0.42)
			dest_txt = "DELUXE AC VOLVO • BHOPAL"
			has_carrier = false
			has_ac_pod = true
			roof_h = 3.24
		2: # Bhopal City Mini-Bus
			primary_col = Color(0.10, 0.56, 0.30)
			secondary_col = Color(0.95, 0.96, 0.94)
			accent_col = Color(0.96, 0.76, 0.12)
			seat_col = Color(0.82, 0.36, 0.12)
			dest_txt = "BHOPAL CITY EXPRESS"
			has_carrier = false
			has_ac_pod = false
			roof_h = 3.08
		3: # Highway Sleeper Bus
			primary_col = Color(0.68, 0.10, 0.14)
			secondary_col = Color(0.92, 0.86, 0.72)
			accent_col = Color(0.96, 0.76, 0.18)
			seat_col = Color(0.46, 0.12, 0.18)
			dest_txt = "ROYAL SLEEPER • BHOPAL"
			has_carrier = false
			has_ac_pod = true
			roof_h = 3.36

	var paint_mat := _mat(primary_col, 0.26, 0.28)
	var sec_mat := _mat(secondary_col, 0.32, 0.15)
	var accent_mat := _mat(accent_col, 0.30, 0.35)
	var dark_metal := _mat(Color(0.14, 0.16, 0.19), 0.55, 0.45)
	var chrome_mat := _mat(Color(0.84, 0.88, 0.92), 0.16, 0.88)
	var floor_mat := _mat(Color(0.20, 0.22, 0.25), 0.88, 0.05)
	var aisle_mat := _mat(Color(0.32, 0.22, 0.18), 0.85, 0.05)
	var ceiling_mat := _mat(Color(0.86, 0.88, 0.90), 0.75, 0.05)
	var seat_mat := _mat(seat_col, 0.78, 0.04)

	# Transparent Reflective Glass (clearly see seats & passengers inside!)
	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.16, 0.34, 0.48, 0.28)
	glass_mat.roughness = 0.06
	glass_mat.metallic = 0.42
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	# --- 1. FLOOR, CHASSIS UNDERBODY & ENTRY STEPS ---
	_box(_bus_shell, Vector3(2.38, 0.16, 10.1), Vector3(0.0, 0.88, 0.0), floor_mat)
	_box(_bus_shell, Vector3(0.54, 0.02, 8.6), Vector3(0.0, 0.97, -0.2), aisle_mat)
	# Entry stairwell cutout visual (2 steps on front-left +X)
	_box(_bus_shell, Vector3(0.55, 0.08, 1.12), Vector3(0.95, 0.52, 3.82), dark_metal)
	_box(_bus_shell, Vector3(0.45, 0.08, 1.12), Vector3(0.86, 0.70, 3.82), dark_metal)

	# --- 2. LOWER BODY SIDE SKIRTS WITH REAL WHEEL-ARCH GAPS ---
	# Right side (-X) solid lower skirt split around wheels (z = +3.05, -3.05)
	_build_side_skirts(_bus_shell, -1.21, paint_mat, sec_mat, accent_mat, dark_metal, false)
	# Left side (+X) lower skirt with open doorway gap at z = 3.25..4.35
	_build_side_skirts(_bus_shell, 1.21, paint_mat, sec_mat, accent_mat, dark_metal, true)

	# --- 3. WINDOW PILLARS & TRANSPARENT SIDE WINDOWS ---
	var window_h: float = roof_h - 1.72
	var window_y: float = 1.62 + window_h * 0.5
	var pillar_zs: Array[float] = [4.65, 3.22, 1.85, 0.45, -0.95, -2.35, -3.75, -5.04]
	for side_x in [-1.21, 1.21]:
		for pz in pillar_zs:
			_box(_bus_shell, Vector3(0.09, window_h + 0.10, 0.14), Vector3(side_x, window_y, pz), sec_mat)
		# Upper roof rail above windows
		_box(_bus_shell, Vector3(0.11, 0.22, 10.15), Vector3(side_x, roof_h - 0.11, -0.02), paint_mat)

	# Right Side (-X) continuous transparent glass along all bays
	_box(_bus_shell, Vector3(0.03, window_h, 9.65), Vector3(-1.21, window_y, -0.20), glass_mat)
	# Left Side (+X) transparent glass behind the front doorway (z = 3.22 down to -5.04)
	_box(_bus_shell, Vector3(0.03, window_h, 8.20), Vector3(1.21, window_y, -0.92), glass_mat)
	# Small window ahead of doorway on left
	_box(_bus_shell, Vector3(0.03, window_h, 0.36), Vector3(1.21, window_y, 4.82), glass_mat)

	# --- 4. SCULPTED AERODYNAMIC FRONT FASCIA & SLOPED WINDSHIELD ---
	# Lower front nose panel
	_box(_bus_shell, Vector3(2.42, 0.96, 0.18), Vector3(0.0, 1.14, 5.04), paint_mat)
	_box(_bus_shell, Vector3(2.44, 0.22, 0.20), Vector3(0.0, 1.48, 5.05), sec_mat)
	# Front heavy bumper + chrome trim + license plate
	_box(_bus_shell, Vector3(2.50, 0.32, 0.28), Vector3(0.0, 0.58, 5.14), dark_metal)
	_box(_bus_shell, Vector3(2.20, 0.06, 0.06), Vector3(0.0, 0.62, 5.28), chrome_mat)

	var plate_lbl := Label3D.new()
	plate_lbl.text = "MP 04 PA 2026"
	plate_lbl.font_size = 24
	plate_lbl.modulate = Color(0.08, 0.08, 0.10)
	plate_lbl.position = Vector3(0.0, 0.58, 5.30)
	_bus_shell.add_child(plate_lbl)
	_box(_bus_shell, Vector3(0.76, 0.18, 0.03), Vector3(0.0, 0.58, 5.28), _mat(Color(0.96, 0.80, 0.12), 0.4))

	# Front radiator grille slats
	_box(_bus_shell, Vector3(1.18, 0.44, 0.08), Vector3(0.0, 1.02, 5.13), dark_metal)
	for gy in [0.90, 1.02, 1.14]:
		_box(_bus_shell, Vector3(1.10, 0.035, 0.05), Vector3(0.0, gy, 5.17), chrome_mat)

	# Sloped Front Windshield (angled back 11 degrees so bus looks sleek!)
	var ws_h: float = roof_h - 1.92
	var ws_y: float = 1.64 + ws_h * 0.5
	var ws := _box(_bus_shell, Vector3(2.26, ws_h, 0.04), Vector3(0.0, ws_y, 4.98), glass_mat)
	ws.rotation_degrees.x = -11.0
	# Center windshield pillar & side A-pillars
	var mid_p := _box(_bus_shell, Vector3(0.08, ws_h + 0.05, 0.09), Vector3(0.0, ws_y, 4.99), dark_metal)
	mid_p.rotation_degrees.x = -11.0
	for sx in [-1.18, 1.18]:
		var ap := _box(_bus_shell, Vector3(0.14, ws_h + 0.12, 0.16), Vector3(sx, ws_y, 4.97), paint_mat)
		ap.rotation_degrees.x = -11.0

	# Upper Front Brow & Glowing Destination LED Board
	_box(_bus_shell, Vector3(2.38, 0.44, 0.34), Vector3(0.0, roof_h - 0.18, 4.86), paint_mat)
	_box(_bus_shell, Vector3(1.55, 0.24, 0.08), Vector3(0.0, roof_h - 0.20, 5.04), dark_metal)
	var dest_lbl := Label3D.new()
	dest_lbl.text = dest_txt
	dest_lbl.font_size = 24
	dest_lbl.outline_size = 4
	dest_lbl.modulate = Color(1.0, 0.78, 0.16)
	dest_lbl.position = Vector3(0.0, roof_h - 0.20, 5.10)
	_bus_shell.add_child(dest_lbl)

	# --- 5. ANIMATED WINDSHIELD WIPERS ---
	_wiper_left = Node3D.new()
	_wiper_left.position = Vector3(0.55, 1.64, 5.10)
	_bus_shell.add_child(_wiper_left)
	_box(_wiper_left, Vector3(0.035, 0.74, 0.035), Vector3(0.0, 0.36, 0.0), dark_metal)

	_wiper_right = Node3D.new()
	_wiper_right.position = Vector3(-0.55, 1.64, 5.10)
	_bus_shell.add_child(_wiper_right)
	_box(_wiper_right, Vector3(0.035, 0.74, 0.035), Vector3(0.0, 0.36, 0.0), dark_metal)

	# --- 6. REAR WALL, BACK GLASS, BUMPER & LADDER ---
	_box(_bus_shell, Vector3(2.44, 1.24, 0.18), Vector3(0.0, 1.18, -5.06), paint_mat)
	_box(_bus_shell, Vector3(2.46, 0.22, 0.20), Vector3(0.0, 1.52, -5.07), sec_mat)
	_box(_bus_shell, Vector3(2.06, window_h - 0.12, 0.04), Vector3(0.0, window_y, -5.06), glass_mat)
	_box(_bus_shell, Vector3(2.44, 0.38, 0.18), Vector3(0.0, roof_h - 0.16, -5.05), paint_mat)
	_box(_bus_shell, Vector3(2.48, 0.28, 0.24), Vector3(0.0, 0.56, -5.14), dark_metal)

	var rear_lbl := Label3D.new()
	rear_lbl.text = "HORN OK PLEASE"
	rear_lbl.font_size = 28
	rear_lbl.outline_size = 6
	rear_lbl.modulate = Color(1.0, 0.86, 0.18)
	rear_lbl.position = Vector3(0.0, 1.22, -5.18)
	rear_lbl.rotation_degrees.y = 180.0
	_bus_shell.add_child(rear_lbl)

	# --- 7. CURVED BEVELED ROOF, AC POD / CARRIER & CABIN LIGHT ---
	_box(_bus_shell, Vector3(2.04, 0.12, 9.88), Vector3(0.0, roof_h + 0.04, -0.06), sec_mat)
	_box(_bus_shell, Vector3(2.26, 0.05, 9.75), Vector3(0.0, roof_h - 0.04, -0.06), ceiling_mat)
	for sx in [-1.08, 1.08]:
		var bevel := _box(_bus_shell, Vector3(0.32, 0.10, 9.88), Vector3(sx, roof_h - 0.02, -0.06), paint_mat)
		bevel.rotation_degrees.z = -24.0 if sx > 0.0 else 24.0

	if has_carrier:
		# Classic Indian Roadways Roof Luggage Rack & Rear Ladder
		_box(_bus_shell, Vector3(1.85, 0.06, 6.2), Vector3(0.0, roof_h + 0.18, -1.2), dark_metal)
		for rx in [-0.92, 0.92]:
			_box(_bus_shell, Vector3(0.05, 0.22, 6.2), Vector3(rx, roof_h + 0.28, -1.2), chrome_mat)
		for rz in [-4.2, -1.2, 1.8]:
			_box(_bus_shell, Vector3(1.86, 0.22, 0.05), Vector3(0.0, roof_h + 0.28, rz), chrome_mat)
		# Rear Ladder
		for lx in [0.55, 0.95]:
			_box(_bus_shell, Vector3(0.04, 2.55, 0.04), Vector3(lx, 2.02, -5.22), dark_metal)
		for ly in [1.0, 1.45, 1.90, 2.35, 2.80]:
			_box(_bus_shell, Vector3(0.42, 0.035, 0.04), Vector3(0.75, ly, -5.22), dark_metal)

	if has_ac_pod:
		# Aerodynamic White Rooftop AC Unit
		_box(_bus_shell, Vector3(1.42, 0.30, 3.60), Vector3(0.0, roof_h + 0.24, -0.4), sec_mat)
		_box(_bus_shell, Vector3(1.26, 0.12, 3.10), Vector3(0.0, roof_h + 0.42, -0.4), dark_metal)

	# Interior Cabin LED Strip + OmniLight
	_cabin_strip_mat = StandardMaterial3D.new()
	_cabin_strip_mat.albedo_color = Color(0.90, 0.92, 0.95)
	_cabin_strip_mat.emission = Color(1.0, 0.94, 0.78)
	_cabin_strip_mat.emission_enabled = GameState.cabin_light_on
	_box(_bus_shell, Vector3(0.18, 0.04, 7.6), Vector3(0.0, roof_h - 0.08, -0.4), _cabin_strip_mat)

	_cabin_light = OmniLight3D.new()
	_cabin_light.position = Vector3(0.0, roof_h - 0.26, 0.4)
	_cabin_light.light_color = Color(1.0, 0.92, 0.76)
	_cabin_light.light_energy = 1.6
	_cabin_light.omni_range = 8.5
	_cabin_light.visible = GameState.cabin_light_on
	_bus_shell.add_child(_cabin_light)

	# --- 8. SMOOTH ANIMATED FOLDING/SLIDING PASSENGER DOOR (+X, z = 3.25..4.35) ---
	_door_leaf_front = Node3D.new()
	_door_leaf_front.position = Vector3(1.20, 0.48, 4.10)
	_bus_shell.add_child(_door_leaf_front)
	_box(_door_leaf_front, Vector3(0.06, 1.15, 0.52), Vector3(0.0, 0.58, 0.0), paint_mat)
	_box(_door_leaf_front, Vector3(0.04, 1.15, 0.44), Vector3(0.0, 1.72, 0.0), glass_mat)
	_box(_door_leaf_front, Vector3(0.06, 0.08, 0.52), Vector3(0.0, 2.30, 0.0), dark_metal)

	_door_leaf_back = Node3D.new()
	_door_leaf_back.position = Vector3(1.20, 0.48, 3.54)
	_bus_shell.add_child(_door_leaf_back)
	_box(_door_leaf_back, Vector3(0.06, 1.15, 0.52), Vector3(0.0, 0.58, 0.0), paint_mat)
	_box(_door_leaf_back, Vector3(0.04, 1.15, 0.44), Vector3(0.0, 1.72, 0.0), glass_mat)
	_box(_door_leaf_back, Vector3(0.06, 0.08, 0.52), Vector3(0.0, 2.30, 0.0), dark_metal)

	# --- 9. INTERIOR 20 PASSENGER SEATS + DRIVER CABIN + DASHBOARD ---
	for anchor in _seat_anchors:
		var sp: Vector3 = anchor.position
		# Seat frame + cushion + backrest + chrome grab bar
		_box(_bus_shell, Vector3(0.40, 0.34, 0.42), Vector3(sp.x, 1.14, sp.z), dark_metal)
		_box(_bus_shell, Vector3(0.42, 0.11, 0.46), Vector3(sp.x, 1.32, sp.z), seat_mat)
		var back := _box(_bus_shell, Vector3(0.42, 0.62, 0.10), Vector3(sp.x, 1.66, sp.z - 0.21), seat_mat)
		back.rotation_degrees.x = -10.0
		_box(_bus_shell, Vector3(0.40, 0.04, 0.04), Vector3(sp.x, 2.00, sp.z - 0.26), chrome_mat)

	# Driver Cabin on Right Side (-X, z = 3.8..4.8)
	_box(_bus_shell, Vector3(2.24, 0.55, 0.58), Vector3(0.0, 1.48, 4.68), dark_metal)
	# Instrument cluster hood + live 3D speedometer
	_box(_bus_shell, Vector3(0.68, 0.24, 0.32), Vector3(-0.68, 1.82, 4.62), _mat(Color(0.07, 0.09, 0.12), 0.4))
	_dash_speed_lbl = Label3D.new()
	_dash_speed_lbl.text = "00 km/h  [D]"
	_dash_speed_lbl.font_size = 20
	_dash_speed_lbl.modulate = Color(0.28, 0.96, 0.52)
	_dash_speed_lbl.position = Vector3(-0.68, 1.83, 4.44)
	_dash_speed_lbl.rotation_degrees = Vector3(-18.0, 180.0, 0.0)
	_bus_shell.add_child(_dash_speed_lbl)

	# Driver Seat
	_box(_bus_shell, Vector3(0.50, 0.44, 0.48), Vector3(-0.68, 1.24, 3.82), dark_metal)
	_box(_bus_shell, Vector3(0.52, 0.68, 0.12), Vector3(-0.68, 1.72, 3.58), seat_mat)

	# Steering Column & 3D Rotating Steering Wheel
	var col_rod := _cyl(_bus_shell, 0.04, 0.04, 0.62, Vector3(-0.68, 1.66, 4.38), dark_metal)
	col_rod.rotation_degrees.x = 52.0

	_steering_wheel_3d = Node3D.new()
	_steering_wheel_3d.position = Vector3(-0.68, 1.86, 4.22)
	_steering_wheel_3d.rotation_degrees.x = -38.0
	_bus_shell.add_child(_steering_wheel_3d)
	_build_3d_steering_wheel(_steering_wheel_3d, dark_metal, accent_mat)

	# --- 10. LIVE LEFT & RIGHT SIDE MIRRORS ---
	_build_side_mirror(_bus_shell, true, dark_metal, _mirror_vp_l)
	_build_side_mirror(_bus_shell, false, dark_metal, _mirror_vp_r)

	# --- 11. HEADLIGHTS, INDICATORS & BRAKE LIGHTS ---
	_setup_bus_lights(_bus_shell)

func _build_side_skirts(parent: Node3D, x_pos: float, paint_mat: StandardMaterial3D, sec_mat: StandardMaterial3D, accent_mat: StandardMaterial3D, dark_metal: StandardMaterial3D, has_door: bool) -> void:
	# Segment spans avoiding wheel wells (wheels at z = +3.05 and z = -3.05, radius 0.52 + clearance 0.16)
	var segments: Array = []
	if has_door:
		# Front nose before door (4.40..5.05), mid body (-2.32..2.32), rear overhang (-5.05..-3.78)
		segments = [[4.40, 5.05], [-2.32, 2.32], [-5.05, -3.78]]
	else:
		segments = [[3.78, 5.05], [-2.32, 2.32], [-5.05, -3.78]]

	for seg in segments:
		var z0: float = float(seg[0])
		var z1: float = float(seg[1])
		var length: float = z1 - z0
		var zc: float = (z0 + z1) * 0.5
		_box(parent, Vector3(0.09, 1.12, length), Vector3(x_pos, 1.06, zc), paint_mat)
		_box(parent, Vector3(0.11, 0.18, length), Vector3(x_pos, 1.44, zc), sec_mat)
		_box(parent, Vector3(0.11, 0.10, length), Vector3(x_pos, 0.90, zc), accent_mat)

	# Upper fender arches above the wheel wells so tyres rotate inside real cutouts
	var wheel_zs: Array[float] = [-3.05]
	if not has_door:
		wheel_zs.append(3.05)
	else:
		# Thin arch above front-left wheel just behind/below the doorway edge
		_box(parent, Vector3(0.09, 0.42, 0.92), Vector3(x_pos, 1.41, 2.78), paint_mat)
		_box(parent, Vector3(0.12, 0.08, 1.48), Vector3(x_pos, 1.18, 3.05), dark_metal)

	for wz in wheel_zs:
		_box(parent, Vector3(0.09, 0.44, 1.46), Vector3(x_pos, 1.40, wz), paint_mat)
		_box(parent, Vector3(0.12, 0.08, 1.50), Vector3(x_pos, 1.18, wz), dark_metal)

func _build_3d_steering_wheel(pivot: Node3D, rim_mat: StandardMaterial3D, center_mat: StandardMaterial3D) -> void:
	# 12-segment octagon ring + 3 spokes + center horn hub
	var radius: float = 0.24
	for i in range(12):
		var a: float = (float(i) / 12.0) * TAU
		var seg := _box(pivot, Vector3(0.032, 0.13, 0.032), Vector3(cos(a) * radius, sin(a) * radius, 0.0), rim_mat)
		seg.rotation.z = a
	for deg in [0.0, 120.0, 240.0]:
		var rad: float = deg_to_rad(deg + 90.0)
		var sp := _box(pivot, Vector3(0.032, radius, 0.026), Vector3(cos(rad) * radius * 0.5, sin(rad) * radius * 0.5, 0.0), rim_mat)
		sp.rotation.z = rad - PI * 0.5
	var hub := _cyl(pivot, 0.065, 0.065, 0.05, Vector3.ZERO, center_mat)
	hub.rotation_degrees.x = 90.0

func _build_side_mirror(parent: Node3D, is_left: bool, frame_mat: StandardMaterial3D, vp: SubViewport) -> void:
	var sx: float = 1.0 if is_left else -1.0
	var mount := Node3D.new()
	mount.position = Vector3(sx * 1.42, 2.18, 4.72)
	parent.add_child(mount)

	if is_left:
		_mirror_mount_l = mount
	else:
		_mirror_mount_r = mount

	# Support arm connecting mirror to front pillar
	_box(parent, Vector3(0.30, 0.04, 0.04), Vector3(sx * 1.30, 2.38, 4.74), frame_mat)
	_box(parent, Vector3(0.28, 0.04, 0.04), Vector3(sx * 1.29, 2.02, 4.74), frame_mat)

	# Mirror housing angled inward toward driver (-X, z = 3.85)
	var head := Node3D.new()
	head.rotation_degrees.y = -24.0 if is_left else 16.0
	mount.add_child(head)

	_box(head, Vector3(0.24, 0.44, 0.06), Vector3.ZERO, frame_mat)

	# Reflective live camera quad facing backward (-Z toward driver)
	var mirror_quad := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.20, 0.39)
	mirror_quad.mesh = qm
	mirror_quad.position = Vector3(0.0, 0.0, -0.035)
	mirror_quad.rotation_degrees.y = 180.0

	var mmat := StandardMaterial3D.new()
	mmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mmat.albedo_texture = vp.get_texture()
	# Flip horizontally like a real rear-view mirror
	mmat.uv1_scale = Vector3(-1.0, 1.0, 1.0)
	mmat.uv1_offset = Vector3(1.0, 0.0, 0.0)
	mirror_quad.material_override = mmat
	head.add_child(mirror_quad)

func _setup_bus_lights(parent: Node3D) -> void:
	for x_pos in [0.92, -0.92]:
		var spot := SpotLight3D.new()
		spot.position = Vector3(x_pos, 0.96, 5.16)
		spot.rotation_degrees = Vector3(-8.0, 180.0, 0.0)
		spot.light_color = Color(1.0, 0.95, 0.82)
		spot.light_energy = 6.0
		spot.spot_range = 58.0
		spot.spot_angle = 40.0
		spot.visible = GameState.headlights_on
		parent.add_child(spot)
		_headlights.append(spot)

		var hmat := StandardMaterial3D.new()
		hmat.albedo_color = Color(0.95, 0.96, 0.88)
		hmat.emission = Color(1.0, 0.96, 0.78)
		hmat.emission_energy_multiplier = 2.0
		hmat.emission_enabled = GameState.headlights_on
		_headlight_mats.append(hmat)
		_box(parent, Vector3(0.32, 0.18, 0.06), Vector3(x_pos, 0.96, 5.15), hmat)

	for z_pos in [5.15, -5.16]:
		var l_mat := StandardMaterial3D.new()
		l_mat.albedo_color = Color(0.65, 0.38, 0.05)
		l_mat.emission = Color(1.0, 0.68, 0.05)
		l_mat.emission_energy_multiplier = 2.2
		l_mat.emission_enabled = false
		_left_ind_mats.append(l_mat)
		_box(parent, Vector3(0.22, 0.14, 0.06), Vector3(1.08, 1.14, z_pos), l_mat)

		var r_mat := StandardMaterial3D.new()
		r_mat.albedo_color = Color(0.65, 0.38, 0.05)
		r_mat.emission = Color(1.0, 0.68, 0.05)
		r_mat.emission_energy_multiplier = 2.2
		r_mat.emission_enabled = false
		_right_ind_mats.append(r_mat)
		_box(parent, Vector3(0.22, 0.14, 0.06), Vector3(-1.08, 1.14, z_pos), r_mat)

	for x_pos in [0.92, -0.92]:
		var b_mat := StandardMaterial3D.new()
		b_mat.albedo_color = Color(0.55, 0.06, 0.06)
		b_mat.emission = Color(1.0, 0.10, 0.08)
		b_mat.emission_energy_multiplier = 2.4
		b_mat.emission_enabled = false
		_brake_mats.append(b_mat)
		_box(parent, Vector3(0.30, 0.22, 0.06), Vector3(x_pos, 0.96, -5.16), b_mat)

func _setup_effects() -> void:
	# Damage engine smoke
	_smoke_particles = CPUParticles3D.new()
	_smoke_particles.position = Vector3(0.0, 1.45, 4.9)
	_smoke_particles.emitting = false
	_smoke_particles.amount = 16
	_smoke_particles.lifetime = 1.4
	_smoke_particles.direction = Vector3(0.0, 1.0, 0.0)
	_smoke_particles.spread = 28.0
	_smoke_particles.gravity = Vector3(0.0, 1.6, 0.0)
	_smoke_particles.initial_velocity_min = 0.8
	_smoke_particles.initial_velocity_max = 1.9
	var sm_mesh := SphereMesh.new()
	sm_mesh.radius = 0.28
	sm_mesh.height = 0.56
	var sm_mat := StandardMaterial3D.new()
	sm_mat.albedo_color = Color(0.18, 0.18, 0.20, 0.62)
	sm_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm_mesh.material = sm_mat
	_smoke_particles.mesh = sm_mesh
	_body_rig.add_child(_smoke_particles)

	# Collision sparks burst
	_spark_particles = CPUParticles3D.new()
	_spark_particles.position = Vector3(0.0, 1.0, 4.8)
	_spark_particles.one_shot = true
	_spark_particles.explosiveness = 0.92
	_spark_particles.emitting = false
	_spark_particles.amount = 24
	_spark_particles.lifetime = 0.55
	_spark_particles.direction = Vector3(0.0, 0.6, -0.4)
	_spark_particles.spread = 85.0
	_spark_particles.gravity = Vector3(0.0, -9.8, 0.0)
	_spark_particles.initial_velocity_min = 3.5
	_spark_particles.initial_velocity_max = 8.5
	var sp_mesh := BoxMesh.new()
	sp_mesh.size = Vector3(0.08, 0.08, 0.18)
	var sp_mat := StandardMaterial3D.new()
	sp_mat.albedo_color = Color(1.0, 0.82, 0.20)
	sp_mat.emission = Color(1.0, 0.65, 0.10)
	sp_mat.emission_enabled = true
	sp_mat.emission_energy_multiplier = 3.0
	sp_mesh.material = sp_mat
	_spark_particles.mesh = sp_mesh
	_body_rig.add_child(_spark_particles)

func _setup_camera() -> void:
	_camera = Camera3D.new()
	_camera.top_level = true
	_camera.current = true
	_camera.fov = 66.0
	_camera.far = 520.0
	add_child(_camera)

func _snap_camera_immediately() -> void:
	if _camera == null:
		return
	var desired_pos: Vector3 = global_position - global_transform.basis.z * 14.2 + Vector3(0.0, 5.4, 0.0)
	_camera.global_position = desired_pos
	var look_target: Vector3 = global_position + global_transform.basis.z * 6.0 + Vector3(0.0, 2.2, 0.0)
	_camera.look_at(look_target, Vector3.UP)

# --- MAIN PHYSICS & ANIMATION LOOP ---

func _physics_process(delta: float) -> void:
	_air_brake_cooldown = maxf(0.0, _air_brake_cooldown - delta)
	_crash_cooldown = maxf(0.0, _crash_cooldown - delta)
	_bump_cooldown = maxf(0.0, _bump_cooldown - delta)
	_cam_shake = maxf(0.0, _cam_shake - delta * 2.8)

	var kb_steer: float = Input.get_axis("ui_right", "ui_left")
	var kb_accel: float = 1.0 if Input.is_action_pressed("ui_up") else 0.0
	var kb_brake: float = 1.0 if Input.is_action_pressed("ui_down") else 0.0

	var final_steer: float = clampf(steer_input + kb_steer, -1.0, 1.0)
	var final_accel: float = clampf(throttle_input + kb_accel, 0.0, 1.0)
	var final_brake: float = clampf(brake_input + kb_brake, 0.0, 1.0)

	var forward_vel: float = linear_velocity.dot(global_transform.basis.z)
	var speed_kmh: float = absf(linear_velocity.length()) * 3.6
	GameState.speed_kmh = speed_kmh
	GameState.update_route_distance(global_position.z)

	if speed_kmh > 22.0:
		_was_moving_fast = true

	var speed_factor: float = clampf(1.0 - (speed_kmh / 128.0), 0.30, 1.0)
	steering = lerpf(steering, final_steer * MAX_STEER_ANGLE * speed_factor, clampf(delta * 5.8, 0.0, 1.0))

	var damage_mult: float = 1.0 if GameState.health > 35.0 else 0.72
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
				var torque_curve: float = lerpf(1.24, 0.70, clampf(speed_kmh / top_spd, 0.0, 1.0))
				engine_force = MAX_ENGINE_FORCE * torque_curve * final_accel * damage_mult
			else:
				engine_force = 0.0
		GameState.consume_fuel(delta * (0.11 + speed_kmh * 0.0034) * final_accel)
	else:
		engine_force = 0.0

	# Progressive Heavy Braking (at 80 km/h it decelerates realistically with nose dive)
	if final_brake > 0.05 or locked_by_activity:
		if not reverse_gear and forward_vel < 0.7 and final_brake > 0.65 and can_drive:
			brake = 0.0
			engine_force = -REVERSE_ENGINE_FORCE * 0.75
		else:
			var speed_brake_scale: float = lerpf(1.0, 0.58, clampf(speed_kmh / 85.0, 0.0, 1.0))
			var brake_amt: float = maxf(final_brake, 1.0 if locked_by_activity else 0.0)
			brake = MAX_BRAKE_FORCE * brake_amt * speed_brake_scale
			if _was_moving_fast and speed_kmh < 9.0 and _air_brake_cooldown <= 0.0:
				SoundManager.play_sfx("air_brake", -3.0)
				_air_brake_cooldown = 2.0
				_was_moving_fast = false
	else:
		brake = 10.0 if speed_kmh < 0.9 and final_accel < 0.05 else 0.0

	# Heavy Suspension Pitch (Nose Dive on Brake) & Roll (Tilt on Turn)
	var accel_long: float = clampf((forward_vel - _prev_forward_vel) / maxf(delta, 0.001), -12.0, 12.0)
	_prev_forward_vel = forward_vel

	var target_pitch: float = 0.0
	if final_brake > 0.1 and forward_vel > 1.5:
		target_pitch = clampf(final_brake * clampf(speed_kmh / 45.0, 0.35, 1.0) * 2.8, 0.0, 3.2)
	elif final_accel > 0.1 and can_drive:
		target_pitch = -clampf(final_accel * 1.45, 0.0, 1.6)
	else:
		target_pitch = clampf(-accel_long * 0.18, -1.5, 2.2)

	var lateral_factor: float = clampf(speed_kmh / 48.0, 0.0, 1.2)
	var target_roll: float = clampf(steering * 8.2 * lateral_factor, -4.2, 4.2)

	_pitch_deg = lerpf(_pitch_deg, target_pitch, clampf(delta * 5.2, 0.0, 1.0))
	_roll_deg = lerpf(_roll_deg, target_roll, clampf(delta * 5.0, 0.0, 1.0))
	_body_rig.rotation_degrees = Vector3(_pitch_deg, 0.0, _roll_deg)

	# Smooth Animated Door Open/Close
	var target_door: float = 1.0 if GameState.door_open else 0.0
	_door_open_amount = lerpf(_door_open_amount, target_door, clampf(delta * 5.2, 0.0, 1.0))
	if _door_leaf_front != null and _door_leaf_back != null:
		_door_leaf_front.position.z = lerpf(4.10, 4.46, _door_open_amount)
		_door_leaf_front.position.x = lerpf(1.20, 1.06, _door_open_amount)
		_door_leaf_front.rotation_degrees.y = lerpf(0.0, -78.0, _door_open_amount)
		_door_leaf_back.position.z = lerpf(3.54, 3.18, _door_open_amount)
		_door_leaf_back.position.x = lerpf(1.20, 1.06, _door_open_amount)
		_door_leaf_back.rotation_degrees.y = lerpf(0.0, 78.0, _door_open_amount)

	# 3D Cabin Steering Wheel & Dashboard Readout
	if _steering_wheel_3d != null:
		_steering_wheel_3d.rotation_degrees.z = -steering * 420.0
	if _dash_speed_lbl != null:
		var g_txt: String = "R" if reverse_gear else "D"
		_dash_speed_lbl.text = "%02d km/h  [%s]" % [int(roundf(speed_kmh)), g_txt]

	# Windshield Wipers
	if _wiper_left != null and _wiper_right != null:
		if GameState.wipers_on:
			_wiper_phase += delta * 4.4
			var sweep: float = sin(_wiper_phase) * 48.0
			_wiper_left.rotation_degrees.z = sweep
			_wiper_right.rotation_degrees.z = sweep
		else:
			_wiper_left.rotation_degrees.z = lerpf(_wiper_left.rotation_degrees.z, -52.0, clampf(delta * 6.0, 0.0, 1.0))
			_wiper_right.rotation_degrees.z = lerpf(_wiper_right.rotation_degrees.z, -52.0, clampf(delta * 6.0, 0.0, 1.0))

	for bm in _brake_mats:
		bm.emission_enabled = final_brake > 0.1
	_smoke_particles.emitting = GameState.health < 55.0

	SoundManager.update_engine_pitch(speed_kmh, final_accel)
	_update_indicators(delta)
	_update_camera(delta)
	_update_live_mirrors()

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

	var shake_off := Vector3.ZERO
	if _cam_shake > 0.01:
		shake_off = Vector3(
			randf_range(-_cam_shake, _cam_shake),
			randf_range(-_cam_shake, _cam_shake),
			0.0
		) * 0.25

	if _camera_mode == 0:
		# Chase Cam
		_camera.fov = lerpf(_camera.fov, 66.0, clampf(delta * 8.0, 0.0, 1.0))
		var yaw_rot := Basis(Vector3.UP, _cam_orbit_yaw)
		var behind_dir: Vector3 = (global_transform.basis * yaw_rot).z
		var desired_pos: Vector3 = global_position - behind_dir * 14.2 + Vector3(0.0, 5.4 + _cam_orbit_pitch * 2.5, 0.0)
		if desired_pos.y < 1.6:
			desired_pos.y = 1.6
		_camera.global_position = _camera.global_position.lerp(desired_pos, clampf(delta * 8.5, 0.0, 1.0)) + shake_off
		var look_target: Vector3 = global_position + global_transform.basis.z * 6.0 + Vector3(0.0, 2.2, 0.0)
		_camera.look_at(look_target, Vector3.UP)
	elif _camera_mode == 1:
		# Driver Cabin View (Right-Hand Drive, Free Interior Look, Live Side Mirrors!)
		_camera.fov = lerpf(_camera.fov, 76.0, clampf(delta * 10.0, 0.0, 1.0))
		var eye_local := Vector3(-0.66, 2.22, 3.86)
		var eye_world: Vector3 = _body_rig.global_transform * eye_local + shake_off * 0.5
		_camera.global_position = eye_world

		var look_basis: Basis = _body_rig.global_transform.basis
		look_basis = look_basis.rotated(Vector3.UP, _cabin_look_yaw)
		var forward_dir: Vector3 = look_basis.z
		var right_dir: Vector3 = -look_basis.x
		forward_dir = forward_dir.rotated(right_dir, _cabin_look_pitch)
		_camera.look_at(eye_world + forward_dir * 18.0, Vector3.UP)
	else:
		# Bonnet / Highway View
		_camera.fov = lerpf(_camera.fov, 68.0, clampf(delta * 10.0, 0.0, 1.0))
		var hood_pos: Vector3 = _body_rig.global_transform * Vector3(0.0, 2.38, 4.95) + shake_off * 0.6
		_camera.global_position = hood_pos
		var look_ahead: Vector3 = hood_pos + _body_rig.global_transform.basis.z * 26.0 + Vector3(0.0, -0.45, 0.0)
		_camera.look_at(look_ahead, Vector3.UP)

func _update_live_mirrors() -> void:
	var active: bool = (_camera_mode == 1)
	var mode := SubViewport.UPDATE_ALWAYS if active else SubViewport.UPDATE_DISABLED
	if _mirror_vp_l != null:
		_mirror_vp_l.render_target_update_mode = mode
	if _mirror_vp_r != null:
		_mirror_vp_r.render_target_update_mode = mode
	if not active:
		return

	if _mirror_mount_l != null and _mirror_cam_l != null:
		var pos_l: Vector3 = _mirror_mount_l.global_position
		_mirror_cam_l.global_position = pos_l
		var back_l: Vector3 = (-_body_rig.global_transform.basis.z + _body_rig.global_transform.basis.x * 0.14).normalized()
		_mirror_cam_l.look_at(pos_l + back_l * 24.0 + Vector3(0.0, -0.6, 0.0), Vector3.UP)

	if _mirror_mount_r != null and _mirror_cam_r != null:
		var pos_r: Vector3 = _mirror_mount_r.global_position
		_mirror_cam_r.global_position = pos_r
		var back_r: Vector3 = (-_body_rig.global_transform.basis.z - _body_rig.global_transform.basis.x * 0.14).normalized()
		_mirror_cam_r.look_at(pos_r + back_r * 24.0 + Vector3(0.0, -0.6, 0.0), Vector3.UP)

func _on_body_entered(body: Node) -> void:
	if _crash_cooldown > 0.0:
		return
	if body.is_in_group("road"):
		return
	# Never punish gentle slow parking in terminal/station zones
	var impact_speed: float = linear_velocity.length() * 3.6
	if impact_speed > 13.5:
		_crash_cooldown = 1.15
		var dmg: float = clampf((impact_speed - 11.0) * 0.44, 4.0, 24.0)
		GameState.apply_damage(dmg)
		SoundManager.play_sfx("crash_hit", -1.5)
		if GameState.passengers > 0:
			SoundManager.play_crash_reaction()
		_cam_shake = clampf(impact_speed / 35.0, 0.45, 1.35)
		if _spark_particles != null:
			_spark_particles.restart()
			_spark_particles.emitting = true

func apply_speed_breaker_jolt(intensity: float = 1.0) -> void:
	if _bump_cooldown > 0.0:
		return
	var speed_kmh: float = GameState.speed_kmh
	if speed_kmh < 10.0:
		return
	_bump_cooldown = 0.85
	var factor: float = clampf((speed_kmh - 10.0) / 55.0, 0.25, 1.3) * intensity
	apply_central_impulse(Vector3(0.0, mass * 1.15 * factor, 0.0))
	_pitch_deg = -2.2 * factor
	_cam_shake = 0.35 * factor
	SoundManager.play_bump_thump()
	if speed_kmh > 55.0 and GameState.passengers > 0:
		GameState.show_toast("Speed Breaker par dheere chalao! Sawari uchhal gayi!")

# --- PASSENGER SEAT & BOARDING HELPERS ---

func get_door_outside_pos() -> Vector3:
	return global_transform * Vector3(2.05, 0.0, 3.82)

func get_door_entry_pos() -> Vector3:
	return _body_rig.global_transform * Vector3(0.85, 0.96, 3.82)

func get_aisle_world_pos(seat_idx: int) -> Vector3:
	var s_idx: int = clampi(seat_idx, 0, _seat_anchors.size() - 1)
	var sz: float = _seat_anchors[s_idx].position.z
	return _body_rig.global_transform * Vector3(0.0, 0.96, sz)

func get_seat_anchor(seat_idx: int) -> Node3D:
	if seat_idx < 0 or seat_idx >= _seat_anchors.size():
		return null
	return _seat_anchors[seat_idx]

func claim_free_seat(npc: Node3D) -> int:
	for i in range(_seat_occupants.size()):
		if _seat_occupants[i] == null or not is_instance_valid(_seat_occupants[i]):
			_seat_occupants[i] = npc
			return i
	return -1

func release_seat(seat_idx: int) -> void:
	if seat_idx >= 0 and seat_idx < _seat_occupants.size():
		_seat_occupants[seat_idx] = null

func get_seated_passengers() -> Array[Node3D]:
	var res: Array[Node3D] = []
	for occ in _seat_occupants:
		if occ != null and is_instance_valid(occ):
			res.append(occ)
	return res

# --- CONTROLS API ---

func set_steer_input(val: float) -> void:
	steer_input = clampf(val, -1.0, 1.0)

func set_throttle_input(val: float) -> void:
	throttle_input = clampf(val, 0.0, 1.0)

func set_brake_input(val: float) -> void:
	brake_input = clampf(val, 0.0, 1.0)

func add_camera_drag(dx: float, dy: float) -> void:
	if _camera_mode == 0:
		_cam_orbit_yaw = clampf(_cam_orbit_yaw - dx * 0.005, -1.35, 1.35)
		_cam_orbit_pitch = clampf(_cam_orbit_pitch + dy * 0.004, -0.35, 0.65)
	elif _camera_mode == 1:
		# Free interior look inside Driver Cabin (can even look back at passengers!)
		_cabin_look_yaw = clampf(_cabin_look_yaw - dx * 0.0055, -2.55, 2.55)
		_cabin_look_pitch = clampf(_cabin_look_pitch - dy * 0.004, -0.45, 0.55)

func toggle_reverse() -> void:
	reverse_gear = not reverse_gear
	GameState.show_toast("Reverse Gear ON" if reverse_gear else "Drive Gear ON")

func toggle_headlights() -> void:
	GameState.headlights_on = not GameState.headlights_on
	for spot in _headlights:
		spot.visible = GameState.headlights_on
	for hm in _headlight_mats:
		hm.emission_enabled = GameState.headlights_on
	GameState.state_changed.emit()

func toggle_cabin_light() -> void:
	GameState.cabin_light_on = not GameState.cabin_light_on
	if _cabin_light != null:
		_cabin_light.visible = GameState.cabin_light_on
	if _cabin_strip_mat != null:
		_cabin_strip_mat.emission_enabled = GameState.cabin_light_on
	GameState.state_changed.emit()

func toggle_wipers() -> void:
	GameState.wipers_on = not GameState.wipers_on
	GameState.show_toast("Wipers ON" if GameState.wipers_on else "Wipers OFF")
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
	_camera_mode = (_camera_mode + 1) % 3
	_cam_orbit_yaw = 0.0
	_cam_orbit_pitch = 0.0
	_cabin_look_yaw = 0.0
	_cabin_look_pitch = 0.0
	if _camera_mode == 0:
		_snap_camera_immediately()
	GameState.show_toast("Camera: %s" % get_camera_mode_name())

func get_camera_mode_name() -> String:
	match _camera_mode:
		1:
			return "Driver Cabin"
		2:
			return "Bonnet Cam"
		_:
			return "Outside Chase"

func reset_bus_position(pos: Vector3) -> void:
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	global_transform = Transform3D(Basis.IDENTITY, pos)
	_cam_orbit_yaw = 0.0
	_cam_orbit_pitch = 0.0
	_cabin_look_yaw = 0.0
	_cabin_look_pitch = 0.0
	_snap_camera_immediately()

# --- MATERIAL & MESH BUILDERS ---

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
