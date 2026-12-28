extends Node3D

const NPC_SCRIPT := preload("res://scripts/npc_factory.gd")

const ROUTE_LENGTH: float = RoadMath.ROUTE_LENGTH
const ROAD_HALF_WIDTH: float = RoadMath.ROAD_HALF_WIDTH

var _sky_mat: ProceduralSkyMaterial
var _env: Environment
var _sun: DirectionalLight3D
var _lamp_bulb_mat: StandardMaterial3D
var _rain_particles: CPUParticles3D

var _stop_npcs: Dictionary = {}
var _active_boarding_zone: String = ""
var _boarding_bus: Node3D = null
var _boarding_queue_timer: float = 0.0

var _dhaba_walkers: Array[Dictionary] = []
var _dhaba_release_timer: float = 0.0
var _dhaba_returning: bool = false
var _dhaba_bus: Node3D = null
var _dhaba_spots: Array[Vector3] = []

var _terminal_walkers: Array[Dictionary] = []
var _terminal_release_timer: float = 0.0
var _terminal_bus: Node3D = null

var _traffic_lights: Array[Dictionary] = []
var _animated_pads: Array[Dictionary] = []
var _flyover_cars: Array[Dictionary] = []
var _anim_time: float = 0.0

var _asphalt_mat: StandardMaterial3D
var _bay_asphalt_mat: StandardMaterial3D
var _grass_mat: StandardMaterial3D
var _footpath_mat: StandardMaterial3D
var _brick_mat: StandardMaterial3D
var _tin_rust_mat: StandardMaterial3D
var _divider_yellow_mat: StandardMaterial3D
var _divider_black_mat: StandardMaterial3D
var _line_white_mat: StandardMaterial3D
var _line_yellow_mat: StandardMaterial3D
var _window_glass_mat: StandardMaterial3D
var _white_trim_mat: StandardMaterial3D
var _railing_mat: StandardMaterial3D
var _shutter_mat: StandardMaterial3D
var _tank_blue_mat: StandardMaterial3D
var _concrete_mat: StandardMaterial3D
var _river_mat: StandardMaterial3D
var _plaster_noise: NoiseTexture2D

func _ready() -> void:
	_setup_environment()
	_setup_materials()
	_build_curved_road_and_terrain()
	_build_narmada_river_bridge()
	_build_distant_hills()
	_build_start_town()
	_build_nh44_highway()
	_build_bhopal_outskirts()
	_build_main_bhopal_city()
	# Red lights ONLY inside Bhopal city intersections
	_build_traffic_light_at(4520.0)
	_build_traffic_light_at(4960.0)
	_setup_rain_effect()

func _process(delta: float) -> void:
	_anim_time += delta
	_update_moody_dusk_lighting()
	_update_rain_follow()
	_update_traffic_lights(delta)
	_update_animated_pads()
	_update_flyover_cars(delta)
	_update_boarding_npcs(delta)
	_update_dhaba_npcs(delta)
	_update_terminal_npcs(delta)

# --- MOODY RAINY DUSK + WET ROAD ATMOSPHERE ---

func _setup_environment() -> void:
	_env = Environment.new()
	_env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	_sky_mat = ProceduralSkyMaterial.new()
	_sky_mat.sky_top_color = Color(0.14, 0.19, 0.30)
	_sky_mat.sky_horizon_color = Color(0.46, 0.44, 0.48)
	_sky_mat.ground_bottom_color = Color(0.16, 0.18, 0.15)
	_sky_mat.ground_horizon_color = Color(0.42, 0.42, 0.45)
	sky.sky_material = _sky_mat
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	_env.ambient_light_energy = 0.62
	_env.tonemap_mode = Environment.TONE_MAPPER_ACES
	_env.fog_enabled = true
	_env.fog_light_color = Color(0.44, 0.44, 0.48)
	_env.fog_density = 0.0018

	var world_env := WorldEnvironment.new()
	world_env.environment = _env
	add_child(world_env)

	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-24.0, -38.0, 0.0)
	_sun.light_color = Color(0.98, 0.78, 0.58)
	_sun.light_energy = 0.92
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 130.0
	add_child(_sun)

func _update_moody_dusk_lighting() -> void:
	var t: float = clampf(GameState.route_progress, 0.0, 1.0)
	var sunset_t: float = smoothstep(0.25, 0.95, t)
	var top_col: Color = Color(0.14, 0.19, 0.30).lerp(Color(0.08, 0.10, 0.22), sunset_t)
	var hor_col: Color = Color(0.46, 0.44, 0.48).lerp(Color(0.76, 0.38, 0.24), sunset_t)
	_sky_mat.sky_top_color = top_col
	_sky_mat.sky_horizon_color = hor_col
	_sky_mat.ground_horizon_color = hor_col
	_env.fog_light_color = hor_col
	_sun.light_color = Color(0.98, 0.78, 0.58).lerp(Color(1.0, 0.52, 0.26), sunset_t)
	_sun.light_energy = lerpf(0.92, 0.68, sunset_t)
	if _lamp_bulb_mat != null:
		_lamp_bulb_mat.emission_enabled = true

func _setup_rain_effect() -> void:
	_rain_particles = CPUParticles3D.new()
	_rain_particles.amount = 240
	_rain_particles.lifetime = 0.75
	_rain_particles.preprocess = 0.5
	_rain_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_rain_particles.emission_box_extents = Vector3(26.0, 1.0, 34.0)
	_rain_particles.direction = Vector3(0.06, -1.0, -0.04)
	_rain_particles.spread = 4.0
	_rain_particles.gravity = Vector3(0.0, -24.0, 0.0)
	_rain_particles.initial_velocity_min = 12.0
	_rain_particles.initial_velocity_max = 16.0

	var drop_mesh := BoxMesh.new()
	drop_mesh.size = Vector3(0.025, 0.55, 0.025)
	var drop_mat := StandardMaterial3D.new()
	drop_mat.albedo_color = Color(0.78, 0.86, 0.96, 0.42)
	drop_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drop_mesh.material = drop_mat
	_rain_particles.mesh = drop_mesh
	add_child(_rain_particles)

func _update_rain_follow() -> void:
	if _rain_particles == null:
		return
	var z: float = GameState.bus_pos_z
	var y: float = RoadMath.get_elevation_y(z)
	_rain_particles.global_position = Vector3(RoadMath.get_center_x(z + 8.0), y + 12.0, z + 8.0)

func _make_noise_texture(freq: float, col_a: Color, col_b: Color) -> NoiseTexture2D:
	var noise := FastNoiseLite.new()
	noise.frequency = freq
	noise.fractal_octaves = 3
	var grad := Gradient.new()
	grad.colors = PackedColorArray([col_a, col_b])
	var tex := NoiseTexture2D.new()
	tex.width = 256
	tex.height = 256
	tex.seamless = true
	tex.noise = noise
	tex.color_ramp = grad
	return tex

