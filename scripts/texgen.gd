class_name TexGen
extends RefCounted
## Procedurally painted 64-128px pixel textures (albedo only; PS1-era filterless look).
## Direct port of the WebGL build's textures.js so both versions share one art direction.

static func _hex(h: int) -> Color:
	return Color(float((h >> 16) & 255) / 255.0, float((h >> 8) & 255) / 255.0, float(h & 255) / 255.0, 1.0)


static func _rgba(r: float, g: float, b: float, a: float) -> Color:
	return Color(r / 255.0, g / 255.0, b / 255.0, a)


static func _mix(a: Color, b: Color, t: float) -> Color:
	return Color(lerpf(a.r, b.r, t), lerpf(a.g, b.g, t), lerpf(a.b, b.b, t), lerpf(a.a, b.a, t))


static func _mul(c: Color, f: float) -> Color:
	return Color(clampf(c.r * f, 0.0, 1.0), clampf(c.g * f, 0.0, 1.0), clampf(c.b * f, 0.0, 1.0), c.a)


static func _clamp01(v: float) -> float:
	return clampf(v, 0.0, 1.0)


static func _pixels(w: int, h: int, fn: Callable) -> ImageTexture:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		for x in range(w):
			var p: Color = fn.call(x, y)
			img.set_pixel(x, y, Color(_clamp01(p.r), _clamp01(p.g), _clamp01(p.b), _clamp01(p.a)))
	return ImageTexture.create_from_image(img)


static func _over(base: Color, src: Color) -> Color:
	var sa: float = src.a
	if sa <= 0.0:
		return base
	var da: float = base.a
	var oa: float = sa + da * (1.0 - sa)
	if oa <= 0.00001:
		return Color(0, 0, 0, 0)
	var r: float = (src.r * sa + base.r * da * (1.0 - sa)) / oa
	var g: float = (src.g * sa + base.g * da * (1.0 - sa)) / oa
	var b: float = (src.b * sa + base.b * da * (1.0 - sa)) / oa
	return Color(r, g, b, oa)


static func _blank(w: int, h: int) -> Image:
	return Image.create(w, h, false, Image.FORMAT_RGBA8)


static func _blend(img: Image, x: int, y: int, col: Color) -> void:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return
	img.set_pixel(x, y, _over(img.get_pixel(x, y), col))


static func _fill_rect(img: Image, x0: int, y0: int, w: int, h: int, col: Color) -> void:
	for y in range(y0, y0 + h):
		for x in range(x0, x0 + w):
			_blend(img, x, y, col)


static func _in_poly(px: float, py: float, pts: Array) -> bool:
	var inside := false
	var n: int = pts.size()
	var j: int = n - 1
	for i in range(n):
		var xi: float = pts[i][0]
		var yi: float = pts[i][1]
		var xj: float = pts[j][0]
		var yj: float = pts[j][1]
		if ((yi > py) != (yj > py)) and (px < (xj - xi) * (py - yi) / (yj - yi) + xi):
			inside = not inside
		j = i
	return inside


static func _fill_poly(img: Image, pts: Array, col: Color) -> void:
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			if _in_poly(float(x) + 0.5, float(y) + 0.5, pts):
				_blend(img, x, y, col)


static func _fill_ellipse(img: Image, cx: float, cy: float, rx: float, ry: float, col: Color, top_only: bool = false) -> void:
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			var px: float = float(x) + 0.5
			var py: float = float(y) + 0.5
			if top_only and py > cy:
				continue
			var a: float = (px - cx) / rx
			var b: float = (py - cy) / ry
			if a * a + b * b <= 1.0:
				_blend(img, x, y, col)


static func _line(img: Image, x0: float, y0: float, x1: float, y1: float, col: Color) -> void:
	var dx: float = x1 - x0
	var dy: float = y1 - y0
	var steps: int = maxi(1, int(ceil(maxf(absf(dx), absf(dy)) * 1.5)))
	for i in range(steps + 1):
		var t: float = float(i) / float(steps)
		var x: int = int(round(lerpf(x0, x1, t)))
		var y: int = int(round(lerpf(y0, y1, t)))
		_blend(img, x, y, col)


# --- wall surfaces ---------------------------------------------------------

