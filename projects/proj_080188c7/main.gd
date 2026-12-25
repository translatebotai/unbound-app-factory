extends Node3D

var mats = {}
var player: CharacterBody3D
var cam: Camera3D
var hand: Node3D
var held: RigidBody3D
var granny: Node3D
var g = {}
var astar = AStar3D.new()
var path = []
var state = "patrol"
var target = Vector3.ZERO
var stun = 0.0
var day = 1
var darts = 3
var hidden = null
var over = false
var locks = {"planks": true, "padlock": true}
var move_id = -1
var look_id = -1
var move_origin = Vector2.ZERO
var move_vec = Vector2.ZERO
var ui = {}
var focus = null
var sfx = {}
var voices = {}
var sub_token = 0
var t = 0.0
var step_t = 0.0
var g_step = 0.0
var lamps = []

func _ready():
	get_tree().paused = false
	_materials()
	_world()
	_house()
	_player()
	_items()
	_granny()
	_nav()
	_hud()
	_audio()
	say("start")

# ---------- TEXTURES ----------
func _tex(kind):
	var img = Image.create(256, 256, false, Image.FORMAT_RGB8)
	var n = FastNoiseLite.new()
	n.frequency = 0.03
	for y in 256:
		for x in 256:
			var v = n.get_noise_2d(x, y)
			var c: Color
			if kind == "floor":
				var dark = (x / 128 + y / 128) % 2 == 0
				c = Color(0.07, 0.07, 0.08) if dark else Color(0.28, 0.25, 0.2)
				c = c.lightened(max(0.0, 0.25 - abs(n.get_noise_2d(x * 3, y)) * 3.0) * 0.5)
				if x % 128 < 2 or y % 128 < 2:
					c = Color(0.02, 0.02, 0.02)
			elif kind == "brick":
				var off = 32 if (y / 32) % 2 else 0
				c = Color(0.32, 0.13, 0.08).lightened(v * 0.2)
				if y % 32 < 3 or (x + off) % 64 < 3:
					c = Color(0.2, 0.18, 0.15)
			elif kind == "wood":
				var ring = sin(x * 0.18 + v * 9.0) * 0.5 + 0.5
				c = Color(0.16, 0.07, 0.03).lerp(Color(0.36, 0.18, 0.07), ring)
			else:
				c = Color(0.34, 0.31, 0.24).darkened(clamp(n.get_noise_2d(x * 0.5, y * 0.5), 0.0, 0.6))
				if abs(n.get_noise_2d(x * 2 + 500, y * 2)) < 0.02:
					c = Color(0.1, 0.08, 0.06)
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _mat(color, rough = 0.7, metal = 0.0, tex = null, glow = 0.0):
	var m = StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	if tex:
		m.albedo_texture = tex
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE * 0.5
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	return m

func _materials():
	var w = Color.WHITE
	mats = {"floor": _mat(w, 0.22, 0.1, _tex("floor")), "brick": _mat(w, 0.85, 0.0, _tex("brick")),
		"plaster": _mat(w, 0.85, 0.0, _tex("plaster")), "wood": _mat(w, 0.4, 0.0, _tex("wood")),
		"brass": _mat(Color(0.8, 0.6, 0.2), 0.3, 0.8), "iron": _mat(Color(0.08, 0.08, 0.09), 0.5, 0.7),
		"cloth": _mat(Color(0.3, 0.03, 0.03), 0.95), "white": _mat(Color(0.6, 0.57, 0.5), 0.9),
		"saree": _mat(Color(0.12, 0.1, 0.11), 1.0), "skin": _mat(Color(0.45, 0.43, 0.36), 0.8),
		"hair": _mat(Color(0.5, 0.5, 0.52), 0.9), "eye": _mat(Color(1, 0.05, 0.0), 0.5, 0.0, null, 5.0),
		"flame": _mat(Color(1, 0.6, 0.2), 0.5, 0.0, null, 3.0), "night": _mat(Color(0.05, 0.08, 0.2), 0.2, 0.0, null, 1.0),
		"moon": _mat(Color(0.85, 0.9, 1.0), 0.5, 0.0, null, 2.0)}

# ---------- BUILD HELPERS ----------
func mesh(parent, m, mat, pos, rot = Vector3.ZERO):
	var mi = MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mats[mat]
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi

func box(parent, size, mat, pos, rot = Vector3.ZERO):
	var m = BoxMesh.new()
	m.size = size
	return mesh(parent, m, mat, pos, rot)

func cyl(parent, top, bottom, h, mat, pos, rot = Vector3.ZERO):
	var m = CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = h
	m.radial_segments = 10
	return mesh(parent, m, mat, pos, rot)

func ball(parent, r, mat, pos):
	var m = SphereMesh.new()
	m.radius = r
	m.height = r * 2
	m.radial_segments = 12
	m.rings = 6
	return mesh(parent, m, mat, pos)

func col(body, size, pos = Vector3.ZERO):
	var c = CollisionShape3D.new()
	var s = BoxShape3D.new()
	s.size = size
	c.shape = s
	c.position = pos
	body.add_child(c)

func solid(size, mat, pos, rot = Vector3.ZERO, meta = {}, parent = null):
	var b = StaticBody3D.new()
	b.position = pos
	b.rotation = rot
	(parent if parent else self).add_child(b)
	col(b, size)
	if mat != "":
		box(b, size, mat, Vector3.ZERO)
	for k in meta:
		b.set_meta(k, meta[k])
	return b