func _setup_materials() -> void:
	_plaster_noise = _make_noise_texture(0.16, Color(0.62, 0.58, 0.52), Color(0.92, 0.89, 0.84))

	# Wet reflective Indian asphalt
	_asphalt_mat = StandardMaterial3D.new()
	_asphalt_mat.albedo_texture = _make_noise_texture(0.14, Color(0.07, 0.08, 0.10), Color(0.16, 0.17, 0.20))
	_asphalt_mat.roughness = 0.28
	_asphalt_mat.metallic = 0.32
	_asphalt_mat.uv1_triplanar = true
	_asphalt_mat.uv1_world_triplanar = true
	_asphalt_mat.uv1_scale = Vector3(0.24, 0.24, 0.24)

	_bay_asphalt_mat = StandardMaterial3D.new()
	_bay_asphalt_mat.albedo_texture = _make_noise_texture(0.12, Color(0.14, 0.15, 0.18), Color(0.24, 0.25, 0.28))
	_bay_asphalt_mat.roughness = 0.38
	_bay_asphalt_mat.metallic = 0.20
	_bay_asphalt_mat.uv1_triplanar = true
	_bay_asphalt_mat.uv1_world_triplanar = true

	# Natural earthy Indian grass (no neon green!)
	_grass_mat = StandardMaterial3D.new()
	_grass_mat.albedo_texture = _make_noise_texture(0.04, Color(0.14, 0.22, 0.10), Color(0.26, 0.28, 0.15))
	_grass_mat.roughness = 0.96
	_grass_mat.uv1_triplanar = true
	_grass_mat.uv1_world_triplanar = true
	_grass_mat.uv1_scale = Vector3(0.08, 0.08, 0.08)

	_footpath_mat = StandardMaterial3D.new()
	_footpath_mat.albedo_texture = _make_noise_texture(0.18, Color(0.24, 0.23, 0.22), Color(0.36, 0.34, 0.32))
	_footpath_mat.roughness = 0.78
	_footpath_mat.uv1_triplanar = true
	_footpath_mat.uv1_world_triplanar = true

	# Exposed Indian red brick & rusted corrugated tin
	_brick_mat = StandardMaterial3D.new()
	_brick_mat.albedo_texture = _make_noise_texture(0.45, Color(0.46, 0.18, 0.12), Color(0.68, 0.30, 0.20))
	_brick_mat.roughness = 0.90
	_brick_mat.uv1_triplanar = true
	_brick_mat.uv1_world_triplanar = true
	_brick_mat.uv1_scale = Vector3(0.55, 0.55, 0.55)

	_tin_rust_mat = StandardMaterial3D.new()
	_tin_rust_mat.albedo_texture = _make_noise_texture(0.38, Color(0.36, 0.16, 0.10), Color(0.54, 0.34, 0.24))
	_tin_rust_mat.metallic = 0.45
	_tin_rust_mat.roughness = 0.65
	_tin_rust_mat.uv1_triplanar = true
	_tin_rust_mat.uv1_world_triplanar = true

	_divider_yellow_mat = _mat(Color(0.92, 0.72, 0.10), 0.45)
	_divider_black_mat = _mat(Color(0.09, 0.10, 0.12), 0.55)
	_line_white_mat = _mat(Color(0.88, 0.90, 0.92), 0.35)
	_line_yellow_mat = _mat(Color(0.92, 0.75, 0.12), 0.35)

	_window_glass_mat = StandardMaterial3D.new()
	_window_glass_mat.albedo_color = Color(0.08, 0.18, 0.28)
	_window_glass_mat.roughness = 0.08
	_window_glass_mat.metallic = 0.72
	_window_glass_mat.emission = Color(1.0, 0.80, 0.42)
	_window_glass_mat.emission_energy_multiplier = 0.42
	_window_glass_mat.emission_enabled = true

	_white_trim_mat = _mat(Color(0.76, 0.74, 0.70), 0.75)
	_railing_mat = _mat(Color(0.14, 0.16, 0.19), 0.45, 0.65)
	_tank_blue_mat = _mat(Color(0.07, 0.34, 0.68), 0.40)

	_shutter_mat = StandardMaterial3D.new()
	_shutter_mat.albedo_texture = _make_noise_texture(0.35, Color(0.16, 0.28, 0.38), Color(0.28, 0.42, 0.52))
	_shutter_mat.metallic = 0.52
	_shutter_mat.roughness = 0.48

	_concrete_mat = StandardMaterial3D.new()
	_concrete_mat.albedo_texture = _make_noise_texture(0.12, Color(0.32, 0.33, 0.36), Color(0.46, 0.47, 0.50))
	_concrete_mat.roughness = 0.82
	_concrete_mat.uv1_triplanar = true
	_concrete_mat.uv1_world_triplanar = true

	_river_mat = StandardMaterial3D.new()
	_river_mat.albedo_color = Color(0.06, 0.18, 0.24, 0.90)
	_river_mat.roughness = 0.12
	_river_mat.metallic = 0.55
	_river_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	_lamp_bulb_mat = StandardMaterial3D.new()
	_lamp_bulb_mat.albedo_color = Color(1.0, 0.90, 0.62)
	_lamp_bulb_mat.emission = Color(1.0, 0.76, 0.34)
	_lamp_bulb_mat.emission_energy_multiplier = 3.2
	_lamp_bulb_mat.emission_enabled = true

# --- CURVED ROAD MESH + PHYSICS COLLISION + TERRAIN ---

func _build_curved_road_and_terrain() -> void:
	# Base terrain slab
	var terrain_body := StaticBody3D.new()
	terrain_body.add_to_group("road")
	add_child(terrain_body)
	var tcol := CollisionShape3D.new()
	var tbox := BoxShape3D.new()
	tbox.size = Vector3(1400.0, 2.0, ROUTE_LENGTH + 900.0)
	tcol.shape = tbox
	tcol.position = Vector3(0.0, -1.05, ROUTE_LENGTH * 0.5)
	terrain_body.add_child(tcol)
	_box(self, Vector3(1400.0, 0.6, ROUTE_LENGTH + 900.0), Vector3(0.0, -0.35, ROUTE_LENGTH * 0.5), _grass_mat)

	# Build curved road segments with exact bridge elevation & physics mesh
	var seg_len: float = 20.0
	var z: float = -40.0
	var road_faces := PackedVector3Array()

	while z < ROUTE_LENGTH + 40.0:
		var z0: float = z
		var z1: float = z + seg_len
		var c0: Vector3 = Vector3(RoadMath.get_center_x(z0), RoadMath.get_elevation_y(z0), z0)
		var c1: Vector3 = Vector3(RoadMath.get_center_x(z1), RoadMath.get_elevation_y(z1), z1)
		var mid: Vector3 = (c0 + c1) * 0.5
		var delta_v: Vector3 = c1 - c0
		var yaw: float = atan2(delta_v.x, delta_v.z)
		var pitch: float = -atan2(delta_v.y, sqrt(delta_v.x * delta_v.x + delta_v.z * delta_v.z))
		var len_3d: float = delta_v.length() + 0.35

		var seg_node := Node3D.new()
		seg_node.position = mid
		seg_node.rotation = Vector3(pitch, yaw, 0.0)
		add_child(seg_node)

		var on_bridge: bool = (z0 >= RoadMath.BRIDGE_START_Z and z1 <= RoadMath.BRIDGE_END_Z)
		_box(seg_node, Vector3(ROAD_HALF_WIDTH * 2.0, 0.36, len_3d), Vector3(0.0, -0.18, 0.0), _concrete_mat if on_bridge else _asphalt_mat)
		_box(seg_node, Vector3(ROAD_HALF_WIDTH * 2.0 - 0.8, 0.04, len_3d), Vector3(0.0, 0.01, 0.0), _asphalt_mat)

		# Edge yellow lines & center lane dashed marks
		_box(seg_node, Vector3(0.24, 0.03, len_3d), Vector3(ROAD_HALF_WIDTH - 0.35, 0.035, 0.0), _line_yellow_mat)
		_box(seg_node, Vector3(0.24, 0.03, len_3d), Vector3(-(ROAD_HALF_WIDTH - 0.35), 0.035, 0.0), _line_yellow_mat)
		if int(z0 / seg_len) % 2 == 0:
			_box(seg_node, Vector3(0.22, 0.03, len_3d * 0.45), Vector3(5.25, 0.035, 0.0), _line_white_mat)
			_box(seg_node, Vector3(0.22, 0.03, len_3d * 0.45), Vector3(-5.25, 0.035, 0.0), _line_white_mat)

		# Footpaths outside bridge
		if not on_bridge:
			_box(seg_node, Vector3(3.8, 0.16, len_3d), Vector3(-(ROAD_HALF_WIDTH + 1.9), 0.02, 0.0), _footpath_mat)
			_box(seg_node, Vector3(3.8, 0.16, len_3d), Vector3(ROAD_HALF_WIDTH + 1.9, 0.02, 0.0), _footpath_mat)
		else:
			# Bridge concrete side parapets
			_box(seg_node, Vector3(0.55, 1.15, len_3d), Vector3(ROAD_HALF_WIDTH + 0.1, 0.56, 0.0), _concrete_mat)
			_box(seg_node, Vector3(0.55, 1.15, len_3d), Vector3(-(ROAD_HALF_WIDTH + 0.1), 0.56, 0.0), _concrete_mat)

		# Center concrete divider (skip intersections & bridge gaps)
		var near_light: bool = absf(z0 - 4520.0) < 26.0 or absf(z0 - 4960.0) < 26.0
		if not near_light and z0 > 16.0 and z0 < ROUTE_LENGTH - 24.0:
			var is_y: bool = int(z0 / seg_len) % 2 == 0
			_box(seg_node, Vector3(0.76, 0.58, len_3d * 0.92), Vector3(0.0, 0.29, 0.0), _divider_yellow_mat if is_y else _divider_black_mat)

		# Add top road quad faces for exact VehicleBody3D wheel physics on ramps & bridge
		var xf := Transform3D(Basis.from_euler(Vector3(pitch, yaw, 0.0)), mid)
		var hw: float = ROAD_HALF_WIDTH + 2.5
		var hl: float = len_3d * 0.52
		var p0: Vector3 = xf * Vector3(-hw, 0.02, -hl)
		var p1: Vector3 = xf * Vector3(hw, 0.02, -hl)
		var p2: Vector3 = xf * Vector3(hw, 0.02, hl)
		var p3: Vector3 = xf * Vector3(-hw, 0.02, hl)
		road_faces.append_array([p0, p1, p2, p0, p2, p3])

		z += seg_len

	var road_mesh := ConcavePolygonShape3D.new()
	road_mesh.set_faces(road_faces)
	var rcol := CollisionShape3D.new()
	rcol.shape = road_mesh
	terrain_body.add_child(rcol)

