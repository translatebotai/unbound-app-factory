extends Node3D

const PlayerScript = preload("res://scripts/player.gd")
const EnemyScript = preload("res://scripts/enemy.gd")
const InteractableScript = preload("res://scripts/interactable.gd")
const HUDScript = preload("res://scripts/hud.gd")
const Mat = preload("res://scripts/materials.gd")

var player: HaveliPlayer
var enemy: HaveliEnemy
var hud: HaveliHUD
var current_target: Node
var game_started := false
var game_over := false
var day := 1
var difficulty := "NORMAL"
var items_found: Array[String] = []
var exit_planks := true
var exit_padlock := true
var exit_bolt := true
var menu_layer: CanvasLayer
var audio_players: Dictionary = {}
var exit_door: Node3D

func _ready() -> void:
	_setup_input()
	_build_environment()
	_build_map()
	_build_player()
	_build_enemy()
	_build_audio()
	_build_menu()

func _setup_input() -> void:
	for pair in [["move_forward", KEY_W], ["move_back", KEY_S], ["move_left", KEY_A], ["move_right", KEY_D]]:
		var ev := InputEventKey.new()
		ev.physical_keycode = pair[1]
		InputMap.add_action(pair[0])
		InputMap.action_add_event(pair[0], ev)
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	InputMap.add_action("pause")
	InputMap.action_add_event("pause", esc)

func _build_environment() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.025, 0.018, 0.018)
	sky_mat.sky_horizon_color = Color(0.09, 0.055, 0.04)
	sky_mat.ground_bottom_color = Color(0.008, 0.006, 0.006)
	sky_mat.ground_horizon_color = Color(0.04, 0.027, 0.02)
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.16, 0.13, 0.11)
	env.ambient_light_energy = 0.35
	env.fog_enabled = true
	env.fog_light_color = Color(0.075, 0.055, 0.045)
	env.fog_density = 0.035
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.environment = env
	add_child(world)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-42, -28, 0)
	moon.light_color = Color(0.42, 0.39, 0.34)
	moon.light_energy = 0.28
	moon.shadow_enabled = true
	add_child(moon)

func _box(parent: Node, name: String, pos: Vector3, size_v: Vector3, mat: Material, solid := true) -> Node3D:
	var root: Node3D
	if solid:
		root = StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		box_shape.size = size_v
		shape.shape = box_shape
		root.add_child(shape)
	else:
		root = Node3D.new()
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size_v
	mesh.mesh = box
	mesh.material_override = mat
	root.add_child(mesh)
	root.name = name
	root.position = pos
	parent.add_child(root)
	return root

func _cylinder(parent: Node, name: String, pos: Vector3, radius: float, height: float, mat: Material) -> void:
	var body := StaticBody3D.new()
	var mesh := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = height
	mesh.mesh = cyl
	mesh.material_override = mat
	body.add_child(mesh)
	var shape := CollisionShape3D.new()
	var cs := CylinderShape3D.new()
	cs.radius = radius
	cs.height = height
	shape.shape = cs
	body.add_child(shape)
	body.position = pos
	body.name = name
	parent.add_child(body)

func _light(parent: Node, pos: Vector3, color: Color, energy: float, range_v: float) -> void:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = range_v
	l.shadow_enabled = false
	parent.add_child(l)
	var bulb := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.09
	s.height = 0.18
	bulb.mesh = s
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	bulb.material_override = m
	bulb.position = pos
	parent.add_child(bulb)

