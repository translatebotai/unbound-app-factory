extends "res://v2.gd"

var code = []
var dials = [0, 0, 0]
var safe: StaticBody3D
var master: RigidBody3D
var light_t = 0.0
var nudge = 25.0

func _ready():
	code = [randi_range(1, 9), randi() % 10, randi() % 10]
	super._ready()
	grace = 20.0
	Engine.physics_ticks_per_second = clampi(int(DisplayServer.screen_get_refresh_rate()), 60, 120)

func end_intro():
	super.end_intro()
	env.glow_enabled = false
	env.ambient_light_energy = 0.7

# ---------- TEXTURES ----------
func pattern(kind, a: Color, b: Color):
	var img = Image.create(128, 128, false, Image.FORMAT_RGB8)
	var n = FastNoiseLite.new()
	n.frequency = 0.05
	n.seed = randi()
	for y in 128:
		for x in 128:
			var v = n.get_noise_2d(x, y)
			var c = a
			if kind == "planks":
				c = a.lerp(b, sin(x * 0.4 + v * 8.0) * 0.5 + 0.5)
				if x % 32 < 2 or (y + (x / 32) * 37) % 128 < 2:
					c = Color(0.03, 0.02, 0.01)
			elif kind == "stone":
				var off = 32 if (y / 32) % 2 else 0
				c = a.lightened(max(v, 0.0) * 0.3)
				if n.get_noise_2d(x + 300, y) > 0.25:
					c = c.lerp(b, 0.6)
				if y % 32 < 3 or (x + off) % 64 < 3 or abs(n.get_noise_2d(x * 2, y * 2 + 700)) < 0.02:
					c = Color(0.05, 0.05, 0.04)
			elif kind == "tile":
				c = a if (x / 64 + y / 64) % 2 == 0 else b
				c = c.darkened(max(v, 0.0) * 0.4)
				if x % 64 < 2 or y % 64 < 2:
					c = Color(0.05, 0.04, 0.03)
			else:
				c = a if (x / 16) % 2 == 0 else b
				c = c.darkened(clamp(n.get_noise_2d(x * 0.5, y * 0.5) * 1.5, 0.0, 0.7))
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func skin(kind, a, b, rough = 0.85):
	return _mat(Color.WHITE, rough, 0.0, pattern(kind, a, b))

func _materials():
	super._materials()
	mats.brick = skin("stone", Color(0.3, 0.28, 0.24), Color(0.14, 0.2, 0.1))
	mats["cellar"] = skin("stone", Color(0.2, 0.2, 0.2), Color(0.1, 0.15, 0.08))
	mats["red"] = skin("wall", Color(0.35, 0.12, 0.12), Color(0.28, 0.09, 0.1))
	mats["green"] = skin("wall", Color(0.18, 0.28, 0.2), Color(0.13, 0.22, 0.16))
	mats["blue"] = skin("wall", Color(0.17, 0.22, 0.34), Color(0.13, 0.17, 0.27))
	mats["planks"] = skin("planks", Color(0.2, 0.1, 0.04), Color(0.42, 0.24, 0.1), 0.45)
	mats["darkplanks"] = skin("planks", Color(0.08, 0.04, 0.02), Color(0.2, 0.1, 0.05), 0.4)
	mats["redtile"] = skin("tile", Color(0.45, 0.14, 0.08), Color(0.65, 0.55, 0.38), 0.3)
	mats["greentile"] = skin("tile", Color(0.1, 0.3, 0.24), Color(0.5, 0.5, 0.42), 0.3)
	var img = Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y in 128:
		for x in 128:
			var d = Vector2(x - 64, y - 64)
			var r = d.length()
			var line = abs(fmod(d.angle() + PI, 0.4) - 0.2) * r < 0.8 or fmod(r + sin(d.angle() * 8.0) * 2.0, 12.0) < 0.8
			img.set_pixel(x, y, Color(0.8, 0.8, 0.8, 0.55 if line and r < 62 else 0.0))
	var web = _mat(Color.WHITE, 1.0)
	web.albedo_texture = ImageTexture.create_from_image(img)
	web.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	web.cull_mode = BaseMaterial3D.CULL_DISABLED
	mats["web"] = web

func mesh(parent, m, mat, pos, rot = Vector3.ZERO):
	var mi = super.mesh(parent, m, mat, pos, rot)
	mi.visibility_range_end = 45.0
	return mi

# ---------- HOUSE ----------
func board(text, pos, yaw):
	var l = Label3D.new()
	l.text = text
	l.position = pos
	l.rotation.y = yaw
	l.font_size = 48
	l.pixel_size = 0.005
	l.modulate = Color(1.0, 0.85, 0.5)
	add_child(l)
	return l

