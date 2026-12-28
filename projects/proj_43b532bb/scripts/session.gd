extends Node

var game
var cam: Camera3D
var m: Dictionary
var f: Dictionary
var hud

var pos_id := "doggy"
var thrust := 0.0
var thrust_target := 0.0
var speed := 0.0
var erection := 0.30
var arousal := 0.0
var ready_to_cum := false
var cum_timer := 0.0
var came_inside := false
var auto := false
var auto_t := 0.0
var vib_t := 0.0
var cam_target := Vector3(-2.5, 1.55, 1.4)
var look_target := Vector3(0, 0.8, 0.05)

const POSITIONS := ["doggy", "missionary", "blowjob", "handjob", "pee"]

func setup(g, c: Camera3D, male: Dictionary, female: Dictionary) -> void:
	game = g
	cam = c
	m = male
	f = female
	cam.global_position = cam_target
	set_position("doggy")

func set_position(id: String) -> void:
	pos_id = id
	thrust = 0.0
	thrust_target = 0.0
	cum_timer = 0.0
	if hud:
		hud.set_position_active(id)

func set_thrust_input(v: float) -> void:
	if cum_timer > 0.0:
		return
	thrust_target = clamp(v, 0.0, 1.0)

func release_thrust() -> void:
	if not auto:
		thrust_target = 0.0

func _process(delta: float) -> void:
	if cam == null:
		return
	if cum_timer > 0.0:
		cum_timer -= delta
		thrust = lerp(thrust, 1.0, clamp(delta * 6.0, 0.0, 1.0))
		if cum_timer <= 0.0:
			arousal = 0.0
			erection = max(0.15, erection - 0.35)
			ready_to_cum = false
			if hud:
				hud.hide_choice()
	elif auto:
		auto_t += delta * 2.4
		thrust_target = sin(auto_t) * 0.5 + 0.5

	var prev: float = thrust
	thrust = lerp(thrust, thrust_target, clamp(delta * 15.0, 0.0, 1.0))
	speed = lerp(speed, abs(thrust - prev) / max(delta, 0.0001), 0.4)

	if cum_timer <= 0.0:
		erection = clamp(erection + (speed * 0.30 - 0.24) * delta, 0.0, 1.0)
		var gain: float = speed * 2.4 * (0.35 + erection) * delta
		var loss: float = 1.4 * delta if speed < 0.4 else 0.0
		arousal = clamp(arousal + gain - loss, 0.0, 100.0)
		if arousal >= 100.0 and not ready_to_cum:
			ready_to_cum = true
			if hud:
				hud.show_choice()

	_vibrate(delta)
	_pose()
	_follow_cam(delta)
	if hud:
		hud.update_meters(erection, arousal)

func _vibrate(delta: float) -> void:
	vib_t -= delta
	if vib_t > 0.0:
		return
	if speed > 0.35 and cum_timer <= 0.0:
		var amp: float = clamp(speed * 0.28, 0.12, 0.95)
		Input.vibrate_handheld(int(26.0 + speed * 22.0), amp)
		vib_t = 0.10
		if game:
			game.play_slap(amp)

func finish(inside: bool) -> void:
	if not ready_to_cum or cum_timer > 0.0:
		return
	came_inside = inside
	cum_timer = 2.8
	if hud:
		hud.hide_choice()
		hud.flash("Andar." if inside else "Bahar.")
	if game:
		game.play_cum(inside)
	if not inside:
		_spawn_cum_jet()

