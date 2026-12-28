extends RefCounted

static func _m(c: Color, r := 0.6) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = r
	return m

static func _p(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	mi.scale = scl
	parent.add_child(mi)
	return mi

static func _cyl(r: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new(); c.top_radius = r; c.bottom_radius = r * 0.92; c.height = h; return c

static func _sph(r: float) -> SphereMesh:
	var s := SphereMesh.new(); s.radius = r; s.height = r * 2.0; s.radial_segments = 12; s.rings = 6; return s

static func _box(s: Vector3) -> BoxMesh:
	var b := BoxMesh.new(); b.size = s; return b

# ---------------------------------------------------------------- MALE
static func build_male() -> Dictionary:
	var d := {}
	var skin := _m(Color(0.80, 0.62, 0.50), 0.55)
	var hair := _m(Color(0.09, 0.07, 0.06), 0.85)
	var eye := _m(Color(0.10, 0.12, 0.16), 0.15)
	var cock := _m(Color(0.84, 0.60, 0.53), 0.42)
	var glans := _m(Color(0.87, 0.55, 0.52), 0.38)

	var root := Node3D.new()
	d["root"] = root
	var hips := Node3D.new(); hips.position = Vector3(0, 0.95, 0); root.add_child(hips); d["hips"] = hips
	_p(hips, _box(Vector3(0.26, 0.16, 0.19)), skin, Vector3(0, 0, 0))
	var spine := Node3D.new(); spine.position = Vector3(0, 0.06, 0); hips.add_child(spine); d["spine"] = spine
	_p(spine, _cyl(0.115, 0.24), skin, Vector3(0, 0.12, 0))
	_p(spine, _box(Vector3(0.33, 0.24, 0.19)), skin, Vector3(0, 0.33, 0))
	_p(spine, _sph(0.065), skin, Vector3(0.085, 0.32, 0.10))
	_p(spine, _sph(0.065), skin, Vector3(-0.085, 0.32, 0.10))
	_p(spine, _cyl(0.045, 0.09), skin, Vector3(0, 0.47, 0))
	var head := Node3D.new(); head.position = Vector3(0, 0.52, 0); spine.add_child(head); d["head"] = head
	_p(head, _sph(0.104), skin, Vector3(0, 0.04, 0))
	_p(head, _box(Vector3(0.035, 0.04, 0.03)), skin, Vector3(0, 0.02, 0.10))
	_p(head, _sph(0.017), eye, Vector3(0.038, 0.05, 0.092))
	_p(head, _sph(0.017), eye, Vector3(-0.038, 0.05, 0.092))
	_p(head, _box(Vector3(0.05, 0.012, 0.02)), hair, Vector3(0.038, 0.078, 0.093))
	_p(head, _box(Vector3(0.05, 0.012, 0.02)), hair, Vector3(-0.038, 0.078, 0.093))
	_p(head, _sph(0.106), hair, Vector3(0, 0.06, -0.012), Vector3.ZERO, Vector3(1, 0.85, 1.05))
	_p(head, _sph(0.022), skin, Vector3(0.10, 0.03, 0))
	_p(head, _sph(0.022), skin, Vector3(-0.10, 0.03, 0))
	for s in [-1.0, 1.0]:
		_p(spine, _sph(0.058), skin, Vector3(0.19 * s, 0.37, 0))
		var arm: Node3D = Node3D.new(); arm.position = Vector3(0.19 * s, 0.37, 0); spine.add_child(arm)
		d["arm_l" if s < 0 else "arm_r"] = arm
		_p(arm, _cyl(0.045, 0.20), skin, Vector3(0, -0.13, 0))
		var elbow := Node3D.new(); elbow.position = Vector3(0, -0.26, 0); arm.add_child(elbow)
		d["elbow_l" if s < 0 else "elbow_r"] = elbow
		_p(elbow, _cyl(0.039, 0.18), skin, Vector3(0, -0.11, 0))
		_p(elbow, _sph(0.043), skin, Vector3(0, -0.22, 0))
		var leg: Node3D = Node3D.new(); leg.position = Vector3(0.09 * s, -0.03, 0); hips.add_child(leg)
		d["leg_l" if s < 0 else "leg_r"] = leg
		_p(leg, _cyl(0.072, 0.34), skin, Vector3(0, -0.19, 0))
		var knee := Node3D.new(); knee.position = Vector3(0, -0.40, 0); leg.add_child(knee)
		d["knee_l" if s < 0 else "knee_r"] = knee
		_p(knee, _cyl(0.055, 0.32), skin, Vector3(0, -0.17, 0))
		_p(knee, _box(Vector3(0.09, 0.06, 0.20)), skin, Vector3(0, -0.35, 0.05))
	# cock assembly
	var pivot := Node3D.new(); pivot.position = Vector3(0, -0.04, -0.095); hips.add_child(pivot); d["cock_pivot"] = pivot
	_p(pivot, _sph(0.034), cock, Vector3(0.035, -0.02, 0.01))
	_p(pivot, _sph(0.034), cock, Vector3(-0.035, -0.02, 0.01))
	var aim := Node3D.new(); aim.rotation_degrees.x = -90; pivot.add_child(aim)
	var shaft := _p(aim, _cyl(0.028, 0.18), cock, Vector3(0, 0.09, 0))
	d["shaft"] = shaft
	_p(aim, _cyl(0.033, 0.05), cock, Vector3(0, 0.135, 0))
	var g := _p(aim, _sph(0.031), glans, Vector3(0, 0.185, 0))
	d["glans"] = g
	return d

# ---------------------------------------------------------------- FEMALE
static func build_female() -> Dictionary:
	var d := {}
	var skin := _m(Color(0.88, 0.71, 0.60), 0.5)
	var hair := _m(Color(0.16, 0.09, 0.06), 0.8)
	var eye := _m(Color(0.10, 0.12, 0.16), 0.15)
	var lip := _m(Color(0.72, 0.42, 0.44), 0.5)
	var pink := _m(Color(0.90, 0.58, 0.60), 0.45)
	var dark := _m(Color(0.28, 0.10, 0.12), 0.8)

	var root := Node3D.new()
	d["root"] = root
	var hips := Node3D.new(); hips.position = Vector3(0, 0.88, 0); root.add_child(hips); d["hips"] = hips
	_p(hips, _box(Vector3(0.28, 0.17, 0.20)), skin, Vector3(0, 0, 0))
	_p(hips, _sph(0.13), skin, Vector3(0.07, -0.05, 0.06))
	_p(hips, _sph(0.13), skin, Vector3(-0.07, -0.05, 0.06))
	var spine := Node3D.new(); spine.position = Vector3(0, 0.06, 0); hips.add_child(spine); d["spine"] = spine
	_p(spine, _cyl(0.10, 0.22), skin, Vector3(0, 0.10, 0))
	var chest := Node3D.new(); chest.position = Vector3(0, 0.26, 0); spine.add_child(chest); d["chest"] = chest
	_p(chest, _box(Vector3(0.28, 0.20, 0.17)), skin, Vector3(0, 0.02, 0))
	for s in [-1.0, 1.0]:
		_p(chest, _sph(0.085), skin, Vector3(0.075 * s, 0.02, 0.09), Vector3.ZERO, Vector3(1, 0.95, 1.1))
		_p(chest, _sph(0.026), pink, Vector3(0.078 * s, 0.015, 0.168))
	_p(chest, _cyl(0.04, 0.10), skin, Vector3(0, 0.16, 0))
	var head := Node3D.new(); head.position = Vector3(0, 0.22, 0); chest.add_child(head); d["head"] = head
	_p(head, _sph(0.098), skin, Vector3(0, 0.04, 0))
	_p(head, _box(Vector3(0.03, 0.035, 0.03)), skin, Vector3(0, 0.025, 0.094))
	_p(head, _sph(0.017), eye, Vector3(0.036, 0.055, 0.086))
	_p(head, _sph(0.017), eye, Vector3(-0.036, 0.055, 0.086))
	_p(head, _box(Vector3(0.045, 0.010, 0.02)), hair, Vector3(0.036, 0.082, 0.088))
	_p(head, _box(Vector3(0.045, 0.010, 0.02)), hair, Vector3(-0.036, 0.082, 0.088))
	_p(head, _box(Vector3(0.045, 0.014, 0.012)), lip, Vector3(0, -0.005, 0.092))
	_p(head, _sph(0.103), hair, Vector3(0, 0.05, -0.012), Vector3.ZERO, Vector3(1, 0.95, 1.02))
	_p(head, _box(Vector3(0.20, 0.46, 0.09)), hair, Vector3(0, -0.16, -0.10))
	for s in [-1.0, 1.0]:
		_p(spine, _sph(0.052), skin, Vector3(0.17 * s, 0.20, 0))
		var arm: Node3D = Node3D.new(); arm.position = Vector3(0.17 * s, 0.20, 0); spine.add_child(arm)
		d["arm_l" if s < 0 else "arm_r"] = arm
		_p(arm, _cyl(0.040, 0.19), skin, Vector3(0, -0.12, 0))
		var elbow := Node3D.new(); elbow.position = Vector3(0, -0.24, 0); arm.add_child(elbow)
		d["elbow_l" if s < 0 else "elbow_r"] = elbow
		_p(elbow, _cyl(0.035, 0.17), skin, Vector3(0, -0.10, 0))
		_p(elbow, _sph(0.040), skin, Vector3(0, -0.20, 0))
		var leg: Node3D = Node3D.new(); leg.position = Vector3(0.085 * s, -0.04, 0); hips.add_child(leg)
		d["leg_l" if s < 0 else "leg_r"] = leg
		_p(leg, _cyl(0.078, 0.36), skin, Vector3(0, -0.20, 0))
		var knee := Node3D.new(); knee.position = Vector3(0, -0.42, 0); leg.add_child(knee)
		d["knee_l" if s < 0 else "knee_r"] = knee
		_p(knee, _cyl(0.058, 0.34), skin, Vector3(0, -0.18, 0))
		_p(knee, _box(Vector3(0.09, 0.06, 0.19)), skin, Vector3(0, -0.37, 0.05))
	var pussy := Node3D.new(); pussy.position = Vector3(0, -0.07, -0.10); hips.add_child(pussy); d["pussy"] = pussy
	_p(pussy, _sph(0.062), skin, Vector3(0, 0.01, -0.01), Vector3.ZERO, Vector3(1.2, 0.85, 0.7))
	_p(pussy, _sph(0.040), lip, Vector3(0.032, -0.015, -0.03), Vector3.ZERO, Vector3(1, 0.55, 1.5))
	_p(pussy, _sph(0.040), lip, Vector3(-0.032, -0.015, -0.03), Vector3.ZERO, Vector3(1, 0.55, 1.5))
	_p(pussy, _sph(0.028), dark, Vector3(0, -0.012, -0.035), Vector3.ZERO, Vector3(1, 0.9, 1.3))
	_p(pussy, _sph(0.012), pink, Vector3(0, 0.028, -0.035))
	d["nipple_l"] = null
	return d