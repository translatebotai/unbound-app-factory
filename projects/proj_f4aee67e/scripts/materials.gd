class_name AureusMaterials
extends RefCounted

## Generates and caches procedural PBR textures & StandardMaterial3D instances
## so every surface in Aureus Runner 3D has carved relief, metallic sheen, and
## crisp cyber-temple detail with zero external image dependencies.

static var _cache: Dictionary = {}


static func clear_cache() -> void:
	_cache.clear()


static func _make_obsidian_texture() -> Dictionary:
	var size := 256
	var albedo := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var bump := Image.create(size, size, false, Image.FORMAT_L8)
	var emissive := Image.create(size, size, false, Image.FORMAT_RGBA8)

	for y in range(size):
		for x in range(size):
			var tx := x % 64
			var ty := y % 64
			var row := int(y / 64)
			var offset_tx := (x + row * 32) % 64
			var hash_val := float(((x * 73856093) ^ (y * 19349663)) & 255) / 255.0
			var grain := (hash_val - 0.5) * 0.06
			var seam_x := offset_tx < 2 or offset_tx > 61
			var seam_y := ty < 2 or ty > 61
			var is_seam := seam_x or seam_y

			var is_circuit := false
			if (tx == 32 and ty > 10 and ty < 54) or (ty == 32 and tx > 12 and tx < 52):
				if ((x + y) % 16) < 9:
					is_circuit = true
			var bevel := min(min(offset_tx, 63 - offset_tx), min(ty, 63 - ty))
			var bevel_f := clampf(float(bevel) / 8.0, 0.0, 1.0)

			var base := 0.11 + grain + bevel_f * 0.04
			if is_seam:
				albedo.set_pixel(x, y, Color(0.05, 0.045, 0.07, 1.0))
				bump.set_pixel(x, y, Color(0.1, 0.1, 0.1, 1.0))
			else:
				albedo.set_pixel(x, y, Color(base * 0.9, base * 0.92, base * 1.25, 1.0))
				bump.set_pixel(x, y, Color(0.45 + bevel_f * 0.4 + grain, 0.45 + bevel_f * 0.4 + grain, 0.45 + bevel_f * 0.4 + grain, 1.0))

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
	var size := 256
	var albedo := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var emissive := Image.create(size, size, false, Image.FORMAT_RGBA8)

	for y in range(size):
		for x in range(size):
			var hash_val := float(((x * 19349663) ^ (y * 83492791)) & 255) / 255.0
			var grain := (hash_val - 0.5) * 0.05
			var border := x < 18 or x > size - 19 or y < 18 or y > size - 19
			var cx := abs(x - 128)
			var cy := abs(y - 128)
			var diamond := abs((cx + cy) - 74) < 5
			var diamond_inner := abs((cx + cy) - 42) < 4
			var hline := abs(y - 128) < 3 and cx > 42 and cx < 104
			var vline := abs(x - 128) < 3 and cy > 42 and cy < 104
			var block_seam := (y % 64 < 3) or ((x + (int(y / 64) * 32)) % 64 < 3)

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
	var size := 128
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in range(size):
		var streak := float((y * 29 + 17) % 19) / 19.0 * 0.08 - 0.04
		for x in range(size):
			var n := float(((x * 13) ^ (y * 97)) & 31) / 31.0 * 0.03
			var c := Color(
				clampf(base_col.r + streak + n, 0.0, 1.0),
				clampf(base_col.g + streak + n, 0.0, 1.0),
				clampf(base_col.b + streak + n, 0.0, 1.0),
				1.0
			)
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func get_mat(key: String) -> StandardMaterial3D:
	if _cache.has(key):
		return _cache[key]

	var mat := StandardMaterial3D.new()
	match key:
		"obsidian_deck":
			var tex := _make_obsidian_texture()
			mat.albedo_texture = tex["albedo"]
			mat.albedo_color = Color(0.95, 0.95, 1.0)
			mat.roughness = 0.28
			mat.metallic = 0.35
			mat.emission_enabled = true
			mat.emission_texture = tex["emissive"]
			mat.emission_energy_multiplier = 1.6
			mat.uv1_scale = Vector3(2.2, 4.0, 1.0)
			mat.normal_enabled = true
			var nm := ImageTexture.create_from_image(_height_to_normal(tex["bump"].get_image(), 2.2))
			mat.normal_texture = nm

		"obsidian_pillar":
			var tex_p := _make_rune_wall_texture()
			mat.albedo_texture = tex_p["albedo"]
			mat.metallic = 0.4
			mat.roughness = 0.32
			mat.emission_enabled = true
			mat.emission_texture = tex_p["emissive"]
			mat.emission_energy_multiplier = 1.15
			mat.uv1_scale = Vector3(1.0, 2.0, 1.0)

		"rune_wall":
			var tex_w := _make_rune_wall_texture()
			mat.albedo_texture = tex_w["albedo"]
			mat.metallic = 0.32
			mat.roughness = 0.3
			mat.emission_enabled = true
			mat.emission_texture = tex_w["emissive"]
			mat.emission_energy_multiplier = 2.6

		"gold_metal":
			mat.albedo_texture = _make_brushed_metal_texture(Color(0.96, 0.76, 0.28))
			mat.metallic = 0.95
			mat.roughness = 0.16
			mat.emission_enabled = true
			mat.emission = Color(0.6, 0.38, 0.05)
			mat.emission_energy_multiplier = 0.28

		"gold_coin":
			mat.albedo_color = Color(1.0, 0.84, 0.24)
			mat.metallic = 0.95
			mat.roughness = 0.15
			mat.emission_enabled = true
			mat.emission = Color(0.95, 0.65, 0.10)
			mat.emission_energy_multiplier = 0.55

		"bronze_dark":
			mat.albedo_texture = _make_brushed_metal_texture(Color(0.32, 0.24, 0.17))
			mat.metallic = 0.82
			mat.roughness = 0.34

		"armor_dark":
			mat.albedo_texture = _make_brushed_metal_texture(Color(0.14, 0.16, 0.24))
			mat.metallic = 0.78
			mat.roughness = 0.24
			mat.rim_enabled = true
			mat.rim = 0.35
			mat.rim_tint = 0.4

		"armor_titanium":
			mat.albedo_texture = _make_brushed_metal_texture(Color(0.55, 0.60, 0.70))
			mat.metallic = 0.88
			mat.roughness = 0.22

		"cape_gold":
			mat.albedo_color = Color(0.92, 0.68, 0.18)
			mat.metallic = 0.45
			mat.roughness = 0.35
			mat.emission_enabled = true
			mat.emission = Color(0.75, 0.45, 0.06)
			mat.emission_energy_multiplier = 0.45
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED

		"visor_cyan":
			mat.albedo_color = Color(0.25, 0.98, 1.0)
			mat.metallic = 0.2
			mat.roughness = 0.1
			mat.emission_enabled = true
			mat.emission = Color(0.05, 0.94, 1.0)
			mat.emission_energy_multiplier = 4.2

		"cyan_rail":
			mat.albedo_color = Color(0.12, 0.88, 1.0)
			mat.metallic = 0.4
			mat.roughness = 0.2
			mat.emission_enabled = true
			mat.emission = Color(0.08, 0.85, 1.0)
			mat.emission_energy_multiplier = 2.8

		"fire_core":
			mat.albedo_color = Color(1.0, 0.62, 0.12)
			mat.roughness = 0.2
			mat.emission_enabled = true
			mat.emission = Color(1.0, 0.48, 0.08)
			mat.emission_energy_multiplier = 4.5

		"fire_tip":
			mat.albedo_color = Color(1.0, 0.90, 0.35)
			mat.emission_enabled = true
			mat.emission = Color(1.0, 0.75, 0.18)
			mat.emission_energy_multiplier = 3.8

		"drone_eye":
			mat.albedo_color = Color(1.0, 0.15, 0.18)
			mat.emission_enabled = true
			mat.emission = Color(1.0, 0.12, 0.15)
			mat.emission_energy_multiplier = 5.0

		"drone_shell":
			mat.albedo_texture = _make_brushed_metal_texture(Color(0.20, 0.18, 0.24))
			mat.metallic = 0.88
			mat.roughness = 0.22

		"ruin_stone":
			mat.albedo_texture = _make_brushed_metal_texture(Color(0.22, 0.19, 0.26))
			mat.metallic = 0.15
			mat.roughness = 0.78

		"shield_shell":
			mat.albedo_color = Color(0.15, 0.92, 1.0, 0.26)
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.roughness = 0.05
			mat.metallic = 0.3
			mat.emission_enabled = true
			mat.emission = Color(0.10, 0.88, 1.0)
			mat.emission_energy_multiplier = 2.0
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED

		"magnet_red":
			mat.albedo_color = Color(0.95, 0.22, 0.25)
			mat.metallic = 0.75
			mat.roughness = 0.25
			mat.emission_enabled = true
			mat.emission = Color(0.95, 0.2, 0.2)
			mat.emission_energy_multiplier = 1.6

		"spark_gold":
			mat.albedo_color = Color(1.0, 0.85, 0.28)
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.emission_enabled = true
			mat.emission = Color(1.0, 0.82, 0.22)
			mat.emission_energy_multiplier = 3.5

		"spark_cyan":
			mat.albedo_color = Color(0.25, 0.95, 1.0)
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.emission_enabled = true
			mat.emission = Color(0.15, 0.92, 1.0)
			mat.emission_energy_multiplier = 3.0

		"spark_fire":
			mat.albedo_color = Color(1.0, 0.42, 0.12)
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.emission_enabled = true
			mat.emission = Color(1.0, 0.36, 0.08)
			mat.emission_energy_multiplier = 3.2

		_:
			mat.albedo_color = Color(0.8, 0.8, 0.85)
			mat.roughness = 0.4

	_cache[key] = mat
	return mat


static func _height_to_normal(height_img: Image, strength: float) -> Image:
	var w := height_img.get_width()
	var h := height_img.get_height()
	var nimg := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		for x in range(w):
			var hl := height_img.get_pixel((x - 1 + w) % w, y).r
			var hr := height_img.get_pixel((x + 1) % w, y).r
			var hu := height_img.get_pixel(x, (y - 1 + h) % h).r
			var hd := height_img.get_pixel(x, (y + 1) % h).r
			var dx := (hl - hr) * strength
			var dy := (hu - hd) * strength
			var n := Vector3(dx, dy, 1.0).normalized()
			nimg.set_pixel(x, y, Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, n.z * 0.5 + 0.5, 1.0))
	nimg.generate_mipmaps()
	return nimg