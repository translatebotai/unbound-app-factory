extends CanvasLayer

var player: Node = null
var _tts_lines: Dictionary = {}
var _audio_player: AudioStreamPlayer = null
var _subtitle_timer: float = 0.0

# Virtual joystick state
var _joy_touch_id: int = -1
var _joy_center: Vector2 = Vector2.ZERO
var _joy_radius: float = 64.0
var _joy_base: Control
var _joy_knob: ColorRect

# Look pad state
var _look_touch_id: int = -1
var _look_mouse_pressed: bool = false
var _look_zone: Control

# UI Widgets
var _day_label: Label
var _subtitle_panel: PanelContainer
var _subtitle_label: Label
var _prompt_label: Label
var _torch_btn: Button
var _interact_btn: Button
var _hide_btn: Button
var _fuse_slot: Label
var _key_slot: Label
var _overlay_panel: ColorRect
var _overlay_title: Label
var _overlay_sub: Label
var _restart_btn: Button

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = false
	_audio_player = AudioStreamPlayer.new()
	add_child(_audio_player)
	_load_tts_manifest()
	_build_ui()

func bind_player(p: Node) -> void:
	player = p
	if player != null and player.has_method("set_hud"):
		player.set_hud(self)

func _load_tts_manifest() -> void:
	var path := "res://audio/tts_manifest.json"
	if not FileAccess.file_exists(path):
		return
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY and parsed.has("lines"):
		for item in parsed["lines"]:
			if typeof(item) == TYPE_DICTIONARY and item.has("id"):
				_tts_lines[item["id"]] = item

