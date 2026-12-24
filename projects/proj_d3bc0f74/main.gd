extends Node3D

const H = 3.6
const NAMES = {"study":"Study Key","crowbar":"Crowbar","gun":"Tranquilizer Gun","brass":"Brass Key","iron":"Padlock Key","master":"Haveli Master Key"}
const PTS = [Vector3(0,0,6),Vector3(0,0,0),Vector3(0,0,-6),Vector3(-4,0,6),Vector3(-7,0,5),Vector3(4,0,6),Vector3(7,0,5),Vector3(-4,0,-6),Vector3(-7,0,-5),Vector3(4,0,-7),Vector3(7,0,-5),Vector3(3,0,4.3),Vector3(3,H,-4.3),Vector3(0,H,-7),Vector3(-4,H,-7),Vector3(-7,H,-4),Vector3(4,H,-7),Vector3(7,H,-4)]
const LINKS = [[0,1],[1,2],[0,3],[3,4],[0,5],[5,6],[2,7],[7,8],[2,9],[9,10],[0,11],[11,12],[12,13],[13,14],[14,15],[13,16],[16,17]]

var player: CharacterBody3D
var cam: Camera3D
var torch: SpotLight3D
var hand: Node3D
var daadi: Node3D
var ui: CanvasLayer
var world: Node3D
var nav = AStar3D.new()
var mats = {}
var doors = []
var lamps = []
var buttons = {}
var dot: Label
var sub: Label
var info: Label
var cover: ColorRect
var cover_text: Label
var stick: ColorRect
var voice: AudioStreamPlayer
var heart: AudioStreamPlayer
var steps: AudioStreamPlayer
var dsteps: AudioStreamPlayer3D

var held = ""
var target: Object = null
var ammo = 3
var day = 1
var planks = true
var padlock = true
var goldlock = true
var hidden_now = false
var back_pos = Vector3.ZERO
var crouch = false
var paused = false
var over = false
var move_id = -1
var look_id = -1
var move_from = Vector2.ZERO
var move_vec = Vector2.ZERO
var yaw = PI / 2.0
var pitch = 0.0
var t = 0.0
var sub_t = 0.0
var cover_t = 0.0
var stun = 0.0
var grace = 8.0
var chasing = false
var path = []
var goal = Vector3.ZERO
var repath = 0.0
var step_t = 0.0
var dstep_t = 0.0
var talk_t = 12.0

func _ready():
	world = Node3D.new()
	add_child(world)
	_env()
	_house()
	_player()
	_daadi()
	_hud()
	for i in PTS.size():
		nav.add_point(i, PTS[i])
	for l in LINKS:
		nav.connect_points(l[0], l[1])
	for i in [7, 14, 16]:
		nav.set_point_disabled(i, true)
	var drone = _audio("res://audio/sfx/drone.ogg")
	drone.finished.connect(drone.play)
	drone.volume_db = -12
	drone.play()
	goal = PTS[10]
	say("wake", "Mujhe yahan se jaldi bahar nikalna hoga...")

# ---------- builders ----------
func mat(tex, col, glow = false):
	var key = tex + str(col) + str(glow)
	if mats.has(key):
		return mats[key]
	var m = StandardMaterial3D.new()
	m.albedo_color = col
	var p = "res://assets/textures/%s.png" % tex
	if tex != "" and ResourceLoader.exists(p):
		m.albedo_texture = load(p)
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3(0.5, 0.5, 0.5)
	if glow:
		m.emission_enabled = true
		m.emission = col
	if col.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mats[key] = m
	return m

func mesh(parent, pos, size, m):
	var mi = MeshInstance3D.new()
	var b = BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	return mi

func box(parent, pos, size, m, layer = 1):
	var s = StaticBody3D.new()
	s.position = pos
	s.collision_layer = layer
	var c = CollisionShape3D.new()
	var sh = BoxShape3D.new()
	sh.size = size
	c.shape = sh
	s.add_child(c)
	mesh(s, Vector3.ZERO, size, m)
	parent.add_child(s)
	return s

func wall(along_x, fixed, a, b, y, gaps, m):
	var cur = a
	for g in gaps:
		_seg(along_x, fixed, cur, g[0] - 0.7, y, y + H, m)
		if g[1] > 0.0:
			_seg(along_x, fixed, g[0] - 0.7, g[0] + 0.7, y, y + g[1], m)
			_seg(along_x, fixed, g[0] - 0.7, g[0] + 0.7, y + g[1], y + g[2], mat("", Color(0.4, 0.6, 1.0, 0.18)))
		_seg(along_x, fixed, g[0] - 0.7, g[0] + 0.7, y + g[2], y + H, m)
		cur = g[0] + 0.7
	_seg(along_x, fixed, cur, b, y, y + H, m)

