extends Node3D
const START := Vector3(-8, 0.05, -3)
const WP := [Vector3(-7,0,-5),Vector3(-3,0,-5),Vector3(0,0,-5),Vector3(0,0,5),Vector3(-3,0,5),Vector3(-7,0,5),Vector3(3.2,0,5),Vector3(6,0,3),Vector3(10.4,0,5),Vector3(10.4,3.6,-2),Vector3(6,3.6,-6),Vector3(0,0,-8.5)]
const EDGES := [[0,1],[1,2],[2,3],[3,4],[4,5],[3,6],[6,7],[7,8],[8,9],[9,10],[2,11],[6,8]]
var wall: Material; var wood: Material; var rust: Material; var cloth: Material; var brass: Material; var dark: Material
var player: CharacterBody3D; var cam: Camera3D; var torch: SpotLight3D
var enemy: Node3D; var limbs := []; var path := []; var chasing := false
var inv := {}; var day := 1; var hidden := false; var crouch := false; var done := false
var move_id := -1; var look_id := -1; var origin := Vector2.ZERO; var move := Vector2.ZERO
var ui: CanvasLayer; var hint: Label; var day_l: Label; var red: ColorRect; var btns := {}
var step_t := 0.0; var safe_t := 3.0; var t := 0.0; var back := Vector3.ZERO; var lamps := []