func _build_ui() -> void:
	# Right-half swipe camera look zone (anchor_left = 0.45, MOUSE_FILTER_PASS so buttons still work!)
	_look_zone = Control.new()
	_look_zone.anchor_left = 0.45
	_look_zone.anchor_top = 0.0
	_look_zone.anchor_right = 1.0
	_look_zone.anchor_bottom = 1.0
	_look_zone.mouse_filter = Control.MOUSE_FILTER_PASS
	_look_zone.gui_input.connect(_on_look_gui_input)
	add_child(_look_zone)

	# Crosshair center dot
	var crosshair := ColorRect.new()
	crosshair.color = Color(1, 0.92, 0.75, 0.8)
	crosshair.custom_minimum_size = Vector2(6, 6)
	crosshair.anchor_left = 0.5
	crosshair.anchor_top = 0.5
	crosshair.anchor_right = 0.5
	crosshair.anchor_bottom = 0.5
	crosshair.offset_left = -3
	crosshair.offset_top = -3
	crosshair.offset_right = 3
	crosshair.offset_bottom = 3
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(crosshair)

	# Top-left Day badge
	var top_bar := PanelContainer.new()
	top_bar.offset_left = 20
	top_bar.offset_top = 16
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tb_style := StyleBoxFlat.new()
	tb_style.bg_color = Color(0.06, 0.03, 0.03, 0.78)
	tb_style.border_color = Color(0.65, 0.15, 0.12, 0.9)
	tb_style.set_border_width_all(2)
	tb_style.set_corner_radius_all(8)
	tb_style.set_content_margin_all(10)
	top_bar.add_theme_stylebox_override("panel", tb_style)
	_day_label = Label.new()
	_day_label.text = "DAY 1 / 5  |  HAVELI ESCAPE 3D"
	_day_label.add_theme_font_size_override("font_size", 19)
	_day_label.add_theme_color_override("font_color", Color(0.95, 0.82, 0.65))
	top_bar.add_child(_day_label)
	add_child(top_bar)

	# Top-center Hindi Subtitle Box
	_subtitle_panel = PanelContainer.new()
	_subtitle_panel.anchor_left = 0.18
	_subtitle_panel.anchor_right = 0.82
	_subtitle_panel.anchor_top = 0.03
	_subtitle_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sub_style := StyleBoxFlat.new()
	sub_style.bg_color = Color(0.03, 0.02, 0.02, 0.84)
	sub_style.border_color = Color(0.85, 0.68, 0.25, 0.85)
	sub_style.set_border_width_all(2)
	sub_style.set_corner_radius_all(10)
	sub_style.set_content_margin_all(12)
	_subtitle_panel.add_theme_stylebox_override("panel", sub_style)
	_subtitle_label = Label.new()
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle_label.add_theme_font_size_override("font_size", 21)
	_subtitle_label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.72))
	_subtitle_panel.add_child(_subtitle_label)
	_subtitle_panel.visible = false
	add_child(_subtitle_panel)

	# Center contextual prompt label
	_prompt_label = Label.new()
	_prompt_label.anchor_left = 0.3
	_prompt_label.anchor_right = 0.7
	_prompt_label.anchor_top = 0.56
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.add_theme_font_size_override("font_size", 20)
	_prompt_label.add_theme_color_override("font_color", Color(1, 0.86, 0.45))
	_prompt_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_prompt_label)

	# Bottom-center Inventory Bar (Fuse + Golden Master Key)
	var inv_panel := PanelContainer.new()
	inv_panel.anchor_left = 0.34
	inv_panel.anchor_right = 0.66
	inv_panel.anchor_top = 0.86
	inv_panel.anchor_bottom = 0.97
	inv_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var inv_style := StyleBoxFlat.new()
	inv_style.bg_color = Color(0.05, 0.04, 0.04, 0.82)
	inv_style.border_color = Color(0.55, 0.44, 0.25, 0.85)
	inv_style.set_border_width_all(2)
	inv_style.set_corner_radius_all(10)
	inv_style.set_content_margin_all(8)
	inv_panel.add_theme_stylebox_override("panel", inv_style)
	var inv_hbox := HBoxContainer.new()
	inv_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	inv_hbox.add_theme_constant_override("separation", 24)
	_fuse_slot = Label.new()
	_fuse_slot.text = "[ ] FUSE"
	_fuse_slot.add_theme_font_size_override("font_size", 18)
	_key_slot = Label.new()
	_key_slot.text = "[ ] SUNEHRI CHABI"
	_key_slot.add_theme_font_size_override("font_size", 18)
	inv_hbox.add_child(_fuse_slot)
	inv_hbox.add_child(_key_slot)
	inv_panel.add_child(inv_hbox)
	add_child(inv_panel)

	# Left Virtual Joystick Area
	_joy_base = Control.new()
	_joy_base.anchor_left = 0.0
	_joy_base.anchor_top = 0.52
	_joy_base.anchor_right = 0.26
	_joy_base.anchor_bottom = 1.0
	_joy_base.mouse_filter = Control.MOUSE_FILTER_STOP
	_joy_base.gui_input.connect(_on_joystick_gui_input)

	var joy_ring := Panel.new()
	joy_ring.position = Vector2(56, 78)
	joy_ring.size = Vector2(148, 148)
	joy_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ring_style := StyleBoxFlat.new()
	ring_style.bg_color = Color(0.12, 0.1, 0.1, 0.45)
	ring_style.border_color = Color(0.85, 0.75, 0.55, 0.7)
	ring_style.set_border_width_all(3)
	ring_style.set_corner_radius_all(74)
	joy_ring.add_theme_stylebox_override("panel", ring_style)
	_joy_base.add_child(joy_ring)

	_joy_knob = ColorRect.new()
	_joy_knob.color = Color(0.92, 0.76, 0.42, 0.85)
	_joy_knob.size = Vector2(54, 54)
	_joy_knob.position = Vector2(56 + 47, 78 + 47)
	_joy_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joy_base.add_child(_joy_knob)
	_joy_center = Vector2(56 + 74, 78 + 74)
	add_child(_joy_base)

	# Right-side Action Buttons: TORCH, INTERACT, HIDE
	var btn_box := VBoxContainer.new()
	btn_box.anchor_left = 0.80
	btn_box.anchor_right = 0.98
	btn_box.anchor_top = 0.46
	btn_box.anchor_bottom = 0.95
	btn_box.alignment = BoxContainer.ALIGNMENT_END
	btn_box.add_theme_constant_override("separation", 12)
	btn_box.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_torch_btn = _make_action_btn("TORCH: ON", Color(0.65, 0.48, 0.12, 0.9))
	_torch_btn.pressed.connect(func():
		if player != null: player.toggle_torch()
	)
	btn_box.add_child(_torch_btn)

	_hide_btn = _make_action_btn("HIDE", Color(0.18, 0.35, 0.55, 0.9))
	_hide_btn.pressed.connect(func():
		if player != null: player.trigger_hide_button()
	)
	_hide_btn.visible = false
	btn_box.add_child(_hide_btn)

	_interact_btn = _make_action_btn("INTERACT", Color(0.62, 0.14, 0.14, 0.92))
	_interact_btn.pressed.connect(func():
		if player != null: player.trigger_interact()
	)
	btn_box.add_child(_interact_btn)
	add_child(btn_box)

	# Jumpscare / Victory Fullscreen Overlay
	_overlay_panel = ColorRect.new()
	_overlay_panel.anchor_right = 1.0
	_overlay_panel.anchor_bottom = 1.0
	_overlay_panel.color = Color(0.12, 0.0, 0.0, 0.88)
	_overlay_panel.visible = false
	_overlay_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var ov_vbox := VBoxContainer.new()
	ov_vbox.anchor_left = 0.15
	ov_vbox.anchor_right = 0.85
	ov_vbox.anchor_top = 0.25
	ov_vbox.anchor_bottom = 0.78
	ov_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	ov_vbox.add_theme_constant_override("separation", 18)

	_overlay_title = Label.new()
	_overlay_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay_title.add_theme_font_size_override("font_size", 46)
	_overlay_title.add_theme_color_override("font_color", Color(1.0, 0.25, 0.25))
	ov_vbox.add_child(_overlay_title)

	_overlay_sub = Label.new()
	_overlay_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_overlay_sub.add_theme_font_size_override("font_size", 24)
	_overlay_sub.add_theme_color_override("font_color", Color(1.0, 0.92, 0.78))
	ov_vbox.add_child(_overlay_sub)

	_restart_btn = _make_action_btn("DUBARA KHELO (RESTART)", Color(0.18, 0.52, 0.24, 0.95))
	_restart_btn.visible = false
	_restart_btn.pressed.connect(func(): get_tree().reload_current_scene())
	ov_vbox.add_child(_restart_btn)

	_overlay_panel.add_child(ov_vbox)
	add_child(_overlay_panel)