static func wallpaper(x: int, y: int) -> Color:
	var base := _hex(0x6c6f58)
	var stripe := _hex(0x585c47)
	var gold := _hex(0x9a8f5c)
	var motif := _hex(0x8b845c)
	var seam := _hex(0x3a3c2e)
	var grime := _hex(0x4a4634)
	var stain := _hex(0x4f4530)
	var peel := _hex(0x8f8878)
	var peel_edge := _hex(0x4a473d)
	var sx: int = x % 32
	var c: Color = base
	if sx < 12:
		c = stripe
	if sx == 14 or sx == 27:
		c = _mix(c, gold, 0.55)
	var mx: int = (x + 16) % 32 - 16
	var my: int = (y + 16) % 32 - 16
	var dia: int = absi(mx) + absi(my)
	if dia == 3 or dia == 4:
		c = _mix(c, motif, 0.6)
	if dia == 0:
		c = _mix(c, motif, 0.75)
	var n: float = NoiseX.fbm2(x * 0.07, y * 0.07, 2, 5)
	c = _mul(c, 0.84 + n * 0.34)
	if x % 64 == 0:
		c = _mix(c, seam, 0.85)
	if x % 64 == 1:
		c = _mul(c, 0.84)
	if x > 84 and x < 104:
		c = _mix(c, stain, 0.22 * (0.5 + 0.5 * sin(y * 0.12)))
	var low: float = _clamp01(float(y - 88) / 40.0)
	c = _mix(c, grime, low * 0.5)
	var patches := [[24, 30, 13.0], [100, 74, 10.0]]
	for p in patches:
		var dx: float = float(x - p[0])
		var dy: float = float(y - p[1]) * 1.25
		var d: float = sqrt(dx * dx + dy * dy) + NoiseX.vnoise(x * 0.4, y * 0.4, 31) * 4.4
		if d < float(p[2]):
			c = _mul(peel, 0.86 + NoiseX.vnoise(x * 0.8, y * 0.8, 55) * 0.22)
			if d > float(p[2]) - 1.6:
				c = peel_edge
	return c


static func plaster(x: int, y: int) -> Color:
	var base := _hex(0x7b7767)
	var dark := _hex(0x4c4940)
	var hole := _hex(0x27251f)
	var stain := _hex(0x5f5642)
	var c: Color = base
	var n: float = NoiseX.fbm2(x * 0.08, y * 0.08, 2, 3)
	c = _mul(c, 0.84 + n * 0.32)
	c = _mul(c, 0.93 + NoiseX.hash2(x, y, 21) * 0.14)
	var s: float = NoiseX.fbm2(x * 0.045 + 9, y * 0.045 + 2, 2, 17)
	if s > 0.63:
		c = _mix(c, stain, _clamp01((s - 0.63) / 0.2) * 0.5)
	var cr: float = absf(NoiseX.vnoise(x * 0.1 + 7, y * 0.045 + 2, 44) - 0.5)
	if cr < 0.007:
		c = _mix(c, hole, 0.7)
	var low: float = _clamp01(float(y - 46) / 18.0)
	c = _mix(c, dark, low * 0.45)
	return c


static func wainscot(x: int, y: int) -> Color:
	var wood := _hex(0x5c4028)
	var dark := _hex(0x2a1c10)
	var light := _hex(0x7d5836)
	var grime := _hex(0x1c1811)
	var plank: int = int(floor(float(x) / 32.0))
	var px: int = x % 32
	var c: Color = _mul(wood, 0.85 + NoiseX.hash2(plank, 3, 7) * 0.35)
	var grain: float = NoiseX.fbm2(x * 0.42 + plank * 13, y * 0.035, 3, 11)
	c = _mul(c, 0.72 + grain * 0.62)
	if grain > 0.64:
		c = _mix(c, light, 0.35)
	if px == 0 or px == 1:
		c = dark
	if px == 2:
		c = _mul(c, 1.25)
	if px == 16 and (y == 6 or y == 120):
		c = _hex(0x8a8578)
	var sc: float = NoiseX.vnoise(x * 0.5, y * 0.08, 9)
	if sc > 0.86:
		c = _mul(c, 0.65)
	var low: float = _clamp01(float(y - 92) / 36.0)
	c = _mix(c, grime, low * 0.55)
	if y < 5:
		c = _mix(c, dark, 0.55)
	return c


