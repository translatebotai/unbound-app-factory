class_name TextureFactory
extends RefCounted

## Generates lightweight seamless procedural textures at runtime so every
## wall, floorboard, ceiling, table, and door feels tactile and gritty
## with zero external image bloat (ideal for fast 60FPS Android APKs).

static var _cache: Dictionary = {}


static func get_material(kind: String, uv_scale: Vector3 = Vector3.ONE) -> StandardMaterial3D:
	var key := "%s_%.2f_%.2f_%.2f" % [kind, uv_scale.x, uv_scale.y, uv_scale.z]
	if _cache.has(key):
		return _cache[key]

	var mat := StandardMaterial3D.new()
	mat.uv1_scale = uv_scale
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = false

	match kind:
		"floor_wood":
			mat.albedo_texture = _make_wood_planks_texture(256, Color(0.24, 0.16, 0.10), Color(0.11, 0.07, 0.04))
			mat.roughness = 0.78
			mat.metallic = 0.04
		"corridor_tile":
			mat.albedo_texture = _make_tile_texture(256, Color(0.19, 0.20, 0.21), Color(0.08, 0.09, 0.10))
			mat.roughness = 0.68
			mat.metallic = 0.08
		"wall_concrete":
			mat.albedo_texture = _make_grunge_wall_texture(256, Color(0.25, 0.24, 0.22), Color(0.11, 0.10, 0.09))
			mat.roughness = 0.90
			mat.metallic = 0.02
		"wall_corridor":
			mat.albedo_texture = _make_grunge_wall_texture(256, Color(0.21, 0.22, 0.21), Color(0.08, 0.09, 0.09))
			mat.roughness = 0.88
			mat.metallic = 0.03
		"ceiling":
			mat.albedo_texture = _make_grunge_wall_texture(128, Color(0.13, 0.13, 0.14), Color(0.06, 0.06, 0.07))
			mat.roughness = 0.95
			mat.metallic = 0.0
		"table_wood":
			mat.albedo_texture = _make_wood_planks_texture(128, Color(0.35, 0.21, 0.11), Color(0.16, 0.09, 0.05))
			mat.roughness = 0.65
			mat.metallic = 0.04
		"crate_wood":
			mat.albedo_texture = _make_wood_planks_texture(128, Color(0.31, 0.23, 0.13), Color(0.15, 0.10, 0.05))
			mat.roughness = 0.84
			mat.metallic = 0.0
		"dark_trim":
			mat.albedo_color = Color(0.11, 0.08, 0.06)
			mat.roughness = 0.72
			mat.metallic = 0.06
		"iron_metal":
			mat.albedo_texture = _make_grunge_wall_texture(128, Color(0.22, 0.23, 0.25), Color(0.09, 0.08, 0.08))
			mat.roughness = 0.45
			mat.metallic = 0.78
		"door_wood":
			mat.albedo_texture = _make_wood_planks_texture(256, Color(0.26, 0.13, 0.09), Color(0.10, 0.04, 0.03))
			mat.roughness = 0.62
			mat.metallic = 0.12
		"gold_key":
			mat.albedo_color = Color(1.0, 0.82, 0.28)
			mat.metallic = 0.95
			mat.roughness = 0.16
			mat.emission_enabled = true
			mat.emission = Color(1.0, 0.72, 0.16)
			mat.emission_energy_multiplier = 2.6
		"brass":
			mat.albedo_color = Color(0.76, 0.58, 0.24)
			mat.metallic = 0.88
			mat.roughness = 0.30
		"candle_wax":
			mat.albedo_color = Color(0.86, 0.80, 0.65)
			mat.roughness = 0.72
		"paper":
			mat.albedo_color = Color(0.72, 0.64, 0.48)
			mat.roughness = 0.92
		"blood_frame":
			mat.albedo_color = Color(0.24, 0.10, 0.10)
			mat.roughness = 0.82
		_:
			mat.albedo_color = Color(0.25, 0.25, 0.25)
			mat.roughness = 0.8

	_cache[key] = mat
	return mat


static func _make_wood_planks_texture(size: int, base: Color, dark: Color) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var plank_count := 4
	var plank_h := size / plank_count

	for y in range(size):
		var plank_idx := y / plank_h
		var local_y := y % plank_h
		var seam := local_y == 0 or local_y == plank_h - 1
		var plank_tint := fmod(sin(float(plank_idx + 1) * 19.37) * 43758.5453, 1.0)
		plank_tint = absf(plank_tint) * 0.24 - 0.12

		for x in range(size):
			var grain := sin(float(x) * 0.045 + sin(float(y) * 0.28 + plank_idx * 2.1) * 1.6) * 0.5 + 0.5
			var fine := sin(float(y) * 1.15 + float(x) * 0.03 + plank_idx * 5.0) * 0.5 + 0.5
			var noise := _hash2(x, y) * 0.12 - 0.06
			var t := clampf(grain * 0.55 + fine * 0.35 + plank_tint + noise, 0.0, 1.0)
			var col := dark.lerp(base, t)
			if seam:
				col = dark * 0.42
			# Subtle horizontal plank end joint
			var joint_x := int(fmod(float(plank_idx * 97 + 41), float(size)))
			if absi(x - joint_x) <= 1:
				col = dark * 0.48
			col.a = 1.0
			img.set_pixel(x, y, col)

	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _make_grunge_wall_texture(size: int, base: Color, dark: Color) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in range(size):
		# Lower damp grime band for atmospheric horror look
		var height_factor := float(y) / float(size)
		var damp := clampf((height_factor - 0.58) * 1.65, 0.0, 0.55)
		for x in range(size):
			var blotch := (sin(float(x) * 0.06) * cos(float(y) * 0.05) + 1.0) * 0.5
			var streak := (sin(float(x) * 0.17 + cos(float(y) * 0.04) * 2.2) + 1.0) * 0.5
			var n := _hash2(x, y)
			var t := clampf(blotch * 0.45 + streak * 0.25 + n * 0.30 - damp, 0.0, 1.0)
			var col := dark.lerp(base, t)
			col.a = 1.0
			img.set_pixel(x, y, col)

	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _make_tile_texture(size: int, base: Color, dark: Color) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var cells := 4
	var cell_size := size / cells
	for y in range(size):
		var cy := y / cell_size
		var ly := y % cell_size
		for x in range(size):
			var cx := x / cell_size
			var lx := x % cell_size
			var grout := lx <= 1 or ly <= 1 or lx >= cell_size - 1 or ly >= cell_size - 1
			var checker := ((cx + cy) % 2) == 0
			var n := _hash2(x, y) * 0.18
			var t := clampf((0.68 if checker else 0.46) + n, 0.0, 1.0)
			var col := dark.lerp(base, t)
			if grout:
				col = dark * 0.45
			col.a = 1.0
			img.set_pixel(x, y, col)

	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _hash2(x: int, y: int) -> float:
	var s := sin(float(x) * 127.1 + float(y) * 311.7) * 43758.5453123
	return s - floorf(s)
