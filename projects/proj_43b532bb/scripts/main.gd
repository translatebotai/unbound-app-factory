extends Node3D

const TexGen = preload("res://scripts/texgen.gd")
const Rig = preload("res://scripts/rig.gd")
const Session = preload("res://scripts/session.gd")
const Hud = preload("res://scripts/hud.gd")
const CamRig = preload("res://scripts/camrig.gd")

var session
var hud
var camrig
var moan_player: AudioStreamPlayer
var slap_player: AudioStreamPlayer
var pee_particles: CPUParticles3D

var sfx_slap: Array = []
var sfx_moan_in: AudioStreamWAV
var sfx_moan_out: AudioStreamWAV
var sfx_pee: AudioStreamWAV

func _ready() -> void:
	get_tree().paused = false
	randomize()
	_setup_env()
	_build_room()
	_setup_audio()

	var m := Rig.build_male()
	var f := Rig.build_female()
	add_child(m["root"])
	add_child(f["root"])

	camrig = CamRig.new()
	add_child(camrig)

	var key := SpotLight3D.new()
	key.spot_range = 7.0
	key.spot_angle = 42.0
	key.light_energy = 2.2
	key.light_color = Color(1.0, 0.92, 0.82)
	key.shadow_enabled = true
	key.shadow_bias = 0.05
	key.shadow_normal_bias = 2.0
	key.position = Vector3(0.3, 0.12, 0.2)
	camrig.camera.add_child(key)

	var rim := OmniLight3D.new()
	rim.position = Vector3(1.4, 1.9, 1.4)
	rim.light_color = Color(0.55, 0.70, 1.0)
	rim.light_energy = 1.4
	rim.omni_range = 5.0
	rim.shadow_enabled = false
	add_child(rim)

	session = Session.new()
	add_child(session)

	hud = Hud.new()
	hud.session = session
	add_child(hud)
	session.hud = hud

	hud.thrust_changed.connect(session.set_thrust_input)
	hud.thrust_released.connect(session.release_thrust)

	_build_pee_jet(m)
	session.setup(self, camrig, m, f)

func _kill_node(n: Node) -> void:
	if is_instance_valid(n):
		n.queue_free()

func _setup_env() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.03, 0.05)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.22, 0.19, 0.24)
	env.ambient_light_energy = 0.62
	env.fog_enabled = true
	env.fog_light_color = Color(0.06, 0.05, 0.08)
	env.fog_density = 0.026
	env.volumetric_fog_enabled = false
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_bloom = 0.12
	we.environment = env
	add_child(we)

