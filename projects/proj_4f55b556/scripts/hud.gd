extends CanvasLayer
## Responsive mobile touch CanvasLayer HUD with top bar Score/Hearts/Restart, multi-touch Virtual Joystick, Jump/Dash buttons, and modals.

signal joystick_changed(vec: Vector2)
signal jump_pressed
signal dash_pressed
signal restart_pressed
signal camera_dragged(delta_yaw: float)

const JOY_BASE_RADIUS: float = 82.0
const JOY_KNOB_RADIUS: float = 34.0

var _joy_touch_id: int = -1
var _joy_center: Vector2 = Vector2.ZERO
var _joy_knob_pos: Vector2 = Vector2.ZERO
var _cam_touch_id: int = -1
var _cam_last_x: float = 0.0
var _jump_touch_id: int = -1
var _dash_touch_id: int = -1

var _score_label: Label
var _hearts_label: Label
var _timer_label: Label
var _subtitle_panel: PanelContainer
var _subtitle_label: Label
var _restart_btn: Button
var _joy_base: Panel
var _joy_knob: Panel
var _jump_btn: Panel
var _dash_btn: Panel
var _dash_label: Label
var _end_overlay: ColorRect
var _end_title: Label
var _end_stats: Label
var _end_btn: Button

var _subtitle_timer: float = 0.0
var _elapsed: float = 0.0
var _running: bool = true
var _dash_cd_ratio: float = 0.0


func _ready() -> void:
	_build_ui()
	get_viewport().size_changed.connect(_layout_controls)
	call_deferred("_layout_controls")


func _process(delta: float) -> void:
	if _running:
		_elapsed += delta
		_update_timer_label()

	if _subtitle_timer > 0.0:
		_subtitle_timer -= delta
		if _subtitle_timer <= 0.0 and _subtitle_panel:
			_subtitle_panel.visible = false

	if _dash_btn and _dash_label:
		if _dash_cd_ratio > 0.01:
			_dash_label.text = "%.1f" % (_dash_cd_ratio * 1.25)
			_dash_btn.modulate = Color(0.65, 0.65, 0.7, 0.75)
		else:
			_dash_label.text = "DASH"
			_dash_btn.modulate = Color(1, 1, 1, 1)


func set_score(current: int, total: int) -> void:
	if _score_label:
		_score_label.text = "COINS  %d / %d" % [current, total]


func set_health(current: int, max_hp: int) -> void:
	if not _hearts_label:
		return
	var txt: String = ""
	for i in range(max_hp):
		txt += "♥ " if i < current else "♡ "
	_hearts_label.text = txt.strip_edges()


func set_dash_cooldown_ratio(ratio: float) -> void:
	_dash_cd_ratio = ratio


func show_subtitle(text: String, duration: float = 3.2) -> void:
	if not _subtitle_panel or not _subtitle_label:
		return
	_subtitle_label.text = text
	_subtitle_panel.visible = true
	_subtitle_timer = duration


func show_end_screen(victory: bool, coins: int, total_coins: int, best_time_sec: float) -> void:
	_running = false
	_release_all_touches()
	if not _end_overlay:
		return
	_end_overlay.visible = true
	if victory:
		_end_title.text = "TEMPLE CLEARED!"
		_end_title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.28))
		var best_str: String = _format_time(best_time_sec) if best_time_sec > 0.0 else _format_time(_elapsed)
		_end_stats.text = "Coins: %d / %d\nTime: %s\nBest: %s" % [coins, total_coins, _format_time(_elapsed), best_str]
		_end_btn.text = "PLAY AGAIN"
	else:
		_end_title.text = "GAME OVER"
		_end_title.add_theme_color_override("font_color", Color(1.0, 0.36, 0.32))
		_end_stats.text = "Coins Collected: %d / %d\nTime Survived: %s" % [coins, total_coins, _format_time(_elapsed)]
		_end_btn.text = "RETRY"


func get_elapsed_time() -> float:
	return _elapsed


func _update_timer_label() -> void:
	if _timer_label:
		_timer_label.text = _format_time(_elapsed)