static func tile_wall(x: int, y: int) -> Color:
	var light := _hex(0xb4b3a0)
	var dark := _hex(0x2a2c28)
	var missing := _hex(0x2e2c27)
	var mold := _hex(0x3d4a2a)
	var ts: int = 32
	var tx: int = int(floor(float(x) / float(ts)))
	var ty: int = int(floor(float(y) / float(ts)))
	var rx: int = x % ts
	var ry: int = y % ts
	if rx < 2 or ry < 2:
		var m: float = NoiseX.fbm2(x * 0.15, y * 0.15, 2, 3)
		return _mul(dark, 0.8 + m * 0.5)
	if NoiseX.hash2(tx, ty, 91) > 0.9:
		return _mul(missing, 0.7 + NoiseX.vnoise(x * 0.4, y * 0.4, 4) * 0.7)
	var c: Color = _mul(light, 0.78 + NoiseX.hash2(tx, ty, 5) * 0.28)
	var n: float = NoiseX.fbm2(x * 0.08, y * 0.08, 3, 13)
	c = _mul(c, 0.7 + n * 0.5)
	if NoiseX.hash2(tx, ty, 33) > 0.72:
		var cr: float = absf(NoiseX.vnoise(x * 0.25 + ty * 7, y * 0.25 + tx * 3, 23) - 0.5)
		if cr < 0.035:
			c = _mul(c, 0.4)
	var edge: int = mini(mini(rx, ry), mini(ts - rx, ts - ry))
	if edge < 6 and NoiseX.vnoise(x * 0.3, y * 0.3, 41) > 0.5 - (6 - edge) * 0.06:
		c = _mix(c, mold, 0.55)
	var s: float = NoiseX.fbm2(x * 0.04 + 3, y * 0.04 + 8, 2, 71)
	if s > 0.6:
		c = _mix(c, _hex(0x7d6d43), _clamp01((s - 0.6) / 0.16) * 0.5)
	if y > 104:
		c = _mul(c, 0.65)
	return c


# --- floors / ceiling ------------------------------------------------------

static func tile_floor(x: int, y: int) -> Color:
	var light := _hex(0x8b8a7d)
	var dark := _hex(0x252824)
	var dirt := _hex(0x14140f)
	var ts: int = 32
	var tx: int = int(floor(float(x) / float(ts)))
	var ty: int = int(floor(float(y) / float(ts)))
	var rx: int = x % ts
	var ry: int = y % ts
	var checker: bool = (tx + ty) % 2 == 0
	var c: Color = light if checker else dark
	if rx < 1 or ry < 1:
		c = _mul(c, 0.55)
	var n: float = NoiseX.fbm2(x * 0.06, y * 0.06, 3, 19)
	c = _mul(c, 0.62 + n * 0.62)
	var sc: float = NoiseX.vnoise(x * 0.35, y * 0.09, 12)
	if sc > 0.82:
		c = _mul(c, 0.62)
	var cr: float = absf(NoiseX.vnoise(x * 0.16 + 4, y * 0.16 + 9, 29) - 0.5)
	if cr < 0.012:
		c = _mul(c, 0.55)
	var g: float = NoiseX.fbm2(x * 0.035 + 20, y * 0.035 + 5, 3, 61)
	if g > 0.58:
		c = _mix(c, dirt, _clamp01((g - 0.58) / 0.2) * 0.55)
	return c


static func wood_floor(x: int, y: int) -> Color:
	var base := _hex(0x4b3623)
	var dark := _hex(0x120c07)
	var light := _hex(0x74522f)
	var dirt := _hex(0x17130d)
	var row: int = int(floor(float(y) / 16.0))
	var ry: int = y % 16
	var off: int = int(floor(NoiseX.hash2(row, 1, 3) * 128))
	var jx: int = (x + off) % 128
	var col_i: int = int(floor(float(x + off) / 128.0))
	var c: Color = _mul(base, 0.8 + NoiseX.hash2(row, col_i, 7) * 0.42)
	var grain: float = NoiseX.fbm2(x * 0.045, (y + row * 11) * 0.55, 3, 17)
	c = _mul(c, 0.7 + grain * 0.66)
	if grain > 0.63:
		c = _mix(c, light, 0.32)
	if ry < 1:
		c = dark
	if jx < 1:
		c = dark
	if ry == 1:
		c = _mul(c, 1.25)
	var sc: float = NoiseX.vnoise(x * 0.12, y * 0.6, 33)
	if sc > 0.88:
		c = _mix(c, light, 0.35)
	var g: float = NoiseX.fbm2(x * 0.04 + 7, y * 0.04 + 3, 2, 77)
	if g > 0.62:
		c = _mix(c, dirt, _clamp01((g - 0.62) / 0.18) * 0.55)
	return c


