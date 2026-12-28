extends Node3D

# ====================== MAJE LO - Phase 1 Improved ======================

var camera: Camera3D
var male: Node3D
var female: Node3D
var bed: Node3D

var thrust_amount: float = 0.0
var thrust_speed: float = 0.0
var is_thrusting: bool = false
var arousal: float = 0.0
var max_arousal: float = 100.0

var arousal_bar: ProgressBar
var thrust_label: Label
var instruction_label: Label
var lund_node: MeshInstance3D

func _ready():
	create_room()
	create_bed()
	create_female()
	create_male()
	create_lighting()
	create_camera()
	create_ui()
	setup_doggy_position()

func create_room():
	# Floor
	var floor = MeshInstance3D.new()
	var floor_mesh = BoxMesh.new()
	floor_mesh.size = Vector3(14, 0.15, 14)
	floor.mesh = floor_mesh
	var floor_mat = StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.18, 0.12, 0.10)
	floor_mat.roughness = 0.75
	floor.material_override = floor_mat
	floor.position = Vector3(0, -0.075, 0)
	add_child(floor)
	
	# Walls
	create_wall(Vector3(0, 2.7, -7), Vector3(14, 5.5, 0.2))
	create_wall(Vector3(0, 2.7, 7), Vector3(14, 5.5, 0.2))
	create_wall(Vector3(-7, 2.7, 0), Vector3(0.2, 5.5, 14))
	create_wall(Vector3(7, 2.7, 0), Vector3(0.2, 5.5, 14))
	
	# Ceiling
	var ceiling = MeshInstance3D.new()
	var ceil_mesh = BoxMesh.new()
	ceil_mesh.size = Vector3(14, 0.15, 14)
	ceiling.mesh = ceil_mesh
	var ceil_mat = StandardMaterial3D.new()
	ceil_mat.albedo_color = Color(0.12, 0.09, 0.09)
	ceiling.material_override = ceil_mat
	ceiling.position = Vector3(0, 5.4, 0)
	add_child(ceiling)

func create_wall(pos: Vector3, size: Vector3):
	var wall = MeshInstance3D.new()
	var box = BoxMesh.new()
	box.size = size
	wall.mesh = box
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.32, 0.20, 0.16)
	mat.roughness = 0.88
	wall.material_override = mat
	wall.position = pos
	add_child(wall)

func create_bed():
	bed = Node3D.new()
	add_child(bed)
	
	# Base
	var base = MeshInstance3D.new()
	var base_mesh = BoxMesh.new()
	base_mesh.size = Vector3(2.6, 0.35, 2.1)
	base.mesh = base_mesh
	var base_mat = StandardMaterial3D.new()
	base_mat.albedo_color = Color(0.16, 0.09, 0.06)
	base.material_override = base_mat
	base.position = Vector3(0, 0.175, 0)
	bed.add_child(base)
	
	# Mattress
	var mattress = MeshInstance3D.new()
	var mat_mesh = BoxMesh.new()
	mat_mesh.size = Vector3(2.35, 0.32, 1.9)
	mattress.mesh = mat_mesh
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.42, 0.12, 0.18)
	mat.roughness = 0.55
	mattress.material_override = mat
	mattress.position = Vector3(0, 0.42, 0)
	bed.add_child(mattress)
	
	bed.position = Vector3(0, 0, -1.8)

