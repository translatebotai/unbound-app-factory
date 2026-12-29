extends RefCounted

const ML = preload("res://scripts/meshlib.gd")
const TexGen = preload("res://scripts/texgen.gd")

static func _skin_mat(tex: Dictionary) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex["a"]
	m.roughness_texture = tex["r"]
	m.roughness = 0.9
	m.metallic_specular = 0.45
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

static func _flat(c: Color, r := 0.6) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = r
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

static func build_male() -> Dictionary:
	var d := {}
	var skin := _skin_mat(TexGen.skin(Color(0.82, 0.64, 0.52)))
	var hair := _flat(Color(0.08, 0.06, 0.05), 0.85)
	var eye := _flat(Color(0.09, 0.11, 0.15), 0.1)
	var cock_m := _skin_mat(TexGen.skin_veined(Color(0.80, 0.56, 0.50)))

	var root := Node3D.new()
	d["root"] = root
	var hips := Node3D.new()
	hips.position = Vector3(0, 0.98, 0)
	root.add_child(hips)
	d["hips"] = hips
	ML.mesh_node(hips, ML.lathe([Vector2(0.03, -0.08), Vector2(0.14, -0.04), Vector2(0.165, 0.03), Vector2(0.15, 0.12), Vector2(0.12, 0.17)], 18), skin)
	var spine := Node3D.new()
	spine.position = Vector3(0, 0.14, 0)
	hips.add_child(spine)
	d["spine"] = spine
	ML.mesh_node(spine, ML.lathe([Vector2(0.115, 0.0), Vector2(0.125, 0.06), Vector2(0.15, 0.16), Vector2(0.175, 0.26), Vector2(0.155, 0.33), Vector2(0.11, 0.38)], 20), skin)
	ML.mesh_node(spine, ML.ellipsoid(0.085, 0.055, 0.035), skin, Vector3(0.075, 0.26, 0.10))
	ML.mesh_node(spine, ML.ellipsoid(0.085, 0.055, 0.035), skin, Vector3(-0.075, 0.26, 0.10))
	var chest := Node3D.new()
	chest.position = Vector3(0, 0.27, 0)
	spine.add_child(chest)
	d["chest"] = chest
	ML.mesh_node(chest, ML.lathe([Vector2(0.085, 0.0), Vector2(0.055, 0.06), Vector2(0.052, 0.12)], 14), skin)
	var head := Node3D.new()
	head.position = Vector3(0, 0.14, 0)
	chest.add_child(head)
	d["head"] = head
	ML.mesh_node(head, ML.lathe([Vector2(0.04, -0.06), Vector2(0.075, -0.02), Vector2(0.098, 0.04), Vector2(0.102, 0.09), Vector2(0.092, 0.15), Vector2(0.055, 0.19), Vector2(0.012, 0.20)], 20), skin)
	ML.mesh_node(head, ML.lathe([Vector2(0.018, 0.0), Vector2(0.026, 0.012), Vector2(0.014, 0.028)], 10), skin, Vector3(0, 0.045, 0.088))
	ML.mesh_node(head, ML.ellipsoid(0.019, 0.019, 0.012), eye, Vector3(0.038, 0.075, 0.082))
	ML.mesh_node(head, ML.ellipsoid(0.019, 0.019, 0.012), eye, Vector3(-0.038, 0.075, 0.082))
	ML.mesh_node(head, ML.ellipsoid(0.048, 0.011, 0.014), hair, Vector3(0.038, 0.102, 0.086))
	ML.mesh_node(head, ML.ellipsoid(0.048, 0.011, 0.014), hair, Vector3(-0.038, 0.102, 0.086))
	ML.mesh_node(head, ML.lathe([Vector2(0.002, 0.05), Vector2(0.08, 0.10), Vector2(0.10, 0.15), Vector2(0.07, 0.19), Vector2(0.01, 0.205)], 18), hair)
	ML.mesh_node(head, ML.ellipsoid(0.022, 0.032, 0.014), skin, Vector3(0.098, 0.06, 0.0))
	ML.mesh_node(head, ML.ellipsoid(0.022, 0.032, 0.014), skin, Vector3(-0.098, 0.06, 0.0))

	for s in [-1.0, 1.0]:
		ML.mesh_node(spine, ML.ellipsoid(0.062, 0.062, 0.058), skin, Vector3(0.185 * s, 0.30, 0))
		var arm := Node3D.new()
		arm.position = Vector3(0.185 * s, 0.30, 0)
		spine.add_child(arm)
		d[("arm_l" if s < 0 else "arm_r")] = arm
		ML.mesh_node(arm, ML.limb(0.052, 0.043, 0.034, 0.27), skin)
		var elbow := Node3D.new()
		elbow.position = Vector3(0, -0.27, 0)
		arm.add_child(elbow)
		d[("elbow_l" if s < 0 else "elbow_r")] = elbow
		ML.mesh_node(elbow, ML.limb(0.040, 0.033, 0.026, 0.25), skin)
		ML.mesh_node(elbow, ML.ellipsoid(0.036, 0.052, 0.022), skin, Vector3(0, -0.28, 0))
		var leg := Node3D.new()
		leg.position = Vector3(0.085 * s, -0.05, 0)
		hips.add_child(leg)
		d[("leg_l" if s < 0 else "leg_r")] = leg
		ML.mesh_node(leg, ML.limb(0.098, 0.078, 0.060, 0.44), skin)
		var knee := Node3D.new()
		knee.position = Vector3(0, -0.44, 0)
		leg.add_child(knee)
		d[("knee_l" if s < 0 else "knee_r")] = knee
		ML.mesh_node(knee, ML.limb(0.062, 0.048, 0.036, 0.42), skin)
		ML.mesh_node(knee, ML.ellipsoid(0.042, 0.030, 0.095), skin, Vector3(0, -0.44, 0.035))

	var pivot := Node3D.new()
	pivot.position = Vector3(0, -0.045, -0.085)
	hips.add_child(pivot)
	d["cock_pivot"] = pivot
	ML.mesh_node(pivot, ML.ellipsoid(0.033, 0.038, 0.033), cock_m, Vector3(0.032, -0.022, 0.012))
	ML.mesh_node(pivot, ML.ellipsoid(0.033, 0.038, 0.033), cock_m, Vector3(-0.032, -0.022, 0.012))
	var aim := Node3D.new()
	aim.rotation_degrees.x = -90.0
	pivot.add_child(aim)
	var shaft := ML.mesh_node(aim, ML.lathe([
		Vector2(0.020, 0.0), Vector2(0.028, 0.03), Vector2(0.031, 0.09),
		Vector2(0.030, 0.15), Vector2(0.034, 0.185), Vector2(0.033, 0.205),
		Vector2(0.024, 0.222), Vector2(0.006, 0.228)
	], 18), cock_m)
	d["shaft"] = shaft
	var tip := Node3D.new()
	tip.position = Vector3(0, 0.225, 0)
	aim.add_child(tip)
	d["glans"] = tip
	return d