func mat(c: Color, seed_: int, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var n := FastNoiseLite.new()
	n.seed = seed_
	n.frequency = 0.04
	var g := Gradient.new()
	g.set_color(0, c.darkened(0.45))
	g.set_color(1, c.lightened(0.12))
	for is_normal in [false, true]:
		var tx := NoiseTexture2D.new()
		tx.noise = n
		tx.seamless = true
		if is_normal:
			tx.as_normal_map = true
			m.normal_enabled = true
			m.normal_texture = tx
		else:
			tx.color_ramp = g
			m.albedo_texture = tx
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE*0.5
	m.metallic = metal
	m.roughness = 0.8
	return m

func box(parent: Node, size: Vector3, pos: Vector3, m: Material, solid := true) -> Node3D:
	var root: Node3D = StaticBody3D.new() if solid else Node3D.new()
	root.position = pos
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	root.add_child(mi)
	if solid:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		root.add_child(cs)
	parent.add_child(root)
	return root

# wall along X or Z, with 2.4 m high door gaps: [[centre, width]]
func run_wall(along_x: bool, fixed: float, a: float, b: float, y: float, h: float, gaps := []) -> void:
	var cur := a
	for gap in gaps + [[b, 0.0]]:
		var e: float = gap[0]-gap[1]/2.0
		_seg(along_x, fixed, cur, e, y, h)
		if gap[1] > 0.0:
			_seg(along_x, fixed, e, e+gap[1], y+2.4, h-2.4)
		cur = e+gap[1]

func _seg(along_x: bool, f: float, a: float, b: float, y: float, h: float) -> void:
	if b-a < 0.01: return
	var c := (a+b)/2.0
	box(self, Vector3(b-a,h,0.3) if along_x else Vector3(0.3,h,b-a), Vector3(c,y+h/2,f) if along_x else Vector3(f,y+h/2,c), wall)

func use(body: Node, tip: String, f: Callable) -> void:
	body.set_meta("tip", tip)
	body.set_meta("act", f)

func door(hinge: Vector3, along_x: bool, w: float, turn: float, need: Array, m: Material) -> void:
	var p := Node3D.new()
	p.position = hinge
	add_child(p)
	var mid := Vector3(w/2,1.2,0) if along_x else Vector3(0,1.2,w/2)
	var b := box(p, Vector3(w,2.4,0.12) if along_x else Vector3(0.12,2.4,w), mid, m)
	for y in [0.55,-0.55]:
		box(b, Vector3(w*0.7,0.8,0.18) if along_x else Vector3(0.18,0.8,w*0.7), Vector3(0,y,0), wood, false)
	for side in [-0.13,0.13]:
		box(b, Vector3(0.08,0.2,0.08), Vector3(w*0.35,0,side) if along_x else Vector3(side,0,w*0.35), brass, false)
	use(b, "Door", func():
		for k in need:
			if not inv.has(k):
				say("Taala laga hai. Chahiye: " + k)
				return
		if need.size() > 0: SoundManager.play("clank")
		SoundManager.play("door")
		var open: bool = not p.get_meta("open", false)
		p.set_meta("open", open)
		create_tween().tween_property(p, "rotation:y", turn if open else 0.0, 0.7)
		if "Crowbar" in need: finish("AZAADI! Aap haveli se bach nikle."))

func item(id: String, pos: Vector3) -> void:
	var b := box(self, Vector3(0.45,0.15,0.2), pos, brass)
	box(b, Vector3(0.12,0.16,0.4), Vector3(0.18,0,0), brass, false)
	use(b, id, func():
		inv[id] = true
		SoundManager.play("key")
		say(id + " mil gaya!")
		b.queue_free())

func prop(path_: String, pos: Vector3, height: float) -> bool:
	if not ResourceLoader.exists(path_): return false
	var res = load(path_)
	if not res is PackedScene: return false
	var n: Node3D = res.instantiate()
	add_child(n)
	var bounds := AABB()
	var first := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var a: AABB = n.global_transform.affine_inverse() * mi.global_transform * mi.get_aabb()
		bounds = a if first else bounds.merge(a)
		first = false
	if first:
		n.queue_free()
		return false
	n.scale = Vector3.ONE * (height / maxf(bounds.size.y, 0.01))
	n.position = pos - Vector3(0, bounds.position.y*n.scale.y, 0)
	return true

func lamp(pos: Vector3) -> void:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = Color(1,0.6,0.25)
	l.omni_range = 9
	add_child(l)
	lamps.append(l)
	if not prop("res://assets/models/lantern.glb", pos-Vector3(0,0.3,0), 0.6):
		box(self, Vector3(0.2,0.06,0.2), pos+Vector3(0,0.2,0), rust, false)
		box(self, Vector3(0.2,0.06,0.2), pos-Vector3(0,0.2,0), rust, false)
		for x in [-0.08,0.08]:
			box(self, Vector3(0.02,0.4,0.02), pos+Vector3(x,0,0), rust, false)

func wardrobe(pos: Vector3, face: float) -> void:
	var b := box(self, Vector3(1.4,2.3,0.8), pos+Vector3(0,1.15,0), wood)
	for x in [-0.34,0.34]:
		box(b, Vector3(0.62,2.0,0.06), Vector3(x,0,face*0.43), dark, false)
		box(b, Vector3(0.05,0.2,0.06), Vector3(x*0.2,0,face*0.48), brass, false)
	use(b, "Wardrobe (chhupo)", func():
		hidden = true
		back = player.position
		player.position = pos+Vector3(0,0.05,face*0.6))

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	wall = mat(Color(0.45,0.4,0.34),1); wood = mat(Color(0.35,0.19,0.09),2); rust = mat(Color(0.4,0.22,0.12),3,0.6)
	cloth = mat(Color(0.45,0.08,0.09),4); brass = mat(Color(0.8,0.62,0.2),5,0.7); dark = mat(Color(0.07,0.05,0.07),6)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color.BLACK
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.25,0.27,0.4)
	env.environment.ambient_light_energy = 0.6
	add_child(env)
	box(self, Vector3(24,0.2,20), Vector3(0,-0.1,0), wood)
	box(self, Vector3(14,0.2,20), Vector3(-5,3.7,0), wood)
	box(self, Vector3(10,0.2,20), Vector3(7,7.3,0), wood)
	run_wall(false,-12,-10,10,0,3.6)
	run_wall(false,12,-10,10,0,7.2)
	run_wall(true,10,-12,12,0,7.2)
	run_wall(true,-10,-12,12,0,7.2,[[0,2.0]])
	run_wall(false,-2,-10,10,0,3.6,[[-5,1.4],[5,1.4]])
	run_wall(false,2,-10,10,0,7.2,[[5,1.4]])
	run_wall(true,0,-12,-2,0,3.6)
	door(Vector3(-2,0,-5.7),false,1.4,-PI/2,[],wood)
	door(Vector3(-2,0,4.3),false,1.4,-PI/2,[],wood)
	door(Vector3(2,0,4.3),false,1.4,PI/2,[],wood)
	door(Vector3(-1,0,-10),true,2.0,PI/2,["Master Key","Crowbar"],rust)
	# upper study, stairs, hidden ramp, railing, windows
	box(self, Vector3(10,0.2,8), Vector3(7,3.5,-6), wood)
	for i in 14:
		box(self, Vector3(2.8,0.26,0.5), Vector3(10.45,(i+1)*3.6/14-0.13,4.75-i*0.5), wood, false)
	var ang := atan2(3.6,7.0)
	var ramp := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(2.8,0.2,sqrt(62.0))
	cs.shape = sh
	ramp.add_child(cs)
	ramp.position = Vector3(10.45,1.8-0.1/cos(ang),1.5)
	ramp.rotation.x = ang
	add_child(ramp)
	door(Vector3(9,3.6,-2),true,2.9,PI/2,["Study Key"],rust)
	box(self, Vector3(7,0.1,0.15), Vector3(5.5,4.7,-2), wood)
	for i in 15:
		box(self, Vector3(0.08,1.1,0.08), Vector3(2.2+i*0.48,4.15,-2), wood)
	for p in [Vector3(5,5.3,-9.8),Vector3(9,5.3,-9.8),Vector3(7,4,9.8)]:
		var glass := StandardMaterial3D.new()
		glass.uv1_triplanar = true; glass.uv1_world_triplanar = true
		glass.albedo_color = Color(0.1,0.18,0.35); glass.emission_enabled = true; glass.emission = glass.albedo_color
		box(self, Vector3(1.5,1.4,0.06), p, glass, false)
		box(self, Vector3(0.08,1.5,0.1), p, wood, false)
		box(self, Vector3(1.6,0.08,0.1), p, wood, false)
	# bed, table, chair
	box(self, Vector3(2.2,0.35,3), Vector3(-10.4,0.4,-7.8), wood)
	box(self, Vector3(2,0.25,2.8), Vector3(-10.4,0.7,-7.8), wall, false)
	box(self, Vector3(2.05,0.1,1.8), Vector3(-10.4,0.86,-7.3), cloth, false)
	for x in [-11.45,-9.35]:
		for z in [-9.25,-6.35]:
			box(self, Vector3(0.14,1.8,0.14), Vector3(x,0.9,z), wood)
	for x in [-10.85,-9.95]:
		var pil := box(self, Vector3.ONE*0.01, Vector3(x,0.95,-8.8), wood, false)
		var cap := MeshInstance3D.new()
		cap.mesh = CapsuleMesh.new()
		cap.mesh.radius = 0.2; cap.mesh.height = 0.8
		cap.rotation.z = PI/2; cap.material_override = wall
		pil.add_child(cap)
	for tp in [Vector3(-8,0,7.5),Vector3(6,3.6,-8)]:
		box(self, Vector3(1.8,0.12,1), tp+Vector3(0,0.85,0), wood)
		for x in [-0.8,0.8]:
			for z in [-0.4,0.4]:
				box(self, Vector3(0.1,0.8,0.1), tp+Vector3(x,0.4,z), wood)
	if not prop("res://assets/models/chair.glb", Vector3(-6.5,0,7.5), 1.0):
		box(self, Vector3(0.6,0.1,0.6), Vector3(-6.5,0.5,7.5), wood)
		box(self, Vector3(0.6,0.7,0.08), Vector3(-6.5,0.9,7.8), wood, false)
		for x in [-0.25,0.25]:
			for z in [-0.25,0.25]:
				box(self, Vector3(0.07,0.5,0.07), Vector3(-6.5+x,0.25,7.5+z), wood, false)
	wardrobe(Vector3(-5,0,-9.4),1); wardrobe(Vector3(5,0,9.4),-1); wardrobe(Vector3(3,3.6,-9.4),1)
	item("Study Key", Vector3(-8,1.0,7.5))
	item("Master Key", Vector3(5.6,4.6,-8))
	item("Crowbar", Vector3(11,3.75,-9))
	for p in [Vector3(-7,2.6,-9.5),Vector3(-7,2.6,9.5),Vector3(-1.6,2.6,0),Vector3(11.5,2.8,7),Vector3(2.5,6,2),Vector3(11.5,5.8,-6),Vector3(7,2.7,-9.5)]:
		lamp(p)
	_player(); _enemy(); _hud()