func _seg(along_x, fixed, a, b, y0, y1, m):
	if b - a < 0.01:
		return
	var mid = (a + b) / 2.0
	var pos = Vector3(mid, (y0 + y1) / 2.0, fixed) if along_x else Vector3(fixed, (y0 + y1) / 2.0, mid)
	var size = Vector3(b - a, y1 - y0, 0.2) if along_x else Vector3(0.2, y1 - y0, b - a)
	box(world, pos, size, m)

func lamp(pos, col, energy = 1.6):
	var l = OmniLight3D.new()
	l.position = pos
	l.light_color = col
	l.light_energy = energy
	l.omni_range = 9.0
	l.shadow_enabled = false
	world.add_child(l)
	mesh(l, Vector3.ZERO, Vector3(0.15, 0.25, 0.15), mat("", col, true))
	lamps.append([l, energy])

func door(x, z, y, lock, nav_id):
	var pivot = Node3D.new()
	pivot.position = Vector3(x, y, z - 0.7)
	world.add_child(pivot)
	var b = box(pivot, Vector3(0, 1.2, 0.7), Vector3(0.14, 2.4, 1.38), mat("wood", Color(0.5, 0.3, 0.18)))
	b.set_meta("kind", "door")
	b.set_meta("lock", lock)
	b.set_meta("nav", nav_id)
	b.set_meta("open", false)
	doors.append(b)

func toggle_door(b):
	var open = not b.get_meta("open")
	b.set_meta("open", open)
	var way = -1.6 if b.get_parent().position.x > 0 else 1.6
	create_tween().tween_property(b.get_parent(), "rotation:y", way * -1.0 if open else 0.0, 0.6)
	sfx("door")

func item(id, pos):
	var s = StaticBody3D.new()
	s.collision_layer = 2
	s.position = pos
	var c = CollisionShape3D.new()
	var sh = BoxShape3D.new()
	sh.size = Vector3(0.6, 0.4, 0.6)
	c.shape = sh
	s.add_child(c)
	_item_mesh(s, id)
	s.set_meta("kind", "item")
	s.set_meta("id", id)
	world.add_child(s)

func _item_mesh(p, id):
	var gold = mat("", Color(1.0, 0.75, 0.2), true)
	var iron = mat("metal", Color(0.35, 0.35, 0.4))
	if id == "gun":
		mesh(p, Vector3(0, 0, -0.1), Vector3(0.07, 0.08, 0.6), iron)
		mesh(p, Vector3(0, -0.08, 0.2), Vector3(0.08, 0.16, 0.22), mat("wood", Color(0.45, 0.25, 0.12)))
	elif id == "crowbar":
		var red = mat("metal", Color(0.7, 0.1, 0.08))
		mesh(p, Vector3.ZERO, Vector3(0.05, 0.05, 0.65), red)
		mesh(p, Vector3(0, 0.05, -0.32), Vector3(0.05, 0.14, 0.06), red)
	else:
		var m = gold if id == "master" else (iron if id == "iron" else mat("", Color(0.8, 0.55, 0.25), true))
		mesh(p, Vector3.ZERO, Vector3(0.05, 0.03, 0.24), m)
		mesh(p, Vector3(0, 0, 0.16), Vector3(0.14, 0.04, 0.12), m)
		mesh(p, Vector3(0.05, 0, -0.09), Vector3(0.07, 0.03, 0.04), m)

func table(pos, w, d):
	var wd = mat("wood", Color(0.4, 0.24, 0.13))
	box(world, pos + Vector3(0, 0.75, 0), Vector3(w, 0.1, d), wd)
	for x in [-1, 1]:
		for z in [-1, 1]:
			mesh(world, pos + Vector3(x * (w / 2 - 0.1), 0.36, z * (d / 2 - 0.1)), Vector3(0.1, 0.72, 0.1), wd)

func _env():
	var we = WorldEnvironment.new()
	var e = Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.02, 0.03, 0.08)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.45, 0.45, 0.6)
	e.ambient_light_energy = 0.35
	we.environment = e
	add_child(we)

