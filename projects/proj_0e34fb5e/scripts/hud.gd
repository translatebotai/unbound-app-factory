extends CanvasLayer

var score: int = 0
var total_coins: int = 10
var score_label: Label
var win_label: Label
var game_over_panel: Control

# Multi-touch virtual joystick state
var joystick_base: Control
var joystick_thumb: Control
var joystick_touch_index: int = -1
var joystick_center: Vector2 = Vector2(140, 1100)
var max_joystick_dist: float = 80.0

func _ready():
	var root_control = Control.new()
	root_control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root_control)

	# Top Bar Score & Restart Button
	var top_panel = Panel.new()
	top_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top_panel.custom_minimum_size = Vector2(0, 140)
	root_control.add_child(top_panel)

	score_label = Label.new()
	score_label.text = "COINS: 0 / 10"
	score_label.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	score_label.position = Vector2(30, 45)
	score_label.add_theme_font_size_override("font_size", 36)
	top_panel.add_child(score_label)

	var restart_btn = Button.new()
	restart_btn.text = "RESTART"
	restart_btn.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	restart_btn.custom_minimum_size = Vector2(180, 70)
	restart_btn.position = Vector2(-210, 35)
	restart_btn.add_theme_font_size_override("font_size", 28)
	restart_btn.pressed.connect(_on_restart_pressed)
	top_panel.add_child(restart_btn)

	win_label = Label.new()
	win_label.text = "TEMPLE CLEARED!\nVICTORY!"
	win_label.visible = false
	win_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	win_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	win_label.add_theme_font_size_override("font_size", 48)
	root_control.add_child(win_label)

	# Game Over Overlay
	game_over_panel = Control.new()
	game_over_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	game_over_panel.visible = false
	var go_bg = ColorRect.new()
	go_bg.color = Color(0, 0, 0, 0.75)
	go_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	game_over_panel.add_child(go_bg)

	var go_label = Label.new()
	go_label.text = "GAME OVER\nCAUGHT BY ENEMY!"
	go_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	go_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	go_label.position = Vector2(-200, -100)
	go_label.add_theme_font_size_override("font_size", 42)
	game_over_panel.add_child(go_label)

	var go_btn = Button.new()
	go_btn.text = "TRY AGAIN"
	go_btn.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	go_btn.custom_minimum_size = Vector2(220, 80)
	go_btn.position = Vector2(-110, 40)
	go_btn.add_theme_font_size_override("font_size", 30)
	go_btn.pressed.connect(_on_restart_pressed)
	game_over_panel.add_child(go_btn)
	root_control.add_child(game_over_panel)

	# Virtual Joystick Base (Bottom Left Portrait)
	joystick_base = Control.new()
	joystick_base.position = Vector2(60, 1020)
	joystick_base.custom_minimum_size = Vector2(160, 160)
	root_control.add_child(joystick_base)

	var base_bg = ColorRect.new()
	base_bg.color = Color(1, 1, 1, 0.15)
	base_bg.custom_minimum_size = Vector2(160, 160)
	joystick_base.add_child(base_bg)

	joystick_thumb = Control.new()
	joystick_thumb.custom_minimum_size = Vector2(70, 70)
	joystick_thumb.position = Vector2(45, 45)
	var thumb_bg = ColorRect.new()
	thumb_bg.color = Color(1, 1, 1, 0.45)
	thumb_bg.custom_minimum_size = Vector2(70, 70)
	joystick_thumb.add_child(thumb_bg)
	joystick_base.add_child(joystick_thumb)

	# Jump Button (Bottom Right Portrait)
	var jump_btn = Button.new()
	jump_btn.text = "JUMP"
	jump_btn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	jump_btn.position = Vector2(-210, -210)
	jump_btn.custom_minimum_size = Vector2(150, 150)
	jump_btn.add_theme_font_size_override("font_size", 32)
	jump_btn.pressed.connect(_on_jump_pressed)
	root_control.add_child(jump_btn)

	call_deferred("_spawn_coins")

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch_pos = event.position
		if event.pressed:
			if touch_pos.x < 450 and touch_pos.y > 900:
				if joystick_touch_index == -1:
					joystick_touch_index = event.index
					update_joystick(touch_pos)
		else:
			if event.index == joystick_touch_index:
				joystick_touch_index = -1
				joystick_thumb.position = Vector2(45, 45)
				var player = get_node_or_null("../Player")
				if player:
					player.set_move_vector(Vector3.ZERO)

	elif event is InputEventScreenDrag:
		if event.index == joystick_touch_index:
			update_joystick(event.position)

