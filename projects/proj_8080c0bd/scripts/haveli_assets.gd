extends RefCounted
## Procedural FastNoiseLite PBR textures, Bhootni ghost, and detailed Haveli furniture.

var wall_mat: StandardMaterial3D
var floor_mat: StandardMaterial3D
var ceil_mat: StandardMaterial3D
var wood_mat: StandardMaterial3D
var dark_wood_mat: StandardMaterial3D
var exit_wood_mat: StandardMaterial3D
var brass_mat: StandardMaterial3D
var iron_mat: StandardMaterial3D
var cloth_mat: StandardMaterial3D
var pillow_mat: StandardMaterial3D

func _make_noise_tex(
	noise_type: int,
	freq: float,
	col_a: Color,
	col_b: Color,
	as_normal: bool,
	bump: float = 12.0,
	dist_fn: int = FastNoiseLite.DISTANCE_EUCLIDEAN,
	ret_type: int = FastNoiseLite.RETURN_VALUE,
	stretch_y: float = 1.0
) -> NoiseTexture2D:
	var n := FastNoiseLite.new()
	n.noise_type = noise_type
	n.frequency = freq
	n.fractal_type = FastNoiseLite.FRACTAL_FBM
	n.fractal_octaves = 4
	n.domain_warp_enabled = false
	if noise_type == FastNoiseLite.TYPE_CELLULAR:
		n.cellular_distance_function = dist_fn
		n.cellular_return_type = ret_type
	if stretch_y != 1.0:
		n.frequency = freq
	var tex := NoiseTexture2D.new()
	tex.width = 256
	tex.height = 256
	tex.seamless = true
	tex.noise = n
	if as_normal:
		tex.as_normal_map = true
		tex.bump_strength = bump
	else:
		var g := Gradient.new()
		g.set_color(0, col_a)
		g.set_color(1, col_b)
		tex.color_ramp = g
	return tex