func create_female():
	female = Node3D.new()
	female.name = "Female"
	add_child(female)
	
	var skin = StandardMaterial3D.new()
	skin.albedo_color = Color(0.93, 0.76, 0.66)
	skin.roughness = 0.52
	
	# Torso
	var torso = MeshInstance3D.new()
	var t_mesh = CapsuleMesh.new()
	t_mesh.radius = 0.26
	t_mesh.height = 0.85
	torso.mesh = t_mesh
	torso.material_override = skin
	torso.position = Vector3(0, 1.05, 0)
	female.add_child(torso)
	
	# Boobs
	var boob_mat = StandardMaterial3D.new()
	boob_mat.albedo_color = Color(0.96, 0.79, 0.70)
	boob_mat.roughness = 0.45
	
	var left_boob = MeshInstance3D.new()
	var b_mesh = SphereMesh.new()
	b_mesh.radius = 0.19
	left_boob.mesh = b_mesh
	left_boob.material_override = boob_mat
	left_boob.position = Vector3(-0.16, 1.22, 0.24)
	left_boob.scale = Vector3(1.05, 0.95, 1.15)
	female.add_child(left_boob)
	
	var right_boob = MeshInstance3D.new()
	right_boob.mesh = b_mesh
	right_boob.material_override = boob_mat
	right_boob.position = Vector3(0.16, 1.22, 0.24)
	right_boob.scale = Vector3(1.05, 0.95, 1.15)
	female.add_child(right_boob)
	
	# Head
	var head = MeshInstance3D.new()
	var h_mesh = SphereMesh.new()
	h_mesh.radius = 0.21
	head.mesh = h_mesh
	head.material_override = skin
	head.position = Vector3(0, 1.68, 0.05)
	female.add_child(head)
	
	# Ass
	var ass = MeshInstance3D.new()
	var a_mesh = SphereMesh.new()
	a_mesh.radius = 0.27
	ass.mesh = a_mesh
	ass.material_override = skin
	ass.position = Vector3(0, 0.72, -0.18)
	ass.scale = Vector3(1.35, 0.95, 1.15)
	female.add_child(ass)
	
	# Legs
	var leg_mesh = CapsuleMesh.new()
	leg_mesh.radius = 0.105
	leg_mesh.height = 0.8
	
	var left_leg = MeshInstance3D.new()
	left_leg.mesh = leg_mesh
	left_leg.material_override = skin
	left_leg.position = Vector3(-0.17, 0.32, 0.05)
	female.add_child(left_leg)
	
	var right_leg = MeshInstance3D.new()
	right_leg.mesh = leg_mesh
	right_leg.material_override = skin
	right_leg.position = Vector3(0.17, 0.32, 0.05)
	female.add_child(right_leg)

func create_male():
	male = Node3D.new()
	male.name = "Male"
	add_child(male)
	
	var skin = StandardMaterial3D.new()
	skin.albedo_color = Color(0.86, 0.69, 0.56)
	skin.roughness = 0.58
	
	# Torso
	var torso = MeshInstance3D.new()
	var t_mesh = CapsuleMesh.new()
	t_mesh.radius = 0.25
	t_mesh.height = 0.8
	torso.mesh = t_mesh
	torso.material_override = skin
	torso.position = Vector3(0, 1.1, 0)
	male.add_child(torso)
	
	# Head
	var head = MeshInstance3D.new()
	var h_mesh = SphereMesh.new()
	h_mesh.radius = 0.195
	head.mesh = h_mesh
	head.material_override = skin
	head.position = Vector3(0, 1.68, 0)
	male.add_child(head)
	
	# Lund
	lund_node = MeshInstance3D.new()
	var lund_mesh = CylinderMesh.new()
	lund_mesh.top_radius = 0.042
	lund_mesh.bottom_radius = 0.052
	lund_mesh.height = 0.52
	lund_node.mesh = lund_mesh
	var lund_mat = StandardMaterial3D.new()
	lund_mat.albedo_color = Color(0.91, 0.66, 0.56)
	lund_mat.roughness = 0.4
	lund_node.material_override = lund_mat
	lund_node.name = "Lund"
	lund_node.rotation_degrees = Vector3(90, 0, 0)
	lund_node.position = Vector3(0, 0.82, 0.32)
	male.add_child(lund_node)
	
	# Balls
	var ball_mesh = SphereMesh.new()
	ball_mesh.radius = 0.055
	var ball_mat = StandardMaterial3D.new()
	ball_mat.albedo_color = Color(0.88, 0.64, 0.54)
	
	var left_ball = MeshInstance3D.new()
	left_ball.mesh = ball_mesh
	left_ball.material_override = ball_mat
	left_ball.position = Vector3(-0.048, 0.70, 0.13)
	male.add_child(left_ball)
	
	var right_ball = MeshInstance3D.new()
	right_ball.mesh = ball_mesh
	right_ball.material_override = ball_mat
	right_ball.position = Vector3(0.048, 0.70, 0.13)
	male.add_child(right_ball)