func _house():
	var brick = mat("brick", Color(0.55, 0.38, 0.32))
	var plaster = mat("plaster", Color(0.55, 0.48, 0.38))
	var stone = mat("stone", Color(0.4, 0.4, 0.42))
	var wood = mat("wood", Color(0.38, 0.23, 0.13))
	var cloth = mat("", Color(0.4, 0.05, 0.08))
	box(world, Vector3(0, -0.1, 0), Vector3(24, 0.2, 20), mat("tile", Color(0.5, 0.42, 0.35)))
	box(world, Vector3(0, H * 2 + 0.1, 0), Vector3(24, 0.2, 20), wood)
	box(world, Vector3(-8, H - 0.1, 0), Vector3(8, 0.2, 20), wood)
	box(world, Vector3(8, H - 0.1, 0), Vector3(8, 0.2, 20), wood)
	box(world, Vector3(0, H - 0.1, -7), Vector3(8, 0.2, 6), wood)
	for y in [0.0, H]:
		wall(true, -10, -12, 12, y, [[-8, 1.0, 2.4], [8, 1.0, 2.4]], brick)
		wall(false, -12, -10, 10, y, [[5, 1.0, 2.4]], brick)
		wall(false, 12, -10, 10, y, [[-5, 1.0, 2.4], [5, 1.0, 2.4]], brick)
	wall(true, 10, -12, 12, 0, [[0, 0.0, 2.6]], brick)
	wall(true, 10, -12, 12, H, [[-8, 1.0, 2.4], [8, 1.0, 2.4]], brick)
	wall(false, -4, -10, 10, 0, [[-6, 0.0, 2.4], [6, 0.0, 2.4]], plaster)
	wall(false, 4, -10, 10, 0, [[-7, 0.0, 2.4], [6, 0.0, 2.4]], plaster)
	wall(false, -4, -10, 10, H, [[-7, 0.0, 2.4]], plaster)
	wall(false, 4, -10, 10, H, [[-7, 0.0, 2.4]], plaster)
	wall(true, 0, -12, -4, 0, [], stone)
	wall(true, 0, 4, 12, 0, [], plaster)
	door(-4, 6, 0, "", 3)
	door(4, 6, 0, "", 5)
	door(-4, -6, 0, "brass", 7)
	door(4, -7, 0, "", 9)
	door(-4, -7, H, "study", 14)
	door(4, -7, H, "brass", 16)
	# stairs: smooth ramp collision + visual steps
	var ramp = box(world, Vector3(3, 1.69, 0), Vector3(1.9, 0.2, 8.77), wood)
	ramp.rotation.x = atan(H / 8.0)
	for i in 16:
		mesh(world, Vector3(3, (i + 1) * H / 16 - 0.08, 3.75 - i * 0.5), Vector3(1.9, 0.08, 0.3), wood)
	box(world, Vector3(-1, H + 0.5, -4), Vector3(6, 1.0, 0.12), wood)
	for z in [-3.0, 3.0]:
		box(world, Vector3(-3, H / 2, z), Vector3(0.45, H, 0.45), stone)
	for z in [-2.0, 2.0, 8.0]:
		mesh(world, Vector3(-3.86, 2.1, z), Vector3(0.06, 1.1, 0.8), mat("", Color(0.75, 0.55, 0.15)))
		mesh(world, Vector3(-3.82, 2.1, z), Vector3(0.04, 0.9, 0.6), mat("", Color(0.06, 0.02, 0.02)))
	table(Vector3(-0.8, 0, -1), 1.4, 2.6)
	for z in [-2.0, 0.0]:
		for x in [-2.0, 0.4]:
			box(world, Vector3(x, 0.25, z), Vector3(0.5, 0.5, 0.5), wood)
	# main gate with three locks
	var gate = box(world, Vector3(0, 1.3, 10), Vector3(1.4, 2.6, 0.25), mat("metal", Color(0.3, 0.22, 0.16)))
	gate.set_meta("kind", "gate")
	for i in 3:
		var p = mesh(gate, Vector3(0, -0.6 + i * 0.55, -0.18), Vector3(1.6, 0.18, 0.08), wood)
		p.name = "Plank%d" % i
		p.rotation.z = 0.12 * (i - 1)
	mesh(gate, Vector3(0.4, -0.3, -0.26), Vector3(0.2, 0.25, 0.08), mat("metal", Color(0.55, 0.25, 0.1))).name = "Pad"
	mesh(gate, Vector3(-0.4, -0.3, -0.26), Vector3(0.18, 0.18, 0.06), mat("", Color(1.0, 0.75, 0.2), true)).name = "Gold"
	# bedroom: bed (hide under), wardrobe, drawer
	box(world, Vector3(-10.5, 0.7, 8), Vector3(2.2, 0.3, 3), wood)
	mesh(world, Vector3(-10.5, 0.93, 8), Vector3(2.0, 0.18, 2.8), cloth)
	hide_spot(Vector3(-9.35, 0.45, 8), Vector3(0.15, 0.3, 2.8), Vector3(-10.3, 0.35, 8), PI * 1.5, cloth)
	wardrobe(Vector3(-10.8, 0, 1.0))
	wardrobe(Vector3(10.8, 0, -9.0))
	table(Vector3(-6, 0, 9.2), 1.0, 0.8)
	var dr = box(world, Vector3(-6, 0.57, 9.15), Vector3(0.8, 0.22, 0.7), wood)
	dr.set_meta("kind", "drawer")
	dr.set_meta("id", "study")
	# kitchen
	for y in [1.0, 1.8]:
		box(world, Vector3(8, y, 0.35), Vector3(4, 0.08, 0.5), wood)
		for i in 6:
			mesh(world, Vector3(6.4 + i * 0.65, y + 0.22, 0.35), Vector3(0.3, 0.35, 0.3), mat("", Color(0.55, 0.24, 0.12)))
	table(Vector3(8, 0, 6), 2.0, 1.2)
	box(world, Vector3(11.2, 0.35, 8.8), Vector3(1.2, 0.7, 1.8), mat("metal", Color(0.25, 0.3, 0.28)))
	# store (crates) and cellar (barrels)
	for p in [Vector3(10, 0.5, -2), Vector3(11, 0.5, -3.2), Vector3(10.8, 1.4, -2.4), Vector3(6, 0.5, -9)]:
		box(world, p, Vector3(0.9, 0.9, 0.9), wood)
	item("crowbar", Vector3(6, 1.02, -9))
	for p in [Vector3(-11, 0.6, -9), Vector3(-9.8, 0.6, -9), Vector3(-11, 0.6, -7.8), Vector3(-6, 0.6, -1)]:
		box(world, p, Vector3(0.9, 1.2, 0.9), mat("wood", Color(0.3, 0.14, 0.08)))
	item("iron", Vector3(-10.4, 0.1, -9.7))
	# study
	for z in [1.0, 3.0, 7.5]:
		box(world, Vector3(-11.6, H + 1.2, z), Vector3(0.5, 2.4, 1.6), wood)
		for s in 3:
			mesh(world, Vector3(-11.33, H + 0.6 + s * 0.65, z), Vector3(0.1, 0.4, 1.3), cloth)
	table(Vector3(-8, H, 4), 1.8, 1.0)
	item("gun", Vector3(-8, H + 0.9, 4))
	var chest = box(world, Vector3(-9, H + 0.35, -9), Vector3(1.4, 0.7, 0.8), mat("wood", Color(0.28, 0.16, 0.08)))
	chest.set_meta("kind", "chest")
	chest.set_meta("id", "brass")
	# puja room
	box(world, Vector3(10.8, H + 0.4, -2), Vector3(1.4, 0.8, 3), stone)
	for z in [-3.2, -2.0, -0.8]:
		mesh(world, Vector3(10.4, H + 0.9, z), Vector3(0.1, 0.18, 0.1), mat("", Color(1.0, 0.55, 0.1), true))
	item("master", Vector3(10.4, H + 0.9, -2.6))
	var warm = Color(1.0, 0.62, 0.3)
	for p in [Vector3(-8, 2.8, 5), Vector3(0, 3.0, 4), Vector3(8, 2.8, 5), Vector3(8, 2.8, -5), Vector3(0, H + 2.8, -6), Vector3(-8, H + 2.8, 0)]:
		lamp(p, warm)
	lamp(Vector3(-8, 2.6, -5), Color(1.0, 0.15, 0.05), 1.3)
	lamp(Vector3(9, H + 2.6, -3), Color(1.0, 0.3, 0.1))
	# outside: moon and dead trees
	mesh(world, Vector3(22, 9, 5), Vector3(2, 2, 2), mat("", Color(0.8, 0.85, 1.0), true))
	for z in [-6.0, 3.0, 7.0]:
		mesh(world, Vector3(15, 2.5, z), Vector3(0.3, 5, 0.3), wood)
		mesh(world, Vector3(15, 3.8, z), Vector3(0.15, 0.15, 2.4), wood).rotation.x = 0.5

