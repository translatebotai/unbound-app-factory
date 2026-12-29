extends Node3D

var camera: Camera3D
var base_yaw := -70.0
var base_pitch := -10.0
var base_dist := 2.6
var base_focus := Vector3(0, 0.85, 0)
var user_yaw := 0.0
var user_pitch := 0.0
var user_zoom := 0.0
var drag_id := -1
var touches := {}

func _ready() -> void:
	camera = Camera3D.new()
	camera.fov = 52
	camera.far = 60
	camera.current = true
	camera.position = Vector3(0, 0, base_dist)
	add_child(camera)

func set_view(focus: Vector3, yaw: float, pitch: float, dist: float) -> void:
	base_focus = focus
	base_yaw = yaw
	base_pitch = pitch
	base_dist = dist
	user_yaw = 0.0
	user_pitch = 0.0
	user_zoom = 0.0

func reset_view() -> void:
	user_yaw = 0.0
	user_pitch = 0.0
	user_zoom = 0.0

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			touches[e.index] = e.position
		else:
			touches.erase(e.index)
			if touches.is_empty():
				drag_id = -1
	elif e is InputEventScreenDrag:
		touches[e.index] = e.position
		if touches.size() >= 2:
			var keys: Array = touches.keys()
			var p1: Vector2 = touches[keys[0]]
			var p2: Vector2 = touches[keys[1]]
			var dist: float = p1.distance_to(p2)
			if p2.length() > 0.0:
				user_zoom = clamp(user_zoom - (dist - _last_pinch) * 0.012, -1.4, 2.6)
			_last_pinch = dist
		elif e.position.x > get_viewport().get_visible_rect().size.x * 0.42:
			user_yaw -= e.relative.x * 0.32
			user_pitch = clamp(user_pitch + e.relative.y * 0.22, -40.0, 55.0)
	elif e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		user_yaw -= e.relative.x * 0.32
		user_pitch = clamp(user_pitch + e.relative.y * 0.22, -40.0, 55.0)
	elif e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			user_zoom = clamp(user_zoom - 0.12, -1.4, 2.6)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			user_zoom = clamp(user_zoom + 0.12, -1.4, 2.6)

var _last_pinch := 0.0

func _process(delta: float) -> void:
	global_position = global_position.lerp(base_focus, clamp(delta * 4.0, 0.0, 1.0))
	var yaw: float = deg_to_rad(base_yaw + user_yaw)
	var pitch: float = deg_to_rad(clamp(base_pitch + user_pitch, -60.0, 45.0))
	rotation = Vector3(pitch, yaw, 0)
	var dist: float = clamp(base_dist + user_zoom, 1.05, 6.0)
	camera.position = camera.position.lerp(Vector3(0, 0, dist), clamp(delta * 7.0, 0.0, 1.0))