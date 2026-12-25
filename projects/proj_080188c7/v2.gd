extends "res://main.gd"

var intro = true
var cut = null
var env: Environment
var grace = 40.0
var fuses = 0
var talk = 10.0

func _ready():
	super._ready()
	cut = load("res://cutscene_car.gd").new()
	cut.host = self
	cut.position = Vector3(0, 0, 300)
	add_child(cut)
	over = true

func end_intro():
	if not intro:
		return
	intro = false
	cut.queue_free()
	env.ambient_light_color = Color(0.85, 0.75, 0.62)
	env.ambient_light_energy = 0.9
	env.fog_density = 0.006
	cam.make_current()
	over = false
	say("start")

func _input(e):
	if intro:
		if e is InputEventScreenTouch and e.pressed:
			end_intro()
		return
	super._input(e)

func _world():
	super._world()
	for c in get_children():
		if c is WorldEnvironment:
			env = c.environment

func _player():
	super._player()
	player.position = Vector3(0, 0.05, 10)
	for c in cam.get_children():
		if c is SpotLight3D:
			c.queue_free()

func bulb(pos):
	ball(self, 0.12, "flame", pos)
	cyl(self, 0.01, 0.01, 0.3, "iron", pos + Vector3(0, 0.2, 0))
	var l = OmniLight3D.new()
	l.position = pos - Vector3(0, 0.2, 0)
	l.light_color = Color(1.0, 0.88, 0.68)
	l.omni_range = 10.0
	l.light_energy = 1.4
	add_child(l)

func table(pos):
	solid(Vector3(1.2, 0.8, 0.8), "wood", pos + Vector3(0, 0.4, 0))

func fuse(pos):
	var b = item("fuse", "Fuse", pos)
	for c in b.get_children():
		if c is MeshInstance3D:
			c.queue_free()
	cyl(b, 0.05, 0.05, 0.22, "flame", Vector3.ZERO, Vector3(0, 0, PI / 2))

func _house():
	super._house()
	# purani east wall hata kar darwaze wali wall
	for c in get_children():
		if c is StaticBody3D and abs(c.position.x - 10.15) < 0.01:
			c.free()
	solid(Vector3(0.3, 7, 13.75), "brick", Vector3(10.15, 3.5, -5.125))
	solid(Vector3(0.3, 7, 8.75), "brick", Vector3(10.15, 3.5, 7.625))
	solid(Vector3(0.3, 4.5, 1.5), "brick", Vector3(10.15, 4.75, 2.5))
	# naya wing: library, hall, store
	solid(Vector3(14, 0.2, 24), "floor", Vector3(17, -0.1, 0))
	solid(Vector3(14, 0.2, 24), "wood", Vector3(17, 3.6, 0))
	solid(Vector3(0.3, 3.5, 24), "plaster", Vector3(24.1, 1.75, 0))
	for z in [-12.1, 12.1]:
		solid(Vector3(14, 3.5, 0.3), "plaster", Vector3(17, 1.75, z))
	for z in [-4, 6]:
		for x in [13, 21]:
			solid(Vector3(6, 3.5, 0.2), "brick", Vector3(x, 1.75, z))
	for p in [Vector3(13, 1.2, -8), Vector3(20, 1.2, -8), Vector3(21, 1.2, 1), Vector3(13, 1.2, 9)]:
		solid(Vector3(0.6, 2.4, 3.0), "wood", p)
		for y in [-0.6, 0.0, 0.6]:
			for i in 8:
				box(self, Vector3(0.65, 0.4, 0.2), "cloth" if i % 2 else "white", p + Vector3(0, y, -1.2 + i * 0.34))
	table(Vector3(22, 0, -10))
	table(Vector3(22, 0, 10))
	# basement
	solid(Vector3(10, 0.2, 10), "floor", Vector3(0, -8.1, 0))
	solid(Vector3(10, 0.2, 10), "wood", Vector3(0, -4.9, 0))
	for s in [-1, 1]:
		solid(Vector3(0.2, 3, 10), "brick", Vector3(s * 5.1, -6.5, 0))
		solid(Vector3(10, 3, 0.2), "brick", Vector3(0, -6.5, s * 5.1))
	solid(Vector3(0.2, 2.4, 1.4), "iron", Vector3(-9.85, 1.2, -8), Vector3.ZERO, {"kind": "warp", "to": Vector3(0, -7.9, 3)})
	solid(Vector3(1.4, 2.4, 0.2), "wood", Vector3(0, -6.8, 4.9), Vector3.ZERO, {"kind": "warp", "to": Vector3(-8.6, 0.05, -8)})
	solid(Vector3(1.2, 1.4, 0.3), "iron", Vector3(0, -6.7, -4.85), Vector3.ZERO, {"kind": "fusebox"})
	table(Vector3(3.5, -8, 3))
	for p in [Vector3(0, -5.3, 0), Vector3(-6, 3.0, 8), Vector3(6, 3.0, 8), Vector3(0, 3.0, 9), Vector3(0, 6.3, -1), Vector3(-6, 3.0, -9), Vector3(-7, 6.5, -9), Vector3(17, 3.0, -8), Vector3(17, 3.0, 1), Vector3(17, 3.0, 9)]:
		bulb(p)

func _items():
	super._items()
	fuse(Vector3(22, 0.9, -10))
	fuse(Vector3(22, 0.9, 10))
	fuse(Vector3(3.5, -7.1, 3))

func _nav():
	super._nav()
	var p = {16: Vector3(9.3, 0, 2.5), 17: Vector3(11, 0, 2.5), 18: Vector3(17, 0, 2.5), 19: Vector3(17, 0, -8), 20: Vector3(17, 0, 9)}
	for i in p:
		astar.add_point(i, p[i])
	for c in [[10, 16], [16, 17], [17, 18], [18, 19], [18, 20]]:
		astar.connect_points(c[0], c[1])
	granny.position = astar.get_point_position(15)

func do_act():
	if not hidden and focus:
		var kind = focus.get_meta("kind")
		if kind == "warp":
			play("creak")
			player.position = focus.get_meta("to")
			return
		if kind == "fusebox":
			if holding("fuse"):
				held.queue_free()
				held = null
				fuses += 1
				play("drawer")
				note("Bijli aa gayi! Ab gate kholo." if fuses == 3 else "Fuse lag gaya (%d/3)" % fuses)
			else:
				note("Yahan 3 fuse lagane hain")
			return
		if kind == "gate" and fuses < 3:
			note("Gate ka lock band hai. Basement mein 3 fuse lagao.")
			return
	super.do_act()

func sees():
	return granny.position.distance_to(player.position) < 8.0 and super.sees()

func _granny_step(delta):
	if grace > 0:
		grace -= delta
		granny.visible = false
		return
	if stun <= 0:
		granny.visible = true
		talk -= delta
		if talk <= 0:
			var chasing = state == "chase"
			talk = 5.0 if chasing else randf_range(10.0, 16.0)
			say(["chase1", "chase2", "chase3"].pick_random() if chasing else ["idle1", "idle2", "idle3", "idle4"].pick_random())
	super._granny_step(delta * (0.95 if state == "chase" else 0.75))

func next_day():
	super.next_day()
	grace = 30.0

func say(id):
	if intro and id == "start":
		return
	if id == "iseeyou":
		id = ["iseeyou", "chase1", "chase3"].pick_random()
	elif id == "caught":
		id = ["caught", "caught2"].pick_random()
	super.say(id)

func _physics_process(delta):
	super._physics_process(delta)
	if not over:
		ui.info.text += "   |   Fuse %d/3" % fuses