func update_joystick(pos: Vector2):
	var local_pos = pos - joystick_base.global_position
	var offset = local_pos - Vector2(80, 80)
	if offset.length() > max_joystick_dist:
		offset = offset.normalized() * max_joystick_dist
	joystick_thumb.position = offset + Vector2(45, 45)
	
	var norm_dir = offset / max_joystick_dist
	var player = get_node_or_null("../Player")
	if player:
		player.set_move_vector(Vector3(norm_dir.x, 0, norm_dir.y))

func _spawn_coins():
	var coins_parent = get_node("../Coins")
	if not coins_parent:
		return
	
	var positions = [
		Vector3(-8, 0.5, -8), Vector3(8, 0.5, -8),
		Vector3(-8, 0.5, 8), Vector3(8, 0.5, 8),
		Vector3(0, 0.5, -12), Vector3(0, 0.5, 12),
		Vector3(-12, 0.5, 0), Vector3(12, 0.5, 0),
		Vector3(-5, 0.5, -5), Vector3(5, 0.5, 5)
	]

	var coin_scene_script = preload("res://scripts/coin.gd")
	var cylinder_mesh = CylinderMesh.new()
	cylinder_mesh.top_radius = 0.5
	cylinder_mesh.bottom_radius = 0.5
	cylinder_mesh.height = 0.2

	var cylinder_shape = CylinderShape3D.new()
	cylinder_shape.radius = 0.5
	cylinder_shape.height = 0.2

	for p in positions:
		var area = Area3D.new()
		area.set_script(coin_scene_script)
		area.transform.origin = p
		
		var mesh = MeshInstance3D.new()
		mesh.mesh = cylinder_mesh
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color(1.0, 0.85, 0.1)
		mat.metallic = 0.95
		mat.roughness = 0.15
		mesh.material_override = mat
		area.add_child(mesh)

		var col = CollisionShape3D.new()
		col.shape = cylinder_shape
		area.add_child(col)

		area.coin_collected.connect(_on_coin_collected)
		coins_parent.add_child(area)

func _on_coin_collected(coin_node):
	score += 1
	score_label.text = "COINS: %d / %d" % [score, total_coins]
	show_floating_popup(coin_node.global_position)
	
	if score >= total_coins:
		win_label.visible = true

func show_floating_popup(world_pos: Vector3):
	var label = Label.new()
	label.text = "+1"
	label.add_theme_font_size_override("font_size", 32)
	label.add_theme_color_override("font_color", Color(1, 0.9, 0.2, 1))
	get_tree().root.add_child(label)
	
	var cam = get_viewport().get_camera_3d()
	if cam:
		var screen_pos = cam.unproject_position(world_pos)
		label.position = screen_pos
		var tween = create_tween().set_parallel(true)
		tween.tween_property(label, "position", screen_pos + Vector2(0, -60), 0.8)
		tween.tween_property(label, "modulate:a", 0.0, 0.8)
		tween.chain().tween_callback(label.queue_free)
	else:
		label.queue_free()

func _on_jump_pressed():
	var player = get_node_or_null("../Player")
	if player:
		player.trigger_jump()

func trigger_game_over():
	game_over_panel.visible = true
	get_tree().paused = true

func _on_restart_pressed():
	get_tree().paused = false
	get_tree().reload_current_scene()