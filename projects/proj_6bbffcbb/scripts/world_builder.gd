extends Node3D

const NPC_SCRIPT := preload("res://scripts/npc_factory.gd")

const ROUTE_LENGTH: float = 3240.0
const ROAD_HALF_WIDTH: float = 10.5

var _sky_mat: ProceduralSkyMaterial
var _env: Environment
var _sun: DirectionalLight3D
var _lamp_bulb_mat: StandardMaterial3D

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
var _plaster_noise: NoiseTexture2D

func _ready() -> void:
	_setup_environment()
	_setup_materials()
	_build_ground_and_road()
	_build_distant_hills()
	_build_start_town()
	_build_nh44_highway()
	_build_bhopal_outskirts()
	_build_main_bhopal_city()
	# Red Lights ONLY inside Main City intersections (NOT on open highway!)
	_build_traffic_light_at(2620.0)
	_build_traffic_light_at(2960.0)

func _process(delta: float) -> void:
	_anim_time += delta
	_update_golden_hour()
	_update_traffic_lights(delta)
	_update_animated_pads()
	_update_flyover_cars(delta)
	_update_boarding_npcs(delta)
	_update_dhaba_npcs(delta)
	_update_terminal_npcs(delta)

# --- ENVIRONMENT & DYNAMIC GOLDEN HOUR SUNSET ---

func _setup_environment() -> void:
	_env = Environment.new()
	_env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	_sky_mat = ProceduralSkyMaterial.new()
	_sky_mat.sky_top_color = Color(0.20, 0.48, 0.86)
	_sky_mat.sky_horizon_color = Color(0.76, 0.85, 0.94)
	_sky_mat.ground_bottom_color = Color(0.32, 0.42, 0.24)
	_sky_mat.ground_horizon_color = Color(0.76, 0.85, 0.94)
	sky.sky_material = _sky_mat
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	_env.ambient_light_energy = 0.72
	_env.tonemap_mode = Environment.TONE_MAPPER_ACES
	_env.fog_enabled = true
	_env.fog_light_color = Color(0.76, 0.85, 0.94)
	_env.fog_density = 0.0012

	var world_env := WorldEnvironment.new()
	world_env.environment = _env
	add_child(world_env)

	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-46.0, -34.0, 0.0)
	_sun.light_color = Color(1.0, 0.96, 0.88)
	_sun.light_energy = 1.28
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 125.0
	add_child(_sun)

func _update_golden_hour() -> void:
	var t: float = clampf(GameState.route_progress, 0.0, 1.0)
	var sunset_t: float = smoothstep(0.35, 1.0, t)

	var top_col: Color = Color(0.20, 0.48, 0.86).lerp(Color(0.16, 0.22, 0.48), sunset_t)
	var hor_col: Color = Color(0.76, 0.85, 0.94).lerp(Color(0.98, 0.56, 0.30), sunset_t)
	var sun_col: Color = Color(1.0, 0.96, 0.88).lerp(Color(1.0, 0.66, 0.36), sunset_t)

	_sky_mat.sky_top_color = top_col
	_sky_mat.sky_horizon_color = hor_col
	_sky_mat.ground_horizon_color = hor_col
	_env.fog_light_color = hor_col
	_env.ambient_light_energy = lerpf(0.72, 0.58, sunset_t)

	_sun.light_color = sun_col
	_sun.light_energy = lerpf(1.28, 1.05, sunset_t)
	_sun.rotation_degrees.x = lerpf(-46.0, -15.0, sunset_t)

	if _lamp_bulb_mat != null:
		_lamp_bulb_mat.emission_enabled = sunset_t > 0.45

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
	_plaster_noise = _make_noise_texture(0.12, Color(0.84, 0.82, 0.78), Color(1.0, 0.99, 0.96))

	_asphalt_mat = StandardMaterial3D.new()
	_asphalt_mat.albedo_texture = _make_noise_texture(0.11, Color(0.12, 0.13, 0.15), Color(0.22, 0.23, 0.25))
	_asphalt_mat.roughness = 0.86
	_asphalt_mat.uv1_triplanar = true
	_asphalt_mat.uv1_world_triplanar = true
	_asphalt_mat.uv1_scale = Vector3(0.24, 0.24, 0.24)

	_bay_asphalt_mat = StandardMaterial3D.new()
	_bay_asphalt_mat.albedo_texture = _make_noise_texture(0.09, Color(0.24, 0.25, 0.28), Color(0.33, 0.34, 0.37))
	_bay_asphalt_mat.roughness = 0.82
	_bay_asphalt_mat.uv1_triplanar = true
	_bay_asphalt_mat.uv1_world_triplanar = true

	_grass_mat = StandardMaterial3D.new()
	_grass_mat.albedo_texture = _make_noise_texture(0.035, Color(0.24, 0.42, 0.16), Color(0.44, 0.54, 0.24))
	_grass_mat.roughness = 0.95
	_grass_mat.uv1_triplanar = true
	_grass_mat.uv1_world_triplanar = true
	_grass_mat.uv1_scale = Vector3(0.07, 0.07, 0.07)

	_footpath_mat = StandardMaterial3D.new()
	_footpath_mat.albedo_texture = _make_noise_texture(0.14, Color(0.50, 0.48, 0.44), Color(0.64, 0.61, 0.56))
	_footpath_mat.roughness = 0.86
	_footpath_mat.uv1_triplanar = true
	_footpath_mat.uv1_world_triplanar = true

	_divider_yellow_mat = _mat(Color(0.96, 0.78, 0.10), 0.55)
	_divider_black_mat = _mat(Color(0.12, 0.13, 0.15), 0.65)
	_line_white_mat = _mat(Color(0.95, 0.95, 0.93), 0.50)
	_line_yellow_mat = _mat(Color(0.96, 0.80, 0.14), 0.50)

	_window_glass_mat = StandardMaterial3D.new()
	_window_glass_mat.albedo_color = Color(0.10, 0.24, 0.38)
	_window_glass_mat.roughness = 0.10
	_window_glass_mat.metallic = 0.62

	_white_trim_mat = _mat(Color(0.94, 0.93, 0.90), 0.72)
	_railing_mat = _mat(Color(0.18, 0.20, 0.24), 0.45, 0.62)
	_tank_blue_mat = _mat(Color(0.08, 0.42, 0.84), 0.38)

	_shutter_mat = StandardMaterial3D.new()
	_shutter_mat.albedo_texture = _make_noise_texture(0.32, Color(0.24, 0.42, 0.56), Color(0.36, 0.54, 0.68))
	_shutter_mat.metallic = 0.45
	_shutter_mat.roughness = 0.45

	_concrete_mat = StandardMaterial3D.new()
	_concrete_mat.albedo_texture = _make_noise_texture(0.10, Color(0.52, 0.53, 0.55), Color(0.66, 0.67, 0.68))
	_concrete_mat.roughness = 0.88
	_concrete_mat.uv1_triplanar = true
	_concrete_mat.uv1_world_triplanar = true

	_lamp_bulb_mat = StandardMaterial3D.new()
	_lamp_bulb_mat.albedo_color = Color(1.0, 0.92, 0.68)
	_lamp_bulb_mat.emission = Color(1.0, 0.82, 0.42)
	_lamp_bulb_mat.emission_energy_multiplier = 2.6
	_lamp_bulb_mat.emission_enabled = false

# --- 4-LANE HIGHWAY, DIVIDERS & HILLS ---

