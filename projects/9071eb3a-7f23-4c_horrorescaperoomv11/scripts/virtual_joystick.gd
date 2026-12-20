class_name VirtualJoystick
extends Control

## Smooth multi-touch virtual joystick for mobile landscape movement.
## Supports simultaneous touch with right-side camera look AND mouse drag in editor.

signal direction_changed(dir: Vector2)

@export var max_radius: float = 54.0
@export var deadzone: float = 0.12
@export var base_color: Color = Color(0.08, 0.10, 0.14, 0.52)
@export var ring_color: Color = Color(0.95, 0.78, 0.38, 0.36)
@export var ring_active_color: Color = Color(0.98, 0.80, 0.34, 0.82)
@export var knob_color: Color = Color(0.96, 0.94, 0.88, 0.85)
@export var knob_active_color: Color = Color(1.0, 0.84, 0.42, 0.96)

var value: Vector2 = Vector2.ZERO

var _touch_index: int = -1
var _mouse_active: bool = false
var _knob_offset: Vector2 = Vector2.ZERO
var _is_active: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()


func _process(delta: float) -> void:
	if not _is_active and _knob_offset.length_squared() > 0.25:
		_knob_offset = _knob_offset.lerp(Vector2.ZERO, minf(1.0, delta * 16.0))
		queue_redraw()


func reset() -> void:
	_touch_index = -1
	_mouse_active = false
	_is_active = false
	_knob_offset = Vector2.ZERO
	value = Vector2.ZERO
	direction_changed.emit(value)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and _touch_index == -1:
			_touch_index = touch.index
			_is_active = true
			_update_from_local(touch.position)
			accept_event()
		elif not touch.pressed and touch.index == _touch_index:
			reset()
			accept_event()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _touch_index:
			_update_from_local(drag.position)
			accept_event()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_mouse_active = true
				_is_active = true
				_update_from_local(mb.position)
				accept_event()
			elif _mouse_active:
				reset()
				accept_event()
	elif event is InputEventMouseMotion and _mouse_active:
		_update_from_local((event as InputEventMouseMotion).position)
		accept_event()


func _update_from_local(local_pos: Vector2) -> void:
	var center := size * 0.5
	var delta_vec := local_pos - center
	var dist := delta_vec.length()
	if dist > max_radius:
		delta_vec = delta_vec / dist * max_radius
	_knob_offset = delta_vec

	var norm := delta_vec / max_radius
	if norm.length() < deadzone:
		value = Vector2.ZERO
	else:
		var mag := clampf((norm.length() - deadzone) / (1.0 - deadzone), 0.0, 1.0)
		value = norm.normalized() * mag

	direction_changed.emit(value)
	queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	var outer_r := minf(size.x, size.y) * 0.44
	var active_ring := ring_active_color if _is_active else ring_color

	# Outer translucent disc + crisp rim
	draw_circle(center, outer_r, base_color)
	draw_arc(center, outer_r, 0.0, TAU, 48, active_ring, 2.5, true)
	draw_arc(center, outer_r * 0.55, 0.0, TAU, 36, Color(1, 1, 1, 0.08), 1.2, true)

	# Subtle directional ticks (N / S / E / W)
	var tick_inner := outer_r - 12.0
	var tick_outer := outer_r - 5.0
	var tick_col := Color(1, 1, 1, 0.25 if not _is_active else 0.55)
	draw_line(center + Vector2(0, -tick_inner), center + Vector2(0, -tick_outer), tick_col, 2.0)
	draw_line(center + Vector2(0, tick_inner), center + Vector2(0, tick_outer), tick_col, 2.0)
	draw_line(center + Vector2(-tick_inner, 0), center + Vector2(-tick_outer, 0), tick_col, 2.0)
	draw_line(center + Vector2(tick_inner, 0), center + Vector2(tick_outer, 0), tick_col, 2.0)

	# Inner thumb knob
	var knob_pos := center + _knob_offset
	var knob_r := outer_r * 0.36
	draw_circle(knob_pos + Vector2(0, 3), knob_r, Color(0, 0, 0, 0.35))
	draw_circle(knob_pos, knob_r, knob_active_color if _is_active else knob_color)
	draw_circle(knob_pos, knob_r * 0.46, Color(0.14, 0.12, 0.09, 0.55))
