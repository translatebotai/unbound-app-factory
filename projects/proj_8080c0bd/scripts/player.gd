extends CharacterBody3D
var is_hidden: bool = false
var torch_on: bool = true
var head: Node3D
var cam: Camera3D
var torch: SpotLight3D
var ray: RayCast3D
var col_shape: CollisionShape3D
var joy_vec: Vector2 = Vector2.ZERO
var pre_hide_pos: Vector3 = Vector3.ZERO
var pitch: float = 0.0
var speed: float = 3.8
func _ready() -> void:
	col_shape = CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.34
	cap.height = 1.65
	col_shape.shape = cap
	col_shape.position = Vector3(0, 0.85, 0)
	add_child(col_shape)
	head = Node3D.new()
	head.position = Vector3(0, 1.5, 0)
	add_child(head)
	cam = Camera3D.new()
	cam.fov = 72.0
	cam.near = 0.08
	head.add_child(cam)
	torch = SpotLight3D.new()
	torch.position = Vector3(0.22, -0.16, -0.25)
	torch.light_color = Color(1.0, 0.9, 0.72)
	torch.light_energy = 3.4
	torch.spot_range = 15.0
	torch.spot_angle = 38.0
	torch.shadow_enabled = true
	torch.shadow_bias = 0.05
	torch.shadow_normal_bias = 2.0
	cam.add_child(torch)
	var holder := _mk_torch_mesh()
	holder.position = Vector3(0.24, -0.2, -0.38)
	holder.rotation = Vector3(PI * 0.5, 0, 0)
	cam.add_child(holder)
	ray = RayCast3D.new()
	ray.target_position = Vector3(0, 0, -2.8)
	cam.add_child(ray)
func _mk_torch_mesh() -> Node3D:
	if ResourceLoader.exists("res://assets/models/flashlight.glb"):
		var s = load("res://assets/models/flashlight.glb")
		if s is PackedScene:
			var n = s.instantiate()
			n.scale = Vector3.ONE * 0.35
			return n
	var m := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.045; cyl.bottom_radius = 0.032; cyl.height = 0.28
	m.mesh = cyl
	return m
func _physics_process(delta: float) -> void:
	if is_hidden: return
	var inp := joy_vec + Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))
	if inp.length() > 1.0: inp = inp.normalized()
	var dir := (transform.basis * Vector3(inp.x, 0, inp.y))
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	velocity.y = 0.0 if is_on_floor() else velocity.y - 18.0 * delta
	move_and_slide()
func look_delta(d: Vector2) -> void:
	rotate_y(-d.x)
	pitch = clampf(pitch - d.y, -1.15, 1.15)
	head.rotation.x = pitch
func toggle_torch() -> void:
	torch_on = not torch_on
	torch.visible = torch_on
func set_hide(state: bool, spot: Vector3) -> void:
	is_hidden = state
	col_shape.disabled = state
	if state:
		pre_hide_pos = global_position
		global_position = spot
	else:
		global_position = pre_hide_pos