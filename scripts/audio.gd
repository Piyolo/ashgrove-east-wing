class_name SynthAudio
extends Node
## Fully synthesized soundscape (no external audio assets): procedural AudioStreamWAV loops + one-shots.
## Mirrors the original WebAudio sound design: wind swell, low dissonant drone, proximity growl,
## fear-driven heartbeat, surface footsteps and stingers.

const SR := 22050
const POOL_SIZE := 14

var ok: bool = false
var muted: bool = false
var fear: float = 0.0
var time: float = 0.0
var next_beat: float = 0.0
var rng := RandomNumberGenerator.new()

var wind_p: AudioStreamPlayer
var drone_p: AudioStreamPlayer
var growl_p: AudioStreamPlayer
var pool: Array = []
var pool_i: int = 0


func init() -> bool:
	if ok:
		return true
	rng.seed = 90210
	wind_p = _loop_player(_wind_loop(), 0.18)
	drone_p = _loop_player(_drone_loop(), 0.08)
	growl_p = _loop_player(_growl_loop(), 0.0)
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		pool.append(p)
	ok = true
	return true


func _loop_player(stream: AudioStreamWAV, vol: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = linear_to_db(maxf(0.0001, vol))
	add_child(p)
	p.play()
	return p


# ------------------------------------------------------------------ synthesis core
func _bq(kind: String, freq: float, q: float) -> Array:
	var w0: float = TAU * clampf(freq, 20.0, SR * 0.45) / SR
	var cs: float = cos(w0)
	var sn: float = sin(w0)
	var alpha: float = sn / (2.0 * maxf(0.1, q))
	var b0: float = 0.0
	var b1: float = 0.0
	var b2: float = 0.0
	var a0: float = 1.0
	var a1: float = 0.0
	var a2: float = 0.0
	if kind == "lowpass":
		b0 = (1.0 - cs) * 0.5
		b1 = 1.0 - cs
		b2 = (1.0 - cs) * 0.5
		a0 = 1.0 + alpha
		a1 = -2.0 * cs
		a2 = 1.0 - alpha
	elif kind == "highpass":
		b0 = (1.0 + cs) * 0.5
		b1 = -(1.0 + cs)
		b2 = (1.0 + cs) * 0.5
		a0 = 1.0 + alpha
		a1 = -2.0 * cs
		a2 = 1.0 - alpha
	else:
		b0 = alpha
		b1 = 0.0
		b2 = -alpha
		a0 = 1.0 + alpha
		a1 = -2.0 * cs
		a2 = 1.0 - alpha
	return [b0 / a0, b1 / a0, b2 / a0, a1 / a0, a2 / a0]


func _new_buf(dur: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(dur * SR) + 2)
	b.fill(0.0)
	return b


func _add_noise(buf: PackedFloat32Array, delay: float, dur: float, kind: String, freq: float, q: float, vol: float, rate: float = 1.0) -> void:
	var c: Array = _bq(kind, freq * rate, q)
	var b0: float = c[0]
	var b1: float = c[1]
	var b2: float = c[2]
	var a1: float = c[3]
	var a2: float = c[4]
	var x1: float = 0.0
	var x2: float = 0.0
	var y1: float = 0.0
	var y2: float = 0.0
	var start: int = int(delay * SR)
	var n: int = int(dur * SR)
	var atk: float = minf(0.02, dur * 0.2)
	var peak: float = maxf(0.0002, vol)
	var lr: float = log(0.0001 / peak)
	var total: int = buf.size()
	for i in range(n):
		var idx: int = start + i
		var x: float = rng.randf() * 2.0 - 1.0
		var y: float = b0 * x + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
		x2 = x1
		x1 = x
		y2 = y1
		y1 = y
		if idx < 0 or idx >= total:
			continue
		var t: float = float(i) / SR
		var g: float = 0.0
		if t < atk:
			g = 0.0001 * exp(log(peak / 0.0001) * (t / maxf(0.0001, atk)))
		else:
			g = peak * exp(lr * ((t - atk) / maxf(0.0001, dur - atk)))
		buf[idx] += y * g


func _add_tone(buf: PackedFloat32Array, delay: float, dur: float, wave: String, f0: float, f1: float, vol: float, filter_freq: float = 0.0) -> void:
	var start: int = int(delay * SR)
	var n: int = int(dur * SR)
	var atk: float = minf(0.015, dur * 0.25)
	var peak: float = maxf(0.0002, vol)
	var lr: float = log(0.0001 / peak)
	var phase: float = 0.0
	var lp: float = 0.0
	var k: float = 1.0 - exp(-TAU * filter_freq / SR) if filter_freq > 0.0 else 1.0
	var total: int = buf.size()
	for i in range(n):
		var idx: int = start + i
		var t: float = float(i) / SR
		var f: float = f0
		if f1 != f0:
			f = f0 * pow(maxf(10.0, f1) / f0, t / dur)
		phase += TAU * f / SR
		var cyc: float = fposmod(phase / TAU, 1.0)
		var s: float = 0.0
		if wave == "sine":
			s = sin(phase)
		elif wave == "square":
			s = 1.0 if cyc < 0.5 else -1.0
		elif wave == "sawtooth":
			s = 2.0 * cyc - 1.0
		else:
			s = 4.0 * absf(cyc - 0.5) - 1.0
		if filter_freq > 0.0:
			lp += (s - lp) * k
			s = lp
		if idx < 0 or idx >= total:
			continue
		var g: float = 0.0
		if t < atk:
			g = 0.0001 * exp(log(peak / 0.0001) * (t / maxf(0.0001, atk)))
		else:
			g = peak * exp(lr * ((t - atk) / maxf(0.0001, dur - atk)))
		buf[idx] += s * g


func _encode(buf: PackedFloat32Array, pan: float = 0.0, stereo: bool = false) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = SR
	if stereo or absf(pan) > 0.001:
		stereo = true
		w.stereo = true
		var ang: float = (clampf(pan, -1.0, 1.0) + 1.0) * PI * 0.25
		var gl: float = cos(ang) * 1.41421356
		var gr: float = sin(ang) * 1.41421356
		var data := PackedByteArray()
		data.resize(buf.size() * 4)
		for i in buf.size():
			var v: float = clampf(buf[i], -1.0, 1.0)
			data.encode_s16(i * 4, int(round(v * gl * 32767.0)))
			data.encode_s16(i * 4 + 2, int(round(v * gr * 32767.0)))
		w.data = data
	else:
		var data2 := PackedByteArray()
		data2.resize(buf.size() * 2)
		for i in buf.size():
			var v2: float = clampf(buf[i], -1.0, 1.0)
			data2.encode_s16(i * 2, int(round(v2 * 32767.0)))
		w.data = data2
	return w


func _play(buf: PackedFloat32Array, pan: float = 0.0, pitch: float = 1.0) -> void:
	if not ok:
		return
	var p: AudioStreamPlayer = null
	for i in pool.size():
		var cand: AudioStreamPlayer = pool[i]
		if not cand.playing:
			p = cand
			break
	if p == null:
		p = pool[pool_i]
		pool_i = (pool_i + 1) % pool.size()
	p.stream = _encode(buf, pan)
	p.pitch_scale = pitch
	p.play()


func _scale_freq(base: float, rate: float, jitter: float = 0.0) -> float:
	return base * rate + rng.randf() * jitter


# ------------------------------------------------------------------ loops
func _wind_loop() -> AudioStreamWAV:
	var dur := 4.0
	var n: int = int(dur * SR)
	var cf: int = int(0.25 * SR)
	var raw := PackedFloat32Array()
	raw.resize(n + cf)
	var c: Array = _bq("bandpass", 300.0, 0.7)
	var x1: float = 0.0
	var x2: float = 0.0
	var y1: float = 0.0
	var y2: float = 0.0
	for i in range(n + cf):
		var x: float = rng.randf() * 2.0 - 1.0
		var y: float = c[0] * x + c[1] * x1 + c[2] * x2 - c[3] * y1 - c[4] * y2
		x2 = x1
		x1 = x
		y2 = y1
		y1 = y
		raw[i] = y
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		out[i] = raw[i] * 2.4
	for i in range(cf):
		var k: float = float(i) / float(cf)
		out[i] = raw[i] * k * 2.4 + raw[n + i] * (1.0 - k) * 2.4
	var w := _encode(out)
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = n
	return w


func _drone_loop() -> AudioStreamWAV:
	var dur := 2.0
	var n: int = int(dur * SR)
	var out := PackedFloat32Array()
	out.resize(n)
	out.fill(0.0)
	var freqs := [41.5, 43.5, 61.5, 82.0]
	var amps := [0.5, 0.22, 0.22, 0.22]
	var k: float = 1.0 - exp(-TAU * 170.0 / SR)
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / SR
		var s: float = 0.0
		for j in 4:
			var ph: float = TAU * freqs[j] * t
			if j % 2 == 1:
				s += (2.0 * fposmod(ph / TAU, 1.0) - 1.0) * amps[j]
			else:
				s += sin(ph) * amps[j]
		lp += (s - lp) * k
		out[i] = lp * 0.55
	var w := _encode(out)
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = n
	return w


func _growl_loop() -> AudioStreamWAV:
	var dur := 3.0
	var n: int = int(dur * SR)
	var cf: int = int(0.2 * SR)
	var raw := PackedFloat32Array()
	raw.resize(n + cf)
	var c: Array = _bq("lowpass", 190.0, 3.0)
	var x1: float = 0.0
	var x2: float = 0.0
	var y1: float = 0.0
	var y2: float = 0.0
	var hold: float = 0.0
	for i in range(n + cf):
		if i % 3 == 0:
			hold = rng.randf() * 2.0 - 1.0
		var x: float = hold
		var y: float = c[0] * x + c[1] * x1 + c[2] * x2 - c[3] * y1 - c[4] * y2
		x2 = x1
		x1 = x
		y2 = y1
		y1 = y
		raw[i] = y
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		out[i] = raw[i] * 3.2
	for i in range(cf):
		var k: float = float(i) / float(cf)
		out[i] = raw[i] * k * 3.2 + raw[n + i] * (1.0 - k) * 3.2
	var w := _encode(out)
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = n
	return w


# ------------------------------------------------------------------ runtime control
func update(dt: float) -> void:
	if not ok:
		return
	time += dt
	var swell: float = 0.18 + 0.1 * sin(time * 0.31) + 0.05 * sin(time * 0.83 + 1.2)
	if wind_p != null:
		wind_p.volume_db = linear_to_db(maxf(0.0001, swell))
	if drone_p != null:
		drone_p.volume_db = linear_to_db(maxf(0.0001, 0.08 + fear * 0.14))
	if fear > 0.06 and time >= next_beat:
		var v: float = 0.16 + fear * 0.42
		var buf := _new_buf(0.32)
		_add_tone(buf, 0.0, 0.13, "sine", 62.0, 38.0, v)
		_add_tone(buf, 0.17, 0.11, "sine", 54.0, 34.0, v * 0.7)
		_add_noise(buf, 0.0, 0.07, "lowpass", 120.0, 0.7, v * 0.35)
		_play(buf)
		next_beat = time + 1.15 - fear * 0.7


func set_fear(f: float) -> void:
	fear = f


func set_growl(level: float, pitch: float = 1.0) -> void:
	if not ok or growl_p == null:
		return
	var lv: float = clampf(level, 0.0, 0.55)
	growl_p.volume_db = linear_to_db(maxf(0.0001, lv))
	growl_p.pitch_scale = 0.8 + 0.28 * pitch


func set_muted(m: bool) -> void:
	muted = m
	var idx: int = AudioServer.get_bus_index("Master")
	if idx >= 0:
		AudioServer.set_bus_mute(idx, m)


# ------------------------------------------------------------------ one-shots
func step(surface: String, running: bool) -> void:
	if not ok:
		return
	var v: float = 0.3 if running else 0.2
	if surface == "tile":
		var b := _new_buf(0.09)
		_add_noise(b, 0.0, 0.07, "bandpass", _scale_freq(1500.0, 1.4, 420.0), 2.2, v, 1.0)
		_add_tone(b, 0.0, 0.06, "sine", 110.0, 60.0, v * 0.6)
		_play(b)
	elif surface == "concrete":
		var b2 := _new_buf(0.11)
		_add_noise(b2, 0.0, 0.09, "bandpass", _scale_freq(520.0, 0.9, 130.0), 1.2, v, 1.0)
		_add_tone(b2, 0.0, 0.08, "sine", 84.0, 45.0, v * 0.8)
		_play(b2)
	else:
		var b3 := _new_buf(0.14)
		_add_noise(b3, 0.0, 0.08, "bandpass", _scale_freq(320.0, 1.0, 90.0), 1.5, v, 1.0)
		_add_tone(b3, 0.0, 0.07, "sine", 92.0, 50.0, v * 0.7)
		if rng.randf() < 0.35:
			_add_noise(b3, 0.0, 0.12, "bandpass", 900.0, 5.0, v * 0.25, 0.8)
		_play(b3)


func creak() -> void:
	if not ok:
		return
	var b := _new_buf(0.95)
	_add_noise(b, 0.0, 0.9, "bandpass", _scale_freq(700.0, 1.3, 600.0), 6.0, 0.1, 1.0)
	_add_tone(b, 0.0, 0.85, "sawtooth", rng.randf_range(120.0, 200.0), rng.randf_range(70.0, 110.0), 0.05, 900.0)
	_play(b, rng.randf_range(-0.7, 0.7))


func slam(pan: float = 0.0) -> void:
	if not ok:
		return
	var b := _new_buf(0.45)
	_add_noise(b, 0.0, 0.32, "lowpass", 380.0, 0.8, 0.5, 1.0)
	_add_tone(b, 0.0, 0.4, "sine", 82.0, 32.0, 0.45)
	_add_tone(b, 0.01, 0.15, "triangle", 190.0, 120.0, 0.12)
	_play(b, pan)


func click() -> void:
	if not ok:
		return
	var b := _new_buf(0.07)
	_add_tone(b, 0.0, 0.05, "square", 210.0, 140.0, 0.09, 1400.0)
	_play(b)


func pickup() -> void:
	if not ok:
		return
	var b := _new_buf(0.35)
	_add_tone(b, 0.0, 0.12, "sine", 620.0, 640.0, 0.1)
	_add_tone(b, 0.1, 0.22, "sine", 930.0, 960.0, 0.09)
	_play(b)


func whisper(pan: float = 0.0, dur: float = 1.2) -> void:
	if not ok:
		return
	var b := _new_buf(dur + 0.02)
	_add_noise(b, 0.0, dur, "bandpass", rng.randf_range(900.0, 1800.0), 3.0, 0.07, 1.1)
	_add_noise(b, 0.15, dur * 0.8, "bandpass", rng.randf_range(2300.0, 3200.0), 4.0, 0.045, 1.3)
	_play(b, pan)


func drip() -> void:
	if not ok:
		return
	var b := _new_buf(0.11)
	_add_tone(b, 0.0, 0.09, "sine", 1400.0, 480.0, 0.11)
	_add_noise(b, 0.0, 0.03, "highpass", 2000.0, 1.0, 0.04)
	_play(b)


func alarm() -> void:
	if not ok:
		return
	var b := _new_buf(1.6)
	for i in 3:
		_add_tone(b, i * 0.42, 0.18, "square", 520.0, 520.0, 0.06, 1800.0)
		_add_tone(b, i * 0.42 + 0.2, 0.18, "square", 390.0, 390.0, 0.06, 1600.0)
	_play(b)


func stinger(kind: String = "spot") -> void:
	if not ok:
		return
	if kind == "jumpscare":
		var b := _new_buf(1.2)
		_add_noise(b, 0.0, 1.1, "highpass", 200.0, 0.5, 0.65, 1.6)
		_add_tone(b, 0.0, 1.0, "sawtooth", 680.0, 42.0, 0.42, 1800.0)
		_add_tone(b, 0.02, 1.1, "sawtooth", 233.0, 31.0, 0.3, 1500.0)
		_add_tone(b, 0.04, 1.1, "sawtooth", 247.0, 33.0, 0.3, 1500.0)
		_add_tone(b, 0.0, 0.5, "square", 1100.0, 90.0, 0.18, 2400.0)
		_play(b)
	elif kind == "hunt":
		var b2 := _new_buf(1.85)
		_add_tone(b2, 0.0, 1.6, "sawtooth", 46.0, 130.0, 0.3, 500.0)
		_add_noise(b2, 0.0, 1.8, "bandpass", 500.0, 1.0, 0.2, 0.8)
		_add_tone(b2, 0.0, 1.4, "sine", 70.0, 55.0, 0.35)
		_play(b2)
	else:
		var b3 := _new_buf(0.5)
		_add_tone(b3, 0.0, 0.45, "sawtooth", 420.0, 880.0, 0.14, 2200.0)
		_add_noise(b3, 0.0, 0.4, "highpass", 3000.0, 1.0, 0.09)
		_play(b3)


func chapter() -> void:
	if not ok:
		return
	var b := _new_buf(2.4)
	_add_tone(b, 0.0, 2.2, "sine", 55.0, 41.0, 0.26)
	_add_tone(b, 0.05, 2.0, "sine", 82.0, 61.0, 0.1)
	_add_noise(b, 0.0, 2.2, "bandpass", 320.0, 1.2, 0.05, 0.6)
	_add_tone(b, 0.25, 0.9, "triangle", 760.0, 740.0, 0.035, 2400.0)
	_play(b)


func tape() -> void:
	if not ok:
		return
	var b := _new_buf(1.3)
	_add_noise(b, 0.0, 1.2, "bandpass", 2400.0, 2.5, 0.05, 1.0)
	_add_tone(b, 0.0, 0.1, "square", 180.0, 120.0, 0.08, 900.0)
	_add_tone(b, 0.08, 0.35, "sine", 660.0, 640.0, 0.05)
	_add_tone(b, 0.1, 0.32, "sawtooth", 720.0, 700.0, 0.025, 1800.0)
	_play(b)


func locket() -> void:
	if not ok:
		return
	var b := _new_buf(0.5)
	_add_tone(b, 0.0, 0.28, "sine", 1320.0, 1310.0, 0.08)
	_add_tone(b, 0.08, 0.34, "sine", 1760.0, 1740.0, 0.06)
	_play(b)


func vision() -> void:
	if not ok:
		return
	var b := _new_buf(1.6)
	_add_noise(b, 0.0, 1.5, "lowpass", 260.0, 0.8, 0.22, 1.4)
	_add_tone(b, 0.0, 1.4, "sawtooth", 130.0, 62.0, 0.14, 600.0)
	_add_tone(b, 0.1, 1.2, "sine", 49.0, 37.0, 0.22)
	_play(b)


func ending(kind: String = "leave") -> void:
	if not ok:
		return
	if kind == "free":
		var b := _new_buf(2.8)
		_add_tone(b, 0.0, 2.6, "sine", 196.0, 196.0, 0.14)
		_add_tone(b, 0.15, 2.4, "sine", 293.66, 293.66, 0.1)
		_add_tone(b, 0.3, 2.2, "sine", 392.0, 392.0, 0.08)
		_add_tone(b, 0.5, 1.8, "triangle", 587.33, 587.33, 0.04, 2200.0)
		_add_noise(b, 0.0, 2.4, "bandpass", 700.0, 1.2, 0.03, 0.7)
		_play(b)
	elif kind == "ashes":
		var b2 := _new_buf(2.8)
		_add_noise(b2, 0.0, 2.6, "bandpass", 420.0, 0.7, 0.26, 0.5)
		_add_noise(b2, 0.2, 2.2, "highpass", 1800.0, 0.8, 0.08)
		_add_tone(b2, 0.0, 2.5, "sawtooth", 41.0, 33.0, 0.24, 220.0)
		_play(b2)
	else:
		var b3 := _new_buf(1.6)
		_add_tone(b3, 0.0, 1.4, "sine", 261.6, 261.6, 0.1)
		_add_tone(b3, 0.2, 1.2, "sine", 392.0, 392.0, 0.07)
		_add_noise(b3, 0.0, 1.4, "bandpass", 500.0, 0.9, 0.05, 0.7)
		_play(b3)
