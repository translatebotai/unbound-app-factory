extends Node3D

# ====================== MAJE LO - Phase 1 ======================
# Doggy position + Thrust control + Arousal bar

var camera: Camera3D
var male: Node3D
var female: Node3D
var bed: Node3D
var room: Node3D

# Thrust system
var thrust_amount: float = 0.0
var thrust_speed: float = 0.0
var is_thrusting: bool = false
var arousal: float = 0.0
var max_arousal: float = 100.0

# UI
var arousal_bar: ProgressBar
var thrust_label: Label
var instruction_label: Label

func _ready():
	# Create everything procedurally
	create_room()
	create_bed()
	create_female()
	create_male()
	create_lighting()
	create_camera()
	create_ui()
	
	# Starting position - Doggy
	setup_doggy_position()

func create_room():
	room = Node3D.new()
	room.name = "Room"
	add_child(room)
	
	# Floor
	var floor_mesh = MeshInstance3D.new()
	var box = BoxMesh.new()
	box.size = Vector3(12, 0.2, 12)
	floor_mesh.mesh = box
	var floor_mat = StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.25, 0.18, 0.15)
	floor_mat.roughness = 0.7
	floor_mesh.material_override = floor_mat
	floor_mesh.position = Vector3(0, -0.1, 0)
	room.add_child(floor_mesh)
	
	# Walls
	create_wall(Vector3(0, 2.5, -6), Vector3(12, 5, 0.2))   # Back
	create_wall(Vector3(0, 2.5, 6), Vector3(12, 5, 0.2))    # Front
	create_wall(Vector3(-6, 2.5, 0), Vector3(0.2, 5, 12))   # Left
	create_wall(Vector3(6, 2.5, 0), Vector3(0.2, 5, 12))    # Right
	
	# Ceiling
	var ceiling = MeshInstance3D.new()
	var ceil_box = BoxMesh.new()
	ceil_box.size = Vector3(12, 0.2, 12)
	ceiling.mesh = ceil_box
	var ceil_mat = StandardMaterial3D.new()
	ceil_mat.albedo_color = Color(0.15, 0.12, 0.12)
	ceiling.material_override = ceil_mat
	ceiling.position = Vector3(0, 5, 0)
	room.add_child(ceiling)

func create_wall(pos: Vector3, size: Vector3):
	var wall = MeshInstance3D.new()
	var box = BoxMesh.new()
	box.size = size
	wall.mesh = box
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.35, 0.22, 0.18)
	mat.roughness = 0.85
	wall.material_override = mat
	wall.position = pos
	room.add_child(wall)

func create_bed():
	bed = Node3D.new()
	bed.name = "Bed"
	add_child(bed)
	
	# Mattress
	var mattress = MeshInstance3D.new()
	var mat_mesh = BoxMesh.new()
	mat_mesh.size = Vector3(2.2, 0.35, 1.8)
	mattress.mesh = mat_mesh
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.45, 0.15, 0.2)
	mat.roughness = 0.6
	mattress.material_override = mat
	mattress.position = Vector3(0, 0.4, 0)
	bed.add_child(mattress)
	
	# Bed base
	var base = MeshInstance3D.new()
	var base_mesh = BoxMesh.new()
	base_mesh.size = Vector3(2.4, 0.3, 2.0)
	base.mesh = base_mesh
	var base_mat = StandardMaterial3D.new()
	base_mat.albedo_color = Color(0.2, 0.12, 0.08)
	base.material_override = base_mat
	base.position = Vector3(0, 0.15, 0)
	bed.add_child(base)
	
	bed.position = Vector3(0, 0, -1.5)