# ---------- WORLD ----------
func _world():
	var e = Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.01, 0.01, 0.03)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.2, 0.18, 0.32)
	e.ambient_light_energy = 0.5
	e.fog_enabled = true
	e.fog_light_color = Color(0.07, 0.045, 0.08)
	e.fog_density = 0.035
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.glow_enabled = true
	var w = WorldEnvironment.new()
	w.environment = e
	add_child(w)

func lantern(pos):
	box(self, Vector3(0.3, 0.05, 0.3), "iron", pos + Vector3(0, 0.22, 0))
	box(self, Vector3(0.3, 0.05, 0.3), "iron", pos - Vector3(0, 0.22, 0))
	for x in [-0.13, 0.13]:
		for z in [-0.13, 0.13]:
			box(self, Vector3(0.025, 0.44, 0.025), "iron", pos + Vector3(x, 0, z))
	ball(self, 0.08, "flame", pos)
	var l = OmniLight3D.new()
	l.position = pos
	l.light_color = Color(1.0, 0.65, 0.3)
	l.omni_range = 9.0
	l.omni_attenuation = 1.6
	l.light_energy = 2.0
	l.shadow_enabled = false
	add_child(l)
	lamps.append(l)

func window(pos, yaw):
	var n = Node3D.new()
	n.position = pos
	n.rotation.y = yaw
	add_child(n)
	box(n, Vector3(1.8, 1.4, 0.04), "night", Vector3.ZERO)
	ball(n, 0.16, "moon", Vector3(0.45, 0.35, 0))
	box(n, Vector3(0.09, 1.0, 0.03), "iron", Vector3(-0.4, -0.2, 0.04))
	for i in 4:
		box(n, Vector3(0.05, 0.5, 0.03), "iron", Vector3(-0.4 + (0.17 if i % 2 else -0.17), -0.1 + i * 0.17, 0.04), Vector3(0, 0, -0.8 if i % 2 else 0.8))
	for x in [-0.9, 0.0, 0.9]:
		box(n, Vector3(0.08, 1.5, 0.1), "wood", Vector3(x, 0, 0.06))
	for y in [-0.72, 0.72]:
		box(n, Vector3(1.9, 0.08, 0.12), "wood", Vector3(0, y, 0.06))

func door(hinge, yaw, locked = false):
	var p = Node3D.new()
	p.position = hinge
	p.rotation.y = yaw
	add_child(p)
	var b = solid(Vector3(1.5, 2.4, 0.1), "wood", Vector3(0.75, 1.2, 0), Vector3.ZERO, {"kind": "door", "locked": locked, "open": false, "yaw": yaw}, p)
	for x in [-0.33, 0.33]:
		for y in [-0.55, 0.55]:
			for z in [-0.06, 0.06]:
				box(b, Vector3(0.48, 0.85, 0.03), "wood", Vector3(x, y, z))
	for z in [-0.11, 0.11]:
		ball(b, 0.06, "brass", Vector3(0.6, -0.1, z))
		box(b, Vector3(0.03, 0.08, 0.02), "iron", Vector3(0.6, -0.26, z * 0.6))
	for x in [-0.05, 1.55]:
		box(p, Vector3(0.1, 2.5, 0.22), "wood", Vector3(x, 1.25, 0))
	box(p, Vector3(1.7, 0.1, 0.22), "wood", Vector3(0.75, 2.47, 0))
	return b

