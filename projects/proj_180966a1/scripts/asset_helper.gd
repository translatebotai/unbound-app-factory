extends RefCounted
## Safe GLB asset loader + mesh normalization helpers for Shaapit Haveli 3D.

static func load_glb_or_fallback(glb_path: String, fallback_builder: Callable) -> Node3D:
	if ResourceLoader.exists(glb_path):
		var res = load(glb_path)
		if res is PackedScene:
			var inst = res.instantiate()
			if inst is Node3D:
				return inst
	return fallback_builder.call()


static func compute_aabb(node: Node3D) -> AABB:
	var combined := AABB()
	var has_bounds := false
	var stack: Array = [[node, Transform3D.IDENTITY]]
	while stack.size() > 0:
		var entry = stack.pop_back()
		var cur: Node = entry[0]
		var xf: Transform3D = entry[1]
		if cur is Node3D and cur != node:
			xf = xf * cur.transform
		if cur is MeshInstance3D and cur.mesh != null:
			var local_aabb: AABB = cur.get_aabb()
			for i in range(8):
				var p: Vector3 = xf * local_aabb.get_endpoint(i)
				if not has_bounds:
					combined = AABB(p, Vector3.ZERO)
					has_bounds = true
				else:
					combined = combined.expand(p)
		for child in cur.get_children():
			stack.append([child, xf])
	return combined


static func fit_to_height(node: Node3D, target_height: float, align_floor: bool = true) -> void:
	var bounds := compute_aabb(node)
	if bounds.size.y > 0.001:
		var s := target_height / bounds.size.y
		node.scale = node.scale * s
		if align_floor:
			var scaled_min_y := bounds.position.y * s
			node.position.y -= scaled_min_y


static func fit_to_box(node: Node3D, target_size: Vector3, align_floor: bool = true) -> void:
	var bounds := compute_aabb(node)
	var sx := target_size.x / max(bounds.size.x, 0.001)
	var sy := target_size.y / max(bounds.size.y, 0.001)
	var sz := target_size.z / max(bounds.size.z, 0.001)
	node.scale = Vector3(node.scale.x * sx, node.scale.y * sy, node.scale.z * sz)
	if align_floor:
		node.position.y -= bounds.position.y * sy


static func find_animation_player(root: Node) -> AnimationPlayer:
	if root is AnimationPlayer:
		return root
	for child in root.get_children():
		var found := find_animation_player(child)
		if found != null:
			return found
	return null


static func make_material(albedo: Color, roughness: float = 0.85, metallic: float = 0.0, emission: Color = Color.BLACK, emission_energy: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = albedo
	mat.roughness = roughness
	mat.metallic = metallic
	if emission_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = emission
		mat.emission_energy_multiplier = emission_energy
	return mat


static func make_procedural_wood_material(base_col: Color, dark_col: Color) -> StandardMaterial3D:
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = 42
	noise.frequency = 0.06
	noise.fractal_octaves = 3
	for y in range(128):
		for x in range(128):
			var n := (noise.get_noise_2d(float(x) * 0.4, float(y) * 3.0) + 1.0) * 0.5
			var plank_seam := 1.0
			if y % 32 == 0 or y % 32 == 1:
				plank_seam = 0.35
			var c := dark_col.lerp(base_col, n * plank_seam)
			img.set_pixel(x, y, c)
	var tex := ImageTexture.create_from_image(img)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.roughness = 0.82
	mat.uv1_scale = Vector3(2.0, 2.0, 2.0)
	mat.uv1_triplanar = true
	return mat


static func make_procedural_plaster_material(base_col: Color, stain_col: Color, seed_val: int = 11) -> StandardMaterial3D:
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = seed_val
	noise.frequency = 0.045
	noise.fractal_octaves = 4
	for y in range(128):
		for x in range(128):
			var n := (noise.get_noise_2d(float(x), float(y)) + 1.0) * 0.5
			var grime := clampf((float(y) / 128.0) * 0.55 + n * 0.55, 0.0, 1.0)
			var c := base_col.lerp(stain_col, grime)
			img.set_pixel(x, y, c)
	var tex := ImageTexture.create_from_image(img)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.roughness = 0.94
	mat.uv1_scale = Vector3(0.45, 0.45, 0.45)
	mat.uv1_triplanar = true
	return mat


static func make_procedural_tile_material(col_a: Color, col_b: Color) -> StandardMaterial3D:
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = 77
	noise.frequency = 0.08
	for y in range(128):
		for x in range(128):
			var tx := int(x / 32)
			var ty := int(y / 32)
			var is_dark := (tx + ty) % 2 == 0
			var n := (noise.get_noise_2d(float(x), float(y)) + 1.0) * 0.5
			var c := col_a if is_dark else col_b
			if x % 32 == 0 or y % 32 == 0:
				c = c * 0.4
			else:
				c = c * (0.78 + n * 0.35)
			img.set_pixel(x, y, c)
	var tex := ImageTexture.create_from_image(img)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.roughness = 0.72
	mat.uv1_scale = Vector3(0.6, 0.6, 0.6)
	mat.uv1_triplanar = true
	return mat