func create_female():
	female = Node3D.new()
	female.name = "Female"
	add_child(female)
	
	var skin_mat = StandardMaterial3D.new()
	skin_mat.albedo_color = Color(0.92, 0.75, 0.65)
	skin_mat.roughness = 0.55
	
	# Torso
	var torso = MeshInstance3D.new()
	var torso_mesh = CapsuleMesh.new()
	torso_mesh.radius = 0.28
	torso_mesh.height = 0.9
	torso.mesh = torso_mesh
	torso.material_override = skin_mat
	torso.position = Vector3(0, 1.1, 0)
	female.add_child(torso)
	
	# Boobs
	var boob_mat = StandardMaterial3D.new()
	boob_mat.albedo_color = Color(0.95, 0.78, 0.68)
	
	var left_boob = MeshInstance3D.new()
	var boob_mesh = SphereMesh.new()
	boob_mesh.radius = 0.18
	left_boob.mesh = boob_mesh
	left_boob.material_override = boob_mat
	left_boob.position = Vector3(-0.17, 1.25, 0.22)
	female.add_child(left_boob)
	
	var right_boob = MeshInstance3D.new()
	right_boob.mesh = boob_mesh
	right_boob.material_override = boob_mat
	right_boob.position = Vector3(0.17, 1.25, 0.22)
	female.add_child(right_boob)
	
	# Head
	var head = MeshInstance3D.new()
	var head_mesh = SphereMesh.new()
	head_mesh.radius = 0.22
	head.mesh = head_mesh
	head.material_override = skin_mat
	head.position = Vector3(0, 1.75, 0)
	female.add_child(head)
	
	# Ass (for doggy visual)
	var ass = MeshInstance3D.new()
	var ass_mesh = SphereMesh.new()
	ass_mesh.radius = 0.26
	ass.mesh = ass_mesh
	ass.material_override = skin_mat
	ass.position = Vector3(0, 0.75, -0.15)
	ass.scale = Vector3(1.3, 0.9, 1.1)
	female.add_child(ass)
	
	# Legs
	var leg_mesh = CapsuleMesh.new()
	leg_mesh.radius = 0.11
	leg_mesh.height = 0.85
	
	var left_leg = MeshInstance3D.new()
	left_leg.mesh = leg_mesh
	left_leg.material_override = skin_mat
	left_leg.position = Vector3(-0.18, 0.35, 0)
	female.add_child(left_leg)
	
	var right_leg = MeshInstance3D.new()
	right_leg.mesh = leg_mesh
	right_leg.material_override = skin_mat
	right_leg.position = Vector3(0.18, 0.35, 0)
	female.add_child(right_leg)

func create_male():
	male = Node3D.new()
	male.name = "Male"
	add_child(male)
	
	var skin_mat = StandardMaterial3D.new()
	skin_mat.albedo_color = Color(0.85, 0.68, 0.55)
	skin_mat.roughness = 0.6
	
	# Torso
	var torso = MeshInstance3D.new()
	var torso_mesh = CapsuleMesh.new()
	torso_mesh.radius = 0.26
	torso_mesh.height = 0.85
	torso.mesh = torso_mesh
	torso.material_override = skin_mat
	torso.position = Vector3(0, 1.15, 0)
	male.add_child(torso)
	
	# Head
	var head = MeshInstance3D.new()
	var head_mesh = SphereMesh.new()
	head_mesh.radius = 0.2
	head.mesh = head_mesh
	head.material_override = skin_mat
	head.position = Vector3(0, 1.75, 0)
	male.add_child(head)
	
	# Lund (cock)
	var lund = MeshInstance3D.new()
	var lund_mesh = CylinderMesh.new()
	lund_mesh.top_radius = 0.045
	lund_mesh.bottom_radius = 0.055
	lund_mesh.height = 0.55
	lund.mesh = lund_mesh
	var lund_mat = StandardMaterial3D.new()
	lund_mat.albedo_color = Color(0.9, 0.65, 0.55)
	lund.material_override = lund_mat
	lund.name = "Lund"
	lund.rotation_degrees = Vector3(90, 0, 0)
	lund.position = Vector3(0, 0.85, 0.35)
	male.add_child(lund)
	
	# Balls
	var ball_mesh = SphereMesh.new()
	ball_mesh.radius = 0.06
	
	var left_ball = MeshInstance3D.new()
	left_ball.mesh = ball_mesh
	left_ball.material_override = lund_mat
	left_ball.position = Vector3(-0.05, 0.72, 0.15)
	male.add_child(left_ball)
	
	var right_ball = MeshInstance3D.new()
	right_ball.mesh = ball_mesh
	right_ball.material_override = lund_mat
	right_ball.position = Vector3(0.05, 0.72, 0.15)
	male.add_child(right_ball)

