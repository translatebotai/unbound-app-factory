extends Node3D

# ====================== MAJE LO - Phase 1 Stable ======================

var camera: Camera3D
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

func _ready():
	create_room()
	create_bed()
	create_female()
	create_male()
	create_lights()
	create_camera()
	create_ui()
	setup_doggy()

func create_room():
	# Floor
	var floor = MeshInstance3D.new()
	var fm = BoxMesh.new()
	fm.size = Vector3(12, 0.2, 12)
	floor.mesh = fm
	var fmat = StandardMaterial3D.new()
	fmat.albedo_color = Color(0.22, 0.14, 0.11)
	fmat.roughness = 0.8
	floor.material_override = fmat
	floor.position.y = -0.1
	add_child(floor)

	# Back wall
	var wall = MeshInstance3D.new()
	var wm = BoxMesh.new()
	wm.size = Vector3(12, 5, 0.3)
	wall.mesh = wm
	var wmat = StandardMaterial3D.new()
	wmat.albedo_color = Color(0.38, 0.24, 0.19)
	wmat.roughness = 0.9
	wall.material_override = wmat
	wall.position = Vector3(0, 2.4, -6)
	add_child(wall)

func create_bed():
	var bed = Node3D.new()
	add_child(bed)

	var base = MeshInstance3D.new()
	var bm = BoxMesh.new()
	bm.size = Vector3(2.4, 0.3, 1.9)
	base.mesh = bm
	var bmat = StandardMaterial3D.new()
	bmat.albedo_color = Color(0.18, 0.10, 0.07)
	base.material_override = bmat
	base.position = Vector3(0, 0.15, 0)
	bed.add_child(base)

	var mattress = MeshInstance3D.new()
	var mm = BoxMesh.new()
	mm.size = Vector3(2.2, 0.28, 1.75)
	mattress.mesh = mm
	var mmat = StandardMaterial3D.new()
	mmat.albedo_color = Color(0.48, 0.14, 0.20)
	mmat.roughness = 0.55
	mattress.material_override = mmat
	mattress.position = Vector3(0, 0.38, 0)
	bed.add_child(mattress)

	bed.position = Vector3(0, 0, -1.5)

func create_female():
	female = Node3D.new()
	add_child(female)

	var skin = StandardMaterial3D.new()
	skin.albedo_color = Color(0.94, 0.77, 0.67)
	skin.roughness = 0.5

	# Torso
	var torso = MeshInstance3D.new()
	var tm = CapsuleMesh.new()
	tm.radius = 0.27
	tm.height = 0.9
	torso.mesh = tm
	torso.material_override = skin
	torso.position = Vector3(0, 1.1, 0)
	female.add_child(torso)

	# Boobs
	var bmat = StandardMaterial3D.new()
	bmat.albedo_color = Color(0.97, 0.80, 0.71)
	
	var lb = MeshInstance3D.new()
	var bm = SphereMesh.new()
	bm.radius = 0.18
	lb.mesh = bm
	lb.material_override = bmat
	lb.position = Vector3(-0.17, 1.25, 0.25)
	female.add_child(lb)

	var rb = MeshInstance3D.new()
	rb.mesh = bm
	rb.material_override = bmat
	rb.position = Vector3(0.17, 1.25, 0.25)
	female.add_child(rb)

	# Head
	var head = MeshInstance3D.new()
	var hm = SphereMesh.new()
	hm.radius = 0.22
	head.mesh = hm
	head.material_override = skin
	head.position = Vector3(0, 1.75, 0)
	female.add_child(head)

	# Ass
	var ass = MeshInstance3D.new()
	var am = SphereMesh.new()
	am.radius = 0.28
	ass.mesh = am
	ass.material_override = skin
	ass.position = Vector3(0, 0.75, -0.2)
	ass.scale = Vector3(1.3, 0.95, 1.1)
	female.add_child(ass)

	# Legs
	var legm = CapsuleMesh.new()
	legm.radius = 0.11
	legm.height = 0.85

	var ll = MeshInstance3D.new()
	ll.mesh = legm
	ll.material_override = skin
	ll.position = Vector3(-0.18, 0.35, 0)
	female.add_child(ll)

	var rl = MeshInstance3D.new()
	rl.mesh = legm
	rl.material_override = skin
	rl.position = Vector3(0.18, 0.35, 0)
	female.add_child(rl)