func _house():
	solid(Vector3(20, 0.2, 24), "floor", Vector3(0, -0.1, 0))
	solid(Vector3(20, 0.2, 24), "wood", Vector3(0, 7.1, 0))
	for s in [-1, 1]:
		solid(Vector3(0.3, 7, 24), "brick", Vector3(s * 10.15, 3.5, 0))
		solid(Vector3(20, 7, 0.3), "plaster", Vector3(0, 3.5, s * 12.15))
		box(self, Vector3(0.05, 0.25, 24), "wood", Vector3(s * 9.98, 0.12, 0))
		box(self, Vector3(20, 0.25, 0.05), "wood", Vector3(0, 0.12, s * 11.98))
		box(self, Vector3(0.12, 0.15, 24), "wood", Vector3(s * 9.95, 6.9, 0))
	for z in range(-10, 12, 4):
		box(self, Vector3(20, 0.25, 0.25), "wood", Vector3(0, 6.85, z))
	# bedroom, corridor, kitchen
	for x in [-3, 3]:
		solid(Vector3(0.2, 3.5, 1.25), "plaster", Vector3(x, 1.75, 4.625))
		solid(Vector3(0.2, 3.5, 5.25), "plaster", Vector3(x, 1.75, 9.375))
		solid(Vector3(0.2, 1.0, 1.5), "plaster", Vector3(x, 3.0, 6))
		door(Vector3(x, 0, 5.25), -PI / 2)
	for x in [-5.75, 5.75]:
		solid(Vector3(8.5, 3.5, 0.2), "brick", Vector3(x, 1.75, 4))
	solid(Vector3(20, 0.2, 8), "wood", Vector3(0, 3.6, 8))
	# upper floor, study, stairs
	solid(Vector3(20, 0.2, 7), "floor", Vector3(0, 3.4, -8.5))
	var a = atan2(3.5, 6.0)
	solid(Vector3(2.5, 0.2, 6.95), "", Vector3(7.25, 1.75 - 0.1 / cos(a), -2), Vector3(a, 0, 0))
	for i in 14:
		box(self, Vector3(2.5, 0.25, 0.45), "wood", Vector3(7.25, i * 0.25 + 0.05, 0.8 - i * 0.43))
		for x in [6.0, 8.5]:
			cyl(self, 0.04, 0.07, 0.9, "wood", Vector3(x, i * 0.25 + 0.6, 0.8 - i * 0.43))
	for x in [6.0, 8.5]:
		solid(Vector3(0.08, 0.9, 6.95), "", Vector3(x, 2.2, -2), Vector3(a, 0, 0))
		box(self, Vector3(0.14, 0.1, 6.95), "wood", Vector3(x, 2.8, -2), Vector3(a, 0, 0))
	for r in [[-3.0, 6.0], [8.5, 10.0]]:
		var mid = (r[0] + r[1]) / 2.0
		solid(Vector3(r[1] - r[0], 1.0, 0.1), "", Vector3(mid, 4.0, -5))
		box(self, Vector3(r[1] - r[0], 0.1, 0.16), "wood", Vector3(mid, 4.5, -5))
		var x = r[0] + 0.2
		while x < r[1]:
			cyl(self, 0.04, 0.07, 1.0, "wood", Vector3(x, 4.0, -5))
			x += 0.45
	solid(Vector3(7, 3.5, 0.2), "plaster", Vector3(-6.5, 5.25, -5))
	solid(Vector3(0.2, 3.5, 2.75), "plaster", Vector3(-3, 5.25, -10.625))
	solid(Vector3(0.2, 3.5, 2.75), "plaster", Vector3(-3, 5.25, -6.375))
	solid(Vector3(0.2, 1.0, 1.5), "plaster", Vector3(-3, 6.5, -8.5))
	g.study = door(Vector3(-3, 3.5, -9.25), -PI / 2, true)
	for p in [Vector3(-6, 2.4, 11.7), Vector3(6, 2.4, 11.7), Vector3(0, 2.6, 4.3), Vector3(-9.6, 3, -1), Vector3(9.6, 3, 3), Vector3(2, 5.6, -11.6), Vector3(-9.6, 5.6, -8)]:
		lantern(p)
	window(Vector3(-9.95, 1.8, 8), PI / 2)
	window(Vector3(9.95, 1.8, 10), -PI / 2)
	window(Vector3(-9.95, 3.5, -2), PI / 2)
	window(Vector3(-4, 5.3, -11.95), 0.0)
	window(Vector3(6, 5.3, -11.95), 0.0)
	# bed (hide underneath)
	var bed = solid(Vector3(2.0, 0.3, 2.6), "wood", Vector3(-7.5, 0.75, 10.4), Vector3.ZERO, {"kind": "hide", "spot": Vector3(-7.5, -1.25, 10.4), "exit": Vector3(-5.6, 0.05, 10.0)})
	box(bed, Vector3(1.85, 0.22, 2.45), "white", Vector3(0, 0.25, 0))
	box(bed, Vector3(1.9, 0.08, 1.6), "cloth", Vector3(0, 0.39, -0.4))
	box(bed, Vector3(1.2, 0.18, 0.45), "white", Vector3(0, 0.44, 0.9))
	for x in [-0.95, 0.95]:
		for z in [-1.25, 1.25]:
			cyl(bed, 0.06, 0.1, 2.2, "wood", Vector3(x, 0.35, z))
			ball(bed, 0.11, "brass", Vector3(x, 1.5, z))
	# wardrobe
	var wd = solid(Vector3(1.6, 2.4, 0.8), "", Vector3(-4.2, 1.2, 11.5), Vector3.ZERO, {"kind": "hide", "spot": Vector3(-4.2, 0.0, 11.5), "exit": Vector3(-4.2, 0.05, 10.0)})
	box(wd, Vector3(1.6, 2.4, 0.08), "wood", Vector3(0, 0, 0.38))
	for x in [-0.78, 0.78]:
		box(wd, Vector3(0.08, 2.4, 0.8), "wood", Vector3(x, 0, 0))
	box(wd, Vector3(1.75, 0.15, 0.95), "wood", Vector3(0, 1.25, 0))
	var leaves = []
	for s in [-1, 1]:
		var h = Node3D.new()
		h.position = Vector3(s * 0.78, 0, -0.4)
		wd.add_child(h)
		box(h, Vector3(0.76, 2.35, 0.06), "wood", Vector3(-s * 0.39, 0, 0))
		box(h, Vector3(0.52, 1.9, 0.03), "wood", Vector3(-s * 0.39, 0, -0.04))
		ball(h, 0.04, "brass", Vector3(-s * 0.68, 0, -0.08))
		leaves.append(h)
	wd.set_meta("leaves", leaves)
	# kitchen
	solid(Vector3(1.0, 0.9, 3.0), "brick", Vector3(9.4, 0.45, 8))
	for y in [1.7, 2.4]:
		box(self, Vector3(0.45, 0.06, 3.0), "wood", Vector3(9.75, y, 8))
		for i in 5:
			ball(self, 0.18, "brass", Vector3(9.7, y + 0.2, 6.8 + i * 0.6))
			cyl(self, 0.08, 0.08, 0.1, "brass", Vector3(9.7, y + 0.4, 6.8 + i * 0.6))
	# pillars
	for x in [-5, 3]:
		solid(Vector3(0.5, 7, 0.5), "plaster", Vector3(x, 3.5, -1))
	# main gate
	var gate = solid(Vector3(2.6, 3.0, 0.2), "wood", Vector3(0, 1.5, 11.9), Vector3.ZERO, {"kind": "gate"})
	for y in [-1.0, 0.0, 1.0]:
		box(gate, Vector3(2.6, 0.1, 0.05), "iron", Vector3(0, y, -0.13))
	var planks = Node3D.new()
	gate.add_child(planks)
	for i in 3:
		box(planks, Vector3(2.9, 0.22, 0.08), "wood", Vector3(0, -0.6 + i * 0.6, -0.2), Vector3(0, 0, 0.18 - i * 0.18))
	g.planks = planks
	g.padlock = box(gate, Vector3(0.25, 0.3, 0.12), "brass", Vector3(0.5, -0.1, -0.3))

