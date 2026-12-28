extends CanvasLayer

signal thrust_changed(v: float)
signal thrust_released

var session
var erect_bar: ProgressBar
var arousal_bar: ProgressBar
var strip: Control
var strip_knob: ColorRect
var choice: HBoxContainer
var info: Label
var flash_lbl: Label
var pos_buttons := {}
var dragging := false
var pee_btn: Button

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var look := Control.new()
	look.set_anchors_preset(Control.PRESET_FULL_RECT)
	look.anchor_left = 0.45
	look.mouse_filter = Control.MOUSE_FILTER_PASS
	root.add_child(look)

	var title := Label.new()
	title.text = "NIGHT ROOM"
	title.add_theme_font_size_override("font_size", 18)
	title.position = Vector2(16, 10)
	root.add_child(title)

	var row := HBoxContainer.new()
	row.position = Vector2(16, 36)
	row.add_theme_constant_override("separation", 6)
	root.add_child(row)
	for id in session.POSITIONS:
		var b := Button.new()
		b.text = id.capitalize()
		b.custom_minimum_size = Vector2(94, 38)
		b.pressed.connect(func(): session.set_position(id); pee_btn.visible = (id == "pee"))
		row.add_child(b)
		pos_buttons[id] = b

	erect_bar = _bar(root, Vector2(16, 92), Color(0.95, 0.35, 0.45), "ERECTION")
	arousal_bar = _bar(root, Vector2(16, 148), Color(0.45, 0.85, 1.0), "AROUSAL")

	info = Label.new()
	info.position = Vector2(16, 210)
	info.add_theme_font_size_override("font_size", 13)
	info.modulate = Color(1, 1, 1, 0.75)
	info.text = "Strip ko upar-neeche drag karo (thrust). Jitni tez, utni jaldi erect.\nRuk gaye to neeche jayega."
	root.add_child(info)

	strip = Control.new()
	strip.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	strip.anchor_top = 1.0; strip.anchor_bottom = 1.0
	strip.offset_left = 40; strip.offset_top = -300
	strip.offset_right = 140; strip.offset_bottom = -90
	strip.mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color(0.1, 0.1, 0.12, 0.55)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_child(bg)
	strip_knob = ColorRect.new()
	strip_knob.color = Color(0.95, 0.45, 0.55, 0.9)
	strip_knob.size = Vector2(100, 26)
	strip_knob.position = Vector2(0, 200)
	strip_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_child(strip_knob)
	strip.gui_input.connect(_strip_input)
	root.add_child(strip)

	var auto_btn := Button.new()
	auto_btn.text = "AUTO"
	auto_btn.toggle_mode = true
	auto_btn.custom_minimum_size = Vector2(90, 46)
	auto_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	auto_btn.offset_left = -110; auto_btn.offset_top = -150
	auto_btn.offset_right = -20; auto_btn.offset_bottom = -104
	auto_btn.toggled.connect(func(on): session.auto = on)
	root.add_child(auto_btn)

	pee_btn = Button.new()
	pee_btn.text = "PISS"
	pee_btn.visible = false
	pee_btn.custom_minimum_size = Vector2(90, 46)
	pee_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	pee_btn.offset_left = -110; pee_btn.offset_top = -206
	pee_btn.offset_right = -20; pee_btn.offset_bottom = -160
	pee_btn.button_down.connect(func(): if session.game: session.game.pee(true))
	pee_btn.button_up.connect(func(): if session.game: session.game.pee(false))
	root.add_child(pee_btn)

	choice = HBoxContainer.new()
	choice.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	choice.offset_left = -170; choice.offset_top = -230
	choice.offset_right = 170; choice.offset_bottom = -170
	choice.add_theme_constant_override("separation", 14)
	choice.visible = false
	for pair in [["ANDAR", true], ["BAHAR", false]]:
		var b := Button.new()
		b.text = pair[0]
		b.custom_minimum_size = Vector2(150, 56)
		b.add_theme_font_size_override("font_size", 20)
		b.pressed.connect(func(): session.finish(pair[1]))
		choice.add_child(b)
	root.add_child(choice)

	flash_lbl = Label.new()
	flash_lbl.set_anchors_preset(Control.PRESET_CENTER)
	flash_lbl.offset_left = -200; flash_lbl.offset_top = -120
	flash_lbl.offset_right = 200; flash_lbl.offset_bottom = -60
	flash_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	flash_lbl.add_theme_font_size_override("font_size", 30)
	flash_lbl.modulate = Color(1, 1, 1, 0)
	root.add_child(flash_lbl)

func _bar(parent: Control, pos: Vector2, col: Color, label: String) -> ProgressBar:
	var l := Label.new()
	l.text = label
	l.position = pos
	l.add_theme_font_size_override("font_size", 12)
	parent.add_child(l)
	var b := ProgressBar.new()
	b.position = pos + Vector2(0, 16)
	b.custom_minimum_size = Vector2(190, 20)
	b.max_value = 1.0 if label == "ERECTION" else 100.0
	b.show_percentage = false
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.08, 0.10, 0.8)
	sb.corner_radius_top_left = 6
	sb.corner_radius_top_right = 6
	sb.corner_radius_bottom_left = 6
	sb.corner_radius_bottom_right = 6
	b.add_theme_stylebox_override("background", sb)
	var fb := StyleBoxFlat.new()
	fb.bg_color = col
	fb.corner_radius_top_left = 6
	fb.corner_radius_top_right = 6
	fb.corner_radius_bottom_left = 6
	fb.corner_radius_bottom_right = 6
	b.add_theme_stylebox_override("fill", fb)
	parent.add_child(b)
	return b

func _strip_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		dragging = e.pressed
		if dragging: _set_from_y(e.position.y)
		else: thrust_released.emit()
	elif e is InputEventMouseMotion and dragging:
		_set_from_y(e.position.y)

func _set_from_y(y: float) -> void:
	var v := clamp(1.0 - (y / max(strip.size.y, 1.0)), 0.0, 1.0)
	strip_knob.position.y = (1.0 - v) * (strip.size.y - strip_knob.size.y)
	thrust_changed.emit(v)

func update_meters(e: float, a: float) -> void:
	erect_bar.value = e
	arousal_bar.value = a

func show_choice() -> void:
	choice.visible = true
	flash("Nikalne se pehle chuno: ANDAR ya BAHAR")

func hide_choice() -> void:
	choice.visible = false

func set_position_active(id: String) -> void:
	for k in pos_buttons:
		pos_buttons[k].button_pressed = (k == id)

func flash(text: String) -> void:
	flash_lbl.text = text
	var tw := create_tween()
	tw.tween_property(flash_lbl, "modulate:a", 1.0, 0.2)
	tw.tween_interval(1.6)
	tw.tween_property(flash_lbl, "modulate:a", 0.0, 0.5)