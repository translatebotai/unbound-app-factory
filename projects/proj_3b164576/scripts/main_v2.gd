extends "res://scripts/main.gd"
const LINES := ["I see you...", "Do you want to play hide and seek?", "Where are you hiding?"]
var cutscene := false
var doors := []
var pots := []
var sub: Label
var black: ColorRect
var big: Label
var lost := 0.0
var stuck := 0.0
var sub_t := 0.0
var plank: RigidBody3D
var plank_on := true
var lock_on := true
var padlock: Node3D

func _ready() -> void:
	super._ready()
	SoundManager.chase.volume_db = -80
	red.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sub = label("", Control.PRESET_CENTER_BOTTOM, Vector2(-350,-90), Vector2(700,60))
	black = ColorRect.new()
	black.color = Color.BLACK
	black.modulate.a = 0
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(black)
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	big = label("", Control.PRESET_CENTER, Vector2(-450,-100), Vector2(900,200))
	big.add_theme_font_size_override("font_size", 72)
	big.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ui.move_child(btns.pause, -1)
	_plank()
	_container(Vector3(-11,0,7), "crate", "Study Key")
	_container(Vector3(7.5,3.6,-9.3), "chest", "Master Key")
	_container(Vector3(8,0,-9.4), "drawer", "Brass Key")
	for p in [Vector3(-3,0,-4), Vector3(1.2,0,0), Vector3(6,0,0), Vector3(-7.6,0.91,7.5), Vector3(-8.5,0.91,7.4)]:
		_pot(p)

# keys now start inside containers
func item(id: String, pos: Vector3) -> void:
	if id == "Crowbar":
		super.item(id, pos)

func _spawn(id: String, pos: Vector3) -> void:
	super.item(id, pos)

func _container(pos: Vector3, kind: String, id: String) -> void:
	var b := box(self, Vector3(1.0,0.8,0.6), pos+Vector3(0,0.4,0), wood)
	var part: Node3D
	if kind == "drawer":
		part = box(b, Vector3(0.85,0.25,0.55), Vector3(0,0.15,0.06), rust, false)
	else:
		part = Node3D.new()
		part.position = Vector3(0,0.4,-0.3)
		b.add_child(part)
		box(part, Vector3(1.05,0.1,0.65), Vector3(0,0.05,0.3), rust, false)
	use(b, "Kholo: " + kind, func():
		if b.get_meta("open", false): return
		b.set_meta("open", true)
		SoundManager.play("door")
		if kind == "drawer":
			create_tween().tween_property(part, "position:z", 0.55, 0.5)
			_spawn(id, pos+Vector3(0,0.72,0.55))
		else:
			create_tween().tween_property(part, "rotation:x", -1.9, 0.6)
			_spawn(id, pos+Vector3(0,1.0,0.1)))

func _pot(pos: Vector3) -> void:
	var n := MeshInstance3D.new()
	var m := CylinderMesh.new()
	m.top_radius = 0.09
	m.bottom_radius = 0.16
	m.height = 0.35
	n.mesh = m
	n.material_override = brass
	n.position = pos+Vector3(0,0.18,0)
	add_child(n)
	pots.append({"n": n, "pos": pos, "done": false})

func _noise(pos: Vector3) -> void:
	var ring := MeshInstance3D.new()
	var m := TorusMesh.new()
	m.inner_radius = 0.4
	m.outer_radius = 0.48
	ring.mesh = m
	ring.material_override = brass
	ring.position = pos+Vector3(0,0.1,0)
	add_child(ring)
	var tw := create_tween()
	tw.tween_property(ring, "scale", Vector3(6,1,6), 0.8)
	tw.tween_callback(ring.queue_free)
	if not chasing:
		path = _trim(route(pos))

func door(hinge: Vector3, along_x: bool, w: float, turn: float, need: Array, m: Material) -> void:
	super.door(hinge, along_x, w, turn, need, m)
	var p = get_child(get_child_count()-1)
	var body = p.get_child(0)
	var d := {"p": p, "turn": turn, "need": need, "center": body.global_position}
	doors.append(d)
	use(body, "Door", func(): _door_use(d))

func _swing(d: Dictionary, open: bool) -> void:
	d.p.set_meta("open", open)
	SoundManager.play("door")
	create_tween().tween_property(d.p, "rotation:y", d.turn if open else 0.0, 0.5)

