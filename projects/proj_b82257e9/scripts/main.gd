extends Node3D

const U = preload("res://scripts/units.gd")
const HUD = preload("res://scripts/hud.gd")
const TYPES = {
	"walker": {"hp": 2.0, "speed": 3.0, "skin": Color("7aa84a"), "cloth": Color("5a4a3a"), "size": 1.0, "damage": 1},
	"runner": {"hp": 2.0, "speed": 6.0, "skin": Color("c9b84a"), "cloth": Color("8a2f2f"), "size": 0.85, "damage": 1},
	"tank": {"hp": 30.0, "speed": 1.8, "skin": Color("4d6b3a"), "cloth": Color("33334d"), "size": 1.8, "damage": 6},
	"spitter": {"hp": 8.0, "speed": 2.5, "skin": Color("7ad1b0"), "cloth": Color("4b2a6b"), "size": 1.1, "damage": 2},
	"bomber": {"hp": 5.0, "speed": 3.8, "skin": Color("e0662f"), "cloth": Color("222222"), "size": 1.2, "damage": 5},
}

var hud
var squad := Node3D.new()
var state := "menu"
var count := 10
var gun := 1
var stage := 1
var clock := 0.0
var fire_cd := 0.0
var spawn_cd := 1.0
var gate_cd := 4.0
var boss_spawned := false
var foes: Array = []
var bullets: Array = []
var spits: Array = []
var gates: Array = []
var stripes: Array = []
var sounds := {}

func _ready() -> void:
	_build_world()
	add_child(squad)
	hud = HUD.new()
	add_child(hud)
	hud.chosen.connect(_on_choice)
	var files := {"shoot": "res://audio/shoot.wav", "boom": "res://audio/boom.wav",
		"start": "res://audio/voice/start.ogg", "boss": "res://audio/voice/boss.ogg"}
	for key in files:
		if ResourceLoader.exists(files[key]):
			var p := AudioStreamPlayer.new()
			p.stream = load(files[key])
			p.max_polyphony = 4
			add_child(p)
			sounds[key] = p
	_refresh_squad()
	hud.menu("Zombie Rush", "Shuru karo", "")

func _build_world() -> void:
	var cam := Camera3D.new()
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.fov = 50
	add_child(cam)
	cam.look_at_from_position(Vector3(0, 8, 8), Vector3(0, 0, -5))
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -30, 0)
	add_child(sun)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("8fc7e8")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.5
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	U.part(self, U.cube(Vector3(60, 0.1, 90)), Color("1d6c8f"), Vector3(0, -1.0, -30))
	U.part(self, U.cube(Vector3(8, 0.5, 70)), Color("8d97a0"), Vector3(0, -0.26, -25))
	for s in [-1.0, 1.0]:
		U.part(self, U.cube(Vector3(0.3, 0.7, 70)), Color("e8b23a"), Vector3(s * 4.1, 0.2, -25))
	for i in 14:
		stripes.append(U.part(self, U.cube(Vector3(0.12, 0.02, 2)), Color.WHITE, Vector3(0, 0.01, 8 - i * 4)))

func _on_choice(i: int) -> void:
	if state == "shop":
		if i == 0:
			count = mini(count + 10, 200)
		else:
			gun = mini(gun + 1, 4)
	elif state == "over":
		count = 10
		gun = 1
	_start_stage()

func _start_stage() -> void:
	for list in [foes, bullets, spits, gates]:
		for item in list:
			item.node.queue_free()
		list.clear()
	clock = 0.0
	spawn_cd = 1.0
	gate_cd = 4.0
	boss_spawned = false
	squad.position.x = 0
	_refresh_squad()
	state = "play"
	_voice("start", "Stage %d. Sab tayyar ho jao!" % stage)

func _voice(key: String, text: String) -> void:
	hud.say(text)
	_sound(key)

func _sound(key: String) -> void:
	if sounds.has(key):
		sounds[key].play()

func _label3d(parent: Node3D, pos: Vector3, text: String) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.position = pos
	l.font_size = 96
	l.outline_size = 24
	l.pixel_size = 0.007
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	parent.add_child(l)
	return l

func _refresh_squad() -> void:
	for c in squad.get_children():
		c.queue_free()
	var face: Texture2D = null
	if ResourceLoader.exists("res://assets/face.png"):
		face = load("res://assets/face.png")
	for i in mini(count, 30):
		var s := U.human(Color("f1c9a0"), Color("2a5fc0"), false)
		var r := sqrt(float(i)) * 0.38
		s.position = Vector3(cos(i * 2.4) * r, 0, sin(i * 2.4) * r * 0.7)
		if face:
			var photo := Sprite3D.new()
			photo.texture = face
			photo.pixel_size = 0.5 / face.get_height()
			photo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			photo.position = Vector3(0, 1.35, 0.25)
			s.add_child(photo)
		squad.add_child(s)
	_label3d(squad, Vector3(0, 2.3, 0), str(count))

