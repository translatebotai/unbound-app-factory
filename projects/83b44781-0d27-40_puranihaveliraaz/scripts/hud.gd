class_name GameHUD
extends CanvasLayer

## Full touch & luxury horror UI layer (layer = 10, PROCESS_MODE_ALWAYS):
## - Left side: VirtualJoystick (Move)
## - Right half ONLY (anchor_left = 0.45, MOUSE_FILTER_PASS): camera look swipe area
## - Bottom-right: TORCH toggle + contextual PICK UP / HIDE / EXIT / USE buttons
## - Objective chip, Timer, Inventory chips, Hinglish subtitle box,
##   danger vignette, Almirah slat peek overlay, Game Over ("Pakde Gaye!"),
##   and Escaped ("Bach Gaye!") screens with working PLAY AGAIN buttons.

signal look_swiped(delta: Vector2)
signal torch_pressed()
signal action_pressed()
signal play_again_pressed()

var joystick: VirtualJoystick

var _look_area: Control
var _look_touch_id: int = -1
var _last_look_pos: Vector2 = Vector2.ZERO

var _chapter_label: Label
var _objective_label: Label
var _timer_label: Label
var _inv_row: HBoxContainer
var _inv_chips: Dictionary = {}

var _subtitle_panel: PanelContainer
var _subtitle_label: Label

var _torch_btn: Button
var _action_btn: Button
var _vignette: ColorRect
var _almirah_overlay: Control