func _format_time(sec: float) -> String:
	var total_sec: int = maxi(0, int(sec))
	var mins: int = total_sec / 60
	var rem: int = total_sec % 60
	return "%02d:%02d" % [mins, rem]


func _build_ui() -> void:
	var root := Control.new()
	root.name = "Root"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# --- TOP BAR ---
	var top_bar := PanelContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_left = 18
	top_bar.offset_top = 14
	top_bar.offset_right = -18
	top_bar.offset_bottom = 72
	top_bar.add_theme_stylebox_override("panel", _make_box_style(Color(0.11, 0.08, 0.06, 0.80), Color(0.86, 0.65, 0.25, 0.85), 14, 2))
	root.add_child(top_bar)

	var top_hbox := HBoxContainer.new()
	top_hbox.add_theme_constant_override("separation", 18)
	top_bar.add_child(top_hbox)

	var score_pill := PanelContainer.new()
	score_pill.add_theme_stylebox_override("panel", _make_box_style(Color(0.24, 0.17, 0.06, 0.90), Color(1.0, 0.80, 0.28, 0.9), 10, 1))
	top_hbox.add_child(score_pill)
	_score_label = Label.new()
	_score_label.text = "COINS  0 / 10"
	_score_label.add_theme_font_size_override("font_size", 22)
	_score_label.add_theme_color_override("font_color", Color(1.0, 0.89, 0.42))
	_score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score_pill.add_child(_score_label)

	_hearts_label = Label.new()
	_hearts_label.text = "♥ ♥ ♥"
	_hearts_label.add_theme_font_size_override("font_size", 24)
	_hearts_label.add_theme_color_override("font_color", Color(1.0, 0.34, 0.34))
	_hearts_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hearts_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top_hbox.add_child(_hearts_label)

	_timer_label = Label.new()
	_timer_label.text = "00:00"
	_timer_label.add_theme_font_size_override("font_size", 20)
	_timer_label.add_theme_color_override("font_color", Color(0.95, 0.90, 0.80))
	top_hbox.add_child(_timer_label)

	_restart_btn = Button.new()
	_restart_btn.text = "RESTART"
	_restart_btn.custom_minimum_size = Vector2(126, 40)
	_restart_btn.add_theme_font_size_override("font_size", 18)
	_restart_btn.add_theme_color_override("font_color", Color(0.14, 0.09, 0.04))
	_restart_btn.add_theme_stylebox_override("normal", _make_box_style(Color(0.96, 0.74, 0.24), Color(1.0, 0.92, 0.60), 10, 2))
	_restart_btn.add_theme_stylebox_override("hover", _make_box_style(Color(1.0, 0.82, 0.34), Color(1.0, 0.95, 0.72), 10, 2))
	_restart_btn.add_theme_stylebox_override("pressed", _make_box_style(Color(0.80, 0.56, 0.14), Color(1.0, 0.85, 0.45), 10, 2))
	_restart_btn.focus_mode = Control.FOCUS_NONE
	_restart_btn.pressed.connect(func(): restart_pressed.emit())
	top_hbox.add_child(_restart_btn)

	# --- SUBTITLE TOAST ---
	_subtitle_panel = PanelContainer.new()
	_subtitle_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_subtitle_panel.offset_left = 180
	_subtitle_panel.offset_right = -180
	_subtitle_panel.offset_top = 84
	_subtitle_panel.offset_bottom = 128
	_subtitle_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_subtitle_panel.visible = false
	_subtitle_panel.add_theme_stylebox_override("panel", _make_box_style(Color(0.10, 0.08, 0.06, 0.74), Color(0.84, 0.66, 0.30, 0.55), 10, 1))
	root.add_child(_subtitle_panel)

	_subtitle_label = Label.new()
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_subtitle_label.add_theme_font_size_override("font_size", 17)
	_subtitle_label.add_theme_color_override("font_color", Color(0.98, 0.93, 0.82))
	_subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle_panel.add_child(_subtitle_label)

	# --- VIRTUAL JOYSTICK ---
	_joy_base = Panel.new()
	_joy_base.size = Vector2(JOY_BASE_RADIUS * 2.0, JOY_BASE_RADIUS * 2.0)
	_joy_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joy_base.add_theme_stylebox_override("panel", _make_circle_style(Color(0.12, 0.09, 0.07, 0.42), Color(0.96, 0.78, 0.34, 0.72), 3))
	root.add_child(_joy_base)

	_joy_knob = Panel.new()
	_joy_knob.size = Vector2(JOY_KNOB_RADIUS * 2.0, JOY_KNOB_RADIUS * 2.0)
	_joy_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joy_knob.add_theme_stylebox_override("panel", _make_circle_style(Color(0.96, 0.75, 0.24, 0.82), Color(1.0, 0.95, 0.75, 0.95), 3))
	root.add_child(_joy_knob)

	# --- JUMP BUTTON ---
	_jump_btn = Panel.new()
	_jump_btn.size = Vector2(126, 126)
	_jump_btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_jump_btn.add_theme_stylebox_override("panel", _make_circle_style(Color(0.95, 0.68, 0.18, 0.76), Color(1.0, 0.92, 0.62, 0.95), 4))
	root.add_child(_jump_btn)

	var jump_label := Label.new()
	jump_label.text = "JUMP"
	jump_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	jump_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	jump_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	jump_label.add_theme_font_size_override("font_size", 24)
	jump_label.add_theme_color_override("font_color", Color(0.14, 0.08, 0.02))
	_jump_btn.add_child(jump_label)

	# --- DASH BUTTON ---
	_dash_btn = Panel.new()
	_dash_btn.size = Vector2(88, 88)
	_dash_btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dash_btn.add_theme_stylebox_override("panel", _make_circle_style(Color(0.14, 0.68, 0.76, 0.72), Color(0.70, 0.96, 1.0, 0.92), 3))
	root.add_child(_dash_btn)

	_dash_label = Label.new()
	_dash_label.text = "DASH"
	_dash_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dash_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dash_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_dash_label.add_theme_font_size_override("font_size", 18)
	_dash_label.add_theme_color_override("font_color", Color(0.96, 0.99, 1.0))
	_dash_btn.add_child(_dash_label)

	# --- END SCREEN MODAL ---
	_end_overlay = ColorRect.new()
	_end_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_overlay.color = Color(0.06, 0.04, 0.03, 0.74)
	_end_overlay.visible = false
	root.add_child(_end_overlay)

	var modal := PanelContainer.new()
	modal.set_anchors_preset(Control.PRESET_CENTER)
	modal.custom_minimum_size = Vector2(420, 270)
	modal.offset_left = -210
	modal.offset_top = -135
	modal.offset_right = 210
	modal.offset_bottom = 135
	modal.add_theme_stylebox_override("panel", _make_box_style(Color(0.14, 0.10, 0.07, 0.96), Color(0.92, 0.70, 0.25, 0.95), 20, 3))
	_end_overlay.add_child(modal)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 18)
	modal.add_child(vbox)

	_end_title = Label.new()
	_end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_title.add_theme_font_size_override("font_size", 36)
	vbox.add_child(_end_title)

	_end_stats = Label.new()
	_end_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_stats.add_theme_font_size_override("font_size", 22)
	_end_stats.add_theme_color_override("font_color", Color(0.96, 0.92, 0.84))
	vbox.add_child(_end_stats)

	_end_btn = Button.new()
	_end_btn.text = "PLAY AGAIN"
	_end_btn.custom_minimum_size = Vector2(210, 56)
	_end_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_end_btn.add_theme_font_size_override("font_size", 22)
	_end_btn.add_theme_color_override("font_color", Color(0.14, 0.08, 0.02))
	_end_btn.add_theme_stylebox_override("normal", _make_box_style(Color(0.96, 0.74, 0.24), Color(1.0, 0.93, 0.65), 14, 2))
	_end_btn.add_theme_stylebox_override("hover", _make_box_style(Color(1.0, 0.82, 0.34), Color(1.0, 0.96, 0.78), 14, 2))
	_end_btn.focus_mode = Control.FOCUS_NONE
	_end_btn.pressed.connect(func(): restart_pressed.emit())
	vbox.add_child(_end_btn)