func _build_narmada_river_bridge() -> void:
	var mid_z: float = (RoadMath.BRIDGE_DECK_START_Z + RoadMath.BRIDGE_DECK_END_Z) * 0.5
	var center_x: float = RoadMath.get_center_x(mid_z)

	# River water sheet beneath the bridge
	_box(self, Vector3(950.0, 0.2, 260.0), Vector3(center_x, -0.32, mid_z), _river_mat)

	# Support piers under the bridge deck
	var pz: float = RoadMath.BRIDGE_DECK_START_Z
	while pz <= RoadMath.BRIDGE_DECK_END_Z:
		var h: float = RoadMath.get_elevation_y(pz)
		var rx: float = RoadMath.get_center_x(pz)
		for side in [-8.2, 8.2]:
			var wp: Vector3 = RoadMath.road_to_world(pz, side, 0.0)
			_cyl(self, 1.05, 1.25, h + 0.6, Vector3(wp.x, h * 0.5 - 0.2, wp.z), _concrete_mat)
		_box(self, Vector3(20.5, 0.9, 1.6), Vector3(rx, h - 0.6, pz), _concrete_mat)
		pz += 40.0

	_create_signboard("NARMADA BRIDGE • DHEERE CHALAYEIN", RoadMath.road_to_world(RoadMath.BRIDGE_START_Z - 15.0, 12.6, 4.2), Color(0.12, 0.34, 0.64))

func _build_distant_hills() -> void:
	var hill_mat := _mat(Color(0.18, 0.24, 0.18), 0.96)
	var z: float = -120.0
	while z <= ROUTE_LENGTH + 300.0:
		var rx: float = RoadMath.get_center_x(z)
		for side in [-1.0, 1.0]:
			var rad: float = randf_range(75.0, 130.0)
			var hgt: float = randf_range(28.0, 58.0)
			var hill := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = rad
			sm.height = hgt * 1.4
			hill.mesh = sm
			hill.material_override = hill_mat
			hill.position = Vector3(rx + side * randf_range(160.0, 230.0), hgt * 0.24, z + randf_range(-30.0, 30.0))
			add_child(hill)
		z += 220.0

# --- ZONE 1: STARTING KASBA (0m .. 680m) ---

func _build_start_town() -> void:
	_create_signboard("SEHORE KASBA -> BHOPAL", RoadMath.road_to_world(28.0, 13.8, 4.2), Color(0.88, 0.40, 0.08))

	_build_bus_stand_shelter(RoadMath.road_to_world(82.0, 13.4, 0.12), "KASBA BUS STAND")
	_create_stop_zone("bus_stand_a", "Kasba Bus Stand - Door Kholo, Sawari Khadi Hai!", RoadMath.road_to_world(82.0, 7.6, 1.5), Vector3(6.8, 3.5, 16.0), false)
	_spawn_stop_passengers("bus_stand_a", 82.0, ["student", "elder", "female", "villager"], true)

	var z: float = 140.0
	var idx: int = 0
	while z <= 650.0:
		if absf(z - 320.0) > 30.0 and absf(z - 520.0) > 25.0:
			_build_indian_house(RoadMath.road_to_world(z, 21.5, 0.0), RoadMath.get_road_yaw(z), -1.0, idx, true)
		_build_indian_house(RoadMath.road_to_world(z + 12.0, -21.5, 0.0), RoadMath.get_road_yaw(z + 12.0), 1.0, idx + 3, true)
		_build_street_lamp(RoadMath.road_to_world(z - 14.0, 13.2, 0.0), -1.0)
		_build_street_lamp(RoadMath.road_to_world(z - 14.0, -13.2, 0.0), 1.0)
		# Dense tin-tapri chai/paan stalls along roadside
		if idx % 2 == 0:
			_build_tin_tapri(RoadMath.road_to_world(z + 18.0, 15.8, 0.12), RoadMath.get_road_yaw(z + 18.0), idx)
		idx += 1
		z += 48.0

	_build_indian_mandir(RoadMath.road_to_world(320.0, 22.0, 0.0))

	_build_tea_stall(RoadMath.road_to_world(520.0, 16.2, 0.12), RoadMath.get_road_yaw(520.0))
	_create_stop_zone("pickup_kasba", "Chai Tapri Stop - Sawari Haath Hila Rahi Hai!", RoadMath.road_to_world(520.0, 7.6, 1.5), Vector3(6.8, 3.5, 16.0), false)
	_spawn_stop_passengers("pickup_kasba", 520.0, ["office", "villager", "student"], true)

# --- ZONE 2: CURVED NH-44 HIGHWAY + PETROL PUMP + ALIVE DHABA (700m .. 2380m) ---

func _build_nh44_highway() -> void:
	_create_signboard("NH-44 CURVED HIGHWAY", RoadMath.road_to_world(710.0, 13.8, 4.2), Color(0.10, 0.44, 0.22))

	var z: float = 740.0
	var i: int = 0
	while z <= 2360.0:
		var skip_l: bool = absf(z - 1080.0) < 55.0 or absf(z - 1560.0) < 62.0 or absf(z - 1960.0) < 28.0 or absf(z - 2200.0) < 42.0
		if not skip_l:
			_build_neem_tree(RoadMath.road_to_world(z, 19.5 + randf_range(0.0, 5.0), 0.0), randf_range(0.95, 1.45))
			if i % 3 == 0:
				_build_tin_tapri(RoadMath.road_to_world(z + 14.0, 15.6, 0.12), RoadMath.get_road_yaw(z + 14.0), i)
			if i % 4 == 0:
				_build_milestone_stone(RoadMath.road_to_world(z + 6.0, 13.5, 0.12), maxi(1, int((ROUTE_LENGTH - z) / 350.0)))
		_build_neem_tree(RoadMath.road_to_world(z + 16.0, -19.5 - randf_range(0.0, 6.0), 0.0), randf_range(0.95, 1.45))
		i += 1
		z += 42.0

	# HP Petrol Pump (z = 1080)
	_box(self, Vector3(19.0, 0.12, 74.0), RoadMath.road_to_world(1080.0, 19.5, 0.06), _bay_asphalt_mat)
	_build_hp_petrol_pump(RoadMath.road_to_world(1080.0, 23.0, 0.12), RoadMath.get_road_yaw(1080.0))
	_create_stop_zone("petrol_pump", "HP Petrol Pump - Diesel Bharne ke liye Fuel Icon dabao", RoadMath.road_to_world(1080.0, 15.0, 1.5), Vector3(6.4, 4.0, 16.0), true)

	_build_speed_breaker(1495.0)

	# ALIVE DESI DHABA (z = 1560) — parked truck + roadways bus + alive NPCs!
	_box(self, Vector3(22.0, 0.12, 86.0), RoadMath.road_to_world(1560.0, 20.0, 0.06), _bay_asphalt_mat)
	_build_alive_desi_dhaba(1560.0)
	_create_stop_zone("dhaba", "Apna Desi Dhaba - Chai Break ke liye Door Kholo", RoadMath.road_to_world(1560.0, 14.4, 1.5), Vector3(7.6, 4.0, 20.0), true)

	# Roadside pickup (z = 1960)
	_build_tea_stall(RoadMath.road_to_world(1960.0, 16.2, 0.12), RoadMath.get_road_yaw(1960.0))
	_create_stop_zone("pickup_highway", "Highway Kinare Sawari Khadi Hai!", RoadMath.road_to_world(1960.0, 7.6, 1.5), Vector3(6.8, 3.5, 16.0), false)
	_spawn_stop_passengers("pickup_highway", 1960.0, ["elder", "female", "villager"], true)

	# Repair Shop (z = 2200)
	_build_repair_shop(RoadMath.road_to_world(2200.0, 23.5, 0.12), RoadMath.get_road_yaw(2200.0))
	_create_stop_zone("repair_shop", "Mechanic Repair Shop - Bus Repair", RoadMath.road_to_world(2200.0, 14.8, 1.5), Vector3(7.5, 4.0, 18.0), true)

