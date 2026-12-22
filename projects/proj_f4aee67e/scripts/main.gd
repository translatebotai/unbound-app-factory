extends Node3D

## AUREUS RUNNER 3D - Master Game Controller
## Builds the rich golden-hour cyber-temple environment, infinite 3-lane
## obsidian-and-gold bridge pool, ornate fire brazier pillars, floating ruins,
## NavigationRegion3D deck, obstacle/drone/coin spawner, VFX burst pool,
## dynamic chase camera with shake, and local ConfigFile high-score saving.

const SAVE_PATH := "user://aureus_runner_save.cfg"
const SEGMENT_LENGTH := 16.0
const SEGMENT_COUNT := 11
const LANE_WIDTH := 2.6
const BASE_SPEED := 20.0
const MAX_SPEED := 44.0
const POWERUP_DURATION := 7.5
const SURGE_COINS_NEEDED := 12

var _world_env: WorldEnvironment
var _sun_light: DirectionalLight3D
var _camera: Camera3D
var _player: SolarGuardianPlayer
var _hud: AureusHUD
var _audio: AureusAudioSynth
var _nav_region: NavigationRegion3D
var _track_root: Node3D
var _entities_root: Node3D
var _vfx_root: Node3D

var _segments: Array[Node3D] = []
var _flames: Array[Node3D] = []
var _floating_ruins: Array[Node3D] = []
var _entities: Array[AureusEnemyUnit] = []
var _burst_pool: Array[GPUParticles3D] = []

var _state: String = "title" # title, playing, gameover
var _time_sec: float = 0.0
var _speed: float = BASE_SPEED
var _distance: float = 0.0
var _score: float = 0.0
var _coins: int = 0
var _high_score: int = 0
var _total_coins: int = 0
var _coin_combo: int = 0
var _combo_timer: float = 0.0

var _shield_timer: float = 0.0
var _magnet_timer: float = 0.0
var _surge_charge: float = 1.0 # Start with 1 full Solar Surge ready!

var _spawn_dist_accum: float = 0.0
var _next_spawn_gap: float = 20.0
var _speed_tier_1_shown: bool = false
var _speed_tier_2_shown: bool = false

var _shake_trauma: float = 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_load_save()
	_setup_environment_and_lights()
	_setup_camera()
	_setup_bridge_physics_and_nav()
	_setup_track_pool()
	_setup_floating_ruins()
	_setup_vfx_pool()
	_setup_player()
	_setup_audio()
	_setup_hud()
	_hud.set_mode_title(_high_score)
	_hud.update_stats(0, 0, _high_score, BASE_SPEED)


func _load_save() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK _combo_timer: float = 0.0

var _shield_timer: float = 0.0
var _magnet_timer: float = 0.0
var _surge_charge: float = 1.0 # Start with 1 full Solar Surge ready!

var _spawn_dist_accum: float = 0.0
var _next_spawn_gap: float = 20.0
var _speed_tier_1_shown: bool = false
var _speed_tier_2_shown: bool = false

var _shake_trauma: float = 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_load_save()
	_setup_environment_and_lights()
	_setup_camera()
	_setup_bridge_physics_and_nav()
	_setup_track_pool()
	_setup_floating_ruins()
	_setup_vfx_pool()
	_setup_player()
	_setup_audio()
	_setup_hud()
	_hud.set_mode_title(_high_score)
	_hud.update_stats(0, 0, _high_score, BASE_SPEED)


func _load_save() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		_high_score = int(cfg.get_value("stats", "high_score", 0))
		_total_coins = int(cfg.get_value("stats", "total_coins", 0))


func _save_data() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("stats", "high_score", _high_score)
	cfg.set_value("stats", "total_coins", _total_coins)
	cfg.save(SAVE_PATH)


func _setup_environment_and_lights() -> void:
	# Golden-hour dusk cyber-temple atmosphere
	_world_env = get_node_or_null("WorldEnvironment") as WorldEnvironment
	if _world_env == null:
		_world_env = WorldEnvironment.new()
		_world_env.name = "WorldEnvironment"
		add_child(_world_env)

	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.08, 0.09, 0.28)
	sky_mat.sky_horizon_color = Color(0.95, 0.48, 0.18)
	sky_mat.sky_curve = 0.16
	sky_mat.ground_horizon_color = Color(0.55, 0.24, 0.22)
	sky_mat.ground_bottom_color = Color(0.06, 0.04, 0.10)
	sky_mat.sun_angle_max = 36.0
	sky_mat.sun_curve = 0.12
	sky.sky_material = sky_mat

	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.72
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.65
	env.glow_bloom = 0.28
	env.glow_hdr_threshold = 0.92
	env.fog_enabled = true
	env.fog_light_color = Color(0.52, 0.28, 0.26)
	env.fog_light_energy = 0.9
	env.fog_density = 0.0085
	env.fog_aerial_perspective = 0.35
	_world_env.environment = env

	# Warm low golden directional sunlight casting dynamic real-time shadows
	_sun_light = get_node_or_null("SunLight") as DirectionalLight3D
	if _sun_light == null:
		_sun_light = DirectionalLight3D.new()
		_sun_light.name = "SunLight"
		add_child(_sun_light)
	_sun_light.light_color = Color(1.0, 0.78, 0.48)
	_sun_light.light_energy = 2.05
	_sun_light.shadow_enabled = true

func _setup_camera() -> void:
	_camera = Camera3D.new()
	_camera.name = "ChaseCamera"
	_camera.transform = Transform3D(Vector3(1,0,0), Vector3(0,1,0), Vector3(0,0,1), Vector3(0, 4.6, 7.8))
	_camera.fov = 62.0
	_camera.far = 260.0
	add_child(_camera)

func _setup_bridge_physics_and_nav() -> void:
	_nav_region = NavigationRegion3D.new()
	add_child(_nav_region)
	# Setup nav mesh logic here

func _setup_track_pool() -> void:
	_track_root = Node3D.new()
	add_child(_track_root)
	# Init segments

func _setup_floating_ruins() -> void:
	pass

func _setup_vfx_pool() -> void:
	_vfx_