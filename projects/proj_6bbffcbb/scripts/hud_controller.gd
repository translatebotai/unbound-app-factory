extends CanvasLayer

signal restart_requested

class MultiTouchPad extends Control:
	signal pad_down
	signal pad_up

	var label_text: String = ""
	var sub_text: String = ""
	var base_color: Color = Color(0.10, 0.14, 0.22, 0.72)
	var accent_color: Color = Color(0.85, 0.90, 0.98, 0.35)
	var font_size_main: int = 16
	var is_pressed: bool = false
	var _fingers: Dictionary = {}

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func set_texts(main_t: String, sub_t: String = "") -> void:
		label_text = main_t
		sub_text = sub_t
		queue_redraw()

	func set_palette(bg: Color, border: Color = Color(0.85, 0.90, 0.98, 0.35)) -> void:
		base_color = bg
		accent_color = border
		queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventScreenTouch:
			var te: InputEventScreenTouch = event as InputEventScreenTouch
			if te.pressed:
				var was_empty: bool = _fingers.is_empty()
				_fingers[te.index] = true
				if was_empty:
					is_pressed = true
					queue_redraw()
					pad_down.emit()
				accept_event()
			else:
				if _fingers.has(te.index):
					_fingers.erase(te.index)
					if _fingers.is_empty():
						is_pressed = false
						queue_redraw()
						pad_up.emit()
					accept_event()
		elif event is InputEventMouseButton:
			var mb: InputEventMouseButton = event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT:
				if mb.pressed and not is_pressed:
					is_pressed = true
					queue_redraw()
					pad_down.emit()
				elif not mb.pressed and is_pressed and _fingers.is_empty():
					is_pressed = false
					queue_redraw()
					pad_up.emit()
				accept_event()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_VISIBILITY_CHANGED and not visible:
			_fingers.clear()
			if is_pressed:
				is_pressed = false
				pad_up.emit()

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		var fill_col: Color = base_color.lightened(0.18) if is_pressed else base_color
		var border_col: Color = Color(1.0, 0.80, 0.22, 0.95) if is_pressed else accent_color

		draw_rect(rect, fill_col, true)
		draw_rect(rect, border_col, false, 2.0)

		var font: Font = ThemeDB.fallback_font
		if font == null:
			return
		if sub_text == "":
			draw_string(font, Vector2(0.0, size.y * 0.5 + float(font_size_main) * 0.34), label_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size_main, Color.WHITE)
		else:
			draw_string(font, Vector2(0.0, size.y * 0.43), label_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size_main, Color.WHITE)
			draw_string(font, Vector2(0.0, size.y * 0.74), sub_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, maxi(10, font_size_main - 4), Color(0.95, 0.88, 0.70, 0.9))


class SteeringWheelControl extends Control:
	signal hub_horn_down
	signal hub_horn_up

	const MAX_ANGLE: float = PI * 1.12
	const HUB_RADIUS: float = 38.0

	var wheel_angle: float = 0.0
	var steer_value: float = 0.0
	var _rim_touch_id: int = -1
	var _hub_touch_id: int = -1
	var _prev_angle: float = 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		custom_minimum_size = Vector2(228, 228)

	func _process(delta: float) -> void:
		if _rim_touch_id == -1 and absf(wheel_angle) > 0.005:
			wheel_angle = lerpf(wheel_angle, 0.0, clampf(delta * 8.5, 0.0, 1.0))
			if absf(wheel_angle) < 0.015:
				wheel_angle = 0.0
			queue_redraw()
		steer_value = clampf(-wheel_angle / MAX_ANGLE, -1.0, 1.0)

	func _gui_input(event: InputEvent) -> void:
		var center: Vector2 = size * 0.5
		if event is InputEventScreenTouch:
			var te: InputEventScreenTouch = event as InputEventScreenTouch
			var dist: float = (te.position - center).length()
			if te.pressed:
				if dist <= HUB_RADIUS and _hub_touch_id == -1:
					_hub_touch_id = te.index
					queue_redraw()
					hub_horn_down.emit()
					accept_event()
				elif dist > HUB_RADIUS and _rim_touch_id == -1:
					_rim_touch_id = te.index
					_prev_angle = (te.position - center).angle()
					accept_event()
			else:
				if te.index == _hub_touch_id:
					_hub_touch_id = -1
					queue_redraw()
					hub_horn_up.emit()
					accept_event()
				elif te.index == _rim_touch_id:
					_rim_touch_id = -1
					accept_event()
		elif event is InputEventScreenDrag:
			var de: InputEventScreenDrag = event as InputEventScreenDrag
			if de.index == _rim_touch_id:
				var vec: Vector2 = de.position - center
				if vec.length() > 14.0:
					var cur_angle: float = vec.angle()
					var diff: float = wrapf(cur_angle - _prev_angle, -PI, PI)
					wheel_angle = clampf(wheel_angle + diff, -MAX_ANGLE, MAX_ANGLE)
					_prev_angle = cur_angle
					queue_redraw()
				accept_event()

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var r: float = minf(size.x, size.y) * 0.43

		draw_circle(c, r + 10.0, Color(0.03, 0.05, 0.09, 0.36))
		draw_arc(c, r, 0.0, TAU, 56, Color(0.11, 0.13, 0.17, 0.90), 17.0, true)
		draw_arc(c, r, 0.0, TAU, 56, Color(0.58, 0.64, 0.74, 0.65), 2.5, true)

		for a_deg in [0.0, 120.0, 240.0]:
			var ang: float = wheel_angle + deg_to_rad(a_deg + 90.0)
			var p_start: Vector2 = c + Vector2(cos(ang), sin(ang)) * (HUB_RADIUS - 4.0)
			var p_end: Vector2 = c + Vector2(cos(ang), sin(ang)) * (r - 6.0)
			draw_line(p_start, p_end, Color(0.24, 0.28, 0.35, 0.90), 11.0, true)

		var top_ang: float = wheel_angle - PI * 0.5
		var marker_pos: Vector2 = c + Vector2(cos(top_ang), sin(top_ang)) * r
		draw_circle(marker_pos, 9.0, Color(0.98, 0.52, 0.12, 1.0))

		var hub_col: Color = Color(0.92, 0.48, 0.10, 0.95) if _hub_touch_id != -1 else Color(0.10, 0.14, 0.22, 0.90)
		draw_circle(c, HUB_RADIUS, hub_col)
		draw_arc(c, HUB_RADIUS, 0.0, TAU, 32, Color(0.96, 0.68, 0.18, 0.85), 2.8, true)

		var font: Font = ThemeDB.fallback_font
		if font != null:
			draw_string(font, Vector2(c.x - 32.0, c.y + 5.0), "HORN", HORIZONTAL_ALIGNMENT_CENTER, 64.0, 12, Color(1.0, 0.95, 0.85))