func overlay(x, z, w, d, y, mat):
	box(self, Vector3(w, 0.02, d), mat, Vector3(x, y + 0.012, z))

func pot(pos, has_fuse):
	var b = solid(Vector3(0.5, 0.6, 0.5), "", pos, Vector3.ZERO, {"kind": "matka", "fuse": null})
	ball(b, 0.27, "redtile", Vector3(0, -0.03, 0))
	cyl(b, 0.12, 0.16, 0.16, "redtile", Vector3(0, 0.24, 0))
	if has_fuse:
		b.set_meta("fuse", bijli(pos))

func _house():
	super._house()
	# har kamre ki alag deewar
	for c in get_children():
		if not c is StaticBody3D:
			continue
		for m in c.get_children():
			if m is MeshInstance3D and (m.material_override == mats.plaster or m.material_override == mats.brick or (c.position.y < -7 and m.material_override == mats.floor)):
				var p = c.position
				if p.y < -3:
					m.material_override = mats.cellar
				elif p.x > 10.3:
					m.material_override = mats.green if p.z < -4 else (mats.blue if p.z < 6 else mats.brick)
				elif p.y > 3.5:
					m.material_override = mats.blue
				elif p.z > 4 and p.x < -2:
					m.material_override = mats.red
	# har kamre ka alag farsh
	overlay(-6.5, 8, 7, 8, 0, "planks")
	overlay(0, 8, 6, 8, 0, "greentile")
	overlay(6.5, 8, 7, 8, 0, "redtile")
	overlay(-6.5, -8.5, 7, 7, 3.5, "darkplanks")
	overlay(17, -8, 14, 8, 0, "darkplanks")
	overlay(17, 1, 14, 10, 0, "greentile")
	overlay(17, 9, 14, 6, 0, "cellar")
	# side wing ke asli darwaze
	for z in [-4, 6]:
		for x in [16.125, 17.875]:
			solid(Vector3(0.25, 3.5, 0.2), "brick", Vector3(x, 1.75, z))
		solid(Vector3(1.5, 1.0, 0.2), "brick", Vector3(17, 3.0, z))
		door(Vector3(16.25, 0, z), 0.0)
	# jaale
	for p in [[-9.6, 3.0, 11.6, 1], [9.6, 3.0, 11.6, -1], [-9.6, 6.4, -11.6, -1], [23.6, 3.0, -11.6, 1], [23.6, 3.0, 11.6, -1], [-4.7, -5.5, -4.7, 1], [4.7, -5.5, -4.7, -1], [4.7, -5.5, 4.7, 1], [-4.7, -5.5, 4.7, -1]]:
		var q = QuadMesh.new()
		q.size = Vector2(1.6, 1.6)
		mesh(self, q, "web", Vector3(p[0], p[1], p[2]), Vector3(0, p[3] * PI / 4, 0))
	# tooti deewar aur malba
	for p in [Vector3(-4.97, -6.6, -2), Vector3(4.97, -6.9, 1), Vector3(-9.97, 1.6, -6), Vector3(23.93, 1.5, 3)]:
		for i in 7:
			box(self, Vector3(0.04, randf_range(0.2, 0.6), randf_range(0.2, 0.6)), "iron", p + Vector3(0, randf_range(-0.4, 0.4), randf_range(-0.5, 0.5)), Vector3(randf(), 0, 0))
			var floor_y = -8.0 if p.y < 0 else 0.0
			box(self, Vector3.ONE * randf_range(0.1, 0.25), "cellar", Vector3(p.x - sign(p.x) * randf_range(0.2, 0.6), floor_y + 0.1, p.z + randf_range(-0.7, 0.7)), Vector3(randf(), randf(), randf()))
	# basement ka saaman
	for p in [Vector3(-4.3, -7.4, 1), Vector3(-4.3, -7.4, 2.1), Vector3(4.3, -7.4, -3.5)]:
		solid(Vector3(0.8, 1.2, 0.8), "", p)
		cyl(self, 0.38, 0.38, 1.2, "darkplanks", p)
		for y in [-0.4, 0.4]:
			cyl(self, 0.4, 0.4, 0.08, "iron", p + Vector3(0, y, 0))
	for x in [-3.0, 0.0, 3.0]:
		box(self, Vector3(0.25, 0.25, 10), "darkplanks", Vector3(x, -5.15, 0))
	board("BASEMENT", Vector3(-9.72, 2.7, -8), PI / 2)
	board("UPAR JAANE KA RASTA", Vector3(0, -5.3, 4.7), PI)
	board("FUSE BOX - 3 fuse lagao", Vector3(0, -5.8, -4.65), 0.0)
	board("Safe code\nPehla: %d" % code[0], Vector3(-4.9, -6.3, -3.5), PI / 2)
	board("Doosra: %d" % code[1], Vector3(5, 2.0, 11.9), PI)
	board("Teesra: %d" % code[2], Vector3(-9.9, 4.8, -8), PI / 2)

