extends Node

var game
var cam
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
var auto := false
var auto_t := 0.0
var vib_t := 0.0
var br_off := 0.0
var br_vel := 0.0
var hand_off := 0.0
var hand_vel := 0.0
var last_thrust := 0.0

const POSITIONS := ["doggy", "missionary", "blowjob", "handjob", "pee"]

func setup(g, c, male: Dictionary, female: Dictionary) -> void:
	game = g
	cam = c
	m = male
	f = female
	set_position("doggy")

func set_position(id: String) -> void:
	pos_id = id
	thrust = 0.0
	thrust_target = 0.0
	cum_timer = 0.0
	br_off = 0.0
	br_vel = 0.0
	hand_off = 0.0
	hand_vel = 0.0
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
	_springs(delta)
	if hud:
		hud.update_meters(erection, arousal)
	last_thrust = thrust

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

func _springs(delta: float) -> void:
	var d: float = thrust - last_thrust
	br_vel += (d * 26.0 - br_off * 140.0) * delta
	br_vel *= 0.90
	br_off = clamp(br_off + br_vel * delta, -0.05, 0.05)
	f["breast_l"].position = f["breast_base_l"] + Vector3(0, br_off * 0.55, br_off)
	f["breast_r"].position = f["breast_base_r"] + Vector3(0, br_off * 0.55, br_off)
	var sc := Vector3(1.0 + br_off * 0.9, 1.0 - br_off * 0.7, 1.0 + br_off * 0.9)
	f["breast_l"].scale = sc
	f["breast_r"].scale = sc

	hand_vel += ((thrust - hand_off) * 60.0 - hand_vel * 12.0) * delta
	hand_off = clamp(hand_off + hand_vel * delta, 0.0, 1.0)
	if pos_id == "handjob":
		f["hand_r"].position = Vector3(0, -0.24 - hand_off * 0.10, 0)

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
	_base(Vector3(0, 0.59, -0.18 + 0.30 * t), 180.0, Vector3(0, 0.59, 0.20), 180.0)
	f["hips"].position = Vector3(0, 0.27, 0)
	f["hips"].rotation_degrees = Vector3(14, 0, 0)
	f["spine"].rotation_degrees = Vector3(-58, 0, 0)
	f["chest"].rotation_degrees = Vector3(-12, 0, 0)
	f["head"].rotation_degrees = Vector3(36, 0, 0)
	f["arm_l"].rotation_degrees = Vector3(-74, 0, 12)
	f["arm_r"].rotation_degrees = Vector3(-74, 0, -12)
	f["elbow_l"].rotation_degrees = Vector3(-10, 0, 0)
	f["elbow_r"].rotation_degrees = Vector3(-10, 0, 0)
	f["leg_l"].rotation_degrees = Vector3(-20, 0, 7)
	f["leg_r"].rotation_degrees = Vector3(-20, 0, -7)
	f["knee_l"].rotation_degrees = Vector3(86, 0, 0)
	f["knee_r"].rotation_degrees = Vector3(86, 0, 0)
	m["hips"].position = Vector3(0, 0.24, 0)
	m["hips"].rotation_degrees = Vector3(-6, 0, 0)
	m["spine"].rotation_degrees = Vector3(-12, 0, 0)
	m["head"].rotation_degrees = Vector3(8, 0, 0)
	m["arm_l"].rotation_degrees = Vector3(-28, 0, 18)
	m["arm_r"].rotation_degrees = Vector3(-28, 0, -18)
	m["leg_l"].rotation_degrees = Vector3(-24, 0, 9)
	m["leg_r"].rotation_degrees = Vector3(-24, 0, -9)
	m["knee_l"].rotation_degrees = Vector3(50, 0, 0)
	m["knee_r"].rotation_degrees = Vector3(50, 0, 0)
	cam.set_view(Vector3(0, 0.92, 0.0), -72.0, -8.0, 2.5)