# --- ZONE 3: BHOPAL OUTSKIRTS (2940m .. 4320m) ---

func _build_bhopal_outskirts() -> void:
	_create_signboard("BHOPAL OUTSKIRTS • MARKET ZONE", RoadMath.road_to_world(2950.0, 13.8, 4.2), Color(0.14, 0.34, 0.64))

	var z: float = 3010.0
	var idx: int = 0
	while z <= 4300.0:
		if absf(z - 3620.0) > 28.0:
			var yaw: float = RoadMath.get_road_yaw(z)
			if idx % 2 == 0:
				_build_auto_mechanic_shop(RoadMath.road_to_world(z, 21.5, 0.0), yaw, -1.0, idx)
			else:
				_build_indian_house(RoadMath.road_to_world(z, 22.0, 0.0), yaw, -1.0, idx, true)
			_build_tin_tapri(RoadMath.road_to_world(z - 16.0, 15.8, 0.12), yaw, idx + 1)

		var yaw_r: float = RoadMath.get_road_yaw(z + 12.0)
		_build_indian_house(RoadMath.road_to_world(z + 12.0, -22.0, 0.0), yaw_r, 1.0, idx + 2, true)
		_build_street_lamp(RoadMath.road_to_world(z - 14.0, 13.2, 0.0), -1.0)
		_build_street_lamp(RoadMath.road_to_world(z - 14.0, -13.2, 0.0), 1.0)
		idx += 1
		z += 52.0

	_build_panipuri_thela(RoadMath.road_to_world(3612.0, 15.4, 0.12), RoadMath.get_road_yaw(3612.0), -1.0)
	_create_stop_zone("pickup_outskirts", "Outskirts Market - Panipuri Thele ke Paas Sawari!", RoadMath.road_to_world(3620.0, 7.6, 1.5), Vector3(6.8, 3.5, 16.0), false)
	_spawn_stop_passengers("pickup_outskirts", 3620.0, ["student", "female", "office", "elder"], true)

	_build_speed_breaker(4360.0)

# --- ZONE 4: MAIN BHOPAL CITY + FLYOVER + ISBT (4420m .. 5460m) ---

func _build_main_bhopal_city() -> void:
	_create_signboard("WELCOME TO BHOPAL MAIN CITY", RoadMath.road_to_world(4430.0, 13.8, 4.4), Color(0.10, 0.30, 0.68))
	_build_3d_flyover_bridge(4740.0)

	var z: float = 4560.0
	var idx: int = 0
	while z <= 5340.0:
		var near_special: bool = absf(z - 4740.0) < 42.0 or absf(z - 4860.0) < 25.0 or absf(z - 4960.0) < 28.0
		if not near_special:
			var yaw: float = RoadMath.get_road_yaw(z)
			if idx % 2 == 0:
				_build_shopping_mall(RoadMath.road_to_world(z, 24.5, 0.0), yaw, -1.0, idx)
				_build_detailed_apartment(RoadMath.road_to_world(z, -23.5, 0.0), yaw, 1.0, idx + 1)
			else:
				_build_detailed_apartment(RoadMath.road_to_world(z, 23.5, 0.0), yaw, -1.0, idx)
				_build_shopping_mall(RoadMath.road_to_world(z, -24.5, 0.0), yaw, 1.0, idx + 2)
			_build_street_lamp(RoadMath.road_to_world(z - 14.0, 13.2, 0.0), -1.0)
			_build_street_lamp(RoadMath.road_to_world(z - 14.0, -13.2, 0.0), 1.0)
		idx += 1
		z += 52.0

	_build_bus_stand_shelter(RoadMath.road_to_world(4860.0, 13.4, 0.12), "MP NAGAR STOP")
	_create_stop_zone("pickup_city", "MP Nagar Stop - City Passengers Khade Hain", RoadMath.road_to_world(4860.0, 7.6, 1.5), Vector3(6.8, 3.5, 16.0), false)
	_spawn_stop_passengers("pickup_city", 4860.0, ["office", "student", "female", "elder"], true)

	_build_modern_terminal(RoadMath.road_to_world(5420.0, 23.5, 0.12), RoadMath.get_road_yaw(5420.0))
	_create_stop_zone("city_b_terminal", "Bhopal ISBT Terminal - Door Khol kar Trip Complete Karo!", RoadMath.road_to_world(5420.0, 13.5, 1.5), Vector3(8.5, 4.0, 20.0), true)

# --- 3D FLYOVER BRIDGE ---

func _build_3d_flyover_bridge(z_center: float) -> void:
	var bridge := Node3D.new()
	bridge.transform = RoadMath.get_road_transform(z_center)
	add_child(bridge)

	var deck_y: float = 7.4
	var bridge_w: float = 13.0
	_box(bridge, Vector3(96.0, 0.95, bridge_w), Vector3(0.0, deck_y, 0.0), _concrete_mat)
	_box(bridge, Vector3(96.0, 0.08, bridge_w - 1.2), Vector3(0.0, deck_y + 0.50, 0.0), _asphalt_mat)
	for sz in [-bridge_w * 0.5 + 0.3, bridge_w * 0.5 - 0.3]:
		_box(bridge, Vector3(96.0, 1.05, 0.45), Vector3(0.0, deck_y + 0.98, sz), _white_trim_mat)

	var pier_body := StaticBody3D.new()
	bridge.add_child(pier_body)
	for px in [-14.2, 14.2]:
		for pz in [-4.0, 4.0]:
			_cyl(bridge, 0.85, 0.98, deck_y, Vector3(px, deck_y * 0.5, pz), _concrete_mat)
			var col := CollisionShape3D.new()
			var cbox := BoxShape3D.new()
			cbox.size = Vector3(1.8, deck_y, 1.8)
			col.shape = cbox
			col.position = Vector3(px, deck_y * 0.5, pz)
			pier_body.add_child(col)

	var fcols: Array[Color] = [Color(0.86, 0.18, 0.16), Color(0.92, 0.92, 0.94), Color(0.14, 0.42, 0.82), Color(0.90, 0.66, 0.12)]
	for i in range(4):
		var dir_x: float = 1.0 if i % 2 == 0 else -1.0
		var car := Node3D.new()
		_box(car, Vector3(4.2, 0.75, 1.8), Vector3(0.0, 0.58, 0.0), _mat(fcols[i], 0.3, 0.3))
		_box(car, Vector3(2.2, 0.62, 1.56), Vector3(-0.2, 1.20, 0.0), _window_glass_mat)
		car.position = Vector3(randf_range(-40.0, 40.0), deck_y + 0.55, 2.8 if dir_x > 0.0 else -2.8)
		bridge.add_child(car)
		_flyover_cars.append({"node": car, "dir": dir_x, "speed": randf_range(12.0, 18.0)})

func _update_flyover_cars(delta: float) -> void:
	for fc in _flyover_cars:
		var n: Node3D = fc["node"] as Node3D
		var dir: float = float(fc["dir"])
		n.position.x += dir * float(fc["speed"]) * delta
		if dir > 0.0 and n.position.x > 46.0:
			n.position.x = -46.0
		elif dir < 0.0 and n.position.x < -46.0:
			n.position.x = 46.0

# --- ALIVE DESI DHABA (PARKED BUS + TRUCK + ACTIVE PEOPLE) ---

