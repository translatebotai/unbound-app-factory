extends VehicleBody3D

# Agar game mein bus ulta (piche ki taraf) dikhe, toh isko 0.0 se 180.0 kar dena
const BUS_EXTRA_YAW_DEG: float = 0.0

const MAX_ENGINE_FORCE: float = 7800.0
const REVERSE_ENGINE_FORCE: float = 4200.0
const MAX_BRAKE_FORCE: float = 240.0
const MAX_STEER_ANGLE: float = 0.44
const MAX_SPEED_KMH: float = 95.0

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
	mass = 3800.0
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0.0, -0.45, 0.0)
	contact_monitor = true
	max_contacts_reported = 4
	body_entered.connect(_on_body_entered)

	_setup_collision()
	_setup_wheels()
	_setup_bus_visual()
	_setup_lights_and_smoke()
	_setup_camera()

func _setup_collision() -> void:
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.45, 2.7, 9.8)
	col.shape = box
	col.position = Vector3(0.0, 1.85, 0.0)
	add_child(col)

func _setup_wheels() -> void:
	var wheel_specs := [
		{"name": "FL", "pos": Vector3(1.18, 0.62, 3.2), "steer": true, "drive": false},
		{"name": "FR", "pos": Vector3(-1.18, 0.62, 3.2), "steer": true, "drive": false},
		{"name": "RL", "pos": Vector3(1.18, 0.62, -3.1), "steer": false, "drive": true},
		{"name": "RR", "pos": Vector3(-1.18, 0.62, -3.1), "steer": false, "drive": true}
	]
	for spec in wheel_specs:
		var w := VehicleWheel3D.new()
		w.name = "Wheel_" + spec["name"]
		w.position = spec["pos"]
		w.use_as_steering = spec["steer"]
		w.use_as_traction = spec["drive"]
		w.wheel_radius = 0.56
		w.wheel_rest_length = 0.22
		w.suspension_travel = 0.24
		w.suspension_stiffness = 44.0
		w.damping_compression = 4.6
		w.damping_relaxation = 5.6
		w.wheel_friction_slip = 2.9
		w.wheel_roll_influence = 0.12
		add_child(w)

func _setup_bus_visual