func _build_ground_and_road() -> void:
	var road_body := StaticBody3D.new()
	road_body.name = "RoadPhysics"
	road_body.add_to_group("road")
	add_child(road_body)

	var ground_col := CollisionShape3D.new()
	var gbox := BoxShape3D.new()
	gbox.size = Vector3(420.0, 1.0, ROUTE_LENGTH + 450.0)
	ground_col.shape = gbox
	ground_col.position = Vector3(0.0, -0.5, ROUTE_LENGTH * 0.5)
	road_body.add_child(ground_col)

	var terrain := _box(self, Vector3(820.0, 0.4, ROUTE_LENGTH + 720.0), Vector3(0.0, -0.22, ROUTE_LENGTH * 0.5), _grass_mat)
	terrain.name = "Terrain"

	# 4-Lane Asphalt Road (21m wide)
	_box(self, Vector3(ROAD_HALF_WIDTH * 2.0, 0.08, ROUTE_LENGTH + 120.0), Vector3(0.0, -0.02, ROUTE_LENGTH * 0.5), _asphalt_mat)

	# Yellow edge lines
	for side in [-1.0, 1.0]:
		_box(self, Vector3(0.24, 0.03, ROUTE_LENGTH + 120.0), Vector3(side * (ROAD_HALF_WIDTH - 0.35), 0.025, ROUTE_LENGTH * 0.5), _line_yellow_mat)

	# Continuous right footpath (-X)
	_box(self, Vector3(4.2, 0.14, ROUTE_LENGTH + 120.0), Vector3(-(ROAD_HALF_WIDTH + 2.1), 0.02, ROUTE_LENGTH * 0.5), _footpath_mat)

	# Left footpath (+X) with clean openings at Petrol Pump, Dhaba, Repair Shop & ISBT bays
	var left_fp_segments: Array = [
		[-40.0, 742.0],
		[818.0, 1182.0],
		[1258.0, 1720.0],
		[1780.0, 3150.0],
		[3230.0, ROUTE_LENGTH + 60.0]
	]
	for seg in left_fp_segments:
		var z0: float = float(seg[0])
		var z1: float = float(seg[1])
		_box(self, Vector3(4.2, 0.14, z1 - z0), Vector3(ROAD_HALF_WIDTH + 2.1, 0.02, (z0 + z1) * 0.5), _footpath_mat)

	# Black-Yellow Center Concrete Dividers (with real collision outside intersections!)
	var div_body := StaticBody3D.new()
	div_body.name = "DividerPhysics"
	add_child(div_body)

	var div_spans: Array = [
		[12.0, 2600.0],
		[2640.0, 2940.0],
		[2980.0, ROUTE_LENGTH - 20.0]
	]
	for sp in div_spans:
		var dz0: float = float(sp[0])
		var dz1: float = float(sp[1])
		var dcol := CollisionShape3D.new()
		var dbox := BoxShape3D.new()
		dbox.size = Vector3(0.76, 0.58, dz1 - dz0)
		dcol.shape = dbox
		dcol.position = Vector3(0.0, 0.29, (dz0 + dz1) * 0.5)
		div_body.add_child(dcol)

	var z: float = 12.0
	var toggle: bool = false
	while z < ROUTE_LENGTH - 16.0:
		if absf(z - 2620.0) > 20.0 and absf(z - 2960.0) > 20.0:
			_box(self, Vector3(0.76, 0.58, 5.6), Vector3(0.0, 0.29, z), _divider_yellow_mat if toggle else _divider_black_mat)
			toggle = not toggle
		z += 6.0

	# White dashed lane markers
	var lz: float = 8.0
	while lz < ROUTE_LENGTH:
		for lx in [5.25, -5.25]:
			_box(self, Vector3(0.24, 0.03, 4.6), Vector3(lx, 0.03, lz), _line_white_mat)
		lz += 14.0

	# Invisible boundary guard walls far outside bays
	for side in [-1.0, 1.0]:
		var wall := StaticBody3D.new()
		var wcol := CollisionShape3D.new()
		var wbox := BoxShape3D.new()
		wbox.size = Vector3(1.0, 6.0, ROUTE_LENGTH + 140.0)
		wcol.shape = wbox
		wcol.position = Vector3(side * 44.0, 3.0, ROUTE_LENGTH * 0.5)
		wall.add_child(wcol)
		add_child(wall)

	var end_wall := StaticBody3D.new()
	var ecol := CollisionShape3D.new()
	var ebox := BoxShape3D.new()
	ebox.size = Vector3(88.0, 6.0, 2.0)
	ecol.shape = ebox
	ecol.position = Vector3(0.0, 3.0, ROUTE_LENGTH + 20.0)
	end_wall.add_child(ecol)
	add_child(end_wall)

func _build_distant_hills() -> void:
	var hill_mat := _mat(Color(0.30, 0.45, 0.25), 0.96)
	var z: float = -100.0
	while z <= ROUTE_LENGTH + 320.0:
		for side in [-1.0, 1.0]:
			var rad: float = randf_range(58.0, 96.0)
			var hgt: float = randf_range(24.0, 52.0)
			var hill := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = rad * 0.26
			cm.bottom_radius = rad
			cm.height = hgt
			cm.radial_segments = 8
			hill.mesh = cm
			hill.material_override = hill_mat
			hill.position = Vector3(side * randf_range(145.0, 195.0), hgt * 0.44, z + randf_range(-25.0, 25.0))
			add_child(hill)
		z += 165.0

# --- ZONE 1: STARTING TOWN / PURANA KASBA (0m .. 420m) ---

func _build_start_town() -> void:
	_create_signboard("SEHORE KASBA -> BHOPAL", Vector3(15.2, 4.2, 20.0), Color(0.92, 0.42, 0.08))

	# Formal Bus Stand A (z = 58)
	_build_bus_stand_shelter(Vector3(13.6, 0.09, 58.0), "KASBA BUS STAND")
	_create_stop_zone("bus_stand_a", "Kasba Bus Stand - Door Kholo, Sawari Khadi Hai!", Vector3(8.4, 1.5, 58.0), Vector3(6.8, 3.5, 16.0), false)
	_spawn_stop_passengers("bus_stand_a", Vector3(12.3, 0.09, 58.0), ["student", "elder", "female", "villager"], true)

	var z: float = 105.0
	var idx: int = 0
	while z <= 410.0:
		if absf(z - 220.0) > 26.0 and absf(z - 350.0) > 22.0:
			_build_indian_house(Vector3(21.5, 0.0, z), -1.0, idx, true)
		_build_indian_house(Vector3(-21.5, 0.0, z + 10.0), 1.0, idx + 3, true)
		_build_street_lamp(Vector3(13.8, 0.0, z - 12.0), -1.0)
		_build_street_lamp(Vector3(-13.8, 0.0, z - 12.0), 1.0)
		idx += 1
		z += 44.0

	_build_indian_mandir(Vector3(21.5, 0.0, 220.0))

	# Roadside pickup outside shops (NO formal bus shelter — waving passenger on road edge!)
	_build_tea_stall(Vector3(16.2, 0.09, 350.0))
	_create_stop_zone("pickup_kasba", "Chai Dukaan Stop - Sawari Haath Hila Rahi Hai!", Vector3(8.4, 1.5, 350.0), Vector3(6.8, 3.5, 16.0), false)
	_spawn_stop_passengers("pickup_kasba", Vector3(12.2, 0.09, 350.0), ["office", "villager", "student"], true)

# --- ZONE 2: OPEN NH-44 HIGHWAY (430m .. 1900m — ZERO RED LIGHTS) ---

func _build_nh44_highway() -> void:
	_create_signboard("NH-44 HIGHWAY -> BHOPAL 2.8 KM", Vector3(15.2, 4.2, 460.0), Color(0.10, 0.48, 0.22))

	var z: float = 500.0
	var step_i: int = 0
	while z <= 1880.0:
		var skip_left: bool = (absf(z - 780.0) < 52.0) or (absf(z - 1220.0) < 52.0) or (absf(z - 1520.0) < 26.0) or (absf(z - 1750.0) < 42.0)
		if not skip_left:
			_build_neem_tree(Vector3(18.0 + randf_range(0.0, 6.5), 0.0, z), randf_range(0.95, 1.48))
			if step_i % 2 == 0:
				_build_bush_cluster(Vector3(15.8, 0.0, z + 11.0))
			if step_i % 3 == 0:
				_build_electric_pole(Vector3(15.2, 0.0, z - 8.0))
			if step_i % 4 == 0:
				var km_val: int = maxi(1, int((ROUTE_LENGTH - z) / 250.0))
				_build_milestone_stone(Vector3(14.6, 0.09, z + 5.0), km_val)

		_build_neem_tree(Vector3(-18.0 - randf_range(0.0, 7.5), 0.0, z + 16.0), randf_range(0.95, 1.50))
		if step_i % 2 == 1:
			_build_bush_cluster(Vector3(-15.8, 0.0, z + 4.0))
		step_i += 1
		z += 38.0

	# --- 1. DRIVE-THROUGH HP PETROL PUMP (z = 780) ---
	_box(self, Vector3(20.0, 0.08, 76.0), Vector3(20.5, 0.04, 780.0), _bay_asphalt_mat)
	_box(self, Vector3(0.36, 0.02, 10.0), Vector3(15.8, 0.09, 750.0), _line_yellow_mat)
	_box(self, Vector3(0.36, 0.02, 10.0), Vector3(15.8, 0.09, 810.0), _line_yellow_mat)
	_build_hp_petrol_pump(Vector3(23.5, 0.08, 780.0))
	_create_signboard("HP PETROL PUMP -> DRIVE IN", Vector3(15.6, 4.5, 742.0), Color(0.08, 0.24, 0.66))
	_create_stop_zone("petrol_pump", "HP Petrol Pump - Diesel Bharne ke liye Fuel Icon dabao", Vector3(15.8, 1.5, 780.0), Vector3(6.4, 4.0, 16.0), true)

	# Speed breaker before Desi Dhaba
	_build_speed_breaker(1168.0)

	# --- 2. APNA DESI DHABA (z = 1220) ---
	_box(self, Vector3(20.0, 0.08, 76.0), Vector3(20.5, 0.04, 1220.0), _bay_asphalt_mat)
	_build_desi_dhaba(Vector3(26.0, 0.08, 1220.0))
	_create_signboard("APNA DESI DHABA - CHAI BREAK", Vector3(15.6, 4.4, 1184.0), Color(0.86, 0.34, 0.08))
	_create_stop_zone("dhaba", "Desi Dhaba - Chai Break ke liye Door Kholo", Vector3(14.8, 1.5, 1220.0), Vector3(7.6, 4.0, 20.0), true)

	# --- 3. HIGHWAY ROADSIDE TEA STALL PICKUP (z = 1520, no formal bus stand!) ---
	_build_tea_stall(Vector3(16.2, 0.09, 1520.0))
	_create_stop_zone("pickup_highway", "Highway Kinare Sawari Khadi Hai!", Vector3(8.4, 1.5, 1520.0), Vector3(6.8, 3.5, 16.0), false)
	_spawn_stop_passengers("pickup_highway", Vector3(12.2, 0.09, 1520.0), ["elder", "female", "villager"], true)

	# --- 4. HIGHWAY MECHANIC & REPAIR SHOP (z = 1750) ---
	_box(self, Vector3(19.0, 0.08, 60.0), Vector3(20.0, 0.04, 1750.0), _bay_asphalt_mat)
	_build_repair_shop(Vector3(24.0, 0.08, 1750.0))
	_create_stop_zone("repair_shop", "Mechanic Repair Shop - Bus Repair", Vector3(15.2, 1.5, 1750.0), Vector3(7.5, 4.0, 18.0), true)