func _mat_box(pos: Vector3, size: Vector3, mat: Material, collide := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	if collide:
		var sb := StaticBody3D.new()
		sb.position = pos
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		sb.add_child(cs)
		add_child(sb)
	return mi

func _build_room() -> void:
	var floor_m: StandardMaterial3D = TexGen.mat("tiles", 6.0)
	var wall_m: StandardMaterial3D = TexGen.mat("plaster", 3.0)
	var wood_m: StandardMaterial3D = TexGen.mat("wood", 2.0)
	var ceil_m: StandardMaterial3D = TexGen.mat("plaster", 4.0)

	_mat_box(Vector3(0, -0.1, 0), Vector3(9, 0.2, 9), floor_m)
	_mat_box(Vector3(0, 3.0, 0), Vector3(9, 0.2, 9), ceil_m, false)
	_mat_box(Vector3(0, 1.5, -4.5), Vector3(9, 3.2, 0.2), wall_m)
	_mat_box(Vector3(0, 1.5, 4.5), Vector3(9, 3.2, 0.2), wall_m)
	_mat_box(Vector3(-4.5, 1.5, 0), Vector3(0.2, 3.2, 9), wall_m)
	_mat_box(Vector3(4.5, 1.5, 0), Vector3(0.2, 3.2, 9), wall_m)

	for p in [Vector3(0, 0.09, -4.38), Vector3(0, 0.09, 4.38), Vector3(-4.38, 0.09, 0), Vector3(4.38, 0.09, 0)]:
		var trim_size := Vector3(0.06, 0.18, 8.8)
		if abs(p.x) < 0.5:
			trim_size = Vector3(8.8, 0.18, 0.06)
		_mat_box(p, trim_size, wood_m, false)

	var sheet_m: StandardMaterial3D = TexGen.mat("sheet", 2.0)
	var blank_m: StandardMaterial3D = TexGen.mat("blanket", 2.0)

	var bed_body := StaticBody3D.new()
	add_child(bed_body)
	var bcs := CollisionShape3D.new()
	var bsh := BoxShape3D.new()
	bsh.size = Vector3(1.9, 0.78, 2.3)
	bcs.shape = bsh
	bcs.position = Vector3(0, 0.39, 0)
	bed_body.add_child(bcs)

	for p in [Vector3(-0.82, 0.28, -1.02), Vector3(0.82, 0.28, -1.02), Vector3(-0.82, 0.28, 1.02), Vector3(0.82, 0.28, 1.02)]:
		var post := MeshInstance3D.new()
		var pc := CylinderMesh.new()
		pc.top_radius = 0.05
		pc.bottom_radius = 0.05
		pc.height = 1.15
		post.mesh = pc
		post.material_override = wood_m
		post.position = p
		add_child(post)
		var finial := MeshInstance3D.new()
		var fs := SphereMesh.new()
		fs.radius = 0.07
		fs.height = 0.14
		finial.mesh = fs
		finial.material_override = wood_m
		finial.position = p + Vector3(0, 0.60, 0)
		add_child(finial)

	_mat_box(Vector3(0, 0.26, 0), Vector3(1.8, 0.18, 2.2), wood_m)
	_mat_box(Vector3(0, 0.36, 0), Vector3(1.86, 0.06, 2.24), wood_m, false)

	var sm := MeshInstance3D.new()
	var sbm := BoxMesh.new()
	sbm.size = Vector3(1.74, 0.24, 2.14)
	sm.mesh = sbm
	sm.material_override = sheet_m
	sm.position = Vector3(0, 0.47, 0)
	add_child(sm)

	var bl := MeshInstance3D.new()
	var bbm := BoxMesh.new()
	bbm.size = Vector3(1.76, 0.09, 1.15)
	bl.mesh = bbm
	bl.material_override = blank_m
	bl.position = Vector3(0, 0.60, -0.42)
	add_child(bl)

	for px in [-0.42, 0.42]:
		var pil := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.62, 0.13, 0.34)
		pil.mesh = pm
		pil.material_override = sheet_m
		pil.position = Vector3(px, 0.62, 0.84)
		add_child(pil)

	_mat_box(Vector3(0, 0.72, 1.13), Vector3(1.9, 0.62, 0.08), wood_m)

	_mat_box(Vector3(-1.75, 0.32, -1.55), Vector3(0.6, 0.64, 0.6), wood_m)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(-1.75, 0.95, -1.55)
	lamp.light_color = Color(1.0, 0.72, 0.42)
	lamp.light_energy = 2.6
	lamp.omni_range = 6.0
	lamp.shadow_enabled = false
	add_child(lamp)
	var shade := MeshInstance3D.new()
	var sc := CylinderMesh.new()
	sc.top_radius = 0.10
	sc.bottom_radius = 0.19
	sc.height = 0.26
	shade.mesh = sc
	shade.material_override = wood_m
	shade.position = Vector3(-1.75, 0.9, -1.55)
	add_child(shade)

	_mat_box(Vector3(3.5, 1.1, -2.4), Vector3(0.8, 2.2, 1.6), wood_m)
	for dz in [-0.4, 0.4]:
		_mat_box(Vector3(3.06, 1.1, -2.4 + dz), Vector3(0.06, 2.0, 0.72), TexGen.mat("wood", 1.5), false)
		var knob := MeshInstance3D.new()
		var ks := SphereMesh.new()
		ks.radius = 0.045
		ks.height = 0.09
		knob.mesh = ks
		var km := StandardMaterial3D.new()
		km.albedo_color = Color(0.8, 0.65, 0.28)
		km.metallic = 0.9
		km.roughness = 0.25
		knob.material_override = km
		knob.position = Vector3(3.0, 1.15, -2.4 + dz * 0.5)
		add_child(knob)

	var rug := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(3.0, 0.03, 2.2)
	rug.mesh = rm
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(0.28, 0.10, 0.16)
	rmat.roughness = 0.95
	rug.material_override = rmat
	rug.position = Vector3(0.2, 0.02, 2.4)
	add_child(rug)

	var glass := MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(1.8, 1.4, 0.05)
	glass.mesh = gm
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.5, 0.62, 0.9, 0.35)
	gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gmat.emission_enabled = true
	gmat.emission = Color(0.10, 0.16, 0.35)
	gmat.emission_energy_multiplier = 1.4
	glass.material_override = gmat
	glass.position = Vector3(-4.39, 1.75, 0.6)
	add_child(glass)
	var moon := OmniLight3D.new()
	moon.position = Vector3(-4.0, 1.8, 0.6)
	moon.light_color = Color(0.45, 0.6, 1.0)
	moon.light_energy = 1.1
	moon.omni_range = 5.0
	moon.shadow_enabled = false
	add_child(moon)

	var fan := Node3D.new()
	fan.position = Vector3(0, 2.85, 0)
	add_child(fan)
	var hub := MeshInstance3D.new()
	var hs := CylinderMesh.new()
	hs.top_radius = 0.11
	hs.bottom_radius = 0.13
	hs.height = 0.14
	hub.mesh = hs
	hub.material_override = wood_m
	fan.add_child(hub)
	for i in 4:
		var blade := MeshInstance3D.new()
		var bm2 := BoxMesh.new()
		bm2.size = Vector3(1.25, 0.03, 0.20)
		blade.mesh = bm2
		blade.material_override = wood_m
		blade.position = Vector3(cos(i * PI / 2.0) * 0.68, 0, sin(i * PI / 2.0) * 0.68)
		blade.rotation.y = -i * PI / 2.0
		fan.add_child(blade)
	var spin := create_tween()
	spin.set_loops()
	spin.tween_property(fan, "rotation:y", TAU, 3.2).from(0.0)