# ---------- PLAYER & ITEMS ----------
func _player():
	player = CharacterBody3D.new()
	player.position = Vector3(-6, 0.05, 8)
	player.collision_layer = 2
	player.collision_mask = 1
	add_child(player)
	var c = CollisionShape3D.new()
	var s = CapsuleShape3D.new()
	s.radius = 0.35
	s.height = 1.7
	c.shape = s
	c.position.y = 0.85
	player.add_child(c)
	g.pcol = c
	cam = Camera3D.new()
	cam.position.y = 1.6
	cam.fov = 72
	player.add_child(cam)
	var f = SpotLight3D.new()
	f.light_color = Color(1.0, 0.93, 0.78)
	f.light_energy = 3.0
	f.spot_range = 16.0
	f.spot_angle = 32.0
	f.shadow_enabled = true
	f.shadow_bias = 0.05
	f.shadow_normal_bias = 2.0
	f.position = Vector3(-0.2, -0.15, 0)
	cam.add_child(f)
	hand = Node3D.new()
	hand.position = Vector3(0.3, -0.28, -0.6)
	cam.add_child(hand)

func item(id, title, pos):
	var b = RigidBody3D.new()
	b.position = pos
	b.freeze = true
	b.collision_layer = 4
	b.collision_mask = 1
	b.set_meta("kind", "item")
	b.set_meta("id", id)
	b.set_meta("title", title)
	col(b, Vector3(0.4, 0.15, 0.4))
	if id == "crowbar":
		cyl(b, 0.025, 0.025, 0.6, "iron", Vector3.ZERO, Vector3(PI / 2, 0, 0))
		box(b, Vector3(0.05, 0.14, 0.05), "iron", Vector3(0, 0.06, -0.3))
	elif id == "gun":
		cyl(b, 0.035, 0.035, 0.45, "iron", Vector3(0, 0.03, -0.1), Vector3(PI / 2, 0, 0))
		box(b, Vector3(0.07, 0.09, 0.25), "wood", Vector3(0, -0.02, 0.1))
		box(b, Vector3(0.06, 0.16, 0.07), "wood", Vector3(0, -0.1, 0.18), Vector3(-0.3, 0, 0))
	else:
		var ring = TorusMesh.new()
		ring.inner_radius = 0.04
		ring.outer_radius = 0.07
		mesh(b, ring, "brass", Vector3(0, 0, 0.1))
		box(b, Vector3(0.025, 0.025, 0.18), "brass", Vector3(0, 0, -0.05))
		box(b, Vector3(0.07, 0.025, 0.035), "brass", Vector3(0.03, 0, -0.12))
	b.body_entered.connect(func(_x): clatter(b))
	b.contact_monitor = true
	b.max_contacts_reported = 1
	add_child(b)
	return b

func drawer(pos, content):
	solid(Vector3(0.9, 0.7, 0.6), "wood", pos + Vector3(0, 0.35, 0))
	var d = solid(Vector3(0.7, 0.22, 0.1), "wood", pos + Vector3(0, 0.5, -0.36), Vector3.ZERO, {"kind": "drawer", "item": content})
	ball(d, 0.04, "brass", Vector3(0, 0, -0.08))
	box(d, Vector3(0.66, 0.03, 0.4), "wood", Vector3(0, -0.1, 0.22))
	content.visible = false
	content.collision_layer = 0
	content.position = pos + Vector3(0, 0.48, -0.25)

func _items():
	drawer(Vector3(-9, 0, 11.4), item("study", "Study Key", Vector3.ZERO))
	drawer(Vector3(7, 0, 11.4), item("padkey", "Padlock Key", Vector3.ZERO))
	solid(Vector3(1.8, 0.8, 0.9), "wood", Vector3(-8, 3.9, -10.5))
	item("crowbar", "Crowbar", Vector3(-8.4, 4.4, -10.4))
	item("gun", "Tranquilizer Gun", Vector3(-7.6, 4.45, -10.4))
	solid(Vector3(0.8, 0.8, 0.8), "wood", Vector3(9, 3.9, -11))
	item("master", "Haveli Master Key", Vector3(9, 4.4, -11))

func clatter(b):
	if b == held or not b.has_meta("dropped"):
		return
	b.remove_meta("dropped")
	play("clatter")
	hear(b.global_position)

# ---------- DAADI ----------
func pivot(parent, pos):
	var n = Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n

