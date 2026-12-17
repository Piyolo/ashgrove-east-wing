class_name NoiseX
extends RefCounted
## Deterministic hash / value-noise helpers shared by texture generation and gameplay.

static func hash2(x: int, y: int, seed: int = 0) -> float:
	var h: int = ((x & 0xffff) * 374761393 + (y & 0xffff) * 668265263 + (seed & 0xffff) * 1442695041) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	h = h ^ (h >> 16)
	return float(h & 0xffffff) / 16777216.0


static func _smooth(t: float) -> float:
	return t * t * (3.0 - 2.0 * t)


static func vnoise(x: float, y: float, seed: int = 0) -> float:
	var xi: int = int(floor(x))
	var yi: int = int(floor(y))
	var xf: float = _smooth(x - float(xi))
	var yf: float = _smooth(y - float(yi))
	var a: float = hash2(xi, yi, seed)
	var b: float = hash2(xi + 1, yi, seed)
	var c: float = hash2(xi, yi + 1, seed)
	var d: float = hash2(xi + 1, yi + 1, seed)
	return a + (b - a) * xf + (c - a) * yf + (a - b - c + d) * xf * yf


static func fbm2(x: float, y: float, oct: int = 3, seed: int = 0) -> float:
	var amp: float = 0.5
	var f: float = 1.0
	var s: float = 0.0
	var norm: float = 0.0
	for i in range(oct):
		s += vnoise(x * f + float(i) * 17.3, y * f - float(i) * 9.1, seed + i * 31) * amp
		norm += amp
		amp *= 0.5
		f *= 2.0
	return s / norm


class Rng:
	extends RefCounted
	var a: int

	func _init(seed: int = 1) -> void:
		a = seed & 0xffffffff

	func next() -> float:
		a = (a + 0x6d2b79f5) & 0xffffffff
		var t: int = ((a ^ (a >> 15)) * (1 | a)) & 0xffffffff
		t = (t + (((t ^ (t >> 7)) * (61 | t)) & 0xffffffff)) & 0xffffffff
		t = t ^ (t >> 14)
		return float(t & 0xffffff) / 16777216.0