class GpsMinimap extends Control:
	var bus_z: float = 18.0
	var bus_x: float = 7.6

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(118, 118)

	func update_bus(z: float, x: float) -> void:
		bus_z = z
		bus_x = x
		queue_redraw()

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		draw_rect(rect, Color(0.04, 0.07, 0.13, 0.78), true)
		draw_rect(rect, Color(0.45, 0.72, 1.0, 0.45), false, 2.0)

		var center_x: float = size.x * 0.5
		var base_y: float = size.y * 0.78
		var pts := PackedVector2Array()
		for step in range(28):
			var dz: float = float(step) * 28.0
			var z_sample: float = bus_z + dz
			var rx: float = RoadMath.get_center_x(z_sample) - RoadMath.get_center_x(bus_z)
			var px: float = center_x + clampf(rx * 0.42, -46.0, 46.0)
			var py: float = base_y - (float(step) / 27.0) * (size.y * 0.72)
			pts.append(Vector2(px, py))

		if pts.size() >= 2:
			draw_polyline(pts, Color(0.88, 0.92, 0.98, 0.85), 7.0, true)

		var bus_px: float = clampf(center_x + (bus_x - 5.0) * 1.4, 14.0, size.x - 14.0)
		draw_circle(Vector2(bus_px, base_y), 6.0, Color(0.98, 0.34, 0.14, 1.0))


var _bus: Node
var _world: Node

var _speed_lbl: Label
var _money_lbl: Label
var _pax_lbl: Label
var _bus_name_lbl: Label
var _dist_lbl: Label
var _route_bar: ProgressBar
var _fuel_bar: ProgressBar
var _health_bar: ProgressBar
var _minimap: GpsMinimap

var _toast_panel: PanelContainer
var _toast_lbl: Label
var _toast_timer: float = 0.0

var _sub_panel: PanelContainer
var _sub_speaker_lbl: Label
var _sub_text_lbl: Label
var _sub_timer: float = 0.0

var _zone_btn: Button
var _fuel_icon_btn: Button
var _dhaba_row: HBoxContainer
var _skip_btn: Button

var _gear_btn: Button
var _door_btn: Button
var _light_btn: Button
var _cabin_btn: Button
var _wiper_btn: Button
var _mode_btn: Button
var _ind_l_btn: Button
var _ind_r_btn: Button

var _steering_wheel: SteeringWheelControl
var _arrow_box: HBoxContainer
var _left_held: bool = false
var _right_held: bool = false

var _finish_overlay: PanelContainer
var _finish_lbl: Label

var _fuel_sfx_timer: float = 0.0
var _pulse_time: float = 0.0

func setup(bus_ref: Node, world_ref: Node) -> void:
	_bus = bus_ref
	_world = world_ref
	_refresh_hud()

func _ready() -> void:
	_build_ui()
	GameState.state_changed.connect(_refresh_hud)
	GameState.toast_message.connect(_show_toast)
	GameState.subtitle_changed.connect(_show_subtitle)
	GameState.zone_changed.connect(_on_zone_changed)
	GameState.trip_finished.connect(_on_trip_finished)
	_refresh_hud()