func _build_map() -> void:
	var stone := Mat.stone()
	var wood := Mat.wood()
	var dark := Mat.make(Color(0.045, 0.035, 0.03))
	var metal := Mat.make(Color(0.16, 0.13, 0.09), 0.48, 0.72)
	var floor_mat := Mat.make(Color(0.13, 0.085, 0.052))
	# Ground and perimeter: four connected wings around a central hall.
	_box(self, "Ground", Vector3(0, -0.22, 0), Vector3(34, 0.4, 30), floor_mat)
	for x in [-17, 17]:
		_box(self, "OuterWall", Vector3(x, 2.1, 0), Vector3(0.5, 4.6, 30), stone)
	for z in [-15, 15]:
		_box(self, "OuterWall", Vector3(0, 2.1, z), Vector3(34, 4.6, 0.5), stone)
	# Interior partitions leave generous doorways.
	_box(self, "Wall", Vector3(-6, 2, -5), Vector3(0.35, 4, 9), stone)
	_box(self, "Wall", Vector3(6, 2, -5), Vector3(0.35, 4, 9), stone)
	_box(self, "Wall", Vector3(-6, 2, 6), Vector3(10, 4, 0.35), stone)
	_box(self, "Wall", Vector3(8, 2, 6), Vector3(18, 4, 0.35), stone)
	# Bedroom furnishing.
	_box(self, "Bed frame", Vector3(-11, 0.38, -10), Vector3(4.1, 0.45, 2.3), metal)
	_box(self, "Mattress", Vector3(-11, 0.72, -10), Vector3(3.8, 0.35, 2.1), Mat.make(Color(0.34, 0.29, 0.25)))
	_box(self, "Pillow", Vector3(-12.15, 0.98, -10), Vector3(1.0, 0.22, 0.7), Mat.make(Color(0.55, 0.49, 0.39)))
	_box(self, "Headboard", Vector3(-11, 1.2, -11.1), Vector3(4.1, 1.1, 0.22), wood)
	var wardrobe := _box(self, "Wardrobe", Vector3(-14.1, 1.45, -5.7), Vector3(1.8, 2.9, 1.1), wood)
	_add_interaction(wardrobe, "HIDE", "", false, "", true)
	_box(self, "Wardrobe panel", Vector3(-14.1, 1.45, -5.12), Vector3(1.55, 2.65, 0.08), Mat.make(Color(0.13, 0.065, 0.03)))
	_box(self, "Bedside table", Vector3(-8.3, 0.65, -8.8), Vector3(1.1, 1.3, 0.9), wood)
	_light(self, Vector3(-8.3, 2.25, -8.8), Color(1.0, 0.58, 0.24), 0.8, 5.0)
	# Grand hall columns and paintings.
	for x in [-4.5, 0, 4.5]:
		for z in [-1.0, 4.0]:
			_box(self, "Carved Pillar", Vector3(x, 2, z), Vector3(0.72, 4, 0.72), Mat.make(Color(0.25, 0.20, 0.15)))
			_box(self, "Pillar capital", Vector3(x, 3.82, z), Vector3(1.0, 0.28, 1.0), wood)
	for x in [-2.7, 2.7]:
		_box(self, "Eerie painting frame", Vector3(x, 2.35, -14.68), Vector3(1.7, 2.2, 0.14), wood)
		_box(self, "Painting", Vector3(x, 2.35, -14.57), Vector3(1.42, 1.92, 0.035), Mat.make(Color(0.10, 0.055, 0.05)))
	# Kitchen / store, tables, shelves and jars.
	_box(self, "Dining table", Vector3(12, 1.0, -9), Vector3(4.2, 0.22, 2.0), wood)
	for x in [10.5, 13.5]:
		for z in [-10.1, -7.9]:
			_box(self, "Chair seat", Vector3(x, 0.55, z), Vector3(0.8, 0.18, 0.8), wood)
			_box(self, "Chair back", Vector3(x, 1.1, z + 0.35), Vector3(0.8, 1.0, 0.16), wood)
	_box(self, "Store shelf", Vector3(15, 1.7, -3), Vector3(0.45, 3.4, 5.0), wood)
	for z in [-4.5, -3, -1.5]:
		_box(self, "Shelf plank", Vector3(14.7, 0.55 + (z + 4.5) * 0.75, z), Vector3(1.2, 0.12, 0.65), wood)
	for i in range(5):
		_cylinder(self, "Clay jar", Vector3(12.5 + (i % 3) * 1.1, 0.65, -3.8 + int(i / 3) * 1.2), 0.32, 0.9, Mat.make(Color(0.32, 0.15, 0.08)))
	# Staircase and upper landing are solid, visible geometry.
	for i in range(9):
		_box(self, "Stair step", Vector3(-12 + i * 0.72, 0.22 + i * 0.27, 5.0 - i * 0.55), Vector3(0.9, 0.35, 2.2), wood)
	_box(self, "Upper balcony", Vector3(-7.8, 2.65, 1.2), Vector3(7.0, 0.35, 3.2), wood)
	_box(self, "Balcony rail", Vector3(-7.8, 3.25, 2.65), Vector3(7.0, 0.9, 0.18), metal)
	_box(self, "Study bookcase", Vector3(-13.8, 4.1, 0.2), Vector3(1.0, 2.6, 2.7), wood)
	# Exit door in the east wing.
	exit_door = _box(self, "Massive Exit Door", Vector3(16.45, 2.0, 10.2), Vector3(0.35, 4.0, 4.8), wood)
	_add_interaction(exit_door, "EXIT", "", false, "", true)
	_box(self, "Door crossbar", Vector3(16.15, 2.1, 10.2), Vector3(0.25, 0.25, 4.3), metal, false)
	_box(self, "Padlock", Vector3(15.92, 2.0, 10.2), Vector3(0.25, 0.48, 0.34), metal, false)
	# Hiding under bed spot, chest/drawers and loot containers.
	var chest := _box(self, "Old chest", Vector3(8.7, 0.65, 1.0), Vector3(1.4, 1.3, 1.2), wood)
	_add_interaction(chest, "SEARCH", "", false, "", true)
	var drawer := _box(self, "Kitchen drawer", Vector3(11.0, 0.7, -5.7), Vector3(1.1, 0.45, 0.75), wood)
	_add_interaction(drawer, "SEARCH", "", false, "", true)
	# Three randomized loot positions and a bedroom key.
	var loot_positions := [Vector3(-13, 0.65, -2.5), Vector3(8.7, 1.45, 1.0), Vector3(11, 1.2, -5.7), Vector3(14.0, 0.7, -1.5), Vector3(-9.0, 0.7, 2.5)]
	loot_positions.shuffle()
	_spawn_pickup("CROWBAR", loot_positions[0], "Crowbar")
	_spawn_pickup("PADLOCK_KEY", loot_positions[1], "Brass Padlock Key")
	_spawn_pickup("MASTER_KEY", loot_positions[2], "Ancient Master Key")
	_spawn_pickup("BEDROOM_KEY", loot_positions[3], "Bedroom Key")
	_spawn_pickup("BRASS_BELL", loot_positions[4], "Brass Bell")
	# Warm, sparse pools of light.
	for p in [Vector3(-11, 3.0, -10), Vector3(0, 3.5, 0), Vector3(12, 3.0, -9), Vector3(-8, 4.5, 1), Vector3(15, 3.2, 10)]:
		_light(self, p, Color(1.0, 0.56, 0.25), 0.45, 7.0)
	# Low collision boundary rails / decorative crates.
	for p in [Vector3(-2, 0.6, 9), Vector3(2, 0.6, 9), Vector3(9, 0.55, 4)]:
		_box(self, "Crate", p, Vector3(1.2, 1.1, 1.1), wood)

