extends Node3D

# ====================== MAJE LO - Stable + Camera Control ======================

var camera: Camera3D
var camera_pivot: Node3D
var male: Node3D
var female: Node3D
var lund_node: MeshInstance3D

var thrust_amount: float = 0.0
var thrust_speed: float = 0.0
var is_thrusting: bool = false
var arousal: float = 0.0

var arousal_bar: ProgressBar
var info_label: Label
var instruction_label: Label

# Camera control
var cam_rot_x: float = -25.0
var cam_rot_y: float = 35.0
var cam_distance: float = 4.2
var is_camera_drag: bool = false
var last_touch_pos: Vector2

func _ready():
	create_world()
	create_bed()
	create_female()
	create_male()
	create_lights()
	create_camera()
	create_ui()
	setup_doggy()
	update_camera()

func create_world():
	# Floor
	var floor = MeshInstance3D.new()
	var fm = BoxMesh.new()
	fm.size = Vector3(16, 0.2, 16)
	floor.mesh = fm
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.20, 0.13, 0.10)
	mat.roughness = 0.85
	floor.material_override = mat
	floor.position.y = -0.1
	add_child(floor)

	# Back wall
	var wall = MeshInstance3D.new()
	var wm = BoxMesh.new()
	wm.size = Vector3(16, 6, 0.3)
	wall.mesh = wm
	var wmat = StandardMaterial3D.new()
	wmat.albedo_color = Color(0.35, 0.22, 0.17)
	wmat.roughness = 0.9
	wall.material_override = wmat
	wall.position = Vector3(0, 2.9, -7)
	add_child(wall)

func create_bed():
	var bed = Node3D.new()
	add_child(bed)

	var base = MeshInstance3D.new()
	var bm = BoxMesh.new()
	bm.size = Vector3(2.5, 0.32, 2.0)
	base.mesh = bm
	var bmat = StandardMaterial3D.new()
	bmat.albedo_color = Color(0.17, 0.09, 0.06)
	base.material_override = bmat
	base.position = Vector3(0, 0.16, 0)
	bed.add_child(base)

	var mattress = MeshInstance3D.new()
	var mm = BoxMesh.new()
	mm.size = Vector3(2.3, 0.3, 1.85)
	mattress.mesh = mm
	var mmat = StandardMaterial3D.new()
	mmat.albedo_color = Color(0.50, 0.13, 0.20)
	mmat.roughness = 0.5
	mattress.material_override = mmat
	mattress.position = Vector3(0, 0.40, 0)
	bed.add_child(mattress)

	bed.position = Vector3(0, 0, -1.6)

func create_female():
	female = Node3D.new()
	add_child(female)

	var skin = StandardMaterial3D.new()
	skin.albedo_color = Color(0.94, 0.78, 0.68)
	skin.roughness = 0.48

	# Torso
	var torso = MeshInstance3D.new()
	var tm = CapsuleMesh.new()
	tm.radius = 0.28
	tm.height = 0.95
	torso.mesh = tm
	torso.material_override = skin
	torso.position = Vector3(0, 1.15, 0)
	female.add_child(torso)

	# Boobs
	var bmat = StandardMaterial3D.new()
	bmat.albedo_color = Color(0.97, 0.81, 0.72)
	
	var lb = MeshInstance3D.new()
	var sm = SphereMesh.new()
	sm.radius = 0.19
	lb.mesh = sm
	lb.material_override = bmat
	lb.position = Vector3(-0.18, 1.30, 0.26)
	female.add_child(lb)

	var rb = MeshInstance3D.new()
	rb.mesh = sm
	rb.material_override = bmat
	rb.position = Vector3(0.18, 1.30, 0.26)
	female.add_child(rb)

	# Head
	var head = MeshInstance3D.new()
	var hm = SphereMesh.new()
	hm.radius = 0.23
	head.mesh = hm
	head.material_override = skin
	head.position = Vector3(0, 1.82, 0)
	female.add_child(head)

	# Ass
	var ass = MeshInstance3D.new()
	var am = SphereMesh.new()
	am.radius = 0.29
	ass.mesh = am
	ass.material_override = skin
	ass.position = Vector3(0, 0.78, -0.22)
	ass.scale = Vector3(1.35, 0.95, 1.15)
	female.add_child(ass)

	# Legs
	var legm = CapsuleMesh.new()
	legm.radius = 0.115
	legm.height = 0.9

	var ll = MeshInstance3D.new()
	ll.mesh = legm
	ll.material_override = skin
	ll.position = Vector3(-0.19, 0.38, 0)
	female.add_child(ll)

	var rl = MeshInstance3D.new()
	rl.mesh = legm
	rl.material_override = skin
	rl.position = Vector3(0.19, 0.38, 0)
	female.add_child(rl)

func create_male():
	male = Node3D.new()
	add_child(male)

	var skin = StandardMaterial3D.new()
	skin.albedo_color = Color(0.88, 0.71, 0.59)
	skin.roughness = 0.52

	# Torso
	var torso = MeshInstance3D.new()
	var tm = CapsuleMesh.new()
	tm.radius = 0.27
	tm.height = 0.9
	torso.mesh = tm
	torso.material_override = skin
	torso.position = Vector3(0, 1.18, 0)
	male.add_child(torso)

	# Head
	var head = MeshInstance3D.new()
	var hm = SphereMesh.new()
	hm.radius = 0.21
	head.mesh = hm
	head.material_override = skin
	head.position = Vector3(0, 1.80, 0)
	male.add_child(head)

	# Lund
	lund_node = MeshInstance3D.new()
	var lm = CylinderMesh.new()
	lm.top_radius = 0.042
	lm.bottom_radius = 0.052
	lm.height = 0.55
	lund_node.mesh = lm
	var lmat = StandardMaterial3D.new()
	lmat.albedo_color = Color(0.93, 0.68, 0.58)
	lund_node.material_override = lmat
	lund_node.rotation_degrees = Vector3(90, 0, 0)
	lund_node.position = Vector3(0, 0.88, 0.38)
	male.add_child(lund_node)

	# Balls
	var ballm = SphereMesh.new()
	ballm.radius = 0.06
	var bmat = StandardMaterial3D.new()
	bmat.albedo_color = Color(0.90, 0.66, 0.56)

	var lb = MeshInstance3D.new()
	lb.mesh = ballm
	lb.material_override = bmat
	lb.position = Vector3(-0.055, 0.74, 0.15)
	male.add_child(lb)

	var rb = MeshInstance3D.new()
	rb.mesh = ballm
	rb.material_override = bmat
	rb.position = Vector3(0.055, 0.74, 0.15)
	male.add_child(rb)