func _granny():
	granny = Node3D.new()
	add_child(granny)
	var spine = pivot(granny, Vector3(0, 0.85, 0))
	spine.rotation.x = 0.45
	g.spine = spine
	cyl(spine, 0.19, 0.25, 0.65, "saree", Vector3(0, 0.32, 0))
	ball(spine, 0.22, "saree", Vector3(0, 0.5, -0.12))
	box(spine, Vector3(0.12, 0.8, 0.04), "cloth", Vector3(0.03, 0.3, 0.23), Vector3(0, 0, 0.6))
	cyl(granny, 0.24, 0.36, 0.4, "saree", Vector3(0, 0.82, 0))
	cyl(granny, 0.33, 0.45, 0.35, "saree", Vector3(0, 0.5, 0))
	var head = pivot(spine, Vector3(0, 0.82, 0.1))
	head.rotation.x = -0.4
	g.head = head
	ball(head, 0.17, "skin", Vector3.ZERO)
	ball(head, 0.09, "skin", Vector3(0, -0.12, 0.08))
	box(head, Vector3(0.1, 0.035, 0.04), "saree", Vector3(0, -0.09, 0.16))
	cyl(head, 0.01, 0.035, 0.11, "skin", Vector3(0, -0.01, 0.18), Vector3(0.4, 0, 0))
	for x in [-0.065, 0.065]:
		ball(head, 0.045, "saree", Vector3(x, 0.035, 0.135))
		ball(head, 0.024, "eye", Vector3(x, 0.035, 0.172))
	for i in 16:
		var a = lerp(1.0, TAU - 1.0, i / 15.0)
		cyl(head, 0.012, 0.004, 0.42, "hair", Vector3(sin(a) * 0.17, -0.1, cos(a) * 0.17), Vector3(-cos(a) * 0.2, 0, sin(a) * 0.2))
	g.arms = []
	g.legs = []
	for s in [-1, 1]:
		var up = pivot(spine, Vector3(s * 0.27, 0.56, 0))
		cyl(up, 0.07, 0.05, 0.38, "saree", Vector3(0, -0.19, 0))
		var low = pivot(up, Vector3(0, -0.38, 0))
		low.rotation.x = -0.7
		cyl(low, 0.045, 0.03, 0.36, "skin", Vector3(0, -0.18, 0))
		ball(low, 0.055, "skin", Vector3(0, -0.38, 0))
		for i in 3:
			cyl(low, 0.014, 0.001, 0.15, "iron", Vector3((i - 1) * 0.035, -0.48, 0.02), Vector3(-0.3, 0, 0))
		if s == -1:
			cyl(low, 0.025, 0.03, 1.0, "wood", Vector3(0, -0.38, 0.35), Vector3(PI / 2, 0, 0))
			box(low, Vector3(0.05, 0.22, 0.14), "iron", Vector3(0, -0.38, 0.85))
		g.arms.append(up)
		var leg = pivot(granny, Vector3(s * 0.14, 0.65, 0))
		cyl(leg, 0.07, 0.05, 0.62, "skin", Vector3(0, -0.31, 0))
		box(leg, Vector3(0.12, 0.07, 0.24), "skin", Vector3(0, -0.62, 0.07))
		g.legs.append(leg)
	var sp = AudioStreamPlayer3D.new()
	sp.max_distance = 18.0
	sp.unit_size = 4.0
	granny.add_child(sp)
	g.sound = sp
	granny.position = Vector3(0, 0, -2)

func _nav():
	var p = [Vector3(-6,0,8), Vector3(-4,0,6), Vector3(-2,0,6), Vector3(0,0,6), Vector3(2,0,6), Vector3(4,0,6), Vector3(6,0,8),
		Vector3(0,0,2), Vector3(0,0,-3), Vector3(-7,0,-3), Vector3(7.25,0,2.2), Vector3(7.25,3.5,-5.8),
		Vector3(3,3.5,-7), Vector3(-2,3.5,-8.5), Vector3(-4,3.5,-8.5), Vector3(-7,3.5,-8.5)]
	for i in p.size():
		astar.add_point(i, p[i])
	for c in [[0,1],[1,2],[2,3],[3,4],[4,5],[5,6],[3,7],[7,8],[8,9],[7,10],[10,11],[11,12],[12,13],[13,14],[14,15]]:
		astar.connect_points(c[0], c[1])
	astar.set_point_disabled(14, true)

func go(dest):
	var ids = astar.get_id_path(astar.get_closest_point(granny.position), astar.get_closest_point(dest))
	path = []
	for i in ids:
		path.append(astar.get_point_position(i))

func hear(pos):
	if stun <= 0 and state != "chase":
		state = "investigate"
		target = pos
		go(pos)