static func concrete(x: int, y: int) -> Color:
	var base := _hex(0x61636b)
	var crack := _hex(0x16171a)
	var stain := _hex(0x3c3e38)
	var c: Color = _mul(base, 0.74 + NoiseX.fbm2(x * 0.06, y * 0.06, 3, 7) * 0.5)
	c = _mul(c, 0.88 + NoiseX.hash2(x, y, 13) * 0.24)
	var sp: float = NoiseX.vnoise(x * 0.7, y * 0.7, 3)
	if sp > 0.88:
		c = _mul(c, 0.78)
	if sp < 0.07:
		c = _mul(c, 1.18)
	var s: float = NoiseX.fbm2(x * 0.035 + 14, y * 0.035 + 2, 2, 21)
	if s > 0.6:
		c = _mix(c, stain, _clamp01((s - 0.6) / 0.2) * 0.55)
	var cr: float = absf(NoiseX.vnoise(x * 0.09 + 3, y * 0.05 + 11, 51) - 0.5)
	if cr < 0.011 and y > 20 and y < 112:
		c = _mix(c, crack, 0.8)
	return c


static func ceiling(x: int, y: int) -> Color:
	var tile := _hex(0x6b6a5b)
	var grid := _hex(0x1a1a15)
	var ring := _hex(0x5c4a24)
	var rx: int = x % 64
	var ry: int = y % 64
	var tx: int = int(floor(float(x) / 64.0))
	var ty: int = int(floor(float(y) / 64.0))
	if rx < 2 or ry < 2:
		return _mul(grid, 0.9 + NoiseX.vnoise(x * 0.3, y * 0.3, 1) * 0.4)
	var c: Color = _mul(tile, 0.8 + NoiseX.hash2(tx, ty, 15) * 0.3)
	var pin: float = NoiseX.vnoise(x * 0.55, y * 0.55, 6)
	c = _mul(c, 0.75 + pin * 0.42)
	var ddx: float = float(x - (tx * 64 + 32))
	var ddy: float = float(y - (ty * 64 + 32))
	var d: float = sqrt(ddx * ddx + ddy * ddy)
	var rr: float = 12.0 + NoiseX.hash2(tx, ty, 44) * 16.0
	if NoiseX.hash2(tx, ty, 51) > 0.4 and absf(d - rr) < 2.2:
		c = _mix(c, ring, 0.6)
	if d < rr - 4.0 and NoiseX.hash2(tx, ty, 61) > 0.55:
		c = _mul(c, 0.82)
	if NoiseX.vnoise(x * 0.35 + 9, y * 0.35 + 4, 17) > 0.84:
		c = _mix(c, _hex(0x2d3323), 0.6)
	return c


# --- props / materials -----------------------------------------------------

static func metal(x: int, y: int) -> Color:
	var base := _hex(0x4b5a5c)
	var rust := _hex(0x6e4526)
	var dark := _hex(0x1f2628)
	var c: Color = _mul(base, 0.74 + NoiseX.fbm2(x * 0.09, y * 0.09, 3, 5) * 0.5)
	if (x % 9) < 1:
		c = _mul(c, 0.82)
	if (x == 4 or x == 59) and y % 8 == 3:
		c = _hex(0x8b9694)
	if (y == 4 or y == 59) and x % 8 == 3:
		c = _hex(0x8b9694)
	var r: float = NoiseX.fbm2(x * 0.1 + 4, y * 0.1 + 9, 3, 33)
	if r > 0.6:
		c = _mix(c, rust, _clamp01((r - 0.6) / 0.2) * 0.8)
	var sc: float = NoiseX.vnoise(x * 0.5, y * 0.08, 23)
	if sc > 0.86:
		c = _mix(c, dark, 0.6)
	if x < 2 or y < 2 or x > 61 or y > 61:
		c = _mix(c, dark, 0.55)
	return c


