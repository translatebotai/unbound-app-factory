extends RefCounted

static var mats := {}
static var meshes := {}

static func mat(c: Color) -> StandardMaterial3D:
	if not mats.has(c):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.6
		if c.a < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mats[c] = m
	return mats[c]

static func cube(size: Vector3) -> Mesh:
	if not meshes.has(size):
		var m := BoxMesh.new()
		m.size = size
		meshes[size] = m
	return meshes[size]

static func ball(r: float) -> Mesh:
	if not meshes.has(r):
		var m := SphereMesh.new()
		m.radius = r
		m.height = r * 2.0
		m.radial_segments = 10
		m.rings = 5
		meshes[r] = m
	return meshes[r]

static func part(parent: Node3D, mesh: Mesh, c: Color, pos: Vector3) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = mat(c)
	n.position = pos
	parent.add_child(n)
	return n

static func human(skin: Color, cloth: Color, zombie: bool) -> Node3D:
	var root := Node3D.new()
	for s in [-1.0, 1.0]:
		var leg := part(root, cube(Vector3(0.18, 0.5, 0.2)), cloth.darkened(0.4), Vector3(s * 0.13, 0.25, 0))
		leg.name = "LegL" if s < 0 else "LegR"
		var arm_size := Vector3(0.13, 0.13, 0.55) if zombie else Vector3(0.13, 0.5, 0.15)
		var arm_pos := Vector3(s * 0.32, 0.95, 0.25) if zombie else Vector3(s * 0.32, 0.78, 0)
		part(root, cube(arm_size), skin, arm_pos)
	part(root, cube(Vector3(0.48, 0.55, 0.28)), cloth, Vector3(0, 0.78, 0))
	var head := part(root, ball(0.22), skin, Vector3(0, 1.28, 0))
	head.name = "Head"
	if zombie:
		for s in [-1.0, 1.0]:
			part(root, ball(0.05), Color.RED, Vector3(s * 0.08, 1.32, 0.19))
	else:
		part(root, ball(0.23), Color("2f5d34"), Vector3(0, 1.38, 0))
		part(root, cube(Vector3(0.1, 0.12, 0.7)), Color("222222"), Vector3(0.22, 0.85, -0.35))
	return root