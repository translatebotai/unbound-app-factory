extends Node3D

const ROUTE_LENGTH: float = 2460.0
const ROAD_HALF_WIDTH: float = 10.5

var _scene_cache: Dictionary = {}
var _stop_npcs: Dictionary = {}
var _dhaba_npcs: Array[Node3D] = []
var _traffic_lights: Array[Dictionary] = []

var _asphalt_mat: StandardMaterial3D
var _grass_mat: StandardMaterial3D
var _footpath_mat: StandardMaterial3D
var _divider_mat: StandardMaterial3D
var _line_mat: StandardMaterial3D

func _ready() -> void:
	_setup_environment()
	_setup_materials()
	_build_ground_and_road()
	_build_city_a()
	_build_highway()
	_build_city_b()
	_build_traffic_light_at(260.0)
	_build_traffic_light_at(2120.0)

func _process(delta: float) -> void:
	_update_traffic_lights(delta)

func _setup_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.24, 0.52, 0.88)
	sky_mat.sky_horizon_color = Color(0.76, 0.85, 0.94)
	sky_mat.ground_bottom_color = Color(0.28, 0.25, 0.2)
	sky_mat.ground_horizon_color = Color(0.68, 0.72, 0.68)
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.fog_enabled = true
	env.fog_light_color = Color(0.78, 0.84, 0.90)
	env.fog_density = 0.0018

	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42.0, -32.0, 0.0)
	sun.light_color = Color(1.0, 0.95, 0.86)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 105.0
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
	_asphalt_mat.albedo_texture = _make_noise_texture(0.08, Color(0.16, 0.16, 0.18), Color(0.24, 0.24, 0.26))
	_asphalt_mat.roughness = 0.88
	_asphalt_mat.uv1_triplanar = true
	_asphalt_mat.uv1_world_triplanar = true
	_asphalt_mat.uv1_scale = Vector3(0.22, 0.22, 0.22)

	_grass_mat = StandardMaterial3D.new()
	_grass_mat.albedo_texture = _make_noise_texture(0.04, Color(0.25, 0.42, 0.18), Color(0.42, 0.50, 0.24))
	_grass_mat.roughness = 0.95
	_grass_mat.uv1_triplanar = true
	_grass_mat.uv1_world_triplanar = true
	_grass_mat.uv1_scale = Vector3(0.08, 0.08, 0.08)

	_footpath_mat = StandardMaterial3D.new()
	_footpath_mat.albedo_texture = _make_noise_texture(0.12, Color(0.56, 0.54, 0.50), Color(0.68, 0.65, 0.60))
	_footpath_mat.roughness = 0.85
	_footpath_mat.uv1_triplanar = true
	_footpath_mat.uv1_world_triplanar = true

	_divider_mat = StandardMaterial3D.new()
	_divider_mat.albedo_color = Color(0.95, 0.78, 0.12)
	_divider_mat.roughness = 0.6

	_line_mat = StandardMaterial3D.new()
	_line_mat.albedo_color = Color(0.94, 0.94, 0.92)
	_line_mat.roughness = 0.5