func _build_pee_jet(m: Dictionary) -> void:
	pee_particles = CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.02, 0.09)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.95, 0.88, 0.42, 0.8)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	q.material = mat
	pee_particles.mesh = q
	pee_particles.amount = 40
	pee_particles.lifetime = 0.6
	pee_particles.direction = Vector3(0, -1, 0)
	pee_particles.spread = 6.0
	pee_particles.initial_velocity_min = 0.9
	pee_particles.initial_velocity_max = 1.4
	pee_particles.gravity = Vector3(0, -1.5, 0)
	pee_particles.local_coords = false
	pee_particles.emitting = false
	m["glans"].add_child(pee_particles)

func pee(on: bool) -> void:
	pee_particles.emitting = on
	if on:
		play_pee()

func _setup_audio() -> void:
	moan_player = AudioStreamPlayer.new()
	moan_player.volume_db = -6.0
	add_child(moan_player)
	slap_player = AudioStreamPlayer.new()
	slap_player.volume_db = -10.0
	add_child(slap_player)

	sfx_slap.clear()
	sfx_slap.append(_synth_noise(0.09, 900.0))
	sfx_slap.append(_synth_noise(0.11, 700.0))
	sfx_slap.append(_synth_noise(0.08, 1100.0))
	sfx_moan_in = _synth_moan(1.5, 300.0, true)
	sfx_moan_out = _synth_moan(1.5, 340.0, true)
	sfx_pee = _synth_noise(0.9, 2600.0)

func play_slap(amp: float) -> void:
	var st: AudioStreamWAV = sfx_slap[randi() % sfx_slap.size()]
	slap_player.stream = st
	slap_player.pitch_scale = randf_range(0.85, 1.2)
	slap_player.volume_db = -14.0 + amp * 8.0
	slap_player.play()

func play_cum(inside: bool) -> void:
	moan_player.stream = sfx_moan_in if inside else sfx_moan_out
	moan_player.pitch_scale = 1.0
	moan_player.play()

func play_pee() -> void:
	var p := AudioStreamPlayer.new()
	p.stream = sfx_pee
	p.volume_db = -16.0
	add_child(p)
	p.play()
	get_tree().create_timer(1.2).timeout.connect(_kill_node.bind(p))

func _wav(bytes: PackedByteArray, rate := 22050) -> AudioStreamWAV:
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = rate
	s.stereo = false
	s.data = bytes
	return s

func _synth_noise(dur: float, cutoff: float) -> AudioStreamWAV:
	var n := int(dur * 22050.0)
	var b := PackedByteArray()
	b.resize(n * 2)
	var lp := 0.0
	var k: float = clamp(cutoff / 11025.0, 0.02, 0.95)
	for i in n:
		lp = lerp(lp, randf_range(-1.0, 1.0), k)
		var env: float = pow(1.0 - float(i) / float(n), 2.2)
		var v: int = int(clamp(lp * env * 26000.0, -32000.0, 32000.0))
		b.encode_s16(i * 2, v)
	return _wav(b)

func _synth_moan(dur: float, base: float, peak: bool) -> AudioStreamWAV:
	var n := int(dur * 22050.0)
	var b := PackedByteArray()
	b.resize(n * 2)
	var bump: float = 140.0 if peak else 0.0
	for i in n:
		var t := float(i) / 22050.0
		var env: float = sin(PI * min(t / 0.25, 1.0)) * pow(1.0 - float(i) / float(n), 1.4)
		var f: float = base * (1.0 + 0.28 * sin(t * 9.0)) + bump
		var s: float = sin(TAU * f * t) * 0.55 + sin(TAU * f * 2.0 * t) * 0.22 + sin(TAU * f * 3.0 * t) * 0.10
		s += randf_range(-0.03, 0.03)
		b.encode_s16(i * 2, int(clamp(s * env * 22000.0, -32000.0, 32000.0)))
	return _wav(b)