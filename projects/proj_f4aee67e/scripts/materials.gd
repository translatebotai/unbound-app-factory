class_name AureusMaterials
extends RefCounted

## Generates and caches procedural PBR textures & StandardMaterial3D instances
## ensuring carved relief, metallic sheen, and crisp cyber-temple detail
## with zero external image dependencies.

static var _cache: Dictionary = {}


static func clear_cache() -> void:
	_cache.clear()


static func _make_obsidian_texture() -> Dictionary:
	var size: int = 256
	var albedo: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var bump: Image = Image.create(size, size, false, Image.FORMAT_L8)
	var emissive: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)

	for y in range(size):
		for x in range(size):
			var tx: int = x % 64
			var ty: int = y % 64
			var row: int = int(y / 64)
			var offset_tx: int = (x + row * 32) % 64
			var hash_val: float = float(((x * 73856093) ^ (y * 19349663)) & 255) / 255.0
			var grain: float = (hash_val - 0.5) * 0.06
			var seam_x: bool = offset_tx < 2 or offset_tx > 61
			var seam_y: bool = ty < 2 or ty > 61
			var is_seam: bool = seam_x or seam_y

			var is_circuit: bool = false
			if (tx == 32 and ty > 10 and ty < 54) or (ty == 32 and tx > 12 and tx < 52):
				if ((x + y) % 16) < 9:
					is_circuit = true
			var bevel: int = mini(mini(offset_tx, 63 - offset_tx), mini(ty, 63 - ty))
			var bevel_f: float = clampf(float(bevel) / 8.0, 0.0, 1.0)

			var base: float = 0.11 + grain + bevel_f * 0.04
			if is_seam:
				albedo.set_pixel(x, y, Color(0.05, 0.045, 0.07, 1.0))
				bump.set_pixel(x, y, Color(0.1, 0.1, 0.1, 1.0))
			else:
				albedo.set_pixel(x, y, Color(base * 0.9, base * 0.92, base * 1.25, 1.0))
				var bval: float = 0.45 + bevel_f * 0.4 + grain
				bump.set_pixel(x, y, Color(bval, bval, bval, 1.0))

			if is_circuit and (row % 2 == 0):
				emissive.set_pixel(x, y, Color(0.95, 0.65, 0.14, 1.0))
			elif is_seam and (tx % 32 == 0 or ty % 32 == 0):
				emissive.set_pixel(x, y, Color(0.0, 0.72, 0.88, 1.0))
			else:
				emissive.set_pixel(x, y, Color(0.0, 0.0, 0.0, 1.0))

	albedo.generate_mipmaps()
	bump.generate_mipmaps()
	emissive.generate_mipmaps()
	return {
		"albedo": ImageTexture.create_from_image(albedo),
		"bump": ImageTexture.create_from_image(bump),
		"emissive": ImageTexture.create_from_image(emissive),
	}


static func _make_rune_wall_texture() -> Dictionary:
	var size: int = 256
	var albedo: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var emissive: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)

	for y in range(size):
		for x in range(size):
			var hash_val: float = float(((x * 19349663) ^ (y * 83492791)) & 255) / 255.0
			var grain: float = (hash_val - 0.5) * 0.05
			var border: bool = x < 18 or x > size - 19 or y < 18 or y > size - 19
			var cx: int = absi(x - 128)
			var cy: int = absi(y - 128)
			var diamond: bool = absi((cx + cy) - 74) < 5
			var diamond_inner: bool = absi((cx + cy) - 42) < 4
			var hline: bool = absi(y - 128) < 3 and cx > 42 and cx < 104
			var vline: bool = absi(x - 128) < 3 and cy > 42 and cy < 104
			var block_seam: bool = (y % 64 < 3) or ((x + (int(y / 64) * 32)) % 64 < 3)

			if border:
				albedo.set_pixel(x, y, Color(0.32 + grain, 0.24 + grain, 0.11, 1.0))
				emissive.set_pixel(x, y, Color(0.45, 0.28, 0.05, 1.0))
			elif block_seam:
				albedo.set_pixel(x, y, Color(0.05, 0.04, 0.07, 1.0))
				emissive.set_pixel(x, y, Color(0.0, 0.0, 0.0, 1.0))
			else:
				albedo.set_pixel(x, y, Color(0.11 + grain, 0.10 + grain, 0.15 + grain, 1.0))
				if diamond or diamond_inner or hline or vline:
					emissive.set_pixel(x, y, Color(1.0, 0.55, 0.12, 1.0))
				else:
					emissive.set_pixel(x, y, Color(0.0, 0.0, 0.0, 1.0))

	albedo.generate_mipmaps()
	emissive.generate_mipmaps()
	return {
		"albedo": ImageTexture.create_from_image(albedo),
		"emissive": ImageTexture.create_from_image(emissive),
	}