static func metal_rust(x: int, y: int) -> Color:
	var rust := _hex(0x6b3d22)
	var dark := _hex(0x2a1b12)
	var orange := _hex(0x9a5a26)
	var n: float = NoiseX.fbm2(x * 0.11, y * 0.11, 4, 99)
	var c: Color = _mix(dark, rust, _clamp01(n * 1.5))
	if n > 0.62:
		c = _mix(c, orange, _clamp01((n - 0.62) / 0.2) * 0.8)
	if NoiseX.vnoise(x * 0.6, y * 0.6, 4) > 0.8:
		c = _mul(c, 0.6)
	return c


static func door_green(x: int, y: int) -> Color:
	var base := _hex(0x2e4a42)
	var dark := _hex(0x15241f)
	var light := _hex(0x42645a)
	var c: Color = _mul(base, 0.78 + NoiseX.fbm2(x * 0.07, y * 0.07, 3, 13) * 0.45)
	if (x % 7) < 1:
		c = _mul(c, 0.92)
	var panel: bool = (x >= 8 and x <= 55) and ((y >= 5 and y <= 29) or (y >= 34 and y <= 58))
	if panel:
		var edge: bool = (x == 8 or x == 55 or y == 5 or y == 29 or y == 34 or y == 58)
		if edge:
			c = dark
		else:
			c = _mix(c, light, 0.25)
	elif (x == 7 or x == 6 or y == 4 or y == 3 or y == 30 or y == 33) and x > 4 and x < 59:
		c = _mul(c, 0.92)
	if NoiseX.vnoise(x * 0.11, y * 0.75, 31) > 0.9:
		c = _mix(c, light, 0.5)
	var low: float = _clamp01(float(y - 44) / 20.0)
	c = _mix(c, dark, low * 0.55)
	if y >= 58 and y <= 62 and x > 3 and x < 60:
		c = _mix(_hex(0x555b55), dark, 0.35)
	return c


static func door_metal(x: int, y: int) -> Color:
	var base := _hex(0x50565b)
	var rust := _hex(0x74452a)
	var dark := _hex(0x1c1f22)
	var c: Color = _mul(base, 0.72 + NoiseX.fbm2(x * 0.08, y * 0.08, 3, 27) * 0.5)
	if y % 16 < 1:
		c = _mix(c, dark, 0.65)
	var r: float = NoiseX.fbm2(x * 0.09 + 8, y * 0.09 + 1, 3, 81)
	if r > 0.62:
		c = _mix(c, rust, _clamp01((r - 0.62) / 0.2) * 0.75)
	if x < 3 or x > 60 or y < 3 or y > 60:
		c = _mix(c, dark, 0.45)
	if (x == 5 or x == 58) and y % 7 == 2:
		c = _hex(0x9aa0a0)
	if y > 50:
		c = _mul(c, 0.82)
	return c


static func wood_dark(x: int, y: int) -> Color:
	var base := _hex(0x3c2a1c)
	var dark := _hex(0x160e08)
	var light := _hex(0x604428)
	var c: Color = _mul(base, 0.74 + NoiseX.fbm2(x * 0.35, y * 0.05, 3, 5) * 0.56)
	if NoiseX.fbm2(x * 0.35 + 4, y * 0.05, 2, 19) > 0.62:
		c = _mix(c, light, 0.35)
	if x % 32 == 0:
		c = dark
	if y % 32 == 0:
		c = _mix(c, dark, 0.6)
	return c


static func fabric(x: int, y: int) -> Color:
	var base := _hex(0x9d9a85)
	var stripe := _hex(0x4f5d6d)
	var stain := _hex(0x6d5a34)
	var red := _hex(0x4d1f1a)
	var c: Color = _mul(base, 0.76 + NoiseX.fbm2(x * 0.1, y * 0.1, 3, 9) * 0.46)
	if y % 12 == 2:
		c = _mix(c, stripe, 0.55)
	if y % 12 == 3:
		c = _mix(c, stripe, 0.3)
	var s: float = NoiseX.fbm2(x * 0.06 + 5, y * 0.06 + 2, 3, 23)
	if s > 0.55:
		c = _mix(c, stain, _clamp01((s - 0.55) / 0.2) * 0.65)
	if s > 0.7:
		c = _mix(c, red, 0.35)
	if (x + y) % 2 == 0:
		c = _mul(c, 0.94)
	return c