func _process(delta: float) -> void:
	_pulse_time += delta

	if _bus != null:
		if GameState.use_steering_wheel:
			_bus.set_steer_input(_steering_wheel.steer_value)
		else:
			var btn_steer: float = (1.0 if _left_held else 0.0) - (1.0 if _right_held else 0.0)
			_bus.set_steer_input(btn_steer)
		if _minimap != null:
			var lat_x: float = RoadMath.world_to_lateral(_bus.global_position)
			_minimap.update_bus(_bus.global_position.z, lat_x)

	if _speed_lbl != null:
		_speed_lbl.text = "%d" % int(roundf(GameState.speed_kmh))
	if _dist_lbl != null:
		var km_left: float = GameState.distance_remaining / 1000.0
		_dist_lbl.text = "BHOPAL ISBT  •  %.2f km" % km_left
	if _route_bar != null:
		_route_bar.value = clampf(GameState.ROUTE_LENGTH_M - GameState.distance_remaining, 0.0, GameState.ROUTE_LENGTH_M)

	if GameState.is_refueling:
		_fuel_sfx_timer -= delta
		if _fuel_sfx_timer <= 0.0:
			SoundManager.play_sfx("fuel_fill", -2.0)
			_fuel_sfx_timer = 1.6
		var still_filling: bool = GameState.refuel_step(delta)
		if not still_filling:
			_update_fuel_button_visual()

	if _fuel_icon_btn != null and _fuel_icon_btn.visible:
		var pulse: float = 0.86 + 0.14 * sin(_pulse_time * 6.0)
		_fuel_icon_btn.modulate = Color(pulse, 1.0, pulse)

	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and _toast_panel != null:
			_toast_panel.visible = false

	if _sub_timer > 0.0:
		_sub_timer -= delta
		if _sub_timer <= 0.0 and _sub_panel != null:
			_sub_panel.visible = false

func _unhandled_input(event: InputEvent) -> void:
	if _bus != null and event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event as InputEventScreenDrag
		var vp: Vector2 = get_viewport().get_visible_rect().size
		if drag.position.x < 300.0 and drag.position.y > vp.y - 290.0:
			return
		_bus.add_camera_drag(drag.relative.x, drag.relative.y)