func _make_action_btn(label_txt: String, bg_col: Color) -> Button:
	var btn := Button.new()
	btn.text = label_txt
	btn.custom_minimum_size = Vector2(180, 58)
	btn.add_theme_font_size_override("font_size", 19)
	btn.add_theme_color_override("font_color", Color.WHITE)
	var st := StyleBoxFlat.new()
	st.bg_color = bg_col
	st.border_color = Color(1.0, 0.88, 0.62, 0.85)
	st.set_border_width_all(2)
	st.set_corner_radius_all(12)
	btn.add_theme_stylebox_override("normal", st)
	var st_p := st.duplicate() as StyleBoxFlat
	st_p.bg_color = bg_col.lightened(0.2)
	btn.add_theme_stylebox_override("pressed", st_p)
	btn.add_theme_stylebox_override("hover", st_p)
	return btn

func _process(delta: float) -> void:
	if _subtitle_timer > 0.0:
		_subtitle_timer -= delta
		if _subtitle_timer <= 0.0 and _subtitle_panel != null:
			_subtitle_panel.visible = false

func _on_joystick_gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _joy_touch_id == -1:
			_joy_touch_id = event.index
			_update_joystick(event.position)
		elif not event.pressed and event.index == _joy_touch_id:
			_joy_touch_id = -1
			_reset_joystick()
	elif event is InputEventScreenDrag and event.index == _joy_touch_id:
		_update_joystick(event.position)
	elif not DisplayServer.is_touchscreen_available():
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed and _joy_touch_id == -1:
				_joy_touch_id = 99
				_update_joystick(event.position)
			elif not event.pressed and _joy_touch_id == 99:
				_joy_touch_id = -1
				_reset_joystick()
		elif event is InputEventMouseMotion and _joy_touch_id == 99:
			_update_joystick(event.position)

func _update_joystick(local_pos: Vector2) -> void:
	var offset := local_pos - _joy_center
	if offset.length() > _joy_radius:
		offset = offset.normalized() * _joy_radius
	if _joy_knob != null:
		_joy_knob.position = _joy_center + offset - (_joy_knob.size * 0.5)
	if player != null and player.has_method("set_joystick_vector"):
		player.set_joystick_vector(offset / _joy_radius)

func _reset_joystick() -> void:
	if _joy_knob != null:
		_joy_knob.position = _joy_center - (_joy_knob.size * 0.5)
	if player != null and player.has_method("set_joystick_vector"):
		player.set_joystick_vector(Vector2.ZERO)