func _player() -> void:
	player = CharacterBody3D.new()
	var cs := CollisionShape3D.new()
	var c := CapsuleShape3D.new()
	c.radius = 0.3; c.height = 1.5
	cs.shape = c
	cs.position.y = 0.75
	player.add_child(cs)
	player.floor_snap_length = 0.4
	player.position = START
	add_child(player)
	cam = Camera3D.new()
	cam.position.y = 1.55
	cam.fov = 72
	player.add_child(cam)
	torch = SpotLight3D.new()
	torch.spot_range = 14; torch.spot_angle = 32; torch.light_energy = 2.0
	cam.add_child(torch)

func _enemy() -> void:
	enemy = Node3D.new()
	enemy.position = WP[7]
	add_child(enemy)
	var robe := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.2; cm.bottom_radius = 0.6; cm.height = 1.5
	robe.mesh = cm; robe.position.y = 0.8; robe.material_override = dark
	enemy.add_child(robe)
	var head := MeshInstance3D.new()
	head.mesh = SphereMesh.new()
	head.mesh.radius = 0.22; head.mesh.height = 0.5
	head.position.y = 1.75; head.material_override = wall
	enemy.add_child(head)
	for x in [-0.08,0.08]:
		var eye := StandardMaterial3D.new()
		eye.uv1_triplanar = true; eye.uv1_world_triplanar = true
		eye.albedo_color = Color.RED; eye.emission_enabled = true; eye.emission = Color.RED
		box(enemy, Vector3(0.06,0.04,0.04), Vector3(x,1.8,0.21), eye, false)
	for x in [-0.35,0.35]:
		var arm := Node3D.new()
		arm.position = Vector3(x,1.45,0)
		enemy.add_child(arm)
		box(arm, Vector3(0.1,0.9,0.1), Vector3(0,-0.45,0), dark, false)
		limbs.append(arm)