func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# --- TOP-LEFT SLEEK TELEMETRY CARD ---
	var stats_panel := PanelContainer.new()
	stats_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stats_panel.anchor_left = 0.0
	stats_panel.anchor_top = 0.0
	stats_panel.offset_left = 14.0
	stats_panel.offset_top = 12.0
	stats_panel.offset_right = 310.0
	stats_panel.add_theme_stylebox_override("panel", _make_box_style(Color(0.04, 0.07, 0.12, 0.72), 14, Color(0.55, 0.75, 1.0, 0.28)))
	root.add_child(stats_panel)

	var stats_vb := VBoxContainer.new()
	stats_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stats_vb.add_theme_constant_override("separation", 4)
	stats_panel.add_child(stats_vb)

	var stats_hb := HBoxContainer.new()
	stats_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stats_hb.add_theme_constant_override("separation", 10)
	stats_vb.add_child(stats_hb)

	var spd_box := VBoxContainer.new()
	spd_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spd_box.alignment = BoxContainer.ALIGNMENT_CENTER
	spd_box.custom_minimum_size = Vector2(64, 52)
	stats_hb.add_child(spd_box)

	_speed_lbl = _make_label("0", 28, Color(0.99, 0.84, 0.22))
	_speed_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	spd_box.add_child(_speed_lbl)

	var unit_lbl := _make_label("KM/H", 10, Color(0.75, 0.82, 0.92))
	unit_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	spd_box.add_child(unit_lbl)

	var right_stats := VBoxContainer.new()
	right_stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_stats.add_theme_constant_override("separation", 4)
	stats_hb.add_child(right_stats)

	var info_row := HBoxContainer.new()
	info_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_row.add_theme_constant_override("separation", 12)
	right_stats.add_child(info_row)

	_money_lbl = _make_label("₹500", 18, Color(0.32, 0.96, 0.52))
	info_row.add_child(_money_lbl)

	_pax_lbl = _make_label("PAX 0/20", 14, Color(0.90, 0.94, 1.0))
	info_row.add_child(_pax_lbl)

	_fuel_bar = _make_bar(Color(0.96, 0.58, 0.12), "DIESEL")
	right_stats.add_child(_fuel_bar)

	_health_bar = _make_bar(Color(0.20, 0.84, 0.44), "HEALTH")
	right_stats.add_child(_health_bar)

	_bus_name_lbl = _make_label("MP Roadways Express", 11, Color(0.78, 0.88, 0.98))
	_bus_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats_vb.add_child(_bus_name_lbl)

	# --- TOP-CENTER ROUTE PROGRESS + TOAST + CONTEXT ACTION ---
	var center_vb := VBoxContainer.new()
	center_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_vb.anchor_left = 0.5
	center_vb.anchor_right = 0.5
	center_vb.anchor_top = 0.0
	center_vb.offset_left = -195.0
	center_vb.offset_right = 195.0
	center_vb.offset_top = 12.0
	center_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	center_vb.add_theme_constant_override("separation", 6)
	root.add_child(center_vb)

	var dist_panel := PanelContainer.new()
	dist_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dist_panel.add_theme_stylebox_override("panel", _make_box_style(Color(0.04, 0.09, 0.18, 0.76), 12, Color(0.35, 0.72, 1.0, 0.35)))
	center_vb.add_child(dist_panel)

	var dist_vb := VBoxContainer.new()
	dist_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dist_vb.add_theme_constant_override("separation", 4)
	dist_panel.add_child(dist_vb)

	_dist_lbl = _make_label("BHOPAL ISBT  •  5.50 km", 14, Color(0.96, 0.98, 1.0))
	_dist_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dist_vb.add_child(_dist_lbl)

	_route_bar = ProgressBar.new()
	_route_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_route_bar.min_value = 0.0
	_route_bar.max_value = GameState.ROUTE_LENGTH_M
	_route_bar.value = 0.0
	_route_bar.show_percentage = false
	_route_bar.custom_minimum_size = Vector2(320, 5)
	_route_bar.add_theme_stylebox_override("background", _make_box_style(Color(0.15, 0.22, 0.35, 0.8), 3, Color.TRANSPARENT))
	_route_bar.add_theme_stylebox_override("fill", _make_box_style(Color(0.28, 0.82, 1.0), 3, Color.TRANSPARENT))
	dist_vb.add_child(_route_bar)

	_toast_panel = PanelContainer.new()
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.visible = false
	_toast_panel.add_theme_stylebox_override("panel", _make_box_style(Color(0.06, 0.09, 0.15, 0.88), 10, Color(0.98, 0.65, 0.15, 0.85)))
	center_vb.add_child(_toast_panel)

	_toast_lbl = _make_label("", 13, Color(1.0, 0.96, 0.86))
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_panel.add_child(_toast_lbl)

	_zone_btn = _make_button("ACTION", Color(0.10, 0.56, 0.26, 0.88), Vector2(290, 44), 15)
	_zone_btn.visible = false
	_zone_btn.pressed.connect(_on_zone_action_pressed)
	center_vb.add_child(_zone_btn)

	_fuel_icon_btn = _make_button("[FUEL PUMP] DIESEL BHARO", Color(0.10, 0.62, 0.26, 0.90), Vector2(290, 48), 15)
	_fuel_icon_btn.visible = false
	_fuel_icon_btn.pressed.connect(_on_fuel_icon_pressed)
	center_vb.add_child(_fuel_icon_btn)

	_dhaba_row = HBoxContainer.new()
	_dhaba_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dhaba_row.visible = false
	_dhaba_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_dhaba_row.add_theme_constant_override("separation", 8)
	center_vb.add_child(_dhaba_row)

	var call_btn := _make_button("CHALO BAITHO", Color(0.88, 0.44, 0.08, 0.90), Vector2(165, 40), 13)
	call_btn.pressed.connect(_on_dhaba_call_pressed)
	_dhaba_row.add_child(call_btn)

	_skip_btn = _make_button("SKIP", Color(0.20, 0.34, 0.54, 0.90), Vector2(95, 40), 13)
	_skip_btn.pressed.connect(_on_dhaba_skip_pressed)
	_dhaba_row.add_child(_skip_btn)

	# --- TOP-RIGHT COMPACT BUSSID-STYLE UTILITY + LIVE GPS MINIMAP ---
	var top_right_hb := HBoxContainer.new()
	top_right_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_right_hb.anchor_left = 1.0
	top_right_hb.anchor_right = 1.0
	top_right_hb.anchor_top = 0.0
	top_right_hb.offset_left = -468.0
	top_right_hb.offset_right = -14.0
	top_right_hb.offset_top = 12.0
	top_right_hb.add_theme_constant_override("separation", 8)
	root.add_child(top_right_hb)

	var util_vb := VBoxContainer.new()
	util_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	util_vb.add_theme_constant_override("separation", 5)
	top_right_hb.add_child(util_vb)

	var row1 := HBoxContainer.new()
	row1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row1.alignment = BoxContainer.ALIGNMENT_END
	row1.add_theme_constant_override("separation", 5)
	util_vb.add_child(row1)

	_ind_l_btn = _make_button("<", Color(0.10, 0.14, 0.22, 0.72), Vector2(42, 34), 13)
	_ind_l_btn.pressed.connect(_on_ind_left)
	row1.add_child(_ind_l_btn)

	_ind_r_btn = _make_button(">", Color(0.10, 0.14, 0.22, 0.72), Vector2(42, 34), 13)
	_ind_r_btn.pressed.connect(_on_ind_right)
	row1.add_child(_ind_r_btn)

	_light_btn = _make_button("LGT", Color(0.10, 0.14, 0.22, 0.72), Vector2(52, 34), 11)
	_light_btn.pressed.connect(_on_light_pressed)
	row1.add_child(_light_btn)

	var cam_btn := _make_button("CAM", Color(0.14, 0.34, 0.62, 0.78), Vector2(52, 34), 11)
	cam_btn.pressed.connect(_on_cam_pressed)
	row1.add_child(cam_btn)

	var bus_btn := _make_button("BUS", Color(0.76, 0.42, 0.10, 0.80), Vector2(52, 34), 11)
	bus_btn.pressed.connect(_on_bus_switch_pressed)
	row1.add_child(bus_btn)

	var rst_btn := _make_button("RST", Color(0.62, 0.16, 0.16, 0.78), Vector2(48, 34), 11)
	rst_btn.pressed.connect(_on_reset_pressed)
	row1.add_child(rst_btn)

	var row2 := HBoxContainer.new()
	row2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row2.alignment = BoxContainer.ALIGNMENT_END
	row2.add_theme_constant_override("separation", 5)
	util_vb.add_child(row2)

	_cabin_btn = _make_button("CABIN", Color(0.10, 0.14, 0.22, 0.72), Vector2(72, 30), 10)
	_cabin_btn.pressed.connect(_on_cabin_light_pressed)
	row2.add_child(_cabin_btn)

	_wiper_btn = _make_button("WIPER", Color(0.10, 0.14, 0.22, 0.72), Vector2(72, 30), 10)
	_wiper_btn.pressed.connect(_on_wiper_pressed)
	row2.add_child(_wiper_btn)

	_mode_btn = _make_button("WHEEL", Color(0.10, 0.14, 0.22, 0.72), Vector2(74, 30), 10)
	_mode_btn.pressed.connect(_toggle_steer_mode)
	row2.add_child(_mode_btn)

	_minimap = GpsMinimap.new()
	top_right_hb.add_child(_minimap)

	# --- BOTTOM-CENTER LIVE HINDI SUBTITLES ---
	_sub_panel = PanelContainer.new()
	_sub_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sub_panel.visible = false
	_sub_panel.anchor_left = 0.5
	_sub_panel.anchor_right = 0.5
	_sub_panel.anchor_top = 1.0
	_sub_panel.anchor_bottom = 1.0
	_sub_panel.offset_left = -225.0
	_sub_panel.offset_right = 225.0
	_sub_panel.offset_top = -96.0
	_sub_panel.offset_bottom = -18.0
	_sub_panel.add_theme_stylebox_override("panel", _make_box_style(Color(0.04, 0.07, 0.12, 0.84), 12, Color(0.98, 0.68, 0.16, 0.8)))
	root.add_child(_sub_panel)

	var sub_vb := VBoxContainer.new()
	sub_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	_sub_panel.add_child(sub_vb)

	_sub_speaker_lbl = _make_label("CONDUCTOR", 11, Color(1.0, 0.78, 0.20))
	_sub_speaker_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_vb.add_child(_sub_speaker_lbl)

	_sub_text_lbl = _make_label("", 14, Color.WHITE)
	_sub_text_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_text_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub_vb.add_child(_sub_text_lbl)

	# --- BOTTOM-LEFT STEERING WHEEL (CENTER HORN HUB) ---
	_steering_wheel = SteeringWheelControl.new()
	_steering_wheel.anchor_left = 0.0
	_steering_wheel.anchor_top = 1.0
	_steering_wheel.anchor_bottom = 1.0
	_steering_wheel.offset_left = 40.0
	_steering_wheel.offset_top = -256.0
	_steering_wheel.offset_right = 268.0
	_steering_wheel.offset_bottom = -28.0
	_steering_wheel.hub_horn_down.connect(_on_horn_down)
	_steering_wheel.hub_horn_up.connect(_on_horn_up)
	root.add_child(_steering_wheel)

	_arrow_box = HBoxContainer.new()
	_arrow_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arrow_box.visible = false
	_arrow_box.anchor_left = 0.0
	_arrow_box.anchor_top = 1.0
	_arrow_box.anchor_bottom = 1.0
	_arrow_box.offset_left = 36.0
	_arrow_box.offset_top = -140.0
	_arrow_box.offset_right = 280.0
	_arrow_box.offset_bottom = -34.0
	_arrow_box.add_theme_constant_override("separation", 14)
	root.add_child(_arrow_box)

	var left_pad := MultiTouchPad.new()
	left_pad.custom_minimum_size = Vector2(110, 102)
	left_pad.set_texts("LEFT")
	left_pad.pad_down.connect(_on_left_down)
	left_pad.pad_up.connect(_on_left_up)
	_arrow_box.add_child(left_pad)

	var right_pad := MultiTouchPad.new()
	right_pad.custom_minimum_size = Vector2(110, 102)
	right_pad.set_texts("RIGHT")
	right_pad.pad_down.connect(_on_right_down)
	right_pad.pad_up.connect(_on_right_up)
	_arrow_box.add_child(right_pad)

	# --- BOTTOM-RIGHT BUSSID-STYLE TRANSPARENT CONTROLS ---
	var right_cluster := VBoxContainer.new()
	right_cluster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_cluster.anchor_left = 1.0
	right_cluster.anchor_right = 1.0
	right_cluster.anchor_top = 1.0
	right_cluster.anchor_bottom = 1.0
	right_cluster.offset_left = -352.0
	right_cluster.offset_right = -18.0
	right_cluster.offset_top = -250.0
	right_cluster.offset_bottom = -18.0
	right_cluster.alignment = BoxContainer.ALIGNMENT_END
	right_cluster.add_theme_constant_override("separation", 9)
	root.add_child(right_cluster)

	var action_row := HBoxContainer.new()
	action_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	action_row.alignment = BoxContainer.ALIGNMENT_END
	action_row.add_theme_constant_override("separation", 7)
	right_cluster.add_child(action_row)

	_door_btn = _make_button("DOOR", Color(0.10, 0.16, 0.26, 0.76), Vector2(68, 46), 13)
	_door_btn.pressed.connect(_on_door_pressed)
	action_row.add_child(_door_btn)

	_gear_btn = _make_button("D", Color(0.86, 0.48, 0.08, 0.84), Vector2(46, 46), 15)
	_gear_btn.pressed.connect(_on_gear_pressed)
	action_row.add_child(_gear_btn)

	var horn_pad := MultiTouchPad.new()
	horn_pad.custom_minimum_size = Vector2(72, 46)
	horn_pad.font_size_main = 13
	horn_pad.set_texts("HORN")
	horn_pad.set_palette(Color(0.12, 0.16, 0.24, 0.76), Color(0.95, 0.76, 0.22, 0.65))
	horn_pad.pad_down.connect(_on_horn_down)
	horn_pad.pad_up.connect(_on_horn_up)
	action_row.add_child(horn_pad)

	var p_horn_pad := MultiTouchPad.new()
	p_horn_pad.custom_minimum_size = Vector2(82, 46)
	p_horn_pad.font_size_main = 12
	p_horn_pad.set_texts("DESI", "HORN")
	p_horn_pad.set_palette(Color(0.86, 0.36, 0.08, 0.84), Color(1.0, 0.82, 0.35, 0.75))
	p_horn_pad.pad_down.connect(_on_pressure_horn_down)
	p_horn_pad.pad_up.connect(_on_horn_up)
	action_row.add_child(p_horn_pad)

	var pedal_row := HBoxContainer.new()
	pedal_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pedal_row.alignment = BoxContainer.ALIGNMENT_END
	pedal_row.add_theme_constant_override("separation", 14)
	right_cluster.add_child(pedal_row)

	var brake_pad := MultiTouchPad.new()
	brake_pad.custom_minimum_size = Vector2(106, 112)
	brake_pad.font_size_main = 17
	brake_pad.set_texts("BRAKE")
	brake_pad.set_palette(Color(0.16, 0.10, 0.12, 0.78), Color(0.92, 0.28, 0.28, 0.75))
	brake_pad.pad_down.connect(_on_brake_down)
	brake_pad.pad_up.connect(_on_brake_up)
	pedal_row.add_child(brake_pad)

	var accel_pad := MultiTouchPad.new()
	accel_pad.custom_minimum_size = Vector2(106, 142)
	accel_pad.font_size_main = 18
	accel_pad.set_texts("RACE")
	accel_pad.set_palette(Color(0.10, 0.16, 0.14, 0.78), Color(0.28, 0.86, 0.48, 0.78))
	accel_pad.pad_down.connect(_on_accel_down)
	accel_pad.pad_up.connect(_on_accel_up)
	pedal_row.add_child(accel_pad)

	# --- TRIP COMPLETE OVERLAY ---
	_finish_overlay = PanelContainer.new()
	_finish_overlay.visible = false
	_finish_overlay.anchor_left = 0.5
	_finish_overlay.anchor_right = 0.5
	_finish_overlay.anchor_top = 0.5
	_finish_overlay.anchor_bottom = 0.5
	_finish_overlay.offset_left = -235.0
	_finish_overlay.offset_right = 235.0
	_finish_overlay.offset_top = -120.0
	_finish_overlay.offset_bottom = 120.0
	_finish_overlay.add_theme_stylebox_override("panel", _make_box_style(Color(0.05, 0.08, 0.15, 0.94), 18, Color(0.25, 0.92, 0.45, 0.9)))
	root.add_child(_finish_overlay)

	var f_vb := VBoxContainer.new()
	f_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	f_vb.add_theme_constant_override("separation", 14)
	_finish_overlay.add_child(f_vb)

	var title_lbl := _make_label("TRIP COMPLETE!", 26, Color(0.35, 0.96, 0.50))
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	f_vb.add_child(title_lbl)

	_finish_lbl = _make_label("Bhopal ISBT pahunch gaye!", 16, Color.WHITE)
	_finish_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_finish_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	f_vb.add_child(_finish_lbl)

	var again_btn := _make_button("NEW TRIP SHURU KARO", Color(0.14, 0.62, 0.30), Vector2(250, 48), 16)
	again_btn.pressed.connect(_on_play_again_pressed)
	f_vb.add_child(again_btn)