func _spawn_foe(kind: String, x: float) -> void:
	var t: Dictionary = TYPES[kind]
	var n := U.human(t.skin, t.cloth, true)
	n.scale = Vector3.ONE * t.size
	n.position = Vector3(x, 0, -35 - randf() * 3)
	add_child(n)
	var f := {"node": n, "kind": kind, "hp": t.hp, "speed": t.speed, "damage": t.damage,
		"radius": 0.35 * t.size, "cd": 2.0, "boss": false, "label": null}
	if kind == "tank" or kind == "spitter":
		f.label = _label3d(n, Vector3(0, 1.9, 0), "")
	foes.append(f)

func _spawn_boss() -> void:
	boss_spawned = true
	var queen := stage % 2 == 0
	var n := U.human(Color("b05ac0") if queen else Color("557a2e"), Color("3a1010"), true)
	n.scale = Vector3.ONE * 3.2
	n.position = Vector3(0, 0, -35)
	add_child(n)
	foes.append({"node": n, "kind": "queen" if queen else "giant", "hp": 150.0 + stage * 100.0,
		"speed": 2.0, "damage": 10, "radius": 1.3, "cd": 3.0, "summon": 5.0, "charge": 0.0,
		"boss": true, "label": _label3d(n, Vector3(0, 1.9, 0), "")})
	_voice("boss", "Savdhaan! Boss aa gaya!")

func _spawn_gate() -> void:
	var root := Node3D.new()
	root.position.z = -30
	add_child(root)
	var g := {"node": root, "sides": [], "used": false}
	for i in 2:
		var mul := randf() < 0.15
		var v := randi_range(-8, -3) if randf() < 0.45 else randi_range(3, 8)
		var x := -2.0 + i * 4.0
		var side := {"mul": mul, "v": float(v),
			"panel": U.part(root, U.cube(Vector3(3.6, 1.4, 0.1)), Color.WHITE, Vector3(x, 0.8, 0)),
			"label": _label3d(root, Vector3(x, 1.1, 0.2), "")}
		_paint(side)
		g.sides.append(side)
	gates.append(g)

func _paint(s: Dictionary) -> void:
	var good: bool = s.mul or s.v >= 0
	s.panel.material_override = U.mat(Color(0.1, 0.5, 1, 0.55) if good else Color(1, 0.2, 0.2, 0.55))
	s.label.text = "x2" if s.mul else "%+d" % int(s.v)

func _hurt(amount: int) -> void:
	count = maxi(count - amount, 0)
	Input.vibrate_handheld(80)
	_refresh_squad()

func _walk(n: Node3D, rate: float) -> void:
	if n.has_node("LegL"):
		var a := sin(clock * rate) * 0.6
		n.get_node("LegL").rotation.x = a
		n.get_node("LegR").rotation.x = -a

func _unhandled_input(event: InputEvent) -> void:
	if state == "play" and event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		squad.position.x += event.relative.x * 9.0 / get_viewport().get_visible_rect().size.x

func _process(delta: float) -> void:
	if state != "play":
		return
	delta = minf(delta, 0.05)
	clock += delta
	squad.position.x = clampf(squad.position.x + Input.get_axis("ui_left", "ui_right") * 7 * delta, -3.2, 3.2)
	for s in stripes:
		s.position.z = wrapf(s.position.z + 5 * delta, -46, 10)
	for s in squad.get_children():
		if s is Node3D:
			_walk(s, 10)
	_shoot(delta)
	_spawn(delta)
	_move_bullets(delta)
	_move_foes(delta)
	if state != "play":
		return
	_move_spits(delta)
	_move_gates(delta)
	hud.info.text = "Stage %d   Soldiers %d   Gun %d" % [stage, count, gun]
	if count <= 0:
		state = "over"
		hud.menu("Squad khatam!", "Dobara khelo", "")

func _shoot(delta: float) -> void:
	fire_cd -= delta
	if fire_cd > 0:
		return
	fire_cd = 0.22 - gun * 0.03
	var streams := mini(gun + int(count / 12.0), 5)
	var dmg := maxf(1.0, count / float(streams) / 4.0) * (1.0 + gun * 0.25)
	for i in streams:
		var pos := Vector3(squad.position.x + (i - (streams - 1) / 2.0) * 0.35, 0.9, -0.8)
		bullets.append({"node": U.part(self, U.cube(Vector3(0.1, 0.1, 0.5)), Color("ffe27a"), pos), "dmg": dmg})
	_sound("shoot")

