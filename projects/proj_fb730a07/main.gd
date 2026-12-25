extends Node3D

const M := "res://assets/models/"
const SPEED := 3.2
var player: CharacterBody3D
var cam: Camera3D
var torch: SpotLight3D
var granny: CharacterBody3D
var door: Node3D
var key: Node3D
var hud: CanvasLayer
var sub: Label
var info: Label
var knob: Panel
var base: Panel
var buttons := {}
var move_id := -1
var look_id := -1
var origin := Vector2.ZERO
var stick := Vector2.ZERO
var has_key := false
var hidden := false
var over := false
var door_open := false
var chasing := false
var return_pos := Vector3.ZERO
var waypoints := [Vector3(-2,0,-9), Vector3(3,0,-8), Vector3(3,0,-4), Vector3(-2,0,-3), Vector3(3,0,-4), Vector3(3,0,-8)]
var wp := 0
var step_t := 0.0
var lost_t := 0.0
var stuck_t := 0.0
var voice_cd := 0.0
var sub_tween: Tween
var sounds := {}

func _ready() -> void:
	_world()
	_props()
	_actors()
	_ui()
	for n in ["voice/intro", "voice/granny_spot", "sfx/footstep", "sfx/door_creak", "sfx/pickup", "sfx/heartbeat", "sfx/jumpscare"]:
		var p := AudioStreamPlayer.new()
		add_child(p)
		for ext in [".ogg", ".wav"]:
			var path: String = "res://audio/" + n + ext
			if imported_ok(path):
				p.stream = load(path)
				break
		sounds[n.get_file()] = p
	play("intro")
	say("Yeh haveli bahut sunsaan hai... mujhe andar jaakar chabi dhoondhni hogi.")

# True only if Godot really imported this file
func imported_ok(path: String) -> bool:
	if not ResourceLoader.exists(path):
		return false
	var cfg := ConfigFile.new()
	if cfg.load(path + ".import") != OK or not cfg.has_section("remap"):
		return false
	if not cfg.get_value("remap", "valid", true):
		return false
	for k in cfg.get_section_keys("remap"):
		if k.begins_with("path") and FileAccess.file_exists(str(cfg.get_value("remap", k))):
			return true
	return false

func load_tex(path: String) -> Texture2D:
	if imported_ok(path):
		return load(path)
	if not FileAccess.file_exists(path):
		return null
	var data := FileAccess.get_file_as_bytes(path)
	if data.size() < 12:
		return null
	var img := Image.new()
	var err: int = ERR_FILE_UNRECOGNIZED
	if data[0] == 0xFF and data[1] == 0xD8:
		err = img.load_jpg_from_buffer(data)
	elif data[0] == 0x89 and data[1] == 0x50:
		err = img.load_png_from_buffer(data)
	elif data.slice(8, 12).get_string_from_ascii() == "WEBP":
		err = img.load_webp_from_buffer(data)
	if err != OK:
		return null
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func play(n: String) -> void:
	if sounds.has(n) and sounds[n].stream:
		sounds[n].play()

func mat(color: Color, tex := "") -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	if tex != "":
		var t := load_tex("res://assets/textures/" + tex + ".jpg")
		if t:
			m.albedo_texture = t
			m.uv1_triplanar = true
			m.uv1_scale = Vector3.ONE * 0.5
	return m

func mesh(parent: Node, shape: Mesh, pos: Vector3, m: Material) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = shape
	i.position = pos
	i.material_override = m
	parent.add_child(i)
	return i