static func build_female() -> Dictionary:
	var d := {}
	var skin := _skin_mat(TexGen.skin(Color(0.90, 0.73, 0.62)))
	var hair := _flat(Color(0.15, 0.08, 0.05), 0.8)
	var eye := _flat(Color(0.09, 0.11, 0.15), 0.1)
	var lip := _flat(Color(0.70, 0.40, 0.42), 0.5)
	var pink := _flat(Color(0.88, 0.55, 0.57), 0.45)
	var dark := _flat(Color(0.26, 0.09, 0.11), 0.8)

	var root := Node3D.new()
	d["root"] = root
	var hips := Node3D.new()
	hips.position = Vector3(0, 0.92, 0)
	root.add_child(hips)
	d["hips"] = hips
	ML.mesh_node(hips, ML.lathe([Vector2(0.04, -0.09), Vector2(0.15, -0.05), Vector2(0.185, 0.02), Vector2(0.165, 0.11), Vector2(0.125, 0.16)], 20), skin)
	ML.mesh_node(hips, ML.ellipsoid(0.115, 0.105, 0.105), skin, Vector3(0.072, -0.055, 0.055))
	ML.mesh_node(hips, ML.ellipsoid(0.115, 0.105, 0.105), skin, Vector3(-0.072, -0.055, 0.055))
	var spine := Node3D.new()
	spine.position = Vector3(0, 0.13, 0)
	hips.add_child(spine)
	d["spine"] = spine
	ML.mesh_node(spine, ML.lathe([Vector2(0.115, 0.0), Vector2(0.098, 0.07), Vector2(0.115, 0.16), Vector2(0.135, 0.24), Vector2(0.128, 0.30)], 20), skin)
	var chest := Node3D.new()
	chest.position = Vector3(0, 0.24, 0)
	spine.add_child(chest)
	d["chest"] = chest
	for s in [-1.0, 1.0]:
		var b := Node3D.new()
		b.position = Vector3(0.072 * s, 0.03, 0.055)
		chest.add_child(b)
		d[("breast_l" if s < 0 else "breast_r")] = b
		d[("breast_base_l" if s < 0 else "breast_base_r")] = b.position
		ML.mesh_node(b, ML.ellipsoid(0.088, 0.082, 0.098, 12, 18), skin)
		ML.mesh_node(b, ML.ellipsoid(0.024, 0.020, 0.016), pink, Vector3(0.008 * s, -0.005, 0.088))
	var neck := Node3D.new()
	neck.position = Vector3(0, 0.30, 0)
	chest.add_child(neck)
	ML.mesh_node(neck, ML.lathe([Vector2(0.062, 0.0), Vector2(0.046, 0.05), Vector2(0.044, 0.10)], 14), skin)
	var head := Node3D.new()
	head.position = Vector3(0, 0.10, 0)
	neck.add_child(head)
	d["head"] = head
	ML.mesh_node(head, ML.lathe([Vector2(0.036, -0.055), Vector2(0.070, -0.018), Vector2(0.092, 0.038), Vector2(0.096, 0.086), Vector2(0.086, 0.142), Vector2(0.050, 0.178), Vector2(0.010, 0.188)], 20), skin)
	ML.mesh_node(head, ML.lathe([Vector2(0.015, 0.0), Vector2(0.022, 0.010), Vector2(0.011, 0.024)], 10), skin, Vector3(0, 0.038, 0.082))
	ML.mesh_node(head, ML.ellipsoid(0.019, 0.019, 0.012), eye, Vector3(0.035, 0.068, 0.076))
	ML.mesh_node(head, ML.ellipsoid(0.019, 0.019, 0.012), eye, Vector3(-0.035, 0.068, 0.076))
	ML.mesh_node(head, ML.ellipsoid(0.042, 0.009, 0.012), hair, Vector3(0.035, 0.092, 0.080))
	ML.mesh_node(head, ML.ellipsoid(0.042, 0.009, 0.012), hair, Vector3(-0.035, 0.092, 0.080))
	ML.mesh_node(head, ML.ellipsoid(0.040, 0.014, 0.014), lip, Vector3(0, 0.008, 0.082))
	ML.mesh_node(head, ML.lathe([Vector2(0.004, 0.045), Vector2(0.078, 0.095), Vector2(0.098, 0.145), Vector2(0.068, 0.185), Vector2(0.010, 0.196)], 18), hair)
	ML.mesh_node(head, ML.ellipsoid(0.105, 0.22, 0.062), hair, Vector3(0, -0.10, -0.065))
	ML.mesh_node(head, ML.ellipsoid(0.075, 0.16, 0.045), hair, Vector3(0, -0.10, 0.045))

	for s in [-1.0, 1.0]:
		ML.mesh_node(spine, ML.ellipsoid(0.056, 0.056, 0.052), skin, Vector3(0.155 * s, 0.235, 0))
		var arm := Node3D.new()
		arm.position = Vector3(0.155 * s, 0.235, 0)
		spine.add_child(arm)
		d[("arm_l" if s < 0 else "arm_r")] = arm
		ML.mesh_node(arm, ML.limb(0.046, 0.038, 0.030, 0.25), skin)
		var elbow := Node3D.new()
		elbow.position = Vector3(0, -0.25, 0)
		arm.add_child(elbow)
		d[("elbow_l" if s < 0 else "elbow_r")] = elbow
		ML.mesh_node(elbow, ML.limb(0.035, 0.029, 0.023, 0.23), skin)
		var hand := Node3D.new()
		hand.position = Vector3(0, -0.24, 0)
		elbow.add_child(hand)
		d[("hand_l" if s < 0 else "hand_r")] = hand
		ML.mesh_node(hand, ML.ellipsoid(0.032, 0.048, 0.020), skin)
		var leg := Node3D.new()
		leg.position = Vector3(0.080 * s, -0.05, 0)
		hips.add_child(leg)
		d[("leg_l" if s < 0 else "leg_r")] = leg
		ML.mesh_node(leg, ML.limb(0.108, 0.085, 0.062, 0.46), skin)
		var knee := Node3D.new()
		knee.position = Vector3(0, -0.46, 0)
		leg.add_child(knee)
		d[("knee_l" if s < 0 else "knee_r")] = knee
		ML.mesh_node(knee, ML.limb(0.066, 0.050, 0.036, 0.44), skin)
		ML.mesh_node(knee, ML.ellipsoid(0.042, 0.028, 0.092), skin, Vector3(0, -0.46, 0.032))

	var pussy := Node3D.new()
	pussy.position = Vector3(0, -0.075, -0.095)
	hips.add_child(pussy)
	d["pussy"] = pussy
	ML.mesh_node(pussy, ML.ellipsoid(0.070, 0.055, 0.048), skin, Vector3(0, 0.005, -0.005))
	ML.mesh_node(pussy, ML.ellipsoid(0.040, 0.024, 0.052), lip, Vector3(0.030, -0.014, -0.030))
	ML.mesh_node(pussy, ML.ellipsoid(0.040, 0.024, 0.052), lip, Vector3(-0.030, -0.014, -0.030))
	ML.mesh_node(pussy, ML.ellipsoid(0.026, 0.030, 0.032), dark, Vector3(0, -0.010, -0.034))
	ML.mesh_node(pussy, ML.ellipsoid(0.013, 0.013, 0.012), pink, Vector3(0, 0.030, -0.032))
	return d