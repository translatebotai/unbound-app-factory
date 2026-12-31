extends CanvasLayer

var _bus: Node = null
var _speed_lbl: Label
var _gear_lbl: Label

var _cam_btn: Button
var _door_btn: Button
var _wiper_btn: Button
var _light_btn: Button

var _left_held: bool = false
var _right_held: bool = false
var _gas_held: bool = false
var _brake_held: bool = false

var _engine_player: AudioStreamPlayer
var _horn_player: AudioStreamPlayer

func setup(bus_ref: Node) -> void:
	_bus = bus_ref

func _ready() -> void:
	layer = 10
	_build_hud()
	_setup_audio()

func _process(_delta: float) -> void:
	if _bus == null:
		return

	var steer: float = 0.0
	if _left_held:
		steer += 1.0
	if _right_held:
		steer -= 1.0
	_bus.input_steer = steer
	_bus.input_throttle = 1.0 if _gas_held else 0.0
	_bus.input_brake = 1.0 if _brake_held else 0.0

	var spd: float = float(_bus.speed_kmh)
	_speed_lbl.text = "%d KM/H" % int(roundf(spd))
	_gear_lbl.text = "GEAR: %s" % String(_bus.gear_text)

	if _engine_player != null:
		_engine_player.pitch_scale = clampf(0.72 + (spd / 70.0) * 1.15 + (0.12 if _gas_held else 0.0), 0.70, 2.0)

func _build_hud() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# --- TOP SPEEDOMETER ---
	var top_card := PanelContainer.new()
	top_card.anchor_left = 0.38
	top_card.anchor_right = 0.62
	top_card.offset_top = 14
	top_card.offset_bottom = 86
	top_card.add_theme_stylebox_override("panel", _panel_style(Color(0.06, 0.08, 0.12, 0.84), Color(0.95, 0.65, 0.14)))
	root.add_child(top_card)

	var top_vb := VBoxContainer.new()
	top_card.add_child(top_vb)

	_speed_lbl = Label.new()
	_speed_lbl.text = "0 KM/H"
	_speed_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_speed_lbl.add_theme_font_size_override("font_size", 28)
	_speed_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.28))
	top_vb.add_child(_speed_lbl)

	_gear_lbl = Label.new()
	_gear_lbl.text = "GEAR: N"
	_gear_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gear_lbl.add_theme_font_size_override("font_size", 16)
	_gear_lbl.add_theme_color_override("font_color", Color(0.84, 0.90, 0.96))
	top_vb.add_child(_gear_lbl)

	# --- TOP-RIGHT FEATURE BUTTONS ---
	var util_row := HBoxContainer.new()
	util_row.anchor_left = 0.64
	util_row.anchor_right = 0.99
	util_row.offset_top = 16
	util_row.offset_bottom = 72
	util_row.alignment = BoxContainer.ALIGNMENT_END
	util_row.add_theme_constant_override("separation", 8)
	root.add_child(util_row)

	_cam_btn = _make_action_btn("CAM: OUT", Color(0.14, 0.42, 0.72), _on_cam_pressed)
	util_row.add_child(_cam_btn)

	_door_btn = _make_action_btn("DOOR", Color(0.18, 0.52, 0.34), _on_door_pressed)
	util_row.add_child(_door_btn)

	_wiper_btn = _make_action_btn("WIPER", Color(0.24, 0.34, 0.46), _on_wiper_pressed)
	util_row.add_child(_wiper_btn)

	_light_btn = _make_action_btn("LIGHT", Color(0.68, 0.48, 0.10), _on_light_pressed)
	util_row.add_child(_light_btn)

	# --- TOP-LEFT RESET & HORN ---
	var left_top := HBoxContainer.new()
	left_top.anchor_left = 0.015
	left_top.anchor_right = 0.34
	left_top.offset_top = 16
	left_top.offset_bottom = 72
	left_top.add_theme_constant_override("separation", 10)
	root.add_child(left_top)

	var reset_btn := _make_action_btn("RESET", Color(0.54, 0.18, 0.18), _on_reset_pressed)
	left_top.add_child(reset_btn)

	var horn_btn := _make_hold_btn("HORN", Color(0.84, 0.46, 0.08), Vector2(110, 56))
	horn_btn.button_down.connect(_on_horn_down)
	horn_btn.button_up.connect(_on_horn_up)
	left_top.add_child(horn_btn)

	# --- BOTTOM-LEFT STEERING BUTTONS ---
	var steer_row := HBoxContainer.new()
	steer_row.anchor_left = 0.02
	steer_row.anchor_top = 0.72
	steer_row.anchor_bottom = 0.96
	steer_row.add_theme_constant_override("separation", 18)
	root.add_child(steer_row)

	var left_btn := _make_hold_btn("< LEFT", Color(0.14, 0.24, 0.38), Vector2(148, 128))
	left_btn.button_down.connect(func(): _left_held = true)
	left_btn.button_up.connect(func(): _left_held = false)
	steer_row.add_child(left_btn)

	var right_btn := _make_hold_btn("RIGHT >", Color(0.14, 0.24, 0.38), Vector2(148, 128))
	right_btn.button_down.connect(func(): _right_held = true)
	right_btn.button_up.connect(func(): _right_held = false)
	steer_row.add_child(right_btn)

	# --- BOTTOM-RIGHT BRAKE & RACE PEDALS ---
	var pedal_row := HBoxContainer.new()
	pedal_row.anchor_left = 0.66
	pedal_row.anchor_right = 0.98
	pedal_row.anchor_top = 0.70
	pedal_row.anchor_bottom = 0.96
	pedal_row.alignment = BoxContainer.ALIGNMENT_END
	pedal_row.add_theme_constant_override("separation", 18)
	root.add_child(pedal_row)

	var brk_btn := _make_hold_btn("BRAKE\n/ REV", Color(0.76, 0.16, 0.16), Vector2(138, 138))
	brk_btn.button_down.connect(func(): _brake_held = true)
	brk_btn.button_up.connect(func(): _brake_held = false)
	pedal_row.add_child(brk_btn)

	var gas_btn := _make_hold_btn("RACE", Color(0.14, 0.66, 0.28), Vector2(138, 154))
	gas_btn.button_down.connect(func(): _gas_held = true)
	gas_btn.button_up.connect(func(): _gas_held = false)
	pedal_row.add_child(gas_btn)