func _spawn(delta: float) -> void:
	gate_cd -= delta
	if clock < 30 + stage * 3:
		spawn_cd -= delta
		if spawn_cd <= 0 and foes.size() < 45:
			spawn_cd = maxf(0.6, 1.7 - stage * 0.1)
			var kinds := ["walker", "walker", "runner", "tank", "spitter", "bomber"]
			var kind: String = kinds[randi() % mini(2 + stage, kinds.size())]
			var x := randf_range(-3, 3)
			for i in (2 + int(stage / 2.0) if kind == "walker" else 1):
				_spawn_foe(kind, clampf(x + i * 0.7, -3.5, 3.5))
		if gate_cd <= 0:
			gate_cd = 7.0
			_spawn_gate()
	elif not boss_spawned:
		_spawn_boss()

func _move_bullets(delta: float) -> void:
	for i in range(bullets.size() - 1, -1, -1):
		var b: Dictionary = bullets[i]
		var p: Vector3 = b.node.position
		p.z -= 30 * delta
		b.node.position = p
		var hit := p.z < -40
		for f in foes:
			if f.hp > 0 and absf(p.x - f.node.position.x) < f.radius + 0.1 and absf(p.z - f.node.position.z) < 0.9:
				f.hp -= b.dmg
				hit = true
				break
		for g in gates:
			if not hit and not g.used and absf(p.z - g.node.position.z) < 0.9:
				var side: Dictionary = g.sides[0 if p.x < 0 else 1]
				if not side.mul:
					side.v = minf(side.v + 0.2, 20.0)
					_paint(side)
				hit = true
		if hit:
			b.node.queue_free()
			bullets.remove_at(i)

func _move_foes(delta: float) -> void:
	for i in range(foes.size() - 1, -1, -1):
		var f: Dictionary = foes[i]
		var n: Node3D = f.node
		if f.hp <= 0:
			if f.kind == "bomber":
				for other in foes:
					if other != f and n.position.distance_to(other.node.position) < 3:
						other.hp -= 10
				_sound("boom")
				Input.vibrate_handheld(120)
			n.queue_free()
			foes.remove_at(i)
			if f.boss:
				state = "shop"
				stage += 1
				hud.menu("Stage clear!", "+10 soldiers", "Gun upgrade")
				return
			continue
		if f.label:
			f.label.text = str(ceili(f.hp))
		f.cd -= delta
		var speed: float = f.speed
		var stop := -100.0
		if f.kind == "spitter":
			stop = -11.0
		elif f.kind == "queen":
			stop = -14.0
		elif f.kind == "giant":
			if f.cd <= 0:
				f.cd = 4.0
				f.charge = 1.0
				hud.say("Boss hamla kar raha hai!")
			if f.charge > 0:
				f.charge -= delta
				speed = 9.0
		if stop > -100 and n.position.z >= stop:
			speed = 0.0
			if f.cd <= 0:
				f.cd = 1.3 if f.boss else 2.5
				var from := n.position + Vector3(0, 1.2 * n.scale.y, 0)
				var ball := U.part(self, U.ball(0.25), Color("8cff3a"), from)
				spits.append({"node": ball, "vel": (Vector3(squad.position.x, 0.8, 0) - from).normalized() * 10})
		if f.kind == "queen":
			f.summon -= delta
			if f.summon <= 0:
				f.summon = 6.0
				_spawn_foe("runner", -2)
				_spawn_foe("runner", 2)
		n.position.z += speed * delta
		_walk(n, speed * 3)
		if n.position.z > -10 and not f.boss:
			n.position.x = move_toward(n.position.x, squad.position.x, delta)
		if f.boss and n.position.z > -1:
			_hurt(f.damage)
			n.position.z = -22
		elif not f.boss and n.position.z > -0.6 and absf(n.position.x - squad.position.x) < 1.2 + f.radius:
			_hurt(f.damage)
			n.queue_free()
			foes.remove_at(i)
		elif n.position.z > 4:
			n.queue_free()
			foes.remove_at(i)

func _move_spits(delta: float) -> void:
	for i in range(spits.size() - 1, -1, -1):
		var s: Dictionary = spits[i]
		s.node.position += s.vel * delta
		if s.node.position.z > -0.3:
			if absf(s.node.position.x - squad.position.x) < 1.1:
				_hurt(2)
			s.node.queue_free()
			spits.remove_at(i)

func _move_gates(delta: float) -> void:
	for i in range(gates.size() - 1, -1, -1):
		var g: Dictionary = gates[i]
		g.node.position.z += 4 * delta
		if not g.used and g.node.position.z >= 0:
			g.used = true
			var s: Dictionary = g.sides[0 if squad.position.x < 0 else 1]
			count = clampi(count * 2 if s.mul else count + int(s.v), 0, 200)
			g.node.hide()
			_refresh_squad()
		if g.node.position.z > 2:
			g.node.queue_free()
			gates.remove_at(i)