func collider(parent: Node, size: Vector3, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	c.shape = s
	body.position = pos
	body.add_child(c)
	parent.add_child(body)

# Architecture only (walls and floors)
func slab(size: Vector3, pos: Vector3, m: Material, solid := true) -> void:
	var b := BoxMesh.new()
	b.size = size
	mesh(self, b, pos, m)
	if solid:
		collider(self, size, pos)

func _world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.04, 0.09)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.3, 0.34, 0.5)
	env.ambient_light_energy = 0.55
	env.fog_enabled = true
	env.fog_light_color = Color(0.1, 0.12, 0.18)
	env.fog_density = 0.035
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-50, 30, 0)
	moon.light_color = Color(0.5, 0.6, 0.9)
	moon.light_energy = 0.25
	add_child(moon)
	var brick := mat(Color(0.75, 0.6, 0.55), "brick")
	var plaster := mat(Color(0.6, 0.55, 0.45), "wall_plaster")
	slab(Vector3(18, 0.2, 28), Vector3(0, -0.1, 1.5), mat(Color(0.25, 0.2, 0.16)))
	slab(Vector3(12, 0.02, 12), Vector3(0, 0.01, -6), mat(Color(0.6, 0.5, 0.4), "floor_tile"), false)
	slab(Vector3(12, 0.1, 12), Vector3(0, 3.25, -6), mat(Color(0.2, 0.15, 0.1), "wood"), false)
	for x in [-4.9, 4.9]:
		slab(Vector3(8.2, 3.2, 0.3), Vector3(x, 1.6, 0), brick)
	slab(Vector3(1.6, 0.8, 0.3), Vector3(0, 2.8, 0), brick)
	slab(Vector3(8.1, 3.2, 0.2), Vector3(-1.95, 1.6, -6), plaster)
	slab(Vector3(2.1, 3.2, 0.2), Vector3(4.95, 1.6, -6), plaster)
	for x in [-6.0, 6.0]:
		slab(Vector3(0.3, 3.2, 12), Vector3(x, 1.6, -6), plaster)
	slab(Vector3(12, 3.2, 0.3), Vector3(0, 1.6, -12), plaster)
	for x in [-9.0, 9.0]:
		slab(Vector3(0.3, 2, 15.5), Vector3(x, 1, 7.7), brick)
	slab(Vector3(18, 2, 0.3), Vector3(0, 1, 15.4), brick)

func bounds(n: Node, xf: Transform3D, out: Array) -> void:
	if n is Node3D:
		xf = xf * n.transform
	if n is MeshInstance3D and n.mesh:
		out.append(xf * n.get_aabb())
	for c in n.get_children():
		bounds(c, xf, out)

# Loads a .glb, turns and scales it to fit "size", and stands it on the floor
func prop(file: String, size: Vector3, pos: Vector3, kind := "furniture", solid := true, parent: Node = null) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	(parent if parent else self).add_child(root)
	var path := M + file + ".glb"
	var model: Node3D = null
	if imported_ok(path):
		var res = load(path)
		if res is PackedScene:
			model = res.instantiate() as Node3D
	var boxes: Array = []
	if model:
		bounds(model, Transform3D.IDENTITY, boxes)
	if boxes.is_empty():
		if model:
			model.free()
		fallback(root, size, kind)
	else:
		var box: AABB = boxes[0]
		for b in boxes:
			box = box.merge(b)
		var pivot := Node3D.new()
		var turn := Node3D.new()
		root.add_child(pivot)
		pivot.add_child(turn)
		turn.add_child(model)
		var ext := box.size.max(Vector3.ONE * 0.01)
		var c := box.get_center()
		turn.position = Vector3(-c.x, -box.position.y, -c.z)
		if (size.x > size.z) != (ext.x > ext.z) and kind != "person":
			var holder := Node3D.new()
			pivot.remove_child(turn)
			pivot.add_child(holder)
			holder.add_child(turn)
			holder.rotation.y = PI / 2
			ext = Vector3(ext.z, ext.y, ext.x)
		var r := size / ext
		if kind == "door":
			pivot.scale = r
		elif kind == "person":
			pivot.scale = Vector3.ONE * r.y
		else:
			pivot.scale = Vector3.ONE * minf(r.x, minf(r.y, r.z))
	if solid:
		collider(root, size, Vector3(0, size.y / 2, 0))
	return root

func cyl(parent: Node, radius: float, height: float, pos: Vector3, m: Material) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = radius
	c.bottom_radius = radius
	c.height = height
	return mesh(parent, c, pos, m)

