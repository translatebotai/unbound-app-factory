extends Node3D

const ROUTE_LENGTH: float = 2480.0
const ROAD_HALF_WIDTH: float = 10.5

var _scene_cache: Dictionary = {}
var _stop_npcs: Dictionary = {}
var _dhaba_npcs: Array[Dictionary] = []
var _dhaba_base_pos: Vector3 = Vector3(20.5, 0.12, 1280.0)
var _traffic_lights: Array[Dictionary] = []
var _animated_pads: Array[Dictionary] = []
var _anim_time: float = 0.0

var _active_boarding_zone: String = ""
var _boarding_bus_ref: Node3D = null
var _boarding_spawn_timer: float = 0.0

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

func _ready() -> void:
	_setup_environment()
	_setup_materials()
	_build_ground_and_road()
	_build_distant_hills()
	_build_city_a()
	_build_highway()
	_build_city_b()
	_build_traffic_light_at(260.0)
	_build_traffic_light_at(2120.0)

func _process(delta: float) -> void:
	_anim_time += delta
	_update_traffic_lights(delta)
	_update_animated_pads()
	_update_npc_walking(delta)

func _setup_environment() -> void:
	var horizon_col := Color(0.76, 0.85, 0.94)
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.20, 0.48, 0.86)
	sky_mat.sky_horizon_color = horizon_col
	sky_mat.ground_bottom_color = Color(0.36, 0.46, 0.28)
	sky_mat.ground_horizon_color = horizon_col
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.72
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.fog_enabled = true
	env.fog_light_color = horizon_col
	env.fog_density = 0.0014

	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-44.0, -34.0, 0.0)
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 120.0
	add_child(sun)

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
	_asphalt_mat = StandardMaterial3D.new()
	_asphalt_mat.albedo_texture = _make_noise_texture(0.10, Color(0.13, 0.14, 0.16), Color(0.22, 0.23, 0.25))
	_asphalt_mat.roughness = 0.86
	_asphalt_mat.uv1_triplanar = true
	_asphalt_mat.uv1_world_triplanar = true
	_asphalt_mat.uv1_scale = Vector3(0.25, 0.25, 0.25)

	_bay_asphalt_mat = StandardMaterial3D.new()
	_bay_asphalt_mat.albedo_texture = _make_noise_texture(0.08, Color(0.24, 0.25, 0.28), Color(0.32, 0.33, 0.36))
	_bay_asphalt_mat.roughness = 0.82
	_bay_asphalt_mat.uv1_triplanar = true
	_bay_asphalt_mat.uv1_world_triplanar = true

	_grass_mat = StandardMaterial3D.new()
	_grass_mat.albedo_texture = _make_noise_texture(0.035, Color(0.24, 0.43, 0.17), Color(0.42, 0.54, 0.24))
	_grass_mat.roughness = 0.95
	_grass_mat.uv1_triplanar = true
	_grass_mat.uv1_world_triplanar = true
	_grass_mat.uv1_scale = Vector3(0.07, 0.07, 0.07)

	_footpath_mat = StandardMaterial3D.new()
	_footpath_mat.albedo_texture = _make_noise_texture(0.14, Color(0.52, 0.50, 0.46), Color(0.64, 0.61, 0.57))
	_footpath_mat.roughness = 0.85
	_footpath_mat.uv1_triplanar = true
	_footpath_mat.uv1_world_triplanar = true

	_divider_yellow_mat = StandardMaterial3D.new()
	_divider_yellow_mat.albedo_color = Color(0.96, 0.78, 0.10)
	_divider_yellow_mat.roughness = 0.55

	_divider_black_mat = StandardMaterial3D.new()
	_divider_black_mat.albedo_color = Color(0.12, 0.13, 0.15)
	_divider_black_mat.roughness = 0.65

	_line_white_mat = StandardMaterial3D.new()
	_line_white_mat.albedo_color = Color(0.95, 0.95, 0.93)
	_line_white_mat.roughness = 0.5

	_line_yellow_mat = StandardMaterial3D.new()
	_line_yellow_mat.albedo_color = Color(0.96, 0.80, 0.14)
	_line_yellow_mat.roughness = 0.5

	_window_glass_mat = StandardMaterial3D.new()
	_window_glass_mat.albedo_color = Color(0.10, 0.22, 0.34)
	_window_glass_mat.roughness = 0.12
	_window_glass_mat.metallic = 0.55

	_white_trim_mat = StandardMaterial3D.new()
	_white_trim_mat.albedo_color = Color(0.94, 0.94, 0.92)
	_white_trim_mat.roughness = 0.7

	_railing_mat = StandardMaterial3D.new()
	_railing_mat.albedo_color = Color(0.18, 0.20, 0.24)
	_railing_mat.metallic = 0.6

	_shutter_mat = StandardMaterial3D.new()
	_shutter_mat.albedo_texture = _make_noise_texture(0.35, Color(0.24, 0.42, 0.56), Color(0.36, 0.54, 0.68))
	_shutter_mat.metallic = 0.45
	_shutter_mat.roughness = 0.45

	_tank_blue_mat = StandardMaterial3D.new()
	_tank_blue_mat.albedo_color = Color(0.08, 0.42, 0.82)
	_tank_blue_mat.roughness = 0.4

