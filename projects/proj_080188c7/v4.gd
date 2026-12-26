extends "res://v3.gd"

# [shuru hone ka second, kitni second chalegi]
# file lambi ho to ye kaat dega, chhoti ho to jitni hai utni chalegi
const CUT = {
	"creak": [0.0, 3.0],
	"drawer": [0.0, 1.0],
	"sting": [0.0, 2.0],
	"scream": [0.0, 2.0],
	"shot": [0.0, 1.0],
	"clatter": [0.0, 1.5],
	"woodstep": [0.0, 0.5],
	"stonestep": [0.0, 0.5]
}

var door_n = 0

func pattern(kind, a: Color, b: Color):
	if kind != "grain" and kind != "lime":
		return super.pattern(kind, a, b)
	var img = Image.create(128, 128, false, Image.FORMAT_RGB8)
	var n = FastNoiseLite.new()
	n.frequency = 0.04
	for y in 128:
		for x in 128:
			var c: Color
			if kind == "grain":
				c = a.lerp(b, clamp(n.get_noise_2d(x * 4.0, y * 0.3) + 0.5, 0.0, 1.0))
				if x % 32 == 0:
					c = a.darkened(0.6)
			else:
				c = a.lerp(b, clamp(n.get_noise_2d(x, y) - 0.1, 0.0, 1.0))
				if abs(n.get_noise_2d(x * 2 + 400, y * 2)) < 0.012:
					c = b.darkened(0.4)
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _materials():
	super._materials()
	mats.wood = skin("grain", Color(0.13, 0.09, 0.06), Color(0.26, 0.18, 0.11), 0.6)
	mats.plaster = skin("lime", Color(0.55, 0.52, 0.43), Color(0.25, 0.23, 0.18))
	mats["ceil"] = skin("lime", Color(0.3, 0.29, 0.27), Color(0.1, 0.09, 0.08), 1.0)
	mats["door0"] = skin("grain", Color(0.06, 0.16, 0.14), Color(0.12, 0.28, 0.24), 0.5)
	mats["door1"] = skin("grain", Color(0.07, 0.1, 0.2), Color(0.14, 0.19, 0.34), 0.5)
	mats["door2"] = skin("grain", Color(0.26, 0.15, 0.05), Color(0.45, 0.29, 0.12), 0.45)
	mats["rust"] = skin("lime", Color(0.3, 0.14, 0.06), Color(0.09, 0.08, 0.08), 0.6)
	mats.floor.roughness = 0.45

func door(hinge, yaw, locked = false):
	var b = super.door(hinge, yaw, locked)
	for m in b.get_children():
		if m is MeshInstance3D and m.material_override == mats.wood:
			m.material_override = mats["door%d" % (door_n % 3)]
	door_n += 1
	return b

func _house():
	super._house()
	for c in get_children():
		# purana basement aur uska darwaza hatao
		if c is Node3D and (c.position.y < -3 or c.position.is_equal_approx(Vector3(-9.85, 1.2, -8))):
			c.free()
			continue
		if c is Label3D and c.text == "BASEMENT":
			c.free()
			continue
		if not c is StaticBody3D:
			continue
		if c.position.is_equal_approx(Vector3(0, -0.1, 0)):
			c.free()
			continue
		for m in c.get_children():
			if not m is MeshInstance3D:
				continue
			if c.has_meta("kind") and c.get_meta("kind") == "gate" and m.material_override == mats.wood:
				m.material_override = mats.rust
			elif m.material_override == mats.wood and m.mesh is BoxMesh and m.mesh.size.x >= 10 and m.mesh.size.y <= 0.21:
				m.material_override = mats.ceil
	box(self, Vector3(20, 0.02, 7), "ceil", Vector3(0, 3.29, -8.5))
	# farsh, seedhiyon ke liye gaddha chhod kar
	solid(Vector3(18.2, 0.2, 24), "floor", Vector3(0.9, -0.1, 0))
	solid(Vector3(1.8, 0.2, 17), "floor", Vector3(-9.1, -0.1, 3.5))
	solid(Vector3(1.8, 0.2, 1), "floor", Vector3(-9.1, -0.1, -11.5))
	# darwaza aur seedhiyan
	solid(Vector3(0.15, 3.3, 7), "brick", Vector3(-8.1, 1.65, -8.5))
	solid(Vector3(1.8, 0.8, 0.15), "brick", Vector3(-9.1, 2.9, -5))
	door(Vector3(-9.85, 0, -5), 0.0)
	board("BASEMENT", Vector3(-9.1, 2.8, -4.9), 0.0)
	var a = atan2(4.0, 6.0)
	solid(Vector3(1.8, 0.2, 7.21), "", Vector3(-9.1, -2.0 - 0.1 / cos(a), -8), Vector3(-a, 0, 0))
	for i in 14:
		box(self, Vector3(1.8, 0.2, 0.45), "cellar", Vector3(-9.1, -(i + 1) * 4.0 / 14.0 + 0.1, -5.0 - (i + 0.5) * 6.0 / 14.0))
	# bada basement
	solid(Vector3(16.2, 0.2, 14.2), "cellar", Vector3(-2, -4.1, -5))
	for x in [-10.1, 6.1]:
		solid(Vector3(0.2, 3.8, 14.2), "cellar", Vector3(x, -2.1, -5))
	for z in [-12.1, 2.1]:
		solid(Vector3(16.2, 3.8, 0.2), "cellar", Vector3(-2, -2.1, z))
	for p in [Vector3(-6, -1.2, -7), Vector3(2, -1.2, -8), Vector3(0, -1.2, -1)]:
		bulb(p)
	solid(Vector3(1.2, 1.4, 0.2), "iron", Vector3(0, -2.6, 1.9), Vector3.ZERO, {"kind": "fusebox"})
	board("FUSE BOX - 3 fuse", Vector3(0, -1.6, 1.75), PI)
	board("Safe code\nPehla: %d" % code[0], Vector3(5.9, -2.0, -5), -PI / 2)
	wreck(Vector3(-4, -4, -1))
	# generator, drum, auzaar ki table
	solid(Vector3(1.6, 1.0, 0.9), "rust", Vector3(4.6, -3.5, 0.8))
	cyl(self, 0.2, 0.2, 0.8, "iron", Vector3(4.6, -2.6, 0.8))
	for x in [-9.2, -8.3, -8.8]:
		var z = 1.2 if x != -8.8 else 0.3
		solid(Vector3(0.7, 1.1, 0.7), "", Vector3(x, -3.45, z))
		cyl(self, 0.38, 0.38, 1.1, "rust", Vector3(x, -3.45, z))
	solid(Vector3(3, 0.9, 1), "wood", Vector3(2, -3.55, -11.3))
	for i in 6:
		box(self, Vector3(0.08, 0.05, 0.5), "iron", Vector3(0.8 + i * 0.45, -3.05, -11.3), Vector3(0, i, 0))
		cyl(self, 0.1, 0.1, 0.25, "brass", Vector3(0.8 + i * 0.45, -2.4, -11.9))