func _build_ground_and_road() -> void:
	var road_body := StaticBody3D.new()
	road_body.name = "RoadPhysics"
	road_body.add_to_group("road")
	add_child(road_body)

	# Full flat driveable ground + road collider
	var ground_col := CollisionShape3D.new()
	var gbox := BoxShape3D.new()
	gbox.size = Vector3(180.0, 1.0, ROUTE_LENGTH + 200.0)
	ground_col.shape = gbox
	ground_col.position = Vector3(0.0, -0.5, ROUTE_LENGTH * 0.5)
	road_body.add_child(ground_col)

	# Visual terrain grass
	var terrain := MeshInstance3D.new()
	var tmesh := BoxMesh.new()
	tmesh.size = Vector3(240.0, 0.4, ROUTE_LENGTH + 220.0)
	terrain.mesh = tmesh
	terrain.material_override = _grass_mat
	terrain.position = Vector3(0.0, -0.22, ROUTE_LENGTH * 0.5)
	add_child(terrain)

	# 4-Lane Asphalt Highway (21m wide)
	var road := MeshInstance3D.new()
	var rmesh := BoxMesh.new()
	rmesh.size = Vector3(ROAD_HALF_WIDTH * 2.0, 0.08, ROUTE_LENGTH + 80.0)
	road.mesh = rmesh
	road.material_override = _asphalt_mat
	road.position = Vector3(0.0, -0.02, ROUTE_LENGTH * 0.5)
	add_child(road)

	# Side footpaths / shoulders
	for side in [-1.0, 1.0]:
		var fp := MeshInstance3D.new()
		var fpm := BoxMesh.new()
		fpm.size = Vector3(4.5, 0.14, ROUTE_LENGTH + 80.0)
		fp.mesh = fpm
		fp.material_override = _footpath_mat
		fp.position = Vector3(side * (ROAD_HALF_WIDTH + 2.25), 0.02, ROUTE_LENGTH * 0.5)
		add_child(fp)

	# Center divider blocks (breaks at intersections and stops)
	var dark_mat := StandardMaterial3D.new()
	dark_mat.albedo_color = Color(0.14, 0.14, 0.16)
	var z: float = 10.0
	var toggle: bool = false
	while z < ROUTE_LENGTH:
		if absf(z - 260.0) > 18.0 and absf(z - 2120.0) > 18.0:
			var div := MeshInstance3D.new()
			var dm := BoxMesh.new()
			dm.size = Vector3(0.65, 0.36, 5.5)
			div.mesh = dm
			div.material_override = _divider_mat if toggle else dark_mat
			div.position = Vector3(0.0, 0.18, z)
			add_child(div)
			toggle = not toggle
		z += 6.0

	# White dashed lane dividers (x = +5.25 and x = -5.25)
	var lz: float = 8.0
	while lz < ROUTE_LENGTH:
		for lx in [5.25, -5.25]:
			var dash := MeshInstance3D.new()
			var lm := BoxMesh.new()
			lm.size = Vector3(0.22, 0.03, 4.5)
			dash.mesh = lm
			dash.material_override = _line_mat
			dash.position = Vector3(lx, 0.03, lz)
			add_child(dash)
		lz += 14.0

	# Invisible boundary guard walls at far left/right so bus never falls off map
	for side in [-1.0, 1.0]:
		var wall := StaticBody3D.new()
		var wcol := CollisionShape3D.new()
		var wbox := BoxShape3D.new()
		wbox.size = Vector3(1.0, 6.0, ROUTE_LENGTH + 120.0)
		wcol.shape = wbox
		wcol.position = Vector3(side * 34.0, 3.0, ROUTE_LENGTH * 0.5)
		wall.add_child(wcol)
		add_child(wall)

	# End barrier after City B
	var end_wall := StaticBody3D.new()
	var ecol := CollisionShape3D.new()
	var ebox := BoxShape3D.new()
	ebox.size = Vector3(68.0, 6.0, 2.0)
	ecol.shape = ebox
	ecol.position = Vector3(0.0, 3.0, ROUTE_LENGTH + 20.0)
	end_wall.add_child(ecol)
	add_child(end_wall)