# Used only when a download is missing: rounded shapes, never cubes
func fallback(root: Node3D, s: Vector3, kind: String) -> void:
	var wood := mat(Color(0.45, 0.28, 0.14), "wood")
	if kind == "person":
		cyl(root, 0.3, 1.3, Vector3(0, 0.65, 0), mat(Color(0.75, 0.73, 0.7)))
		var head := SphereMesh.new()
		head.radius = 0.23
		head.height = 0.46
		mesh(root, head, Vector3(0, 1.5, 0), mat(Color(0.55, 0.6, 0.5)))
		for x in [-0.08, 0.08]:
			var eye := mat(Color.RED)
			eye.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			cyl(root, 0.03, 0.06, Vector3(x, 1.53, 0.21), eye)
	elif kind == "door":
		for i in 8:
			cyl(root, s.x / 16.0, s.y, Vector3(-s.x / 2 + (i + 0.5) * s.x / 8, s.y / 2, 0), wood)
	else:
		for x in [-0.4, 0.4]:
			for z in [-0.4, 0.4]:
				cyl(root, 0.06, s.y * 0.8, Vector3(x * s.x, s.y * 0.4, z * s.z), wood)
		var top := cyl(root, 0.5, 0.12, Vector3(0, s.y * 0.85, 0), wood)
		top.scale = Vector3(s.x, 1, s.z)

func lamp(pos: Vector3, energy := 2.0) -> void:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = Color(1.0, 0.6, 0.25)
	l.light_energy = energy
	l.omni_range = 7.0
	l.shadow_enabled = false
	add_child(l)

func _props() -> void:
	prop("car", Vector3(2, 1.5, 4), Vector3(-4.5, 0, 8))
	prop("stall", Vector3(2.4, 1.6, 1.2), Vector3(4.5, 0, 7))
	prop("lantern", Vector3(0.35, 0.5, 0.35), Vector3(4.5, 1.6, 7), "furniture", false)
	lamp(Vector3(4.2, 2.3, 7.6), 2.5)
	prop("table", Vector3(1.6, 0.9, 1), Vector3(-4, 0, -2.5))
	prop("chair", Vector3(0.7, 1.1, 0.7), Vector3(-2.8, 0, -2.5))
	prop("lantern", Vector3(0.3, 0.45, 0.3), Vector3(-4, 0.9, -2.5), "furniture", false)
	lamp(Vector3(-3.7, 1.8, -2.5))
	prop("bed", Vector3(1.8, 0.8, 2.4), Vector3(-4.6, 0, -10.4))
	prop("wardrobe", Vector3(1.6, 2.3, 0.8), Vector3(0, 0, -11.4))
	prop("table", Vector3(1, 0.7, 0.8), Vector3(5, 0, -10.8))
	lamp(Vector3(4.6, 2.2, -10), 1.2)
	key = prop("key", Vector3(0.4, 0.15, 0.25), Vector3(5, 0.75, -10.8), "furniture", false)
	door = Node3D.new()
	door.position = Vector3(-0.8, 0, 0)
	add_child(door)
	prop("door", Vector3(1.6, 2.4, 0.15), Vector3(0.8, 0, 0), "door", true, door)

func _actors() -> void:
	player = CharacterBody3D.new()
	var c := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.7
	c.shape = cap
	c.position.y = 0.85
	player.add_child(c)
	player.position = Vector3(0, 0.05, 11)
	add_child(player)
	cam = Camera3D.new()
	cam.position.y = 1.6
	cam.fov = 70
	player.add_child(cam)
	torch = SpotLight3D.new()
	torch.spot_range = 14
	torch.spot_angle = 30
	torch.light_energy = 2.5
	torch.shadow_enabled = true
	cam.add_child(torch)
	granny = CharacterBody3D.new()
	granny.collision_layer = 2
	var gc := CollisionShape3D.new()
	var gs := CapsuleShape3D.new()
	gs.radius = 0.35
	gs.height = 1.7
	gc.shape = gs
	gc.position.y = 0.85
	granny.add_child(gc)
	granny.position = waypoints[0]
	add_child(granny)
	prop("granny", Vector3(0.9, 1.75, 0.9), Vector3.ZERO, "person", false, granny)
	var anims := granny.find_children("*", "AnimationPlayer", true, false)
	if anims.size() > 0:
		var ap: AnimationPlayer = anims[0]
		var list := ap.get_animation_list()
		var pick := ""
		for a in list:
			if pick == "" or "walk" in a.to_lower():
				pick = a
		if pick != "":
			ap.get_animation(pick).loop_mode = Animation.LOOP_LINEAR
			ap.play(pick)

func panel(size: Vector2, color: Color) -> Panel:
	var p := Panel.new()
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(int(size.y / 2))
	p.add_theme_stylebox_override("panel", s)
	p.size = size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(p)
	return p