func _build_alive_desi_dhaba(z_center: float) -> void:
	var dh := Node3D.new()
	dh.transform = RoadMath.get_road_transform(z_center)
	dh.position += dh.transform.basis.x * 26.0
	add_child(dh)

	var wall_m := _brick_mat
	var chair_m := _mat(Color(0.16, 0.56, 0.66), 0.6)
	var wood_m := _mat(Color(0.45, 0.26, 0.12), 0.85)

	_box(dh, Vector3(6.4, 4.2, 22.0), Vector3(2.0, 2.1, 0.0), wall_m)
	var tin := _box(dh, Vector3(7.6, 0.18, 23.5), Vector3(-4.4, 3.65, 0.0), _tin_rust_mat)
	tin.rotation_degrees.z = 8.0
	for pz in [-10.0, -3.5, 3.5, 10.0]:
		_cyl(dh, 0.10, 0.12, 3.4, Vector3(-7.6, 1.7, pz), _railing_mat)

	var dlbl := Label3D.new()
	dlbl.text = "APNA DESI DHABA  •  CHAI & DAL BAATI"
	dlbl.font_size = 44
	dlbl.outline_size = 6
	dlbl.modulate = Color(1.0, 0.84, 0.18)
	dlbl.position = Vector3(-1.3, 4.9, 0.0)
	dlbl.rotation_degrees.y = -90.0
	dh.add_child(dlbl)

	_dhaba_spots.clear()
	for i in range(5):
		var oz: float = -8.0 + float(i) * 4.0
		_box(dh, Vector3(1.15, 0.42, 2.0), Vector3(-5.4, 0.24, oz), wood_m)
		_cyl(dh, 0.55, 0.55, 0.08, Vector3(-8.0, 0.72, oz), _white_trim_mat)
		_box(dh, Vector3(0.45, 0.48, 0.45), Vector3(-8.0, 0.24, oz + 0.78), chair_m)
		_dhaba_spots.append(dh.global_transform * Vector3(-8.8, 0.08, oz))
		_dhaba_spots.append(dh.global_transform * Vector3(-6.4, 0.08, oz + 0.9))

	# Pre-existing ambient Dhaba patrons (sitting/standing around chai counter!)
	for pi in range(4):
		var patron := NPC_SCRIPT.new()
		patron.setup("villager" if pi % 2 == 0 else "elder", pi + 12)
		patron.position = Vector3(-6.8, 0.08, -6.5 + float(pi) * 4.2)
		patron.face_direction(Vector3(1.0, 0.0, 0.2))
		patron.set_anim_state("sit" if pi % 2 == 0 else "idle")
		dh.add_child(patron)

	# Parked Roadways Bus & Truck at Dhaba for real Indian highway life!
	_build_parked_vehicle(RoadMath.road_to_world(z_center - 28.0, 17.5, 0.12), RoadMath.get_road_yaw(z_center - 28.0), Color(0.14, 0.42, 0.72), true)
	_build_parked_vehicle(RoadMath.road_to_world(z_center + 30.0, 17.8, 0.12), RoadMath.get_road_yaw(z_center + 30.0), Color(0.86, 0.36, 0.08), false)

func _build_parked_vehicle(pos: Vector3, yaw: float, col: Color, is_bus: bool) -> void:
	var v := Node3D.new()
	v.position = pos
	v.rotation.y = yaw
	add_child(v)
	var len_z: float = 9.4 if is_bus else 7.4
	var h_y: float = 2.9 if is_bus else 3.1
	_box(v, Vector3(2.38, h_y, len_z), Vector3(0.0, h_y * 0.5 + 0.45, 0.0), _mat(col, 0.35, 0.25))
	_box(v, Vector3(2.42, 0.9, len_z * 0.85), Vector3(0.0, 2.15, 0.0), _window_glass_mat)
	for sx in [-1.12, 1.12]:
		for sz in [-len_z * 0.32, len_z * 0.32]:
			var w := _cyl(v, 0.48, 0.48, 0.28, Vector3(sx, 0.48, sz), _railing_mat)
			w.rotation_degrees.z = 90.0

# --- TIN-TAPRI, SHOPS, HOUSES, TREES, SPEED BREAKERS ---

func _build_tin_tapri(pos: Vector3, yaw: float, variant: int) -> void:
	var t := Node3D.new()
	t.position = pos
	t.rotation.y = yaw
	add_child(t)
	_box(t, Vector3(2.6, 2.3, 3.4), Vector3(0.0, 1.15, 0.0), _brick_mat if variant % 2 == 0 else _plaster_mat(Color(0.55, 0.52, 0.46)))
	var roof := _box(t, Vector3(3.3, 0.14, 4.0), Vector3(-0.2, 2.42, 0.0), _tin_rust_mat)
	roof.rotation_degrees.z = 9.0
	var lbl := Label3D.new()
	lbl.text = "CHAI • PAAN" if variant % 2 == 0 else "TYRE PUNCTURE"
	lbl.font_size = 24
	lbl.modulate = Color(1.0, 0.86, 0.20)
	lbl.position = Vector3(-1.35, 2.05, 0.0)
	lbl.rotation_degrees.y = -90.0
	t.add_child(lbl)

func _build_hp_petrol_pump(pos: Vector3, yaw: float) -> void:
	var pump := Node3D.new()
	pump.position = pos
	pump.rotation.y = yaw
	add_child(pump)
	var hp_blue := _mat(Color(0.06, 0.24, 0.64), 0.35, 0.2)
	var hp_red := _mat(Color(0.86, 0.14, 0.16), 0.35, 0.15)
	_box(pump, Vector3(13.5, 0.65, 19.0), Vector3(-2.8, 5.8, 0.0), _white_trim_mat)
	_box(pump, Vector3(13.7, 0.42, 19.2), Vector3(-2.8, 6.28, 0.0), hp_blue)
	_box(pump, Vector3(13.75, 0.18, 19.25), Vector3(-2.8, 6.0, 0.0), hp_red)
	for pz in [-6.5, 6.5]:
		_box(pump, Vector3(0.55, 5.6, 0.55), Vector3(0.0, 2.8, pz), hp_blue)
		_box(pump, Vector3(0.55, 5.6, 0.55), Vector3(3.4, 2.8, pz), hp_blue)
	for dz in [-3.2, 3.2]:
		_box(pump, Vector3(0.85, 1.95, 1.05), Vector3(-0.2, 1.15, dz), hp_red)

func _build_panipuri_thela(pos: Vector3, yaw: float, face_dir: float) -> void:
	var cart := Node3D.new()
	cart.position = pos
	cart.rotation.y = yaw
	add_child(cart)
	_box(cart, Vector3(1.2, 0.65, 2.1), Vector3(0.0, 0.85, 0.0), _mat(Color(0.52, 0.30, 0.12), 0.8))
	_box(cart, Vector3(1.45, 0.14, 2.35), Vector3(0.0, 2.44, 0.0), _mat(Color(0.92, 0.72, 0.10), 0.75))
	var vendor := NPC_SCRIPT.new()
	vendor.setup("villager", 3)
	vendor.position = Vector3(-face_dir * 0.95, 0.0, 0.0)
	vendor.face_direction(Vector3(face_dir, 0.0, 0.0))
	cart.add_child(vendor)

func _build_tea_stall(pos: Vector3, yaw: float) -> void:
	var st := Node3D.new()
	st.position = pos
	st.rotation.y = yaw
	add_child(st)
	_box(st, Vector3(2.8, 2.6, 3.6), Vector3(0.0, 1.3, 0.0), _brick_mat)
	_box(st, Vector3(3.4, 0.16, 4.2), Vector3(-0.3, 2.7, 0.0), _tin_rust_mat)

func _build_auto_mechanic_shop(pos: Vector3, yaw: float, face_dir: float, variant: int) -> void:
	var shop := Node3D.new()
	shop.position = pos
	shop.rotation.y = yaw
	add_child(shop)
	_box(shop, Vector3(9.0, 5.2, 13.0), Vector3(0.0, 2.6, 0.0), _brick_mat if variant % 2 == 0 else _plaster_mat(Color(0.56, 0.54, 0.48)))
	_box(shop, Vector3(0.18, 3.1, 4.2), Vector3(face_dir * 4.55, 1.55, -2.8), _shutter_mat)
	_box(shop, Vector3(9.6, 0.22, 13.6), Vector3(0.0, 5.3, 0.0), _tin_rust_mat)

func _build_indian_house(pos: Vector3, yaw: float, face_dir: float, variant: int, add_life: bool) -> void:
	var h := Node3D.new()
	h.position = pos
	h.rotation.y = yaw
	add_child(h)
	var palettes: Array[Color] = [Color(0.68, 0.58, 0.46), Color(0.62, 0.52, 0.46), Color(0.54, 0.60, 0.56), Color(0.66, 0.60, 0.52)]
	var wall_m := _brick_mat if variant % 3 == 0 else _plaster_mat(palettes[variant % palettes.size()])
	var floors: int = 2 + (variant % 2)
	var total_h: float = float(floors) * 3.35
	_box(h, Vector3(9.8, total_h, 12.6), Vector3(0.0, total_h * 0.5, 0.0), wall_m)
	_box(h, Vector3(10.0, 0.85, 12.8), Vector3(0.0, total_h + 0.42, 0.0), _tin_rust_mat if variant % 4 == 0 else _white_trim_mat)
	var fx: float = face_dir * 4.9
	_box(h, Vector3(0.18, 2.55, 3.6), Vector3(fx + face_dir * 0.08, 1.32, -2.6), _shutter_mat)
	for f in range(1, floors):
		var fy: float = float(f) * 3.35
		_box(h, Vector3(1.25, 0.18, 8.6), Vector3(fx + face_dir * 0.60, fy + 0.06, 0.0), _white_trim_mat)
		_box(h, Vector3(0.10, 0.98, 8.6), Vector3(fx + face_dir * 1.18, fy + 0.58, 0.0), _railing_mat)
		for wz in [-3.4, 3.4]:
			_box(h, Vector3(0.20, 1.22, 1.50), Vector3(fx + face_dir * 0.05, fy + 1.65, wz), _window_glass_mat)
	_cyl(h, 0.72, 0.72, 1.45, Vector3(-face_dir * 1.8, total_h + 1.0, -3.0), _tank_blue_mat)
	if add_life and variant % 2 == 0:
		var watcher := NPC_SCRIPT.new()
		watcher.setup("female" if variant % 4 == 0 else "elder", variant + 5)
		watcher.position = Vector3(fx + face_dir * 0.58, 3.51, 0.8)
		watcher.face_direction(Vector3(face_dir, 0.0, 0.0))
		h.add_child(watcher)

