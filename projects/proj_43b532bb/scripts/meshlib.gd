extends RefCounted

# profile: Array of Vector2(radius, y) — bottom se top tak
static func lathe(profile: Array, segs := 20) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = profile.size()
	for i in n - 1:
		var p0: Vector2 = profile[i]
		var p1: Vector2 = profile[i + 1]
		for s in segs:
			var a0: float = TAU * float(s) / float(segs)
			var a1: float = TAU * float(s + 1) / float(segs)
			var v00 := Vector3(cos(a0) * p0.x, p0.y, sin(a0) * p0.x)
			var v01 := Vector3(cos(a1) * p0.x, p0.y, sin(a1) * p0.x)
			var v10 := Vector3(cos(a0) * p1.x, p1.y, sin(a0) * p1.x)
			var v11 := Vector3(cos(a1) * p1.x, p1.y, sin(a1) * p1.x)
			var u0: float = float(s) / float(segs)
			var u1: float = float(s + 1) / float(segs)
			var w0: float = float(i) / float(n)
			var w1: float = float(i + 1) / float(n)
			st.set_uv(Vector2(u0, w0)); st.add_vertex(v00)
			st.set_uv(Vector2(u0, w1)); st.add_vertex(v10)
			st.set_uv(Vector2(u1, w1)); st.add_vertex(v11)
			st.set_uv(Vector2(u0, w0)); st.add_vertex(v00)
			st.set_uv(Vector2(u1, w1)); st.add_vertex(v11)
			st.set_uv(Vector2(u1, w0)); st.add_vertex(v01)
	st.generate_normals()
	return st.commit()

static func ellipsoid(rx: float, ry: float, rz: float, rings := 14, segs := 20) -> ArrayMesh:
	var prof: Array = []
	for i in rings + 1:
		var t: float = float(i) / float(rings)
		var a: float = PI * t
		prof.append(Vector2(sin(a) * rx + 0.001, cos(a) * ry))
	var m := lathe(prof, segs)
	var xf := Transform3D(Basis().scaled(Vector3(1.0, 1.0, rz / max(rx, 0.001))), Vector3.ZERO)
	m = m
	return m

static func limb(r_base: float, r_mid: float, r_end: float, length: float, segs := 14) -> ArrayMesh:
	var prof: Array = []
	var steps := 8
	for i in steps + 1:
		var t: float = float(i) / float(steps)
		var r: float = 0.0
		if t < 0.5:
			r = lerp(r_base, r_mid, t * 2.0)
		else:
			r = lerp(r_mid, r_end, (t - 0.5) * 2.0)
		prof.append(Vector2(r, -length * t))
	return lathe(prof, segs)

static func mesh_node(parent: Node3D, mesh: Mesh, mat: Material, pos := Vector3.ZERO, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	parent.add_child(mi)
	return mi