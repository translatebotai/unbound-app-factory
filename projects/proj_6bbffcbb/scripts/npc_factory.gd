extends Node3D

var role: String = "office"
var anim_state: String = "idle" # "idle", "wave", "walk", "sit"
var walk_speed: float = 2.15
var seat_index: int = -1

var _pelvis: Node3D
var _torso: Node3D
var _head: Node3D
var _l_arm: Node3D
var _r_arm: Node3D
var _l_leg: Node3D
var _r_leg: Node3D
var _l_knee: Node3D
var _r_knee: Node3D

var _phase: float = 0.0
var _stand_pelvis_y: float = 0.86
var _base_hunch_deg: float = 0.0
var _is_built: bool = false

func setup(p_role: String, variant: int = 0) -> void:
	role = p_role
	_phase = float((variant * 37) % 100) * 0.0628
	_build_character(variant)

func _build_character(variant: int) -> void:
	if _is_built:
		return
	_is_built = true

	# Natural Indian height variation per role
	var height_scale: float = 1.0
	match role:
		"student":
			height_scale = 0.94 + float(variant % 4) * 0.03
			walk_speed = 2.45
			_base_hunch_deg = 2.0
		"elder":
			height_scale = 0.92 + float(variant % 3) * 0.03
			walk_speed = 1.55
			_base_hunch_deg = 16.0
		"female":
			height_scale = 0.91 + float(variant % 4) * 0.025
			walk_speed = 2.05
			_base_hunch_deg = 0.0
		"villager":
			height_scale = 0.96 + float(variant % 4) * 0.03
			walk_speed = 2.10
			_base_hunch_deg = 3.0
		_:
			height_scale = 0.97 + float(variant % 4) * 0.03
			walk_speed = 2.25
			_base_hunch_deg = 0.0

	scale = Vector3(height_scale, height_scale, height_scale)

	# Color palettes
	var skin_tones: Array[Color] = [
		Color(0.76, 0.56, 0.42),
		Color(0.68, 0.48, 0.35),
		Color(0.82, 0.63, 0.48),
		Color(0.60, 0.41, 0.29)
	]
	var skin_mat := _mat(skin_tones[variant % skin_tones.size()], 0.72)
	var hair_mat := _mat(Color(0.88, 0.88, 0.90) if role == "elder" else Color(0.09, 0.08, 0.08), 0.85)
	var shoe_mat := _mat(Color(0.14, 0.12, 0.11), 0.78)
	var dark_mat := _mat(Color(0.12, 0.14, 0.18), 0.8)

	var top_col: Color = _pick_top_color(variant)
	var bot_col: Color = _pick_bottom_color(variant)
	var top_mat := _mat(top_col, 0.82)
	var bot_mat := _mat(bot_col, 0.85)

	# --- PELVIS ROOT ---
	_pelvis = Node3D.new()
	_pelvis.position = Vector3(0.0, _stand_pelvis_y, 0.0)
	add_child(_pelvis)

	var hip := _make_box(Vector3(0.32, 0.16, 0.21), Vector3(0.0, 0.0, 0.0), bot_mat)
	_pelvis.add_child(hip)

	# --- TORSO ---
	_torso = Node3D.new()
	_torso.position = Vector3(0.0, 0.06, 0.0)
	_torso.rotation_degrees.x = _base_hunch_deg
	_pelvis.add_child(_torso)

	var chest_w: float = 0.34 if role != "female" else 0.30
	var chest_d: float = 0.21 if role != "female" else 0.19
	var chest := _make_box(Vector3(chest_w, 0.48, chest_d), Vector3(0.0, 0.25, 0.0), top_mat)
	_torso.add_child(chest)

	# Kurta / Saree lower flare
	if role == "elder" or role == "villager" or role == "female":
		var kurta_hem := _make_box(Vector3(chest_w + 0.03, 0.24, chest_d + 0.03), Vector3(0.0, -0.02, 0.0), top_mat)
		_torso.add_child(kurta_hem)

	# Neck & Head
	var neck := _make_cyl(0.055, 0.06, 0.10, Vector3(0.0, 0.52, 0.0), skin_mat)
	_torso.add_child(neck)

	_head = Node3D.new()
	_head.position = Vector3(0.0, 0.64, 0.0)
	_torso.add_child(_head)

	var skull := _make_sphere(0.115, Vector3(0.0, 0.0, 0.0), skin_mat)
	_head.add_child(skull)

	# Eyes facing +Z
	_head.add_child(_make_sphere(0.014, Vector3(0.042, 0.015, 0.102), dark_mat))
	_head.add_child(_make_sphere(0.014, Vector3(-0.042, 0.015, 0.102), dark_mat))

	# Hair cap
	var hair_cap := _make_sphere(0.118, Vector3(0.0, 0.032, -0.018), hair_mat)
	hair_cap.scale = Vector3(1.0, 0.85, 1.0)
	_head.add_child(hair_cap)

	# --- ARMS ---
	var arm_x: float = chest_w * 0.5 + 0.055
	_l_arm = Node3D.new()
	_l_arm.position = Vector3(arm_x, 0.44, 0.0)
	_torso.add_child(_l_arm)
	_build_arm(_l_arm, top_mat, skin_mat)

	_r_arm = Node3D.new()
	_r_arm.position = Vector3(-arm_x, 0.44, 0.0)
	_torso.add_child(_r_arm)
	_build_arm(_r_arm, top_mat, skin_mat)

	# --- LEGS WITH KNEE JOINTS (FOR REAL SITTING & WALKING) ---
	_l_leg = Node3D.new()
	_l_leg.position = Vector3(0.095, -0.04, 0.0)
	_pelvis.add_child(_l_leg)
	_l_knee = _build_leg(_l_leg, bot_mat, shoe_mat)

	_r_leg = Node3D.new()
	_r_leg.position = Vector3(-0.095, -0.04, 0.0)
	_pelvis.add_child(_r_leg)
	_r_knee = _build_leg(_r_leg, bot_mat, shoe_mat)

	# --- ROLE-SPECIFIC INDIAN ACCESSORIES ---
	_add_role_accessories(variant, hair_mat, top_mat, bot_mat)