func _build_detailed_apartment(pos: Vector3, yaw: float, face_dir: float, variant: int) -> void:
	var bld := Node3D.new()
	bld.position = pos
	bld.rotation.y = yaw
	add_child(bld)
	var floors: int = 4 + (variant % 3)
	var total_h: float = float(floors) * 3.4
	_box(bld, Vector3(11.2, total_h, 15.0), Vector3(0.0, total_h * 0.5, 0.0), _plaster_mat(Color(0.58, 0.56, 0.52)))
	var fx: float = face_dir * 5.6
	for f in range(1, floors):
		var fy: float = float(f) * 3.4
		_box(bld, Vector3(1.25, 0.18, 4.6), Vector3(fx + face_dir * 0.62, fy + 0.08, 0.0), _white_trim_mat)
		for wz in [-4.6, 4.6]:
			_box(bld, Vector3(0.20, 1.22, 1.50), Vector3(fx + face_dir * 0.05, fy + 1.65, wz), _window_glass_mat)

func _build_shopping_mall(pos: Vector3, yaw: float, face_dir: float, variant: int) -> void:
	var mall := Node3D.new()
	mall.position = pos
	mall.rotation.y = yaw
	add_child(mall)
	_box(mall, Vector3(13.0, 13.5, 22.0), Vector3(0.0, 6.75, 0.0), _concrete_mat)
	_box(mall, Vector3(0.16, 10.2, 18.0), Vector3(face_dir * 6.55, 6.2, 0.0), _window_glass_mat)
	var mlbl := Label3D.new()
	mlbl.text = "DB MALL" if variant % 2 == 0 else "BHOPAL PLAZA"
	mlbl.font_size = 52
	mlbl.modulate = Color(1.0, 0.90, 0.35)
	mlbl.position = Vector3(face_dir * 6.75, 12.6, 0.0)
	mlbl.rotation_degrees.y = -90.0 if face_dir < 0.0 else 90.0
	mall.add_child(mlbl)

func _build_bus_stand_shelter(pos: Vector3, title: String) -> void:
	var sh := Node3D.new()
	sh.position = pos
	sh.rotation.y = RoadMath.get_road_yaw(pos.z)
	add_child(sh)
	_box(sh, Vector3(2.2, 0.18, 7.6), Vector3(0.0, 3.15, 0.0), _mat(Color(0.10, 0.32, 0.62), 0.4, 0.25))
	for pz in [-3.4, 3.4]:
		_cyl(sh, 0.08, 0.08, 3.1, Vector3(-0.85, 1.55, pz), _railing_mat)
		_cyl(sh, 0.08, 0.08, 3.1, Vector3(0.90, 1.55, pz), _railing_mat)
	var lbl := Label3D.new()
	lbl.text = title
	lbl.font_size = 30
	lbl.modulate = Color.WHITE
	lbl.position = Vector3(-1.14, 3.15, 0.0)
	lbl.rotation_degrees.y = -90.0
	sh.add_child(lbl)

func _build_indian_mandir(pos: Vector3) -> void:
	var m := Node3D.new()
	m.position = pos
	m.rotation.y = RoadMath.get_road_yaw(pos.z)
	add_child(m)
	_box(m, Vector3(5.2, 3.6, 5.2), Vector3(0.0, 2.8, 0.0), _plaster_mat(Color(0.84, 0.78, 0.68)))
	var spire := _cyl(m, 0.25, 2.6, 4.6, Vector3(0.0, 6.8, 0.0), _mat(Color(0.92, 0.40, 0.08), 0.6))
	(spire.mesh as CylinderMesh).radial_segments = 4
	spire.rotation_degrees.y = 45.0

func _build_repair_shop(pos: Vector3, yaw: float) -> void:
	var shop := Node3D.new()
	shop.position = pos
	shop.rotation.y = yaw
	add_child(shop)
	_box(shop, Vector3(5.2, 4.8, 13.5), Vector3(2.2, 2.4, 0.0), _brick_mat)
	_box(shop, Vector3(11.0, 0.4, 14.5), Vector3(-0.8, 5.2, 0.0), _tin_rust_mat)

func _build_modern_terminal(pos: Vector3, yaw: float) -> void:
	var term := Node3D.new()
	term.position = pos
	term.rotation.y = yaw
	add_child(term)
	_box(term, Vector3(12.5, 0.55, 32.0), Vector3(-2.5, 6.0, 0.0), _mat(Color(0.10, 0.36, 0.68), 0.35, 0.3))
	_box(term, Vector3(6.0, 5.8, 28.0), Vector3(4.5, 2.9, 0.0), _concrete_mat)
	_box(term, Vector3(0.18, 3.6, 22.0), Vector3(1.45, 2.5, 0.0), _window_glass_mat)

func _build_neem_tree(pos: Vector3, s: float) -> void:
	var tree := Node3D.new()
	tree.position = pos
	tree.scale = Vector3.ONE * s
	add_child(tree)
	_cyl(tree, 0.22, 0.38, 4.4, Vector3(0.0, 2.2, 0.0), _mat(Color(0.24, 0.16, 0.10), 0.92))
	var crown := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 2.4
	sm.height = 4.0
	crown.mesh = sm
	crown.material_override = _mat(Color(0.12, 0.26, 0.12), 0.90)
	crown.position = Vector3(0.0, 5.4, 0.0)
	tree.add_child(crown)

func _build_milestone_stone(pos: Vector3, km_left: int) -> void:
	var stone := Node3D.new()
	stone.position = pos
	stone.rotation.y = RoadMath.get_road_yaw(pos.z)
	add_child(stone)
	_box(stone, Vector3(0.45, 0.65, 0.75), Vector3(0.0, 0.32, 0.0), _white_trim_mat)
	var lbl := Label3D.new()
	lbl.text = "NH-44\n%d KM" % km_left
	lbl.font_size = 24
	lbl.modulate = Color(0.10, 0.10, 0.12)
	lbl.position = Vector3(-0.25, 0.38, 0.0)
	lbl.rotation_degrees.y = -90.0
	stone.add_child(lbl)

func _build_street_lamp(pos: Vector3, arm_dir: float) -> void:
	var mat := _mat(Color(0.22, 0.24, 0.28), 0.6, 0.4)
	_cyl(self, 0.08, 0.12, 6.4, pos + Vector3(0.0, 3.2, 0.0), mat)
	_box(self, Vector3(0.45, 0.12, 0.24), pos + Vector3(arm_dir * 1.6, 6.26, 0.0), _lamp_bulb_mat)

func _build_speed_breaker(z_pos: float) -> void:
	var area := Area3D.new()
	area.transform = RoadMath.get_road_transform(z_pos)
	area.position += area.transform.basis.x * 5.4 + Vector3(0.0, 0.6, 0.0)
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(9.6, 1.4, 1.4)
	col.shape = box
	area.add_child(col)
	area.body_entered.connect(_on_speed_breaker_hit)
	add_child(area)

func _on_speed_breaker_hit(body: Node3D) -> void:
	if body is VehicleBody3D and body.has_method("apply_speed_breaker_jolt"):
		body.apply_speed_breaker_jolt(1.0)

# --- TRAFFIC LIGHTS & ZONES ---