# --- ZONE 3: GRADUAL BHOPAL OUTSKIRTS (1920m .. 2480m) ---

func _build_bhopal_outskirts() -> void:
	_create_signboard("BHOPAL CITY LIMITS • DHEERE CHALAYEIN", Vector3(15.2, 4.3, 1920.0), Color(0.14, 0.38, 0.72))

	var z: float = 1965.0
	var idx: int = 0
	while z <= 2440.0:
		if absf(z - 2180.0) > 24.0:
			if idx % 3 == 0:
				_build_auto_mechanic_shop(Vector3(21.5, 0.0, z), -1.0, idx)
			else:
				_build_indian_house(Vector3(22.0, 0.0, z), -1.0, idx, true)

		if idx % 3 == 1:
			_build_auto_mechanic_shop(Vector3(-21.5, 0.0, z + 10.0), 1.0, idx + 1)
		else:
			_build_indian_house(Vector3(-22.0, 0.0, z + 10.0), 1.0, idx + 2, true)

		_build_street_lamp(Vector3(13.8, 0.0, z - 12.0), -1.0)
		_build_street_lamp(Vector3(-13.8, 0.0, z - 12.0), 1.0)
		idx += 1
		z += 48.0

	# Street-food Panipuri Thelas with standing customers!
	_build_panipuri_thela(Vector3(15.2, 0.09, 2035.0), -1.0)
	_build_panipuri_thela(Vector3(15.2, 0.09, 2170.0), -1.0)
	_build_auto_mechanic_shop(Vector3(22.2, 0.0, 2185.0), -1.0, 7)

	# Outskirts Roadside Pickup right outside Mechanic & Panipuri Thela (no shelter, waving!)
	_create_stop_zone("pickup_outskirts", "Outskirts Market - Panipuri Thele ke Paas Sawari!", Vector3(8.4, 1.5, 2180.0), Vector3(6.8, 3.5, 16.0), false)
	_spawn_stop_passengers("pickup_outskirts", Vector3(12.2, 0.09, 2180.0), ["student", "female", "office", "elder"], true)

	# Speed Breaker at Main City Entrance
	_build_speed_breaker(2460.0)

# --- ZONE 4: MAIN BHOPAL CITY, FLYOVER BRIDGE & ISBT TERMINAL (2500m .. 3220m) ---

func _build_main_bhopal_city() -> void:
	_create_signboard("WELCOME TO BHOPAL MAIN CITY", Vector3(15.2, 4.4, 2505.0), Color(0.10, 0.34, 0.76))

	# 3D Elevated Flyover Bridge crossing overhead at z = 2780!
	_build_3d_flyover_bridge(2780.0)

	var z: float = 2545.0
	var idx: int = 0
	while z <= 3130.0:
		var near_special: bool = (absf(z - 2620.0) < 26.0) or (absf(z - 2780.0) < 40.0) or (absf(z - 2890.0) < 24.0) or (absf(z - 2960.0) < 26.0)
		if not near_special:
			if idx % 3 == 0:
				_build_shopping_mall(Vector3(24.5, 0.0, z), -1.0, idx)
				_build_detailed_apartment(Vector3(-23.5, 0.0, z), 1.0, idx + 1)
			else:
				_build_detailed_apartment(Vector3(23.5, 0.0, z), -1.0, idx)
				_build_shopping_mall(Vector3(-24.5, 0.0, z), 1.0, idx + 2)
			_build_street_lamp(Vector3(13.8, 0.0, z - 14.0), -1.0)
			_build_street_lamp(Vector3(-13.8, 0.0, z - 14.0), 1.0)
		idx += 1
		z += 48.0

	# City Bus Stop right after the Flyover (z = 2890)
	_build_bus_stand_shelter(Vector3(13.6, 0.09, 2890.0), "MP NAGAR STOP")
	_create_stop_zone("pickup_city", "MP Nagar Stop - City Passengers Khade Hain", Vector3(8.4, 1.5, 2890.0), Vector3(6.8, 3.5, 16.0), false)
	_spawn_stop_passengers("pickup_city", Vector3(12.3, 0.09, 2890.0), ["office", "student", "female", "elder"], true)

	# Final Destination: Bhopal ISBT Terminal (z = 3190)
	_box(self, Vector3(18.0, 0.08, 56.0), Vector3(19.5, 0.04, 3190.0), _bay_asphalt_mat)
	_build_modern_terminal(Vector3(23.5, 0.08, 3190.0))
	_create_signboard("BHOPAL ISBT TERMINAL - STOP HERE", Vector3(15.2, 4.7, 3160.0), Color(0.10, 0.58, 0.28))
	_create_stop_zone("city_b_terminal", "Bhopal ISBT Terminal - Door Khol kar Trip Complete Karo!", Vector3(13.5, 1.5, 3190.0), Vector3(8.5, 4.0, 20.0), true)

# --- 3D FLYOVER BRIDGE WITH LIVE OVERHEAD TRAFFIC ---

func _build_3d_flyover_bridge(z_center: float) -> void:
	var bridge := Node3D.new()
	bridge.position = Vector3(0.0, 0.0, z_center)
	add_child(bridge)

	var deck_y: float = 7.4
	var bridge_w: float = 13.0
	var span_len: float = 96.0

	# Main elevated deck crossing over our 4-lane road
	_box(bridge, Vector3(span_len, 0.95, bridge_w), Vector3(0.0, deck_y, 0.0), _concrete_mat)
	_box(bridge, Vector3(span_len, 0.08, bridge_w - 1.2), Vector3(0.0, deck_y + 0.50, 0.0), _asphalt_mat)
	# Bridge center yellow stripe & side concrete parapets
	_box(bridge, Vector3(span_len, 0.04, 0.24), Vector3(0.0, deck_y + 0.55, 0.0), _line_yellow_mat)
	for sz in [-bridge_w * 0.5 + 0.3, bridge_w * 0.5 - 0.3]:
		_box(bridge, Vector3(span_len, 1.05, 0.45), Vector3(0.0, deck_y + 0.98, sz), _white_trim_mat)

	# Sloped approach ramps on far left (+X) and far right (-X)
	for side in [-1.0, 1.0]:
		var ramp := _box(bridge, Vector3(44.0, 0.90, bridge_w), Vector3(side * 68.5, deck_y * 0.5, 0.0), _concrete_mat)
		ramp.rotation_degrees.z = -9.6 * side

	# Sturdy Concrete Piers with Physics Colliders placed safely outside road edges
	var pier_body := StaticBody3D.new()
	bridge.add_child(pier_body)
	for px in [-14.2, 14.2, -36.0, 36.0]:
		for pz in [-4.0, 4.0]:
			var pier := _cyl(bridge, 0.85, 0.98, deck_y, Vector3(px, deck_y * 0.5, pz), _concrete_mat)
			pier.name = "Pier"
			var col := CollisionShape3D.new()
			var cbox := BoxShape3D.new()
			cbox.size = Vector3(1.8, deck_y, 1.8)
			col.shape = cbox
			col.position = Vector3(px, deck_y * 0.5, pz)
			pier_body.add_child(col)
		# Cross cap beam
		_box(bridge, Vector3(2.2, 0.85, bridge_w - 0.8), Vector3(px, deck_y - 0.72, 0.0), _concrete_mat)

	# Overhead Welcome Board on the Flyover facing oncoming player bus!
	var board_mat := _mat(Color(0.08, 0.42, 0.22), 0.5)
	_box(bridge, Vector3(11.5, 1.8, 0.18), Vector3(0.0, deck_y + 0.95, -bridge_w * 0.5 - 0.12), board_mat)
	var flbl := Label3D.new()
	flbl.text = "BHOPAL RING ROAD FLYOVER  •  NH-44"
	flbl.font_size = 46
	flbl.outline_size = 8
	flbl.modulate = Color(1.0, 1.0, 1.0)
	flbl.position = Vector3(0.0, deck_y + 0.95, -bridge_w * 0.5 - 0.24)
	flbl.rotation_degrees.y = 180.0
	bridge.add_child(flbl)

	# 4 Animated Overhead Cars cruising across the flyover
	var fcols: Array[Color] = [Color(0.86, 0.18, 0.16), Color(0.94, 0.94, 0.96), Color(0.14, 0.42, 0.82), Color(0.92, 0.68, 0.12)]
	for i in range(4):
		var dir_x: float = 1.0 if i % 2 == 0 else -1.0
		var car := Node3D.new()
		var cmat := _mat(fcols[i], 0.3, 0.3)
		_box(car, Vector3(4.2, 0.75, 1.8), Vector3(0.0, 0.58, 0.0), cmat)
		_box(car, Vector3(2.2, 0.62, 1.56), Vector3(-0.2, 1.20, 0.0), _window_glass_mat)
		car.position = Vector3(randf_range(-42.0, 42.0), deck_y + 0.55, 2.8 if dir_x > 0.0 else -2.8)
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