func wreck(at):
	var n = Node3D.new()
	n.position = at
	n.rotation.y = 0.4
	add_child(n)
	solid(Vector3(3.8, 1.2, 1.8), "", Vector3(0, 0.6, 0), Vector3.ZERO, {}, n)
	box(n, Vector3(3.8, 0.6, 1.7), "rust", Vector3(0, 0.55, 0), Vector3(0, 0, -0.07))
	box(n, Vector3(1.9, 0.65, 1.6), "rust", Vector3(-0.3, 1.15, 0), Vector3(0.05, 0, -0.07))
	box(n, Vector3(1.6, 0.4, 1.65), "iron", Vector3(-0.3, 1.17, 0))
	box(n, Vector3(1.2, 0.07, 1.6), "rust", Vector3(1.6, 1.3, 0), Vector3(0, 0, 0.7))
	for p in [Vector3(-1.2, 0.35, 0.95), Vector3(1.3, 0.35, 0.95), Vector3(-1.2, 0.35, -0.95)]:
		cyl(n, 0.36, 0.36, 0.25, "iron", p, Vector3(PI / 2, 0, 0))
	cyl(n, 0.36, 0.36, 0.25, "iron", Vector3(2.6, 0.13, -1.2))

func _items():
	super._items()
	for c in get_children():
		if c.has_meta("kind") and c.get_meta("kind") == "crate":
			c.position = Vector3(3.5, -3.55, -9)
			c.get_meta("fuse").position = Vector3(3.5, -3.8, -9)

# asli recording ho to wahi bajegi (mp3 ya ogg dono)
func real(id, fallback):
	for ext in ["mp3", "ogg"]:
		var path = "res://audio/sfx/%s.%s" % [id, ext]
		if ResourceLoader.exists(path):
			var s = load(path)
			if s == null:
				continue
			if id in ["drone", "wind", "car", "chase", "heart"]:
				s.loop = true
			return s
	return fallback

func creak_sound():
	var st = [0.0]
	var f = func(x):
		st[0] += (28.0 + 45.0 * sin(PI * x / 2.2) + 14.0 * randf()) / 11025.0
		var k = fmod(st[0], 1.0)
		var groan = exp(-k * 5.0) * (sin(TAU * k * 8.0) + 0.6 * sin(TAU * k * 19.0))
		return groan * 0.55 * sin(PI * x / 2.2) + sin(TAU * 55 * x) * exp(-abs(x - 2.05) * 18.0) * 0.8
	return synth(2.2, f)

func _audio():
	super._audio()
	sfx.creak.stream = real("door", creak_sound())
	for k in ["drone", "drawer", "sting", "chase", "heart", "shot", "scream", "woodstep", "stonestep"]:
		sfx[k].stream = real(k, sfx[k].stream)
	# clatter ki do files: claypot aur metalfalling
	sfx.clatter.stream = real("claypot", real("metalfalling", sfx.clatter.stream))
	g.sound.stream = real("daadistep", g.sound.stream)
	sfx.drone.play()

func play(k):
	if k == "step":
		var pos = player.position
		k = "stonestep" if pos.y < -3 or (pos.z > 4 and pos.x > -3) or (pos.x > 10 and pos.z > -4) else "woodstep"
		sfx[k].pitch_scale = randf_range(0.88, 1.12)
	if not sfx.has(k):
		return
	var from = CUT[k][0] if CUT.has(k) else 0.0
	sfx[k].play(from)
	if CUT.has(k):
		_cut(sfx[k], CUT[k][1])

# sound ko tay second ke baad rok deta hai
func _cut(p, secs):
	var tok = randi()
	cut_tok[p] = tok
	get_tree().create_timer(secs).timeout.connect(func():
		if cut_tok.get(p) == tok and p.playing:
			p.stop())

var cut_tok = {}

func _physics_process(delta):
	super._physics_process(delta)
	if over:
		return
	light_t -= delta
	if light_t <= 0:
		light_t = 0.3
		var lights = get_children().filter(func(n): return n is OmniLight3D)
		var at = cam.global_position
		lights.sort_custom(func(a, b): return a.position.distance_squared_to(at) < b.position.distance_squared_to(at))
		for i in lights.size():
			lights[i].visible = i < 6
	nudge -= delta
	if nudge <= 0 and grace <= 0 and state == "patrol":
		nudge = 30.0
		go(player.position)