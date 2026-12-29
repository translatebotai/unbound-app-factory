extends RefCounted

const S := 256

static func _n(x: int, y: int, s: int) -> float:
	var h: int = (x * 374761393 + y * 668265263 + s * 2147483647) & 0x7fffffff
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

static func tiles() -> Dictionary:
	var i := Image.create(S, S, false, Image.FORMAT_RGB8)
	var r := Image.create(S, S, false, Image.FORMAT_RGB8)
	for y in S:
		for x in S:
			var n: float = _f(float(x) / S, float(y) / S, 11)
			if (x % 64) < 4 or (y % 64) < 4:
				i.set_pixel(x, y, Color(0.18, 0.17, 0.16))
				r.set_pixel(x, y, Color(0.96, 0, 0))
			else:
				var c: float = 0.30 + n * 0.14
				var ch := 1.12
				if (int(x / 64.0) + int(y / 64.0)) % 2 != 0:
					ch = 0.84
				i.set_pixel(x, y, Color(c * ch * 1.1, c * ch * 0.88, c * ch * 0.62))
				r.set_pixel(x, y, Color(0.12 + n * 0.1, 0, 0))
	return {"a": ImageTexture.create_from_image(i), "r": ImageTexture.create_from_image(r)}

static func plaster() -> Dictionary:
	var i := Image.create(S, S, false, Image.FORMAT_RGB8)
	var r := Image.create(S, S, false, Image.FORMAT_RGB8)
	for y in S:
		for x in S:
			var c: float = 0.58 + _f(float(x) / S, float(y) / S, 21) * 0.18
			if _f(float(x) / S, float(y) / S, 26) < 0.11:
				c *= 0.55
			if _f(float(x) / S, float(y) / S, 62) < 0.18:
				c *= 0.86
			i.set_pixel(x, y, Color(c, c * 0.95, c * 0.88))
			r.set_pixel(x, y, Color(0.88, 0, 0))
	return {"a": ImageTexture.create_from_image(i), "r": ImageTexture.create_from_image(r)}

static func wood() -> Dictionary:
	var i := Image.create(S, S, false, Image.FORMAT_RGB8)
	var r := Image.create(S, S, false, Image.FORMAT_RGB8)
	for y in S:
		for x in S:
			var g: float = sin(float(x) * 0.19 + _f(float(x) / S, float(y) / S, 33) * 11.0) * 0.5 + 0.5
			var c: float = 0.18 + g * 0.16
			i.set_pixel(x, y, Color(c * 1.3, c * 0.78, c * 0.44))
			r.set_pixel(x, y, Color(0.5 + g * 0.25, 0, 0))
	return {"a": ImageTexture.create_from_image(i), "r": ImageTexture.create_from_image(r)}

static func cloth(base: Color, s: int) -> Dictionary:
	var i := Image.create(S, S, false, Image.FORMAT_RGB8)
	var r := Image.create(S, S, false, Image.FORMAT_RGB8)
	for y in S:
		for x in S:
			var n: float = _f(float(x) / S, float(y) / S, s)
			var w: float = 1.0 + sin(float(y) * 0.9) * 0.05
			i.set_pixel(x, y, Color(base.r * w, base.g * w, base.b * w).darkened(n * 0.18))
			r.set_pixel(x, y, Color(0.95, 0, 0))
	return {"a": ImageTexture.create_from_image(i), "r": ImageTexture.create_from_image(r)}

static func mat(kind: String, uv := 4.0) -> StandardMaterial3D:
	var d: Dictionary
	match kind:
		"tiles":
			d = tiles()
		"plaster":
			d = plaster()
		"wood":
			d = wood()
		"sheet":
			d = cloth(Color(0.78, 0.74, 0.68), 44)
		"blanket":
			d = cloth(Color(0.42, 0.10, 0.14), 55)
		"curtain":
			d = cloth(Color(0.16, 0.12, 0.20), 66)
		_:
			d = cloth(Color(0.3, 0.3, 0.3), 77)
	var m := StandardMaterial3D.new()
	m.albedo_texture = d["a"]
	m.roughness_texture = d["r"]
	m.uv1_scale = Vector3(uv, uv, 1)
	m.uv1_triplanar = true
	return m

static func skin(base: Color) -> Dictionary:
	var i := Image.create(S, S, false, Image.FORMAT_RGB8)
	var r := Image.create(S, S, false, Image.FORMAT_RGB8)
	for y in S:
		for x in S:
			var n: float = _f(float(x) / S, float(y) / S, 7)
			var m: float = _f(float(x) / S, float(y) / S, 19)
			var c: Color = base.darkened(n * 0.10).lightened(m * 0.07)
			i.set_pixel(x, y, c)
			r.set_pixel(x, y, Color(0.34 + n * 0.18, 0, 0))
	return {"a": ImageTexture.create_from_image(i), "r": ImageTexture.create_from_image(r)}

static func skin_veined(base: Color) -> Dictionary:
	var d: Dictionary = skin(base)
	var i := Image.create(S, S, false, Image.FORMAT_RGB8)
	i.blit_rect(d["a"].get_image(), Rect2i(0, 0, S, S), Vector2i.ZERO)
	var vein := Color(0.62, 0.44, 0.50)
	for v in 9:
		var px: float = float(v) * 28.0 + 6.0
		var py := 10.0
		for step in 200:
			py += 1.0
			px += sin(py * 0.11 + float(v)) * 0.9
			if px > 2.0 and px < 254.0 and py < 255.0:
				var a: float = 0.35 + sin(py * 0.3) * 0.2
				i.set_pixel(int(px), int(py), vein.lerp(base, a))
				if py > 90.0 and py < 200.0 and step % 40 == 0:
					i.set_pixel(int(px) + 1, int(py), vein.lerp(base, 0.55))
	return {"a": ImageTexture.create_from_image(i), "r": d["r"]}