func _build_city_a() -> void:
	# Welcome Gate / Sign
	_create_signboard("PURANA NAGAR (CITY A)", Vector3(13.2, 4.2, 22.0), Color(0.95, 0.45, 0.1))

	# Starting Bus Stand (Left side +X)
	_spawn_glb_normalized("res://assets/models/bus_stand.glb", 3.6, Vector3(13.8, 0.08, 48.0), -90.0)
	_create_stop_zone("bus_stand_a", "City A Bus Stand - Passengers Bharo", Vector3(8.5, 1.5, 48.0), Vector3(7.0, 3.5, 16.0))
	_spawn_stop_passengers("bus_stand_a", Vector3(12.2, 0.1, 48.0), 4)

	# Old Indian Houses (house_3, house_4, house_5) on both sides
	var desi_houses := [
		"res://assets/models/house_3.glb",
		"res://assets/models/house_4.glb",
		"res://assets/models/house_5.glb"
	]
	var z: float = 85.0
	var idx: int = 0
	while z <= 420.0:
		if absf(z - 210.0) > 25.0 and absf(z - 260.0) > 22.0 and absf(z - 360.0) > 22.0:
			var left_model: String = desi_houses[idx % desi_houses.size()]
			_spawn_glb_normalized(left_model, 7.2, Vector3(21.5, 0.0, z), -90.0)
		if absf(z - 260.0) > 22.0:
			var right_model: String = desi_houses[(idx + 1) % desi_houses.size()]
			_spawn_glb_normalized(right_model, 7.2, Vector3(-21.5, 0.0, z), 90.0)
		if idx % 2 == 0:
			_build_street_lamp(Vector3(12.8, 0.0, z - 12.0), -1.0)
			_build_street_lamp(Vector3(-12.8, 0.0, z - 12.0), 1.0)
		idx += 1
		z += 38.0

	# Procedural Roadside Indian Mandir at z = 210 (+X)
	_build_indian_mandir(Vector3(19.5, 0.0, 210.0))

	# City A Exit Roadside Pickup at z = 360
	_spawn_glb_normalized("res://assets/models/bus_stand.glb", 3.5, Vector3(13.8, 0.08, 360.0), -90.0)
	_create_stop_zone("pickup_1", "Roadside Stop - Passengers Chadhane Hain", Vector3(8.5, 1.5, 360.0), Vector3(7.0, 3.5, 15.0))
	_spawn_stop_passengers("pickup_1", Vector3(12.2, 0.1, 360.0), 3)

func _build_highway() -> void:
	_create_signboard("NH-44 HIGHWAY -> MODERN CITY B", Vector3(13.5, 4.2, 470.0), Color(0.1, 0.48, 0.22))

	# Procedural Neem trees along both sides of the highway
	var z: float = 510.0
	while z <= 1920.0:
		var skip_left: bool = (absf(z - 820.0) < 42.0) or (absf(z - 1280.0) < 42.0) or (absf(z - 1560.0) < 24.0) or (absf(z - 1760.0) < 35.0)
		if not skip_left:
			_build_neem_tree(Vector3(16.5 + randf_range(0.0, 4.5), 0.0, z), randf_range(0.9, 1.35))
		_build_neem_tree(Vector3(-16.5 - randf_range(0.0, 5.5), 0.0, z + 14.0), randf_range(0.9, 1.4))
		z += 44.0

	# --- 1. HP PETROL PUMP (z = 820, Left side +X) ---
	_create_parking_pad(Vector3(16.0, 0.04, 820.0), Vector3(14.0, 0.08, 34.0))
	_spawn_glb_normalized("res://assets/models/petrol_pump.glb", 7.6, Vector3(19.5, 0.08, 820.0), -90.0)
	_create_signboard("HP PETROL PUMP - DIESEL", Vector3(13.5, 4.6, 800.0), Color(0.08, 0.25, 0.65))
	_create_stop_zone("petrol_pump", "HP Petrol Pump - Diesel Bharwao", Vector3(13.5, 1.5, 820.0), Vector3(9.5, 4.0, 20.0))

	# --- 2. INDIAN DHABA (z = 1280, Left side +X) ---
	_create_parking_pad(Vector3(16.5, 0.04, 1280.0), Vector3(15.0, 0.08, 38.0))
	_spawn_glb_normalized("res://assets/models/dhaba.glb", 6.2, Vector3(21.5, 0.08, 1280.0), -90.0)
	_create_signboard("APNA DESI DHABA - TEA BREAK", Vector3(13.5, 4.4, 1258.0), Color(0.85, 0.35, 0.08))
	_create_stop_zone("dhaba", "Desi Dhaba - Chai Break (Door Kholo)", Vector3(12.5, 1.5, 1280.0), Vector3(9.5, 4.0, 22.0))
	_build_dhaba_charpais(Vector3(17.5, 0.08, 1280.0))

	# --- 3. HIGHWAY ROADSIDE PICKUP (z = 1560) ---
	_create_stop_zone("pickup_2", "Highway Stop - Passengers Khade Hain", Vector3(8.5, 1.5, 1560.0), Vector3(7.0, 3.5, 16.0))
	_spawn_stop_passengers("pickup_2", Vector3(12.2, 0.1, 1560.0), 3)

	# --- 4. PROCEDURAL BUS REPAIR SHOP (z = 1760, Left side +X) ---
	_create_parking_pad(Vector3(16.0, 0.04, 1760.0), Vector3(14.0, 0.08, 32.0))
	_build_repair_shop(Vector3(21.0, 0.08, 1760.0))
	_create_stop_zone("repair_shop", "Mechanic Repair Shop - Bus Repair", Vector3(13.0, 1.5, 1760.0), Vector3(9.5, 4.0, 20.0))