func _build_ground_and_road() -> void:
	var road_body := StaticBody3D.new()
	road_body.name = "RoadPhysics"
	road_body.add_to_group("road")
	add_child(road_body)

	var ground_col := CollisionShape3D.new()
	var gbox := BoxShape3D.new()
	gbox.size = Vector3(360.0, 1.0, ROUTE_LENGTH + 400.0)
	ground_col.shape = gbox
	ground_col.position = Vector3(0.0, -0.5, ROUTE_LENGTH * 0.5)
	road_body.add_child(ground_col)

	# Extra wide grass terrain so horizon never shows void
	var terrain := MeshInstance3D.new()
	var tmesh := BoxMesh.new()
	tmesh.size = Vector3(700.0, 0.4, ROUTE_LENGTH + 650.0)
	terrain.mesh = tmesh
	terrain.material_override = _grass_mat
	terrain.position = Vector3(0.0, -0.22, ROUTE_LENGTH * 0.5)
	add_child(terrain)

	# 4-Lane Asphalt Highway (21m wide)
	var road := MeshInstance3D.new()
	var rmesh := BoxMesh.new()
	rmesh.size = Vector3(ROAD_HALF_WIDTH * 2.0, 0.08, ROUTE_LENGTH + 100.0)
	road.mesh = rmesh
	road.material_override = _asphalt_mat
	road.position = Vector3(0.0, -0.02, ROUTE_LENGTH * 0.5)
	add_child(road)

	# Continuous yellow shoulder edge lines
	for side in [-1.0, 1.0]:
		var edge := MeshInstance3D.new()
		var em := BoxMesh.new()
		em.size = Vector3(0.24, 0.03, ROUTE_LENGTH + 100.0)
		edge.mesh = em
		edge.material_override = _line_yellow_mat
		edge.position = Vector3(side * (ROAD_HALF_WIDTH - 0.35), 0.025, ROUTE_LENGTH * 0.5)
		add_child(edge)

	# Footpath on Right (-X) continuous, and Left (+X) with gaps at Petrol Pump & Dhaba bays
	var fp_r := MeshInstance3D.new()
	var fpm_r := BoxMesh.new()
	fpm_r.size = Vector3(4.2, 0.14, ROUTE_LENGTH + 100.0)
	fp_r.mesh = fpm_r
	fp_r.material_override = _footpath_mat
	fp_r.position = Vector3(-(ROAD_HALF_WIDTH + 2.1), 0.02, ROUTE_LENGTH * 0.5)
	add_child(fp_r)

	var left_fp_segments: Array = [
		[-30.0, 782.0],
		[858.0, 1242.0],
		[1318.0, 1732.0],
		[1788.0, ROUTE_LENGTH + 60.0]
	]
	for seg in left_fp_segments:
		var z0: float = float(seg[0])
		var z1: float = float(seg[1])
		var fp_l := MeshInstance3D.new()
		var fpm_l := BoxMesh.new()
		fpm_l.size = Vector3(4.2, 0.14, z1 - z0)
		fp_l.mesh = fpm_l
		fp_l.material_override = _footpath_mat
		fp_l.position = Vector3(ROAD_HALF_WIDTH + 2.1, 0.02, (z0 + z1) * 0.5)
		add_child(fp_l)

	# Proper Height Black-Yellow Concrete Dividers (0.58m tall)
	var z: float = 10.0
	var toggle: bool = false
	while z < ROUTE_LENGTH:
		if absf(z - 260.0) > 18.0 and absf(z - 2120.0) > 18.0:
			var div := MeshInstance3D.new()
			var dm := BoxMesh.new()
			dm.size = Vector3(0.75, 0.58, 5.6)
			div.mesh = dm
			div.material_override = _divider_yellow_mat if toggle else _divider_black_mat
			div.position = Vector3(0.0, 0.29, z)
			add_child(div)
			toggle = not toggle
		z += 6.0

	# White dashed lane dividers
	var lz: float = 8.0
	while lz < ROUTE_LENGTH:
		for lx in [5.25, -5.25]:
			var dash := MeshInstance3D.new()
			var lm := BoxMesh.new()
			lm.size = Vector3(0.24, 0.03, 4.6)
			dash.mesh = lm
			dash.material_override = _line_white_mat
			dash.position = Vector3(lx, 0.03, lz)
			add_child(dash)
		lz += 14.0

	# Guard walls far outside service bays
	for side in [-1.0, 1.0]:
		var wall := StaticBody3D.new()
		var wcol := CollisionShape3D.new()
		var wbox := BoxShape3D.new()
		wbox.size = Vector3(1.0, 6.0, ROUTE_LENGTH + 140.0)
		wcol.shape = wbox
		wcol.position = Vector3(side * 42.0, 3.0, ROUTE_LENGTH * 0.5)
		wall.add_child(wcol)
		add_child(wall)

	var end_wall := StaticBody3D.new()
	var ecol := CollisionShape3D.new()
	var ebox := BoxShape3D.new()
	ebox.size = Vector3(84.0, 6.0, 2.0)
	ecol.shape = ebox
	ecol.position = Vector3(0.0, 3.0, ROUTE_LENGTH + 25.0)
	end_wall.add_child(ecol)
	add_child(end_wall)

func _build_distant_hills() -> void:
	var hill_mat := StandardMaterial3D.new()
	hill_mat.albedo_color = Color(0.32, 0.48, 0.26)
	hill_mat.roughness = 0.95

	var z: float = -80.0
	while z <= ROUTE_LENGTH + 280.0:
		for side in [-1.0, 1.0]:
			var hill := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			var rad: float = randf_range(55.0, 95.0)
			var hgt: float = randf_range(22.0, 48.0)
			cm.top_radius = rad * 0.28
			cm.bottom_radius = rad
			cm.height = hgt
			cm.radial_segments = 8
			hill.mesh = cm
			hill.material_override = hill_mat
			hill.position = Vector3(side * randf_range(135.0, 185.0), hgt * 0.45, z + randf_range(-20.0, 20.0))
			add_child(hill)
		z += 150.0

func _build_city_a() -> void:
	_create_signboard("PURANA NAGAR (CITY A)", Vector3(14.8, 4.2, 22.0), Color(0.92, 0.42, 0.08))

	# Starting Bus Stand aligned parallel to footpath (x = 13.4)
	_spawn_bus_stand_aligned(Vector3(13.4, 0.09, 52.0))
	_create_stop_zone("bus_stand_a", "City A Bus Stand - Passengers Bharo", Vector3(8.4, 1.5, 52.0), Vector3(6.8, 3.5, 16.0), false)
	_spawn_stop_passengers("bus_stand_a", Vector3(12.2, 0.09, 52.0), 4)

	var desi_houses: Array[String] = [
		"res://assets/models/house_3.glb",
		"res://assets/models/house_4.glb",
		"res://assets/models/house_5.glb"
	]
	var z: float = 95.0
	var idx: int = 0
	while z <= 430.0:
		if absf(z - 210.0) > 26.0 and absf(z - 260.0) > 22.0 and absf(z - 365.0) > 22.0:
			if idx % 2 == 0:
				_spawn_glb_normalized(desi_houses[idx % 3], 6.8, 9.5, Vector3(22.5, 0.0, z), -90.0)
			else:
				_build_desi_shop_house(Vector3(21.5, 0.0, z), -1.0, idx)
		if absf(z - 260.0) > 22.0:
			if idx % 2 == 1:
				_spawn_glb_normalized(desi_houses[(idx + 1) % 3], 6.8, 9.5, Vector3(-22.5, 0.0, z), 90.0)
			else:
				_build_desi_shop_house(Vector3(-21.5, 0.0, z), 1.0, idx + 2)

		_build_street_lamp(Vector3(13.6, 0.0, z - 14.0), -1.0)
		_build_street_lamp(Vector3(-13.6, 0.0, z - 14.0), 1.0)
		idx += 1
		z += 38.0

	_build_indian_mandir(Vector3(21.5, 0.0, 210.0))

	# City A Exit Bus Stand
	_spawn_bus_stand_aligned(Vector3(13.4, 0.09, 365.0))
	_create_stop_zone("pickup_1", "Purana Nagar Stop - Passengers Khade Hain", Vector3(8.4, 1.5, 365.0), Vector3(6.8, 3.5, 16.0), false)
	_spawn_stop_passengers("pickup_1", Vector3(12.2, 0.09, 365.0), 3)

