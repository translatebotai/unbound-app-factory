extends CanvasLayer

var score: int = 0
var total_coins: int = 10
var score_label: Label
var win_label: Label

# Virtual joystick state
var joystick_base: Control
var joystick_thumb: Control
var touch_active: bool = false
var joystick_center: Vector2 = Vector2.ZERO
var max_joystick_dist: float = 75.0

func _ready():
	# Build UI programmatically for clean self-contained robustness
	var root_control = Control.new()
	root_control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root_control)

	# Top Bar Score & Restart Button
	var top_panel = Panel.new()
	top_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top_panel.custom_minimum_size = Vector2(0, 120)
	root_control.add_child(top_panel)

	score_label = Label.new()
	score_label.text = "COINS: 0 / 10"
	score_label.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	score_label.position = Vector2(40, 30)
	score_label.add_theme_font_size_override("font_size", 36)
	top_panel.add_child(score_label)

	var restart_btn = Button.new()
	restart_btn.text = "RESTART"
	restart_btn.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	restart_btn.custom_minimum_size = Vector2(180, 70)
	restart_btn.position = Vector2(-220, 25)
	restart_btn.add_theme_font_size_override("font_size", 28)
	restart_btn.pressed.connect(_on_restart_pressed)
	top_panel.add_child(restart_btn)

	win_label = Label.new()
	win_label.text = "TEMPLE CLEARED! VICTORY!"
	win_label.visible = false
	win_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	win_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	win_label.add_theme_font_size_override("font_size", 54)
	root_control.add_child(win_label)

	# Virtual Joystick (Bottom Left)
	joystick_base = Control.new()
	joystick_base.position = Vector2(120, 1650)
	joystick_base.custom_minimum_size = Vector2(180, 180)
	root_control.add_child(joystick_base)

	var base_bg = ColorRect.new()
	base_bg.color = Color(1, 1, 1, 0.2)
	base_bg.custom_minimum_size = Vector2(180, 180)
	base_bg.position = Vector2(-90, -90)
	joystick_base.add_child(base_bg)

	joystick_thumb = Control.new()
	joystick_thumb.custom_minimum_size = Vector2(80, 80)
	joystick_thumb.position = Vector2(-40, -40)
	var thumb_bg = ColorRect.new()
	thumb_bg.color = Color(1, 1, 1, 0.5)
	thumb_bg.custom_minimum_size = Vector2(80, 80)
	joystick_thumb.add_child(thumb_bg)
	joystick_base.add_child(joystick_thumb)

	# Jump Button (Bottom Right)
	var jump_btn = Button.new()
	jump_btn.text = "JUMP"
	jump_btn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	jump_btn.position = Vector2(-220, -220)
	jump_btn.custom_minimum_size = Vector2(160, 160)
	jump_btn.add_theme_font_size_override("font_size", 36)
	jump_btn.pressed.connect(_on_jump_pressed)
	root_control.add_child(jump_btn)

	# Spawn Coins dynamically in the Temple Arena
	call_deferred("_spawn_coins")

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
	cylinder_mesh.top_radius = 0.6
	cylinder_mesh.bottom_radius = 0.6
	cylinder_mesh.height = 0.2

	var cylinder_shape = CylinderShape3D.new()
	cylinder_shape.radius = 0.6
	cylinder_shape.height = 0.2

	for p in positions:
		var area = Area3D.new()
		area.set_script(coin_scene_script)
		area.transform.origin = p
		
		var mesh = MeshInstance3D.new()
		mesh.mesh = cylinder_mesh
		# Make coin golden
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color(1.0, 0.85, 0.1)
		mat.metallic = 0.9
		mat.roughness = 0.1
		mesh.material_override = mat
		area.add_child(mesh)

		var col = CollisionShape3D.new()
		col.shape = cylinder_shape
		area.add_child(col)

		area.coin_collected.connect(_on_coin_collected)
		coins_parent.add_child(area)

func _on_coin_collected():
	score += 1
	score_label.text = "COINS: %d / %d" % [score, total_coins]
	if score >= total_coins:
		win_label.visible = true

func _on_restart_pressed():
	get_tree().reload_current_scene()

func _on_jump_pressed():
	var player = get_node_or_null("../Player")
	if player and player.has_method("trigger_jump"):
		player.trigger_jump()

func _input(event):
	var player = get_node_or_null("../Player")
	if not player:
		return

	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < 540 and event.position.y > 1400:
				touch_active = true
				joystick_center = event.position
				joystick_base.global_position = joystick_center
		else:
			if touch_active:
				touch_active = false
				joystick_thumb.position = Vector2(-40, -40)
				if player.has_method("set_move_vector"):
					player.set_move_vector(Vector3.ZERO)

	elif event is InputEventScreenDrag and touch_active:
		var drag_offset = event.position - joystick_center
		if drag_offset.length() > max_joystick_dist:
			drag_offset = drag_offset.normalized() * max_joystick_dist
		joystick_thumb.position = drag_offset + Vector2(-40, -40)
		
		var norm_dir = drag_offset / max_joystick_dist
		if player.has_method("set_move_vector"):
			player.set_move_vector(Vector3(norm_dir.x, 0, norm_dir.y))