func wardrobe(pos):
	var wd = mat("wood", Color(0.3, 0.17, 0.09))
	mesh(world, pos + Vector3(0, 2.3, 0), Vector3(1.4, 0.1, 1.4), wd)
	for z in [-0.7, 0.7]:
		mesh(world, pos + Vector3(0, 1.15, z), Vector3(1.4, 2.3, 0.08), wd)
	var side = 1.0 if pos.x < 0 else -1.0
	mesh(world, pos + Vector3(-0.7 * side, 1.15, 0), Vector3(0.08, 2.3, 1.4), wd)
	hide_spot(pos + Vector3(0.7 * side, 1.15, 0), Vector3(0.1, 2.3, 1.4), pos + Vector3(0, 1.4, 0), PI * (1.5 if side > 0 else 0.5), wd)

func hide_spot(pos, size, inside, face, m):
	var s = box(world, pos, size, m)
	s.set_meta("kind", "hide")
	s.set_meta("inside", inside)
	s.set_meta("face", face)

# ---------- actors ----------
func _player():
	player = CharacterBody3D.new()
	player.collision_layer = 4
	player.collision_mask = 1
	player.floor_snap_length = 0.5
	var c = CollisionShape3D.new()
	var cap = CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.6
	c.shape = cap
	c.position.y = 0.8
	player.add_child(c)
	cam = Camera3D.new()
	cam.position.y = 1.5
	cam.fov = 72
	player.add_child(cam)
	torch = SpotLight3D.new()
	torch.spot_range = 14
	torch.spot_angle = 32
	torch.light_energy = 2.5
	torch.shadow_enabled = true
	cam.add_child(torch)
	hand = Node3D.new()
	cam.add_child(hand)
	add_child(player)
	player.position = Vector3(-8, 0.1, 6)