func _on_ind_left() -> void:
	if _bus != null:
		_bus.toggle_indicator(-1)

func _on_ind_right() -> void:
	if _bus != null:
		_bus.toggle_indicator(1)

func _on_light_pressed() -> void:
	if _bus != null:
		_bus.toggle_headlights()

func _on_cabin_light_pressed() -> void:
	if _bus != null:
		_bus.toggle_cabin_light()

func _on_wiper_pressed() -> void:
	if _bus != null:
		_bus.toggle_wipers()

func _on_cam_pressed() -> void:
	if _bus != null:
		_bus.cycle_camera()

func _on_bus_switch_pressed() -> void:
	GameState.cycle_bus_type()

func _on_reset_pressed() -> void:
	restart_requested.emit()

func _on_play_again_pressed() -> void:
	_finish_overlay.visible = false
	restart_requested.emit()

func _on_left_down() -> void:
	_left_held = true

func _on_left_up() -> void:
	_left_held = false

func _on_right_down() -> void:
	_right_held = true

func _on_right_up() -> void:
	_right_held = false

func _on_horn_down() -> void:
	SoundManager.play_horn(false)

func _on_horn_up() -> void:
	SoundManager.stop_horn()

func _on_brake_down() -> void:
	if _bus != null:
		_bus.set_brake_input(1.0)