func label(preset: int, rect: Rect2, font: int) -> Label:
	var l := Label.new()
	hud.add_child(l)
	l.set_anchors_preset(preset)
	l.offset_left = rect.position.x
	l.offset_top = rect.position.y
	l.offset_right = rect.end.x
	l.offset_bottom = rect.end.y
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_constant_override("outline_size", 8)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	return l

func _ui() -> void:
	hud = CanvasLayer.new()
	hud.layer = 10
	hud.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(hud)
	base = panel(Vector2(220, 220), Color(1, 1, 1, 0.12))
	knob = panel(Vector2(90, 90), Color(1, 1, 1, 0.35))
	place_stick(Vector2(200, 520), Vector2.ZERO)
	var spots := {"Pickup": Vector2(-200, -430), "Drop": Vector2(-390, -150), "Open": Vector2(-200, -290), "Hide": Vector2(-390, -290), "Torch": Vector2(-200, -150)}
	for n in spots:
		var b := label(Control.PRESET_BOTTOM_RIGHT, Rect2(spots[n], Vector2(170, 110)), 34)
		b.text = n if n != "Torch" else "Flashlight"
		var s := StyleBoxFlat.new()
		s.bg_color = Color(0, 0, 0, 0.5)
		s.set_corner_radius_all(30)
		b.add_theme_stylebox_override("normal", s)
		buttons[n] = b
	sub = label(Control.PRESET_CENTER_BOTTOM, Rect2(-420, -150, 840, 120), 34)
	info = label(Control.PRESET_CENTER_TOP, Rect2(-500, 20, 1000, 70), 30)

func place_stick(center: Vector2, offset: Vector2) -> void:
	base.position = center - base.size / 2
	knob.position = center + offset - knob.size / 2

func say(text: String) -> void:
	sub.text = text
	sub.modulate.a = 1.0
	if sub_tween:
		sub_tween.kill()
	sub_tween = create_tween()
	sub_tween.tween_interval(3.0)
	sub_tween.tween_property(sub, "modulate:a", 0.0, 0.6)

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			if over:
				get_tree().reload_current_scene()
				return
			for n in buttons:
				if buttons[n].get_global_rect().has_point(e.position):
					press(n)
					return
			if e.position.x < get_viewport().get_visible_rect().size.x * 0.4 and move_id == -1:
				move_id = e.index
				origin = e.position
				place_stick(origin, Vector2.ZERO)
			elif look_id == -1:
				look_id = e.index
		elif e.index == move_id:
			move_id = -1
			stick = Vector2.ZERO
			place_stick(origin, Vector2.ZERO)
		elif e.index == look_id:
			look_id = -1
	elif e is InputEventScreenDrag and not over:
		if e.index == move_id:
			var d: Vector2 = (e.position - origin).limit_length(100)
			stick = d / 100.0
			place_stick(origin, d)
		elif e.index == look_id:
			player.rotate_y(-e.relative.x * 0.005)
			cam.rotation.x = clampf(cam.rotation.x - e.relative.y * 0.004, -1.2, 1.2)

func near(p: Vector3, r: float) -> bool:
	return Vector2(player.position.x - p.x, player.position.z - p.z).length() < r

func press(n: String) -> void:
	if n == "Torch":
		torch.visible = not torch.visible
	elif n == "Hide":
		if hidden:
			hidden = false
			player.position = return_pos
		elif near(Vector3(0, 0, -11.4), 2.0) or near(Vector3(-4.6, 0, -10.4), 2.2):
			return_pos = player.position
			hidden = true
			var wardrobe := near(Vector3(0, 0, -11.4), 2.0)
			player.position = Vector3(0, 0.05, -11.4) if wardrobe else Vector3(-4.6, -1.0, -10.4)
			player.rotation.y = PI if wardrobe else -PI / 2
			say("Shh... awaaz mat karo.")
		else:
			say("Almari ya palang ke paas jao.")
	elif hidden:
		say("Pehle bahar niklo.")
	elif n == "Pickup":
		if not has_key and near(key.position, 2.0):
			has_key = true
			key.visible = false
			play("pickup")
			say("Gaadi ki chabi mil gayi! Ab yahan se bhaago!")
		else:
			say("Yahan uthane ko kuch nahi hai.")
	elif n == "Drop" and has_key:
		has_key = false
		var f := -player.global_transform.basis.z
		key.position = player.position + f * 0.6
		key.position.x = clampf(key.position.x, -5.6, 5.6)
		key.position.y = 0.05
		key.visible = true
		say("Chabi neeche rakh di.")
	elif n == "Open":
		if near(Vector3.ZERO, 2.5):
			if door_open and near(Vector3.ZERO, 1.0):
				say("Darwaze se thoda hato.")
				return
			door_open = not door_open
			create_tween().tween_property(door, "rotation:y", deg_to_rad(100) if door_open else 0.0, 1.0)
			play("door_creak")
		elif near(Vector3(-4.5, 0, 8), 3.5):
			if has_key:
				finish("Tum bach gaye! Tap karke dobara khelo.")
			else:
				say("Gaadi locked hai. Chabi haveli ke andar hai.")

