extends Node3D

const BUS_SCRIPT := preload("res://scripts/bus_controller.gd")
const HUD_SCRIPT := preload("res://scripts/bus_hud.gd")

var _bus: VehicleBody3D
var _hud: CanvasLayer

func _ready() -> void:
	_setup_environment()
	_build_rajasthan_world()

	_bus = BUS_SCRIPT.new()
	_bus.name = "RajasthanBus"
	_bus.position = Vector3(0.0, 0.85, 0.0)
	add_child(_bus)

	_hud = HUD_SCRIPT.new()
	_hud.name = "BusHUD"
	add_child(_hud)
	_hud.setup(_bus)

func _setup_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var smat := ProceduralSkyMaterial.new()
	smat.sky_top_color = Color(0.18, 0.45, 0.78)
	smat.sky_horizon_color = Color(0.84, 0.76, 0.64)
	smat.ground_bottom_color = Color(0.42, 0.34, 0.24)
	smat.ground_horizon_color = Color(0.76, 0.68, 0.56)
	sky.sky_material = smat
	env.sky = sky

	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.68, 0.62)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC

	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42.0, 34.0, 0.0)
	sun.light_color = Color(1.0, 0.94, 0.82)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.55
	sun.directional_shadow_max_distance = 110.0
	add_child(sun)