func build_materials() -> void:
	# Dirty cracked stone / aged haveli plaster walls
	wall_mat = StandardMaterial3D.new()
	wall_mat.albedo_texture = _make_noise_tex(
		FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 0.045,
		Color(0.14, 0.11, 0.09), Color(0.32, 0.26, 0.21), false
	)
	wall_mat.normal_enabled = true
	wall_mat.normal_texture = _make_noise_tex(
		FastNoiseLite.TYPE_CELLULAR, 0.06,
		Color.BLACK, Color.WHITE, true, 12.0,
		FastNoiseLite.DISTANCE_EUCLIDEAN, FastNoiseLite.RETURN_DISTANCE2_SUB
	)
	wall_mat.normal_scale = 1.45
	wall_mat.roughness = 0.92
	wall_mat.uv1_triplanar = true
	wall_mat.uv1_world_triplanar = true
	wall_mat.uv1_scale = Vector3(0.45, 0.45, 0.45)

	# Dark stone tiled floor
	floor_mat = StandardMaterial3D.new()
	floor_mat.albedo_texture = _make_noise_tex(
		FastNoiseLite.TYPE_CELLULAR, 0.075,
		Color(0.05, 0.05, 0.06), Color(0.18, 0.16, 0.15), false, 12.0,
		FastNoiseLite.DISTANCE_MANHATTAN, FastNoiseLite.RETURN_CELL_VALUE
	)
	floor_mat.normal_enabled = true
	floor_mat.normal_texture = _make_noise_tex(
		FastNoiseLite.TYPE_CELLULAR, 0.075,
		Color.BLACK, Color.WHITE, true, 12.0,
		FastNoiseLite.DISTANCE_MANHATTAN, FastNoiseLite.RETURN_DISTANCE2_SUB
	)
	floor_mat.normal_scale = 1.65
	floor_mat.roughness = 0.68
	floor_mat.metallic = 0.08
	floor_mat.uv1_triplanar = true
	floor_mat.uv1_world_triplanar = true
	floor_mat.uv1_scale = Vector3(0.6, 0.6, 0.6)

	# Damp soot ceiling
	ceil_mat = StandardMaterial3D.new()
	ceil_mat.albedo_texture = _make_noise_tex(
		FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 0.05,
		Color(0.05, 0.04, 0.05), Color(0.14, 0.12, 0.11), false
	)
	ceil_mat.normal_enabled = true
	ceil_mat.normal_texture = _make_noise_tex(
		FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 0.07,
		Color.BLACK, Color.WHITE, true, 12.0
	)
	ceil_mat.normal_scale = 1.15
	ceil_mat.roughness = 0.96
	ceil_mat.uv1_triplanar = true
	ceil_mat.uv1_world_triplanar = true
	ceil_mat.uv1_scale = Vector3(0.4, 0.4, 0.4)

	# Weathered wood-grain material (local triplanar so grain rotates with doors)
	var wood_albedo := _make_noise_tex(
		FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 0.09,
		Color(0.16, 0.08, 0.04), Color(0.36, 0.19, 0.09), false
	)
	var wood_norm := _make_noise_tex(
		FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 0.11,
		Color.BLACK, Color.WHITE, true, 12.0
	)

	wood_mat = StandardMaterial3D.new()
	wood_mat.albedo_texture = wood_albedo
	wood_mat.normal_enabled = true
	wood_mat.normal_texture = wood_norm
	wood_mat.normal_scale = 1.4
	wood_mat.roughness = 0.78
	wood_mat.uv1_triplanar = true
	wood_mat.uv1_scale = Vector3(2.2, 0.45, 2.2)

	dark_wood_mat = StandardMaterial3D.new()
	dark_wood_mat.albedo_texture = _make_noise_tex(
		FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 0.09,
		Color(0.10, 0.05, 0.025), Color(0.24, 0.12, 0.055), false
	)
	dark_wood_mat.normal_enabled = true
	dark_wood_mat.normal_texture = wood_norm
	dark_wood_mat.normal_scale = 1.5
	dark_wood_mat.roughness = 0.80
	dark_wood_mat.uv1_triplanar = true
	dark_wood_mat.uv1_scale = Vector3(2.4, 0.42, 2.4)

	exit_wood_mat = StandardMaterial3D.new()
	exit_wood_mat.albedo_texture = _make_noise_tex(
		FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 0.085,
		Color(0.24, 0.16, 0.04), Color(0.56, 0.39, 0.11), false
	)
	exit_wood_mat.normal_enabled = true
	exit_wood_mat.normal_texture = wood_norm
	exit_wood_mat.normal_scale = 1.55
	exit_wood_mat.roughness = 0.56
	exit_wood_mat.metallic = 0.25
	exit_wood_mat.uv1_triplanar = true
	exit_wood_mat.uv1_scale = Vector3(2.0, 0.45, 2.0)

	brass_mat = StandardMaterial3D.new()
	brass_mat.albedo_color = Color(0.84, 0.65, 0.22)
	brass_mat.metallic = 0.88
	brass_mat.roughness = 0.28

	iron_mat = StandardMaterial3D.new()
	iron_mat.albedo_color = Color(0.14, 0.14, 0.16)
	iron_mat.metallic = 0.72
	iron_mat.roughness = 0.52

	cloth_mat = StandardMaterial3D.new()
	cloth_mat.albedo_texture = _make_noise_tex(
		FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 0.08,
		Color(0.16, 0.05, 0.06), Color(0.32, 0.10, 0.11), false
	)
	cloth_mat.normal_enabled = true
	cloth_mat.normal_texture = _make_noise_tex(
		FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 0.14,
		Color.BLACK, Color.WHITE, true, 12.0
	)
	cloth_mat.normal_scale = 1.0
	cloth_mat.roughness = 0.95
	cloth_mat.uv1_triplanar = true

	pillow_mat = StandardMaterial3D.new()
	pillow_mat.albedo_color = Color(0.45, 0.40, 0.34)
	pillow_mat.roughness = 0.96