func _add_interaction(body: Node3D, action: String, item: String, locked: bool, required: String, one_shot: bool) -> void:
	body.set_script(InteractableScript)
	body.action_text = action
	body.item_id = item
	body.locked = locked
	body.required_item = required
	body.one_shot = one_shot
	body.game = self
	body.used.connect(_on_interactable_used)

func _spawn_pickup(id: String, pos: Vector3, label: String) -> void:
	var pickup := StaticBody3D.new()
	pickup.name = label
	var mesh := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.22
	sphere.height = 0.44
	mesh.mesh = sphere
	var mat := Mat.make(Color(0.72, 0.49, 0.16), 0.35, 0.55)
	mesh.material_override = mat
	pickup.add_child(mesh)
	var shape := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.3
	shape.shape = s
	pickup.add_child(shape)
	pickup.position = pos
	pickup.set_script(InteractableScript)
	pickup.item_id = id
	pickup.action_text = "PICK UP " + label.to_upper()
	pickup.game = self
	pickup.one_shot = true
	add_child(pickup)

func _build_player() -> void:
	player = PlayerScript.new()
	player.name = "Player"
	player.position = Vector3(-11, 0.1, -6)
	player.game = self
	add_child(player)
	hud = HUDScript.new()
	add_child(hud)
	hud.action_pressed.connect(_interact)
	hud.crouch_pressed.connect(_toggle_crouch)
	hud.drop_pressed.connect(_drop)
	hud.torch_pressed.connect(_toggle_torch)
	hud.pause_pressed.connect(_pause)
	hud.set_held("")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _build_enemy() -> void:
	enemy = EnemyScript.new()
	enemy.name = "Daayan"
	enemy.position = Vector3(1, 0.05, -2)
	enemy.player = player
	enemy.game = self
	enemy.points = [Vector3(1, 0, -2), Vector3(12, 0, -7), Vector3(11, 0, 5), Vector3(-3, 0, 4), Vector3(-12, 0, 1)]
	add_child(enemy)