static func gown(x: int, y: int) -> Color:
	var base := _hex(0x8b897c)
	var dark := _hex(0x3c3d36)
	var blood := _hex(0x4a1a16)
	var c: Color = _mul(base, 0.7 + NoiseX.fbm2(x * 0.16, y * 0.05, 3, 7) * 0.55)
	var fold: float = sin(x * 0.55 + NoiseX.fbm2(x * 0.1, y * 0.05, 2, 3) * 4.0)
	c = _mul(c, 0.82 + fold * 0.14)
	var low: float = _clamp01(float(y - 30) / 34.0)
	c = _mix(c, dark, low * 0.6)
	var s: float = NoiseX.fbm2(x * 0.07 + 9, y * 0.07 + 4, 3, 51)
	if s > 0.6:
		c = _mix(c, blood, _clamp01((s - 0.6) / 0.2) * 0.55)
	return c


static func _eye(x: float, y: float, cx: float, cy: float, rx: float, ry: float) -> bool:
	var a: float = (x - cx) / rx
	var b: float = (y - cy) / ry
	return a * a + b * b < 1.0


static func face(x: int, y: int) -> Color:
	var skin := _hex(0xa9aa9d)
	var shade := _hex(0x6e7068)
	var black := _hex(0x07080a)
	var blood := _hex(0x5a1a15)
	var hair := _hex(0x0d0d0e)
	var c: Color = skin
	var n: float = NoiseX.fbm2(x * 0.08, y * 0.08, 3, 3)
	c = _mul(c, 0.78 + n * 0.38)
	var cheek_l: float = sqrt(pow((x - 16) * 0.8, 2) + pow((y - 40) * 0.55, 2))
	var cheek_r: float = sqrt(pow((x - 48) * 0.8, 2) + pow((y - 40) * 0.55, 2))
	if cheek_l < 9 or cheek_r < 9:
		c = _mix(c, shade, 0.55)
	if _eye(x, y, 20, 27, 6.5, 8.5) or _eye(x, y, 44, 27, 6.5, 8.5):
		c = black
		if _eye(x, y, 20, 28, 1.4, 1.4) or _eye(x, y, 44, 28, 1.4, 1.4):
			c = _hex(0xd8e8e0)
	elif _eye(x, y, 20, 27, 9, 11.5) or _eye(x, y, 44, 27, 9, 11.5):
		c = _mix(c, black, 0.55)
	if (x == 20 or x == 19 or x == 44 or x == 45) and y > 34 and y < 50:
		c = _mix(c, blood, 0.7)
	var mx: float = (x - 32) / 5.5
	var my: float = (y - 49) / 7.0
	var m: float = mx * mx + my * my
	if m < 1.0:
		c = black
	elif m < 1.5:
		c = _mix(c, shade, 0.7)
	if absi(x - 32) < 2 and y > 30 and y < 40:
		c = _mix(c, shade, 0.6)
	if y < 9 or ((x < 6 or x > 57) and y < 34) or (y < 14 and NoiseX.hash2(x, y, 4) > 0.3):
		c = hair
	return c


static func paper(x: int, y: int) -> Color:
	var base := _hex(0xc9c19f)
	var ink := _hex(0x26221c)
	var c: Color = _mul(base, 0.82 + NoiseX.fbm2(x * 0.06, y * 0.06, 3, 3) * 0.32)
	if x < 2 or y < 2 or x > 61 or y > 61:
		c = _mul(c, 0.7)
	if y > 10 and y < 58 and y % 5 == 0:
		c = _mix(c, _hex(0x8fa1ad), 0.35)
	if y > 10 and y < 58 and y % 5 != 0 and x > 5 and x < 58:
		var line: float = NoiseX.hash2(y >> 3, x >> 1, 77)
		if line > 0.56 and NoiseX.vnoise(x * 0.8, y, 5) > 0.4:
			c = _mix(c, ink, 0.7)
	var s: float = NoiseX.fbm2(x * 0.05 + 12, y * 0.05 + 4, 2, 19)
	if s > 0.62:
		c = _mix(c, _hex(0x7c6a40), 0.45)
	return c