func finish(text: String) -> void:
	over = true
	stick = Vector2.ZERO
	sub.text = text
	sub.modulate.a = 1.0
	if sub_tween:
		sub_tween.kill()

func sees_player() -> bool:
	if hidden or player.position.z > -0.2:
		return false
	var to := player.position - granny.position
	var facing := granny.global_transform.basis.z
	if to.length() > 9.0 or (to.length() > 2.0 and facing.dot(to.normalized()) < 0.35):
		return false
	var q := PhysicsRayQueryParameters3D.create(granny.position + Vector3.UP * 1.5, player.position + Vector3.UP * 1.3, 1, [player.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func _physics_process(dt: float) -> void:
	if over:
		return
	voice_cd -= dt
	if not hidden:
		var dir := player.global_transform.basis * Vector3(stick.x, 0, stick.y)
		player.velocity = Vector3(dir.x * SPEED, player.velocity.y - 9.8 * dt, dir.z * SPEED)
		player.move_and_slide()
		if stick.length() > 0.2:
			step_t -= dt
			if step_t <= 0.0:
				step_t = 0.5
				play("footstep")
	if sees_player():
		if not chasing and voice_cd <= 0.0:
			voice_cd = 12.0
			play("granny_spot")
			say("Main tumhe dekh rahi hoon... yahan se zinda nahi jaoge!")
		chasing = true
		lost_t = 3.0
	elif chasing:
		lost_t -= dt
		if lost_t <= 0.0 or hidden:
			chasing = false
	var goal: Vector3 = player.position if chasing else waypoints[wp]
	# Route through the inner doorway when the goal is in the other room
	if (goal.z < -6.0) != (granny.position.z < -6.0):
		var side := 0.8 if granny.position.z > -6.0 else -0.8
		if absf(granny.position.x - 3.0) > 0.5:
			goal = Vector3(3, 0, -6.0 + side)
		else:
			goal = Vector3(3, 0, -6.0 - side)
	goal.z = minf(goal.z, -0.6)
	var to := goal - granny.position
	to.y = 0
	if not chasing and to.length() < 0.4:
		wp = (wp + 1) % waypoints.size()
	var v := to.normalized() * (2.7 if chasing else 1.3)
	granny.velocity = v
	var before := granny.position
	granny.move_and_slide()
	granny.position.y = 0
	stuck_t = stuck_t + dt if granny.position.distance_to(before) < 0.005 else 0.0
	if stuck_t > 1.5:
		stuck_t = 0.0
		wp = (wp + 1) % waypoints.size()
	if v.length() > 0.1:
		granny.rotation.y = lerp_angle(granny.rotation.y, atan2(v.x, v.z), dt * 6.0)
	var dist := granny.position.distance_to(player.position)
	if chasing and sounds.has("heartbeat") and not sounds["heartbeat"].playing:
		play("heartbeat")
	if not hidden and player.position.z < -0.2 and dist < 1.1:
		play("jumpscare")
		cam.look_at(granny.position + Vector3.UP * 1.5)
		finish("Pakde gaye! Tap karke dobara try karo.")
	info.text = ("Chabi mil gayi: gaadi tak jao aur Open dabao" if has_key else "Haveli mein gaadi ki chabi dhoondo") + ("  |  BHAAGO!" if chasing else "")