func _build_audio() -> void:
	for key in ["footstep", "heartbeat", "creak", "pickup", "unlock", "jumpscare", "ambient_drone"]:
		var stream := load("res://audio/" + key + ".wav")
		if stream:
			var ap := AudioStreamPlayer.new()
			ap.stream = stream
			ap.volume_db = -15.0 if key == "ambient_drone" else -7.0
			add_child(ap)
			audio_players[key] = ap
	if audio_players.has("ambient_drone"):
		audio_players["ambient_drone"].play()

func _build_menu() -> void:
	menu_layer = CanvasLayer.new()
	add_child(menu_layer)
	var panel := ColorRect.new()
	panel.color = Color(0.012, 0.009, 0.008, 0.94)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_layer.add_child(panel)
	var title := Label.new()
	title.text = "HAVELI ESCAPE 3D"
	title.position = Vector2(0, 95)
	title.size = Vector2(1280, 80)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 54)
	title.add_theme_color_override("font_color", Color(0.78, 0.57, 0.25))
	panel.add_child(title)
	var story := Label.new()
	story.text = "पुरानी हवेली से बाहर निकलने के लिए तुम्हारे पास सिर्फ 5 रातें हैं...\nआवाज़ मत करना, वो सुन रही है!"
	story.position = Vector2(220, 220)
	story.size = Vector2(840, 90)
	story.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	story.add_theme_font_size_override("font_size", 24)
	story.add_theme_color_override("font_color", Color(0.78, 0.72, 0.62))
	panel.add_child(story)
	var diff := OptionButton.new()
	diff.add_item("EASY")
	diff.add_item("NORMAL")
	diff.add_item("NIGHTMARE")
	diff.selected = 1
	diff.position = Vector2(520, 350)
	diff.size = Vector2(240, 52)
	panel.add_child(diff)
	diff.item_selected.connect(func(index: int):
		difficulty = ["EASY", "NORMAL", "NIGHTMARE"][index]
		enemy.speed = [1.15, 1.65, 2.2][index]
	)
	var play := Button.new()
	play.text = "▶  PLAY"
	play.position = Vector2(510, 440)
	play.size = Vector2(260, 72)
	play.add_theme_font_size_override("font_size", 28)
	play.pressed.connect(func():
		game_started = true
		menu_layer.queue_free()
		show_hint("तीन ताले खोलो और हवेली से भागो!")
	)
	panel.add_child(play)

func set_target(target: Node) -> void:
	current_target = target

func _interact() -> void:
	if not game_started or game_over:
		return
	if player.hidden:
		player.set_hidden(false)
		return
	if current_target and is_instance_valid(current_target) and current_target.has_method("interact"):
		current_target.interact(player)
	elif current_target and current_target.name == "Wardrobe":
		player.set_hidden(true, current_target)
	else:
		show_hint("यहाँ कुछ नहीं है")

func _on_interactable_used(target: HaveliInteractable, actor: Node) -> void:
	match target.action_text:
		"HIDE":
			player.set_hidden(true, target)
		"SEARCH":
			var options := ["CROWBAR", "PADLOCK_KEY", "MASTER_KEY", "BRASS_BELL"]
			var available: Array[String] = []
			for item in options:
				if not items_found.has(item):
					available.append(item)
			if available.size() > 0:
				give_item(available.pick_random())
				show_hint("पुराने संदूक में कुछ मिला!")
			else:
				show_hint("यह खाली है")
		"EXIT":
			_try_exit()

func give_item(id: String) -> void:
	if player.held_item != "":
		spawn_dropped_item(player.held_item, player.global_position - player.transform.basis.z * 0.8)
	player.held_item = id
	if not items_found.has(id):
		items_found.append(id)
	hud.set_held(id)
	_play("pickup")
	var names := {"CROWBAR":"Crowbar मिल गया!", "PADLOCK_KEY":"Brass Padlock Key मिल गई!", "MASTER_KEY":"Master Key मिल गई!", "BEDROOM_KEY":"Bedroom Key मिल गई!", "BRASS_BELL":"Brass Bell मिल गई!"}
	show_hint(names.get(id, id))