static func cardboard(x: int, y: int) -> Color:
	var base := _hex(0x7a5b38)
	var dark := _hex(0x42301b)
	var c: Color = _mul(base, 0.76 + NoiseX.fbm2(x * 0.09, y * 0.09, 3, 7) * 0.5)
	if y > 4 and y < 11 and x > 26 and x < 38:
		c = _mix(c, _hex(0xa89468), 0.6)
	if x == 0 or y == 0 or x == 63 or y == 63:
		c = _mix(c, dark, 0.7)
	if NoiseX.vnoise(x * 0.3, y * 0.3, 11) > 0.85:
		c = _mix(c, dark, 0.5)
	return c


static func night_window(x: int, y: int) -> Color:
	var sky := _hex(0x0c1622)
	var moon := _hex(0x8fa7b8)
	var c: Color = _mul(sky, 0.7 + NoiseX.fbm2(x * 0.05, y * 0.05, 3, 3) * 0.6)
	var d: float = sqrt(pow(x - 46, 2) + pow(y - 16, 2))
	if d < 10:
		c = _mix(c, moon, (1.0 - d / 10.0) * 0.7)
	if x % 16 == 8 or y % 22 == 11:
		c = _mix(c, _hex(0x05070a), 0.8)
	return c


static func glow() -> ImageTexture:
	var col0 := Color(255.0 / 255.0, 248.0 / 255.0, 220.0 / 255.0, 0.95)
	var col1 := Color(255.0 / 255.0, 240.0 / 255.0, 190.0 / 255.0, 0.45)
	var col2 := Color(255.0 / 255.0, 230.0 / 255.0, 160.0 / 255.0, 0.0)
	var img := _blank(32, 32)
	for y in range(32):
		for x in range(32):
			var d: float = Vector2(x - 16, y - 16).length() / 16.0
			d = clampf(d, 0.0, 1.0)
			var c: Color
			if d < 0.35:
				c = col0.lerp(col1, d / 0.35)
			else:
				c = col1.lerp(col2, (d - 0.35) / 0.65)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


static func silhouette() -> ImageTexture:
	var img := _blank(64, 128)
	var pale := _rgba(184, 200, 194, 0.92)
	var dim := _rgba(128, 148, 142, 0.9)
	var hair_pts := [[21, 12], [43, 12], [46, 66], [40, 62], [38, 70], [32, 60], [26, 70], [24, 62], [18, 66]]
	_fill_poly(img, hair_pts, dim)
	var gown_pts := [[25, 33], [39, 33], [44, 70], [48, 124], [41, 120], [36, 126], [32, 120], [27, 126], [22, 120], [16, 124], [20, 70]]
	_fill_poly(img, gown_pts, pale)
	_fill_rect(img, 15, 37, 5, 62, pale)
	_fill_rect(img, 44, 37, 5, 62, pale)
	_fill_rect(img, 15, 98, 5, 10, dim)
	_fill_rect(img, 44, 98, 5, 10, dim)
	_fill_ellipse(img, 32, 21, 8.5, 11.5, pale)
	_fill_ellipse(img, 32, 16, 10, 7, dim, true)
	_fill_rect(img, 22, 14, 3, 22, dim)
	_fill_rect(img, 39, 14, 3, 22, dim)
	var dark := _rgba(10, 12, 14, 0.95)
	_fill_rect(img, 27, 19, 3, 4, dark)
	_fill_rect(img, 35, 19, 3, 4, dark)
	_fill_rect(img, 31, 27, 3, 4, dark)
	var blood := _rgba(120, 26, 20, 0.75)
	_fill_rect(img, 28, 23, 1, 16, blood)
	_fill_rect(img, 36, 23, 1, 20, blood)
	return ImageTexture.create_from_image(img)


const _FONT_5X7 := {
	"G": ["01110", "10001", "10000", "10111", "10001", "10001", "01110"],
	"E": ["11111", "10000", "10000", "11110", "10000", "10000", "11111"],
	"T": ["11111", "00100", "00100", "00100", "00100", "00100", "00100"],
	"O": ["01110", "10001", "10001", "10001", "10001", "10001", "01110"],
	"U": ["10001", "10001", "10001", "10001", "10001", "10001", "01110"],
	" ": ["00000", "00000", "00000", "00000", "00000", "00000", "00000"],
}