func _build_traffic_light_at(z_pos: float) -> void:
	var pole := Node3D.new()
	pole.transform = RoadMath.get_road_transform(z_pos)
	pole.position += pole.transform.basis.x * 11.6
	add_child(pole)
	var red_mat := _mat(Color(1.0, 0.14, 0.08), 0.4)
	red_mat.emission = Color(1.0, 0.14, 0.08)
	red_mat.emission_enabled = true
	var green_mat := _mat(Color(0.10, 1.0, 0.25), 0.4)
	green_mat.emission = Color(0.10, 1.0, 0.25)
	green_mat.emission_enabled = false
	_cyl(pole, 0.12, 0.16, 6.0, Vector3(0.0, 3.0, 0.0), _railing_mat)
	var bm := SphereMesh.new()
	bm.radius = 0.22
	var rb := MeshInstance3D.new()
	rb.mesh = bm
	rb.material_override = red_mat
	rb.position = Vector3(0.0, 5.8, 0.0)
	pole.add_child(rb)
	var gb := MeshInstance3D.new()
	gb.mesh = bm
	gb.material_override = green_mat
	gb.position = Vector3(0.0, 5.0, 0.0)
	pole.add_child(gb)
	_traffic_lights.append({"z": z_pos, "timer": randf_range(0.0, 14.0), "is_red": false, "red_mat": red_mat, "green_mat": green_mat})

func _update_traffic_lights(delta: float) -> void:
	for tl in _traffic_lights:
		tl["timer"] = fmod(float(tl["timer"]) + delta, 18.0)
		var red_now: bool = float(tl["timer"]) >= 11.0
		tl["is_red"] = red_now
		(tl["red_mat"] as StandardMaterial3D).emission_enabled = red_now
		(tl["green_mat"] as StandardMaterial3D).emission_enabled = not red_now

func is_red_light_ahead(z_pos: float, dir_z: float) -> bool:
	for tl in _traffic_lights:
		if not bool(tl["is_red"]):
			continue
		var tz: float = float(tl["z"])
		if dir_z > 0.0 and z_pos < tz - 2.0 and z_pos > tz - 22.0:
			return true
		elif dir_z < 0.0 and z_pos > tz + 2.0 and z_pos < tz + 22.0:
			return true
	return false

func _create_signboard(text: String, pos: Vector3, bg_col: Color) -> void:
	var board := Node3D.new()
	board.position = pos
	board.rotation.y = RoadMath.get_road_yaw(pos.z)
	add_child(board)
	_box(board, Vector3(6.2, 1.35, 0.16), Vector3.ZERO, _mat(bg_col, 0.5))
	var lbl := Label3D.new()
	lbl.text = text
	lbl.font_size = 38
	lbl.modulate = Color.WHITE
	lbl.position = Vector3(0.0, 0.0, -0.12)
	lbl.rotation_degrees.y = 180.0
	board.add_child(lbl)

func _create_stop_zone(zone_id: String, label: String, pos: Vector3, sz: Vector3, is_green: bool) -> void:
	var area := Area3D.new()
	area.position = pos
	area.rotation.y = RoadMath.get_road_yaw(pos.z)
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = sz
	col.shape = box
	area.add_child(col)

	var mmat := StandardMaterial3D.new()
	mmat.albedo_color = Color(0.10, 0.92, 0.32, 0.42) if is_green else Color(1.0, 0.85, 0.10, 0.30)
	mmat.emission = Color(0.12, 1.0, 0.36) if is_green else Color(1.0, 0.82, 0.05)
	mmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mmat.emission_enabled = true
	_box(area, Vector3(sz.x - 0.6, 0.05, sz.z - 0.6), Vector3(0.0, -1.42, 0.0), mmat)
	if is_green:
		_animated_pads.append({"mat": mmat, "phase": randf_range(0.0, TAU)})

	area.body_entered.connect(_on_zone_entered.bind(zone_id, label))
	area.body_exited.connect(_on_zone_exited.bind(zone_id))
	add_child(area)

func _update_animated_pads() -> void:
	for item in _animated_pads:
		var pulse: float = 0.5 + 0.5 * sin(_anim_time * 4.2 + float(item["phase"]))
		var sm: StandardMaterial3D = item["mat"] as StandardMaterial3D
		sm.emission_energy_multiplier = lerpf(0.7, 2.3, pulse)

func _on_zone_entered(body: Node3D, zone_id: String, label: String) -> void:
	if body is VehicleBody3D:
		GameState.set_zone(zone_id, label)

func _on_zone_exited(body: Node3D, zone_id: String) -> void:
	if body is VehicleBody3D and GameState.current_zone == zone_id:
		GameState.set_zone("", "")

# --- PASSENGER SPAWNING, WAVING, BOARDING & REAL SEATING ---

func _spawn_stop_passengers(zone_id: String, z_pos: float, roles: Array[String], has_waver: bool) -> void:
	var arr: Array[Dictionary] = []
	for i in range(roles.size()):
		var npc := NPC_SCRIPT.new()
		npc.setup(roles[i], i + zone_id.length())
		add_child(npc)
		if has_waver and i == 0:
			npc.global_position = RoadMath.road_to_world(z_pos - 2.6, ROAD_HALF_WIDTH + 0.55, 0.12)
			npc.face_direction(RoadMath.get_road_transform(z_pos).basis * Vector3(-0.35, 0.0, -1.0))
			npc.set_anim_state("wave")
		else:
			npc.global_position = RoadMath.road_to_world(z_pos + (float(i) - 1.5) * 1.45, 12.4 + randf_range(0.0, 0.7), 0.12)
			npc.face_direction(-RoadMath.get_road_transform(z_pos).basis.x)
			npc.set_anim_state("idle")
		arr.append({"npc": npc, "state": "waiting", "seat_idx": -1, "step_t": 0.0, "step_from": Vector3.ZERO})
	_stop_npcs[zone_id] = arr

func start_boarding_sequence(zone_id: String, bus_ref: Node3D) -> bool:
	if not _stop_npcs.has(zone_id) or bus_ref == null:
		return false
	var arr: Array = _stop_npcs[zone_id]
	var first_role: String = ""
	var count_queued: int = 0
	for item in arr:
		if String(item["state"]) == "waiting":
			item["state"] = "queued"
			if first_role == "":
				first_role = String(item["npc"].role)
			count_queued += 1
	if count_queued == 0:
		return false
	_active_boarding_zone = zone_id
	_boarding_bus = bus_ref
	_boarding_queue_timer = 0.08
	GameState.is_boarding = true
	SoundManager.play_pickup_dialogue(first_role)
	return true

func _update_boarding_npcs(delta: float) -> void:
	if _active_boarding_zone == "" or not _stop_npcs.has(_active_boarding_zone) or not is_instance_valid(_boarding_bus):
		return
	var arr: Array = _stop_npcs[_active_boarding_zone]
	_boarding_queue_timer -= delta
	if _boarding_queue_timer <= 0.0:
		for item in arr:
			if String(item["state"]) == "queued":
				item["state"] = "walk_to_door"
				_boarding_queue_timer = 0.95
				break

	var any_active: bool = false
	for item in arr:
		var st: String = String(item["state"])
		if st == "seated" or st == "waiting":
			continue
		if st == "queued":
			any_active = true
			continue
		any_active = true
		var npc: Node3D = item["npc"] as Node3D
		if st == "walk_to_door":
			if npc.walk_toward(_boarding_bus.get_door_outside_pos(), delta, 0.42):
				var s_idx: int = _boarding_bus.claim_free_seat(npc)
				if s_idx == -1:
					item["state"] = "waiting"
					npc.set_anim_state("idle")
				else:
					item["seat_idx"] = s_idx
					item["state"] = "step_in"
					item["step_t"] = 0.0
					item["step_from"] = npc.global_position
		elif st == "step_in":
			item["step_t"] = float(item["step_t"]) + delta * 1.9
			var t_val: float = clampf(float(item["step_t"]), 0.0, 1.0)
			var entry_p: Vector3 = _boarding_bus.get_door_entry_pos()
			npc.global_position = (item["step_from"] as Vector3).lerp(entry_p, t_val)
			if t_val >= 1.0:
				item["state"] = "walk_aisle"
		elif st == "walk_aisle":
			var s_idx: int = int(item["seat_idx"])
			var aisle_p: Vector3 = _boarding_bus.get_aisle_world_pos(s_idx)
			var dist_a: float = npc.global_position.distance_to(aisle_p)
			if dist_a <= 0.25:
				_seat_npc_inside_bus(npc, _boarding_bus, s_idx, true)
				item["state"] = "seated"
			else:
				npc.global_position += ((aisle_p - npc.global_position) / dist_a) * minf(2.4 * delta, dist_a)

	if not any_active:
		_active_boarding_zone = ""
		GameState.is_boarding = false
		GameState.show_toast("Sab sawari seats par baith gayi! Door band karke chalo.")

