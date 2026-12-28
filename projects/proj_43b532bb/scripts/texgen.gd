extends RefCounted

const S := 256

static func _n(x: int, y: int, s: int) -> float:
	var h := (x * 374761393 + y * 668265263 + s * 2147483647) & 0x7fffffff
	h = (h ^ (h >> 13)) * 1274126177
	h = h ^ (h >> 16)
	return float(h & 0xffff) / 65535.0

static func _f(u: float, v: float, s: int) -> float:
	var t := 0.0
	var a := 0.5
	var fq := 4.0
	for _i in 4:
		t += _n(int(u * fq * S) % S, int(v * fq * S) % S, s + int(fq)) * a
		a *= 0.5
		fq *= 2.0
	return t

static func _pair(albedo_fn: Callable, rough_fn: Callable) -> Dictionary:
	var i := Image.create(S, S, false, Image.FORMAT_RGB8)
	var r := Image.create(S, S, false, Image.FORMAT_RGB8)
	for y in S:
		for x in S:
			i.set_pixel(x, y, albedo_fn.call(x, y))
			r.set_pixel(x, y, Color(rough_fn.call(x, y), 0, 0))
	return {"a": ImageTexture.create_from_image(i), "r": ImageTexture.create_from_image(r)}

static func tiles() -> Dictionary:
	return _pair(
		func(x, y):
			if (x % 64) < 4 or (y % 64) < 4: return Color(0.18, 0.17, 0.16)
			var c := 0.30 + _f(float(x) / S, float(y) / S, 11) * 0.14
			var ch := 1.12 if ((x / 64) + (y / 64)) % 2 == 0 else 0.84
			return Color(c * ch * 1.1, c * ch * 0.88, c * ch * 0.62),
		func(x, y):
			if (x % 64) < 4 or (y % 64) < 4: return 0.96
			return 0.12 + _f(float(x) / S, float(y) / S, 11) * 0.1)

static func plaster() -> Dictionary:
	return _pair(
		func(x, y):
			var n := _f(float(x) / S, float(y) / S, 21)
			var c := 0.58 + n * 0.18
			if _f(float(x) / S, float(y) / S, 26) < 0.11: c *= 0.55
			if _f(float(x) / S, float(y) / S, 62) < 0.18: c *= 0.86
			return Color(c, c * 0.95, c * 0.88),
		func(_x, _y): return 0.88)

static func wood() -> Dictionary:
	return _pair(
		func(x, y):
			var g := sin(float(x) * 0.19 + _f(float(x) / S, float(y) / S, 33) * 11.0) * 0.5 + 0.5
			var c := 0.18 + g * 0.16
			return Color(c * 1.3, c * 0.78, c * 0.44),
		func(x, _y): return 0.5 + abs(sin(float(x) * 0.19)) * 0.25)

static func cloth(base: Color) -> Dictionary:
	return _pair(
		func(x, y):
			var n := _f(float(x) / S, float(y) / S, 44)
			var w := 1.0 + sin(float(y) * 0.9) * 0.05
			return Color(base.r * w, base.g * w, base.b * w).darkened(n * 0.18),
		func(_x, _y): return 0.95)

static func mat(kind: String, uv := 4.0) -> StandardMaterial3D:
	var d: Dictionary
	match kind:
		"tiles": d = tiles()
		"plaster": d = plaster()
		"wood": d = wood()
		"sheet": d = cloth(Color(0.78, 0.74, 0.68))
		"blanket": d = cloth(Color(0.42, 0.10, 0.14))
		"curtain": d = cloth(Color(0.16, 0.12, 0.20))
		_: d = cloth(Color(0.3, 0.3, 0.3))
	var m := StandardMaterial3D.new()
	m.albedo_texture = d["a"]
	m.roughness_texture = d["r"]
	m.uv1_scale = Vector3(uv, uv, 1)
	m.uv1_triplanar = true
	return m