static func graffiti() -> ImageTexture:
	var rng := NoiseX.Rng.new(4321)
	var img := _blank(128, 64)
	var ink := _rgba(92, 14, 12, 0.92)
	var text := "GET OUT"
	var scale_px := 3
	var advance := 16
	var start_x := 8
	var top_y := 13
	for ci in range(text.length()):
		var ch: String = text[ci]
		var glyph: Array = _FONT_5X7.get(ch, _FONT_5X7[" "])
		var gx: int = start_x + ci * advance
		for gy in range(7):
			var row_str: String = glyph[gy]
			for gxi in range(5):
				if row_str[gxi] == "1":
					# ragged spray-paint edge: skip an occasional corner pixel deterministically
					var edge_skip: bool = (gy == 0 or gy == 6) and (gxi == 0 or gxi == 4) and NoiseX.hash2(ci * 31 + gxi, gy, 77) > 0.45
					if edge_skip:
						continue
					_fill_rect(img, gx + gxi * scale_px, top_y + gy * scale_px, scale_px, scale_px, ink)
	# drips
	var drip_col := _rgba(70, 10, 8, 0.85)
	for i in range(16):
		var dx: int = int(10 + rng.next() * 108.0)
		var dl: int = int(4 + rng.next() * 16.0)
		var dy: int = int(38 + rng.next() * 4.0)
		_fill_rect(img, dx, dy, 2, dl, drip_col)
	# handprints
	for h in range(3):
		var hx: int = int(8 + rng.next() * 104.0)
		var hy: int = int(6 + rng.next() * 14.0)
		var hp := _rgba(84, 16, 12, 0.72)
		_fill_rect(img, hx, hy + 5, 11, 12, hp)
		for f in range(4):
			_fill_rect(img, hx + f * 3, hy, 2, 7, hp)
	return ImageTexture.create_from_image(img)


static func scribble() -> ImageTexture:
	var rng := NoiseX.Rng.new(999)
	var img := _blank(64, 64)
	var col := _rgba(30, 26, 20, 0.85)
	for g in range(4):
		var bx: float = 4.0 + g * 15.0
		for i in range(4):
			var x: float = bx + i * 3.0 + rng.next() * 0.5
			var y0: float = 10.0 + rng.next() * 4.0
			var x1: float = x + (rng.next() - 0.5) * 2.0
			var y1: float = 54.0 - rng.next() * 4.0
			_line(img, x, y0, x1, y1, col)
		_line(img, bx - 2.0, 46.0, bx + 10.0, 18.0, col)
	return ImageTexture.create_from_image(img)


static func build_all() -> Dictionary:
	var tex := {}
	tex["wallpaper"] = _pixels(128, 128, wallpaper)
	tex["plaster"] = _pixels(64, 64, plaster)
	tex["wainscot"] = _pixels(128, 128, wainscot)
	tex["tileWall"] = _pixels(128, 128, tile_wall)
	tex["tileFloor"] = _pixels(128, 128, tile_floor)
	tex["woodFloor"] = _pixels(128, 128, wood_floor)
	tex["concrete"] = _pixels(128, 128, concrete)
	tex["ceiling"] = _pixels(128, 128, ceiling)
	tex["metal"] = _pixels(64, 64, metal)
	tex["metalRust"] = _pixels(64, 64, metal_rust)
	tex["doorGreen"] = _pixels(64, 64, door_green)
	tex["doorMetal"] = _pixels(64, 64, door_metal)
	tex["woodDark"] = _pixels(64, 64, wood_dark)
	tex["fabric"] = _pixels(64, 64, fabric)
	tex["gown"] = _pixels(64, 64, gown)
	tex["face"] = _pixels(64, 64, face)
	tex["paper"] = _pixels(64, 64, paper)
	tex["cardboard"] = _pixels(64, 64, cardboard)
	tex["black"] = _pixels(16, 16, func(_x, _y): return Color(6.0 / 255.0, 7.0 / 255.0, 9.0 / 255.0, 1.0))
	tex["nightWindow"] = _pixels(64, 64, night_window)
	tex["glow"] = glow()
	tex["silhouette"] = silhouette()
	tex["graffiti"] = graffiti()
	tex["scribble"] = scribble()
	return tex