func _build_rajasthan_world() -> void:
	var world_body := StaticBody3D.new()
	world_body.name = "WorldStatic"
	add_child(world_body)

	var sand_mat := _mat(Color(0.62, 0.50, 0.34), 0.96)
	var road_mat := _mat(Color(0.15, 0.16, 0.18), 0.94)
	var line_mat := _mat(Color(0.95, 0.80, 0.20), 0.85)
	var white_mat := _mat(Color(0.86, 0.86, 0.84), 0.85)
	var red_mat := _mat(Color(0.72, 0.16, 0.14), 0.82)
	var sandstone_mat := _mat(Color(0.76, 0.48, 0.34), 0.90)
	var cream_mat := _mat(Color(0.88, 0.80, 0.66), 0.88)
	var pole_mat := _mat(Color(0.24, 0.26, 0.30), 0.65)
	var trunk_mat := _mat(Color(0.36, 0.24, 0.14), 0.95)
	var leaf_mat := _mat(Color(0.20, 0.42, 0.18), 0.92)

	# Huge flat terrain (360m x 360m) with solid physics floor
	_add_solid_box(world_body, Vector3(380.0, 2.0, 380.0), Vector3(0.0, -1.0, 80.0), sand_mat, false)

	# Outer boundary walls so bus never falls off the map
	_add_solid_box(world_body, Vector3(380.0, 4.0, 3.0), Vector3(0.0, 2.0, -108.0), sandstone_mat, true)
	_add_solid_box(world_body, Vector3(380.0, 4.0, 3.0), Vector3(0.0, 2.0, 268.0), sandstone_mat, true)
	_add_solid_box(world_body, Vector3(3.0, 4.0, 380.0), Vector3(-188.0, 2.0, 80.0), sandstone_mat, true)
	_add_solid_box(world_body, Vector3(3.0, 4.0, 380.0), Vector3(188.0, 2.0, 80.0), sandstone_mat, true)

	# --- WIDE HIGHWAY LOOP (Start Straight -> Right Turn -> Back Straight -> Return) ---
	# 1. Main Straight Highway (Z: -40 to +210, X = 0, width 16m)
	_add_visual_box(Vector3(16.0, 0.06, 250.0), Vector3(0.0, 0.03, 85.0), road_mat)
	# 2. North Connector (X: -8 to +138, Z = +202, width 16m)
	_add_visual_box(Vector3(146.0, 0.06, 16.0), Vector3(65.0, 0.03, 202.0), road_mat)
	# 3. East Return Highway (X = +130, Z: -40 to +210, width 16m)
	_add_visual_box(Vector3(16.0, 0.06, 250.0), Vector3(130.0, 0.03, 85.0), road_mat)
	# 4. South Connector back to Bus Stand (X: -8 to +138, Z = -32, width 16m)
	_add_visual_box(Vector3(146.0, 0.06, 16.0), Vector3(65.0, 0.03, -32.0), road_mat)

	# Center dashed yellow road lines
	for z in range(-22, 198, 12):
		_add_visual_box(Vector3(0.24, 0.08, 5.0), Vector3(0.0, 0.04, float(z)), line_mat)
		_add_visual_box(Vector3(0.24, 0.08, 5.0), Vector3(130.0, 0.04, float(z)), line_mat)
	for x in range(12, 124, 12):
		_add_visual_box(Vector3(5.0, 0.08, 0.24), Vector3(float(x), 0.04, 202.0), line_mat)
		_add_visual_box(Vector3(5.0, 0.08, 0.24), Vector3(float(x), 0.04, -32.0), line_mat)

	# --- RAJASTHAN ROADWAYS BUS STAND (Right beside spawn on Left) ---
	_add_solid_box(world_body, Vector3(9.0, 0.45, 28.0), Vector3(-13.0, 0.22, 2.0), cream_mat, true)
	_add_visual_box(Vector3(10.0, 0.35, 30.0), Vector3(-13.0, 4.9, 2.0), red_mat)
	for pz in [-10.0, 2.0, 14.0]:
		_add_solid_box(world_body, Vector3(0.45, 4.7, 0.45), Vector3(-9.2, 2.45, pz), pole_mat, true)
		_add_solid_box(world_body, Vector3(0.45, 4.7, 0.45), Vector3(-16.8, 2.45, pz), pole_mat, true)

	var stand_sign := Label3D.new()
	stand_sign.text = "RAJASTHAN ROADWAYS\nBUS STAND"
	stand_sign.font_size = 72
	stand_sign.outline_size = 12
	stand_sign.modulate = Color(1.0, 0.92, 0.30)
	stand_sign.outline_modulate = Color(0.12, 0.04, 0.04)
	stand_sign.position = Vector3(-8.4, 4.4, 2.0)
	stand_sign.rotation_degrees.y = 90.0
	add_child(stand_sign)

	# --- SPEED BREAKERS (For testing real bus suspension!) ---
	for sb_z in [42.0, 118.0]:
		_add_solid_box(world_body, Vector3(15.6, 0.14, 1.3), Vector3(0.0, 0.07, sb_z), line_mat, false)

	# --- HIGHWAY DHABA & SANDSTONE BUILDINGS ---
	_add_solid_box(world_body, Vector3(14.0, 5.2, 22.0), Vector3(22.0, 2.6, 78.0), sandstone_mat, true)
	var dhaba_sign := Label3D.new()
	dhaba_sign.text = "RAJPUTANA HIGHWAY DHABA"
	dhaba_sign.font_size = 56
	dhaba_sign.outline_size = 10
	dhaba_sign.modulate = Color(1.0, 0.88, 0.24)
	dhaba_sign.position = Vector3(14.8, 4.1, 78.0)
	dhaba_sign.rotation_degrees.y = -90.0
	add_child(dhaba_sign)

	_add_solid_box(world_body, Vector3(18.0, 7.0, 14.0), Vector3(65.0, 3.5, 222.0), cream_mat, true)
	_add_solid_box(world_body, Vector3(16.0, 6.0, 20.0), Vector3(152.0, 3.0, 95.0), sandstone_mat, true)

	# --- ROADSIDE TREES & MILESTONES ---
	for z in range(-10, 190, 22):
		if absf(float(z) - 2.0) > 18.0:
			_add_tree(Vector3(-12.5, 0.0, float(z)), trunk_mat, leaf_mat)
		if absf(float(z) - 78.0) > 16.0:
			_add_tree(Vector3(12.5, 0.0, float(z)), trunk_mat, leaf_mat)
		_add_tree(Vector3(117.0, 0.0, float(z)), trunk_mat, leaf_mat)
		_add_tree(Vector3(143.0, 0.0, float(z)), trunk_mat, leaf_mat)

	# Direction signboard at the end of straight stretch
	_add_solid_box(world_body, Vector3(0.3, 4.8, 0.3), Vector3(-6.0, 2.4, 214.0), pole_mat, true)
	_add_solid_box(world_body, Vector3(0.3, 4.8, 0.3), Vector3(6.0, 2.4, 214.0), pole_mat, true)
	_add_visual_box(Vector3(13.0, 2.4, 0.25), Vector3(0.0, 4.2, 214.0), _mat(Color(0.08, 0.44, 0.20), 0.7))
	var dir_lbl := Label3D.new()
	dir_lbl.text = "JAIPUR / AJMER  --->"
	dir_lbl.font_size = 64
	dir_lbl.modulate = white_mat.albedo_color
	dir_lbl.position = Vector3(0.0, 4.2, 213.8)
	dir_lbl.rotation_degrees.y = 180.0
	add_child(dir_lbl)

func _add_tree(pos: Vector3, trunk_m: StandardMaterial3D, leaf_m: StandardMaterial3D) -> void:
	var t := Node3D.new()
	t.position = pos
	add_child(t)

	var tr := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.22
	cm.bottom_radius = 0.34
	cm.height = 3.2
	cm.radial_segments = 8
	tr.mesh = cm
	tr.material_override = trunk_m
	tr.position = Vector3(0.0, 1.6, 0.0)
	t.add_child(tr)

	var lf := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 2.1
	sm.height = 3.4
	sm.radial_segments = 10
	sm.rings = 6
	lf.mesh = sm
	lf.material_override = leaf_m
	lf.position = Vector3(0.0, 4.2, 0.0)
	t.add_child(lf)

func _add_solid_box(parent: StaticBody3D, sz: Vector3, pos: Vector3, m: StandardMaterial3D, cast_sh: bool) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_sh else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = sz
	col.shape = shape
	col.position = pos
	parent.add_child(col)

func _add_visual_box(sz: Vector3, pos: Vector3, m: StandardMaterial3D) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _mat(col: Color, rough: float = 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	return m