func _on_cam_pressed() -> void:
	if _bus == null:
		return
	var mode_name: String = _bus.cycle_camera()
	_cam_btn.text = "CAM: %s" % mode_name

func _on_door_pressed() -> void:
	if _bus == null:
		return
	var open: bool = _bus.toggle_doors()
	_door_btn.text = "DOOR: ON" if open else "DOOR"

func _on_wiper_pressed() -> void:
	if _bus == null:
		return
	var on: bool = _bus.toggle_wipers()
	_wiper_btn.text = "WIPER: ON" if on else "WIPER"

func _on_light_pressed() -> void:
	if _bus == null:
		return
	var on: bool = _bus.toggle_lights()
	_light_btn.text = "LIGHT: ON" if on else "LIGHT"

func _on_reset_pressed() -> void:
	if _bus != null:
		_bus.reset_bus_position()

func _on_horn_down() -> void:
	if _horn_player != null and not _horn_player.playing:
		_horn_player.play()
	Input.vibrate_handheld(45)

func _on_horn_up() -> void:
	if _horn_player != null:
		_horn_player.stop()

func _make_action_btn(txt: String, bg: Color, cb: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(96, 52)
	b.add_theme_font_size_override("font_size", 16)
	b.add_theme_stylebox_override("normal", _btn_style(bg, Color(0.9, 0.94, 1.0, 0.65)))
	b.add_theme_stylebox_override("pressed", _btn_style(bg.darkened(0.28), Color.WHITE))
	b.pressed.connect(cb)
	return b

func _make_hold_btn(txt: String, bg: Color, min_sz: Vector2) -> Button:
	var b := Button.new()
	b.text = txt
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = min_sz
	b.add_theme_font_size_override("font_size", 24)
	b.add_theme_stylebox_override("normal", _btn_style(Color(bg.r, bg.g, bg.b, 0.82), Color(1.0, 1.0, 1.0, 0.65)))
	b.add_theme_stylebox_override("pressed", _btn_style(bg.lightened(0.15), Color.WHITE))
	return b

func _panel_style(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb

func _btn_style(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(16)
	return sb

func _setup_audio() -> void:
	_engine_player = AudioStreamPlayer.new()
	_engine_player.stream = _make_diesel_loop_wav()
	_engine_player.volume_db = -14.0
	add_child(_engine_player)
	_engine_player.play()

	_horn_player = AudioStreamPlayer.new()
	_horn_player.stream = _make_air_horn_wav()
	_horn_player.volume_db = -4.0
	add_child(_horn_player)

func _make_diesel_loop_wav() -> AudioStreamWAV:
	var sr: int = 16000
	var n: int = sr # 1 second seamless loop
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in range(n):
		var t: float = float(i) / float(sr)
		var s: float = sin(TAU * 42.0 * t) * 0.45 + sin(TAU * 84.0 * t) * 0.28 + sin(TAU * 126.0 * t) * 0.14
		s = clampf(s * 0.7, -1.0, 1.0)
		var v: int = int(s * 32767.0)
		data[i * 2] = v & 0xFF
		data[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sr
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = n
	wav.data = data
	return wav

func _make_air_horn_wav() -> AudioStreamWAV:
	var sr: int = 16000
	var n: int = sr / 2
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in range(n):
		var t: float = float(i) / float(sr)
		# Classic dual-tone Indian bus horn (F4 + A4 harmonics)
		var s: float = sin(TAU * 350.0 * t) * 0.40 + sin(TAU * 440.0 * t) * 0.40 + sin(TAU * 700.0 * t) * 0.15
		s = clampf(s * 0.85, -1.0, 1.0)
		var v: int = int(s * 32767.0)
		data[i * 2] = v & 0xFF
		data[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sr
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = n
	wav.data = data
	return wav