func _daadi():
	daadi = Node3D.new()
	var saree = mat("", Color(0.75, 0.73, 0.68))
	var skin = mat("", Color(0.45, 0.5, 0.42))
	mesh(daadi, Vector3(0, 0.6, 0), Vector3(0.65, 1.2, 0.45), saree)
	mesh(daadi, Vector3(0, 1.4, -0.08), Vector3(0.5, 0.5, 0.35), saree).rotation.x = -0.3
	mesh(daadi, Vector3(0, 1.82, -0.2), Vector3(0.32, 0.36, 0.3), skin)
	mesh(daadi, Vector3(0, 2.02, -0.15), Vector3(0.4, 0.14, 0.4), mat("", Color(0.6, 0.6, 0.6)))
	for x in [-1, 1]:
		mesh(daadi, Vector3(x * 0.08, 1.86, -0.36), Vector3(0.06, 0.04, 0.02), mat("", Color(1, 0, 0), true))
		mesh(daadi, Vector3(x * 0.36, 1.35, -0.3), Vector3(0.1, 0.1, 0.7), skin)
	dsteps = AudioStreamPlayer3D.new()
	_load_stream(dsteps, "res://audio/sfx/step.ogg")
	dsteps.pitch_scale = 0.6
	dsteps.unit_size = 6
	dsteps.volume_db = 6
	daadi.add_child(dsteps)
	add_child(daadi)
	daadi.position = PTS[10]

# ---------- audio ----------
func _load_stream(p, path_str):
	if ResourceLoader.exists(path_str):
		p.stream = load(path_str)

func _audio(path_str):
	var a = AudioStreamPlayer.new()
	_load_stream(a, path_str)
	add_child(a)
	return a

func sfx(id, pitch_val = 1.0):
	var a = _audio("res://audio/sfx/%s.ogg" % id)
	a.pitch_scale = pitch_val
	if a.stream == null:
		a.queue_free()
		return
	a.finished.connect(a.queue_free)
	a.play()
	get_tree().create_timer(4.0).timeout.connect(func():
		if is_instance_valid(a):
			a.queue_free())

func say(id, text):
	sub.text = text
	sub.visible = true
	sub_t = 3.0
	voice.stop()
	voice.stream = null
	_load_stream(voice, "res://audio/voice/%s.ogg" % id)
	if voice.stream:
		voice.play()
		if voice.stream.get_length() > 0.5:
			sub_t = min(3.0, voice.stream.get_length())

func toast(text):
	sub.text = text
	sub.visible = true
	sub_t = 2.5

# ---------- HUD ----------
func lbl(text, size):
	var l = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(l)
	return l

func rect(col):
	var r = ColorRect.new()
	r.color = col
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(r)
	return r