# --- LANDMARK BUILDINGS: HP PETROL PUMP, DHABA, PANIPURI THELA, SHOPS, HOUSES ---

func _build_hp_petrol_pump(pos: Vector3) -> void:
	var pump := Node3D.new()
	pump.position = pos
	add_child(pump)

	var hp_blue := _mat(Color(0.06, 0.24, 0.64), 0.35, 0.2)
	var hp_red := _mat(Color(0.86, 0.14, 0.16), 0.35, 0.15)
	var metal := _mat(Color(0.24, 0.26, 0.30), 0.5, 0.5)

	# Large Drive-Through Canopy (extends over x = 15.8 drive lane!)
	_box(pump, Vector3(13.5, 0.65, 19.0), Vector3(-2.8, 5.8, 0.0), _white_trim_mat)
	_box(pump, Vector3(13.7, 0.42, 19.2), Vector3(-2.8, 6.28, 0.0), hp_blue)
	_box(pump, Vector3(13.75, 0.18, 19.25), Vector3(-2.8, 6.0, 0.0), hp_red)

	var hp_lbl := Label3D.new()
	hp_lbl.text = "HP DIESEL  •  HINDUSTAN PETROLEUM"
	hp_lbl.font_size = 42
	hp_lbl.outline_size = 6
	hp_lbl.modulate = Color.WHITE
	hp_lbl.position = Vector3(-9.72, 6.22, 0.0)
	hp_lbl.rotation_degrees.y = -90.0
	pump.add_child(hp_lbl)

	# Canopy Pillars placed at x = 0 (world x = 23.5) so x = 15.8 drive lane is 100% open!
	for pz in [-6.5, 6.5]:
		_box(pump, Vector3(0.55, 5.6, 0.55), Vector3(0.0, 2.8, pz), hp_blue)
		_box(pump, Vector3(0.55, 5.6, 0.55), Vector3(3.4, 2.8, pz), hp_blue)

	# Fuel Dispenser Island + 2 Diesel Pumps
	_box(pump, Vector3(1.6, 0.24, 15.0), Vector3(-0.2, 0.12, 0.0), _concrete_mat)
	for dz in [-3.2, 3.2]:
		_box(pump, Vector3(0.85, 1.95, 1.05), Vector3(-0.2, 1.15, dz), hp_red)
		_box(pump, Vector3(0.90, 0.48, 0.72), Vector3(-0.2, 1.65, dz), _mat(Color(0.10, 0.14, 0.18), 0.3))
		_box(pump, Vector3(0.12, 0.75, 0.12), Vector3(-0.70, 1.35, dz + 0.35), metal)

	# Back Office Building
	_box(pump, Vector3(4.5, 4.2, 13.0), Vector3(4.2, 2.1, 0.0), _white_trim_mat)
	_box(pump, Vector3(0.15, 1.8, 6.0), Vector3(1.9, 2.1, 0.0), _window_glass_mat)

func _build_desi_dhaba(pos: Vector3) -> void:
	var dh := Node3D.new()
	dh.position = pos
	add_child(dh)

	var wall_mat := _plaster_mat(Color(0.92, 0.76, 0.34))
	var tin_mat := _mat(Color(0.68, 0.22, 0.14), 0.55, 0.35)
	var wood_mat := _mat(Color(0.52, 0.32, 0.16), 0.85)
	var chair_mat := _mat(Color(0.16, 0.62, 0.72), 0.6)

	# Main Dhaba Kitchen Hall
	_box(dh, Vector3(6.0, 4.2, 18.0), Vector3(1.8, 2.1, 0.0), wall_mat)
	# Sloped Tin Verandah Roof
	var tin := _box(dh, Vector3(7.2, 0.18, 19.5), Vector3(-4.2, 3.65, 0.0), tin_mat)
	tin.rotation_degrees.z = 8.0
	for pz in [-8.5, -2.8, 2.8, 8.5]:
		_cyl(dh, 0.10, 0.12, 3.4, Vector3(-7.2, 1.7, pz), _railing_mat)

	# Big Hindi-style Dhaba Signboard on Roof
	_box(dh, Vector3(0.24, 1.5, 10.5), Vector3(-1.3, 4.9, 0.0), _mat(Color(0.14, 0.12, 0.24), 0.5))
	var dlbl := Label3D.new()
	dlbl.text = "APNA DESI DHABA  •  CHAI & PARATHA"
	dlbl.font_size = 44
	dlbl.outline_size = 6
	dlbl.modulate = Color(1.0, 0.84, 0.18)
	dlbl.position = Vector3(-1.46, 4.9, 0.0)
	dlbl.rotation_degrees.y = -90.0
	dh.add_child(dlbl)

	# Cash Counter + Tandoor
	_box(dh, Vector3(1.2, 1.15, 3.4), Vector3(-2.0, 0.58, -5.5), _white_trim_mat)
	_cyl(dh, 0.65, 0.75, 1.05, Vector3(-2.0, 0.52, 5.5), _mat(Color(0.66, 0.34, 0.20), 0.9))

	# Charpais & Tables where disembarked passengers walk to!
	_dhaba_spots.clear()
	for i in range(4):
		var oz: float = -6.0 + float(i) * 4.0
		# Charpai / Cot
		_box(dh, Vector3(1.15, 0.42, 2.0), Vector3(-5.2, 0.24, oz), wood_mat)
		# Round Plastic Table + 2 Chairs
		_cyl(dh, 0.55, 0.55, 0.08, Vector3(-7.6, 0.72, oz), _white_trim_mat)
		_cyl(dh, 0.08, 0.12, 0.72, Vector3(-7.6, 0.36, oz), _white_trim_mat)
		_box(dh, Vector3(0.45, 0.48, 0.45), Vector3(-7.6, 0.24, oz + 0.78), chair_mat)
		_dhaba_spots.append(pos + Vector3(-8.4, 0.09, oz))
		_dhaba_spots.append(pos + Vector3(-6.2, 0.09, oz + 0.9))

func _build_panipuri_thela(pos: Vector3, face_dir: float) -> void:
	var cart := Node3D.new()
	cart.position = pos
	add_child(cart)

	var wood := _mat(Color(0.58, 0.34, 0.14), 0.8)
	var red_cloth := _mat(Color(0.86, 0.14, 0.16), 0.75)
	var yellow_cloth := _mat(Color(0.96, 0.78, 0.12), 0.75)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.85, 0.95, 1.0, 0.35)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	# Wooden Cart Box + 4 Spoked Wheels
	_box(cart, Vector3(1.2, 0.65, 2.1), Vector3(0.0, 0.85, 0.0), wood)
	_box(cart, Vector3(1.24, 0.30, 2.14), Vector3(0.0, 0.68, 0.0), red_cloth)
	for sx in [-0.65, 0.65]:
		for sz in [-0.75, 0.75]:
			var w := _cyl(cart, 0.34, 0.34, 0.08, Vector3(sx, 0.34, sz), _railing_mat)
			w.rotation_degrees.z = 90.0

	# Glass Puri Showcase + Matka Pot
	_box(cart, Vector3(0.65, 0.55, 0.95), Vector3(0.0, 1.45, -0.35), glass)
	_box(cart, Vector3(0.55, 0.32, 0.80), Vector3(0.0, 1.34, -0.35), _mat(Color(0.88, 0.62, 0.24), 0.85))
	var matka := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.24
	sm.height = 0.44
	matka.mesh = sm
	matka.material_override = _mat(Color(0.68, 0.30, 0.16), 0.85)
	matka.position = Vector3(0.0, 1.36, 0.52)
	cart.add_child(matka)

	# 4 Corner Poles + Striped Canopy
	for px in [-0.56, 0.56]:
		for pz in [-0.98, 0.98]:
			_cyl(cart, 0.03, 0.03, 1.25, Vector3(px, 1.80, pz), _railing_mat)
	_box(cart, Vector3(1.45, 0.14, 2.35), Vector3(0.0, 2.44, 0.0), yellow_cloth)

	var lbl := Label3D.new()
	lbl.text = "CHATPATI PANIPURI"
	lbl.font_size = 24
	lbl.outline_size = 5
	lbl.modulate = Color(1.0, 0.94, 0.20)
	lbl.position = Vector3(face_dir * 0.74, 2.44, 0.0)
	lbl.rotation_degrees.y = -90.0 if face_dir < 0.0 else 90.0
	cart.add_child(lbl)

	# Vendor standing behind thela + 2 customers eating around it!
	var vendor := NPC_SCRIPT.new()
	vendor.setup("villager", int(pos.z) % 7)
	vendor.position = Vector3(-face_dir * 0.95, 0.0, 0.0)
	vendor.face_direction(Vector3(face_dir, 0.0, 0.0))
	cart.add_child(vendor)

	for ci in range(2):
		var cust := NPC_SCRIPT.new()
		cust.setup("student" if ci == 0 else "female", int(pos.z) + ci + 2)
		cust.position = Vector3(face_dir * 1.10, 0.0, -0.55 + float(ci) * 1.10)
		cust.face_direction(Vector3(-face_dir, 0.0, 0.0))
		cart.add_child(cust)