func _build_city_b() -> void:
	_create_signboard("WELCOME TO MODERN CITY B", Vector3(13.5, 4.4, 1975.0), Color(0.12, 0.35, 0.78))

	var modern_houses := [
		"res://assets/models/house_1.glb",
		"res://assets/models/house_2.glb"
	]
	var z: float = 2010.0
	var idx: int = 0
	while z <= 2340.0:
		if absf(z - 2120.0) > 24.0:
			if idx % 2 == 0:
				_spawn_glb_normalized(modern_houses[idx % 2], 8.8, Vector3(21.5, 0.0, z), -90.0)
				_build_modern_tower(Vector3(-22.5, 0.0, z), randf_range(16.0, 26.0))
			else:
				_build_modern_tower(Vector3(22.5, 0.0, z), randf_range(16.0, 24.0))
				_spawn_glb_normalized(modern_houses[(idx + 1) % 2], 8.8, Vector3(-21.5, 0.0, z), 90.0)
			_build_street_lamp(Vector3(12.8, 0.0, z - 10.0), -1.0)
			_build_street_lamp(Vector3(-12.8, 0.0, z - 10.0), 1.0)
		idx += 1
		z += 42.0

	# Final Destination: Modern City B Bus Terminal (z = 2390)
	_create_parking_pad(Vector3(14.5, 0.04, 2390.0), Vector3(12.0, 0.08, 30.0))
	_build_modern_terminal(Vector3(19.5, 0.08, 2390.0))
	_create_signboard("CITY B BUS TERMINAL - STOP HERE", Vector3(12.5, 4.6, 2370.0), Color(0.1, 0.58, 0.28))
	_create_stop_zone("city_b_terminal", "City B Terminal - Trip Complete Karo!", Vector3(10.0, 1.5, 2390.0), Vector3(9.5, 4.0, 20.0))

# --- PROCEDURAL INDIAN ARCHITECTURE & TREES ---

func _build_neem_tree(pos: Vector3, s: float) -> void:
	var tree := Node3D.new()
	tree.position = pos
	tree.scale = Vector3.ONE * s
	add_child(tree)

	var trunk_mat := StandardMaterial3D.new()
	trunk_mat.albedo_color = Color(0.32, 0.22, 0.14)
	trunk_mat.roughness = 0.92

	var leaf_mat := StandardMaterial3D.new()
	leaf_mat.albedo_color = Color(0.16, 0.42, 0.14)
	leaf_mat.roughness = 0.85

	var trunk := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.22
	tm.bottom_radius = 0.36
	tm.height = 4.2
	trunk.mesh = tm
	trunk.material_override = trunk_mat
	trunk.position = Vector3(0.0, 2.1, 0.0)
	tree.add_child(trunk)

	var puffs := [
		{"p": Vector3(0.0, 5.2, 0.0), "r": 2.3},
		{"p": Vector3(1.3, 4.6, 0.7), "r": 1.6},
		{"p": Vector3(-1.2, 4.7, -0.6), "r": 1.7},
		{"p": Vector3(0.3, 6.2, -0.4), "r": 1.5}
	]
	for pf in puffs:
		var crown := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = pf["r"]
		sm.height = pf["r"] * 1.65
		sm.radial_segments = 10
		sm.rings = 6
		crown.mesh = sm
		crown.material_override = leaf_mat
		crown.position = pf["p"]
		tree.add_child(crown)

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

	# Shikhara (Temple Spire)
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

	# Saffron Flag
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

	_create_signboard("SHRI RAM MANDIR", pos + Vector3(-4.8, 3.4, -3.2), Color(0.92, 0.38, 0.06))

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
	bm.size = Vector3(5.0, 4.8, 12.0)
	back.mesh = bm
	back.material_override = wall_mat
	back.position = Vector3(1.5, 2.4, 0.0)
	shop.add_child(back)

	var canopy := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(10.0, 0.4, 13.0)
	canopy.mesh = cm
	canopy.material_override = roof_mat
	canopy.position = Vector3(-1.0, 5.0, 0.0)
	shop.add_child(canopy)

	_create_signboard("BUS REPAIR & SERVICE", pos + Vector3(-5.8, 4.6, -5.5), Color(0.15, 0.4, 0.78))

