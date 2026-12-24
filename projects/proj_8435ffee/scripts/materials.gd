extends RefCounted
class_name HaveliMaterials

static func make(color: Color, roughness: float = 0.92, metallic: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	return m

static func stone() -> StandardMaterial3D:
	var m := make(Color(0.19, 0.17, 0.15))
	var noise := FastNoiseLite.new()
	noise.frequency = 0.075
	noise.fractal_octaves = 3
	var tex := NoiseTexture2D.new()
	tex.noise = noise
	tex.width = 128
	tex.height = 128
	tex.seamless = true
	m.albedo_texture = tex
	m.normal_enabled = true
	m.normal_scale = 0.35
	return m

static func wood() -> StandardMaterial3D:
	var m := make(Color(0.20, 0.105, 0.045))
	var noise := FastNoiseLite.new()
	noise.frequency = 0.035
	noise.fractal_octaves = 2
	var tex := NoiseTexture2D.new()
	tex.noise = noise
	tex.width = 128
	tex.height = 128
	tex.seamless = true
	m.albedo_texture = tex
	return m