func _build_tea_stall(pos: Vector3) -> void:
	var st := Node3D.new()
	st.position = pos
	add_child(st)
	_box(st, Vector3(2.8, 2.6, 3.6), Vector3(0.0, 1.3, 0.0), _plaster_mat(Color(0.86, 0.78, 0.58)))
	_box(st, Vector3(3.4, 0.16, 4.2), Vector3(-0.3, 2.7, 0.0), _mat(Color(0.22, 0.42, 0.68), 0.5))
	_box(st, Vector3(0.6, 0.95, 2.2), Vector3(-1.5, 0.48, 0.0), _mat(Color(0.50, 0.30, 0.16), 0.8))
	var lbl := Label3D.new()
	lbl.text = "CHAI • SAMOSA"
	lbl.font_size = 28
	lbl.modulate = Color(1.0, 0.90, 0.25)
	lbl.position = Vector3(-1.8, 2.3, 0.0)
	lbl.rotation_degrees.y = -90.0
	st.add_child(lbl)

func _build_auto_mechanic_shop(pos: Vector3, face_dir: float, variant: int) -> void:
	var shop := Node3D.new()
	shop.position = pos
	add_child(shop)

	var wall_m := _plaster_mat(Color(0.76, 0.80, 0.82) if variant % 2 == 0 else Color(0.88, 0.82, 0.72))
	var sign_col := Color(0.12, 0.34, 0.70) if variant % 2 == 0 else Color(0.78, 0.18, 0.14)
	var sign_txt := "SHARMA AUTO PARTS & TYRES" if variant % 2 == 0 else "RAJU MOTOR MECHANIC"

	_box(shop, Vector3(9.0, 5.2, 13.0), Vector3(0.0, 2.6, 0.0), wall_m)
	var fx: float = face_dir * 4.55

	# Wide garage shutter + open bay
	_box(shop, Vector3(0.18, 3.1, 4.2), Vector3(fx, 1.55, -2.8), _shutter_mat)
	_box(shop, Vector3(0.18, 3.1, 4.2), Vector3(fx, 1.55, 2.8), _mat(Color(0.12, 0.13, 0.16), 0.9))

	# Shop Sign Board
	_box(shop, Vector3(0.26, 1.15, 11.2), Vector3(fx + face_dir * 0.14, 3.85, 0.0), _mat(sign_col, 0.5))
	var lbl := Label3D.new()
	lbl.text = sign_txt
	lbl.font_size = 34
	lbl.outline_size = 6
	lbl.modulate = Color.WHITE
	lbl.position = Vector3(fx + face_dir * 0.32, 3.85, 0.0)
	lbl.rotation_degrees.y = -90.0 if face_dir < 0.0 else 90.0
	shop.add_child(lbl)

	# Stacked black tyres outside the mechanic shop
	var tire_m := _mat(Color(0.10, 0.10, 0.12), 0.9)
	for ty in [0.18, 0.54, 0.90]:
		_cyl(shop, 0.42, 0.42, 0.28, Vector3(fx + face_dir * 1.15, ty, 5.2), tire_m)

func _build_indian_house(pos: Vector3, face_dir: float, variant: int, add_life: bool) -> void:
	var h := Node3D.new()
	h.position = pos
	add_child(h)

	var palettes: Array[Color] = [
		Color(0.95, 0.86, 0.66),
		Color(0.86, 0.74, 0.64),
		Color(0.78, 0.88, 0.82),
		Color(0.92, 0.80, 0.74),
		Color(0.82, 0.86, 0.94)
	]
	var wall_m := _plaster_mat(palettes[variant % palettes.size()])
	var floors: int = 2 + (variant % 2)
	var floor_h: float = 3.35
	var total_h: float = float(floors) * floor_h
	var w_x: float = 9.8
	var d_z: float = 12.6

	_box(h, Vector3(w_x, total_h, d_z), Vector3(0.0, total_h * 0.5, 0.0), wall_m)
	# Parapet wall on rooftop
	_box(h, Vector3(w_x + 0.2, 0.85, d_z + 0.2), Vector3(0.0, total_h + 0.42, 0.0), _plaster_mat(palettes[variant % palettes.size()].darkened(0.16)))

	var fx: float = face_dir * (w_x * 0.5)

	# Ground floor shop shutters + door
	_box(h, Vector3(0.18, 2.55, 3.6), Vector3(fx + face_dir * 0.08, 1.32, -2.6), _shutter_mat)
	_box(h, Vector3(0.18, 2.35, 1.4), Vector3(fx + face_dir * 0.08, 1.22, 3.2), _mat(Color(0.42, 0.24, 0.12), 0.75))

	# Upper floors: Balcony, Railing, Recessed Windows + Sunshades
	for f in range(1, floors):
		var fy: float = float(f) * floor_h
		_box(h, Vector3(1.25, 0.18, 8.6), Vector3(fx + face_dir * 0.60, fy + 0.06, 0.0), _white_trim_mat)
		_box(h, Vector3(0.10, 0.98, 8.6), Vector3(fx + face_dir * 1.18, fy + 0.58, 0.0), _railing_mat)
		for wz in [-3.4, 3.4]:
			_add_window_assembly(h, Vector3(fx + face_dir * 0.05, fy + 1.65, wz), true)

	# Rooftop Sintex Water Tank
	_cyl(h, 0.72, 0.72, 1.45, Vector3(-face_dir * 1.8, total_h + 1.0, -3.0), _tank_blue_mat)

	# Clothesline (Sukhte Hue Kapde) on Rooftop or Balcony!
	if add_life:
		var line_y: float = total_h + 1.45
		var line_x: float = fx - face_dir * 1.1
		_cyl(h, 0.04, 0.04, 1.4, Vector3(line_x, total_h + 0.9, -4.2), _railing_mat)
		_cyl(h, 0.04, 0.04, 1.4, Vector3(line_x, total_h + 0.9, 4.2), _railing_mat)
		_box(h, Vector3(0.03, 0.03, 8.4), Vector3(line_x, line_y, 0.0), _railing_mat)
		var cloth_cols: Array[Color] = [Color(0.90, 0.22, 0.28), Color(0.96, 0.94, 0.88), Color(0.20, 0.58, 0.88), Color(0.96, 0.74, 0.14)]
		for ci in range(4):
			var cz: float = -3.0 + float(ci) * 2.0
			_box(h, Vector3(0.06, 0.75, 0.68), Vector3(line_x, line_y - 0.40, cz), _mat(cloth_cols[(variant + ci) % cloth_cols.size()], 0.88))

		# Occasional Person Standing on the 1st Floor Balcony watching traffic!
		if variant % 2 == 0:
			var watcher := NPC_SCRIPT.new()
			watcher.setup("female" if variant % 4 == 0 else "elder", variant + 5)
			watcher.position = Vector3(fx + face_dir * 0.58, floor_h + 0.16, 0.8)
			watcher.face_direction(Vector3(face_dir, 0.0, 0.0))
			h.add_child(watcher)

func _build_detailed_apartment(pos: Vector3, face_dir: float, variant: int) -> void:
	var bld := Node3D.new()
	bld.position = pos
	add_child(bld)

	var palettes: Array[Color] = [
		Color(0.94, 0.89, 0.78),
		Color(0.84, 0.74, 0.66),
		Color(0.80, 0.87, 0.93),
		Color(0.90, 0.85, 0.72)
	]
	var wall_m := _plaster_mat(palettes[variant % palettes.size()])
	var floors: int = 4 + (variant % 3)
	var floor_h: float = 3.4
	var total_h: float = float(floors) * floor_h
	var w_x: float = 11.2
	var d_z: float = 15.0

	_box(bld, Vector3(w_x, total_h, d_z), Vector3(0.0, total_h * 0.5, 0.0), wall_m)
	_box(bld, Vector3(w_x + 0.3, 0.9, d_z + 0.3), Vector3(0.0, total_h + 0.45, 0.0), _plaster_mat(palettes[variant % palettes.size()].darkened(0.2)))
	_cyl(bld, 0.85, 0.85, 1.6, Vector3(-face_dir * 2.0, total_h + 1.1, 2.8), _tank_blue_mat)

	var fx: float = face_dir * (w_x * 0.5)
	for sz in [-4.5, 0.0, 4.5]:
		_box(bld, Vector3(0.18, 2.6, 3.2), Vector3(fx + face_dir * 0.08, 1.35, sz), _shutter_mat)

	for f in range(1, floors):
		var fy: float = float(f) * floor_h
		_box(bld, Vector3(w_x + 0.45, 0.22, d_z + 0.45), Vector3(0.0, fy, 0.0), _white_trim_mat)
		_box(bld, Vector3(1.3, 0.18, 4.6), Vector3(fx + face_dir * 0.62, fy + 0.08, 0.0), _white_trim_mat)
		_box(bld, Vector3(0.10, 1.0, 4.6), Vector3(fx + face_dir * 1.22, fy + 0.60, 0.0), _railing_mat)
		for wz in [-4.6, 4.6]:
			_add_window_assembly(bld, Vector3(fx + face_dir * 0.05, fy + 1.65, wz), true)