func create_lighting():
	var main_light = OmniLight3D.new()
	main_light.light_color = Color(1.0, 0.88, 0.75)
	main_light.light_energy = 3.2
	main_light.omni_range = 14.0
	main_light.shadow_enabled = false
	main_light.position = Vector3(1.5, 4.5, 1.0)
	add_child(main_light)
	
	var rim = OmniLight3D.new()
	rim.light_color = Color(0.95, 0.55, 0.65)
	rim.light_energy = 1.1
	rim.omni_range = 9.0
	rim.position = Vector3(-2.5, 3.5, -1.5)
	add_child(rim)
	
	var fill = OmniLight3D.new()
	fill.light_color = Color(0.7, 0.5, 0.55)
	fill.light_energy = 0.6
	fill.omni_range = 8.0
	fill.position = Vector3(0, 2.5, 3.5)
	add_child(fill)

func create_camera():
	camera = Camera3D.new()
	camera.fov = 55
	# Side-back angle so doggy clearly dikhe
	camera.position = Vector3(2.8, 2.4, 1.8)
	camera.look_at(Vector3(0, 1.1, -1.5))
	add_child(camera)

func create_ui():
	var canvas = CanvasLayer.new()
	canvas.layer = 10
	add_child(canvas)
	
	arousal_bar = ProgressBar.new()
	arousal_bar.min_value = 0
	arousal_bar.max_value = 100
	arousal_bar.value = 0
	arousal_bar.show_percentage = false
	arousal_bar.custom_minimum_size = Vector2(420, 26)
	arousal_bar.position = Vector2(430, 30)
	
	var bg = StyleBoxFlat.new()
	bg.bg_color = Color(0.12, 0.04, 0.08, 0.9)
	bg.corner_radius_top_left = 10
	bg.corner_radius_top_right = 10
	bg.corner_radius_bottom_left = 10
	bg.corner_radius_bottom_right = 10
	arousal_bar.add_theme_stylebox_override("background", bg)
	
	var fill = StyleBoxFlat.new()
	fill.bg_color = Color(0.95, 0.18, 0.42)
	fill.corner_radius_top_left = 10
	fill.corner_radius_top_right = 10
	fill.corner_radius_bottom_left = 10
	fill.corner_radius_bottom_right = 10
	arousal_bar.add_theme_stylebox_override("fill", fill)
	
	canvas.add_child(arousal_bar)
	
	thrust_label = Label.new()
	thrust_label.text = "Thrust: 0%  |  Arousal: 0%"
	thrust_label.position = Vector2(430, 62)
	thrust_label.add_theme_font_size_override("font_size", 17)
	canvas.add_child(thrust_label)
	
	instruction_label = Label.new()
	instruction_label.text = "Neeche se upar-neeche drag karke thrust karo\nTez hilao toh jaldi jhadoge"
	instruction_label.position = Vector2(320, 640)
	instruction_label.add_theme_font_size_override("font_size", 16)
	instruction_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	canvas.add_child(instruction_label)

func setup_doggy_position():
	# Female - doggy pose (ass towards male)
	female.position = Vector3(0, 0.58, -1.85)
	female.rotation_degrees = Vector3(-35, 180, 0)  # face away from camera-ish
	
	# Male behind her
	male.position = Vector3(0, 0.65, -0.55)
	male.rotation_degrees = Vector3(0, 180, 0)  # facing same direction as female (towards -Z)

func _process(delta):
	if is_thrusting and thrust_speed > 0.25:
		arousal += thrust_speed * 16.0 * delta
	else:
		arousal -= 7.5 * delta
	
	arousal = clamp(arousal, 0.0, max_arousal)
	arousal_bar.value = arousal
	
	# Lund movement
	if lund_node:
		lund_node.position.z = 0.32 + (thrust_amount * 0.30)
	
	# Female slight push
	if is_thrusting:
		female.position.z = -1.85 - (thrust_amount * 0.07)
	
	thrust_label.text = "Thrust: " + str(int(thrust_amount * 100)) + "%  |  Arousal: " + str(int(arousal)) + "%"
	
	if arousal >= 98:
		instruction_label.text = "AB JHADNE WALA HAI BEHNCHOD!\n(Phase 2 mein cum choice aayega)"

var touch_start_y = 0.0

func _input(event):
	if event is InputEventScreenTouch:
		if event.pressed:
			touch_start_y = event.position.y
			is_thrusting = true
		else:
			is_thrusting = false
			thrust_speed = 0.0
			thrust_amount = 0.0
	
	if event is InputEventScreenDrag:
		var diff = touch_start_y - event.position.y
		thrust_amount = clamp(diff / 320.0, 0.0, 1.0)
		thrust_speed = abs(event.relative.y) / 35.0
		is_thrusting = true