func _build_highway() -> void:
	_create_signboard("NH-44 HIGHWAY -> MODERN CITY B", Vector3(14.8, 4.2, 470.0), Color(0.10, 0.48, 0.22))

	var z: float = 510.0
	var km_step: int = 0
	while z <= 1930.0:
		var skip_left: bool = (absf(z - 820.0) < 48.0) or (absf(z - 1280.0) < 48.0) or (absf(z - 1560.0) < 24.0) or (absf(z - 1760.0) < 38.0)
		if not skip_left:
			_build_neem_tree(Vector3(17.5 + randf_range(0.0, 6.0), 0.0, z), randf_range(0.95, 1.45))
			if km_step % 2 == 0:
				_build_bush_cluster(Vector3(15.6, 0.0, z + 12.0))
			if km_step % 3 == 0:
				_build_electric_pole(Vector3(15.0, 0.0, z - 8.0))
			if km_step % 4 == 0:
				_build_milestone_stone(Vector3(14.6, 0.09, z + 6.0), int((2400.0 - z) / 100.0))

		_build_neem_tree(Vector3(-17.5 - randf_range(0.0, 7.0), 0.0, z + 16.0), randf_range(0.95, 1.5))
		if km_step % 2 == 1:
			_build_bush_cluster(Vector3(-15.6, 0.0, z + 4.0))
		km_step += 1
		z += 36.0

	# --- 1. DRIVE-THROUGH HP PETROL PUMP (z = 820, Left side +X) ---
	# Wide 74m x 19m service bay from x = 10.5 to x = 29.5 so bus drives straight through!
	_create_parking_pad(Vector3(20.0, 0.04, 820.0), Vector3(19.0, 0.08, 74.0), _bay_asphalt_mat)
	# Entry & Exit yellow lane arrows on forecourt
	_create_ground_stripe(Vector3(15.6, 0.09, 792.0), Vector3(0.35, 0.02, 10.0), _line_yellow_mat)
	_create_ground_stripe(Vector3(15.6, 0.09, 848.0), Vector3(0.35, 0.02, 10.0), _line_yellow_mat)
	# Petrol pump island & canopy placed at x = 23.0 so x = 15.6 is a wide drive-through lane!
	_spawn_glb_normalized("res://assets/models/petrol_pump.glb", 6.8, 10.5, Vector3(23.2, 0.08, 820.0), -90.0)
	_create_signboard("HP PETROL PUMP -> DRIVE IN", Vector3(15.4, 4.5, 782.0), Color(0.08, 0.25, 0.65))
	# Animated Green Parking Box right inside the drive-through lane (x = 15.6, z = 820.0)
	_create_stop_zone("petrol_pump", "HP Petrol Pump - Diesel Bharne ke liye Fuel Icon dabao", Vector3(15.6, 1.5, 820.0), Vector3(6.2, 4.0, 16.0), true)

	# --- 2. INDIAN DHABA (z = 1280, Left side +X) ---
	_create_parking_pad(Vector3(20.0, 0.04, 1280.0), Vector3(19.0, 0.08, 74.0), _bay_asphalt_mat)
	_spawn_glb_normalized("res://assets/models/dhaba.glb", 5.6, 11.0, Vector3(25.2, 0.08, 1280.0), -90.0)
	_create_signboard("APNA DESI DHABA - TEA BREAK", Vector3(15.5, 4.4, 1244.0), Color(0.85, 0.35, 0.08))
	_create_stop_zone("dhaba", "Desi Dhaba - Chai Break ke liye Door Kholo", Vector3(14.5, 1.5, 1280.0), Vector3(7.5, 4.0, 20.0), true)
	_build_dhaba_charpais(Vector3(20.5, 0.09, 1280.0))

	# --- 3. HIGHWAY ROADSIDE PICKUP (z = 1560) ---
	_spawn_bus_stand_aligned(Vector3(13.4, 0.09, 1560.0))
	_create_stop_zone("pickup_2", "Highway Stop - Passengers Khade Hain", Vector3(8.4, 1.5, 1560.0), Vector3(6.8, 3.5, 16.0), false)
	_spawn_stop_passengers("pickup_2", Vector3(12.2, 0.09, 1560.0), 3)

	# --- 4. BUS REPAIR SHOP (z = 1760, Left side +X) ---
	_create_parking_pad(Vector3(19.5, 0.04, 1760.0), Vector3(18.0, 0.08, 52.0), _bay_asphalt_mat)
	_build_repair_shop(Vector3(23.5, 0.08, 1760.0))
	_create_stop_zone("repair_shop", "Mechanic Repair Shop - Bus Repair", Vector3(15.0, 1.5, 1760.0), Vector3(7.5, 4.0, 18.0), true)

func _build_city_b() -> void:
	_create_signboard("WELCOME TO MODERN CITY B", Vector3(14.8, 4.4, 1975.0), Color(0.12, 0.35, 0.78))

	var modern_houses: Array[String] = [
		"res://assets/models/house_1.glb",
		"res://assets/models/house_2.glb"
	]
	var z: float = 2015.0
	var idx: int = 0
	while z <= 2335.0:
		if absf(z - 2120.0) > 24.0:
			if idx % 2 == 0:
				_spawn_glb_normalized(modern_houses[idx % 2], 7.8, 10.5, Vector3(23.0, 0.0, z), -90.0)
				_build_detailed_apartment(Vector3(-23.5, 0.0, z), 1.0, idx)
			else:
				_build_detailed_apartment(Vector3(23.5, 0.0, z), -1.0, idx + 1)
				_spawn_glb_normalized(modern_houses[(idx + 1) % 2], 7.8, 10.5, Vector3(-23.0, 0.0, z), 90.0)

			_build_street_lamp(Vector3(13.6, 0.0, z - 12.0), -1.0)
			_build_street_lamp(Vector3(-13.6, 0.0, z - 12.0), 1.0)
		idx += 1
		z += 44.0

	# Final Destination: Modern City B Bus Terminal (z = 2395)
	_create_parking_pad(Vector3(16.0, 0.04, 2395.0), Vector3(13.0, 0.08, 34.0), _bay_asphalt_mat)
	_build_modern_terminal(Vector3(21.5, 0.08, 2395.0))
	_create_signboard("CITY B TERMINAL - STOP HERE", Vector3(14.5, 4.6, 2372.0), Color(0.10, 0.58, 0.28))
	_create_stop_zone("city_b_terminal", "City B Terminal - Trip Complete Karo!", Vector3(11.5, 1.5, 2395.0), Vector3(8.5, 4.0, 20.0), true)