var _end_overlay: ColorRect
var _end_title: Label
var _end_desc: Label
var _end_time: Label
var _play_again_btn: Button


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# 1. Danger heartbeat red vignette (non-blocking)
	_vignette = ColorRect.new()
	_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vignette.color = Color(0.75, 0.04, 0.04, 0.0)
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_vignette)

	# 2. Almirah peek slats overlay (visible when hiding inside an Almirah)
	_almirah_overlay = Control.new()
	_almirah_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_almirah_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_almirah_overlay.visible = false
	root.add_child(_almirah_overlay)
	for i in range(6):
		var slat := ColorRect.new()
		slat.color = Color(0.05, 0.028, 0.015, 0.90)
		slat.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slat.anchor_left = float(i) / 6.0
		slat.anchor_right = slat.anchor_left + 0.115
		slat.anchor_top = 0.0
		slat.anchor_bottom = 1.0
		_almirah_overlay.add_child(slat)

	# 3. RIGHT-HALF ONLY Camera Look Swipe Zone (anchor_left = 0.45, MOUSE_FILTER_PASS)
	_look_area = Control.new()
	_look_area.name = "LookSwipeArea"
	_look_area.anchor_left = 0.45
	_look_area.anchor_top = 0.0
	_look_area.anchor_right = 1.0
	_look_area.anchor_bottom = 1.0
	_look_area.mouse_filter = Control.MOUSE_FILTER_PASS
	_look_area.gui_input.connect(_on_look_gui_input)
	root.add_child(_look_area)

	# 4. Left Side Analog Virtual Joystick (Move)
	joystick = VirtualJoystick.new()
	joystick.name = "MoveJoystick"
	joystick.anchor_left = 0.0
	joystick.anchor_top = 1.0
	joystick.anchor_right = 0.0
	joystick.anchor_bottom = 1.0
	joystick.offset_left = 36
	joystick.offset_top = -216
	joystick.offset_right = 216
	joystick.offset_bottom = -36
	root.add_child(joystick)

	# 5. Top-Left Luxury Objective & Timer HUD
	var top_card := _make_glass_panel(Color(0.06, 0.04, 0.04, 0.68), Color(0.92, 0.68, 0.34, 0.45), 14)
	top_card.anchor_left = 0.0
	top_card.anchor_top = 0.0
	top_card.offset_left = 20
	top_card.offset_top = 18
	top_card.offset_right = 460
	top_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top_card)

	var top_vbox := VBoxContainer.new()
	top_vbox.add_theme_constant_override("separation", 4)
	top_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_card.add_child(top_vbox)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 12)
	top_vbox.add_child(top_row)

	_chapter_label = Label.new()
	_chapter_label.text = "ADHYAY 1"
	_chapter_label.add_theme_font_size_override("font_size", 14)
	_chapter_label.add_theme_color_override("font_color", Color(1.0, 0.78, 0.36))
	top_row.add_child(_chapter_label)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(spacer)

	_timer_label = Label.new()
	_timer_label.text = "00:00"
	_timer_label.add_theme_font_size_override("font_size", 16)
	_timer_label.add_theme_color_override("font_color", Color(0.98, 0.94, 0.86))
	top_row.add_child(_timer_label)

	_objective_label = Label.new()
	_objective_label.text = "Upar ke Bedroom se Basement ki Chabi dhundho"
	_objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_objective_label.add_theme_font_size_override("font_size", 15)
	_objective_label.add_theme_color_override("font_color", Color(0.96, 0.92, 0.88))
	top_vbox.add_child(_objective_label)

	# Top-right compact inventory pills
	_inv_row = HBoxContainer.new()
	_inv_row.anchor_left = 1.0
	_inv_row.anchor_right = 1.0
	_inv_row.anchor_top = 0.0
	_inv_row.offset_left = -380
	_inv_row.offset_right = -20
	_inv_row.offset_top = 18
	_inv_row.alignment = BoxContainer.ALIGNMENT_END
	_inv_row.add_theme_constant_override("separation", 8)
	_inv_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_inv_row)

	for item_def in [
		["basement_key", "B-KEY"],
		["fuse", "FUSE"],
		["crowbar", "CROWBAR"],
		["main_key", "GATE KEY"]
	]:
		var chip := _make_glass_panel(Color(0.10, 0.07, 0.05, 0.65), Color(0.98, 0.78, 0.34, 0.85), 10)
		var lbl := Label.new()
		lbl.text = item_def[1]
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.50))
		chip.add_child(lbl)
		chip.visible = false
		_inv_row.add_child(chip)
		_inv_chips[item_def[0]] = chip

	# 6. Bottom-Right Action Buttons (TORCH + Contextual Action)
	var btn_box := HBoxContainer.new()
	btn_box.anchor_left = 1.0
	btn_box.anchor_top = 1.0
	btn_box.anchor_right = 1.0
	btn_box.anchor_bottom = 1.0
	btn_box.offset_left = -286
	btn_box.offset_top = -114
	btn_box.offset_right = -26
	btn_box.offset_bottom = -34
	btn_box.add_theme_constant_override("separation", 14)
	btn_box.alignment = BoxContainer.ALIGNMENT_END
	btn_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(btn_box)

	_torch_btn = _make_action_button("TORCH\nON", Vector2(106, 76), Color(0.24, 0.17, 0.09, 0.86), Color(1.0, 0.80, 0.38))
	_torch_btn.pressed.connect(func() -> void: torch_pressed.emit())
	btn_box.add_child(_torch_btn)

	_action_btn = _make_action_button("USE", Vector2(138, 76), Color(0.16, 0.12, 0.10, 0.70), Color(0.75, 0.70, 0.65, 0.55))
	_action_btn.disabled = true
	_action_btn.pressed.connect(func() -> void: action_pressed.emit())
	btn_box.add_child(_action_btn)

	# 7. Sleek Bottom-Center Hinglish Subtitle Bar
	_subtitle_panel = _make_glass_panel(Color(0.05, 0.03, 0.03, 0.78), Color(0.92, 0.68, 0.34, 0.35), 14)
	_subtitle_panel.anchor_left = 0.20
	_subtitle_panel.anchor_right = 0.76
	_subtitle_panel.anchor_top = 1.0
	_subtitle_panel.anchor_bottom = 1.0
	_subtitle_panel.offset_top = -132
	_subtitle_panel.offset_bottom = -28
	_subtitle_panel.visible = false
	_subtitle_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_subtitle_panel)

	_subtitle_label = Label.new()
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle_label.add_theme_font_size_override("font_size", 17)
	_subtitle_label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.82))
	_subtitle_panel.add_child(_subtitle_label)

	# 8. End Screen Overlay (Game Over "Pakde Gaye!" / Escaped "Bach Gaye!")
	_end_overlay = ColorRect.new()
	_end_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_overlay.color = Color(0.04, 0.02, 0.02, 0.88)
	_end_overlay.visible = false
	_end_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(_end_overlay)

	var end_center := CenterContainer.new()
	end_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_overlay.add_child(end_center)

	var end_card := _make_glass_panel(Color(0.10, 0.05, 0.05, 0.96), Color(0.95, 0.70, 0.34, 0.75), 22)
	end_card.custom_minimum_size = Vector2(480, 290)
	end_center.add_child(end_card)

	var ev := VBoxContainer.new()
	ev.alignment = BoxContainer.ALIGNMENT_CENTER
	ev.add_theme_constant_override("separation", 16)
	end_card.add_child(ev)

	_end_title = Label.new()
	_end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_title.add_theme_font_size_override("font_size", 42)
	_end_title.add_theme_color_override("font_color", Color(1.0, 0.34, 0.28))
	ev.add_child(_end_title)

	_end_desc = Label.new()
	_end_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_end_desc.add_theme_font_size_override("font_size", 18)
	_end_desc.add_theme_color_override("font_color", Color(0.96, 0.90, 0.82))
	ev.add_child(_end_desc)

	_end_time = Label.new()
	_end_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_time.add_theme_font_size_override("font_size", 24)
	_end_time.add_theme_color_override("font_color", Color(1.0, 0.82, 0.38))
	ev.add_child(_end_time)

	var btn_wrap := CenterContainer.new()
	ev.add_child(btn_wrap)

	_play_again_btn = _make_action_button("PLAY AGAIN", Vector2(220, 62), Color(0.88, 0.56, 0.20), Color(1.0, 0.90, 0.65))
	_play_again_btn.add_theme_color_override("font_color", Color(0.10, 0.05, 0.02))
	_play_again_btn.add_theme_font_size_override("font_size", 20)
	_play_again_btn.pressed.connect(func() -> void: play_again_pressed.emit())
	btn_wrap.add_child(_play_again_btn)