func _missionary(t: float) -> void:
	_base(Vector3(0, 0.55, -0.40 + 0.26 * t), 180.0, Vector3(0, 0.67, -0.85), 180.0)
	f["root"].rotation_degrees = Vector3(90, 180, 0)
	f["hips"].position = Vector3(0, 0, 0)
	f["hips"].rotation_degrees = Vector3(-10, 0, 0)
	f["spine"].rotation_degrees = Vector3.ZERO
	f["chest"].rotation_degrees = Vector3.ZERO
	f["head"].rotation_degrees = Vector3(-18, 0, 0)
	f["leg_l"].rotation_degrees = Vector3(-46, 0, 24)
	f["leg_r"].rotation_degrees = Vector3(-46, 0, -24)
	f["knee_l"].rotation_degrees = Vector3(78, 0, 0)
	f["knee_r"].rotation_degrees = Vector3(78, 0, 0)
	f["arm_l"].rotation_degrees = Vector3(-34, 0, 42)
	f["arm_r"].rotation_degrees = Vector3(-34, 0, -42)
	f["elbow_l"].rotation_degrees = Vector3(-24, 0, 0)
	f["elbow_r"].rotation_degrees = Vector3(-24, 0, 0)
	m["hips"].position = Vector3(0, 0.26, 0)
	m["hips"].rotation_degrees = Vector3(-8, 0, 0)
	m["spine"].rotation_degrees = Vector3(-20, 0, 0)
	m["head"].rotation_degrees = Vector3(20, 0, 0)
	m["arm_l"].rotation_degrees = Vector3(-62, 0, 32)
	m["arm_r"].rotation_degrees = Vector3(-62, 0, -32)
	m["elbow_l"].rotation_degrees = Vector3(-32, 0, 0)
	m["elbow_r"].rotation_degrees = Vector3(-32, 0, 0)
	m["leg_l"].rotation_degrees = Vector3(-56, 0, 15)
	m["leg_r"].rotation_degrees = Vector3(-56, 0, -15)
	m["knee_l"].rotation_degrees = Vector3(76, 0, 0)
	m["knee_r"].rotation_degrees = Vector3(76, 0, 0)
	cam.set_view(Vector3(0, 0.72, -0.45), -78.0, -6.0, 2.3)

func _blowjob(t: float) -> void:
	_base(Vector3(0, 0.59, 0.26 - 0.10 * t), 180.0, Vector3(0, 0.59, 0.62), 0.0)
	f["hips"].position = Vector3(0, 0.30, 0)
	f["hips"].rotation_degrees = Vector3.ZERO
	f["spine"].rotation_degrees = Vector3(-14, 0, 0)
	f["chest"].rotation_degrees = Vector3(-6, 0, 0)
	f["head"].rotation_degrees = Vector3(-28 + t * 24.0, 0, 0)
	f["arm_l"].rotation_degrees = Vector3(-34, 0, 22)
	f["arm_r"].rotation_degrees = Vector3(-34, 0, -22)
	f["elbow_l"].rotation_degrees = Vector3(-48, 0, 0)
	f["elbow_r"].rotation_degrees = Vector3(-48, 0, 0)
	f["leg_l"].rotation_degrees = Vector3(-6, 0, 11)
	f["leg_r"].rotation_degrees = Vector3(-6, 0, -11)
	f["knee_l"].rotation_degrees = Vector3(100, 0, 0)
	f["knee_r"].rotation_degrees = Vector3(100, 0, 0)
	m["hips"].position = Vector3.ZERO
	m["hips"].rotation_degrees = Vector3.ZERO
	m["spine"].rotation_degrees = Vector3.ZERO
	m["head"].rotation_degrees = Vector3(14, 0, 0)
	m["arm_l"].rotation_degrees = Vector3(-10, 0, 13)
	m["arm_r"].rotation_degrees = Vector3(-10, 0, -13)
	m["elbow_l"].rotation_degrees = Vector3(-12, 0, 0)
	m["elbow_r"].rotation_degrees = Vector3(-12, 0, 0)
	m["leg_l"].rotation_degrees = Vector3(0, 0, 6)
	m["leg_r"].rotation_degrees = Vector3(0, 0, -6)
	m["knee_l"].rotation_degrees = Vector3.ZERO
	m["knee_r"].rotation_degrees = Vector3.ZERO
	cam.set_view(Vector3(0, 1.09, 0.36), -76.0, -4.0, 1.9)