func _on_brake_up() -> void:
	if _bus != null:
		_bus.set_brake_input(0.0)

func _on_accel_down() -> void:
	if _bus != null:
		_bus.set_throttle_input(1.0)

func _on_accel_up() -> void:
	if _bus != null:
		_bus.set_throttle_input(0.0)

func _toggle_steer_mode() -> void:
	GameState.use_steering_wheel = not GameState.use_steering_wheel
	_steering_wheel.visible = GameState.use_steering_wheel
	_arrow_box.visible = not GameState.use_steering_wheel
	_left_held = false
	_right_held = false
	_mode_btn.text = "WHEEL" if GameState.use_steering_wheel else "BTNS"

func _on_gear_pressed() -> void:
	if _bus == null:
		return
	_bus.toggle_reverse()
	_gear_btn.text = "R" if _bus.reverse_gear else "D"

func _is_pickup_zone(z: String) -> bool:
	return z == "bus_stand_a" or z == "pickup_kasba" or z == "pickup_highway" or z == "pickup_outskirts" or z == "pickup_city"

func _on_door_pressed() -> void:
	if _bus == null:
		return
	_bus.toggle_door()
	if not GameState.door_open:
		return
	var z: String = GameState.current_zone
	if z == "dhaba" and not GameState.dhaba_break_active:
		_start_dhaba_break()
	elif z == "city_b_terminal" and not GameState.trip_completed:
		_trigger_terminal_finish()
	elif _is_pickup_zone(z) and _world != null and _world.has_method("start_boarding_sequence"):
		if _world.start_boarding_sequence(z, _bus):
			GameState.show_toast("Sawari ek-ek karke chadh kar seat par baith rahi hai...")