func _on_look_gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed and _look_touch_id == -1:
			_look_touch_id = st.index
			_last_look_pos = st.position
		elif not st.pressed and st.index == _look_touch_id:
			_look_touch_id = -1
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.index == _look_touch_id:
			var delta := sd.position - _last_look_pos
			_last_look_pos = sd.position
			look_swiped.emit(delta)


func _make_glass_panel(bg: Color, border: Color, radius: int) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = 1
	sb.border_width_right = 1
	sb.border_width_top = 1
	sb.border_width_bottom = 1
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	p.add_theme_stylebox_override("panel", sb)
	return p


func _make_action_button(label_text: String, min_sz: Vector2, bg: Color, border: Color) -> Button:
	var b := Button.new()
	b.text = label_text
	b.custom_minimum_size = min_sz
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 16)
	b.add_theme_color_override("font_color", Color(1.0, 0.94, 0.84))

	var normal := StyleBoxFlat.new()
	normal.bg_color = bg
	normal.border_color = border
	normal.border_width_left = 2
	normal.border_width_right = 2
	normal.border_width_top = 2
	normal.border_width_bottom = 2
	normal.corner_radius_top_left = 18
	normal.corner_radius_top_right = 18
	normal.corner_radius_bottom_left = 18
	normal.corner_radius_bottom_right = 18

	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = bg.lightened(0.20)

	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color(0.10, 0.08, 0.07, 0.45)
	disabled.border_color = Color(0.45, 0.40, 0.36, 0.30)

	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", normal)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("disabled", disabled)
	return b


func set_objective(title: String, desc: String) -> void:
	_chapter_label.text = title
	_objective_label.text = desc


func set_timer(elapsed_sec: float) -> void:
	_timer_label.text = StoryManager.format_time(elapsed_sec)


func set_subtitle(text: String, vis: bool) -> void:
	_subtitle_label.text = text
	_subtitle_panel.visible = vis and text.length() > 0


func set_inventory(items: Dictionary) -> void:
	for k in _inv_chips.keys():
		var chip: PanelContainer = _inv_chips[k]
		chip.visible = bool(items.get(k, false))


func set_torch_state(is_on: bool) -> void:
	_torch_btn.text = "TORCH\nON" if is_on else "TORCH\nOFF"
	_torch_btn.modulate = Color(1.0, 1.0, 1.0) if is_on else Color(0.68, 0.68, 0.72)


func set_hidden_overlay(is_hidden: bool) -> void:
	_almirah_overlay.visible = is_hidden
	joystick.visible = not is_hidden


func set_action_target(target: Dictionary) -> void:
	if target.is_empty():
		_action_btn.disabled = true
		_action_btn.text = "USE"
		_action_btn.modulate = Color(0.75, 0.75, 0.75, 0.65)
	else:
		_action_btn.disabled = false
		_action_btn.text = String(target.get("label", "USE"))
		_action_btn.modulate = Color(1.0, 1.0, 1.0, 1.0)


func set_danger_vignette(level: float) -> void:
	var pulse := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.011)
	_vignette.color = Color(0.72, 0.03, 0.03, clampf(level * (0.28 + pulse * 0.24), 0.0, 0.54))


func show_game_over(elapsed_sec: float) -> void:
	_end_title.text = "Pakde Gaye!"
	_end_title.add_theme_color_override("font_color", Color(1.0, 0.28, 0.24))
	_end_desc.text = "Haveli ke pret ne tumhe pakad liya. Dobara koshish karo aur almari mein chhupo!"
	_end_time.text = "Samay: " + StoryManager.format_time(elapsed_sec)
	_end_overlay.visible = true
	joystick.reset()


func show_escaped(elapsed_sec: float) -> void:
	_end_title.text = "Bach Gaye!"
	_end_title.add_theme_color_override("font_color", Color(0.45, 1.0, 0.55))
	_end_desc.text = "Shabash! Tumne Purani Haveli ka raaz suljha kar safely escape kar liya."
	_end_time.text = "Final Time: " + StoryManager.format_time(elapsed_sec)
	_end_overlay.visible = true
	joystick.reset()


func hide_end_screen() -> void:
	_end_overlay.visible = false
