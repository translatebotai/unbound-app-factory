extends "res://cutscene.gd"

const CAR_PATH = "res://assets/car.glb"
const CAR_LENGTH = 4.2
const CAR_FLIP = false  # gaadi ulti chale to true karo

var knees = []
var arms = []
var phase = 0.0
var swing = 0.0
var last = Vector3.ZERO

func _ready():
	super._ready()
	setup_car()
	setup_body()
	last = man.position

func merged_aabb(node, xf, found):
	if node is MeshInstance3D and node.mesh:
		found.append(xf * node.get_aabb())
	for c in node.get_children():
		merged_aabb(c, xf * c.transform if c is Node3D else xf, found)

func setup_car():
	if not ResourceLoader.exists(CAR_PATH):
		host.ui.info.text = "car.glb nahi mili. assets: " + str(DirAccess.get_files_at("res://assets"))
		return
	var model = load(CAR_PATH).instantiate()
	var found = []
	merged_aabb(model, model.transform, found)
	if found.is_empty():
		model.free()
		return
	var box = found[0]
	for b in found:
		box = box.merge(b)
	var long_z = box.size.z > box.size.x
	var s = CAR_LENGTH / max(box.size.x, box.size.z, 0.001)
	for c in car.get_children():
		c.visible = false
	# holder: ghumana aur scale; model: center aur zameen par
	var holder = Node3D.new()
	holder.scale = Vector3.ONE * s
	holder.rotation.y = (PI / 2 if long_z else 0.0) + (PI if CAR_FLIP else 0.0)
	var offset = Node3D.new()
	offset.position = -Vector3(box.get_center().x, box.position.y, box.get_center().z)
	offset.add_child(model)
	holder.add_child(offset)
	car.add_child(holder)
	car.position.z = 14.4
	var lamp = OmniLight3D.new()
	lamp.position = Vector3(2.5, 0.8, 0)
	lamp.light_color = Color(1.0, 0.95, 0.8)
	lamp.light_energy = 2.0
	lamp.omni_range = 6.0
	car.add_child(lamp)

func setup_body():
	var jeans = host._mat(Color(0.2, 0.28, 0.45), 0.8)
	for leg in legs:
		var parts = leg.get_children()
		var knee = pivot(leg, Vector3(0, -0.43, 0))
		for c in parts:
			if c.mesh is BoxMesh:  # joota
				c.reparent(knee, false)
				c.position = Vector3(0, -0.44, -0.06)
			else:  # jaangh
				c.mesh.height = 0.43
				c.position.y = -0.215
				c.material_override = jeans
		host.cyl(knee, 0.08, 0.065, 0.43, "iron", Vector3(0, -0.215, 0)).material_override = jeans
		knees.append(knee)
	var parts = man.get_children()
	for side in [-1, 1]:
		var shoulder = pivot(man, Vector3(side * 0.3, 1.55, 0))
		for c in parts:
			if c is MeshInstance3D and c.position.x * side > 0.3:
				c.reparent(shoulder)
		arms.append(shoulder)

func _process(delta):
	# kadam doori ke hisab se, isliye pair slide nahi karte
	var dist = Vector2(man.position.x - last.x, man.position.z - last.z).length()
	last = man.position
	var moving = man.visible and dist > 0.0005
	phase += dist * 3.65
	swing = move_toward(swing, 1.0 if moving else 0.0, delta * 5.0)
	for i in 2:
		var p = phase + i * PI
		legs[i].rotation.x = sin(p) * 0.5 * swing
		knees[i].rotation.x = -max(cos(p), 0.0) * 0.9 * swing
		arms[i].rotation.x = -sin(p) * 0.4 * swing
	var look = car.position
	var want = Vector3(4, 2.5, 18)
	if man.visible:
		look = man.position
		want = Vector3(man.position.x + 3.0, 2.2, max(man.position.z + 3.5, 0.0))
	cam.position = cam.position.lerp(want, delta * 1.5)
	cam.look_at(to_global(look + Vector3(0, 1.1, 0)))