# --- DETAILED ARCHITECTURAL BUILDINGS (WINDOWS, BALCONIES, SHUTTERS, TANKS) ---

func _build_detailed_apartment(pos: Vector3, face_dir: float, variant: int) -> void:
	var bld := Node3D.new()
	bld.position = pos
	add_child(bld)

	var wall_palettes := [
		Color(0.95, 0.89, 0.76), # Cream
		Color(0.86, 0.72, 0.62), # Terracotta Peach
		Color(0.80, 0.88, 0.94), # Pastel Sky
		Color(0.92, 0.84, 0.66)  # Warm Sandstone
	]
	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = wall_palettes[variant % wall_palettes.size()]
	wall_mat.roughness = 0.78

	var accent_mat := StandardMaterial3D.new()
	accent_mat.albedo_color = wall_mat.albedo_color.darkened(0.22)

	var floors: int = 3 + (variant % 3) # 3 to 5 storeys
	var floor_h: float = 3.4
	var total_h: float = float(floors) * floor_h
	var width_x: float = 11.0
	var depth_z: float = 14.5

	# Main concrete structure
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(width_x, total_h, depth_z)
	body.mesh = bm
	body.material_override = wall_mat
	body.position = Vector3(0.0, total_h * 0.5, 0.0)
	bld.add_child(body)

	# Rooftop parapet wall + Blue Sintex Water Tank
	var parapet := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(width_x + 0.3, 0.9, depth_z + 0.3)
	parapet.mesh = pm
	parapet.material_override = accent_mat
	parapet.position = Vector3(0.0, total_h + 0.45, 0.0)
	bld.add_child(parapet)

	var tank := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.85
	tm.bottom_radius = 0.85
	tm.height = 1.65
	tank.mesh = tm
	tank.material_override = _tank_blue_mat
	tank.position = Vector3(-face_dir * 2.2, total_h + 1.2, 2.5)
	bld.add_child(tank)

	var front_x: float = face_dir * (width_x * 0.5)

	# Ground floor shop shutters
	for sz in [-4.2, 0.0, 4.2]:
		var shutter := MeshInstance3D.new()
		var shm := BoxMesh.new()
		shm.size = Vector3(0.18, 2.55, 3.1)
		shutter.mesh = shm
		shutter.material_override = _shutter_mat
		shutter.position = Vector3(front_x + face_dir * 0.08, 1.35, sz)
		bld.add_child(shutter)

	# Upper floors: Floor slabs, Recessed Windows with White Frames & Sunshades, and Balconies
	for f in range(1, floors):
		var fy: float = float(f) * floor_h

		# Horizontal floor cornice ledge
		var slab := MeshInstance3D.new()
		var slm := BoxMesh.new()
		slm.size = Vector3(width_x + 0.45, 0.24, depth_z + 0.45)
		slab.mesh = slm
		slab.material_override = _white_trim_mat
		slab.position = Vector3(0.0, fy, 0.0)
		bld.add_child(slab)

		# Center Balcony with Railing
		var balc_floor := MeshInstance3D.new()
		var bfm := BoxMesh.new()
		bfm.size = Vector3(1.35, 0.20, 4.4)
		balc_floor.mesh = bfm
		balc_floor.material_override = _white_trim_mat
		balc_floor.position = Vector3(front_x + face_dir * 0.65, fy + 0.08, 0.0)
		bld.add_child(balc_floor)

		var rail := MeshInstance3D.new()
		var rlm := BoxMesh.new()
		rlm.size = Vector3(0.10, 1.05, 4.4)
		rail.mesh = rlm
		rail.material_override = _railing_mat
		rail.position = Vector3(front_x + face_dir * 1.25, fy + 0.65, 0.0)
		bld.add_child(rail)

		# Windows on Left & Right of Balcony + Side Walls
		for wz in [-4.5, 4.5]:
			_add_window_assembly(bld, Vector3(front_x + face_dir * 0.05, fy + 1.65, wz), true)
		for side_z in [-1.0, 1.0]:
			_add_window_assembly(bld, Vector3(0.0, fy + 1.65, side_z * (depth_z * 0.5 + 0.05)), false)

func _build_desi_shop_house(pos: Vector3, face_dir: float, variant: int) -> void:
	var bld := Node3D.new()
	bld.position = pos
	add_child(bld)

	var cols := [Color(0.96, 0.86, 0.64), Color(0.84, 0.90, 0.80), Color(0.94, 0.80, 0.74)]
	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = cols[variant % cols.size()]
	wall_mat.roughness = 0.82

	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(9.5, 6.8, 12.0)
	body.mesh = bm
	body.material_override = wall_mat
	body.position = Vector3(0.0, 3.4, 0.0)
	bld.add_child(body)

	var front_x: float = face_dir * 4.75

	# Two Ground-Floor Desi Shops with Shutters & colorful sign board
	for sz in [-2.8, 2.8]:
		var shutter := MeshInstance3D.new()
		var shm := BoxMesh.new()
		shm.size = Vector3(0.18, 2.6, 3.8)
		shutter.mesh = shm
		shutter.material_override = _shutter_mat
		shutter.position = Vector3(front_x + face_dir * 0.08, 1.35, sz)
		bld.add_child(shutter)

	var shop_banner := MeshInstance3D.new()
	var sbm := BoxMesh.new()
	sbm.size = Vector3(0.24, 0.75, 9.5)
	shop_banner.mesh = sbm
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.85, 0.22, 0.14) if variant % 2 == 0 else Color(0.12, 0.45, 0.24)
	shop_banner.material_override = bmat
	shop_banner.position = Vector3(front_x + face_dir * 0.15, 3.15, 0.0)
	bld.add_child(shop_banner)

	# Upper Floor Balcony + Windows + Water Tank
	var balc := MeshInstance3D.new()
	var blm := BoxMesh.new()
	blm.size = Vector3(1.2, 0.18, 10.5)
	balc.mesh = blm
	balc.material_override = _white_trim_mat
	balc.position = Vector3(front_x + face_dir * 0.58, 3.55, 0.0)
	bld.add_child(balc)

	var rail := MeshInstance3D.new()
	var rlm := BoxMesh.new()
	rlm.size = Vector3(0.1, 0.95, 10.5)
	rail.mesh = rlm
	rail.material_override = _railing_mat
	rail.position = Vector3(front_x + face_dir * 1.12, 4.05, 0.0)
	bld.add_child(rail)

	for wz in [-3.2, 3.2]:
		_add_window_assembly(bld, Vector3(front_x + face_dir * 0.05, 5.1, wz), true)

	var tank := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.7
	tm.bottom_radius = 0.7
	tm.height = 1.4
	tank.mesh = tm
	tank.material_override = _tank_blue_mat
	tank.position = Vector3(0.0, 7.5, -2.5)
	bld.add_child(tank)