func _build_arm(pivot: Node3D, sleeve_mat: StandardMaterial3D, skin_mat: StandardMaterial3D) -> void:
	var upper := _make_cyl(0.046, 0.042, 0.28, Vector3(0.0, -0.14, 0.0), sleeve_mat)
	pivot.add_child(upper)
	var forearm := _make_cyl(0.038, 0.032, 0.25, Vector3(0.0, -0.38, 0.0), skin_mat)
	pivot.add_child(forearm)
	var hand := _make_sphere(0.042, Vector3(0.0, -0.52, 0.0), skin_mat)
	pivot.add_child(hand)

func _build_leg(hip_pivot: Node3D, pant_mat: StandardMaterial3D, shoe_mat: StandardMaterial3D) -> Node3D:
	var thigh := _make_cyl(0.068, 0.056, 0.42, Vector3(0.0, -0.21, 0.0), pant_mat)
	hip_pivot.add_child(thigh)

	var knee := Node3D.new()
	knee.position = Vector3(0.0, -0.41, 0.0)
	hip_pivot.add_child(knee)

	var shin := _make_cyl(0.054, 0.044, 0.39, Vector3(0.0, -0.195, 0.0), pant_mat)
	knee.add_child(shin)

	var shoe := _make_box(Vector3(0.095, 0.075, 0.19), Vector3(0.0, -0.39, 0.045), shoe_mat)
	knee.add_child(shoe)
	return knee

