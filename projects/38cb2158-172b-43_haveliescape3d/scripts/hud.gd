extends CanvasLayer

var game: Node
var objective_label: Label
var inventory_label: Label
var timer_label: Label
var subtitle_label: Label
var action_button: Button
var end_panel: PanelContainer
var joystick_center := Vector2.ZERO
var joystick_vector := Vector2.ZERO
var joystick_active := false
var look_active := false
var last_look := Vector2.ZERO
var look_area: Control
var joystick_area: Control
var hidden_label: Label

func setup(game_node: Node) -> void:
	game = game_node
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(root)
	objective_label = _label(root, Vector2(22, 16), Vector2(780, 38), 21)
	inventory_label = _label(root, Vector2(22, 55), Vector2(500, 32), 18)
	timer_label = _label(root, Vector2(1120, 16), Vector2(140, 38), 21)
	timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hidden_label = _label(root, Vector2(520, 20), Vector2(240, 35), 18)
	hidden_label.text = ""
	subtitle_label = _label(root, Vector2(210, 590), Vector2(860, 76), 22)
	subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	subtitle_label.add_theme_color_override("font_color", Color(1, 0.88, 0.58))
	subtitle_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	subtitle_label.add_theme_constant_override("shadow_offset_x", 2)
	subtitle_label.add_theme_constant_override("shadow_offset_y", 2)
	# Touch look panel occupies right 55% only; action buttons are above it.
	look_area = Control.new()
	look_area.anchor_left = 0.45
	look_area.anchor_top = 0.12
	look_area.anchor_right = 1.0
	look_area.anchor_bottom = 0.88
	look_area.mouse_filter = Control.MOUSE_FILTER_PASS
	root.add_child(look_area)
	look_area.gui_input.connect(_on_look_input)
	joystick_area = Control.new()
	joystick_area.position = Vector2(35, 475)
	joystick_area.size = Vector2(190, 190)
	joystick_area.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(joystick_area)
	joystick_area.gui_input.connect(_on_joystick_input)
	_add_button(root, "TORCH", Vector2(1030, 610), Vector2(105, 55), _torch_pressed)
	action_button = _add_button(root, "PICK UP", Vector2(1140, 610), Vector2(125, 55), _action_pressed)
	_add_button(root, "PAUSE", Vector2(1130, 75), Vector2(115, 48), _pause_pressed)
	refresh_status()
	set_process(true)

func _label(parent: Control, pos: Vector2, size: Vector2, font_size: int) -> Label:
	var label := Label.new()
	label.position = pos
	label.size = size
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color(0.96, 0.9, 0.76))
	label.add_theme_color_override("font_shadow_color", Color.BLACK)
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	parent.add_child(label)
	return label

func _add_button(parent: Control, text_value: String, pos: Vector2, size_value: Vector2, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text_value
	button.position = pos
	button.size = size_value
	button.add_theme_font_size_override("font_size", 17)
	button.add_theme_color_override("font_color", Color(1, 0.88, 0.62))
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.028, 0.02, 0.88)
	style.border_color = Color(0.72, 0.42, 0.12)
	style.set_border_width_all(2)
	style.set_corner_radius_all(9)
	button.add_theme_stylebox_override("normal", style)
	button.add_theme_stylebox_override("hover", style)
	button.add_theme_stylebox_override("pressed", style)
	parent.add_child(button)
	button.pressed.connect(callback)
	return button

func _process(_delta: float) -> void:
	if game == null or game.game_state != "playing":
		return
	var target: Node3D = game.get_nearest_interaction()
	if target:
		var kind := str(target.get_meta("kind", ""))
		match kind:
			"fuse", "key": action_button.text = "PICK UP"
			"hide": action_button.text = "HIDE"
			"exit_hide": action_button.text = "EXIT"
			"power": action_button.text = "USE"
			"gate": action_button.text = "USE"
	else:
		action_button.text = ""
	action_button.disabled = target == null

func refresh_status() -> void:
	if not is_instance_valid(objective_label):
		return
	objective_label.text = "OBJECTIVE  " + game.objective
	inventory_label.text = "INVENTORY  Fuse: %s     Golden Key: %s" % ["YES" if game.has_fuse else "NO", "YES" if game.has_key else "NO"]

func set_timer(seconds: float) -> void:
	timer_label.text = "%02d:%02d" % [int(seconds) / 60, int(seconds) % 60]

func show_subtitle(value: String) -> void:
	subtitle_label.text = value
	var timer := get_tree().create_timer(4.0, true, false, true)
	timer.timeout.connect(func(): if is_instance_valid(subtitle_label): subtitle_label.text = "")

func set_hidden(value: bool) -> void:
	hidden_label.text = "CHHUPE HUE HO" if value else ""

func _action_pressed() -> void:
	if game == null:
		return
	var target: Node3D = game.get_nearest_interaction()
	if target:
		game.on_interact(target)

func _torch_pressed() -> void:
	game.player.toggle_torch()

func _pause_pressed() -> void:
	if get_tree().paused:
		get_tree().paused = false
		return
	get_tree().paused = true
	var dialog := AcceptDialog.new()
	dialog.title = "Game Paused"
	dialog.dialog_text = "Resume karne ke liye OK dabayein."
	dialog.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(dialog)
	dialog.confirmed.connect(func(): get_tree().paused = false)
	dialog.canceled.connect(func(): get_tree().paused = false)
	dialog.popup_centered()

func _on_joystick_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		joystick_active = event.pressed
		if not event.pressed:
			joystick_vector = Vector2.ZERO
			game.player.set_move_input(Vector2.ZERO)
	elif event is InputEventScreenDrag and joystick_active:
		var center := joystick_area.size * 0.5
		joystick_vector = ((event.position - center) / 65.0).limit_length(1.0)
		game.player.set_move_input(joystick_vector)
	elif event is InputEventMouseButton:
		joystick_active = event.pressed
	elif event is InputEventMouseMotion and joystick_active:
		joystick_vector = ((event.position - joystick_area.size * 0.5) / 65.0).limit_length(1.0)
		game.player.set_move_input(joystick_vector)

func _on_look_input(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		game.player.add_look_input(event.relative)
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		game.player.add_look_input(event.relative)

func show_end_screen(message: String, won: bool) -> void:
	var panel := PanelContainer.new()
	panel.process_mode = Node.PROCESS_MODE_ALWAYS
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-280, -130)
	panel.size = Vector2(560, 260)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.025, 0.018, 0.02, 0.97)
	style.border_color = Color(0.78, 0.46, 0.12)
	style.set_border_width_all(3)
	style.set_corner_radius_all(14)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 22)
	panel.add_child(column)
	var title := Label.new()
	title.text = message
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	column.add_child(title)
	var button := Button.new()
	button.text = "PLAY AGAIN"
	button.custom_minimum_size = Vector2(220, 58)
	column.add_child(button)
	button.pressed.connect(game.restart_game)
	if won:
		title.add_theme_color_override("font_color", Color(1, 0.8, 0.3))
