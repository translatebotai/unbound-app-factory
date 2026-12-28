extends CanvasLayer

signal thrust_changed(v: float)
signal thrust_released

const POSITIONS := ["doggy", "missionary", "blowjob", "handjob", "pee"]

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
	title.position = Vector2(16, 10)
	title.add_theme_font_size_override("font_size", 18)
	root.add_child(title)

	var row := HBoxContainer.new()
	row.position = Vector2(16, 36)
	row.add_theme_constant_override("separation", 6)
	root.add_child(row)
	for id in POSITIONS:
		var pid: String = id
		var b := Button.new()
		b.text = pid.capitalize()
		b.custom_minimum_size = Vector2(94, 38)
		b.pressed.connect(_on_pos_pressed.bind(pid))
		row.add_child(b)
		pos_buttons[pid] = b

	erect_bar = _bar(root, Vector2(16, 92), Color(0.95, 0.35, 0.45), "ERECTION", 1.0)
	arousal_bar = _bar(root, Vector2(16, 148), Color(0.45, 0.85, 1.0), "AROUSAL", 100.0)

	info = Label.new()
	info.position = Vector2(16, 210)
	info.add_theme_font_size_override("font_size", 13)
	info.modulate = Color(1, 1, 1, 0.75)
	info.text = "Pink strip ko upar-neeche drag karo (thrust).\nJitni tez, utni jaldi erect. Ruk gaye to neeche jayega."
	root.add_child(info)

	strip = Control.new()
	strip.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	strip.anchor_top = 1.0
	strip.anchor_bottom = 1.0
	strip.offset_left = 40
	strip.offset_top = -300
	strip.offset_right = 140
	strip.offset_bottom = -90
	strip.mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color(0.1, 0.1, 0.12, 0.55)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_child(bg)
	strip_knob = ColorRect.new()
	strip_knob.color = Color(0.95, 0.45, 0.55, 0.9)
	strip_knob.size = Vector2(100, 26)
	strip_knob.position = Vector2(0, 184)
	strip_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_child(strip_knob)
	strip.gui_input.connect(_strip_input)
	root.add_child(strip)

	var auto_btn := Button.new()
	auto_btn.text = "AUTO"
	auto_btn.toggle_mode = true
	auto_btn.custom_minimum_size = Vector2(90, 46)
	auto_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	auto_btn.offset_left = -110
	auto_btn.offset_top = -150
	auto_btn.offset_right = -20
	auto_btn.offset_bottom = -104
	auto_btn.toggled.connect(_on_auto_toggled)
	root.add_child(auto_btn)

	pee_btn = Button.new()
	pee_btn.text = "PISS"
	pee_btn.visible = false
	pee_btn.custom_minimum_size = Vector2(90, 46)
	pee_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	pee_btn.offset_left = -110
	pee_btn.offset_top = -206
	pee_btn.offset_right = -20
	pee_btn.offset_bottom = -160
	pee_btn.button_down.connect(_on_pee_down)
	pee_btn.button_up.connect(_on_pee_up)
	root.add_child(pee_btn)

	choice = HBoxContainer.new()
	choice.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	choice.offset_left = -170
	choice.offset_top = -230
	choice.offset_right = 170
	choice.offset_bottom = -170
	choice.add_theme_constant_override("separation", 14)
	choice.visible = false
	var in_btn := Button.new()
	in_btn.text = "ANDAR"
	in_btn.custom_minimum_size = Vector2(150, 56)
	in_btn.add_theme_font_size_override("font_size", 20)
	in_btn.pressed.connect(_on_choice.bind(true))
	choice.add_child(in_btn)
	var out_btn := Button.new()
	out_btn.text = "BAHAR"
	out_btn.custom_minimum_size = Vector2(150, 56)
	out_btn.add_theme_font_size_override("font_size", 20)
	out_btn.pressed.connect(_on_choice.bind(false))
	choice.add_child(out_btn)
	root.add_child(choice)

	flash_lbl = Label.new()
	flash_lbl.set_anchors_preset(Control.PRESET_CENTER)
	flash_lbl.offset_left = -240
	flash_lbl.offset_top = -120
	flash_lbl.offset_right = 240
	flash_lbl.offset_bottom = -60
	flash_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	flash_lbl.add_theme_font_size_override("font_size", 30)
	flash_lbl.modulate = Color(1, 1, 1, 0)
	root.add_child(flash_lbl)

func _on_pos_pressed(pid: String) -> void:
	if session:
		session.set_position(pid)
	pee_btn.visible = pid == "pee"

func _on_auto_toggled(on: bool) -> void:
	if session:
		session.auto = on

func _on_pee_down() -> void:
	if session and session.game:
		session.game.pee(true)

func _on_pee_up() -> void:
	if session and session.game:
		session.game.pee(false)

func _on_choice(inside: bool) -> void:
	if session:
		session.finish(inside)

func _bar(parent: Control, pos: Vector2, col: Color, cap: String, maxv: float) -> ProgressBar:
	var l := Label.new()
	l.text = cap
	l.position = pos
	l.add_theme_font_size_override("font_size", 12)
	parent.add_child(l)
	var b := ProgressBar.new()
	b.position = pos + Vector2(0, 16)
	b.custom_minimum_size = Vector2(190, 20)
	b.max_value = maxv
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
		if dragging:
			_set_from_y(e.position.y)
		else:
			thrust_released.emit()
	elif e is InputEventMouseMotion and dragging:
		_set_from_y(e.position.y)

func _set_from_y(y: float) -> void:
	var h: float = max(strip.size.y - strip_knob.size.y, 1.0)
	var v: float = clamp(1.0 - (y / max(strip.size.y, 1.0)), 0.0, 1.0)
	strip_knob.position.y = (1.0 - v) * h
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