func _add_role_accessories(variant: int, hair_mat: StandardMaterial3D, top_mat: StandardMaterial3D, _bot_mat: StandardMaterial3D) -> void:
	match role:
		"student":
			var bag_cols: Array[Color] = [Color(0.14, 0.28, 0.62), Color(0.68, 0.14, 0.16), Color(0.16, 0.46, 0.32)]
			var bag_mat := _mat(bag_cols[variant % bag_cols.size()], 0.75)
			var strap_mat := _mat(Color(0.12, 0.13, 0.15), 0.85)
			# Backpack on back (-Z)
			_torso.add_child(_make_box(Vector3(0.28, 0.36, 0.15), Vector3(0.0, 0.26, -0.17), bag_mat))
			_torso.add_child(_make_box(Vector3(0.22, 0.16, 0.06), Vector3(0.0, 0.19, -0.25), strap_mat))
			# Shoulder straps over front
			_torso.add_child(_make_box(Vector3(0.04, 0.38, 0.24), Vector3(0.10, 0.29, -0.01), strap_mat))
			_torso.add_child(_make_box(Vector3(0.04, 0.38, 0.24), Vector3(-0.10, 0.29, -0.01), strap_mat))

		"elder":
			# Desi Pagdi (Turban) on head
			var pagdi_cols: Array[Color] = [Color(0.92, 0.44, 0.08), Color(0.82, 0.16, 0.14), Color(0.95, 0.92, 0.82)]
			var pagdi_mat := _mat(pagdi_cols[variant % pagdi_cols.size()], 0.82)
			var pagdi := _make_cyl(0.145, 0.138, 0.12, Vector3(0.0, 0.085, 0.0), pagdi_mat)
			_head.add_child(pagdi)
			var pagdi_top := _make_sphere(0.125, Vector3(0.0, 0.13, 0.0), pagdi_mat)
			pagdi_top.scale = Vector3(1.05, 0.55, 1.05)
			_head.add_child(pagdi_top)

			# White moustache & chin beard
			_head.add_child(_make_box(Vector3(0.095, 0.024, 0.03), Vector3(0.0, -0.035, 0.108), hair_mat))
			_head.add_child(_make_box(Vector3(0.065, 0.055, 0.04), Vector3(0.0, -0.085, 0.092), hair_mat))

			# Wooden Lathi (Walking Stick) held in right hand
			var wood_mat := _mat(Color(0.42, 0.24, 0.10), 0.85)
			var stick := _make_cyl(0.018, 0.015, 1.02, Vector3(0.0, -0.52, 0.12), wood_mat)
			stick.rotation_degrees.x = 12.0
			_r_arm.add_child(stick)

		"female":
			# Hair bun (Juda) at back of head + Bindi on forehead
			_head.add_child(_make_sphere(0.065, Vector3(0.0, -0.01, -0.125), hair_mat))
			var bindi_mat := _mat(Color(0.86, 0.08, 0.12), 0.5)
			_head.add_child(_make_sphere(0.011, Vector3(0.0, 0.042, 0.112), bindi_mat))

			# Saree Pallu / Dupatta diagonal drape
			var pallu_mat := _mat(top_mat.albedo_color.lightened(0.22), 0.78)
			var pallu := _make_box(Vector3(0.11, 0.54, 0.23), Vector3(0.05, 0.25, 0.01), pallu_mat)
			pallu.rotation_degrees.z = -24.0
			_torso.add_child(pallu)

			# Handbag in left hand
			var purse_mat := _mat(Color(0.46, 0.18, 0.12), 0.65)
			_l_arm.add_child(_make_box(Vector3(0.07, 0.20, 0.24), Vector3(0.04, -0.60, 0.02), purse_mat))

		"villager":
			# Desi Gamcha draped on left shoulder
			var gamcha_mat := _mat(Color(0.84, 0.16, 0.14) if variant % 2 == 0 else Color(0.92, 0.52, 0.12), 0.88)
			_torso.add_child(_make_box(Vector3(0.09, 0.44, 0.25), Vector3(0.11, 0.28, 0.0), gamcha_mat))
			# Cloth Jhola bag on side
			var jhola_mat := _mat(Color(0.82, 0.76, 0.62), 0.90)
			_torso.add_child(_make_box(Vector3(0.09, 0.26, 0.24), Vector3(-0.21, 0.04, 0.02), jhola_mat))

		_:
			# Office commuter: tie + side laptop bag
			var tie_mat := _mat(Color(0.14, 0.22, 0.48), 0.6)
			_torso.add_child(_make_box(Vector3(0.045, 0.28, 0.02), Vector3(0.0, 0.28, 0.11), tie_mat))
			var bag_mat := _mat(Color(0.16, 0.17, 0.20), 0.7)
			_torso.add_child(_make_box(Vector3(0.09, 0.26, 0.34), Vector3(-0.21, 0.04, 0.0), bag_mat))