func _door_use(d: Dictionary) -> void:
	if "Crowbar" in d.need:
		if plank_on:
			say("Pehle takhta ukhaado (Crowbar).")
		elif lock_on:
			if inv.has("Brass Key"):
				lock_on = false
				padlock.queue_free()
				SoundManager.play("clank")
				say("Padlock khul gaya!")
			else:
				say("Bhaari padlock. Chahiye: Brass Key")
		elif inv.has("Master Key"):
			_swing(d, true)
			finish("AZAADI!\nAap bach nikle.")
		else:
			say("Aakhri taala. Chahiye: Master Key")
		return
	var inside := player.position.y > 3.0 and player.position.z < -2.0
	for k in d.need:
		if not inv.has(k) and not inside:
			say("Taala laga hai. Chahiye: " + k)
			return
	_swing(d, not d.p.get_meta("open", false))

func _plank() -> void:
	plank = RigidBody3D.new()
	plank.freeze = true
	plank.position = Vector3(0,1.5,-9.7)
	add_child(plank)
	box(plank, Vector3(2.6,0.25,0.1), Vector3.ZERO, wood, false)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(2.6,0.25,0.1)
	cs.shape = sh
	plank.add_child(cs)
	padlock = box(self, Vector3(0.3,0.35,0.15), Vector3(0.6,1.05,-9.85), brass, false)
	use(plank, "Nailed Plank", func():
		if not plank_on: return
		if not inv.has("Crowbar"):
			say("Keelon se jada hai. Chahiye: Crowbar")
			return
		plank_on = false
		plank.freeze = false
		plank.apply_central_impulse(Vector3(0,0,1.5))
		await get_tree().create_timer(0.5).timeout
		SoundManager.play("thud")
		_noise(Vector3(0,0,-9)))

func _enemy() -> void:
	super._enemy()
	box(limbs[1], Vector3(0.07,0.07,0.7), Vector3(0,-0.9,0.3), wood, false)
	box(limbs[1], Vector3(0.06,0.3,0.25), Vector3(0,-0.85,0.65), rust, false)

# skip a waypoint she has already passed, so she never walks back and forth on stairs
func _trim(r: Array) -> Array:
	while r.size() > 1 and Geometry3D.get_closest_point_to_segment(enemy.position, r[0], r[1]).distance_to(enemy.position) < 0.5:
		r.pop_front()
	return r

func _physics_process(dt: float) -> void:
	if cutscene or done or get_tree().paused: return
	super._physics_process(dt)
	sub_t -= dt
	if sub_t < 0: sub.text = ""
	for q in pots:
		var diff: Vector3 = q.pos-player.position
		if not q.done and not hidden and not crouch and move.length() > 0.2 and absf(diff.y) < 1.2 and Vector2(diff.x,diff.z).length() < 1.0:
			q.done = true
			SoundManager.play("crash")
			var tw := create_tween().set_parallel()
			tw.tween_property(q.n, "position:y", q.pos.y-player.position.y*0+0.1 if q.pos.y < 0.5 else 0.1, 0.4)
			tw.tween_property(q.n, "rotation:z", PI/2, 0.4)
			_noise(Vector3(q.pos.x, player.position.y, q.pos.z))

