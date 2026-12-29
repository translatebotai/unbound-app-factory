extends Node3D

const LANE_HALF_WIDTH: float = 5.4
const SCROLL_MIN_Z: float = -88.0
const SCROLL_MAX_Z: float = 18.0
const SCROLL_SPAN: float = SCROLL_MAX_Z - SCROLL_MIN_Z

var scroll_speed: float = 14.0
var _camera: Camera3D
var _target_cam_x: float = 0.0
var _shake_amount: float = 0.0

var _scrolling_stripes: Array[Node3D] = []
var _scrolling_props: Array[Node3D] = []

func _ready() -> void:
	_setup_lighting_and_sky()
	_setup_camera()
	_build_static_highway()
	_build_scrolling_elements()

func _process(delta: float) -> void:
	if GameState.is_playing and scroll_speed > 0.05:
		var move_z: float = scroll_speed * delta
		for s in _scrolling_stripes:
			s.position.z += move_z
			if s.position.z > SCROLL_MAX_Z:
				s.position.z -= SCROLL_SPAN
		for p in _scrolling_props:
			p.position.z += move_z
			if p.position.z > SCROLL_MAX_Z:
				p.position.z -= SCROLL_SPAN

	_update_camera(delta)

func set_scroll_speed(spd: float) -> void:
	scroll_speed = maxf(0.0, spd)

func set_follow_x(squad_x: float) -> void:
	_target_cam_x = clampf(squad_x * 0.36, -1.8, 1.8)

func add_shake(amount: float) -> void:
	_shake_amount = clampf(_shake_amount + amount, 0.0, 1.2)

func _setup_lighting_and_sky() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.16, 0.44, 0.82)
	sky_mat.sky_horizon_color = Color(0.68, 0.82, 0.94)
	sky_mat.ground_bottom_color = Color(0.24, 0.28, 0.34)
	sky_mat.ground_horizon_color = Color(0.62, 0.72, 0.82)
	sky.sky_material = sky_mat
	env.sky = sky

	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.78
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.fog_enabled = true
	env.fog_light_color = Color(0.68, 0.78, 0.88)
	env.fog_density = 0.0085

	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, 26.0, 0.0)
	sun.light_color = Color(1.0, 0.97, 0.90)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 75.0
	add_child(sun)

func _setup_camera() -> void:
	_camera = Camera3D.new()
	_camera.current = true
	_camera.fov = 50.0
	_camera.far = 160.0
	_camera.position = Vector3(0.0, 13.0, 11.8)
	add_child(_camera)
	_camera.look_at(Vector3(0.0, 1.0, -10.5), Vector3.UP)

func _update_camera(delta: float) -> void:
	if _camera == null:
		return
	_shake_amount = maxf(0.0, _shake_amount - delta * 3.2)
	var shake_off := Vector3.ZERO
	if _shake_amount > 0.01:
		shake_off = Vector3(
			randf_range(-_shake_amount, _shake_amount),
			randf_range(-_shake_amount, _shake_amount),
			0.0
		) * 0.45

	var cur_x: float = lerpf(_camera.position.x, _target_cam_x, clampf(delta * 6.5, 0.0, 1.0))
	_camera.position = Vector3(cur_x, 13.0, 11.8) + shake_off
	_camera.look_at(Vector3(cur_x * 0.55, 1.0, -10.5), Vector3.UP)

func _build_static_highway() -> void:
	var road_mat := _mat(Color(0.18, 0.20, 0.24), 0.85, 0.05)
	var shoulder_mat := _mat(Color(0.36, 0.38, 0.42), 0.90, 0.05)
	var barrier_mat := _mat(Color(0.76, 0.78, 0.82), 0.78, 0.08)
	var hazard_mat := _mat(Color(0.95, 0.68, 0.12), 0.55, 0.10)
	var ground_mat := _mat(Color(0.28, 0.34, 0.24), 0.96, 0.0)

	# Outer ground plane
	_box(self, Vector3(110.0, 0.4, 150.0), Vector3(0.0, -0.75, -38.0), ground_mat)

	# Main combat road deck
	_box(self, Vector3(LANE_HALF_WIDTH * 2.0, 0.4, 130.0), Vector3(0.0, -0.2, -36.0), road_mat)

	# Left & Right raised sidewalks + concrete barriers
	for sx in [-1.0, 1.0]:
		var edge_x: float = sx * (LANE_HALF_WIDTH + 0.65)
		_box(self, Vector3(1.3, 0.55, 130.0), Vector3(edge_x, 0.05, -36.0), shoulder_mat)
		_box(self, Vector3(0.55, 0.95, 130.0), Vector3(sx * (LANE_HALF_WIDTH + 0.25), 0.48, -36.0), barrier_mat)
		_box(self, Vector3(0.60, 0.18, 130.0), Vector3(sx * (LANE_HALF_WIDTH + 0.25), 0.82, -36.0), hazard_mat)

	# Player defense line indicator at Z = 0
	var line_mat := _mat(Color(0.18, 0.76, 1.0), 0.35, 0.1)
	line_mat.emission = Color(0.18, 0.76, 1.0)
	line_mat.emission_enabled = true
	line_mat.emission_energy_multiplier = 1.4
	_box(self, Vector3(LANE_HALF_WIDTH * 1.92, 0.04, 0.22), Vector3(0.0, 0.02, 1.2), line_mat)