func _add_window_assembly(parent: Node3D, pos: Vector3, along_z: bool) -> void:
	var frame := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(0.16, 1.45, 1.75) if along_z else Vector3(1.75, 1.45, 0.16)
	frame.mesh = fm
	frame.material_override = _white_trim_mat
	frame.position = pos
	parent.add_child(frame)

	var glass := MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(0.20, 1.22, 1.50) if along_z else Vector3(1.50, 1.22, 0.20)
	glass.mesh = gm
	glass.material_override = _window_glass_mat
	glass.position = pos
	parent.add_child(glass)

	var chhajja := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.55, 0.12, 1.95) if along_z else Vector3(1.95, 0.12, 0.55)
	chhajja.mesh = cm
	chhajja.material_override = _white_trim_mat
	chhajja.position = pos + Vector3(0.0, 0.78, 0.0)
	parent.add_child(chhajja)

# --- TREES, BUSHES, POLES, MILESTONES, MANDIR, REPAIR SHOP ---

func _build_neem_tree(pos: Vector3, s: float) -> void:
	var tree := Node3D.new()
	tree.position = pos
	tree.scale = Vector3.ONE * s
	add_child(tree)

	var trunk_mat := StandardMaterial3D.new()
	trunk_mat.albedo_color = Color(0.30, 0.20, 0.12)
	trunk_mat.roughness = 0.92

	var leaf_mat := StandardMaterial3D.new()
	leaf_mat.albedo_color = Color(0.15 + randf_range(-0.03, 0.05), 0.40 + randf_range(-0.05, 0.08), 0.14)
	leaf_mat.roughness = 0.85

	var trunk := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.22
	tm.bottom_radius = 0.38
	tm.height = 4.4
	trunk.mesh = tm
	trunk.material_override = trunk_mat
	trunk.position = Vector3(0.0, 2.2, 0.0)
	tree.add_child(trunk)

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
		crown.material_override = leaf_mat
		crown.position = pf["p"]
		tree.add_child(crown)

func _build_bush_cluster(pos: Vector3) -> void:
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.18, 0.48, 0.16)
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
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.55, 0.56, 0.58)
	var pole := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.24, 7.2, 0.24)
	pole.mesh = bm
	pole.material_override = pmat
	pole.position = pos + Vector3(0.0, 3.6, 0.0)
	add_child(pole)

	var cross := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(1.6, 0.14, 0.14)
	cross.mesh = cm
	cross.material_override = pmat
	cross.position = pos + Vector3(0.0, 6.8, 0.0)
	add_child(cross)

func _build_milestone_stone(pos: Vector3, km_left: int) -> void:
	var stone := Node3D.new()
	stone.position = pos
	add_child(stone)

	var white_b := MeshInstance3D.new()
	var wm := BoxMesh.new()
	wm.size = Vector3(0.45, 0.65, 0.75)
	white_b.mesh = wm
	white_b.material_override = _white_trim_mat
	white_b.position = Vector3(0.0, 0.32, 0.0)
	stone.add_child(white_b)

	var top_y := MeshInstance3D.new()
	var ym := BoxMesh.new()
	ym.size = Vector3(0.47, 0.28, 0.77)
	top_y.mesh = ym
	top_y.material_override = _divider_yellow_mat
	top_y.position = Vector3(0.0, 0.76, 0.0)
	stone.add_child(top_y)

	var lbl := Label3D.new()
	lbl.text = "NH-44\n%d KM" % maxi(1, km_left)
	lbl.font_size = 24
	lbl.modulate = Color(0.1, 0.1, 0.12)
	lbl.position = Vector3(-0.25, 0.38, 0.0)
	lbl.rotation_degrees.y = -90.0
	stone.add_child(lbl)

func _build_indian_mandir(pos: Vector3) -> void:
	var m := Node3D.new()
	m.position = pos
	add_child(m)

	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = Color(0.96, 0.90, 0.78)
	var saffron_mat := StandardMaterial3D.new()
	saffron_mat.albedo_color = Color(0.95, 0.42, 0.08)

	var base := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(7.0, 1.0, 7.0)
	base.mesh = bm
	base.material_override = wall_mat
	base.position = Vector3(0.0, 0.5, 0.0)
	m.add_child(base)

	var hall := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(5.2, 3.6, 5.2)
	hall.mesh = hm
	hall.material_override = wall_mat
	hall.position = Vector3(0.0, 2.8, 0.0)
	m.add_child(hall)

	var spire := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.25
	sm.bottom_radius = 2.6
	sm.height = 4.6
	sm.radial_segments = 4
	spire.mesh = sm
	spire.material_override = saffron_mat
	spire.position = Vector3(0.0, 6.8, 0.0)
	spire.rotation_degrees.y = 45.0
	m.add_child(spire)

	var pole := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.05
	pm.bottom_radius = 0.05
	pm.height = 2.2
	pole.mesh = pm
	pole.position = Vector3(0.0, 9.8, 0.0)
	m.add_child(pole)

	var flag := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(1.1, 0.65, 0.06)
	flag.mesh = fm
	flag.material_override = saffron_mat
	flag.position = Vector3(0.55, 10.5, 0.0)
	m.add_child(flag)

	_create_signboard("SHRI RAM MANDIR", pos + Vector3(-5.2, 3.4, -3.5), Color(0.92, 0.38, 0.06))