func _hud():
	ui = CanvasLayer.new()
	ui.layer = 10
	add_child(ui)
	stick = rect(Color(1, 1, 1, 0.12))
	stick.size = Vector2(180, 180)
	for id in ["act", "drop", "shoot", "crouch", "light", "pause"]:
		var b = lbl("", 30)
		var st = StyleBoxFlat.new()
		st.bg_color = Color(0, 0, 0, 0.55)
		st.set_corner_radius_all(24)
		b.add_theme_stylebox_override("normal", st)
		b.size = Vector2(170, 90)
		buttons[id] = b
	buttons["drop"].text = "Drop"
	buttons["shoot"].text = "Shoot"
	buttons["crouch"].text = "Crouch"
	buttons["light"].text = "Flashlight"
	buttons["pause"].text = "Pause"
	dot = lbl("•", 30)
	dot.size = Vector2(60, 60)
	dot.pivot_offset = Vector2(30, 30)
	info = lbl("", 26)
	info.position = Vector2(30, 20)
	sub = lbl("", 30)
	sub.visible = false
	var st2 = StyleBoxFlat.new()
	st2.bg_color = Color(0, 0, 0, 0.65)
	st2.set_content_margin_all(12)
	sub.add_theme_stylebox_override("normal", st2)
	cover = rect(Color(0, 0, 0, 0.94))
	cover.visible = false
	cover_text = lbl("", 60)
	cover_text.visible = false
	voice = _audio("")
	heart = _audio("res://audio/sfx/heart.ogg")
	steps = _audio("res://audio/sfx/step.ogg")

func _layout():
	var s = get_viewport().get_visible_rect().size
	buttons["act"].position = s - Vector2(200, 230)
	buttons["drop"].position = s - Vector2(390, 120)
	buttons["shoot"].position = s - Vector2(200, 340)
	buttons["crouch"].position = s - Vector2(200, 120)
	buttons["light"].position = Vector2(s.x - 390, 20)
	buttons["pause"].position = Vector2(s.x - 200, 20)
	if move_id == -1:
		stick.position = Vector2(100, s.y - 260)
	dot.position = s / 2 - Vector2(30, 30)
	sub.size = Vector2(s.x * 0.6, 60)
	sub.position = Vector2(s.x * 0.2, s.y - 210)
	cover.size = s
	cover_text.size = s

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
			if cover_t <= 0.0:
				get_tree().reload_current_scene()
			return
		for id in buttons:
			var b = buttons[id]
			if b.visible and b.get_rect().has_point(e.position):
				press(id)
				return
		if e.position.x < get_viewport().get_visible_rect().size.x * 0.4:
			move_id = e.index
			move_from = e.position
			stick.position = e.position - Vector2(90, 90)
		else:
			look_id = e.index
	elif e is InputEventScreenDrag and not paused:
		if e.index == move_id:
			move_vec = ((e.position - move_from) / 90.0).limit_length(1.0)
		elif e.index == look_id:
			yaw -= e.relative.x * 0.004
			pitch = clamp(pitch - e.relative.y * 0.004, -1.3, 1.3)

func press(id):
	if id == "pause":
		paused = not paused
		cover.visible = paused
		cover_text.visible = paused
		cover_text.text = "PAUSED"
		return
	if paused or cover_t > 0.0:
		return
	if id == "light":
		torch.visible = not torch.visible
	elif id == "crouch":
		crouch = not crouch
	elif id == "drop" and held != "" and not hidden_now:
		var fwd = -player.global_transform.basis.z
		var from = player.position + Vector3(0, 1.0, 0)
		var q = PhysicsRayQueryParameters3D.create(from, from + fwd, 1)
		var hit = get_world_3d().direct_space_state.intersect_ray(q)
		var at = player.position + (Vector3.ZERO if hit else fwd * 0.8)
		item(held, at + Vector3(0, 0.1, 0))
		set_held("")
		sfx("unlock", 0.6)
		goal = at
		path = route(goal)
		toast("Awaaz hui... Daadi aa rahi hai!")
	elif id == "shoot":
		shoot()
	elif id == "act":
		act()

func set_held(id):
	held = id
	for c in hand.get_children():
		c.queue_free()
	if id != "":
		_item_mesh(hand, id)