func create_lights():
	var l1 = OmniLight3D.new()
	l1.light_color = Color(1.0, 0.92, 0.82)
	l1.light_energy = 5.0
	l1.omni_range = 18.0
	l1.shadow_enabled = false
	l1.position = Vector3(0, 5, 2)
	add_child(l1)

	var l2 = OmniLight3D.new()
	l2.light_color = Color(1.0, 0.7, 0.75)
	l2.light_energy = 2.0
	l2.omni_range = 12.0
	l2.position = Vector3(-3, 3.5, 1)
	add_child(l2)

func create_camera():
	camera_pivot = Node3D.new()
	camera_pivot.position = Vector3(0, 1.1, -1.3)  # look at center of action
	add_child(camera_pivot)

	camera = Camera3D.new()
	camera.fov = 50
	camera_pivot.add_child(camera)

func update_camera():
	camera.position = Vector3(0, 0, cam_distance)
	camera_pivot.rotation_degrees = Vector3(cam_rot_x, cam_rot_y, 0)

func create_ui():
	var canvas = CanvasLayer.new()
	canvas.layer = 10
	add_child(canvas)

	# Arousal Bar
	arousal_bar = ProgressBar.new()
	arousal_bar.custom_minimum_size = Vector2(380, 22)
	arousal_bar.position = Vector2(450, 20)
	arousal_bar.max_value = 100
	arousal_bar.show_percentage = false

	var bg = StyleBoxFlat.new()
	bg.bg_color = Color(0.1, 0.03, 0.06, 0.9)
	bg.set_corner_radius_all(8)
	arousal_bar.add_theme_stylebox_override("background", bg)

	var fill = StyleBoxFlat.new()
	fill.bg_color = Color(0.95, 0.2, 0.4)
	fill.set_corner_radius_all(8)
	arousal_bar.add_theme_stylebox_override("fill", fill)
	canvas.add_child(arousal_bar)

	info_label = Label.new()
	info_label.position = Vector2(450, 48)
	info_label.add_theme_font_size_override("font_size", 15)
	canvas.add_child(info_label)

	instruction_label = Label.new()
	instruction_label.text = "Right side drag = Camera ghumao\nLeft/Bottom drag = Thrust"
	instruction_label.position = Vector2(40, 20)
	instruction_label.add_theme_font_size_override("font_size", 14)
	canvas.add_child(instruction_label)

	# Reset Camera Button
	var reset_btn = Button.new()
	reset_btn.text = "Reset Camera"
	reset_btn.position = Vector2(40, 70)
	reset_btn.custom_minimum_size = Vector2(140, 40)
	reset_btn.pressed.connect(reset_camera)
	canvas.add_child(reset_btn)

func setup_doggy():
	female.position = Vector3(0, 0.55, -1.75)
	female.rotation_degrees = Vector3(-15, 0, 0)

	male.position = Vector3(0, 0.7, -0.45)
	male.rotation_degrees = Vector3(0, 0, 0)

func reset_camera():
	cam_rot_x = -25.0
	cam_rot_y = 35.0
	cam_distance = 4.2
	update_camera()

func _process(delta):
	if is_thrusting and thrust_speed > 0.2:
		arousal += thrust_speed * 14.0 * delta
	else:
		arousal -= 5.5 * delta

	arousal = clamp(arousal, 0.0, 100.0)
	arousal_bar.value = arousal

	if lund_node:
		lund_node.position.z = 0.38 + thrust_amount * 0.30

	if is_thrusting:
		female.position.z = -1.75 - thrust_amount * 0.05

	info_label.text = "Thrust: %d%%  |  Arousal: %d%%" % [int(thrust_amount*100), int(arousal)]

	if arousal >= 95:
		instruction_label.text = "AB JHADNE WALA HAI BEHNCHOD!"

func _input(event):
	# Camera drag (right half of screen)
	if event is InputEventScreenTouch:
		if event.pressed:
			last_touch_pos = event.position
			if event.position.x > 600:  # right side = camera
				is_camera_drag = true
			else:
				is_camera_drag = false
				is_thrusting = true
		else:
			is_camera_drag = false
			is_thrusting = false
			thrust_speed = 0.0
			thrust_amount = 0.0

	if event is InputEventScreenDrag:
		if is_camera_drag:
			var diff = event.position - last_touch_pos
			cam_rot_y -= diff.x * 0.2
			cam_rot_x -= diff.y * 0.2
			cam_rot_x = clamp(cam_rot_x, -60.0, 10.0)
			update_camera()
			last_touch_pos = event.position
		else:
			# Thrust
			var diff_y = last_touch_pos.y - event.position.y
			thrust_amount = clamp(diff_y / 280.0, 0.0, 1.0)
			thrust_speed = abs(event.relative.y) / 25.0
			is_thrusting = true