func label(text: String, preset: int, off: Vector2, size: Vector2) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 26)
	ui.add_child(l)
	l.set_anchors_preset(preset)
	l.offset_left = off.x; l.offset_top = off.y
	l.offset_right = off.x+size.x; l.offset_bottom = off.y+size.y
	return l

func _hud() -> void:
	ui = CanvasLayer.new()
	ui.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(ui)
	red = ColorRect.new()
	red.color = Color(0.7,0,0,0)
	red.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(red)
	red.set_anchors_preset(Control.PRESET_FULL_RECT)
	btns.pause = label("⏸ Pause", Control.PRESET_TOP_LEFT, Vector2(48,32), Vector2(170,64))
	day_l = label("Day 1/5", Control.PRESET_TOP_RIGHT, Vector2(-218,32), Vector2(170,64))
	hint = label("", Control.PRESET_CENTER_TOP, Vector2(-330,32), Vector2(660,80))
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btns.use = label("🖐 Interact", Control.PRESET_BOTTOM_RIGHT, Vector2(-250,-300), Vector2(200,74))
	btns.crouch = label("🧎 Crouch", Control.PRESET_BOTTOM_RIGHT, Vector2(-250,-205), Vector2(200,74))
	btns.light = label("🔦 Flashlight", Control.PRESET_BOTTOM_RIGHT, Vector2(-250,-110), Vector2(200,74))
	label("+", Control.PRESET_CENTER, Vector2(-20,-20), Vector2(40,40))
	for b in btns.values():
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0,0,0,0.5)
		st.set_corner_radius_all(16)
		b.add_theme_stylebox_override("normal", st)
	say("Study Key dhoondo. Phir study se Master Key aur Crowbar lo.")

func say(text: String) -> void:
	hint.text = text
	t = 4.0

func finish(text: String) -> void:
	done = true
	say(text + " (Pause dabao: dobara khelo)")

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if not e.pressed:
			if e.index == move_id: move_id = -1; move = Vector2.ZERO
			if e.index == look_id: look_id = -1
			return
		for k in btns:
			if btns[k].get_global_rect().has_point(e.position):
				press(k)
				return
		if e.position.x < get_viewport().get_visible_rect().size.x*0.35:
			move_id = e.index; origin = e.position
		else:
			look_id = e.index
	elif e is InputEventScreenDrag and not get_tree().paused:
		if e.index == move_id:
			move = ((e.position-origin)/90.0).limit_length(1.0)
		elif e.index == look_id:
			player.rotation.y -= e.relative.x*0.005
			cam.rotation.x = clampf(cam.rotation.x-e.relative.y*0.005, -1.3, 1.3)

func press(k: String) -> void:
	if k == "pause":
		if done:
			get_tree().paused = false
			get_tree().reload_current_scene()
			return
		get_tree().paused = not get_tree().paused
		btns.pause.text = "▶ Resume" if get_tree().paused else "⏸ Pause"
	elif get_tree().paused or done:
		return
	elif k == "light":
		torch.visible = not torch.visible
	elif k == "crouch":
		crouch = not crouch
	elif hidden:
		hidden = false
		player.position = back
	else:
		var b := target()
		if b: b.get_meta("act").call()