func _build_shopping_mall(pos: Vector3, face_dir: float, variant: int) -> void:
	var mall := Node3D.new()
	mall.position = pos
	add_child(mall)

	var mall_names: Array[String] = ["DB CITY MALL", "BHOPAL CENTRAL PLAZA", "AURA SHOPPING MALL"]
	var accent_cols: Array[Color] = [Color(0.12, 0.42, 0.82), Color(0.76, 0.18, 0.38), Color(0.14, 0.58, 0.46)]
	var accent_m := _mat(accent_cols[variant % accent_cols.size()], 0.35, 0.25)

	_box(mall, Vector3(13.0, 13.5, 22.0), Vector3(0.0, 6.75, 0.0), _concrete_mat)
	var fx: float = face_dir * 6.55
	# Large modern glass atrium facade
	_box(mall, Vector3(0.16, 10.2, 18.0), Vector3(fx, 6.2, 0.0), _window_glass_mat)
	# Accent frame bands
	_box(mall, Vector3(0.32, 1.8, 22.4), Vector3(fx + face_dir * 0.10, 12.6, 0.0), accent_m)
	_box(mall, Vector3(0.32, 0.5, 22.4), Vector3(fx + face_dir * 0.10, 4.2, 0.0), accent_m)

	var mlbl := Label3D.new()
	mlbl.text = mall_names[variant % mall_names.size()]
	mlbl.font_size = 52
	mlbl.outline_size = 8
	mlbl.modulate = Color(1.0, 0.94, 0.35)
	mlbl.position = Vector3(fx + face_dir * 0.34, 12.6, 0.0)
	mlbl.rotation_degrees.y = -90.0 if face_dir < 0.0 else 90.0
	mall.add_child(mlbl)

func _build_bus_stand_shelter(pos: Vector3, title: String) -> void:
	var sh := Node3D.new()
	sh.position = pos
	add_child(sh)

	var roof_m := _mat(Color(0.10, 0.38, 0.72), 0.4, 0.25)
	var bench_m := _mat(Color(0.62, 0.36, 0.16), 0.75)

	# Parallel to footpath along Z-axis (depth X = 2.0m, length Z = 7.4m)
	_box(sh, Vector3(2.2, 0.18, 7.6), Vector3(0.0, 3.15, 0.0), roof_m)
	_box(sh, Vector3(0.12, 2.7, 7.2), Vector3(0.95, 1.50, 0.0), _white_trim_mat)
	for pz in [-3.4, 3.4]:
		_cyl(sh, 0.08, 0.08, 3.1, Vector3(-0.85, 1.55, pz), _railing_mat)
		_cyl(sh, 0.08, 0.08, 3.1, Vector3(0.90, 1.55, pz), _railing_mat)
	# Waiting bench
	_box(sh, Vector3(0.55, 0.45, 5.2), Vector3(0.45, 0.26, 0.0), bench_m)

	var lbl := Label3D.new()
	lbl.text = title
	lbl.font_size = 30
	lbl.outline_size = 5
	lbl.modulate = Color.WHITE
	lbl.position = Vector3(-1.14, 3.15, 0.0)
	lbl.rotation_degrees.y = -90.0
	sh.add_child(lbl)

func _add_window_assembly(parent: Node3D, pos: Vector3, along_z: bool) -> void:
	_box(parent, Vector3(0.16, 1.45, 1.75) if along_z else Vector3(1.75, 1.45, 0.16), pos, _white_trim_mat)
	_box(parent, Vector3(0.20, 1.22, 1.50) if along_z else Vector3(1.50, 1.22, 0.20), pos, _window_glass_mat)
	_box(parent, Vector3(0.55, 0.12, 1.95) if along_z else Vector3(1.95, 0.12, 0.55), pos + Vector3(0.0, 0.78, 0.0), _white_trim_mat)

func _build_indian_mandir(pos: Vector3) -> void:
	var m := Node3D.new()
	m.position = pos
	add_child(m)

	var wall_m := _plaster_mat(Color(0.96, 0.90, 0.78))
	var saffron := _mat(Color(0.95, 0.42, 0.08), 0.6)

	_box(m, Vector3(7.0, 1.0, 7.0), Vector3(0.0, 0.5, 0.0), wall_m)
	_box(m, Vector3(5.2, 3.6, 5.2), Vector3(0.0, 2.8, 0.0), wall_m)

	var spire := _cyl(m, 0.25, 2.6, 4.6, Vector3(0.0, 6.8, 0.0), saffron)
	(spire.mesh as CylinderMesh).radial_segments = 4
	spire.rotation_degrees.y = 45.0

	_cyl(m, 0.05, 0.05, 2.2, Vector3(0.0, 9.8, 0.0), _white_trim_mat)
	_box(m, Vector3(1.1, 0.65, 0.06), Vector3(0.55, 10.5, 0.0), saffron)
	_create_signboard("SHRI RAM MANDIR", pos + Vector3(-5.2, 3.4, -3.5), Color(0.92, 0.38, 0.06))

func _build_repair_shop(pos: Vector3) -> void:
	var shop := Node3D.new()
	shop.position = pos
	add_child(shop)
	_box(shop, Vector3(5.2, 4.8, 13.5), Vector3(2.2, 2.4, 0.0), _plaster_mat(Color(0.36, 0.40, 0.46)))
	_box(shop, Vector3(11.0, 0.4, 14.5), Vector3(-0.8, 5.2, 0.0), _mat(Color(0.14, 0.36, 0.68), 0.45, 0.35))
	_create_signboard("BUS REPAIR & SERVICE", pos + Vector3(-7.6, 4.6, -6.5), Color(0.15, 0.40, 0.78))

func _build_modern_terminal(pos: Vector3) -> void:
	var term := Node3D.new()
	term.position = pos
	add_child(term)
	var roof_m := _mat(Color(0.10, 0.44, 0.76), 0.35, 0.3)
	_box(term, Vector3(12.5, 0.55, 32.0), Vector3(-2.5, 6.0, 0.0), roof_m)
	_box(term, Vector3(6.0, 5.8, 28.0), Vector3(4.5, 2.9, 0.0), _concrete_mat)
	_box(term, Vector3(0.18, 3.6, 22.0), Vector3(1.45, 2.5, 0.0), _window_glass_mat)
	for pz in [-12.0, -4.0, 4.0, 12.0]:
		_cyl(term, 0.28, 0.32, 6.0, Vector3(-7.8, 3.0, pz), _white_trim_mat)

	var tlbl := Label3D.new()
	tlbl.text = "BHOPAL ISBT  •  INTER-STATE BUS TERMINAL"
	tlbl.font_size = 54
	tlbl.outline_size = 8
	tlbl.modulate = Color(1.0, 0.90, 0.22)
	tlbl.position = Vector3(-8.85, 6.1, 0.0)
	tlbl.rotation_degrees.y = -90.0
	term.add_child(tlbl)

# --- ROADSIDE DETAILS: TREES, BUSHES, POLES, MILESTONES, SPEED BREAKERS ---

func _build_neem_tree(pos: Vector3, s: float) -> void:
	var tree := Node3D.new()
	tree.position = pos
	tree.scale = Vector3.ONE * s
	add_child(tree)

	var trunk_m := _mat(Color(0.30, 0.20, 0.12), 0.92)
	var leaf_m := _mat(Color(0.15 + randf_range(-0.03, 0.05), 0.40 + randf_range(-0.05, 0.08), 0.14), 0.85)
	_cyl(tree, 0.22, 0.38, 4.4, Vector3(0.0, 2.2, 0.0), trunk_m)

	var puffs: Array = [
		{"p": Vector3(0.0, 5.4, 0.0), "r": 2.4},
		{"p": Vector3(1.4, 4.7, 0.7), "r": 1.7},
		{"p": Vector3(-1.3, 4.8, -0.6), "r": 1.8},
		{"p": Vector3(0.3, 6.4, -0.4), "r": 1.6}
	]
	for pf in puffs:
		var crown := MeshInstance3D.new()
		var sm := SphereMesh.new()
		var rad: float = float(pf["r"])
		sm.radius = rad
		sm.height = rad * 1.6
		sm.radial_segments = 10
		sm.rings = 6
		crown.mesh = sm
		crown.material_override = leaf_m
		crown.position = pf["p"]
		tree.add_child(crown)