func _build_repair_shop(pos: Vector3) -> void:
	var shop := Node3D.new()
	shop.position = pos
	add_child(shop)

	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = Color(0.32, 0.36, 0.42)
	wall_mat.roughness = 0.85

	var roof_mat := StandardMaterial3D.new()
	roof_mat.albedo_color = Color(0.14, 0.36, 0.68)
	roof_mat.metallic = 0.35

	var back := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(5.0, 4.8, 13.0)
	back.mesh = bm
	back.material_override = wall_mat
	back.position = Vector3(2.0, 2.4, 0.0)
	shop.add_child(back)

	var canopy := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(10.5, 0.4, 14.0)
	canopy.mesh = cm
	canopy.material_override = roof_mat
	canopy.position = Vector3(-0.8, 5.2, 0.0)
	shop.add_child(canopy)

	_create_signboard("BUS REPAIR & SERVICE", pos + Vector3(-7.5, 4.6, -6.5), Color(0.15, 0.4, 0.78))

func _build_modern_terminal(pos: Vector3) -> void:
	var term := Node3D.new()
	term.position = pos
	add_child(term)

	var roof_mat := StandardMaterial3D.new()
	roof_mat.albedo_color = Color(0.12, 0.45, 0.75)
	roof_mat.metallic = 0.3

	var roof := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(10.5, 0.5, 24.0)
	roof.mesh = rm
	roof.material_override = roof_mat
	roof.position = Vector3(-1.5, 5.8, 0.0)
	term.add_child(roof)

	for pz in [-9.0, 0.0, 9.0]:
		var p := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.28
		pm.bottom_radius = 0.32
		pm.height = 5.8
		p.mesh = pm
		p.material_override = _white_trim_mat
		p.position = Vector3(2.4, 2.9, pz)
		term.add_child(p)

func _build_dhaba_charpais(center: Vector3) -> void:
	_dhaba_base_pos = center
	var wood_mat := StandardMaterial3D.new()
	wood_mat.albedo_color = Color(0.55, 0.36, 0.18)
	for offset_z in [-4.5, 0.0, 4.5]:
		var cot := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(1.1, 0.45, 2.0)
		cot.mesh = cm
		cot.material_override = wood_mat
		cot.position = center + Vector3(0.5, 0.25, offset_z)
		add_child(cot)

	var npc_paths: Array[String] = [
		"res://assets/models/npc_1.glb",
		"res://assets/models/npc_2.glb",
		"res://assets/models/npc_3.glb",
		"res://assets/models/npc_female.glb"
	]
	for i in range(npc_paths.size()):
		var table_spot: Vector3 = center + Vector3(-0.9, 0.0, -4.5 + float(i) * 3.0)
		var entry := _spawn_animated_npc(npc_paths[i], table_spot, -90.0)
		entry["node"].visible = false
		entry["target_pos"] = table_spot
		entry["state"] = "hidden"
		_dhaba_npcs.append(entry)

func _build_street_lamp(pos: Vector3, arm_dir: float) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.28, 0.30, 0.34)
	var pole := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.08
	pm.bottom_radius = 0.12
	pm.height = 6.2
	pole.mesh = pm
	pole.material_override = mat
	pole.position = pos + Vector3(0.0, 3.1, 0.0)
	add_child(pole)

	var arm := MeshInstance3D.new()
	var am := BoxMesh.new()
	am.size = Vector3(2.2, 0.12, 0.12)
	arm.mesh = am
	arm.material_override = mat
	arm.position = pos + Vector3(arm_dir * 1.0, 6.15, 0.0)
	add_child(arm)

# --- TRAFFIC LIGHTS ---

func _build_traffic_light_at(z_pos: float) -> void:
	var pole := Node3D.new()
	pole.position = Vector3(11.6, 0.0, z_pos)
	add_child(pole)

	var dark_mat := StandardMaterial3D.new()
	dark_mat.albedo_color = Color(0.15, 0.16, 0.18)

	var post := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.12
	pm.bottom_radius = 0.16
	pm.height = 5.8
	post.mesh = pm
	post.material_override = dark_mat
	post.position = Vector3(0.0, 2.9, 0.0)
	pole.add_child(post)

	var housing := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(0.65, 1.7, 0.45)
	housing.mesh = hm
	housing.material_override = dark_mat
	housing.position = Vector3(-0.35, 5.2, 0.0)
	pole.add_child(housing)

	var red_mat := StandardMaterial3D.new()
	red_mat.albedo_color = Color(0.35, 0.05, 0.05)
	red_mat.emission = Color(1.0, 0.12, 0.08)

	var green_mat := StandardMaterial3D.new()
	green_mat.albedo_color = Color(0.05, 0.35, 0.1)
	green_mat.emission = Color(0.1, 1.0, 0.25)

	var r_bulb := MeshInstance3D.new()
	var bm := SphereMesh.new()
	bm.radius = 0.22
	bm.height = 0.44
	r_bulb.mesh = bm
	r_bulb.material_override = red_mat
	r_bulb.position = Vector3(-0.35, 5.6, -0.22)
	pole.add_child(r_bulb)

	var g_bulb := MeshInstance3D.new()
	g_bulb.mesh = bm
	g_bulb.material_override = green_mat
	g_bulb.position = Vector3(-0.35, 4.8, -0.22)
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

# --- PADS, ANIMATED GREEN PARKING BOXES & SIGNBOARDS ---

func _create_parking_pad(pos: Vector3, sz: Vector3, mat: StandardMaterial3D) -> void:
	var pad := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = sz
	pad.mesh = pm
	pad.material_override = mat
	pad.position = pos
	add_child(pad)

func _create_ground_stripe(pos: Vector3, sz: Vector3, mat: StandardMaterial3D) -> void:
	var st := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	st.mesh = bm
	st.material_override = mat
	st.position = pos
	add_child(st)