func create_lighting():
	var light = OmniLight3D.new()
	light.light_color = Color(1.0, 0.85, 0.7)
	light.light_energy = 2.5
	light.omni_range = 12.0
	light.shadow_enabled = false
	light.position = Vector3(0, 4.2, 0)
	add_child(light)
	
	var fill = OmniLight3D.new()
	fill.light_color = Color(0.9, 0.6, 0.7)
	fill.light_energy = 0.8
	fill.omni_range = 8.0
	fill.position = Vector3(2, 3, 2)
	add_child(fill)

func create_camera():
	camera = Camera3D.new()
	camera.fov = 60
	camera.position = Vector3(0, 2.8, 3.8)
	camera.rotation_degrees = Vector3(-25, 0, 0)
	add_child(camera)

func create_ui():
	var canvas = CanvasLayer.new()
	canvas.layer = 10
	add_child(canvas)
	
	# Arousal Bar
	arousal_bar = ProgressBar.new()
	arousal_bar.min_value = 0
	arousal_bar.max_value = 100
	arousal_bar.value = 0
	arousal_bar.show_percentage = false
	arousal_bar.custom_minimum_size = Vector2(400, 28)
	arousal_bar.position = Vector2(440, 40)
	
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.15, 0.05, 0.1)
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	arousal_bar.add_theme_stylebox_override("background", style)
	
	var fill_style = StyleBoxFlat.new()
	fill_style.bg_color = Color(0.95, 0.2, 0.45)
	fill_style.corner_radius_top_left = 8
	fill_style.corner_radius_top_right = 8
	fill_style.corner_radius_bottom_left = 8
	fill_style.corner_radius_bottom_right = 8
	arousal_bar.add_theme_stylebox_override("fill", fill_style)
	
	canvas.add_child(arousal_bar)
	
	# Labels
	thrust_label = Label.new()
	thrust_label.text = "Thrust: 0%"
	thrust_label.position = Vector2(440, 75)
	thrust_label.add_theme_font_size_override("font_size", 18)
	canvas.add_child(thrust_label)
	
	instruction_label = Label.new()
	instruction_label.text = "Screen ke neeche se touch karke upar-neeche drag karo\nTez hilao = jaldi jhadoge"
	instruction_label.position = Vector2(340, 620)
	instruction_label.add_theme_font_size_override("font_size", 16)
	instruction_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	canvas.add_child(instruction_label)

func setup_doggy_position():
	# Female on bed, ass up
	female.position = Vector3(0, 0.55, -1.7)
	female.rotation_degrees = Vector3(-25, 0, 0)
	
	# Male behind
	male.position = Vector3(0, 0.7, -0.6)
	male.rotation_degrees = Vector3(0, 0, 0)

func _process(delta):
	# Arousal system
	if is_thrusting and thrust_speed > 0.3:
		arousal += thrust_speed * 18.0 * delta
	else:
		arousal -= 8.0 * delta   # dheere dheere kam hota hai
	
	arousal = clamp(arousal, 0.0, max_arousal)
	arousal_bar.value = arousal
	
	# Lund movement based on thrust
	var lund = male.get_node_or_null("Lund")
	if lund:
		lund.position.z = 0.35 + (thrust_amount * 0.28)
	
	# Simple body reaction
	if is_thrusting:
		female.position.z = -1.7 - (thrust_amount * 0.08)
	
	thrust_label.text = "Thrust: " + str(int(thrust_amount * 100)) + "%  |  Arousal: " + str(int(arousal)) + "%"
	
	if arousal >= 100:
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
	
	if event is InputEventScreenDrag:
		var diff = touch_start_y - event.position.y
		thrust_amount = clamp(diff / 350.0, 0.0, 1.0)
		thrust_speed = abs(event.relative.y) / 40.0
		is_thrusting = true