func _spawn_cum_jet() -> void:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.035, 0.035)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.98, 0.97, 0.94, 0.95)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	q.material = mat
	p.mesh = q
	p.amount = 26
	p.one_shot = true
	p.explosiveness = 0.55
	p.lifetime = 1.1
	p.direction = Vector3(0, -1, 0)
	p.spread = 28.0
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 1.5
	p.gravity = Vector3(0, -1.1, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	add_child(p)
	p.global_position = m["glans"].global_position
	p.emitting = true
	get_tree().create_timer(2.5).timeout.connect(_kill_node.bind(p))

func _kill_node(n: Node) -> void:
	if is_instance_valid(n):
		n.queue_free()

func _follow_cam(delta: float) -> void:
	cam.global_position = cam.global_position.lerp(cam_target, clamp(delta * 2.6, 0.0, 1.0))
	cam.look_at(look_target, Vector3.UP)

func _pose() -> void:
	var t: float = thrust
	match pos_id:
		"missionary":
			_missionary(t)
		"blowjob":
			_blowjob(t)
		"handjob":
			_handjob(t)
		"pee":
			_pee(t)
		_:
			_doggy(t)
	_erect()
	_react()

func _base(mr: Vector3, my: float, fr: Vector3, fy: float) -> void:
	m["root"].position = mr
	m["root"].rotation_degrees = Vector3(0, my, 0)
	f["root"].position = fr
	f["root"].rotation_degrees = Vector3(0, fy, 0)

func _doggy(t: float) -> void:
	_base(Vector3(0, 0.55, 0.62 - 0.28 * t), 0.0, Vector3(0, 0.55, -0.22), 0.0)
	f["hips"].position = Vector3(0, 0.24, 0)
	f["hips"].rotation_degrees = Vector3(12, 0, 0)
	f["spine"].rotation_degrees = Vector3(-58, 0, 0)
	f["chest"].rotation_degrees = Vector3(-10, 0, 0)
	f["head"].rotation_degrees = Vector3(34, 0, 0)
	f["arm_l"].rotation_degrees = Vector3(-72, 0, 12)
	f["arm_r"].rotation_degrees = Vector3(-72, 0, -12)
	f["elbow_l"].rotation_degrees = Vector3(-8, 0, 0)
	f["elbow_r"].rotation_degrees = Vector3(-8, 0, 0)
	f["leg_l"].rotation_degrees = Vector3(-18, 0, 6)
	f["leg_r"].rotation_degrees = Vector3(-18, 0, -6)
	f["knee_l"].rotation_degrees = Vector3(84, 0, 0)
	f["knee_r"].rotation_degrees = Vector3(84, 0, 0)
	m["hips"].position = Vector3(0, 0.24, 0)
	m["hips"].rotation_degrees = Vector3(-4, 0, 0)
	m["spine"].rotation_degrees = Vector3(-10, 0, 0)
	m["head"].rotation_degrees = Vector3(6, 0, 0)
	m["arm_l"].rotation_degrees = Vector3(-26, 0, 16)
	m["arm_r"].rotation_degrees = Vector3(-26, 0, -16)
	m["leg_l"].rotation_degrees = Vector3(-22, 0, 8)
	m["leg_r"].rotation_degrees = Vector3(-22, 0, -8)
	m["knee_l"].rotation_degrees = Vector3(46, 0, 0)
	m["knee_r"].rotation_degrees = Vector3(46, 0, 0)
	cam_target = Vector3(-2.45, 1.5, 1.35)
	look_target = Vector3(0, 0.8, 0.02)

func _missionary(t: float) -> void:
	_base(Vector3(0, 0.55, -0.95 + 0.26 * t), 180.0, Vector3(0, 0.55, -0.15), 0.0)
	f["root"].rotation_degrees = Vector3(90, 0, 0)
	f["hips"].position = Vector3(0, 0, 0)
	f["hips"].rotation_degrees = Vector3(-8, 0, 0)
	f["spine"].rotation_degrees = Vector3(0, 0, 0)
	f["chest"].rotation_degrees = Vector3(0, 0, 0)
	f["head"].rotation_degrees = Vector3(-16, 0, 0)
	f["leg_l"].rotation_degrees = Vector3(-42, 0, 22)
	f["leg_r"].rotation_degrees = Vector3(-42, 0, -22)
	f["knee_l"].rotation_degrees = Vector3(76, 0, 0)
	f["knee_r"].rotation_degrees = Vector3(76, 0, 0)
	f["arm_l"].rotation_degrees = Vector3(-30, 0, 40)
	f["arm_r"].rotation_degrees = Vector3(-30, 0, -40)
	f["elbow_l"].rotation_degrees = Vector3(-20, 0, 0)
	f["elbow_r"].rotation_degrees = Vector3(-20, 0, 0)
	m["hips"].position = Vector3(0, 0.05, 0)
	m["hips"].rotation_degrees = Vector3(-6, 0, 0)
	m["spine"].rotation_degrees = Vector3(-18, 0, 0)
	m["head"].rotation_degrees = Vector3(18, 0, 0)
	m["arm_l"].rotation_degrees = Vector3(-58, 0, 30)
	m["arm_r"].rotation_degrees = Vector3(-58, 0, -30)
	m["elbow_l"].rotation_degrees = Vector3(-30, 0, 0)
	m["elbow_r"].rotation_degrees = Vector3(-30, 0, 0)
	m["leg_l"].rotation_degrees = Vector3(-52, 0, 14)
	m["leg_r"].rotation_degrees = Vector3(-52, 0, -14)
	m["knee_l"].rotation_degrees = Vector3(72, 0, 0)
	m["knee_r"].rotation_degrees = Vector3(72, 0, 0)
	cam_target = Vector3(-2.6, 1.45, 0.15)
	look_target = Vector3(0, 0.62, -0.35)

func _blowjob(t: float) -> void:
	_base(Vector3(0, 0.0, 0.72 - 0.10 * t), 0.0, Vector3(0, 0.0, -0.02), 180.0)
	f["hips"].position = Vector3(0, 0.44, 0)
	f["hips"].rotation_degrees = Vector3.ZERO
	f["spine"].rotation_degrees = Vector3(-14, 0, 0)
	f["chest"].rotation_degrees = Vector3(-6, 0, 0)
	f["head"].rotation_degrees = Vector3(-26 + t * 22.0, 0, 0)
	f["arm_l"].rotation_degrees = Vector3(-34, 0, 22)
	f["arm_r"].rotation_degrees = Vector3(-34, 0, -22)
	f["elbow_l"].rotation_degrees = Vector3(-46, 0, 0)
	f["elbow_r"].rotation_degrees = Vector3(-46, 0, 0)
	f["leg_l"].rotation_degrees = Vector3(-4, 0, 10)
	f["leg_r"].rotation_degrees = Vector3(-4, 0, -10)
	f["knee_l"].rotation_degrees = Vector3(96, 0, 0)
	f["knee_r"].rotation_degrees = Vector3(96, 0, 0)
	m["hips"].position = Vector3.ZERO
	m["hips"].rotation_degrees = Vector3.ZERO
	m["spine"].rotation_degrees = Vector3.ZERO
	m["head"].rotation_degrees = Vector3(12, 0, 0)
	m["arm_l"].rotation_degrees = Vector3(-8, 0, 12)
	m["arm_r"].rotation_degrees = Vector3(-8, 0, -12)
	m["elbow_l"].rotation_degrees = Vector3(-10, 0, 0)
	m["elbow_r"].rotation_degrees = Vector3(-10, 0, 0)
	m["leg_l"].rotation_degrees = Vector3(0, 0, 5)
	m["leg_r"].rotation_degrees = Vector3(0, 0, -5)
	m["knee_l"].rotation_degrees = Vector3.ZERO
	m["knee_r"].rotation_degrees = Vector3.ZERO
	cam_target = Vector3(-1.9, 1.15, 1.15)
	look_target = Vector3(0, 0.95, 0.35)

func _handjob(t: float) -> void:
	_base(Vector3(0, 0.0, 0.62), 0.0, Vector3(0, 0.0, -0.06), 180.0)
	f["hips"].position = Vector3(0, 0.42, 0)
	f["hips"].rotation_degrees = Vector3.ZERO
	f["spine"].rotation_degrees = Vector3(-10, 0, 0)
	f["chest"].rotation_degrees = Vector3.ZERO
	f["head"].rotation_degrees = Vector3(-30, 0, 0)
	f["arm_r"].rotation_degrees = Vector3(-84 + t * 16.0, 0, -16)
	f["elbow_r"].rotation_degrees = Vector3(-26, 0, 0)
	f["arm_l"].rotation_degrees = Vector3(-26, 0, 20)
	f["elbow_l"].rotation_degrees = Vector3(-40, 0, 0)
	f["leg_l"].rotation_degrees = Vector3(-4, 0, 10)
	f["leg_r"].rotation_degrees = Vector3(-4, 0, -10)
	f["knee_l"].rotation_degrees = Vector3(96, 0, 0)
	f["knee_r"].rotation_degrees = Vector3(96, 0, 0)
	m["hips"].position = Vector3.ZERO
	m["hips"].rotation_degrees = Vector3.ZERO
	m["spine"].rotation_degrees = Vector3.ZERO
	m["head"].rotation_degrees = Vector3(16, 0, 0)
	m["arm_l"].rotation_degrees = Vector3(-10, 0, 12)
	m["arm_r"].rotation_degrees = Vector3(-10, 0, -12)
	m["elbow_l"].rotation_degrees = Vector3(-8, 0, 0)
	m["elbow_r"].rotation_degrees = Vector3(-8, 0, 0)
	m["leg_l"].rotation_degrees = Vector3.ZERO
	m["leg_r"].rotation_degrees = Vector3.ZERO
	m["knee_l"].rotation_degrees = Vector3.ZERO
	m["knee_r"].rotation_degrees = Vector3.ZERO
	cam_target = Vector3(-1.85, 1.25, 1.05)
	look_target = Vector3(0, 1.0, 0.32)

func _pee(t: float) -> void:
	_base(Vector3(0, 0.0, 0.55), 0.0, Vector3(0, 0.0, -0.06), 180.0)
	f["hips"].position = Vector3(0, 0.40, 0)
	f["hips"].rotation_degrees = Vector3.ZERO
	f["spine"].rotation_degrees = Vector3(-20, 0, 0)
	f["chest"].rotation_degrees = Vector3.ZERO
	f["head"].rotation_degrees = Vector3(-38, 0, 0)
	f["arm_l"].rotation_degrees = Vector3(-20, 0, 26)
	f["arm_r"].rotation_degrees = Vector3(-20, 0, -26)
	f["elbow_l"].rotation_degrees = Vector3(-30, 0, 0)
	f["elbow_r"].rotation_degrees = Vector3(-30, 0, 0)
	f["leg_l"].rotation_degrees = Vector3(-4, 0, 10)
	f["leg_r"].rotation_degrees = Vector3(-4, 0, -10)
	f["knee_l"].rotation_degrees = Vector3(96, 0, 0)
	f["knee_r"].rotation_degrees = Vector3(96, 0, 0)
	m["hips"].position = Vector3(0, 0.02, 0)
	m["hips"].rotation_degrees = Vector3(4, 0, 0)
	m["spine"].rotation_degrees = Vector3(-6, 0, 0)
	m["head"].rotation_degrees = Vector3(26, 0, 0)
	m["arm_l"].rotation_degrees = Vector3(-14, 0, 20)
	m["arm_r"].rotation_degrees = Vector3(-14, 0, -20)
	m["elbow_l"].rotation_degrees = Vector3(-12, 0, 0)
	m["elbow_r"].rotation_degrees = Vector3(-12, 0, 0)
	m["leg_l"].rotation_degrees = Vector3.ZERO
	m["leg_r"].rotation_degrees = Vector3.ZERO
	m["knee_l"].rotation_degrees = Vector3.ZERO
	m["knee_r"].rotation_degrees = Vector3.ZERO
	cam_target = Vector3(-1.9, 1.35, 1.15)
	look_target = Vector3(0, 0.95, 0.25)

func _erect() -> void:
	var e: float = erection
	var p: Node3D = m["cock_pivot"]
	p.rotation_degrees = Vector3(lerp(-58.0, -4.0, e), 0, 0)
	var s: MeshInstance3D = m["shaft"]
	s.scale = Vector3(0.72 + 0.45 * e, 0.52 + 0.80 * e, 0.72 + 0.45 * e)

func _react() -> void:
	var ms: float = float(Time.get_ticks_msec())
	var amp: float = clamp(speed * 0.05, 0.0, 0.12) * (0.4 + erection)
	var bob: float = sin(ms * 0.012) * amp
	f["chest"].scale = Vector3(1.0 + bob, 1.0 - bob * 0.6, 1.0 + bob)
	f["hips"].rotation_degrees.z = sin(ms * 0.010) * amp * 40.0
	m["head"].rotation_degrees.y = sin(ms * 0.004) * 3.0