func _build_modern_tower(pos: Vector3, h: float) -> void:
	var tower := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(11.0, h, 14.0)
	tower.mesh = tm
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _make_noise_texture(0.18, Color(0.18, 0.30, 0.44), Color(0.68, 0.78, 0.88))
	mat.roughness = 0.25
	mat.metallic = 0.4
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	tower.material_override = mat
	tower.position = Vector3(pos.x, h * 0.5, pos.z)
	add_child(tower)

func _build_modern_terminal(pos: Vector3) -> void:
	var term := Node3D.new()
	term.position = pos
	add_child(term)

	var roof_mat := StandardMaterial3D.new()
	roof_mat.albedo_color = Color(0.12, 0.45, 0.75)
	roof_mat.metallic = 0.3

	var pillar_mat := StandardMaterial3D.new()
	pillar_mat.albedo_color = Color(0.88, 0.90, 0.92)

	var roof := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(10.0, 0.5, 22.0)
	roof.mesh = rm
	roof.material_override = roof_mat
	roof.position = Vector3(-1.5, 5.6, 0.0)
	term.add_child(roof)

	for pz in [-8.0, 0.0, 8.0]:
		var p := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.28
		pm.bottom_radius = 0.32
		pm.height = 5.6
		p.mesh = pm
		p.material_override = pillar_mat
		p.position = Vector3(2.2, 2.8, pz)
		term.add_child(p)

func _build_dhaba_charpais(center: Vector3) -> void:
	var wood_mat := StandardMaterial3D.new()
	wood_mat.albedo_color = Color(0.55, 0.36, 0.18)
	for offset_z in [-4.5, 0.0, 4.5]:
		var cot := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(1.1, 0.45, 2.0)
		cot.mesh = cm
		cot.material_override = wood_mat
		cot.position = center + Vector3(0.0, 0.25, offset_z)
		add_child(cot)

	# Pre-spawn hidden dhaba passengers (shown during Dhaba tea break)
	var npc_paths := [
		"res://assets/models/npc_1.glb",
		"res://assets/models/npc_2.glb",
		"res://assets/models/npc_3.glb",
		"res://assets/models/npc_female.glb"
	]
	for i in range(npc_paths.size()):
		var n := _spawn_glb_normalized(npc_paths[i], 1.72, center + Vector3(-1.6, 0.02, -4.5 + i * 3.0), -90.0)
		if n != null:
			n.visible = false
			_dhaba_npcs.append(n)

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
		tl["timer"] = fmod(tl["timer"] + delta, 18.0)
		var red_now: bool = tl["timer"] >= 11.0
		tl["is_red"] = red_now
		(tl["red_mat"] as StandardMaterial3D).emission_enabled = red_now
		(tl["green_mat"] as StandardMaterial3D).emission_enabled = not red_now

func is_red_light_ahead(z_pos: float, dir_z: float) -> bool:
	for tl in _traffic_lights:
		if not tl["is_red"]:
			continue
		var tz: float = tl["z"]
		if dir_z > 0.0 and z_pos < tz - 2.0 and z_pos > tz - 22.0:
			return true
		elif dir_z < 0.0 and z_pos > tz + 2.0 and z_pos < tz + 22.0:
			return true
	return false

# --- INTERACTIVE ZONES, PADS, SIGNBOARDS & PASSENGERS ---

func _create_parking_pad(pos: Vector3, sz: Vector3) -> void:
	var pad := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = sz
	pad.mesh = pm
	pad.material_override = _asphalt_mat
	pad.position = pos
	add_child(pad)