func _mesh_box(sz: Vector3, pos: Vector3, mat: Material, parent: Node3D, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	bm.material = mat
	mi.mesh = bm
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi

func _mesh_cyl(rt: float, rb: float, h: float, pos: Vector3, mat: Material, parent: Node3D, rot_deg: Vector3 = Vector3.ZERO, segs: int = 12) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = rt
	cm.bottom_radius = rb
	cm.height = h
	cm.radial_segments = segs
	cm.material = mat
	mi.mesh = cm
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi

func build_bhootni() -> Dictionary:
	var root := Node3D.new()
	var body := Node3D.new()
	root.add_child(body)

	var cloak_mat := StandardMaterial3D.new()
	cloak_mat.albedo_texture = _make_noise_tex(
		FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 0.14,
		Color(0.015, 0.012, 0.02), Color(0.08, 0.06, 0.085), false
	)
	cloak_mat.normal_enabled = true
	cloak_mat.normal_texture = _make_noise_tex(
		FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 0.18,
		Color.BLACK, Color.WHITE, true, 12.0
	)
	cloak_mat.normal_scale = 1.2
	cloak_mat.roughness = 0.94
	cloak_mat.uv1_triplanar = true

	var skin_mat := StandardMaterial3D.new()
	skin_mat.albedo_color = Color(0.76, 0.78, 0.72)
	skin_mat.normal_enabled = true
	skin_mat.normal_texture = _make_noise_tex(
		FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 0.22,
		Color.BLACK, Color.WHITE, true, 12.0
	)
	skin_mat.normal_scale = 0.9
	skin_mat.roughness = 0.72

	var dark_socket_mat := StandardMaterial3D.new()
	dark_socket_mat.albedo_color = Color(0.02, 0.01, 0.015)
	dark_socket_mat.roughness = 0.98

	var hair_mat := StandardMaterial3D.new()
	hair_mat.albedo_color = Color(0.02, 0.02, 0.025)
	hair_mat.roughness = 0.88

	var eye_mat := StandardMaterial3D.new()
	eye_mat.albedo_color = Color(1.0, 0.12, 0.08)
	eye_mat.emission_enabled = true
	eye_mat.emission = Color(1.0, 0.08, 0.04)
	eye_mat.emission_energy_multiplier = 4.2

	var claw_mat := StandardMaterial3D.new()
	claw_mat.albedo_color = Color(0.12, 0.08, 0.08)
	claw_mat.roughness = 0.45

	# Tattered black saree/cloak lower gown + torso
	_mesh_cyl(0.17, 0.48, 1.05, Vector3(0, 0.62, 0), cloak_mat, body, Vector3.ZERO, 14)
	_mesh_cyl(0.16, 0.21, 0.52, Vector3(0, 1.32, 0), cloak_mat, body, Vector3.ZERO, 12)
	# Floating dark shadow mist base ring
	_mesh_cyl(0.42, 0.62, 0.18, Vector3(0, 0.12, 0), cloak_mat, body, Vector3.ZERO, 14)
	# Ragged dangling saree strips around hem
	for i in range(8):
		var ang: float = (TAU / 8.0) * float(i)
		var r: float = 0.36 + float(i % 2) * 0.08
		var sx: float = cos(ang) * r
		var sz: float = sin(ang) * r
		var h: float = 0.48 + float(i % 3) * 0.14
		var strip := _mesh_box(Vector3(0.16, h, 0.03), Vector3(sx, 0.34, sz), cloak_mat, body)
		strip.rotation = Vector3(0.12, -ang + PI * 0.5, float((i % 2) * 2 - 1) * 0.08)

	# Draped saree pallu/shawl across shoulders
	_mesh_box(Vector3(0.56, 0.22, 0.30), Vector3(0, 1.48, 0.04), cloak_mat, body, Vector3(8, 0, 0))
	_mesh_box(Vector3(0.44, 0.85, 0.05), Vector3(0.06, 1.12, 0.19), cloak_mat, body, Vector3(14, 0, 6))

	# Neck & Head (pale skull facing -Z forward so look_at faces player)
	_mesh_cyl(0.065, 0.08, 0.20, Vector3(0, 1.62, 0), skin_mat, body, Vector3.ZERO, 10)
	var head := Node3D.new()
	head.position = Vector3(0, 1.78, -0.02)
	body.add_child(head)

	var skull := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 0.165
	sp.height = 0.38
	sp.material = skin_mat
	skull.mesh = sp
	skull.scale = Vector3(0.92, 1.08, 0.98)
	head.add_child(skull)

	# Hollow dark eye sockets & glowing red eyes on -Z face
	for ex in [-0.058, 0.058]:
		var sock := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.038
		sm.height = 0.065
		sm.material = dark_socket_mat
		sock.mesh = sm
		sock.position = Vector3(ex, 0.03, -0.132)
		head.add_child(sock)

		var eye := MeshInstance3D.new()
		var em := SphereMesh.new()
		em.radius = 0.017
		em.height = 0.034
		em.material = eye_mat
		eye.mesh = em
		eye.position = Vector3(ex, 0.032, -0.158)
		head.add_child(eye)

	# Dark screaming jaw cavity + faint cheekbone hollows
	_mesh_box(Vector3(0.095, 0.095, 0.05), Vector3(0, -0.095, -0.135), dark_socket_mat, head, Vector3(10, 0, 0))
	for cx in [-0.088, 0.088]:
		_mesh_box(Vector3(0.04, 0.032, 0.03), Vector3(cx, -0.025, -0.13), dark_socket_mat, head)

	# Eerie glowing red eyes OmniLight3D (shadow_enabled = false for mobile safety)
	var eye_light := OmniLight3D.new()
	eye_light.position = Vector3(0, 0.03, -0.32)
	eye_light.shadow_enabled = false
	eye_light.light_color = Color(1.0, 0.10, 0.06)
	eye_light.light_energy = 1.65
	eye_light.omni_range = 3.6
	head.add_child(eye_light)

	# Long wild messy black hair & tattered head veil
	_mesh_box(Vector3(0.36, 0.14, 0.34), Vector3(0, 0.14, 0.03), hair_mat, head)
	_mesh_box(Vector3(0.38, 0.72, 0.10), Vector3(0, -0.18, 0.15), hair_mat, head, Vector3(10, 0, 0))
	for hi in range(6):
		var hx: float = -0.16 + float(hi) * 0.064
		var side_z: float = -0.08 if (hi == 0 or hi == 5) else 0.14
		var len_h: float = 0.56 + float(hi % 2) * 0.22
		_mesh_box(Vector3(0.055, len_h, 0.045), Vector3(hx, -0.14, side_z), hair_mat, head, Vector3(float(hi % 3 - 1) * 5, 0, float(hi - 2) * 4))

	# Long bony clawed arms (pivoted at shoulders)
	var left_arm := _build_bhootni_arm(-1.0, skin_mat, cloak_mat, claw_mat)
	left_arm.position = Vector3(-0.24, 1.48, -0.02)
	body.add_child(left_arm)

	var right_arm := _build_bhootni_arm(1.0, skin_mat, cloak_mat, claw_mat)
	right_arm.position = Vector3(0.24, 1.48, -0.02)
	body.add_child(right_arm)

	return {
		"root": root,
		"body": body,
		"head": head,
		"left_arm": left_arm,
		"right_arm": right_arm,
		"eye_light": eye_light
	}

func _build_bhootni_arm(side: float, skin_mat: Material, cloak_mat: Material, claw_mat: Material) -> Node3D:
	var piv := Node3D.new()
	# Tattered sleeve
	_mesh_cyl(0.06, 0.085, 0.34, Vector3(side * 0.04, -0.16, -0.08), cloak_mat, piv, Vector3(32, 0, side * -12), 8)
	# Thin pale forearm extending forward (-Z) & slightly down
	_mesh_cyl(0.032, 0.042, 0.52, Vector3(side * 0.07, -0.26, -0.34), skin_mat, piv, Vector3(68, 0, side * -8), 8)
	# Bony hand palm
	_mesh_box(Vector3(0.08, 0.035, 0.11), Vector3(side * 0.08, -0.33, -0.58), skin_mat, piv, Vector3(12, 0, 0))
	# 4 long curved dark claws
	for fi in range(4):
		var fx: float = (float(fi) - 1.5) * 0.022
		_mesh_cyl(0.002, 0.009, 0.15, Vector3(side * 0.08 + fx, -0.35, -0.68), claw_mat, piv, Vector3(84, 0, float(fi - 1) * -6), 6)
	return piv

func build_door_assembly(pos: Vector3, rot_y: float, is_exit: bool) -> Dictionary:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot_y

	# Fixed outer wooden frame (does not rotate when door opens)
	_mesh_box(Vector3(0.11, 2.34, 0.24), Vector3(-0.04, 1.17, 0.0), dark_wood_mat, root)
	_mesh_box(Vector3(0.11, 2.34, 0.24), Vector3(1.79, 1.17, 0.0), dark_wood_mat, root)
	_mesh_box(Vector3(1.96, 0.13, 0.26), Vector3(0.875, 2.30, 0.0), dark_wood_mat, root)

	# Swinging pivot at hinge edge (x = 0)
	var piv := Node3D.new()
	root.add_child(piv)

	var leaf_mat: Material = exit_wood_mat if is_exit else wood_mat
	var leaf_cx: float = 0.875
	_mesh_box(Vector3(1.72, 2.22, 0.10), Vector3(leaf_cx, 1.11, 0.0), leaf_mat, piv)

	# Recessed carved panel frames on both faces
	for pz in [-0.058, 0.058]:
		for py in [0.58, 1.62]:
			_mesh_box(Vector3(1.26, 0.07, 0.022), Vector3(leaf_cx, py + 0.36, pz), dark_wood_mat, piv)
			_mesh_box(Vector3(1.26, 0.07, 0.022), Vector3(leaf_cx, py - 0.36, pz), dark_wood_mat, piv)
			_mesh_box(Vector3(0.07, 0.78, 0.022), Vector3(leaf_cx - 0.60, py, pz), dark_wood_mat, piv)
			_mesh_box(Vector3(0.07, 0.78, 0.022), Vector3(leaf_cx + 0.60, py, pz), dark_wood_mat, piv)

	# Hinges (iron straps near hinge edge)
	for hy in [0.46, 1.78]:
		_mesh_box(Vector3(0.28, 0.06, 0.13), Vector3(0.14, hy, 0.0), iron_mat, piv)

	# Brass handles & backplates on BOTH front and back
	for hz in [-0.065, 0.065]:
		var out_sign: float = -1.0 if hz < 0.0 else 1.0
		_mesh_box(Vector3(0.065, 0.24, 0.018), Vector3(1.50, 1.04, hz), brass_mat, piv)
		_mesh_cyl(0.018, 0.018, 0.06, Vector3(1.50, 1.05, hz + out_sign * 0.032), brass_mat, piv, Vector3(90, 0, 0), 8)
		_mesh_cyl(0.015, 0.015, 0.13, Vector3(1.44, 1.05, hz + out_sign * 0.062), brass_mat, piv, Vector3(0, 0, 90), 8)

	# Extra golden lock plate on the Main Exit Door
	if is_exit:
		for bz in [-0.068, 0.068]:
			_mesh_box(Vector3(0.26, 0.18, 0.03), Vector3(1.50, 1.24, bz), brass_mat, piv)
		_mesh_box(Vector3(1.66, 0.09, 0.135), Vector3(leaf_cx, 1.98, 0.0), iron_mat, piv)
		_mesh_box(Vector3(1.66, 0.09, 0.135), Vector3(leaf_cx, 0.24, 0.0), iron_mat, piv)

	# Collider rides on pivot so doorway opens physically
	var sb := StaticBody3D.new()
	sb.position = Vector3(leaf_cx, 1.12, 0.0)
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.74, 2.24, 0.14)
	cs.shape = box
	sb.add_child(cs)
	piv.add_child(sb)

	return {
		"root": root,
		"pivot": piv,
		"collider": sb,
		"is_exit": is_exit,
		"is_open": false,
		"target_angle": 0.0,
		"locked": is_exit,
	}