extends Node3D

var actor_name: String = "Babuji"
var expression: String = "neutral" # neutral, shock, grin, angry, confused
var action_pose: String = "idle"  # idle, talk, sip, point, wave, recoil

var _pelvis: Node3D
var _torso: Node3D
var _head: Node3D
var _brow_l: MeshInstance3D
var _brow_r: MeshInstance3D
var _eye_l: MeshInstance3D
var _eye_r: MeshInstance3D
var _mouth: MeshInstance3D
var _arm_l: Node3D
var _arm_r: Node3D
var _gamcha_tail: Node3D

var _t: float = 0.0
var _blink_timer: float = 2.4
var _blink_left: float = 0.0

# Simple damped spring physics for head/gamcha secondary motion
var _spring_vel: float = 0.0
var _spring_angle: float = 0.0
var _recoil_impulse: float = 0.0

func setup(p_name: String, style_seed: int = 0) -> void:
	actor_name = p_name
	var skin := _mat(Color(0.72, 0.52, 0.38), 0.75)
	var shirt_cols := [Color(0.92, 0.56, 0.14), Color(0.18, 0.44, 0.72), Color(0.88, 0.86, 0.80)]
	var shirt := _mat(shirt_cols[style_seed % shirt_cols.size()], 0.84)
	var dhoti := _mat(Color(0.20, 0.22, 0.26), 0.88)
	var dark := _mat(Color(0.08, 0.08, 0.10), 0.6)
	var gamcha_mat := _mat(Color(0.82, 0.18, 0.16), 0.88)

	_pelvis = Node3D.new()
	_pelvis.position = Vector3(0, 0.85, 0)
	add_child(_pelvis)

	_pelvis.add_child(_box(Vector3(0.34, 0.18, 0.22), Vector3.ZERO, dhoti))

	_torso = Node3D.new()
	_torso.position = Vector3(0, 0.08, 0)
	_pelvis.add_child(_torso)
	_torso.add_child(_box(Vector3(0.38, 0.52, 0.22), Vector3(0, 0.26, 0), shirt))

	# Secondary physics prop: Gamcha tail hanging from shoulder
	_gamcha_tail = Node3D.new()
	_gamcha_tail.position = Vector3(0.20, 0.48, -0.05)
	_torso.add_child(_gamcha_tail)
	_gamcha_tail.add_child(_box(Vector3(0.12, 0.44, 0.06), Vector3(0, -0.22, 0), gamcha_mat))

	_head = Node3D.new()
	_head.position = Vector3(0, 0.66, 0)
	_torso.add_child(_head)
	_head.add_child(_sphere(0.135, Vector3.ZERO, skin))

	if style_seed % 2 == 0:
		# Pagdi / topi accent
		var pagdi := _cyl(0.15, 0.16, 0.14, Vector3(0, 0.12, 0), _mat(Color(0.92, 0.34, 0.10), 0.8))
		_head.add_child(pagdi)

	_eye_l = _sphere(0.018, Vector3(0.048, 0.02, 0.125), dark)
	_eye_r = _sphere(0.018, Vector3(-0.048, 0.02, 0.125), dark)
	_head.add_child(_eye_l)
	_head.add_child(_eye_r)

	_brow_l = _box(Vector3(0.055, 0.016, 0.02), Vector3(0.048, 0.055, 0.13), dark)
	_brow_r = _box(Vector3(0.055, 0.016, 0.02), Vector3(-0.048, 0.055, 0.13), dark)
	_head.add_child(_brow_l)
	_head.add_child(_brow_r)

	_mouth = _box(Vector3(0.065, 0.022, 0.025), Vector3(0, -0.042, 0.128), _mat(Color(0.35, 0.10, 0.12), 0.5))
	_head.add_child(_mouth)

	_arm_l = Node3D.new()
	_arm_l.position = Vector3(0.24, 0.46, 0)
	_torso.add_child(_arm_l)
	_arm_l.add_child(_cyl(0.045, 0.04, 0.48, Vector3(0, -0.24, 0), shirt))

	_arm_r = Node3D.new()
	_arm_r.position = Vector3(-0.24, 0.46, 0)
	_torso.add_child(_arm_r)
	_arm_r.add_child(_cyl(0.045, 0.04, 0.48, Vector3(0, -0.24, 0), shirt))

func trigger_recoil(strength: float = 0.45) -> void:
	_recoil_impulse += strength

func set_beat(p_expr: String, p_pose: String) -> void:
	expression = p_expr
	action_pose = p_pose
	if p_expr == "shock":
		trigger_recoil(0.38)

