extends Node3D

var host
var cam: Camera3D
var man: Node3D
var car: Node3D
var legs = []
var walking = false
var t = 0.0
var wind: AudioStreamPlayer

func pivot(parent, pos):
	var n = Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n

func _ready():
	var h = host
	h.mats["leaf"] = h._mat(Color(0.04, 0.14, 0.07), 1.0)
	h.mats["paint"] = h._mat(Color(0.25, 0.02, 0.03), 0.2, 0.6)
	h.env.ambient_light_energy = 0.8
	h.env.fog_density = 0.018
	var moon = DirectionalLight3D.new()
	moon.rotation = Vector3(-0.8, 0.5, 0)
	moon.light_color = Color(0.55, 0.65, 1.0)
	moon.light_energy = 0.5
	add_child(moon)
	h.box(self, Vector3(60, 0.2, 60), "leaf", Vector3(0, -0.11, 0))
	h.box(self, Vector3(3, 0.05, 20), "brick", Vector3(0, 0, 4))
	for i in 60:
		var side = -1 if i % 2 else 1
		var p = Vector3(side * randf_range(5, 25), 0, randf_range(-15, 7) if i < 40 else randf_range(18, 28))
		h.cyl(self, 0.15, 0.25, 3, "wood", p + Vector3(0, 1.5, 0))
		h.cyl(self, 0.0, 1.6, 4, "leaf", p + Vector3(0, 4.5, 0))
	# boundary wall, gate, lalten
	for s in [-1, 1]:
		h.box(self, Vector3(12, 2.6, 0.5), "brick", Vector3(s * 7.7, 1.3, 8))
		h.box(self, Vector3(0.6, 3.2, 0.7), "plaster", Vector3(s * 1.8, 1.6, 8))
		h.ball(self, 0.18, "flame", Vector3(s * 1.8, 2.7, 8.5))
		var l = OmniLight3D.new()
		l.position = Vector3(s * 1.8, 2.7, 8.8)
		l.light_color = Color(1.0, 0.6, 0.25)
		l.light_energy = 2.5
		l.omni_range = 7.0
		add_child(l)
	var leaves = []
	for s in [-1, 1]:
		var g = pivot(self, Vector3(s * 1.5, 0, 8))
		for i in 7:
			h.box(g, Vector3(0.07, 2.4, 0.07), "iron", Vector3(-s * (0.1 + i * 0.22), 1.2, 0))
		for y in [0.3, 2.1]:
			h.box(g, Vector3(1.5, 0.1, 0.08), "iron", Vector3(-s * 0.75, y, 0))
		leaves.append(g)
	# haveli front aur balcony
	for s in [-1, 1]:
		h.box(self, Vector3(8, 7, 0.4), "plaster", Vector3(s * 4.8, 3.5, -6))
		for y in [1.8, 5.0]:
			h.box(self, Vector3(1.4, 1.6, 0.1), "flame", Vector3(s * 4, y, -5.75))
			h.box(self, Vector3(0.1, 1.7, 0.15), "wood", Vector3(s * 4, y, -5.7))
		h.cyl(self, 0.2, 0.25, 3.5, "plaster", Vector3(s * 2.2, 1.75, -4.6))
	h.box(self, Vector3(1.6, 4.4, 0.4), "plaster", Vector3(0, 4.8, -6))
	h.box(self, Vector3(11, 0.25, 2), "brick", Vector3(0, 3.6, -5))
	h.box(self, Vector3(11, 0.12, 0.15), "wood", Vector3(0, 4.6, -4.1))
	for i in 28:
		h.cyl(self, 0.04, 0.07, 0.9, "wood", Vector3(-5.4 + i * 0.4, 4.15, -4.1))
	h.box(self, Vector3(17, 0.5, 1.4), "brick", Vector3(0, 7.2, -5.7))
	var door = pivot(self, Vector3(-0.8, 0, -6))
	h.box(door, Vector3(1.6, 2.6, 0.12), "wood", Vector3(0.8, 1.3, 0))
	h.ball(door, 0.08, "brass", Vector3(1.35, 1.2, 0.12))
	# gaadi
	car = pivot(self, Vector3(-18, 0, 14))
	h.box(car, Vector3(4, 0.6, 1.8), "paint", Vector3(0, 0.7, 0))
	h.box(car, Vector3(2.2, 0.7, 1.7), "paint", Vector3(-0.3, 1.35, 0))
	h.box(car, Vector3(1.9, 0.45, 1.75), "night", Vector3(-0.3, 1.4, 0))
	for x in [-1.3, 1.3]:
		for z in [-0.9, 0.9]:
			h.cyl(car, 0.4, 0.4, 0.3, "iron", Vector3(x, 0.4, z), Vector3(PI / 2, 0, 0))
	for z in [-0.6, 0.6]:
		h.ball(car, 0.14, "moon", Vector3(2.0, 0.75, z))
	var cardoor = pivot(car, Vector3(0.7, 0.9, -0.93))
	h.box(cardoor, Vector3(1.2, 0.8, 0.07), "paint", Vector3(-0.6, 0, 0))
	# hero
	man = pivot(self, Vector3(-1.6, 0, 13))
	man.visible = false
	for s in [-1, 1]:
		var leg = pivot(man, Vector3(s * 0.13, 0.9, 0))
		h.cyl(leg, 0.1, 0.08, 0.85, "iron", Vector3(0, -0.43, 0))
		h.box(leg, Vector3(0.16, 0.1, 0.3), "wood", Vector3(0, -0.87, -0.06))
		legs.append(leg)
		h.cyl(man, 0.07, 0.05, 0.7, "cloth", Vector3(s * 0.33, 1.2, 0), Vector3(0, 0, s * 0.12))
		h.ball(man, 0.06, "skin", Vector3(s * 0.38, 0.82, 0))
	h.cyl(man, 0.27, 0.2, 0.7, "cloth", Vector3(0, 1.25, 0))
	var head = pivot(man, Vector3(0, 1.8, 0))
	h.ball(head, 0.17, "skin", Vector3.ZERO)
	h.ball(head, 0.175, "wood", Vector3(0, 0.06, 0.04))
	cam = Camera3D.new()
	cam.fov = 60
	add_child(cam)
	cam.position = Vector3(5, 3, 20)
	cam.make_current()
	wind = AudioStreamPlayer.new()
	wind.stream = h.synth(3.0, func(x): return (randf() - 0.5) * 0.4 * (0.6 + 0.4 * sin(TAU * x / 3.0)), true)
	add_child(wind)
	# poora sequence
	var tw = create_tween()
	tw.tween_property(car, "position:x", -1.0, 3.0).set_trans(Tween.TRANS_SINE)
	tw.tween_property(cardoor, "rotation:y", 1.2, 0.5)
	tw.tween_callback(func(): man.visible = true)
	tw.tween_property(man, "position", Vector3(-1.2, 0, 11.8), 1.0)
	tw.tween_property(head, "rotation:y", 1.1, 0.7)
	tw.tween_property(head, "rotation:y", -1.1, 1.2)
	tw.tween_property(head, "rotation:y", 0.0, 0.6)
	tw.tween_callback(func(): h.say("cut1"))
	walk(tw, Vector3(0, 0, 10), 2.5)
	tw.tween_callback(func():
		h.play("creak")
		wind.play())
	tw.tween_property(leaves[0], "rotation:y", 1.6, 1.5)
	tw.parallel().tween_property(leaves[1], "rotation:y", -1.6, 1.5)
	walk(tw, Vector3(0, 0, -1), 6.0)
	tw.tween_callback(func(): h.say("cut2"))
	walk(tw, Vector3(0, 0, -4.8), 2.5)
	tw.tween_callback(func(): h.play("creak"))
	tw.tween_property(door, "rotation:y", 1.6, 1.2)
	walk(tw, Vector3(0, 0, -7.5), 2.0)
	tw.tween_callback(func(): h.play("creak"))
	tw.tween_property(door, "rotation:y", 0.0, 0.8)
	tw.tween_interval(0.8)
	tw.tween_callback(h.end_intro)

func walk(tw, pos, dur):
	tw.tween_callback(func(): walking = true)
	tw.tween_property(man, "position", pos, dur)
	tw.tween_callback(func(): walking = false)

func _process(delta):
	t += delta
	for i in 2:
		legs[i].rotation.x = sin(t * 6.0 + i * PI) * 0.5 if walking else 0.0
	var look = car.position
	var want = Vector3(4, 2.5, 18)
	if man.visible:
		look = man.position
		want = Vector3(man.position.x + 2.0, 2.6, max(man.position.z + 4.5, 0.0))
	cam.position = cam.position.lerp(want, delta * 1.5)
	cam.look_at(to_global(look + Vector3(0, 1.3, 0)))