func _ai(dt: float, noisy: bool) -> void:
	safe_t -= dt
	var d := enemy.position.distance_to(player.position)
	var ray := PhysicsRayQueryParameters3D.create(enemy.position+Vector3(0,1.6,0), cam.global_position, 1, [player.get_rid()])
	var sees := not hidden and safe_t < 0 and d < (6.0 if crouch else 12.0) and get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
	lost = 3.0 if sees else (0.0 if hidden else lost-dt)
	if sees and not chasing:
		chasing = true
		SoundManager.play("sting")
		SoundManager.play("whisper").pitch_scale = 0.75
		sub.text = LINES.pick_random()
		sub_t = 3.0
	elif chasing and lost <= 0:
		chasing = false
		path = []
	if sees and absf(player.position.y-enemy.position.y) < 0.8:
		path = [player.position]
	elif chasing or (noisy and d < 10):
		path = _trim(route(player.position))
	elif path.is_empty():
		path = _trim(route(WP[randi() % WP.size()]))
	for dr in doors:
		if not "Crowbar" in dr.need and not dr.p.get_meta("open", false) and enemy.position.distance_to(dr.center-Vector3(0,1.2,0)) < 1.6:
			_swing(dr, true)
			if not dr.need.is_empty():
				get_tree().create_timer(3.0).timeout.connect(_swing.bind(dr, false))
	if safe_t < 0 and not path.is_empty():
		var goal: Vector3 = path[0]
		var before := enemy.position
		var flat := goal-before
		if Vector2(flat.x,flat.z).length() > 0.1: enemy.rotation.y = atan2(flat.x, flat.z)
		enemy.position = before.move_toward(goal, ((2.7 if chasing else 1.4)+day*0.1)*dt)
		stuck = stuck+dt if before.distance_to(enemy.position)/dt < 0.15 else 0.0
		if stuck > 2.0:
			stuck = 0.0
			enemy.position = goal
		if enemy.position.distance_to(goal) < 0.05: path.pop_front()
	var swing := sin(Time.get_ticks_msec()*0.006)
	limbs[0].rotation.x = -1.2 if chasing else swing*0.5
	limbs[1].rotation.x = -1.6 if chasing else -swing*0.5
	var near := clampf(1.0-d/9.0, 0.0, 1.0)
	SoundManager.heart.volume_db = linear_to_db(maxf(near, 0.0001))
	SoundManager.heart.pitch_scale = 1.6 if chasing else 1.0
	SoundManager.chase.volume_db = move_toward(SoundManager.chase.volume_db, -4.0 if chasing else -80.0, dt*40)
	red.color.a = move_toward(red.color.a, near*0.35, dt)
	if d < 1.2 and not hidden and safe_t < 0 and absf(player.position.y-enemy.position.y) < 1.0:
		_caught()

func _caught() -> void:
	cutscene = true
	chasing = false
	move = Vector2.ZERO
	move_id = -1
	look_id = -1
	sub.text = ""
	SoundManager.chase.volume_db = -80
	SoundManager.heart.volume_db = -80
	var to := enemy.position-player.position
	enemy.rotation.y = atan2(-to.x, -to.z)
	var yaw := player.rotation.y+wrapf(atan2(-to.x,-to.z)-player.rotation.y, -PI, PI)
	var pitch := atan2(enemy.position.y+1.75-cam.global_position.y, maxf(Vector2(to.x,to.z).length(), 0.3))
	var tw := create_tween().set_parallel()
	tw.tween_property(player, "rotation:y", yaw, 0.2)
	tw.tween_property(cam, "rotation:x", pitch, 0.2)
	tw.tween_property(cam, "fov", 45.0, 0.3)
	SoundManager.play("scream")
	limbs[1].rotation.x = -2.9
	var hit := create_tween()
	hit.tween_interval(0.3)
	hit.tween_property(limbs[1], "rotation:x", -0.3, 0.15)
	hit.tween_callback(func():
		red.color.a = 0.8
		SoundManager.play("thud"))
	hit.tween_method(func(k: float):
		cam.h_offset = randf_range(-k,k)
		cam.v_offset = randf_range(-k,k), 0.12, 0.0, 0.8)
	await get_tree().create_timer(1.5).timeout
	day += 1
	if day > 5:
		day = 5
		finish("GAME OVER")
		return
	day_l.text = "Day %d/5" % day
	await create_tween().tween_property(black, "modulate:a", 1.0, 0.5).finished
	big.add_theme_color_override("font_color", Color(0.7,0,0))
	big.text = "DAY %d" % day
	player.position = START
	player.rotation = Vector3.ZERO
	cam.rotation = Vector3(1.0,0,0)
	cam.position.y = 0.6
	cam.fov = 72
	enemy.position = WP[10]
	path = []
	red.color.a = 0
	SoundManager.heart.volume_db = 0
	await get_tree().create_timer(2.0).timeout
	big.text = ""
	var wake := create_tween().set_parallel()
	wake.tween_property(black, "modulate:a", 0.0, 1.5)
	wake.tween_property(cam, "rotation:x", 0.0, 1.5)
	wake.tween_property(cam, "position:y", 1.55, 1.5)
	await wake.finished
	safe_t = 5.0
	cutscene = false

func finish(text: String) -> void:
	done = true
	SoundManager.chase.volume_db = -80
	SoundManager.heart.volume_db = -80
	big.add_theme_color_override("font_color", Color(1,0.8,0.3))
	big.text = text
	hint.text = "Pause dabao: dobara khelo"
	create_tween().tween_property(black, "modulate:a", 0.9, 2.0)

func _input(e: InputEvent) -> void:
	if not cutscene or done:
		super._input(e)