func create_male():
	male = Node3D.new()
	add_child(male)

	var skin = StandardMaterial3D.new()
	skin.albedo_color = Color(0.87, 0.70, 0.58)
	skin.roughness = 0.55

	# Torso
	var torso = MeshInstance3D.new()
	var tm = CapsuleMesh.new()
	tm.radius = 0.26
	tm.height = 0.85
	torso.mesh = tm
	torso.material_override = skin
	torso.position = Vector3(0, 1.15, 0)
	male.add_child(torso)

	# Head
	var head = MeshInstance3D.new()
	var hm = SphereMesh.new()
	hm.radius = 0.20
	head.mesh = hm
	head.material_override = skin
	head.position = Vector3(0, 1.75, 0)
	male.add_child(head)

	# Lund
	lund_node = MeshInstance3D.new()
	var lm = CylinderMesh.new()
	lm.top_radius = 0.04
	lm.bottom_radius = 0.05
	lm.height = 0.5
	lund_node.mesh = lm
	var lmat = StandardMaterial3D.new()
	lmat.albedo_color = Color(0.92, 0.67, 0.57)
	lund_node.material_override = lmat
	lund_node.rotation_degrees = Vector3(90, 0, 0)
	lund_node.position = Vector3(0, 0.85, 0.35)
	male.add_child(lund_node)

	# Balls
	var ballm = SphereMesh.new()
	ballm.radius = 0.055
	var bmat = StandardMaterial3D.new()
	bmat.albedo_color = Color(0.89, 0.65, 0.55)

	var lb = MeshInstance3D.new()
	lb.mesh = ballm
	lb.material_override = bmat
	lb.position = Vector3(-0.05, 0.72, 0.14)
	male.add_child(lb)

	var rb = MeshInstance3D.new()
	rb.mesh = ballm
	rb.material_override = bmat
	rb.position = Vector3(0.05, 0.72, 0.14)
	male.add_child(rb)

func create_lights():
	var light = OmniLight3D.new()
	light.light_color = Color(1.0, 0.9, 0.8)
	light.light_energy = 4.0
	light.omni_range = 15.0
	light.shadow_enabled = false
	light.position = Vector3(0, 4.5, 1)
	add_child(light)

	var light2 = OmniLight3D.new()
	light2.light_color = Color(1.0, 0.7, 0.75)
	light2.light_energy = 1.5
	light2.omni_range = 10.0
	light2.position = Vector3(-2, 3, 2)
	add_child(light2)

func create_camera():
	camera = Camera3D.new()
	camera.fov = 50
	# Side angle so both characters clearly visible
	camera.position = Vector3(3.2, 2.6, 1.5)
	camera.look_at(Vector3(0, 1.0, -1.2))
	add_child(camera)

func create_ui():
	var canvas = CanvasLayer.new()
	canvas.layer = 10
	add_child(canvas)

	arousal_bar = ProgressBar.new()
	arousal_bar.custom_minimum_size = Vector2(400, 24)
	arousal_bar.position = Vector2(440, 25)
	arousal_bar.max_value = 100
	arousal_bar.value = 0
	arousal_bar.show_percentage = false

	var bg = StyleBoxFlat.new()
	bg.bg_color = Color(0.1, 0.03, 0.06, 0.85)
	bg.set_corner_radius_all(8)
	arousal_bar.add_theme_stylebox_override("background", bg)

	var fill = StyleBoxFlat.new()
	fill.bg_color = Color(0.95, 0.2, 0.4)
	fill.set_corner_radius_all(8)
	arousal_bar.add_theme_stylebox_override("fill", fill)
	canvas.add_child(arousal_bar)

	info_label = Label.new()
	info_label.position = Vector2(440, 55)
	info_label.add_theme_font_size_override("font_size", 16)
	canvas.add_child(info_label)

	instruction_label = Label.new()
	instruction_label.text = "Neeche se upar-neeche drag karke thrust karo\nTez hilao toh jaldi jhadoge"
	instruction_label.position = Vector2(350, 650)
	instruction_label.add_theme_font_size_override("font_size", 15)
	instruction_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	canvas.add_child(instruction_label)

func setup_doggy():
	# Female on bed
	female.position = Vector3(0, 0.55, -1.7)
	female.rotation_degrees = Vector3(-20, 0, 0)

	# Male behind her
	male.position = Vector3(0, 0.7, -0.5)
	male.rotation_degrees = Vector3(0, 0, 0)

func _process(delta):
	if is_thrusting and thrust_speed > 0.2:
		arousal += thrust_speed * 15.0 * delta
	else:
		arousal -= 6.0 * delta

	arousal = clamp(arousal, 0.0, 100.0)
	arousal_bar.value = arousal

	if lund_node:
		lund_node.position.z = 0.35 + thrust_amount * 0.32

	if is_thrusting:
		female.position.z = -1.7 - thrust_amount * 0.06

	info_label.text = "Thrust: %d%%   |   Arousal: %d%%" % [int(thrust_amount * 100), int(arousal)]

	if arousal >= 95:
		instruction_label.text = "AB JHADNE WALA HAI BEHNCHOD!"

var start_y = 0.0

func _input(event):
	if event is InputEventScreenTouch:
		if event.pressed:
			start_y = event.position.y
			is_thrusting = true
		else:
			is_thrusting = false
			thrust_speed = 0.0
			thrust_amount = 0.0

	if event is InputEventScreenDrag:
		var diff = start_y - event.position.y
		thrust_amount = clamp(diff / 300.0, 0.0, 1.0)
		thrust_speed = abs(event.relative.y) / 30.0
		is_thrusting = true