func _build_bush_cluster(pos: Vector3) -> void:
	var bmat := _mat(Color(0.18, 0.48, 0.16), 0.9)
	for ox in [-0.7, 0.0, 0.8]:
		var bush := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = randf_range(0.65, 1.05)
		sm.height = sm.radius * 1.3
		sm.radial_segments = 8
		sm.rings = 5
		bush.mesh = sm
		bush.material_override = bmat
		bush.position = pos + Vector3(ox, sm.radius * 0.45, randf_range(-0.6, 0.6))
		add_child(bush)

func _build_electric_pole(pos: Vector3) -> void:
	var pmat := _mat(Color(0.55, 0.56, 0.58), 0.8)
	_box(self, Vector3(0.24, 7.2, 0.24), pos + Vector3(0.0, 3.6, 0.0), pmat)
	_box(self, Vector3(1.6, 0.14, 0.14), pos + Vector3(0.0, 6.8, 0.0), pmat)

func _build_milestone_stone(pos: Vector3, km_left: int) -> void:
	var stone := Node3D.new()
	stone.position = pos
	add_child(stone)
	_box(stone, Vector3(0.45, 0.65, 0.75), Vector3(0.0, 0.32, 0.0), _white_trim_mat)
	_box(stone, Vector3(0.47, 0.28, 0.77), Vector3(0.0, 0.76, 0.0), _divider_yellow_mat)
	var lbl := Label3D.new()
	lbl.text = "NH-44\n%d KM" % km_left
	lbl.font_size = 24
	lbl.modulate = Color(0.10, 0.10, 0.12)
	lbl.position = Vector3(-0.25, 0.38, 0.0)
	lbl.rotation_degrees.y = -90.0
	stone.add_child(lbl)

func _build_street_lamp(pos: Vector3, arm_dir: float) -> void:
	var mat := _mat(Color(0.26, 0.28, 0.32), 0.6, 0.4)
	_cyl(self, 0.08, 0.12, 6.4, pos + Vector3(0.0, 3.2, 0.0), mat)
	_box(self, Vector3(2.2, 0.12, 0.12), pos + Vector3(arm_dir * 1.0, 6.35, 0.0), mat)
	_box(self, Vector3(0.45, 0.12, 0.24), pos + Vector3(arm_dir * 1.9, 6.26, 0.0), _lamp_bulb_mat)

func _build_speed_breaker(z_pos: float) -> void:
	# Visual yellow-black raised rumble strip across left carriageway (+X)
	var x: float = 1.2
	var tog: bool = true
	while x < ROAD_HALF_WIDTH - 0.5:
		_box(self, Vector3(1.1, 0.10, 0.90), Vector3(x, 0.05, z_pos), _divider_yellow_mat if tog else _divider_black_mat)
		tog = not tog
		x += 1.15

	var area := Area3D.new()
	area.position = Vector3(5.4, 0.6, z_pos)
	area.monitoring = true
	area.monitorable = false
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

# --- TRAFFIC LIGHTS (MAIN CITY ONLY) ---

func _build_traffic_light_at(z_pos: float) -> void:
	var pole := Node3D.new()
	pole.position = Vector3(11.6, 0.0, z_pos)
	add_child(pole)

	var dark_m := _mat(Color(0.14, 0.15, 0.18), 0.5, 0.4)
	_cyl(pole, 0.12, 0.16, 6.0, Vector3(0.0, 3.0, 0.0), dark_m)
	_box(pole, Vector3(0.68, 1.75, 0.45), Vector3(-0.35, 5.4, 0.0), dark_m)

	var red_mat := _mat(Color(0.35, 0.05, 0.05), 0.4)
	red_mat.emission = Color(1.0, 0.12, 0.08)
	red_mat.emission_energy_multiplier = 2.4

	var green_mat := _mat(Color(0.05, 0.35, 0.10), 0.4)
	green_mat.emission = Color(0.10, 1.0, 0.25)
	green_mat.emission_energy_multiplier = 2.4

	var bm := SphereMesh.new()
	bm.radius = 0.22
	bm.height = 0.44

	var r_bulb := MeshInstance3D.new()
	r_bulb.mesh = bm
	r_bulb.material_override = red_mat
	r_bulb.position = Vector3(-0.35, 5.8, -0.22)
	pole.add_child(r_bulb)

	var g_bulb := MeshInstance3D.new()
	g_bulb.mesh = bm
	g_bulb.material_override = green_mat
	g_bulb.position = Vector3(-0.35, 5.0, -0.22)
	pole.add_child(g_bulb)

	_traffic_lights.append({
		"z": z_pos,
		"timer": randf_range(0.0, 14.0),
		"is_red": false,
		"red_mat": red_mat,
		"green_mat": green_mat
	})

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

# --- INTERACTIVE ZONES & ANIMATED GREEN PARKING BOXES ---

func _create_signboard(text: String, pos: Vector3, bg_col: Color) -> void:
	var board := Node3D.new()
	board.position = pos
	add_child(board)

	_box(board, Vector3(6.2, 1.35, 0.16), Vector3.ZERO, _mat(bg_col, 0.5))
	var lbl := Label3D.new()
	lbl.text = text
	lbl.font_size = 38
	lbl.outline_size = 8
	lbl.modulate = Color.WHITE
	lbl.position = Vector3(0.0, 0.0, -0.12)
	lbl.rotation_degrees.y = 180.0
	board.add_child(lbl)

	_cyl(board, 0.09, 0.11, pos.y, Vector3(0.0, -pos.y * 0.5, 0.0), _railing_mat)

func _create_stop_zone(zone_id: String, label: String, pos: Vector3, sz: Vector3, is_green: bool) -> void:
	var area := Area3D.new()
	area.position = pos
	area.monitoring = true
	area.monitorable = false
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = sz
	col.shape = box
	area.add_child(col)

	var mmat := StandardMaterial3D.new()
	if is_green:
		mmat.albedo_color = Color(0.10, 0.92, 0.32, 0.42)
		mmat.emission = Color(0.12, 1.0, 0.36)
	else:
		mmat.albedo_color = Color(1.0, 0.85, 0.10, 0.32)
		mmat.emission = Color(1.0, 0.82, 0.05)
	mmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mmat.emission_enabled = true

	_box(area, Vector3(sz.x - 0.6, 0.05, sz.z - 0.6), Vector3(0.0, -pos.y + 0.09, 0.0), mmat)

	if is_green:
		var hx: float = (sz.x - 0.8) * 0.5
		var hz: float = (sz.z - 0.8) * 0.5
		for cx in [-hx, hx]:
			for cz in [-hz, hz]:
				_cyl(area, 0.14, 0.14, 1.15, Vector3(cx, -pos.y + 0.62, cz), mmat)
		_animated_pads.append({"mat": mmat, "phase": randf_range(0.0, TAU)})

	area.body_entered.connect(_on_zone_entered.bind(zone_id, label))
	area.body_exited.connect(_on_zone_exited.bind(zone_id))
	add_child(area)

func _update_animated_pads() -> void:
	for item in _animated_pads:
		var pulse: float = 0.5 + 0.5 * sin(_anim_time * 4.2 + float(item["phase"]))
		var sm: StandardMaterial3D = item["mat"] as StandardMaterial3D
		sm.emission_energy_multiplier = lerpf(0.7, 2.3, pulse)
		sm.albedo_color.a = lerpf(0.28, 0.58, pulse)

func _on_zone_entered(body: Node3D, zone_id: String, label: String) -> void:
	if body is VehicleBody3D:
		GameState.set_zone(zone_id, label)

func _on_zone_exited(body: Node3D, zone_id: String) -> void:
	if body is VehicleBody3D and GameState.current_zone == zone_id:
		GameState.set_zone("", "")

# --- PASSENGER SPAWNING, WAVING, BOARDING & REAL SEATING ---