func _create_signboard(text: String, pos: Vector3, bg_col: Color) -> void:
	var board := Node3D.new()
	board.position = pos
	add_child(board)

	var panel := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(5.6, 1.3, 0.16)
	panel.mesh = pm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = bg_col
	panel.material_override = mat
	board.add_child(panel)

	var lbl := Label3D.new()
	lbl.text = text
	lbl.font_size = 40
	lbl.outline_size = 8
	lbl.modulate = Color(1.0, 1.0, 1.0)
	lbl.position = Vector3(0.0, 0.0, -0.12)
	lbl.rotation_degrees.y = 180.0
	board.add_child(lbl)

	var pole := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 0.09
	cy.bottom_radius = 0.11
	cy.height = pos.y
	pole.mesh = cy
	pole.position = Vector3(0.0, -pos.y * 0.5, 0.0)
	board.add_child(pole)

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

	var marker := MeshInstance3D.new()
	var mm := BoxMesh.new()
	mm.size = Vector3(sz.x - 0.6, 0.05, sz.z - 0.6)
	marker.mesh = mm
	var mmat := StandardMaterial3D.new()
	if is_green:
		mmat.albedo_color = Color(0.10, 0.92, 0.32, 0.42)
		mmat.emission = Color(0.12, 1.0, 0.36)
	else:
		mmat.albedo_color = Color(1.0, 0.85, 0.10, 0.34)
		mmat.emission = Color(1.0, 0.82, 0.05)
	mmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mmat.emission_enabled = true
	marker.material_override = mmat
	marker.position = Vector3(0.0, -pos.y + 0.09, 0.0)
	area.add_child(marker)

	# Glowing corner beacons for Green Parking Box (Petrol Pump, Dhaba, Repair, Terminal)
	if is_green:
		var corner_mats: Array[StandardMaterial3D] = [mmat]
		var hx: float = (sz.x - 0.8) * 0.5
		var hz: float = (sz.z - 0.8) * 0.5
		for cx in [-hx, hx]:
			for cz in [-hz, hz]:
				var post := MeshInstance3D.new()
				var cm := CylinderMesh.new()
				cm.top_radius = 0.14
				cm.bottom_radius = 0.14
				cm.height = 1.15
				post.mesh = cm
				post.material_override = mmat
				post.position = Vector3(cx, -pos.y + 0.62, cz)
				area.add_child(post)
		_animated_pads.append({"mats": corner_mats, "phase": randf_range(0.0, TAU)})

	area.body_entered.connect(_on_zone_entered.bind(zone_id, label))
	area.body_exited.connect(_on_zone_exited.bind(zone_id))
	add_child(area)

func _update_animated_pads() -> void:
	for item in _animated_pads:
		var pulse: float = 0.5 + 0.5 * sin(_anim_time * 4.2 + float(item["phase"]))
		var mats: Array = item["mats"]
		for m in mats:
			var sm: StandardMaterial3D = m as StandardMaterial3D
			sm.emission_energy_multiplier = lerpf(0.7, 2.2, pulse)
			sm.albedo_color.a = lerpf(0.28, 0.58, pulse)

func _on_zone_entered(body: Node3D, zone_id: String, label: String) -> void:
	if body is VehicleBody3D:
		GameState.set_zone(zone_id, label)

func _on_zone_exited(body: Node3D, zone_id: String) -> void:
	if body is VehicleBody3D and GameState.current_zone == zone_id:
		GameState.set_zone("", "")

# --- WALKING & ANIMATED PASSENGER SYSTEM ---

func _spawn_animated_npc(path: String, pos: Vector3, yaw_deg: float) -> Dictionary:
	# Strictly 1.72m tall, max 0.9m wide so NO NPC can ever spawn giant!
	var holder: Node3D = _spawn_glb_normalized(path, 1.72, 0.95, pos, yaw_deg)
	var pivot: Node3D = holder.get_child(0) as Node3D if holder.get_child_count() > 0 else null
	_try_play_embedded_anim(holder)
	return {
		"node": holder,
		"pivot": pivot,
		"base_y": pos.y,
		"phase": randf_range(0.0, TAU),
		"state": "idle",
		"target_pos": pos
	}

func _try_play_embedded_anim(root_node: Node) -> void:
	var stack: Array[Node] = [root_node]
	while stack.size() > 0:
		var curr: Node = stack.pop_back()
		if curr is AnimationPlayer:
			var ap: AnimationPlayer = curr as AnimationPlayer
			var anims: PackedStringArray = ap.get_animation_list()
			if anims.size() > 0:
				ap.play(anims[0])
		for child in curr.get_children():
			stack.append(child)

func _spawn_stop_passengers(zone_id: String, base_pos: Vector3, count: int) -> void:
	var npc_paths: Array[String] = [
		"res://assets/models/npc_1.glb",
		"res://assets/models/npc_2.glb",
		"res://assets/models/npc_3.glb",
		"res://assets/models/npc_4.glb",
		"res://assets/models/npc_female.glb"
	]
	var arr: Array[Dictionary] = []
	for i in range(count):
		var path: String = npc_paths[(i + zone_id.length()) % npc_paths.size()]
		var offset := Vector3(randf_range(-0.4, 0.5), 0.0, (float(i) - float(count) * 0.5) * 1.55)
		var entry := _spawn_animated_npc(path, base_pos + offset, -90.0)
		arr.append(entry)
	_stop_npcs[zone_id] = arr

func start_boarding_sequence(zone_id: String, bus_ref: Node3D) -> bool:
	if not _stop_npcs.has(zone_id):
		return false
	var arr: Array = _stop_npcs[zone_id]
	var has_waiting: bool = false
	for item in arr:
		var st: String = String(item["state"])
		if st == "idle" or st == "queued" or st == "walking_to_bus":
			has_waiting = true
			if st == "idle":
				item["state"] = "queued"
	if not has_waiting:
		return false

	_active_boarding_zone = zone_id
	_boarding_bus_ref = bus_ref
	_boarding_spawn_timer = 0.05
	GameState.is_boarding = true
	return true

func start_dhaba_break_walk(bus_ref: Node3D) -> void:
	_boarding_bus_ref = bus_ref
	var door_pos: Vector3 = Vector3(13.5, 0.09, 1280.0)
	if bus_ref != null and bus_ref.has_method("get_door_world_position"):
		door_pos = bus_ref.get_door_world_position()

	for i in range(_dhaba_npcs.size()):
		var entry: Dictionary = _dhaba_npcs[i]
		var holder: Node3D = entry["node"]
		holder.visible = true
		holder.position = Vector3(door_pos.x + 0.6, 0.09, door_pos.z + (float(i) - 1.5) * 0.65)
		entry["base_y"] = 0.09
		entry["target_pos"] = _dhaba_base_pos + Vector3(-0.9, 0.09, -4.5 + float(i) * 3.0)
		entry["state"] = "walking_to_dhaba"

func start_dhaba_return_walk(bus_ref: Node3D) -> void:
	_boarding_bus_ref = bus_ref
	for entry in _dhaba_npcs:
		if (entry["node"] as Node3D).visible:
			entry["state"] = "walking_from_dhaba"