# ---------- ITEMS ----------
func hide_item(it):
	it.visible = false
	it.collision_layer = 0

func show_item(it):
	it.visible = true
	it.collision_layer = 4

func bijli(pos):
	var b = item("fuse", "Fuse", pos)
	for c in b.get_children():
		if c is MeshInstance3D:
			c.queue_free()
	cyl(b, 0.05, 0.05, 0.22, "flame", Vector3.ZERO, Vector3(0, 0, PI / 2))
	hide_item(b)
	return b

func _items():
	drawer(Vector3(-9, 0, 11.4), item("study", "Study Key", Vector3.ZERO))
	drawer(Vector3(7, 0, 11.4), item("padkey", "Padlock Key", Vector3.ZERO))
	solid(Vector3(1.8, 0.8, 0.9), "wood", Vector3(-8, 3.9, -10.5))
	item("crowbar", "Crowbar", Vector3(-8.4, 4.4, -10.4))
	item("gun", "Tranquilizer Gun", Vector3(-7.6, 4.45, -10.4))
	# 1: safe (code)
	master = item("master", "Haveli Master Key", Vector3(22, 0.9, -10))
	hide_item(master)
	safe = solid(Vector3(0.7, 0.6, 0.7), "iron", Vector3(22, 1.1, -10))
	for i in 3:
		var d = solid(Vector3(0.06, 0.18, 0.16), "brass", Vector3(-0.39, 0, (i - 1) * 0.2), Vector3.ZERO, {"kind": "dial", "i": i}, safe)
		var l = board("0", Vector3.ZERO, -PI / 2)
		l.reparent(d, false)
		l.position.x = -0.04
		l.modulate = Color.BLACK
		d.set_meta("label", l)
	# 2: crate (crowbar)
	var crate = solid(Vector3(0.9, 0.9, 0.9), "planks", Vector3(-3.5, -7.55, -3), Vector3.ZERO, {"kind": "crate"})
	crate.set_meta("fuse", bijli(Vector3(-3.5, -7.8, -3)))
	# 3: matka todo (awaaz hogi)
	var lucky = randi() % 5
	var spots = [Vector3(4, 0.3, 11.2), Vector3(4.9, 0.3, 11.2), Vector3(12, 0.3, 11), Vector3(13, 0.3, 11), Vector3(14, 0.3, 11)]
	for i in 5:
		pot(spots[i], i == lucky)
	# 4: store ki table
	show_item(bijli(Vector3(22, 0.9, 10)))

func _nav():
	super._nav()
	granny.position = astar.get_point_position(9)

func do_act():
	if not hidden and focus:
		var kind = focus.get_meta("kind")
		if kind == "dial":
			var i = focus.get_meta("i")
			dials[i] = (dials[i] + 1) % 10
			focus.get_meta("label").text = str(dials[i])
			play("drawer")
			if dials == code:
				safe.queue_free()
				show_item(master)
				note("Safe khul gaya!")
			return
		if kind == "crate" and not holding("crowbar"):
			note("Ise todne ke liye Crowbar chahiye")
			return
		if kind == "crate" or kind == "matka":
			var it = focus.get_meta("fuse")
			if it:
				show_item(it)
			else:
				note("Khaali nikla...")
			play("clatter")
			hear(player.position)
			focus.queue_free()
			return
	super.do_act()

# ---------- SOUND ----------
func foot(freq, bright):
	var lp = [0.0]
	var f = func(x):
		lp[0] = lerpf(lp[0], randf_range(-1.0, 1.0), bright)
		var hit = exp(-x * 35.0) + 0.5 * exp(-abs(x - 0.09) * 60.0)
		return (lp[0] * 0.9 + sin(TAU * freq * x) * 0.5) * hit * 0.6
	return synth(0.22, f)

func _audio():
	super._audio()
	for k in [["woodstep", 95.0, 0.15], ["stonestep", 60.0, 0.55]]:
		var p = AudioStreamPlayer.new()
		p.stream = foot(k[1], k[2])
		add_child(p)
		sfx[k[0]] = p

func play(k):
	if k == "step":
		var pos = player.position
		k = "stonestep" if pos.y < -3 or (pos.z > 4 and pos.x > -3) or (pos.x > 10 and pos.z > -4) else "woodstep"
		sfx[k].pitch_scale = randf_range(0.88, 1.12)
	super.play(k)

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