func _layout_controls() -> void:
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	_joy_center = Vector2(138.0, vp_size.y - 128.0)
	_joy_base.position = _joy_center - Vector2(JOY_BASE_RADIUS, JOY_BASE_RADIUS)
	_joy_knob_pos = _joy_center
	_joy_knob.position = _joy_knob_pos - Vector2(JOY_KNOB_RADIUS, JOY_KNOB_RADIUS)

	_jump_btn.position = Vector2(vp_size.x - 168.0, vp_size.y - 170.0)
	_dash_btn.position = Vector2(vp_size.x - 278.0, vp_size.y - 122.0)


func _input(event: InputEvent) -> void:
	if not _running:
		return

	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		var pos: Vector2 = touch.position
		if touch.pressed:
			# Ignore touches on the top bar so Restart button receives clicks cleanly
			if pos.y < 84.0:
				return
			# Jump button hit test
			var jump_center: Vector2 = _jump_btn.position + _jump_btn.size * 0.5
			if pos.distance_to(jump_center) <= 78.0:
				_jump_touch_id = touch.index
				_jump_btn.scale = Vector2(0.90, 0.90)
				_jump_btn.pivot_offset = _jump_btn.size * 0.5
				jump_pressed.emit()
				return
			# Dash button hit test
			var dash_center: Vector2 = _dash_btn.position + _dash_btn.size * 0.5
			if pos.distance_to(dash_center) <= 56.0:
				_dash_touch_id = touch.index
				_dash_btn.scale = Vector2(0.90, 0.90)
				_dash_btn.pivot_offset = _dash_btn.size * 0.5
				dash_pressed.emit()
				return
			# Virtual joystick left zone
			var vp_size: Vector2 = get_viewport().get_visible_rect().size
			if _joy_touch_id == -1 and pos.x < vp_size.x * 0.45 and pos.y > vp_size.y * 0.30:
				_joy_touch_id = touch.index
				_update_joystick(pos)
				return
			# Right side drag orbits third-person camera
			if _cam_touch_id == -1 and pos.x >= vp_size.x * 0.45:
				_cam_touch_id = touch.index
				_cam_last_x = pos.x
		else:
			if touch.index == _joy_touch_id:
				_joy_touch_id = -1
				_joy_knob.position = _joy_center - Vector2(JOY_KNOB_RADIUS, JOY_KNOB_RADIUS)
				joystick_changed.emit(Vector2.ZERO)
			elif touch.index == _jump_touch_id:
				_jump_touch_id = -1
				_jump_btn.scale = Vector2.ONE
			elif touch.index == _dash_touch_id:
				_dash_touch_id = -1
				_dash_btn.scale = Vector2.ONE
			elif touch.index == _cam_touch_id:
				_cam_touch_id = -1

	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _joy_touch_id:
			_update_joystick(drag.position)
		elif drag.index == _cam_touch_id:
			var dx: float = drag.position.x - _cam_last_x
			_cam_last_x = drag.position.x
			camera_dragged.emit(-dx * 0.0055)


func _update_joystick(touch_pos: Vector2) -> void:
	var offset: Vector2 = touch_pos - _joy_center
	var max_dist: float = JOY_BASE_RADIUS - 14.0
	if offset.length() > max_dist:
		offset = offset.normalized() * max_dist
	_joy_knob.position = _joy_center + offset - Vector2(JOY_KNOB_RADIUS, JOY_KNOB_RADIUS)
	joystick_changed.emit(offset / max_dist)


func _release_all_touches() -> void:
	_joy_touch_id = -1
	_jump_touch_id = -1
	_dash_touch_id = -1
	_cam_touch_id = -1
	if _joy_knob:
		_joy_knob.position = _joy_center - Vector2(JOY_KNOB_RADIUS, JOY_KNOB_RADIUS)
	if _jump_btn:
		_jump_btn.scale = Vector2.ONE
	if _dash_btn:
		_dash_btn.scale = Vector2.ONE
	joystick_changed.emit(Vector2.ZERO)


func _make_box_style(bg: Color, border: Color, radius: int, border_w: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_corner_radius_all(radius)
	sb.set_border_width_all(border_w)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb


func _make_circle_style(bg: Color, border: Color, border_w: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_corner_radius_all(200)
	sb.set_border_width_all(border_w)
	return sb