func act():
	if hidden_now:
		hidden_now = false
		player.position = back_pos
		return
	if target == null or not is_instance_valid(target):
		return
	var kind = target.get_meta("kind")
	if kind == "item":
		if held != "":
			toast("Pehle Drop karo")
			return
		set_held(target.get_meta("id"))
		target.queue_free()
		target = null
		sfx("pickup")
		toast(NAMES[held])
	elif kind == "door":
		var need = target.get_meta("lock")
		if need != "":
			if held != need:
				toast("Locked: %s chahiye" % NAMES[need])
				return
			# brass key stays in hand: it opens two doors
			if need == "study":
				set_held("")
			target.set_meta("lock", "")
			nav.set_point_disabled(target.get_meta("nav"), false)
			sfx("unlock")
		toggle_door(target)
	elif kind == "drawer" or kind == "chest":
		if target.has_meta("used"):
			return
		target.set_meta("used", true)
		var id = target.get_meta("id")
		var p = target.position
		sfx("door", 1.4)
		if kind == "drawer":
			create_tween().tween_property(target, "position:z", p.z - 0.6, 0.4)
			item(id, Vector3(p.x, 0.9, p.z - 0.75))
		else:
			item(id, p + Vector3(0, 0.45, 0.2))
	elif kind == "hide":
		back_pos = player.position
		hidden_now = true
		player.position = target.get_meta("inside") - Vector3(0, 0.3, 0)
		cam.position.y = 0.3
		yaw = target.get_meta("face")
		pitch = 0.0
		sfx("door")
		if chasing:
			caught()
		else:
			say("quiet", "Aawaz mat kar, woh aas-paas hi hai...")
	elif kind == "gate":
		if planks and held == "crowbar":
			planks = false
			for i in 3:
				target.get_node("Plank%d" % i).queue_free()
			sfx("door", 0.5)
		elif padlock and held == "iron":
			padlock = false
			target.get_node("Pad").queue_free()
			set_held("")
			sfx("unlock")
		elif goldlock and held == "master":
			goldlock = false
			target.get_node("Gold").queue_free()
			set_held("")
			sfx("unlock", 0.8)
		else:
			toast("Gate: %s%s%s" % ["Planks(Crowbar) " if planks else "", "Padlock " if padlock else "", "Master Key" if goldlock else ""])
		if not (planks or padlock or goldlock):
			end_screen("AAZADI!\nTum haveli se bach gaye.\nTap to play again")

func shoot():
	if held != "gun" or hidden_now:
		return
	if ammo <= 0:
		toast("Darts khatam")
		return
	ammo -= 1
	sfx("scare", 2.0)
	var flash = OmniLight3D.new()
	flash.light_energy = 6.0
	flash.position.z = -0.8
	cam.add_child(flash)
	get_tree().create_timer(0.08).timeout.connect(flash.queue_free)
	var to = daadi.position + Vector3(0, 1.2, 0) - cam.global_position
	var aim = -cam.global_transform.basis.z
	if stun <= 0.0 and to.length() < 15.0 and aim.angle_to(to) < 0.2 and clear_view():
		stun = 35.0
		chasing = false
		create_tween().tween_property(daadi, "rotation:x", -1.4, 0.7)
		toast("Daadi 35 second ke liye behosh ho gayi!")
	goal = player.position
	path = route(goal)