func _process(delta: float) -> void:
	_t += delta

	# Blink logic
	_blink_timer -= delta
	if _blink_timer <= 0.0:
		_blink_left = 0.12
		_blink_timer = randf_range(2.2, 4.4)
	_blink_left = maxf(0.0, _blink_left - delta)

	# Damped spring physics (stiffness + damping + recoil)
	var target_spring: float = sin(_t * 2.4) * 0.06 + _recoil_impulse
	_recoil_impulse = lerpf(_recoil_impulse, 0.0, delta * 7.0)
	var force: float = (target_spring - _spring_angle) * 65.0 - _spring_vel * 9.5
	_spring_vel += force * delta
	_spring_angle += _spring_vel * delta

	var s: float = clampf(delta * 10.0, 0.0, 1.0)
	var eye_scale_y: float = 0.12 if _blink_left > 0.0 else 1.0

	# Facial expression rig
	match expression:
		"shock":
			_brow_l.rotation_degrees.z = lerpf(_brow_l.rotation_degrees.z, -18.0, s)
			_brow_r.rotation_degrees.z = lerpf(_brow_r.rotation_degrees.z, 18.0, s)
			_brow_l.position.y = lerpf(_brow_l.position.y, 0.075, s)
			_brow_r.position.y = lerpf(_brow_r.position.y, 0.075, s)
			_eye_l.scale = Vector3(1.35, 1.35 * eye_scale_y, 1.0)
			_eye_r.scale = Vector3(1.35, 1.35 * eye_scale_y, 1.0)
			_mouth.scale = Vector3(0.7, 2.2, 1.0)
		"angry":
			_brow_l.rotation_degrees.z = lerpf(_brow_l.rotation_degrees.z, 24.0, s)
			_brow_r.rotation_degrees.z = lerpf(_brow_r.rotation_degrees.z, -24.0, s)
			_brow_l.position.y = lerpf(_brow_l.position.y, 0.045, s)
			_brow_r.position.y = lerpf(_brow_r.position.y, 0.045, s)
			_eye_l.scale = Vector3(1.0, 0.85 * eye_scale_y, 1.0)
			_eye_r.scale = Vector3(1.0, 0.85 * eye_scale_y, 1.0)
			_mouth.scale = Vector3(1.1, 0.9, 1.0)
		"grin":
			_brow_l.rotation_degrees.z = lerpf(_brow_l.rotation_degrees.z, -8.0, s)
			_brow_r.rotation_degrees.z = lerpf(_brow_r.rotation_degrees.z, 8.0, s)
			_eye_l.scale = Vector3(1.0, 0.75 * eye_scale_y, 1.0)
			_eye_r.scale = Vector3(1.0, 0.75 * eye_scale_y, 1.0)
			_mouth.scale = Vector3(1.45, 1.4, 1.0)
		_:
			_brow_l.rotation_degrees.z = lerpf(_brow_l.rotation_degrees.z, 0.0, s)
			_brow_r.rotation_degrees.z = lerpf(_brow_r.rotation_degrees.z, 0.0, s)
			_brow_l.position.y = lerpf(_brow_l.position.y, 0.055, s)
			_brow_r.position.y = lerpf(_brow_r.position.y, 0.055, s)
			_eye_l.scale = Vector3(1.0, 1.0 * eye_scale_y, 1.0)
			_eye_r.scale = Vector3(1.0, 1.0 * eye_scale_y, 1.0)
			_mouth.scale = Vector3(1.0, 0.7 if action_pose != "talk" else (0.5 + absf(sin(_t * 14.0)) * 1.4), 1.0)

	# Body & arm comedy poses
	_pelvis.position.y = 0.85 + absf(sin(_t * 3.0)) * 0.02
	_head.rotation.x = -_spring_angle * 0.55
	_gamcha_tail.rotation.z = _spring_angle * 1.2 + sin(_t * 5.0) * 0.12

	match action_pose:
		"point":
			_arm_r.rotation_degrees.x = lerpf(_arm_r.rotation_degrees.x, -85.0, s)
			_arm_l.rotation_degrees.x = lerpf(_arm_l.rotation_degrees.x, -12.0, s)
		"sip":
			_arm_r.rotation_degrees.x = lerpf(_arm_r.rotation_degrees.x, -115.0 + sin(_t * 6.0) * 10.0, s)
			_arm_l.rotation_degrees.x = lerpf(_arm_l.rotation_degrees.x, -25.0, s)
		"wave":
			_arm_r.rotation_degrees.x = lerpf(_arm_r.rotation_degrees.x, -135.0, s)
			_arm_r.rotation_degrees.z = sin(_t * 12.0) * 0.45
		"recoil":
			_torso.rotation_degrees.x = lerpf(_torso.rotation_degrees.x, -16.0, s)
			_arm_l.rotation_degrees.x = lerpf(_arm_l.rotation_degrees.x, -70.0, s)
			_arm_r.rotation_degrees.x = lerpf(_arm_r.rotation_degrees.x, -70.0, s)
		"talk":
			_arm_r.rotation_degrees.x = lerpf(_arm_r.rotation_degrees.x, -52.0 + sin(_t * 8.0) * 18.0, s)
			_arm_l.rotation_degrees.x = lerpf(_arm_l.rotation_degrees.x, -25.0 + cos(_t * 6.0) * 12.0, s)
		_:
			_torso.rotation_degrees.x = lerpf(_torso.rotation_degrees.x, 0.0, s)
			_arm_l.rotation_degrees.x = lerpf(_arm_l.rotation_degrees.x, -8.0, s)
			_arm_r.rotation_degrees.x = lerpf(_arm_r.rotation_degrees.x, -8.0, s)

func _mat(col: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	return m

func _box(sz: Vector3, pos: Vector3, m: StandardMaterial3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	return mi

func _cyl(r_top: float, r_bot: float, h: float, pos: Vector3, m: StandardMaterial3D) -> MeshInstance3D:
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

func _sphere(r: float, pos: Vector3, m: StandardMaterial3D) -> MeshInstance3D:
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
