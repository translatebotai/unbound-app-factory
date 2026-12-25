extends "res://cutscene_car.gd"

var eye = Vector3(0, 4.5, 23)
var engine: AudioStreamPlayer
var step_n = 0

func _ready():
	super._ready()
	host.env.fog_density = 0.008
	facade()
	cam.position = eye
	var lp = [0.0]
	var gust = func(x):
		var s = 0.5 + 0.5 * sin(TAU * x / 8.0) * sin(TAU * x * 3.0 / 8.0)
		lp[0] = lerpf(lp[0], randf_range(-1.0, 1.0), 0.02 + 0.08 * s)
		return lp[0] * (0.5 + 1.2 * s) + sin(TAU * 420 * x + 6.0 * sin(TAU * x / 2.0)) * 0.03 * s * s
	wind.stream = host.real("wind", host.synth(8.0, gust, true))
	var motor = func(x):
		var fire = fmod(x * 34.0, 1.0)
		return exp(-fire * 4.0) * (sin(TAU * 68 * x) + 0.5 * sin(TAU * 137 * x)) * 0.45 + (randf() - 0.5) * 0.06
	engine = AudioStreamPlayer.new()
	engine.stream = host.real("car", host.synth(1.0, motor, true))
	if engine.stream is AudioStreamOggVorbis:
		engine.stream.loop = true
	add_child(engine)
	engine.pitch_scale = 1.6
	engine.play()
	var tw = create_tween()
	tw.tween_property(engine, "pitch_scale", 0.7, 3.0)
	tw.tween_callback(engine.stop)

func facade():
	var h = host
	var glass = h._mat(Color(0.5, 0.65, 0.8, 0.25), 0.05, 0.3)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	h.mats["glass"] = glass
	h.mats["glow"] = h._mat(Color(0.7, 0.4, 0.15), 1.0, 0.0, null, 0.7)
	h.mats["shadow"] = h._mat(Color(0.02, 0.01, 0.01), 1.0)
	for c in get_children():
		if c is MeshInstance3D and (abs(c.position.z + 5.75) < 0.02 or abs(c.position.z + 5.7) < 0.02):
			c.visible = false
	for x in [-6.5, -3.5, 3.5, 6.5]:
		for y in [1.8, 5.2]:
			h.box(self, Vector3(1.4, 1.8, 0.04), "glow", Vector3(x, y, -5.77))
			# andar ka nazara: parda, table, lamp
			h.box(self, Vector3(0.35, 1.8, 0.03), "cloth", Vector3(x - 0.52, y, -5.68))
			h.box(self, Vector3(0.7, 0.08, 0.03), "shadow", Vector3(x + 0.2, y - 0.4, -5.68))
			h.box(self, Vector3(0.08, 0.5, 0.03), "shadow", Vector3(x + 0.2, y - 0.65, -5.68))
			h.ball(self, 0.09, "flame", Vector3(x + 0.35, y - 0.25, -5.68))
			h.box(self, Vector3(1.4, 1.8, 0.02), "glass", Vector3(x, y, -5.58))
			for d in [-0.75, 0.0, 0.75]:
				h.box(self, Vector3(0.09, 1.9, 0.12), "wood", Vector3(x + d, y, -5.52))
			for d in [-0.92, 0.0, 0.92]:
				h.box(self, Vector3(1.65, 0.1, 0.16), "wood", Vector3(x, y + d, -5.52))
			h.box(self, Vector3(1.9, 0.15, 0.45), "plaster", Vector3(x, y - 1.05, -5.55))
			h.cyl(self, 0.0, 0.95, 0.5, "brick", Vector3(x, y + 1.2, -5.7))
	# khidki mein chalti parchhai
	var ghost = pivot(self, Vector3(2.9, 5.0, -5.65))
	h.ball(ghost, 0.18, "shadow", Vector3(0, 0.35, 0))
	h.cyl(ghost, 0.1, 0.35, 0.8, "shadow", Vector3(0, -0.15, 0))
	var g = create_tween().set_loops()
	g.tween_property(ghost, "position:x", 4.0, 4.0)
	g.tween_property(ghost, "position:x", 2.9, 4.0)
	# khambe, chajje, chhatri, seedhi
	for x in [-8.5, -5.0, -1.9, 1.9, 5.0, 8.5]:
		h.box(self, Vector3(0.45, 7, 0.45), "plaster", Vector3(x, 3.5, -5.6))
	for y in [3.55, 6.9]:
		h.box(self, Vector3(17.8, 0.25, 0.8), "plaster", Vector3(0, y, -5.6))
	for x in [-7.5, 0.0, 7.5]:
		for d in [-0.7, 0.7]:
			h.cyl(self, 0.1, 0.1, 1.2, "plaster", Vector3(x + d, 8.0, -5.7))
		h.ball(self, 0.95, "rust", Vector3(x, 8.7, -5.7))
		h.cyl(self, 0.0, 0.1, 0.7, "brass", Vector3(x, 9.9, -5.7))
	for s in [-1, 1]:
		h.box(self, Vector3(0.5, 7, 5), "brick", Vector3(s * 8.8, 3.5, -8.2))
	for i in 3:
		h.box(self, Vector3(3.6 - i * 0.5, 0.12, 1.2 - i * 0.35), "cellar", Vector3(0, 0.02 + i * 0.03, -5.3 - i * 0.2))
	var fill = OmniLight3D.new()
	fill.position = Vector3(0, 4, 0)
	fill.light_color = Color(0.6, 0.7, 1.0)
	fill.omni_range = 16.0
	fill.light_energy = 1.5
	add_child(fill)

func _process(delta):
	super._process(delta)
	# camera seedha peeche aur deewar se upar
	var want = Vector3(0, 4.5, 23)
	var look = Vector3(0, 2.5, -6)
	if man.visible:
		want = Vector3(0, 4.4, max(man.position.z + 6.5, 4.0))
		look = Vector3(man.position.x * 0.5, 2.6, -6)
		var n = int(phase / PI)
		if n != step_n:
			step_n = n
			host.play("step")
	eye = eye.lerp(want, min(delta * 1.5, 1.0))
	cam.position = eye
	cam.look_at(to_global(look))