class_name AureusMaterials
extends RefCounted

## Generates and caches procedural PBR textures & StandardMaterial3D instances
## so every surface in Aureus Runner 3D has carved relief, metallic sheen, and
## crisp cyber-temple detail with zero external image dependencies.

static var _cache: Dictionary = {}


static func clear_cache() -> void:
	_cache.clear()


static func _make_obsidian_texture() -> Dictionary:
	var size: int = 256
	var albedo: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var bump: Image = Image.create(size, size, false, Image.FORMAT_L8)
	var emissive: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)

	for y: int in range(size):
		for x: int in range(size):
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

	for y: int in range(size):
		for x: int in range(size):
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
	for y: int in range(size):
		var streak: float = float((y * 29 + 17) % 19) / 19.0 * 0.08 - 0.04
		for x: int in range(size):
			var n: float = float(((x * 13) ^ (y * 37)) & 31) / 31.0 * 0.03 - 0.015
			var delta: float = streak + n
			var r: float = clampf(base_col.r + delta, 0.0, 1.0)
			var g: float = clampf(base_col.g + delta, 0.0, 1.0)
			var b: float = clampf(base_col.b + delta, 0.0, 1.0)
			img.set_pixel(x, y, Color(r, g, b, 1.0))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func get_mat(key: String) -> StandardMaterial3D:
	if _cache.has(key):
		return _cache[key] as StandardMaterial3D

	var mat: StandardMaterial3D = StandardMaterial3D.new()

	match key:
		"obsidian_track", "obsidian_floor", "track_deck":
			var tex: Dictionary = _make_obsidian_texture()
			mat.albedo_texture = tex["albedo"] as Texture2D
			mat.metallic = 0.32
			mat.roughness = 0.38
			mat.heightmap_enabled = true
			mat.heightmap_texture = tex["bump"] as Texture2D
			mat.heightmap_scale = 0.035
			mat.emission_enabled = true
			mat.emission = Color(1.0, 1.0, 1.0)
			mat.emission_texture = tex["emissive"] as Texture2D
			mat.emission_energy_multiplier = 1.45
			mat.uv1_scale = Vector3(2.0, 4.0, 1.0)

		"obsidian_pillar", "ruin_stone":
			mat.albedo_texture = _make_brushed_metal_texture(Color(0.11, 0.10, 0.15))
			mat.metallic = 0.25
			mat.roughness = 0.56

		"rune_wall":
			var rtex: Dictionary = _make_rune_wall_texture()
			mat.albedo_texture = rtex["albedo"] as Texture2D
			mat.metallic = 0.36
			mat.roughness = 0.35
			mat.emission_enabled = true
			mat.emission = Color(1.0, 1.0, 1.0)
			mat.emission_texture = rtex["emissive"] as Texture2D
			mat.emission_energy_multiplier = 2.1

		"gold_metal", "gold_trim":
			mat.albedo_texture = _make_brushed_metal_texture(Color(0.98, 0.78, 0.25))
			mat.metallic = 0.95
			mat.roughness = 0.17

		"gold_coin":
			mat.albedo_texture = _make_brushed_metal_texture(Color(1.0, 0.84, 0.26))
			mat.metallic = 0.95
			mat.roughness = 0.15
			mat.emission_enabled = true
			mat.emission = Color(0.85, 0.62, 0.10)
			mat.emission_energy_multiplier = 0.35

		"bronze_dark":
			mat.albedo_texture = _make_brushed_metal_texture(Color(0.28, 0.19, 0.12))
			mat.metallic = 0.88
			mat.roughness = 0.34

		"armor_dark", "drone_body":
			mat.albedo_texture = _make_brushed_metal_texture(Color(0.11, 0.12, 0.17))
			mat.metallic = 0.84
			mat.roughness = 0.28

		"armor_silver", "steel_metal", "blade_steel":
			mat.albedo_texture = _make_brushed_metal_texture(Color(0.72, 0.77, 0.84))
			mat.metallic = 0.92
			mat.roughness = 0.20

		"visor_cyan", "neon_cyan":
			mat.albedo_color = Color(0.08, 0.95, 1.0)
			mat.metallic = 0.15
			mat.roughness = 0.12
			mat.emission_enabled = true
			mat.emission = Color(0.0, 0.92, 1.0)
			mat.emission_energy_multiplier = 2.6

		"solar_core", "gold_glow":
			mat.albedo_color = Color(1.0, 0.85, 0.35)
			mat.metallic = 0.2
			mat.roughness = 0.15
			mat.emission_enabled = true
			mat.emission = Color(1.0, 0.76, 0.18)
			mat.emission_energy_multiplier = 2.4

		"cape_gold":
			mat.albedo_texture = _make_brushed_metal_texture(Color(0.95, 0.68, 0.14))
			mat.metallic = 0.65
			mat.roughness = 0.32
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			mat.emission_enabled = true
			mat.emission = Color(0.65, 0.40, 0.05)
			mat.emission_energy_multiplier = 0.22

		"fire_core", "flame_glow":
			mat.albedo_color = Color(1.0, 0.58, 0.14)
			mat.roughness = 0.2
			mat.emission_enabled = true
			mat.emission = Color(1.0, 0.45, 0.06)
			mat.emission_energy_multiplier = 3.0

		"fire_tip":
			mat.albedo_color = Color(0.95, 0.25, 0.08)
			mat.metallic = 0.65
			mat.roughness = 0.24
			mat.emission_enabled = true
			mat.emission = Color(1.0, 0.22, 0.04)
			mat.emission_energy_multiplier = 1.8

		"enemy_red", "drone_eye":
			mat.albedo_color = Color(1.0, 0.14, 0.18)
			mat.roughness = 0.15
			mat.emission_enabled = true
			mat.emission = Color(1.0, 0.10, 0.14)
			mat.emission_energy_multiplier = 3.2

		"shield_aura":
			mat.albedo_color = Color(0.18, 0.92, 1.0, 0.24)
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			mat.roughness = 0.10
			mat.emission_enabled = true
			mat.emission = Color(0.10, 0.88, 1.0)
			mat.emission_energy_multiplier = 1.9

		"magnet_aura":
			mat.albedo_color = Color(1.0, 0.78, 0.20, 0.28)
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			mat.roughness = 0.15
			mat.emission_enabled = true
			mat.emission = Color(1.0, 0.72, 0.16)
			mat.emission_energy_multiplier = 1.9

		_:
			mat.albedo_color = Color(0.28, 0.28, 0.34)
			mat.metallic = 0.55
			mat.roughness = 0.35

	_cache[key] = mat
	return mat