func _on_pressure_horn_down() -> void:
	SoundManager.play_horn(true)
	if GameState.dhaba_break_active:
		_on_dhaba_call_pressed()

func _start_dhaba_break() -> void:
	if _world != null and _world.has_method("start_dhaba_break_walk"):
		_world.start_dhaba_break_walk(_bus)
	_dhaba_row.visible = true
	GameState.show_toast("Dhaba Chai Break! Wapas bulane ke liye DESI HORN ya CALL dabao.")

func _on_dhaba_call_pressed() -> void:
	if not GameState.dhaba_break_active:
		return
	if _world != null and _world.has_method("start_dhaba_return_walk"):
		_world.start_dhaba_return_walk(_bus)

func _on_dhaba_skip_pressed() -> void:
	if _world != null and _world.has_method("force_finish_dhaba_break"):
		_world.force_finish_dhaba_break(_bus)
	_dhaba_row.visible = false
	if GameState.door_open and _bus != null:
		_bus.toggle_door()

func _trigger_terminal_finish() -> void:
	if _world != null and _world.has_method("start_terminal_deboard"):
		_world.start_terminal_deboard(_bus)
	GameState.complete_trip()

func _on_zone_changed(zone_id: String) -> void:
	if zone_id == "":
		_zone_btn.visible = false
		_fuel_icon_btn.visible = false
		return
	if zone_id == "petrol_pump":
		_zone_btn.visible = false
		_fuel_icon_btn.visible = true
		_update_fuel_button_visual()
	else:
		_fuel_icon_btn.visible = false
		_zone_btn.visible = true
		match zone_id:
			"repair_shop":
				_zone_btn.text = "REPAIR BUS (MECHANIC)"
			"dhaba":
				_zone_btn.text = "DHABA TEA BREAK (DOOR KHOLO)"
			"city_b_terminal":
				_zone_btn.text = "COMPLETE TRIP (BHOPAL ISBT)"
			_:
				_zone_btn.text = "BOARD PASSENGERS (DOOR KHOLO)"
	GameState.show_toast(GameState.current_zone_label)

func _on_fuel_icon_pressed() -> void:
	if GameState.speed_kmh > 5.0:
		GameState.show_toast("Pehle bus ko Green Box mein poori tarah roko!")
		return
	if GameState.fuel >= 99.5:
		GameState.show_toast("Diesel tank pehle se full hai!")
		return
	GameState.is_refueling = not GameState.is_refueling
	_fuel_sfx_timer = 0.0
	_update_fuel_button_visual()

func _update_fuel_button_visual() -> void:
	if _fuel_icon_btn == null:
		return
	if GameState.is_refueling:
		_fuel_icon_btn.text = "FILLING DIESEL... (STOP)"
	elif GameState.fuel >= 99.5:
		_fuel_icon_btn.text = "DIESEL TANK FULL (100%)"
	else:
		_fuel_icon_btn.text = "[FUEL PUMP] DIESEL BHARO"

