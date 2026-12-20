class_name VirtualJoystick
extends Control

## Smooth multi-touch analog joystick for mobile movement (also works with mouse via touch emulation).

signal output_changed(vec: Vector2)

@export var max_distance: float = 64.0
@export var deadzone: float = 0.08

var output: Vector2 = Vector2.ZERO
var _touch_index: int = -1
var _origin: Vector2 = Vector2.ZERO
var _knob_offset: Vector2 = Vector2.ZERO
var _is_pressed: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	_origin = size * 0.5


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_origin = size * 0.5
		queue_redraw()


func reset() -> void:
	_touch_index = -1
	_is_pressed = false
	_knob_offset = Vector2.ZERO
	output = Vector2.ZERO
	output_changed.emit(output)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed and _touch_index == -1:
			_touch_index = st.index
			_is_pressed = true
			_origin = size * 0.5
			_update_knob(st.position)
			accept_event()
		elif not st.pressed and st.index == _touch_index:
			reset()
			accept_event()
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.index == _touch_index:
			_update_knob(sd.position)
			accept_event()


func _input(event: InputEvent) -> void:
	if _touch_index == -1:
		return
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if not st.pressed and st.index == _touch_index:
			reset()
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.index == _touch_index:
			var local_pos := get_global_transform_with_canvas().affine_inverse() * sd.position
			_update_knob(local_pos)


func _update_knob(local_pos: Vector2) -> void:
	var delta := local_pos - _origin
	var dist := delta.length()
	if dist > max_distance:
		delta = delta.normalized() * max_distance
	_knob_offset = delta
	var norm := delta / max_distance
	if norm.length() < deadzone:
		output = Vector2.ZERO
	else:
		output = norm
	output_changed.emit(output)
	queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	var base_r := max_distance + 16.0
	# Subtle outer ring glow
	draw_circle(center, base_r, Color(0.08, 0.05, 0.04, 0.52))
	draw_arc(center, base_r, 0.0, TAU, 48, Color(0.92, 0.68, 0.34, 0.42), 2.5, true)
	draw_arc(center, base_r * 0.55, 0.0, TAU, 36, Color(0.92, 0.68, 0.34, 0.16), 1.5, true)

	# Cardinal notches
	for i in range(4):
		var a := float(i) * PI * 0.5
		var p1 := center + Vector2(cos(a), sin(a)) * (base_r - 12.0)
		var p2 := center + Vector2(cos(a), sin(a)) * (base_r - 4.0)
		draw_line(p1, p2, Color(0.95, 0.72, 0.36, 0.45), 2.0, true)

	# Knob
	var knob_pos := center + _knob_offset
	var knob_r := 30.0
	draw_circle(knob_pos + Vector2(0, 3), knob_r, Color(0.0, 0.0, 0.0, 0.35))
	draw_circle(knob_pos, knob_r, Color(0.94, 0.68, 0.34, 0.85 if _is_pressed else 0.58))
	draw_arc(knob_pos, knob_r, 0.0, TAU, 32, Color(1.0, 0.88, 0.66, 0.9), 2.0, true)
	draw_circle(knob_pos, 10.0, Color(0.18, 0.10, 0.06, 0.65))