func spawn_dropped_item(id: String, pos: Vector3) -> void:
	var drop := RigidBody3D.new()
	drop.name = "Dropped " + id
	var mesh := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.22
	sphere.height = 0.44
	mesh.mesh = sphere
	mesh.material_override = Mat.make(Color(0.68, 0.43, 0.12), 0.4, 0.4)
	drop.add_child(mesh)
	var col := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.22
	col.shape = shape
	drop.add_child(col)
	drop.position = pos + Vector3.UP * 0.5
	add_child(drop)
	drop.apply_central_impulse(Vector3(0, 2.2, -1.4))
	if enemy: enemy.investigate(pos)

func _try_exit() -> void:
	if exit_planks:
		if player.has_item("CROWBAR"):
			player.remove_item("CROWBAR")
			exit_planks = false
			show_hint("लकड़ी की barricade हट गई!")
			_play("unlock")
		else:
			show_hint("यहाँ Crowbar चाहिए!")
			return
	if exit_padlock:
		if player.has_item("PADLOCK_KEY"):
			player.remove_item("PADLOCK_KEY")
			exit_padlock = false
			show_hint("Padlock खुल गया!")
			_play("unlock")
		else:
			show_hint("Brass Padlock Key चाहिए!")
			return
	if exit_bolt:
		if player.has_item("MASTER_KEY"):
			player.remove_item("MASTER_KEY")
			exit_bolt = false
			show_hint("Master bolt खुल गया!")
			_play("unlock")
		else:
			show_hint("Ancient Master Key चाहिए!")
			return
	_win()

func _toggle_crouch() -> void:
	player.set_crouch(not player.crouched)
	show_hint("धीरे चलो..." if player.crouched else "अब तेज़ चल सकते हो")

func _drop() -> void:
	player.drop_item()
	hud.set_held(player.held_item)

func _toggle_torch() -> void:
	player.flashlight.visible = not player.flashlight.visible

func _pause() -> void:
	if not game_started or game_over:
		return
	get_tree().paused = true
	var p := AcceptDialog.new()
	p.title = "PAUSED"
	p.dialog_text = "Haveli Escape 3D\nSensitivity: " + str(snapped(player.look_sensitivity, 0.0001))
	p.add_cancel_button("Resume")
	p.confirmed.connect(func(): get_tree().paused = false)
	p.canceled.connect(func(): get_tree().paused = false)
	add_child(p)
	p.popup_centered()

func player_caught() -> void:
	if game_over or not game_started:
		return
	_play("jumpscare")
	day += 1
	if day > 5:
		game_over = true
		_show_end(false)
	else:
		player.global_position = Vector3(-11, 0.1, -6)
		player.rotation = Vector3.ZERO
		player.camera.rotation = Vector3.ZERO
		player.hidden = false
		show_hint("DAY " + str(day) + " — फिर से कोशिश करो...")
		enemy.global_position = Vector3(1, 0.05, -2)
		enemy.state = EnemyScript.State.PATROL

func _win() -> void:
	game_over = true
	_show_end(true)

func _show_end(won: bool) -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var bg := ColorRect.new()
	bg.color = Color(0.008, 0.006, 0.005, 0.96)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(bg)
	var label := Label.new()
	label.text = "YOU ESCAPED THE HAVELI!" if won else "DAY 5 — CAUGHT!"
	label.position = Vector2(0, 230)
	label.size = Vector2(1280, 90)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 42)
	label.add_theme_color_override("font_color", Color(0.82, 0.62, 0.28))
	bg.add_child(label)
	var again := Button.new()
	again.text = "PLAY AGAIN"
	again.position = Vector2(440, 370)
	again.size = Vector2(180, 60)
	again.pressed.connect(func(): get_tree().reload_current_scene())
	bg.add_child(again)
	var home := Button.new()
	home.text = "MAIN MENU"
	home.position = Vector2(660, 370)
	home.size = Vector2(180, 60)
	home.pressed.connect(func(): get_tree().reload_current_scene())
	bg.add_child(home)

func show_hint(message: String) -> void:
	if hud:
		hud.set_hint(message)

func _play(key: String) -> void:
	if audio_players.has(key):
		audio_players[key].play()
