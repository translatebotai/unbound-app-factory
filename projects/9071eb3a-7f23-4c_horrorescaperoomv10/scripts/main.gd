extends Node3D

## Main Game Controller managing gameplay state, UI overlays, inventory, timer, and audio triggers.

var has_key: bool = false
var game_won: bool = false
var elapsed_time: float = 0.0
var final_escaped_time: float = 0.0

var ui_layer: CanvasLayer
var timer_label: Label
var subtitle_label: Label
var escape_panel: PanelContainer
var final_time_label: Label
var key_badge: Label
var inspect_prompt: Label

func _ready() -> void:
	_build_ui()
	AudioManager.subtitle_changed.connect(_on_subtitle_changed)
	
	# Play intro dialogue in Hinglish
	AudioManager.play_voice("hi_intro", "Yahan kitna andhera hai! Table se sone ki chabi uthao aur corridor ke raste bahar niklo.", 5.0)

	# Connect key pickup and exit door signals via group / find
	await get_tree().process_frame
	var key_node = get_node_or_null("GoldenKey")
	if key_node and key_node.has_signal("key_picked_up"):
		key_node.key_picked_up.connect(_on_key_picked_up)

	var door_node = get_node_or_null("ExitDoorArea")
	if door_node and door_node.has_signal("door_interacted"):
		door_node.door_interacted.connect(_on_exit_door_interacted)


func _process(delta: float) -> void:
	if not game_won:
		elapsed_time += delta
		var mins = int(elapsed_time) / 60
		var secs = int(elapsed_time) % 60
		timer_label.text = "⏱️ %02d:%02d" % [mins, secs]

	# Check player proximity to key and door for prompt
	var player = get_node_or_null("Player")
	if player and not game_won:
		var key = get_node_or_null("GoldenKey")
		if key and not has_key and player.global_position.distance_to(key.global_position) < 2.2:
			inspect_prompt.text = "[ TAP 'PICKUP' TO TAKE KEY ]"
			inspect_prompt.visible = true
			if Input.is_action_just_pressed("ui_accept") or player.wants_pickup:
				_on_key_picked_up()
				player.wants_pickup = false
		else:
			var door = get_node_or_null("ExitDoorArea")
			if door and player.global_position.distance_to(door.global_position) < 2.5:
				if has_key:
					inspect_prompt.text = "[ TAP TO OPEN ESCAPE DOOR ]"
				else:
					inspect_prompt.text = "[ LOCKED: FIND GOLDEN KEY FIRST ]"
				inspect_prompt.visible = true
			else:
				inspect_prompt.visible = false


func _on_key_picked_up() -> void:
	if has_key:
		return
	has_key = true
	key_badge.text = "🔑 KEY ACQUIRED"
	key_badge.modulate = Color(1.2, 1.1, 0.6, 1)
	AudioManager.play_sfx("key_pickup")
	AudioManager.play_voice("hi_key", "Sone ki chabi mil gayi! Ab jaldi se exit door ke paas jao.", 4.0)
	
	var key = get_node_or_null("GoldenKey")
	if key:
		key.queue_free()


func _on_exit_door_interacted() -> void:
	if game_won:
		return
	if has_key:
		game_won = true
		final_escaped_time = elapsed_time
		AudioManager.play_sfx("door_open")
		AudioManager.play_voice("hi_win", "Shabash! Tumne successfully escape kar liya!", 5.0)
		_show_escape_screen()
	else:
		AudioManager.play_sfx("door_locked")
		AudioManager.play_voice("hi_door", "Darwaza locked hai! Pehle wooden table se chabi dhoondho.", 4.0)


func _on_subtitle_changed(text: String, visible_now: bool) -> void:
	if subtitle_label:
		subtitle_label.text = text
		subtitle_label.visible = visible_now


func _build_ui() -> void:
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 10
	add_child(ui_layer)

	# Timer & Key status at top
	var top_hbox = HBoxContainer.new()
	top_hbox.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_hbox.offset_left = 24
	top_hbox.offset_right = -24
	top_hbox.offset_top = 16
	top_hbox.alignment = BoxContainer.ALIGNMENT_SPACE_BETWEEN
	ui_layer.add_child(top_hbox)

	timer_label = Label.new()
	timer_label.text = "⏱️ 00:00"
	timer_label.add_theme_font_size_override("font_size", 24)
	top_hbox.add_child(timer_label)

	key_badge = Label.new()
	key_badge.text = "🔑 KEY: MISSING"
	key_badge.add_theme_font_size_override("font_size", 22)
	key_badge.modulate = Color(0.8, 0.8, 0.8, 0.8)
	top_hbox.add_child(key_badge)

	# Subtitle at bottom center
	subtitle_label = Label.new()
	subtitle_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	subtitle_label.offset_bottom = -70
	subtitle_label.offset_left = 120
	subtitle_label.offset_right = -120
	subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle_label.add_theme_font_size_override("font_size", 20)
	subtitle_label.visible = false
	ui_layer.add_child(subtitle_label)

	# Interaction prompt
	inspect_prompt = Label.new()
	inspect_prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	inspect_prompt.offset_top = -140
	inspect_prompt.offset_bottom = -110
	inspect_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inspect_prompt.add_theme_font_size_override("font_size", 22)
	inspect_prompt.modulate = Color(1, 0.9, 0.5, 1)
	inspect_prompt.visible = false
	ui_layer.add_child(inspect_prompt)

	# Escape Win Popup (Hidden initially)
	escape_panel = PanelContainer.new()
	escape_panel.set_anchors_preset(Control.PRESET_CENTER)
	escape_panel.offset_left = -220
	escape_panel.offset_right = 220
	escape_panel.offset_top = -160
	escape_panel.offset_bottom = 160
	escape_panel.visible = false
	ui_layer.add_child(escape_panel)

	var vbox = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	escape_panel.add_child(vbox)

	var title = Label.new()
	title.text = "🎉 ESCAPED!"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 34)
	vbox.add_child(title)

	final_time_label = Label.new()
	final_time_label.text = "Escape Time: 00:00"
	final_time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	final_time_label.add_theme_font_size_override("font_size", 22)
	vbox.add_child(final_time_label)

	var restart_btn = Button.new()
	restart_btn.text = "PLAY AGAIN"
	restart_btn.custom_minimum_size = Vector2(180, 50)
	restart_btn.pressed.connect(func(): get_tree().reload_current_scene())
	vbox.add_child(restart_btn)


func _show_escape_screen() -> void:
	var mins = int(final_escaped_time) / 60
	var secs = int(final_escaped_time) % 60
	final_time_label.text = "Escape Time: %02d:%02d" % [mins, secs]
	escape_panel.visible = true
