extends RefCounted
class_name HaveliMaterials

static func make(color: Color, roughness: float = 0.92, metallic: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return m

static func _noise_texture(frequency: float, octaves: int = 4, normal_map: bool = false) -> NoiseTexture2D:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = frequency
	noise.fractal_octaves = octaves
	noise.fractal_gain = 0.52
	noise.fractal_lacunarity = 2.0
	var tex := NoiseTexture2D.new()
	tex.noise = noise
	tex.width = 256
	tex.height = 256
	tex.seamless = true
	tex.as_normal_map = normal_map
	if normal_map:
		tex.bump_strength = 3.0
	return tex

static func _textured(color: Color, frequency: float, roughness: float = 0.94) -> StandardMaterial3D:
	var m := make(color, roughness)
	m.albedo_texture = _noise_texture(frequency, 4, false)
	m.normal_enabled = true
	m.normal_texture = _noise_texture(frequency * 1.35, 3, true)
	m.normal_scale = 0.32
	m.uv1_scale = Vector3(3.0, 3.0, 3.0)
	return m

static func stone() -> StandardMaterial3D:
	return _textured(Color(0.48, 0.43, 0.37), 0.055, 0.96)

static func wood() -> StandardMaterial3D:
	var m := _textured(Color(0.43, 0.22, 0.095), 0.025, 0.84)
	m.uv1_scale = Vector3(1.5, 5.0, 1.5)
	return m

static func floor() -> StandardMaterial3D:
	var m := _textured(Color(0.31, 0.24, 0.17), 0.085, 0.98)
	m.uv1_scale = Vector3(7.0, 1.0, 7.0)
	return m