func target() -> Object:
	var from := cam.global_position
	var q := PhysicsRayQueryParameters3D.create(from, from-cam.global_basis.z*2.8, 1, [player.get_rid()])
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	if r and r.collider.has_meta("act"): return r.collider
	return null

func nearest(p: Vector3) -> int:
	var best := 0
	for i in WP.size():
		if WP[i].distance_to(p)+absf(WP[i].y-p.y)*4 < WP[best].distance_to(p)+absf(WP[best].y-p.y)*4: best = i
	return best

func route(to: Vector3) -> Array:
	var a := nearest(enemy.position)
	var goal := nearest(to)
	var prev := {a: -1}
	var queue := [a]
	while queue.size() > 0:
		var n: int = queue.pop_front()
		for ed in EDGES:
			if n in ed:
				var m: int = ed[0]+ed[1]-n
				if not prev.has(m):
					prev[m] = n
					queue.append(m)
	var out := []
	var c := goal
	while c != -1:
		out.push_front(WP[c])
		c = prev[c]
	return out

func _physics_process(dt: float) -> void:
	if done or get_tree().paused: return
	var dir := player.basis * Vector3(move.x,0,move.y)
	var sp := 1.6 if crouch else 3.4
	if not hidden:
		player.velocity.x = dir.x*sp
		player.velocity.z = dir.z*sp
		player.velocity.y = 0.0 if player.is_on_floor() else player.velocity.y-12*dt
		player.move_and_slide()
	cam.position.y = lerpf(cam.position.y, 0.95 if crouch else 1.55, dt*8)
	step_t -= dt
	var noisy := false
	if move.length() > 0.2 and not hidden and step_t <= 0:
		step_t = 0.7 if crouch else 0.42
		SoundManager.play("step").volume_db = -12 if crouch else 0
		noisy = not crouch and move.length() > 0.8
	t -= dt
	if t < 0:
		var b := target()
		hint.text = "Bahar niklo: Interact" if hidden else (b.get_meta("tip") if b else "Saaman: " + ", ".join(inv.keys()))
	for l in lamps:
		l.light_energy = lerpf(l.light_energy, randf_range(0.8,1.6), 0.15)
	_ai(dt, noisy)

func _ai(dt: float, noisy: bool) -> void:
	safe_t -= dt
	var d := enemy.position.distance_to(player.position)
	var q := PhysicsRayQueryParameters3D.create(enemy.position+Vector3(0,1.6,0), cam.global_position, 1, [player.get_rid()])
	var sees := not hidden and safe_t < 0 and d < (6.0 if crouch else 12.0) and get_world_3d().direct_space_state.intersect_ray(q).is_empty()
	if sees:
		chasing = true
		path = [player.position] if absf(player.position.y-enemy.position.y) < 0.8 else route(player.position)
	elif noisy and d < 10:
		path = route(player.position)
	elif path.is_empty():
		chasing = false
		path = route(WP[randi() % WP.size()])
	if safe_t < 0 and not path.is_empty():
		var goal: Vector3 = path[0]
		var sp := (2.7 if chasing else 1.4) + day*0.1
		var flat := goal-enemy.position
		flat.y = 0
		if flat.length() > 0.1: enemy.rotation.y = atan2(flat.x, flat.z)
		enemy.position = enemy.position.move_toward(goal, sp*dt)
		if enemy.position.distance_to(goal) < 0.05: path.pop_front()
	var swing := sin(Time.get_ticks_msec()*0.006)
	limbs[0].rotation.x = -1.2 if chasing else swing*0.5
	limbs[1].rotation.x = -1.2 if chasing else -swing*0.5
	var near := clampf(1.0-d/9.0, 0.0, 1.0)
	SoundManager.heart.volume_db = linear_to_db(maxf(near, 0.0001))
	red.color.a = move_toward(red.color.a, near*0.35, dt)
	if d < 1.1 and not hidden and safe_t < 0:
		SoundManager.play("sting")
		red.color.a = 1.0
		day += 1
		safe_t = 5.0
		if day > 5:
			day = 5
			finish("Haveli ne aapko rakh liya...")
			return
		day_l.text = "Day %d/5" % day
		player.position = START
		enemy.position = WP[10]
		path = []
		say("Pakde gaye! Naya din shuru.")