func _build_scrolling_elements() -> void:
	var stripe_mat := _mat(Color(0.92, 0.88, 0.65), 0.65, 0.05)
	var pole_mat := _mat(Color(0.24, 0.27, 0.32), 0.55, 0.45)
	var lamp_mat := _mat(Color(1.0, 0.94, 0.75), 0.2, 0.1)
	lamp_mat.emission = Color(1.0, 0.92, 0.70)
	lamp_mat.emission_enabled = true
	lamp_mat.emission_energy_multiplier = 1.8

	var bld_colors: Array[Color] = [
		Color(0.46, 0.48, 0.52),
		Color(0.54, 0.46, 0.40),
		Color(0.38, 0.44, 0.50),
		Color(0.50, 0.52, 0.46)
	]
	var win_mat := _mat(Color(0.18, 0.28, 0.38), 0.15, 0.55)

	# Center & lane dashed markings
	var z: float = SCROLL_MIN_Z
	while z < SCROLL_MAX_Z:
		var holder := Node3D.new()
		holder.position = Vector3(0.0, 0.02, z)
		add_child(holder)
		_box(holder, Vector3(0.22, 0.02, 2.8), Vector3(0.0, 0.0, 0.0), stripe_mat)
		_box(holder, Vector3(0.14, 0.02, 2.2), Vector3(-2.7, 0.0, 0.0), stripe_mat)
		_box(holder, Vector3(0.14, 0.02, 2.2), Vector3(2.7, 0.0, 0.0), stripe_mat)
		_scrolling_stripes.append(holder)
		z += 7.0

	# Side lamps + stylized city silhouettes for strong forward speed feel
	var pz: float = SCROLL_MIN_Z
	var idx: int = 0
	while pz < SCROLL_MAX_Z:
		var row := Node3D.new()
		row.position = Vector3(0.0, 0.0, pz)
		add_child(row)

		for sx in [-1.0, 1.0]:
			# Streetlamp
			var px: float = sx * (LANE_HALF_WIDTH + 1.0)
			_box(row, Vector3(0.18, 5.2, 0.18), Vector3(px, 2.6, 0.0), pole_mat)
			_box(row, Vector3(1.4, 0.14, 0.18), Vector3(px - sx * 0.65, 5.15, 0.0), pole_mat)
			_box(row, Vector3(0.55, 0.14, 0.26), Vector3(px - sx * 1.15, 5.05, 0.0), lamp_mat)

			# Outer building block
			var bh: float = 6.0 + float((idx * 3 + (1 if sx > 0 else 2)) % 5) * 2.4
			var bw: float = 6.5
			var bd: float = 9.0
			var bx: float = sx * (LANE_HALF_WIDTH + 6.8 + float(idx % 3) * 1.2)
			var bmat := _mat(bld_colors[(idx + (0 if sx > 0 else 2)) % bld_colors.size()], 0.88, 0.04)
			_box(row, Vector3(bw, bh, bd), Vector3(bx, bh * 0.5 - 0.5, 0.0), bmat)
			_box(row, Vector3(0.12, bh * 0.65, bd * 0.68), Vector3(bx - sx * (bw * 0.5 + 0.04), bh * 0.52, 0.0), win_mat)

		_scrolling_props.append(row)
		idx += 1
		pz += 15.0

func _mat(col: Color, rough: float = 0.75, met: float = 0.05) -> StandardMaterial3D:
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