func _pick_top_color(variant: int) -> Color:
	match role:
		"student":
			var c: Array[Color] = [Color(0.16, 0.48, 0.86), Color(0.86, 0.24, 0.20), Color(0.94, 0.76, 0.16), Color(0.18, 0.66, 0.42)]
			return c[variant % c.size()]
		"elder":
			var c: Array[Color] = [Color(0.95, 0.93, 0.88), Color(0.90, 0.84, 0.72), Color(0.84, 0.88, 0.92)]
			return c[variant % c.size()]
		"female":
			var c: Array[Color] = [Color(0.84, 0.16, 0.38), Color(0.12, 0.56, 0.54), Color(0.90, 0.56, 0.10), Color(0.56, 0.20, 0.66)]
			return c[variant % c.size()]
		"villager":
			var c: Array[Color] = [Color(0.92, 0.88, 0.76), Color(0.68, 0.78, 0.62), Color(0.86, 0.74, 0.58)]
			return c[variant % c.size()]
		_:
			var c: Array[Color] = [Color(0.76, 0.86, 0.95), Color(0.94, 0.94, 0.96), Color(0.74, 0.84, 0.78)]
			return c[variant % c.size()]

func _pick_bottom_color(variant: int) -> Color:
	match role:
		"student":
			return Color(0.14, 0.22, 0.42) if variant % 2 == 0 else Color(0.18, 0.20, 0.24)
		"elder":
			return Color(0.92, 0.90, 0.84)
		"female":
			var c: Array[Color] = [Color(0.72, 0.12, 0.28), Color(0.10, 0.42, 0.44), Color(0.76, 0.42, 0.08)]
			return c[variant % c.size()]
		"villager":
			return Color(0.88, 0.86, 0.80) if variant % 2 == 0 else Color(0.28, 0.26, 0.24)
		_:
			return Color(0.16, 0.18, 0.22)

# --- ANIMATION STATE MACHINE ---

func set_anim_state(new_state: String) -> void:
	anim_state = new_state

func walk_toward(goal_world: Vector3, delta: float, arrival_dist: float = 0.38) -> bool:
	var pos: Vector3 = global_position
	var flat_goal := Vector3(goal_world.x, pos.y, goal_world.z)
	var to_goal: Vector3 = flat_goal - pos
	var dist: float = to_goal.length()
	if dist <= arrival_dist:
		anim_state = "idle"
		return true

	anim_state = "walk"
	var dir: Vector3 = to_goal / dist
	var step: float = minf(walk_speed * delta, dist)
	global_position = pos + dir * step
	var target_yaw: float = atan2(dir.x, dir.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, clampf(delta * 10.0, 0.0, 1.0))
	return false

func face_direction(dir: Vector3) -> void:
	var flat := Vector3(dir.x, 0.0, dir.z)
	if flat.length_squared() > 0.001:
		rotation.y = atan2(flat.x, flat.z)