func clear_view():
	var q = PhysicsRayQueryParameters3D.create(daadi.position + Vector3(0, 1.7, 0), cam.global_position, 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func route(to):
	var a = nav.get_closest_point(daadi.position)
	var b = nav.get_closest_point(to)
	var out = Array(nav.get_point_path(a, b))
	if out.size() > 1 and daadi.position.distance_to(out[1]) < out[0].distance_to(out[1]):
		out.pop_front()
	if out.size() > 0 and abs(out[-1].y - to.y) < 1.0:
		out.append(to)
	return out

func caught():
	if cover_t > 0.0 or over:
		return
	sfx("scare")
	day += 1
	if day > 5:
		end_screen("GAME OVER\n5 din poore ho gaye.\nTap to restart")
		return
	cover_t = 3.0
	cover.visible = true
	cover_text.visible = true
	cover_text.text = "DAY %d  (5 Days)" % day
	hidden_now = false
	chasing = false
	grace = 8.0
	player.position = Vector3(-8, 0.1, 6)
	daadi.position = PTS[10]
	path = []

func end_screen(text):
	over = true
	cover_t = 1.0
	cover.visible = true
	cover_text.visible = true
	cover_text.text = text

# ---------- loop ----------
func _physics_process(dt):
	_layout()
	if over:
		cover_t -= dt
		return
	if paused:
		return
	if cover_t > 0.0:
		cover_t -= dt
		if cover_t <= 0.0:
			cover.visible = false
			cover_text.visible = false
			say("wake", "Mujhe yahan se jaldi bahar nikalna hoga...")
		return
	t += dt
	if sub_t > 0.0:
		sub_t -= dt
		if sub_t <= 0.0:
			sub.visible = false
	for l in lamps:
		l[0].light_energy = l[1] * (0.9 + 0.1 * sin(t * 13.0 + l[0].position.x) * sin(t * 7.0))
	_move(dt)
	_aim()
	_enemy(dt)
	info.text = "DAY %d/5   Darts %d" % [day, ammo]

func _move(dt):
	player.rotation.y = yaw
	cam.rotation.x = pitch
	if hidden_now:
		player.velocity = Vector3.ZERO
		return
	cam.position.y = lerp(cam.position.y, 0.9 if crouch else 1.5, dt * 8.0)
	var dir = player.transform.basis * Vector3(move_vec.x, 0, move_vec.y)
	var speed = 1.7 if crouch else 3.6
	player.velocity.x = dir.x * speed
	player.velocity.z = dir.z * speed
	player.velocity.y = 0.0 if player.is_on_floor() else player.velocity.y - 14.0 * dt
	player.move_and_slide()
	var walking = move_vec.length() > 0.2
	hand.position = Vector3(0.28, -0.26 + (sin(t * 9.0) * 0.015 if walking else 0.0), -0.55)
	step_t -= dt
	if walking and step_t <= 0.0:
		step_t = 0.75 if crouch else 0.45
		steps.volume_db = -14 if crouch else -4
		steps.play()

func _aim():
	target = null
	if not hidden_now:
		var from = cam.global_position
		var q = PhysicsRayQueryParameters3D.create(from, from - cam.global_transform.basis.z * 2.8, 3)
		var hit = get_world_3d().direct_space_state.intersect_ray(q)
		if hit and hit.collider.has_meta("kind"):
			target = hit.collider
	var word = ""
	if hidden_now:
		word = "Exit"
	elif target:
		word = {"item":"Pickup","door":"Open","drawer":"Open","chest":"Open","hide":"Hide","gate":"Open"}[target.get_meta("kind")]
		if target.get_meta("kind") == "door" and target.get_meta("open"):
			word = "Close"
	buttons["act"].text = word
	buttons["act"].visible = word != ""
	buttons["drop"].visible = held != ""
	buttons["shoot"].visible = held == "gun"
	dot.modulate = Color(1, 0.8, 0.2) if target else Color(1, 1, 1, 0.7)
	dot.scale = Vector2.ONE * (1.6 if target else 1.0)

func _enemy(dt):
	if stun > 0.0:
		stun -= dt
		daadi.visible = stun > 33.5
		if stun <= 0.0:
			daadi.visible = true
			daadi.rotation.x = 0.0
			daadi.position = PTS[10] if player.position.distance_to(PTS[10]) > 6 else PTS[4]
			path = []
		return
	if grace > 0.0:
		grace -= dt
		return
	var d = daadi.position.distance_to(player.position)
	var level = abs(daadi.position.y - player.position.y) < 1.2
	var sees = not hidden_now and d < (6.0 if crouch else 11.0) and clear_view()
	if sees and not chasing:
		say("seen", "Main tumhe dekh rahi hoon...")
		sfx("scare", 1.3)
		talk_t = 5.0
	if sees:
		chasing = true
		goal = player.position
	repath -= dt
	if chasing and repath <= 0.0:
		repath = 0.8
		path = [goal] if sees and level else route(goal)
	if path.is_empty():
		if chasing and not sees:
			chasing = false
		if not chasing:
			var spots = [0, 2, 4, 6, 10, 13]
			if not nav.is_point_disabled(14):
				spots.append(15)
			goal = PTS[spots.pick_random()]
			path = route(goal)
	if not path.is_empty():
		var to = path[0] - daadi.position
		var speed = 3.0 if chasing else 1.5
		daadi.position = daadi.position.move_toward(path[0], speed * dt)
		if Vector2(to.x, to.z).length() > 0.1:
			daadi.rotation.y = atan2(-to.x, -to.z)
		if daadi.position.distance_to(path[0]) < 0.1:
			path.pop_front()
		dstep_t -= dt
		if dstep_t <= 0.0:
			dstep_t = 0.4 if chasing else 0.75
			dsteps.play()
	for b in doors:
		if not b.get_meta("open") and b.get_meta("lock") == "" and b.global_position.distance_to(daadi.position + Vector3(0, 1.2, 0)) < 1.5:
			toggle_door(b)
	talk_t -= dt
	if talk_t <= 0.0:
		talk_t = 14.0
		if chasing:
			say("chase", "Aaj tum is haveli se zinda nahi jaoge!")
		elif d < 12.0:
			say("search", "Kahan chhupe ho... bahar aao, khel shuru karte hain...")
	if chasing and not heart.playing:
		heart.play()
	elif not chasing:
		heart.stop()
	if d < 1.1 and level and not hidden_now:
		caught()