func _on_zone_action_pressed() -> void:
	if GameState.speed_kmh > 6.5:
		GameState.show_toast("Pehle bus ko poori tarah roko!")
		return
	var z: String = GameState.current_zone
	match z:
		"repair_shop":
			if GameState.repair_bus():
				SoundManager.play_sfx("repair_sfx", -2.0)
		"dhaba":
			if not GameState.dhaba_break_active:
				if not GameState.door_open and _bus != null:
					_bus.toggle_door()
				_start_dhaba_break()
			else:
				_on_dhaba_call_pressed()
		"city_b_terminal":
			if not GameState.door_open and _bus != null:
				_bus.toggle_door()
			_trigger_terminal_finish()
		_:
			if not GameState.door_open and _bus != null:
				_bus.toggle_door()
			if _world != null and _world.has_method("start_boarding_sequence"):
				if _world.start_boarding_sequence(z, _bus):
					GameState.show_toast("Sawari bus ke darwaze tak chal kar aa rahi hai...")
				else:
					GameState.show_toast("Yahan ki sab sawari chadh chuki hai! Door band karke chalo.")

func _on_trip_finished(earnings: int) -> void:
	_finish_lbl.text = "Badhai ho! Tum Bhopal ISBT pahunch gaye.\nBonus: +₹%d  |  Balance: ₹%d" % [earnings, GameState.money]
	_finish_overlay.visible = true

func _show_toast(msg: String) -> void:
	if _toast_lbl == null or _toast_panel == null:
		return
	_toast_lbl.text = msg
	_toast_panel.visible = true
	_toast_timer = 3.8

func _show_subtitle(speaker: String, text: String, duration: float) -> void:
	if _sub_panel == null or _sub_speaker_lbl == null or _sub_text_lbl == null:
		return
	_sub_speaker_lbl.text = speaker.to_upper()
	_sub_text_lbl.text = "\"%s\"" % text
	_sub_panel.visible = true
	_sub_timer = maxf(2.0, duration)

func _refresh_hud() -> void:
	if _money_lbl != null:
		_money_lbl.text = "₹%d" % GameState.money
	if _pax_lbl != null:
		_pax_lbl.text = "PAX %d/%d" % [GameState.passengers, GameState.max_passengers]
	if _bus_name_lbl != null:
		_bus_name_lbl.text = GameState.get_bus_name()
	if _fuel_bar != null:
		_fuel_bar.value = GameState.fuel
	if _health_bar != null:
		_health_bar.value = GameState.health
	if _door_btn != null:
		_door_btn.text = "CLOSE" if GameState.door_open else "DOOR"
	if _light_btn != null:
		_light_btn.modulate = Color(1.0, 0.90, 0.35) if GameState.headlights_on else Color.WHITE
	if _cabin_btn != null:
		_cabin_btn.modulate = Color(1.0, 0.90, 0.45) if GameState.cabin_light_on else Color.WHITE
	if _wiper_btn != null:
		_wiper_btn.modulate = Color(0.45, 0.92, 1.0) if GameState.wipers_on else Color.WHITE
	if _ind_l_btn != null:
		_ind_l_btn.modulate = Color(1.0, 0.78, 0.25) if GameState.indicator_state == -1 else Color.WHITE
	if _ind_r_btn != null:
		_ind_r_btn.modulate = Color(1.0, 0.78, 0.25) if GameState.indicator_state == 1 else Color.WHITE
	if _dhaba_row != null:
		_dhaba_row.visible = GameState.dhaba_break_active

func _make_label(txt: String, fsize: int, col: Color) -> Label:
	var l := Label.new()
	l.text = txt
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", col)
	return l

func _make_bar(fill_col: Color, label_txt: String) -> ProgressBar:
	var pb := ProgressBar.new()
	pb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pb.min_value = 0.0
	pb.max_value = 100.0
	pb.value = 100.0
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(198, 15)
	pb.add_theme_stylebox_override("background", _make_box_style(Color(0.10, 0.14, 0.20, 0.85), 6, Color(1, 1, 1, 0.12)))
	pb.add_theme_stylebox_override("fill", _make_box_style(fill_col, 6, Color.TRANSPARENT))
	var lbl := _make_label(label_txt, 10, Color.WHITE)
	lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pb.add_child(lbl)
	return pb

func _make_button(txt: String, col: Color, min_sz: Vector2, fsize: int) -> Button:
	var b := Button.new()
	b.text = txt
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = min_sz
	b.add_theme_font_size_override("font_size", fsize)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_stylebox_override("normal", _make_box_style(col, 10, Color(1.0, 1.0, 1.0, 0.25)))
	b.add_theme_stylebox_override("hover", _make_box_style(col.lightened(0.1), 10, Color(1.0, 1.0, 1.0, 0.4)))
	b.add_theme_stylebox_override("pressed", _make_box_style(col.darkened(0.2), 10, Color(1.0, 1.0, 1.0, 0.55)))
	return b

func _make_box_style(bg: Color, radius: int, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	if border.a > 0.0:
		sb.border_color = border
		sb.set_border_width_all(2)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	return sb