func _create_signboard(text: String, pos: Vector3, bg_col: Color) -> void:
	var board := Node3D.new()
	board.position = pos
	add_child(board)

	var panel := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(5.8, 1.35, 0.16)
	panel.mesh = pm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = bg_col
	panel.material_override = mat
	board.add_child(panel)

	var lbl := Label3D.new()
	lbl.text = text
	lbl.font_size = 44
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

func _create_stop_zone(zone_id: String, label: String, pos: Vector3, sz: Vector3) -> void:
	var area := Area3D.new()
	area.position = pos
	area.monitoring = true
	area.monitorable = false
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = sz
	col.shape = box
	area.add_child(col)

	# Glowing yellow parking box outline on ground
	var marker := MeshInstance3D.new()
	var mm := BoxMesh.new()
	mm.size = Vector3(sz.x - 0.8, 0.04, sz.z - 0.8)
	marker.mesh = mm
	var mmat := StandardMaterial3D.new()
	mmat.albedo_color = Color(1.0, 0.85, 0.1, 0.28)
	mmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mmat.emission = Color(1.0, 0.82, 0.05)
	mmat.emission_enabled = true
	marker.material_override = mmat
	marker.position = Vector3(0.0, -pos.y + 0.07, 0.0)
	area.add_child(marker)

	area.body_entered.connect(_on_zone_entered.bind(zone_id, label))
	area.body_exited.connect(_on_zone_exited.bind(zone_id))
	add_child(area)

func _on_zone_entered(body: Node3D, zone_id: String, label: String) -> void:
	if body is VehicleBody3D:
		GameState.set_zone(zone_id, label)

func _on_zone_exited(body: Node3D, zone_id: String) -> void:
	if body is VehicleBody3D and GameState.current_zone == zone_id:
		GameState.set_zone("", "")

func _spawn_stop_passengers(zone_id: String, base_pos: Vector3, count: int) -> void:
	var npc_paths := [
		"res://assets/models/npc_1.glb",
		"res://assets/models/npc_2.glb",
		"res://assets/models/npc_3.glb",
		"res://assets/models/npc_4.glb",
		"res://assets/models/npc_female.glb"
	]
	var arr: Array[Node3D] = []
	for i in range(count):
		var path: String = npc_paths[(i + zone_id.length()) % npc_paths.size()]
		var offset := Vector3(randf_range(-0.6, 0.6), 0.0, (i - count * 0.5) * 1.45)
		var npc := _spawn_glb_normalized(path, 1.72, base_pos + offset, -90.0)
		if npc != null:
			arr.append(npc)
	_stop_npcs[zone_id] = arr

func consume_stop_passengers(zone_id: String) -> int:
	if not _stop_npcs.has(zone_id):
		return 0
	var arr: Array = _stop_npcs[zone_id]
	var boarded: int = 0
	for n in arr:
		if is_instance_valid(n) and (n as Node3D).visible:
			(n as Node3D).visible = false
			boarded += 1
	return boarded

func set_dhaba_passengers_outside(outside: bool) -> void:
	for n in _dhaba_npcs:
		if is_instance_valid(n):
			n.visible = outside

# --- SAFE NORMALIZED GLB LOADER ---

func _spawn_glb_normalized(path: String, target_height: float, pos: Vector3, yaw_deg: float) -> Node3D:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees.y = yaw_deg
	add_child(holder)

	if not ResourceLoader.exists(path):
		return holder

	var packed: PackedScene
	if _scene_cache.has(path):
		packed = _scene_cache[path]
	else:
		packed = load(path)
		if packed != null:
			_scene_cache[path] = packed

	if packed == null:
		return holder

	var inst := packed.instantiate()
	holder.add_child(inst)

	var aabb := _compute_aabb(inst)
	if aabb.size.y > 0.001:
		var sf: float = target_height / aabb.size.y
		inst.scale = Vector3.ONE * sf
		var new_aabb := _compute_aabb(inst)
		var center := new_aabb.get_center()
		inst.position = Vector3(-center.x, -new_aabb.position.y, -center.z)
	return holder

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
