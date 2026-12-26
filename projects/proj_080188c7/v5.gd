extends "res://v4.gd"

const GRANNY_PATH = "res://assets/horror_granny.glb"
const GRANNY_HEIGHT = 1.8   # model ki height ~1.8 meter
const GRANNY_FLIP = false   # Daadi ulti (peeth ki taraf) chale to true karo

var holder: Node3D
var anim: AnimationPlayer
var last_pos = Vector3.ZERO
var bob_t = 0.0

func _granny():
	super._granny()  # purana rig bana hai (animation references ke liye), bas dikhega nahi
	_hide(granny)
	if not ResourceLoader.exists(GRANNY_PATH):
		return
	var scene = load(GRANNY_PATH).instantiate()
	var found = []
	_boxes(scene, Transform3D.IDENTITY, found)
	if found.is_empty():
		scene.free()
		return
	var box = found[0]
	for b in found:
		box = box.merge(b)
	var s = GRANNY_HEIGHT / max(box.size.y, 0.001)
	holder = Node3D.new()
	holder.scale = Vector3.ONE * s
	holder.rotation.y = PI if GRANNY_FLIP else 0.0
	var offset = Node3D.new()
	offset.position = -Vector3(box.get_center().x, box.position.y, box.get_center().z)
	offset.add_child(scene)
	holder.add_child(offset)
	granny.add_child(holder)
	last_pos = granny.position
	anim = _find_anim(scene)
	if anim and anim.get_animation_list().size() > 0:
		var name = anim.get_animation_list()[0]
		anim.get_animation(name).loop_mode = Animation.LOOP_LINEAR
		anim.play(name)

func _hide(n):
	for c in n.get_children():
		if c is MeshInstance3D:
			c.visible = false
		_hide(c)

func _boxes(node, xf, out):
	var t = xf * node.transform if node is Node3D else xf
	if node is MeshInstance3D and node.mesh:
		out.append(t * node.get_aabb())
	for c in node.get_children():
		_boxes(c, t, out)

func _find_anim(node):
	if node is AnimationPlayer:
		return node
	for c in node.get_children():
		var a = _find_anim(c)
		if a:
			return a
	return null

func _physics_process(delta):
	super._physics_process(delta)
	bob_t += delta
	if holder == null or over:
		return
	# chalte waqt halka upar-neeche (agar model mein animation nahi hai)
	var moving = granny.position.distance_to(last_pos) > 0.001 and granny.visible
	last_pos = granny.position
	holder.position.y = abs(sin(bob_t * 7.0)) * 0.05 if moving else 0.0
	if anim and anim.get_animation_list().size() > 0:
		anim.speed_scale = 1.0 if moving else 0.0