func _seat_npc_inside_bus(npc: Node3D, bus_ref: Node3D, seat_idx: int, pay_fare: bool) -> void:
	var anchor: Node3D = bus_ref.get_seat_anchor(seat_idx)
	if anchor == null:
		return
	if npc.get_parent() != null:
		npc.get_parent().remove_child(npc)
	anchor.add_child(npc)
	npc.position = Vector3.ZERO
	npc.rotation = Vector3.ZERO
	npc.seat_index = seat_idx
	npc.set_anim_state("sit")
	if pay_fare:
		GameState.board_one_passenger(45)
		SoundManager.play_conductor_bell()

func _reparent_to_world(npc: Node3D, world_pos: Vector3) -> void:
	if npc.get_parent() != null:
		npc.get_parent().remove_child(npc)
	add_child(npc)
	npc.global_position = world_pos
	npc.rotation = Vector3.ZERO

func start_dhaba_break_walk(bus_ref: Node3D) -> void:
	_dhaba_bus = bus_ref
	_dhaba_returning = false
	_dhaba_walkers.clear()
	_dhaba_release_timer = 0.2
	GameState.dhaba_break_active = true
	SoundManager.play_dhaba_stop_voice()
	var seated: Array[Node3D] = bus_ref.get_seated_passengers()
	for i in range(mini(seated.size(), _dhaba_spots.size())):
		var npc: Node3D = seated[i]
		_dhaba_walkers.append({"npc": npc, "seat_idx": int(npc.seat_index), "spot": _dhaba_spots[i], "state": "wait_exit", "step_t": 0.0, "step_from": Vector3.ZERO})

func start_dhaba_return_walk(bus_ref: Node3D) -> void:
	if _dhaba_returning:
		return
	_dhaba_bus = bus_ref
	_dhaba_returning = true
	_dhaba_release_timer = 0.1
	SoundManager.play_dhaba_return_dialogue()
	for item in _dhaba_walkers:
		if String(item["state"]) == "wait_exit":
			item["state"] = "seated_again"
		elif String(item["state"]) != "seated_again":
			item["state"] = "queue_return"

func force_finish_dhaba_break(bus_ref: Node3D) -> void:
	for item in _dhaba_walkers:
		if String(item["state"]) != "seated_again":
			var npc: Node3D = item["npc"] as Node3D
			if is_instance_valid(npc) and is_instance_valid(bus_ref):
				_seat_npc_inside_bus(npc, bus_ref, int(item["seat_idx"]), false)
			item["state"] = "seated_again"
	_dhaba_walkers.clear()
	_dhaba_returning = false
	GameState.dhaba_break_active = false

func _update_dhaba_npcs(delta: float) -> void:
	if _dhaba_walkers.is_empty() or not is_instance_valid(_dhaba_bus):
		return
	_dhaba_release_timer -= delta
	if not _dhaba_returning and _dhaba_release_timer <= 0.0:
		for item in _dhaba_walkers:
			if String(item["state"]) == "wait_exit":
				var npc: Node3D = item["npc"] as Node3D
				_reparent_to_world(npc, _dhaba_bus.get_aisle_world_pos(int(item["seat_idx"])))
				npc.set_anim_state("walk")
				item["state"] = "exit_aisle"
				_dhaba_release_timer = 0.72
				break
	elif _dhaba_returning and _dhaba_release_timer <= 0.0:
		for item in _dhaba_walkers:
			if String(item["state"]) == "queue_return":
				item["state"] = "ret_to_door"
				_dhaba_release_timer = 0.75
				break

	var all_returned: bool = _dhaba_returning
	for item in _dhaba_walkers:
		var st: String = String(item["state"])
		var npc: Node3D = item["npc"] as Node3D
		if st != "seated_again":
			all_returned = false
		if st == "exit_aisle":
			var ep: Vector3 = _dhaba_bus.get_door_entry_pos()
			var d: float = npc.global_position.distance_to(ep)
			if d <= 0.25:
				item["state"] = "exit_step"
				item["step_t"] = 0.0
				item["step_from"] = ep
			else:
				npc.global_position += ((ep - npc.global_position) / d) * minf(2.3 * delta, d)
		elif st == "exit_step":
			item["step_t"] = float(item["step_t"]) + delta * 1.9
			var t_v: float = clampf(float(item["step_t"]), 0.0, 1.0)
			npc.global_position = (item["step_from"] as Vector3).lerp(_dhaba_bus.get_door_outside_pos(), t_v)
			if t_v >= 1.0:
				item["state"] = "walk_to_dhaba"
		elif st == "walk_to_dhaba":
			if npc.walk_toward(item["spot"], delta, 0.42):
				item["state"] = "at_dhaba"
				npc.set_anim_state("sit" if int(item["seat_idx"]) % 2 == 0 else "idle")
		elif st == "ret_to_door":
			if npc.walk_toward(_dhaba_bus.get_door_outside_pos(), delta, 0.42):
				item["state"] = "ret_step"
				item["step_t"] = 0.0
				item["step_from"] = npc.global_position
		elif st == "ret_step":
			item["step_t"] = float(item["step_t"]) + delta * 2.0
			var t_v: float = clampf(float(item["step_t"]), 0.0, 1.0)
			npc.global_position = (item["step_from"] as Vector3).lerp(_dhaba_bus.get_door_entry_pos(), t_v)
			if t_v >= 1.0:
				item["state"] = "ret_aisle"
		elif st == "ret_aisle":
			var ap: Vector3 = _dhaba_bus.get_aisle_world_pos(int(item["seat_idx"]))
			var d: float = npc.global_position.distance_to(ap)
			if d <= 0.25:
				_seat_npc_inside_bus(npc, _dhaba_bus, int(item["seat_idx"]), false)
				item["state"] = "seated_again"
			else:
				npc.global_position += ((ap - npc.global_position) / d) * minf(2.5 * delta, d)

	if all_returned and _dhaba_returning:
		_dhaba_walkers.clear()
		_dhaba_returning = false
		GameState.dhaba_break_active = false
		if GameState.door_open and _dhaba_bus.has_method("toggle_door"):
			_dhaba_bus.toggle_door()

func start_terminal_deboard(bus_ref: Node3D) -> void:
	_terminal_bus = bus_ref
	_terminal_walkers.clear()
	_terminal_release_timer = 0.15
	SoundManager.play_trip_complete_voice()
	var seated: Array[Node3D] = bus_ref.get_seated_passengers()
	for i in range(seated.size()):
		var npc: Node3D = seated[i]
		_terminal_walkers.append({"npc": npc, "seat_idx": int(npc.seat_index), "goal": RoadMath.road_to_world(5415.0 + float(i) * 1.4, 19.5, 0.12), "state": "wait_exit", "step_t": 0.0, "step_from": Vector3.ZERO})

func _update_terminal_npcs(delta: float) -> void:
	if _terminal_walkers.is_empty() or not is_instance_valid(_terminal_bus):
		return
	_terminal_release_timer -= delta
	if _terminal_release_timer <= 0.0:
		for item in _terminal_walkers:
			if String(item["state"]) == "wait_exit":
				var npc: Node3D = item["npc"] as Node3D
				var s_idx: int = int(item["seat_idx"])
				_terminal_bus.release_seat(s_idx)
				_reparent_to_world(npc, _terminal_bus.get_aisle_world_pos(s_idx))
				npc.set_anim_state("walk")
				item["state"] = "exit_aisle"
				_terminal_release_timer = 0.65
				break
	for item in _terminal_walkers:
		var st: String = String(item["state"])
		var npc: Node3D = item["npc"] as Node3D
		if st == "exit_aisle":
			var ep: Vector3 = _terminal_bus.get_door_entry_pos()
			var d: float = npc.global_position.distance_to(ep)
			if d <= 0.25:
				item["state"] = "exit_step"
				item["step_t"] = 0.0
				item["step_from"] = ep
			else:
				npc.global_position += ((ep - npc.global_position) / d) * minf(2.4 * delta, d)
		elif st == "exit_step":
			item["step_t"] = float(item["step_t"]) + delta * 1.9
			var t_v: float = clampf(float(item["step_t"]), 0.0, 1.0)
			npc.global_position = (item["step_from"] as Vector3).lerp(_terminal_bus.get_door_outside_pos(), t_v)
			if t_v >= 1.0:
				item["state"] = "walk_platform"
		elif st == "walk_platform":
			if npc.walk_toward(item["goal"], delta, 0.45):
				item["state"] = "done"
				npc.set_anim_state("idle")

# --- HELPERS ---

func _mat(col: Color, rough: float = 0.7, met: float = 0.05) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = met
	return m

func _plaster_mat(tint: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.albedo_texture = _plaster_noise
	m.roughness = 0.84
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(0.22, 0.22, 0.22)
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
	cm.radial_segments = 12
	mi.mesh = cm
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	return mi