static func _make_brushed_metal_texture(base_col: Color) -> ImageTexture:
	var size: int = 128
	var img: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in range(size):
		for x in range(size):
			var h: float = float(((x * 3121) ^ (y * 7411)) & 255) / 255.0
			var st: float = (h - 0.5) * 0.08
			img.set_pixel(x, y, Color(clampf(base_col.r + st, 0, 1), clampf(base_col.g + st, 0, 1), clampf(base_col.b + st, 0, 1), 1.0))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func get_mat(name: String) -> Material:
	if _cache.has(name):
		return _cache[name] as Material

	var mat := StandardMaterial3D.new()
	match name:
		"obsidian_stone":
			var d := _make_obsidian_texture()
			mat.albedo_texture = d["albedo"]
			mat.normal_enabled = true
			mat.normal_texture = d["bump"]
			mat.emission_enabled = true
			mat.emission_texture = d["emissive"]
			mat.emission_energy_multiplier = 1.8
			mat.roughness = 0.28
			mat.metallic = 0.15
		"gold_metal":
			mat.albedo_texture = _make_brushed_metal_texture(Color(0.96, 0.76, 0.22))
			mat.metallic = 0.95
			mat.roughness = 0.15
			mat.emission = Color(0.9, 0.6, 0.1)
			mat.emission_enabled = true
			mat.emission_energy_multiplier = 0.35
		"bronze_dark":
			mat.albedo_texture = _make_brushed_metal_texture(Color(0.35, 0.25, 0.15))
			mat.metallic = 0.85
			mat.roughness = 0.35
		"obsidian_pillar":
			var d := _make_obsidian_texture()
			mat.albedo_texture = d["albedo"]
			mat.roughness = 0.35
			mat.metallic = 0.2
		"armor_dark":
			mat.albedo_texture = _make_brushed_metal_texture(Color(0.12, 0.14, 0.20))
			mat.metallic = 0.80
			mat.roughness = 0.25
		"armor_cyan_glow":
			mat.albedo_texture = _make_brushed_metal_texture(Color(0.05, 0.25, 0.35))
			mat.metallic = 0.90
			mat.roughness = 0.20
			mat.emission_enabled = true
			mat.emission = Color(0.0, 0.95, 1.0)
			mat.emission_energy_multiplier = 2.2
		"fire_core":
			mat.albedo_color = Color(1.0, 0.55, 0.12)
			mat.emission_enabled = true
			mat.emission = Color(1.0, 0.45, 0.05)
			mat.emission_energy_multiplier = 3.5
			mat.roughness = 0.1
		"fire_tip":
			mat.albedo_color = Color(1.0, 0.2, 0.1)
			mat.emission_enabled = true
			mat.emission = Color(1.0, 0.15, 0.05)
			mat.emission_energy_multiplier = 4.0
		"rune_wall":
			var d := _make_rune_wall_texture()
			mat.albedo_texture = d["albedo"]
			mat.emission_enabled = true
			mat.emission_texture = d["emissive"]
			mat.emission_energy_multiplier = 2.5
			mat.roughness = 0.4
			mat.metallic = 0.1
		"shield_dome":
			mat.albedo_color = Color(0.1, 0.8, 1.0, 0.32)
			mat.transparency = StandardMaterial3D.TRANSPARENCY_ALPHA
			mat.emission_enabled = true
			mat.emission = Color(0.1, 0.9, 1.0)
			mat.emission_energy_multiplier = 2.5
			mat.roughness = 0.1
		"magnet_aura":
			mat.albedo_color = Color(1.0, 0.8, 0.2, 0.28)
			mat.transparency = StandardMaterial3D.TRANSPARENCY_ALPHA
			mat.emission_enabled = true
			mat.emission = Color(1.0, 0.75, 0.15)
			mat.emission_energy_multiplier = 2.8
			mat.roughness = 0.1
		_:
			mat.albedo_color = Color(0.5, 0.5, 0.5)

	_cache[name] = mat
	return mat