func _handjob(t: float) -> void:
	_base(Vector3(0, 0.59, 0.18), 180.0, Vector3(0, 0.59, 0.66), 0.0)
	f["hips"].position = Vector3(0, 0.29, 0)
	f["hips"].rotation_degrees = Vector3.ZERO
	f["spine"].rotation_degrees = Vector3(-10, 0, 0)
	f["chest"].rotation_degrees = Vector3.ZERO
	f["head"].rotation_degrees = Vector3(-32, 0, 0)
	f["arm_r"].rotation_degrees = Vector3(-86, 0, -14)
	f["elbow_r"].rotation_degrees = Vector3(-22, 0, 0)
	f["arm_l"].rotation_degrees = Vector3(-24, 0, 22)
	f["elbow_l"].rotation_degrees = Vector3(-42, 0, 0)
	f["leg_l"].rotation_degrees = Vector3(-6, 0, 11)
	f["leg_r"].rotation_degrees = Vector3(-6, 0, -11)
	f["knee_l"].rotation_degrees = Vector3(100, 0, 0)
	f["knee_r"].rotation_degrees = Vector3(100, 0, 0)
	m["hips"].position = Vector3.ZERO
	m["hips"].rotation_degrees = Vector3.ZERO
	m["spine"].rotation_degrees = Vector3.ZERO
	m["head"].rotation_degrees = Vector3(18, 0, 0)
	m["arm_l"].rotation_degrees = Vector3(-12, 0, 13)
	m["arm_r"].rotation_degrees = Vector3(-12, 0, -13)
	m["elbow_l"].rotation_degrees = Vector3(-10, 0, 0)
	m["elbow_r"].rotation_degrees = Vector3(-10, 0, 0)
	m["leg_l"].rotation_degrees = Vector3.ZERO
	m["leg_r"].rotation_degrees = Vector3.ZERO
	m["knee_l"].rotation_degrees = Vector3.ZERO
	m["knee_r"].rotation_degrees = Vector3.ZERO
	cam.set_view(Vector3(0, 1.07, 0.38), -70.0, -4.0, 1.8)

func _pee(t: float) -> void:
	_base(Vector3(0, 0.59, 0.16), 180.0, Vector3(0, 0.59, 0.60), 0.0)
	f["hips"].position = Vector3(0, 0.28, 0)
	f["hips"].rotation_degrees = Vector3.ZERO
	f["spine"].rotation_degrees = Vector3(-20, 0, 0)
	f["chest"].rotation_degrees = Vector3.ZERO
	f["head"].rotation_degrees = Vector3(-40, 0, 0)
	f["arm_l"].rotation_degrees = Vector3(-20, 0, 27)
	f["arm_r"].rotation_degrees = Vector3(-20, 0, -27)
	f["elbow_l"].rotation_degrees = Vector3(-32, 0, 0)
	f["elbow_r"].rotation_degrees = Vector3(-32, 0, 0)
	f["leg_l"].rotation_degrees = Vector3(-6, 0, 11)
	f["leg_r"].rotation_degrees = Vector3(-6, 0, -11)
	f["knee_l"].rotation_degrees = Vector3(100, 0, 0)
	f["knee_r"].rotation_degrees = Vector3(100, 0, 0)
	m["hips"].position = Vector3(0, 0.03, 0)
	m["hips"].rotation_degrees = Vector3(5, 0, 0)
	m["spine"].rotation_degrees = Vector3(-7, 0, 0)
	m["head"].rotation_degrees = Vector3(28, 0, 0)
	m["arm_l"].rotation_degrees = Vector3(-16, 0, 21)
	m["arm_r"].rotation_degrees = Vector3(-16, 0, -21)
	m["elbow_l"].rotation_degrees = Vector3(-14, 0, 0)
	m["elbow_r"].rotation_degrees = Vector3(-14, 0, 0)
	m["leg_l"].rotation_degrees = Vector3.ZERO
	m["leg_r"].rotation_degrees = Vector3.ZERO
	m["knee_l"].rotation_degrees = Vector3.ZERO
	m["knee_r"].rotation_degrees = Vector3.ZERO
	cam.set_view(Vector3(0, 1.07, 0.34), -70.0, -3.0, 1.8)

func _erect() -> void:
	var e: float = erection
	var p: Node3D = m["cock_pivot"]
	p.rotation_degrees = Vector3(lerp(-56.0, -2.0, e), 0, 0)
	var s: MeshInstance3D = m["shaft"]
	s.scale = Vector3(0.74 + 0.42 * e, 0.55 + 0.78 * e, 0.74 + 0.42 * e)

func _react() -> void:
	var ms: float = float(Time.get_ticks_msec())
	var amp: float = clamp(speed * 0.05, 0.0, 0.10) * (0.4 + erection)
	f["head"].rotation_degrees.y = sin(ms * 0.003) * 4.0
	f["hips"].rotation_degrees.z = sin(ms * 0.010) * amp * 30.0
	m["head"].rotation_degrees.y = sin(ms * 0.004) * 3.0