func sees():
	if hidden or abs(player.position.y - granny.position.y) > 1.2:
		return false
	var to = player.position - granny.position
	var d = to.length()
	var facing = granny.global_transform.basis.z.dot(to.normalized()) > 0.3
	if d > 11.0 or (d > 2.5 and not facing):
		return false
	var q = PhysicsRayQueryParameters3D.create(granny.position + Vector3(0, 1.4, 0), cam.global_position, 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func _granny_step(delta):
	if stun > 0:
		stun -= delta
		if stun <= 0:
			granny.visible = true
			granny.position = astar.get_point_position(9)
			path = []
			state = "patrol"
		return
	var seen = sees()
	if seen:
		if state != "chase":
			state = "chase"
			play("sting")
			sfx.chase.play()
			sfx.heart.play()
			say("iseeyou")
		target = player.position
	elif state == "chase":
		state = "investigate"
		sfx.chase.stop()
		sfx.heart.stop()
		go(target)
		if hidden:
			say("hiding")
	var goal = granny.position
	if seen:
		goal = player.position
		path = []
	elif path.size() > 0:
		goal = path[0]
		if granny.position.distance_to(goal) < 0.15:
			path.pop_front()
	else:
		state = "patrol"
		var i = randi() % 16
		if not astar.is_point_disabled(i):
			go(astar.get_point_position(i))
	var speed = 2.9 if state == "chase" else 1.4
	var before = granny.position
	granny.position = granny.position.move_toward(goal, speed * delta)
	var d = granny.position - before
	if Vector2(d.x, d.z).length() > 0.001:
		granny.rotation.y = lerp_angle(granny.rotation.y, atan2(d.x, d.z), delta * 6.0)
	for door_body in [g.study] + get_tree().get_nodes_in_group("doors"):
		if not door_body.get_meta("open") and not door_body.get_meta("locked") and granny.position.distance_to(door_body.global_position - Vector3(0, 1.2, 0)) < 1.2:
			swing(door_body)
	var w = sin(t * speed * 3.5)
	g.legs[0].rotation.x = w * 0.5
	g.legs[1].rotation.x = -w * 0.25
	g.arms[0].rotation.x = -0.5 - w * 0.2
	g.arms[1].rotation.x = -w * 0.5 - (1.1 if state == "chase" else 0.0)
	g.spine.rotation.z = w * 0.07
	g.spine.position.y = 0.85 - max(0.0, w) * 0.09
	var look = 0.0
	if state == "investigate":
		var v = granny.to_local(target)
		look = clamp(atan2(v.x, v.z), -1.2, 1.2)
	g.head.rotation.y = lerp(g.head.rotation.y, look, delta * 4.0)
	g_step -= delta
	if g_step <= 0:
		g_step = 1.4 / speed
		g.sound.play()
	if not hidden and granny.position.distance_to(player.position) < 1.1:
		jumpscare()

func jumpscare():
	over = true
	sfx.chase.stop()
	sfx.heart.stop()
	play("scream")
	say("caught")
	var f = -cam.global_transform.basis.z
	f.y = 0
	f = f.normalized()
	granny.position = player.position + f * 0.85
	granny.rotation.y = atan2(-f.x, -f.z)
	cam.rotation.x = -0.1
	ui.flash.color = Color(0.5, 0, 0, 0.35)
	var tw = create_tween()
	tw.tween_property(cam, "fov", 38.0, 0.25)
	tw.parallel().tween_property(g.arms[0], "rotation:x", -2.8, 0.3)
	tw.tween_property(g.arms[0], "rotation:x", -0.4, 0.15)
	tw.tween_interval(0.8)
	tw.tween_callback(next_day)

func next_day():
	day += 1
	if day > 5:
		finish("GAME OVER\nHaveli ne tumhe nigal liya.")
		return
	player.position = Vector3(-6, 0.05, 8)
	granny.position = astar.get_point_position(9)
	path = []
	state = "patrol"
	cam.fov = 72
	ui.flash.color = Color(0, 0, 0, 0)
	over = false

func finish(msg):
	over = true
	sfx.chase.stop()
	sfx.heart.stop()
	ui.flash.color = Color(0, 0, 0, 0.9)
	ui.end.text = msg + "\n\nTap to restart"

# ---------- HUD ----------
func label(layer, size, a_x, a_y, w, h, text = ""):
	var l = Label.new()
	l.anchor_left = a_x
	l.anchor_right = a_x
	l.anchor_top = a_y
	l.anchor_bottom = a_y
	l.offset_left = -w / 2.0
	l.offset_right = w / 2.0
	l.offset_top = -h / 2.0
	l.offset_bottom = h / 2.0
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	l.text = text
	layer.add_child(l)
	return l

func button(layer, a_x, a_y):
	var l = label(layer, 30, a_x, a_y, 170, 90)
	var s = StyleBoxFlat.new()
	s.bg_color = Color(0.3, 0.08, 0.05, 0.75)
	s.set_corner_radius_all(24)
	l.add_theme_stylebox_override("normal", s)
	l.visible = false
	return l

func _hud():
	var c = CanvasLayer.new()
	c.layer = 10
	c.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(c)
	var area = Control.new()
	area.anchor_left = 0.45
	area.anchor_right = 1.0
	area.anchor_bottom = 1.0
	area.mouse_filter = Control.MOUSE_FILTER_PASS
	c.add_child(area)
	ui.look = area
	ui.flash = ColorRect.new()
	ui.flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.flash.color = Color(0, 0, 0, 0)
	ui.flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(ui.flash)
	label(c, 30, 0.5, 0.5, 30, 30, "+")
	ui.info = label(c, 24, 0.5, 0.05, 900, 40)
	ui.sub = label(c, 32, 0.5, 0.9, 1000, 60)
	ui.end = label(c, 44, 0.5, 0.45, 900, 300)
	ui.act = button(c, 0.86, 0.7)
	ui.drop = button(c, 0.86, 0.53)
	ui.shoot = button(c, 0.68, 0.76)
	ui.drop.text = "Drop"
	ui.shoot.text = "Shoot"
	for n in get_children():
		if n is Node3D:
			for child in n.get_children():
				if child.has_meta("kind") and child.get_meta("kind") == "door":
					child.add_to_group("doors")

func _input(e):
	if e is InputEventScreenTouch:
		if not e.pressed:
			if e.index == move_id:
				move_id = -1
				move_vec = Vector2.ZERO
			if e.index == look_id:
				look_id = -1
			return
		if over:
			if ui.end.text != "":
				get_tree().reload_current_scene()
			return
		for k in ["act", "drop", "shoot"]:
			if ui[k].visible and ui[k].get_global_rect().has_point(e.position):
				call("do_" + k)
				return
		if ui.look.get_global_rect().has_point(e.position):
			look_id = e.index
		else:
			move_id = e.index
			move_origin = e.position
	elif e is InputEventScreenDrag:
		if e.index == move_id:
			move_vec = ((e.position - move_origin) / 90.0).limit_length(1.0)
		elif e.index == look_id and not over:
			player.rotation.y -= e.relative.x * 0.005
			cam.rotation.x = clamp(cam.rotation.x - e.relative.y * 0.004, -1.3, 1.3)

# ---------- ACTIONS ----------
func holding(id):
	return held != null and held.get_meta("id") == id

func swing(b):
	var open = not b.get_meta("open")
	b.set_meta("open", open)
	play("creak")
	var yaw = b.get_meta("yaw")
	create_tween().tween_property(b.get_parent(), "rotation:y", yaw + (PI / 2 if open else 0.0), 0.7).set_trans(Tween.TRANS_SINE)

func wardrobe_doors(b):
	if not b.has_meta("leaves"):
		return
	play("creak")
	var l = b.get_meta("leaves")
	for i in 2:
		var tw = create_tween()
		tw.tween_property(l[i], "rotation:y", 1.7 if i == 0 else -1.7, 0.3)
		tw.tween_interval(0.2)
		tw.tween_property(l[i], "rotation:y", 0.0, 0.3)

func do_act():
	if hidden:
		wardrobe_doors(hidden)
		player.position = hidden.get_meta("exit")
		g.pcol.disabled = false
		hidden = null
		return
	if focus == null:
		return
	match focus.get_meta("kind"):
		"item":
			if held:
				do_drop()
			held = focus
			held.freeze = true
			held.collision_layer = 0
			held.collision_mask = 0
			held.reparent(hand, false)
			held.transform = Transform3D.IDENTITY
		"door":
			if focus.get_meta("locked"):
				if holding("study"):
					focus.set_meta("locked", false)
					astar.set_point_disabled(14, false)
					swing(focus)
				else:
					note("Study Key chahiye")
			else:
				swing(focus)
		"drawer":
			var it = focus.get_meta("item")
			focus.remove_meta("kind")
			play("drawer")
			it.visible = true
			create_tween().tween_property(focus, "position:z", focus.position.z - 0.35, 0.5)
			var tw = create_tween()
			tw.tween_property(it, "position:z", it.position.z - 0.35, 0.5)
			tw.tween_callback(func(): it.collision_layer = 4)
		"hide":
			hidden = focus
			wardrobe_doors(hidden)
			g.pcol.disabled = true
			player.position = hidden.get_meta("spot")
		"gate":
			if locks.planks and holding("crowbar"):
				locks.planks = false
				g.planks.queue_free()
				play("clatter")
				hear(player.position)
			elif locks.padlock and holding("padkey"):
				locks.padlock = false
				g.padlock.queue_free()
				play("drawer")
			elif not locks.planks and not locks.padlock and holding("master"):
				finish("AZAADI!\nDin %d mein haveli se bach nikle." % day)
			else:
				note("Chahiye: Crowbar, phir Padlock Key, phir Master Key")

func do_drop():
	if held == null:
		return
	var b = held
	held = null
	b.reparent(self)
	b.global_position = cam.global_position - cam.global_transform.basis.z * 0.4
	b.collision_layer = 4
	b.collision_mask = 1
	b.set_meta("dropped", true)
	b.freeze = false
	b.linear_velocity = -cam.global_transform.basis.z * 2.0

func do_shoot():
	if not holding("gun") or darts <= 0:
		return
	darts -= 1
	play("shot")
	var to = granny.position + Vector3(0, 1.1, 0) - cam.global_position
	var q = PhysicsRayQueryParameters3D.create(cam.global_position, cam.global_position + to, 1)
	var clear = get_world_3d().direct_space_state.intersect_ray(q).is_empty()
	if stun <= 0 and clear and to.length() < 14.0 and (-cam.global_transform.basis.z).dot(to.normalized()) > 0.96:
		stun = 35.0
		sfx.chase.stop()
		sfx.heart.stop()
		var smoke = CPUParticles3D.new()
		smoke.mesh = SphereMesh.new()
		smoke.mesh.radius = 0.15
		smoke.mesh.height = 0.3
		smoke.material_override = mats.saree
		smoke.one_shot = true
		smoke.amount = 30
		smoke.explosiveness = 0.9
		smoke.direction = Vector3.UP
		smoke.gravity = Vector3(0, 0.5, 0)
		smoke.initial_velocity_max = 2.0
		smoke.position = granny.position + Vector3(0, 0.8, 0)
		add_child(smoke)
		get_tree().create_timer(2.0).timeout.connect(smoke.queue_free)
		granny.visible = false
	else:
		hear(player.position)

func note(text):
	sub_token += 1
	var mine = sub_token
	ui.sub.text = text
	ui.sub.modulate.a = 1.0
	await get_tree().create_timer(2.8).timeout
	if mine == sub_token:
		create_tween().tween_property(ui.sub, "modulate:a", 0.0, 0.3)

func say(id):
	var file = "res://audio/voice/%s.ogg" % id
	if FileAccess.file_exists("res://audio/tts_manifest.json"):
		var data = JSON.parse_string(FileAccess.get_file_as_string("res://audio/tts_manifest.json"))
		if data is Dictionary and data.has(file):
			note(data[file].text)
	if ResourceLoader.exists(file):
		var p = AudioStreamPlayer.new()
		add_child(p)
		p.stream = load(file)
		p.finished.connect(p.queue_free)
		p.play()

# ---------- SYNTH AUDIO (16-bit PCM) ----------
func synth(dur, f, loop = false):
	var rate = 11025
	var n = int(rate * dur)
	var data = PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var v = int(clamp(f.call(float(i) / rate), -1.0, 1.0) * 32000.0) & 0xFFFF
		data[i * 2] = v & 0xFF
		data[i * 2 + 1] = v >> 8
	var w = AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = n
	return w

func _audio():
	var list = {}
	list["drone"] = synth(4.0, func(x): return (sin(TAU * 55 * x) + sin(TAU * 58.25 * x) + 0.5 * sin(TAU * 110.5 * x) * sin(TAU * 0.25 * x)) * 0.12, true)
	list["step"] = synth(0.12, func(x): return (sin(TAU * 90 * x) + randf() - 0.5) * exp(-x * 40) * 0.5)
	list["creak"] = synth(0.7, func(x): return sign(sin(TAU * (140 * x + 60 * x * x))) * (0.5 + 0.5 * sin(TAU * 23 * x)) * 0.15 * sin(PI * x / 0.7))
	list["drawer"] = synth(0.4, func(x): return (randf() - 0.5) * 0.4 * sin(PI * x / 0.4))
	list["sting"] = synth(1.4, func(x): return (sin(TAU * 440 * x) + sin(TAU * 466 * x) + sin(TAU * 622 * x)) * exp(-x * 2.5) * 0.33)
	list["chase"] = synth(2.0, func(x): return sign(sin(TAU * (110 if fmod(x, 0.5) < 0.25 else 117) * x)) * exp(-fmod(x, 0.25) * 9) * 0.25, true)
	list["heart"] = synth(0.8, func(x): return sin(TAU * 52 * x) * (exp(-x * 18) + exp(-abs(x - 0.22) * 22)) * 0.8, true)
	list["shot"] = synth(0.3, func(x): return (randf() - 0.5) * 2.0 * exp(-x * 18))
	list["scream"] = synth(1.3, func(x): return (sin(TAU * (700 * x + 8 * sin(TAU * 11 * x))) + randf() - 0.5) * 0.7 * (1.0 - x / 1.3))
	list["clatter"] = synth(0.6, func(x): return (sin(TAU * 1300 * x) + sin(TAU * 2100 * x)) * exp(-fmod(x, 0.2) * 30) * 0.3 * (1.0 - x))
	for k in list:
		var p = AudioStreamPlayer.new()
		p.stream = list[k]
		add_child(p)
		sfx[k] = p
	g.sound.stream = synth(0.2, func(x): return (sin(TAU * 60 * x) + 0.4 * randf() - 0.2) * exp(-x * 20))
	sfx.drone.play()

func play(k):
	if sfx.has(k):
		sfx[k].play()

# ---------- LOOP ----------
func _physics_process(delta):
	t += delta
	for i in lamps.size():
		lamps[i].light_energy = 2.0 + sin(t * 9.0 + i) * 0.2 + randf() * 0.2
	if over:
		return
	var dir = player.transform.basis * Vector3(move_vec.x, 0, move_vec.y)
	if not hidden:
		player.velocity.x = dir.x * 3.3
		player.velocity.z = dir.z * 3.3
		player.velocity.y = -0.5 if player.is_on_floor() else player.velocity.y - 12.0 * delta
		player.floor_snap_length = 0.4
		player.move_and_slide()
	var walking = not hidden and move_vec.length() > 0.2
	if walking:
		step_t -= delta
		if step_t <= 0:
			step_t = 0.45
			play("step")
	hand.position.y = -0.28 + (sin(t * 9.0) * 0.015 if walking else sin(t * 2.0) * 0.004)
	_aim()
	_granny_step(delta)
	ui.info.text = "Din %d/5   |   Darts %d   |   %s" % [day, darts, held.get_meta("title") if held else "Haath khaali"]

func _aim():
	focus = null
	var from = cam.global_position
	var q = PhysicsRayQueryParameters3D.create(from, from - cam.global_transform.basis.z * 2.8, 5)
	var hit = get_world_3d().direct_space_state.intersect_ray(q)
	if hit and hit.collider.has_meta("kind"):
		focus = hit.collider
	ui.act.visible = hidden != null or focus != null
	if hidden:
		ui.act.text = "Exit"
	elif focus:
		ui.act.text = {"item": "Pickup", "hide": "Hide"}.get(focus.get_meta("kind"), "Open")
	ui.drop.visible = held != null and not hidden
	ui.shoot.visible = holding("gun") and darts > 0 and not hidden