func _update_npc_walking(delta: float) -> void:
	# 1. Release queued bus-stand passengers one by one so they walk in a natural line
	if _active_boarding_zone != "" and _stop_npcs.has(_active_boarding_zone):
		_boarding_spawn_timer -= delta
		if _boarding_spawn_timer <= 0.0:
			var arr: Array = _stop_npcs[_active_boarding_zone]
			var released: bool = false
			for item in arr:
				if String(item["state"]) == "queued":
					item["state"] = "walking_to_bus"
					_boarding_spawn_timer = 0.75
					released = true
					break
			if not released:
				var any_walking: bool = false
				for item in arr:
					if String(item["state"]) == "walking_to_bus":
						any_walking = true
						break
				if not any_walking:
					_active_boarding_zone = ""
					GameState.is_boarding = false
					GameState.show_toast("Passengers chadh gaye! Door band karke chalo.")

	# 2. Animate & move all Bus Stand NPCs
	for z_id in _stop_npcs.keys():
		var arr: Array = _stop_npcs[z_id]
		for item in arr:
			var holder: Node3D = item["node"]
			if not is_instance_valid(holder) or not holder.visible:
				continue
			var st: String = String(item["state"])
			if st == "walking_to_bus" and is_instance_valid(_boarding_bus_ref):
				var goal: Vector3 = _boarding_bus_ref.get_door_world_position()
				var done: bool = _step_npc_toward(item, goal, delta, 2.35)
				if done:
					holder.visible = false
					item["state"] = "boarded"
					if GameState.board_one_passenger(45):
						SoundManager.play_sfx("indicator_tick", -8.0)
			else:
				_apply_idle_motion(item)

	# 3. Animate & move Dhaba NPCs
	var still_returning: bool = false
	for item in _dhaba_npcs:
		var holder: Node3D = item["node"]
		if not is_instance_valid(holder) or not holder.visible:
			continue
		var st: String = String(item["state"])
		if st == "walking_to_dhaba":
			var goal: Vector3 = item["target_pos"]
			if _step_npc_toward(item, goal, delta, 2.2):
				item["state"] = "at_dhaba"
		elif st == "walking_from_dhaba":
			still_returning = true
			var door_goal: Vector3 = Vector3(13.5, 0.09, 1280.0)
			if is_instance_valid(_boarding_bus_ref):
				door_goal = _boarding_bus_ref.get_door_world_position()
			if _step_npc_toward(item, door_goal, delta, 2.6):
				holder.visible = false
				item["state"] = "hidden"
		else:
			_apply_idle_motion(item)

	if not still_returning and GameState.is_boarding and _active_boarding_zone == "":
		GameState.is_boarding = false

func _step_npc_toward(item: Dictionary, goal: Vector3, delta: float, speed: float) -> bool:
	var holder: Node3D = item["node"]
	var pivot: Node3D = item["pivot"]
	var pos: Vector3 = holder.position
	var flat_goal := Vector3(goal.x, pos.y, goal.z)
	var to_goal: Vector3 = flat_goal - pos
	var dist: float = to_goal.length()
	if dist < 0.45:
		if pivot != null:
			pivot.rotation_degrees.z = 0.0
		return true

	var dir: Vector3 = to_goal / dist
	pos += dir * minf(speed * delta, dist)
	var walk_wave: float = sin(_anim_time * 11.0 + float(item["phase"]))
	pos.y = float(item["base_y"]) + absf(walk_wave) * 0.07
	holder.position = pos
	holder.rotation.y = atan2(dir.x, dir.z)
	if pivot != null:
		pivot.rotation_degrees.z = walk_wave * 4.5
	return false

func _apply_idle_motion(item: Dictionary) -> void:
	var holder: Node3D = item["node"]
	var pivot: Node3D = item["pivot"]
	var breath: float = sin(_anim_time * 2.4 + float(item["phase"]))
	holder.position.y = float(item["base_y"]) + (breath * 0.5 + 0.5) * 0.025
	if pivot != null:
		pivot.rotation_degrees.z = breath * 1.4

# --- SAFE HIERARCHY-AWARE GLB NORMALIZER (ZERO GIANT MODELS!) ---

func _spawn_bus_stand_aligned(pos: Vector3) -> void:
	var holder := Node3D.new()
	holder.position = pos
	add_child(holder)

	var packed: PackedScene = _load_cached_glb("res://assets/models/bus_stand.glb")
	if packed == null:
		return

	var pivot := Node3D.new()
	holder.add_child(pivot)
	var inst: Node = packed.instantiate()
	pivot.add_child(inst)

	var raw_aabb: AABB = _get_hierarchy_aabb(pivot)
	if raw_aabb.size.y < 0.001:
		return

	var sf: float = clampf(3.3 / raw_aabb.size.y, 0.001, 30.0)
	pivot.scale = Vector3.ONE * sf

	var scaled_aabb: AABB = _get_hierarchy_aabb(pivot)
	# Ensure longest horizontal side runs parallel to the road (Z-axis)
	if scaled_aabb.size.x > scaled_aabb.size.z * 1.05:
		pivot.rotation_degrees.y = 90.0
		scaled_aabb = _get_hierarchy_aabb(pivot)

	# Clamp depth along X so bus shelter never touches the asphalt road
	if scaled_aabb.size.x > 2.6:
		var extra_s: float = 2.6 / scaled_aabb.size.x
		pivot.scale *= extra_s
		scaled_aabb = _get_hierarchy_aabb(pivot)

	var center: Vector3 = scaled_aabb.get_center()
	pivot.position = Vector3(-center.x, -scaled_aabb.position.y, -center.z)

func _spawn_glb_normalized(path: String, target_height: float, max_horiz: float, pos: Vector3, yaw_deg: float) -> Node3D:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees.y = yaw_deg
	add_child(holder)

	var packed: PackedScene = _load_cached_glb(path)
	if packed == null:
		return holder

	var pivot := Node3D.new()
	holder.add_child(pivot)
	var inst: Node = packed.instantiate()
	pivot.add_child(inst)

	var raw_aabb: AABB = _get_hierarchy_aabb(pivot)
	if raw_aabb.size.y < 0.001:
		return holder

	var sf: float = clampf(target_height / raw_aabb.size.y, 0.001, 40.0)
	pivot.scale = Vector3.ONE * sf

	var scaled_aabb: AABB = _get_hierarchy_aabb(pivot)
	var horiz: float = maxf(scaled_aabb.size.x, scaled_aabb.size.z)
	if horiz > max_horiz and horiz > 0.001:
		pivot.scale *= (max_horiz / horiz)
		scaled_aabb = _get_hierarchy_aabb(pivot)

	var center: Vector3 = scaled_aabb.get_center()
	pivot.position = Vector3(-center.x, -scaled_aabb.position.y, -center.z)
	return holder

func _load_cached_glb(path: String) -> PackedScene:
	if not ResourceLoader.exists(path):
		return null
	if _scene_cache.has(path):
		return _scene_cache[path] as PackedScene
	var packed: PackedScene = load(path)
	if packed != null:
		_scene_cache[path] = packed
	return packed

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