func _process(delta: float) -> void:
	if not _is_built or not visible:
		return
	_phase += delta
	var smooth: float = clampf(delta * 12.0, 0.0, 1.0)

	match anim_state:
		"walk":
			var freq: float = 8.5 if role != "elder" else 6.2
			var s: float = sin(_phase * freq)
			var c: float = cos(_phase * freq)
			var stride: float = 34.0 if role != "elder" else 22.0

			_pelvis.position.y = lerpf(_pelvis.position.y, _stand_pelvis_y + absf(s) * 0.045, smooth)
			_torso.rotation_degrees.x = lerpf(_torso.rotation_degrees.x, _base_hunch_deg + 4.0, smooth)
			_torso.rotation_degrees.y = lerpf(_torso.rotation_degrees.y, s * 6.0, smooth)
			_head.rotation_degrees.y = lerpf(_head.rotation_degrees.y, 0.0, smooth)

			_l_leg.rotation_degrees.x = lerpf(_l_leg.rotation_degrees.x, s * stride, smooth)
			_r_leg.rotation_degrees.x = lerpf(_r_leg.rotation_degrees.x, -s * stride, smooth)
			_l_knee.rotation_degrees.x = lerpf(_l_knee.rotation_degrees.x, maxf(0.0, -c * 32.0), smooth)
			_r_knee.rotation_degrees.x = lerpf(_r_knee.rotation_degrees.x, maxf(0.0, c * 32.0), smooth)

			_l_arm.rotation_degrees.x = lerpf(_l_arm.rotation_degrees.x, -s * (stride * 0.75), smooth)
			_l_arm.rotation_degrees.z = lerpf(_l_arm.rotation_degrees.z, 4.0, smooth)
			if role == "elder":
				# Right hand holds lathi forward & taps rhythmically
				_r_arm.rotation_degrees.x = lerpf(_r_arm.rotation_degrees.x, -26.0 + s * 14.0, smooth)
			else:
				_r_arm.rotation_degrees.x = lerpf(_r_arm.rotation_degrees.x, s * (stride * 0.75), smooth)
			_r_arm.rotation_degrees.z = lerpf(_r_arm.rotation_degrees.z, -4.0, smooth)

		"wave":
			# Roadside passenger waving right hand high to flag down the bus!
			var wave_s: float = sin(_phase * 7.8)
			_pelvis.position.y = lerpf(_pelvis.position.y, _stand_pelvis_y + sin(_phase * 3.0) * 0.015, smooth)
			_torso.rotation_degrees.x = lerpf(_torso.rotation_degrees.x, _base_hunch_deg + 5.0, smooth)
			_torso.rotation_degrees.y = lerpf(_torso.rotation_degrees.y, wave_s * 5.0, smooth)
			_head.rotation_degrees.y = lerpf(_head.rotation_degrees.y, -10.0, smooth)

			_l_leg.rotation_degrees.x = lerpf(_l_leg.rotation_degrees.x, -6.0, smooth)
			_r_leg.rotation_degrees.x = lerpf(_r_leg.rotation_degrees.x, 6.0, smooth)
			_l_knee.rotation_degrees.x = lerpf(_l_knee.rotation_degrees.x, 4.0, smooth)
			_r_knee.rotation_degrees.x = lerpf(_r_knee.rotation_degrees.x, 4.0, smooth)

			_l_arm.rotation_degrees.x = lerpf(_l_arm.rotation_degrees.x, -10.0, smooth)
			_l_arm.rotation_degrees.z = lerpf(_l_arm.rotation_degrees.z, 8.0, smooth)

			# Right arm raised forward-up waving vigorously
			_r_arm.rotation_degrees.x = lerpf(_r_arm.rotation_degrees.x, -142.0 + wave_s * 14.0, smooth)
			_r_arm.rotation_degrees.z = lerpf(_r_arm.rotation_degrees.z, -16.0 + wave_s * 24.0, smooth)

		"sit":
			# Seated inside the bus on a 2x2 seat cushion
			var sway: float = sin(_phase * 2.1)
			_pelvis.position.y = lerpf(_pelvis.position.y, 0.14, smooth)
			_torso.rotation_degrees.x = lerpf(_torso.rotation_degrees.x, _base_hunch_deg * 0.4, smooth)
			_torso.rotation_degrees.y = lerpf(_torso.rotation_degrees.y, sway * 2.5, smooth)
			_head.rotation_degrees.y = lerpf(_head.rotation_degrees.y, sin(_phase * 0.9) * 12.0, smooth)

			# Thighs straight forward (+Z), knees bent down (-Y)
			_l_leg.rotation_degrees.x = lerpf(_l_leg.rotation_degrees.x, -86.0, smooth)
			_r_leg.rotation_degrees.x = lerpf(_r_leg.rotation_degrees.x, -86.0, smooth)
			_l_knee.rotation_degrees.x = lerpf(_l_knee.rotation_degrees.x, 86.0, smooth)
			_r_knee.rotation_degrees.x = lerpf(_r_knee.rotation_degrees.x, 86.0, smooth)

			# Arms resting on lap
			_l_arm.rotation_degrees.x = lerpf(_l_arm.rotation_degrees.x, -46.0, smooth)
			_r_arm.rotation_degrees.x = lerpf(_r_arm.rotation_degrees.x, -46.0, smooth)
			_l_arm.rotation_degrees.z = lerpf(_l_arm.rotation_degrees.z, -10.0, smooth)
			_r_arm.rotation_degrees.z = lerpf(_r_arm.rotation_degrees.z, 10.0, smooth)

		_:
			# "idle"
			var breath: float = sin(_phase * 2.3)
			_pelvis.position.y = lerpf(_pelvis.position.y, _stand_pelvis_y + breath * 0.012, smooth)
			_torso.rotation_degrees.x = lerpf(_torso.rotation_degrees.x, _base_hunch_deg, smooth)
			_torso.rotation_degrees.y = lerpf(_torso.rotation_degrees.y, 0.0, smooth)
			_head.rotation_degrees.y = lerpf(_head.rotation_degrees.y, sin(_phase * 0.85) * 16.0, smooth)

			_l_leg.rotation_degrees.x = lerpf(_l_leg.rotation_degrees.x, 0.0, smooth)
			_r_leg.rotation_degrees.x = lerpf(_r_leg.rotation_degrees.x, 0.0, smooth)
			_l_knee.rotation_degrees.x = lerpf(_l_knee.rotation_degrees.x, 0.0, smooth)
			_r_knee.rotation_degrees.x = lerpf(_r_knee.rotation_degrees.x, 0.0, smooth)

			_l_arm.rotation_degrees.x = lerpf(_l_arm.rotation_degrees.x, breath * 3.0, smooth)
			_l_arm.rotation_degrees.z = lerpf(_l_arm.rotation_degrees.z, 5.0, smooth)
			if role == "elder":
				_r_arm.rotation_degrees.x = lerpf(_r_arm.rotation_degrees.x, -22.0, smooth)
			else:
				_r_arm.rotation_degrees.x = lerpf(_r_arm.rotation_degrees.x, -breath * 3.0, smooth)
			_r_arm.rotation_degrees.z = lerpf(_r_arm.rotation_degrees.z, -5.0, smooth)

# --- PRIMITIVE HELPERS ---

func _mat(col: Color, rough: float = 0.8) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	return m

func _make_box(sz: Vector3, pos: Vector3, m: StandardMaterial3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	return mi

func _make_cyl(r_top: float, r_bot: float, h: float, pos: Vector3, m: StandardMaterial3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.radial_segments = 10
	mi.mesh = cm
	mi.material_override = m
	mi.position = pos
	return mi

func _make_sphere(r: float, pos: Vector3, m: StandardMaterial3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 10
	sm.rings = 6
	mi.mesh = sm
	mi.material_override = m
	mi.position = pos
	return mi