func _on_look_gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _look_touch_id == -1:
			_look_touch_id = event.index
		elif not event.pressed and event.index == _look_touch_id:
			_look_touch_id = -1
	elif event is InputEventScreenDrag and event.index == _look_touch_id:
		if player != null and player.has_method("add_look_delta"):
			player.add_look_delta(event.relative)
	elif not DisplayServer.is_touchscreen_available():
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			_look_mouse_pressed = event.pressed
		elif event is InputEventMouseMotion and _look_mouse_pressed:
			if player != null and player.has_method("add_look_delta"):
				player.add_look_delta(event.relative)

func play_voice_line(line_id: String, fallback_text: String = "") -> void:
	var txt := fallback_text
	var duration := 4.5
	var audio_path := ""
	if _tts_lines.has(line_id):
		var entry: Dictionary = _tts_lines[line_id]
		txt = str(entry.get("text", fallback_text))
		duration = float(entry.get("duration", 4.5))
		audio_path = str(entry.get("audio_path", ""))
	if txt != "" and _subtitle_label != null and _subtitle_panel != null:
		_subtitle_label.text = txt
		_subtitle_panel.visible = true
		_subtitle_timer = duration
	if audio_path != "" and ResourceLoader.exists(audio_path):
		var stream = load(audio_path)
		if stream is AudioStream and _audio_player != null:
			_audio_player.stream = stream
			_audio_player.play()

func update_torch_button(is_on: bool) -> void:
	if _torch_btn != null:
		_torch_btn.text = "TORCH: ON" if is_on else "TORCH: OFF"

func update_inventory(has_fuse: bool, has_key: bool) -> void:
	if _fuse_slot != null:
		_fuse_slot.text = "[OK] FUSE" if has_fuse else "[ ] FUSE"
		_fuse_slot.add_theme_color_override("font_color", Color(0.45, 1.0, 0.55) if has_fuse else Color(0.7, 0.7, 0.7))
	if _key_slot != null:
		_key_slot.text = "[OK] SUNEHRI CHABI" if has_key else "[ ] SUNEHRI CHABI"
		_key_slot.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3) if has_key else Color(0.7, 0.7, 0.7))

func update_day(day: int, max_d: int) -> void:
	if _day_label != null:
		_day_label.text = "DAY %d / %d  |  HAVELI ESCAPE 3D" % [day, max_d]

func update_context_prompt(inter: Interactable, p: Node) -> void:
	var is_hid := bool(p != null and p.get("is_hidden"))
	if _hide_btn != null:
		_hide_btn.visible = is_hid or (inter != null and inter.kind == "hide_spot")
		_hide_btn.text = "EXIT HIDE" if is_hid else "HIDE"
	if inter != null:
		_prompt_label.text = inter.get_prompt(p)
		_interact_btn.text = "EXIT HIDE" if is_hid else "INTERACT"
		_interact_btn.disabled = false
	else:
		_prompt_label.text = "ALMIRAH MEIN CHHUPE HAIN..." if is_hid else ""
		_interact_btn.text = "EXIT HIDE" if is_hid else "INTERACT"
		_interact_btn.disabled = not is_hid

func show_jumpscare(day: int, max_d: int) -> void:
	if _overlay_panel == null:
		return
	_overlay_panel.color = Color(0.28, 0.0, 0.0, 0.90)
	_overlay_panel.visible = true
	if day >= max_d:
		_overlay_title.text = "GAME OVER!"
		_overlay_sub.text = "Aap 5 dinon mein Haveli se nahi nikal paaye..."
		_restart_btn.visible = true
	else:
		_overlay_title.text = "PREY PAKDA GAYA!"
		_overlay_sub.text = "Day %d khatam... Agli subah phir koshish karo!" % day
		_restart_btn.visible = false
		var tw := create_tween()
		tw.tween_interval(2.0)
		tw.tween_callback(func(): _overlay_panel.visible = false)

func show_victory(day: int) -> void:
	if _overlay_panel == null:
		return
	_overlay_panel.color = Color(0.03, 0.14, 0.05, 0.92)
	_overlay_panel.visible = true
	_overlay_title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.35))
	_overlay_title.text = "HAVELI SE AZAADI!"
	_overlay_sub.text = "Badhai ho! Aapne Day %d par Fuse aur Sunehri Chabi ki madad se Haveli paar kar li!" % day
	_restart_btn.visible = true