func _spawn_stop_passengers(zone_id: String, base_pos: Vector3, roles: Array[String], has_waver: bool) -> void:
	var arr: Array[Dictionary] = []
	for i in range(roles.size()):
		var npc := NPC_SCRIPT.new()
		npc.setup(roles[i], i + zone_id.length())
		add_child(npc)

		var is_waver: bool = has_waver and (i == 0)
		if is_waver:
			# First passenger steps slightly off footpath edge and waves hand toward approaching bus!
			npc.position = Vector3(ROAD_HALF_WIDTH + 0.55, 0.09, base_pos.z - 2.6)
			npc.face_direction(Vector3(-0.35, 0.0, -1.0))
			npc.set_anim_state("wave")
		else:
			var offset := Vector3(randf_range(0.0, 0.75), 0.0, (float(i) - 1.5) * 1.45)
			npc.position = base_pos + offset
			npc.face_direction(Vector3(-1.0, 0.0, 0.0))
			npc.set_anim_state("idle")

		arr.append({
			"npc": npc,
			"state": "waiting",
			"seat_idx": -1,
			"step_t": 0.0,
			"step_from": Vector3.ZERO
		})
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
			var goal: Vector3 = _boarding_bus.get_door_outside_pos()
			if npc.walk_toward(goal, delta, 0.42):
				var s_idx: int = _boarding_bus.claim_free_seat(npc)
				if s_idx == -1:
					item["state"] = "waiting"
					npc.set_anim_state("idle")
					GameState.show_toast("Bus ki saari seats full ho gayi hain!")
				else:
					item["seat_idx"] = s_idx
					item["state"] = "step_in"
					item["step_t"] = 0.0
					item["step_from"] = npc.global_position
					npc.set_anim_state("walk")

		elif st == "step_in":
			item["step_t"] = float(item["step_t"]) + delta * 1.9
			var t_val: float = clampf(float(item["step_t"]), 0.0, 1.0)
			var entry_p: Vector3 = _boarding_bus.get_door_entry_pos()
			npc.global_position = (item["step_from"] as Vector3).lerp(entry_p, t_val)
			npc.face_direction(entry_p - (item["step_from"] as Vector3))
			if t_val >= 1.0:
				item["state"] = "walk_aisle"
				item["step_t"] = 0.0
				item["step_from"] = entry_p

		elif st == "walk_aisle":
			var s_idx: int = int(item["seat_idx"])
			var aisle_p: Vector3 = _boarding_bus.get_aisle_world_pos(s_idx)
			var dist_a: float = npc.global_position.distance_to(aisle_p)
			if dist_a <= 0.25:
				_seat_npc_inside_bus(npc, _boarding_bus, s_idx, true)
				item["state"] = "seated"
			else:
				var dir_a: Vector3 = (aisle_p - npc.global_position) / dist_a
				npc.global_position += dir_a * minf(2.4 * delta, dist_a)
				npc.face_direction(dir_a)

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

# --- DHABA BREAK: PASSENGERS GET UP FROM SEATS, EXIT & RETURN ---

func start_dhaba_break_walk(bus_ref: Node3D) -> void:
	_dhaba_bus = bus_ref
	_dhaba_returning = false
	_dhaba_walkers.clear()
	_dhaba_release_timer = 0.2
	GameState.dhaba_break_active = true
	SoundManager.play_dhaba_stop_voice()

	var seated: Array[Node3D] = bus_ref.get_seated_passengers()
	var max_exit: int = mini(seated.size(), _dhaba_spots.size())
	for i in range(max_exit):
		var npc: Node3D = seated[i]
		_dhaba_walkers.append({
			"npc": npc,
			"seat_idx": int(npc.seat_index),
			"spot": _dhaba_spots[i],
			"state": "wait_exit",
			"step_t": 0.0,
			"step_from": Vector3.ZERO
		})

func start_dhaba_return_walk(bus_ref: Node3D) -> void:
	if _dhaba_returning:
		return
	_dhaba_bus = bus_ref
	_dhaba_returning = true
	_dhaba_release_timer = 0.1
	SoundManager.play_dhaba_return_dialogue()

	for item in _dhaba_walkers:
		var st: String = String(item["state"])
		if st == "wait_exit":
			item["state"] = "seated_again"
		elif st != "seated_again":
			item["state"] = "queue_return"

func force_finish_dhaba_break(bus_ref: Node3D) -> void:
	for item in _dhaba_walkers:
		var st: String = String(item["state"])
		if st != "seated_again":
			var npc: Node3D = item["npc"] as Node3D
			var s_idx: int = int(item["seat_idx"])
			if is_instance_valid(npc) and is_instance_valid(bus_ref):
				_seat_npc_inside_bus(npc, bus_ref, s_idx, false)
			item["state"] = "seated_again"
	_dhaba_walkers.clear()
	_dhaba_returning = false
	GameState.dhaba_break_active = false

func _update_dhaba_npcs(delta: float) -> void:
	if _dhaba_walkers.is_empty() or not is_instance_valid(_dhaba_bus):
		return

	_dhaba_release_timer -= delta
	if not _dhaba_returning:
		if _dhaba_release_timer <= 0.0:
			for item in _dhaba_walkers:
				if String(item["state"]) == "wait_exit":
					var npc: Node3D = item["npc"] as Node3D
					var aisle_p: Vector3 = _dhaba_bus.get_aisle_world_pos(int(item["seat_idx"]))
					_reparent_to_world(npc, aisle_p)
					npc.set_anim_state("walk")
					item["state"] = "exit_aisle"
					_dhaba_release_timer = 0.72
					break
	else:
		if _dhaba_release_timer <= 0.0:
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
			var entry_p: Vector3 = _dhaba_bus.get_door_entry_pos()
			var d: float = npc.global_position.distance_to(entry_p)
			if d <= 0.25:
				item["state"] = "exit_step"
				item["step_t"] = 0.0
				item["step_from"] = entry_p
			else:
				var dir_e: Vector3 = (entry_p - npc.global_position) / d
				npc.global_position += dir_e * minf(2.3 * delta, d)
				npc.face_direction(dir_e)

		elif st == "exit_step":
			item["step_t"] = float(item["step_t"]) + delta * 1.9
			var t_val: float = clampf(float(item["step_t"]), 0.0, 1.0)
			var out_p: Vector3 = _dhaba_bus.get_door_outside_pos()
			npc.global_position = (item["step_from"] as Vector3).lerp(out_p, t_val)
			npc.face_direction(out_p - (item["step_from"] as Vector3))
			if t_val >= 1.0:
				item["state"] = "walk_to_dhaba"

		elif st == "walk_to_dhaba":
			if npc.walk_toward(item["spot"], delta, 0.42):
				item["state"] = "at_dhaba"
				npc.face_direction(Vector3(1.0, 0.0, 0.0))
				npc.set_anim_state("idle")

		elif st == "ret_to_door":
			var out_p: Vector3 = _dhaba_bus.get_door_outside_pos()
			if npc.walk_toward(out_p, delta, 0.42):
				item["state"] = "ret_step"
				item["step_t"] = 0.0
				item["step_from"] = npc.global_position

		elif st == "ret_step":
			item["step_t"] = float(item["step_t"]) + delta * 2.0
			var t_val: float = clampf(float(item["step_t"]), 0.0, 1.0)
			var entry_p: Vector3 = _dhaba_bus.get_door_entry_pos()
			npc.global_position = (item["step_from"] as Vector3).lerp(entry_p, t_val)
			npc.face_direction(entry_p - (item["step_from"] as Vector3))
			if t_val >= 1.0:
				item["state"] = "ret_aisle"

		elif st == "ret_aisle":
			var s_idx: int = int(item["seat_idx"])
			var aisle_p: Vector3 = _dhaba_bus.get_aisle_world_pos(s_idx)
			var d: float = npc.global_position.distance_to(aisle_p)
			if d <= 0.25:
				_seat_npc_inside_bus(npc, _dhaba_bus, s_idx, false)
				item["state"] = "seated_again"
			else:
				var dir_r: Vector3 = (aisle_p - npc.global_position) / d
				npc.global_position += dir_r * minf(2.5 * delta, d)
				npc.face_direction(dir_r)

	if all_returned and _dhaba_returning:
		_dhaba_walkers.clear()
		_dhaba_returning = false
		GameState.dhaba_break_active = false
		if GameState.door_open and _dhaba_bus.has_method("toggle_door"):
			_dhaba_bus.toggle_door()
		GameState.show_toast("Sab sawari wapas baith gayi! Ab Bhopal ki taraf chalo.")

# --- TERMINAL DEBOARDING AT BHOPAL ISBT ---

func start_terminal_deboard(bus_ref: Node3D) -> void:
	_terminal_bus = bus_ref
	_terminal_walkers.clear()
	_terminal_release_timer = 0.15
	SoundManager.play_trip_complete_voice()

	var seated: Array[Node3D] = bus_ref.get_seated_passengers()
	for i in range(seated.size()):
		var npc: Node3D = seated[i]
		_terminal_walkers.append({
			"npc": npc,
			"seat_idx": int(npc.seat_index),
			"goal": Vector3(20.5 + randf_range(-1.0, 1.5), 0.09, 3182.0 + float(i) * 1.4),
			"state": "wait_exit",
			"step_t": 0.0,
			"step_from": Vector3.ZERO
		})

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
			var entry_p: Vector3 = _terminal_bus.get_door_entry_pos()
			var d: float = npc.global_position.distance_to(entry_p)
			if d <= 0.25:
				item["state"] = "exit_step"
				item["step_t"] = 0.0
				item["step_from"] = entry_p
			else:
				var dir_e: Vector3 = (entry_p - npc.global_position) / d
				npc.global_position += dir_e * minf(2.4 * delta, d)
				npc.face_direction(dir_e)
		elif st == "exit_step":
			item["step_t"] = float(item["step_t"]) + delta * 1.9
			var t_val: float = clampf(float(item["step_t"]), 0.0, 1.0)
			var out_p: Vector3 = _terminal_bus.get_door_outside_pos()
			npc.global_position = (item["step_from"] as Vector3).lerp(out_p, t_val)
			if t_val >= 1.0:
				item["state"] = "walk_platform"
		elif st == "walk_platform":
			if npc.walk_toward(item["goal"], delta, 0.45):
				item["state"] = "done"
				npc.set_anim_state("idle")

# --- PRIMITIVE & MATERIAL HELPERS ---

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
