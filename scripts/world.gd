class_name WorldView
extends Node3D
## Builds the 3D East Wing (architecture, props, doors, lights, decals, items) from
## procedural textures + MeshKit batches, then animates flicker, doors and scares
## from the Game state each frame. Faithful Godot port of the WebGL build's world.js.

const LIGHT_SCALE := 0.36
const SPOT_SCALE := 0.44
const LIGHT_ATTEN := 1.45

var game: Game
var kit: MeshKit
var tex: Dictionary
var mats: Dictionary
var fixtures: Array = []
var door_nodes: Dictionary = {}
var item_nodes: Dictionary = {}
var mirror_ghost: MeshInstance3D
var mirror_mat: ShaderMaterial
var mirror_active_t: float = 0.0
var mirror_serial_seen: int = 0
var exit_sign_mat: StandardMaterial3D
var fuse_led_mat: StandardMaterial3D
var tv_screen_mat: StandardMaterial3D
var tv_img: Image
var tv_tex: ImageTexture
var tv_acc: float = 0.0
var time: float = 0.0
var surge_t: float = 0.0
var power_on_prev: bool = false
var rnd := NoiseX.Rng.new(777)


static func _col(h: int) -> Color:
	return Color(float((h >> 16) & 255) / 255.0, float((h >> 8) & 255) / 255.0, float(h & 255) / 255.0)


func build(g: Game, textures: Dictionary) -> void:
	game = g
	tex = textures
	_make_mats()
	kit = MeshKit.new()
	_build_architecture()
	_build_fuse_box()
	_build_room_dressing()
	_build_corridor_dressing()
	_build_lights()
	kit.commit(self, mats)
	kit = null
	_build_doors()
	_build_exit_sign()
	_build_items()
	_build_mirror_ghost()
	_build_tv()
	_build_dust()


# ------------------------------------------------------------------ materials
func _make_mats() -> void:
	var ps1_shader: Shader = load("res://shaders/ps1.gdshader")
	var decal_shader: Shader = load("res://shaders/ps1_decal.gdshader")
	var add_shader: Shader = load("res://shaders/ps1_add.gdshader")
	mats = {}
	for k in ["wallpaper", "plaster", "wainscot", "tileWall", "tileFloor", "woodFloor", "concrete", "ceiling", "metal", "metalRust", "doorGreen", "doorMetal", "woodDark", "fabric", "cardboard", "paper", "gown"]:
		var sm := ShaderMaterial.new()
		sm.shader = ps1_shader
		sm.set_shader_parameter("albedo_tex", tex[k])
		mats[k] = sm
	# cold night window: faint self-illumination so the moon reads in the dark
	var nw := ShaderMaterial.new()
	nw.shader = ps1_shader
	nw.set_shader_parameter("albedo_tex", tex["nightWindow"])
	nw.set_shader_parameter("emission_color", Color(0.55, 0.68, 0.82))
	nw.set_shader_parameter("emission_energy", 0.5)
	mats["nightWindow"] = nw

	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.albedo_texture = tex["black"]
	mats["black"] = black

	var mirror := StandardMaterial3D.new()
	mirror.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mirror.albedo_color = Color(0.078, 0.106, 0.125)
	mats["mirror"] = mirror

	# additive glint
	var glint := ShaderMaterial.new()
	glint.shader = add_shader
	glint.set_shader_parameter("albedo_tex", tex["glow"])
	glint.set_shader_parameter("tint", Color(1.0, 0.953, 0.753, 0.85))
	glint.set_shader_parameter("strength", 1.0)
	mats["glint"] = glint

	# additive light cone with vertical alpha gradient
	var cone_img := Image.create(4, 32, false, Image.FORMAT_RGBA8)
	for y in range(32):
		var a: float = lerpf(0.9, 0.08, float(y) / 31.0)
		for x in range(4):
			cone_img.set_pixel(x, y, Color(1, 1, 1, a))
	var cone_mat := ShaderMaterial.new()
	cone_mat.shader = add_shader
	cone_mat.set_shader_parameter("albedo_tex", ImageTexture.create_from_image(cone_img))
	cone_mat.set_shader_parameter("tint", Color(0.66, 0.84, 0.78, 1.0))
	cone_mat.set_shader_parameter("strength", 0.055)
	mats["cone"] = cone_mat

	for k in ["graffiti", "scribble"]:
		var dm := ShaderMaterial.new()
		dm.shader = decal_shader
		dm.set_shader_parameter("albedo_tex", tex[k])
		dm.set_shader_parameter("tint", Color(1, 1, 1, 1))
		dm.set_shader_parameter("alpha", 1.0)
		mats[k] = dm

	var sil := ShaderMaterial.new()
	sil.shader = decal_shader
	sil.set_shader_parameter("albedo_tex", tex["silhouette"])
	sil.set_shader_parameter("tint", Color(0.75, 0.82, 0.85, 1.0))
	sil.set_shader_parameter("alpha", 1.0)
	mats["silhouette"] = sil

	# gold-tinted key metal
	var gold := ShaderMaterial.new()
	gold.shader = ps1_shader
	gold.set_shader_parameter("albedo_tex", tex["metal"])
	gold.set_shader_parameter("tint", Color(1.7, 1.25, 0.55))
	gold.set_shader_parameter("emission_color", Color(0.32, 0.22, 0.06))
	gold.set_shader_parameter("emission_energy", 0.8)
	mats["keyGold"] = gold

	# cream ceramic for fuses
	var cer := ShaderMaterial.new()
	cer.shader = ps1_shader
	cer.set_shader_parameter("albedo_tex", tex["fabric"])
	cer.set_shader_parameter("tint", Color(1.15, 1.1, 0.98))
	cer.set_shader_parameter("emission_color", Color(0.5, 0.44, 0.32))
	cer.set_shader_parameter("emission_energy", 0.55)
	mats["ceramic"] = cer


# ------------------------------------------------------------------ architecture
func _wall_span(b: MeshKit, reg: String, wall: String, a0: float, a1: float, c: float, style: String) -> void:
	var w: float = a1 - a0
	if w <= 0.001:
		return
	var cx: float = (a0 + a1) * 0.5
	var t: float = GData.WALL_T
	var h: float = GData.WALL_H
	var off: float = fposmod(a0 * 0.19 + (c if wall == "x" else 0.0), 1.0)
	var o: Dictionary = {}
	var rail_y: float = 1.05
	if style == "tile":
		rail_y = 2.2
		if wall == "x":
			o = {"tile": GData.TILE["tileWall"], "uv_off": Vector2(off, 0.0)}
			b.box(reg, "tileWall", w, rail_y, t, cx, rail_y * 0.5, c, o)
			o = {"tile": GData.TILE["plaster"], "uv_off": Vector2(off, 0.0)}
			b.box(reg, "plaster", w, h - rail_y, t, cx, rail_y + (h - rail_y) * 0.5, c, o)
			b.box(reg, "woodDark", w, 0.06, t + 0.05, cx, rail_y, c, {"tile": 1.0})
			b.box(reg, "woodDark", w, 0.16, t + 0.05, cx, 0.08, c, {"tile": 1.0})
			b.box(reg, "woodDark", w, 0.08, t + 0.05, cx, h - 0.04, c, {"tile": 1.0})
		else:
			o = {"tile": GData.TILE["tileWall"], "uv_off": Vector2(off, 0.0)}
			b.box(reg, "tileWall", t, rail_y, w, c, rail_y * 0.5, cx, o)
			o = {"tile": GData.TILE["plaster"], "uv_off": Vector2(off, 0.0)}
			b.box(reg, "plaster", t, h - rail_y, w, c, rail_y + (h - rail_y) * 0.5, cx, o)
			b.box(reg, "woodDark", t + 0.05, 0.06, w, c, rail_y, cx, {"tile": 1.0})
			b.box(reg, "woodDark", t + 0.05, 0.16, w, c, 0.08, cx, {"tile": 1.0})
			b.box(reg, "woodDark", t + 0.05, 0.08, w, c, h - 0.04, cx, {"tile": 1.0})
	elif style == "wainscot":
		if wall == "x":
			o = {"tile": GData.TILE["wainscot"], "uv_off": Vector2(off, 0.0)}
			b.box(reg, "wainscot", w, rail_y, t, cx, rail_y * 0.5, c, o)
			o = {"tile": GData.TILE["wallpaper"], "uv_off": Vector2(off, 0.0)}
			b.box(reg, "wallpaper", w, h - rail_y, t, cx, rail_y + (h - rail_y) * 0.5, c, o)
			b.box(reg, "woodDark", w, 0.06, t + 0.05, cx, rail_y, c, {"tile": 1.0})
			b.box(reg, "woodDark", w, 0.14, t + 0.05, cx, 0.07, c, {"tile": 1.0})
			b.box(reg, "woodDark", w, 0.08, t + 0.05, cx, h - 0.04, c, {"tile": 1.0})
		else:
			o = {"tile": GData.TILE["wainscot"], "uv_off": Vector2(off, 0.0)}
			b.box(reg, "wainscot", t, rail_y, w, c, rail_y * 0.5, cx, o)
			o = {"tile": GData.TILE["wallpaper"], "uv_off": Vector2(off, 0.0)}
			b.box(reg, "wallpaper", t, h - rail_y, w, c, rail_y + (h - rail_y) * 0.5, cx, o)
			b.box(reg, "woodDark", t + 0.05, 0.06, w, c, rail_y, cx, {"tile": 1.0})
			b.box(reg, "woodDark", t + 0.05, 0.14, w, c, 0.07, cx, {"tile": 1.0})
			b.box(reg, "woodDark", t + 0.05, 0.08, w, c, h - 0.04, cx, {"tile": 1.0})
	else:
		if wall == "x":
			o = {"tile": GData.TILE["plaster"], "uv_off": Vector2(off, 0.0)}
			b.box(reg, "plaster", w, h, t, cx, h * 0.5, c, o)
			b.box(reg, "woodDark", w, 0.14, t + 0.05, cx, 0.07, c, {"tile": 1.0})
			b.box(reg, "woodDark", w, 0.08, t + 0.05, cx, h - 0.04, c, {"tile": 1.0})
		else:
			o = {"tile": GData.TILE["plaster"], "uv_off": Vector2(off, 0.0)}
			b.box(reg, "plaster", t, h, w, c, h * 0.5, cx, o)
			b.box(reg, "woodDark", t + 0.05, 0.14, w, c, 0.07, cx, {"tile": 1.0})
			b.box(reg, "woodDark", t + 0.05, 0.08, w, c, h - 0.04, cx, {"tile": 1.0})


# Wall colliders for the shell are already created in GData.make_initial_state


func _wall_x(b: MeshKit, reg: String, a0: float, a1: float, z: float, style: String, holes: Array = []) -> void:
	var hs: Array = holes.duplicate()
	hs.sort_custom(func(p, q): return float(p.c) < float(q.c))
	var cur: float = a0
	for h in hs:
		_wall_span(b, reg, "x", cur, h.c - h.hw, z, style)
		var lw: float = h.hw * 2.0
		var upper: String = "wallpaper" if style == "wainscot" else "plaster"
		b.box(reg, upper, lw, GData.WALL_H - h.top, GData.WALL_T, h.c, h.top + (GData.WALL_H - h.top) * 0.5, z, {"tile": GData.TILE[upper]})
		b.box(reg, "woodDark", lw + 0.16, 0.1, GData.WALL_T + 0.08, h.c, h.top + 0.02, z, {"tile": 1.0})
		cur = h.c + h.hw
	_wall_span(b, reg, "x", cur, a1, z, style)
	for h in hs:
		for s in [-1.0, 1.0]:
			b.box(reg, "woodDark", 0.08, h.top, GData.WALL_T + 0.08, h.c + s * (h.hw + 0.02), h.top * 0.5, z, {"tile": 1.0})


func _wall_z(b: MeshKit, reg: String, a0: float, a1: float, x: float, style: String, holes: Array = []) -> void:
	var hs: Array = holes.duplicate()
	hs.sort_custom(func(p, q): return float(p.c) < float(q.c))
	var cur: float = a0
	for h in hs:
		_wall_span(b, reg, "z", cur, h.c - h.hw, x, style)
		var lw: float = h.hw * 2.0
		var upper: String = "wallpaper" if style == "wainscot" else "plaster"
		b.box(reg, upper, GData.WALL_T, GData.WALL_H - h.top, lw, x, h.top + (GData.WALL_H - h.top) * 0.5, h.c, {"tile": GData.TILE[upper]})
		b.box(reg, "woodDark", GData.WALL_T + 0.08, 0.1, lw + 0.16, x, h.top + 0.02, h.c, {"tile": 1.0})
		cur = h.c + h.hw
	_wall_span(b, reg, "z", cur, a1, x, style)
	for h in hs:
		for s in [-1.0, 1.0]:
			b.box(reg, "woodDark", GData.WALL_T + 0.08, h.top, 0.08, x, h.top * 0.5, h.c + s * (h.hw + 0.02), {"tile": 1.0})


func _build_architecture() -> void:
	var b: MeshKit = kit
	var c: Dictionary = GData.CORRIDOR
	b.box("corridor", c.floor, 44, 0.1, 3.2, 0, -0.05, 0, {"tile": GData.TILE[c.floor]})
	b.box("corridor", "ceiling", 44, 0.1, 3.2, 0, GData.WALL_H + 0.05, 0, {"tile": 2.4})
	for bx in range(-20, 21, 4):
		b.box("corridor", "woodDark", 0.18, 0.16, 3.2, float(bx), GData.WALL_H - 0.09, 0, {"tile": 1.0})
	var south_holes: Array = []
	var north_holes: Array = []
	for r in GData.ROOMS:
		var hole := {"c": r.doorX, "hw": GData.DOOR_HW, "top": GData.DOOR_H}
		if r.side == "S":
			south_holes.append(hole)
		else:
			north_holes.append(hole)
	_wall_x(b, "corridor", c.x0 - GData.WALL_T * 0.5, c.x1 + GData.WALL_T * 0.5, c.z0, "wainscot", south_holes)
	_wall_x(b, "corridor", c.x0 - GData.WALL_T * 0.5, c.x1 + GData.WALL_T * 0.5, c.z1, "wainscot", north_holes)
	_wall_z(b, "corridor", c.z0, c.z1, c.x0, "wainscot")
	_wall_z(b, "corridor", c.z0, c.z1, c.x1, "wainscot", [{"c": 0.0, "hw": 0.95, "top": 2.3}])
	for r in GData.ROOMS:
		b.box("corridor", r.floor, 1.12, 0.02, 0.4, r.doorX, 0.005, r.z1, {"tile": GData.TILE[r.floor]})
	b.box("corridor", "concrete", 1.9, 0.02, 0.3, 22, 0.005, 0, {"tile": 2.0})

	for r in GData.ROOMS:
		var w: float = r.x1 - r.x0
		var d: float = r.z1 - r.z0
		var cx: float = (r.x0 + r.x1) * 0.5
		var cz: float = (r.z0 + r.z1) * 0.5
		b.box(r.id, r.floor, w + GData.WALL_T, 0.1, d + GData.WALL_T, cx, -0.05, cz, {"tile": GData.TILE[r.floor]})
		b.box(r.id, "ceiling", w + GData.WALL_T, 0.1, d + GData.WALL_T, cx, GData.WALL_H + 0.05, cz, {"tile": 2.4})
		var far_z: float = r.z0 if r.side == "S" else r.z1
		_wall_x(b, r.id, r.x0 - GData.WALL_T * 0.5, r.x1 + GData.WALL_T * 0.5, far_z, r.style)
		_wall_z(b, r.id, r.z0, r.z1, r.x0, r.style)
		_wall_z(b, r.id, r.z0, r.z1, r.x1, r.style)


func _build_fuse_box() -> void:
	var b: MeshKit = kit
	var fx: float = GData.FUSE_BOX.x
	var fy: float = GData.FUSE_BOX.y
	var fz: float = GData.FUSE_BOX.z
	b.box("generator", "metal", 0.5, 0.72, 0.16, fx, fy, fz, {"tile": 1.0})
	b.box("generator", "black", 0.4, 0.56, 0.03, fx - 0.09, fy, fz, {})
	b.box("generator", "metalRust", 0.1, 0.1, 0.1, fx - 0.12, fy + 0.11, fz - 0.16, {})
	b.box("generator", "metalRust", 0.1, 0.1, 0.1, fx - 0.12, fy + 0.11, fz + 0.16, {})
	b.box("generator", "woodDark", 0.03, 0.3, 0.44, fx - 0.12, fy - 0.2, fz, {})
	fuse_led_mat = StandardMaterial3D.new()
	fuse_led_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fuse_led_mat.albedo_color = _col(0xff2a1a)
	var led := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(0.04, 0.05, 0.08)
	led.mesh = lm
	led.material_override = fuse_led_mat
	led.position = Vector3(fx - 0.14, fy + 0.27, fz)
	add_child(led)


# ------------------------------------------------------------------ prop builders
func _loc(x: float, z: float, ry: float, lx: float, lz: float) -> Vector2:
	var cs: float = cos(ry)
	var sn: float = sin(ry)
	return Vector2(x + lx * cs + lz * sn, z - lx * sn + lz * cs)


func _bed(reg: String, x: float, z: float, ry: float = 0.0, head_neg: bool = true) -> void:
	var b: MeshKit = kit
	var w: float = 0.95
	var l: float = 2.0
	b.box(reg, "metalRust", w, 0.07, l, x, 0.36, z, {"ry": ry, "tile": 0.8})
	for lp in [[-0.43, -0.93], [0.43, -0.93], [-0.43, 0.93], [0.43, 0.93]]:
		var p: Vector2 = _loc(x, z, ry, lp[0], lp[1])
		b.box(reg, "metalRust", 0.06, 0.36, 0.06, p.x, 0.18, p.y, {"ry": ry, "tile": 0.6})
	var hp: Vector2 = _loc(x, z, ry, 0.0, -0.98 if head_neg else 0.98)
	b.box(reg, "metalRust", w, 0.62, 0.05, hp.x, 0.55, hp.y, {"ry": ry, "tile": 0.8, "rz": 0.03})
	b.box(reg, "fabric", w - 0.08, 0.17, l - 0.08, x, 0.48, z, {"ry": ry, "tile": 1.0})
	var pp: Vector2 = _loc(x, z, ry, 0.0, -0.72 if head_neg else 0.72)
	b.box(reg, "fabric", 0.6, 0.12, 0.34, pp.x, 0.6, pp.y, {"ry": ry, "rz": 0.06, "tile": 1.0})
	game.box_collider(x, z, 1.05, 2.05, "prop")


func _locker(reg: String, x: float, z: float, ry: float, is_open: bool = false) -> void:
	var b: MeshKit = kit
	b.box(reg, "metal", 0.5, 1.85, 0.45, x, 0.925, z, {"ry": ry, "tile": 1.2})
	var cs: float = cos(ry)
	var sn: float = sin(ry)
	if is_open:
		b.box(reg, "black", 0.42, 1.7, 0.02, x + sn * 0.23, 0.93, z + cs * 0.23, {"ry": ry})
		b.box(reg, "metal", 0.44, 1.7, 0.04, x + cs * 0.32 + sn * 0.22, 0.93, z - sn * 0.32 + cs * 0.22, {"ry": ry + 1.15, "tile": 1.2})
	else:
		for i in range(3):
			var ly: float = 1.45 - i * 0.09
			b.box(reg, "black", 0.3, 0.035, 0.02, x + sn * 0.235, ly, z + cs * 0.235, {"ry": ry})
		b.box(reg, "metalRust", 0.05, 0.12, 0.04, x + cs * 0.18 + sn * 0.24, 1.0, z - sn * 0.18 + cs * 0.24, {"ry": ry})
		b.box(reg, "metalRust", 0.03, 0.3, 0.02, x + sn * 0.235, 0.93, z + cs * 0.235, {"ry": ry})
	game.box_collider(x, z, 0.62, 0.62, "prop")


func _desk(reg: String, x: float, z: float, ry: float, w: float = 1.4, d: float = 0.7) -> void:
	var b: MeshKit = kit
	b.box(reg, "woodDark", w, 0.06, d, x, 0.76, z, {"ry": ry, "tile": 1.0})
	var cs: float = cos(ry)
	var sn: float = sin(ry)
	for lp in [[-(w / 2.0 - 0.06), -(d / 2.0 - 0.06)], [w / 2.0 - 0.06, -(d / 2.0 - 0.06)], [-(w / 2.0 - 0.06), d / 2.0 - 0.06], [w / 2.0 - 0.06, d / 2.0 - 0.06]]:
		var p: Vector2 = _loc(x, z, ry, lp[0], lp[1])
		b.box(reg, "woodDark", 0.07, 0.74, 0.07, p.x, 0.37, p.y, {"ry": ry, "tile": 1.0})
	b.box(reg, "woodDark", 0.42, 0.42, d - 0.1, x + (w / 2.0 - 0.26) * cs, 0.52, z - (w / 2.0 - 0.26) * sn, {"ry": ry, "tile": 1.0})
	var dp: Vector2 = _loc(x, z, ry, w / 2.0 - 0.26, d / 2.0 - 0.03)
	b.box(reg, "metal", 0.16, 0.02, 0.03, dp.x, 0.62, dp.y, {"ry": ry, "tile": 0.4})
	game.box_collider(x, z, absf(w * cs) + absf(d * sn) + 0.1, absf(w * sn) + absf(d * cs) + 0.1, "prop")


func _chair(reg: String, x: float, z: float, ry: float = 0.0, fallen: bool = false) -> void:
	var b: MeshKit = kit
	var tilt: float = 1.45 if fallen else 0.0
	var yb: float = 0.21 if fallen else 0.0
	b.box(reg, "woodDark", 0.42, 0.05, 0.42, x, yb + 0.45 * (0.0 if fallen else 1.0), z, {"ry": ry, "rx": tilt, "tile": 1.0})
	var bx: float = x + sin(ry) * (-0.2)
	var bz: float = z + cos(ry) * (-0.2)
	if not fallen:
		b.box(reg, "woodDark", 0.42, 0.5, 0.05, bx, 0.72, bz, {"ry": ry, "tile": 1.0})
		for lp in [[-0.17, -0.17], [0.17, -0.17], [-0.17, 0.17], [0.17, 0.17]]:
			var p: Vector2 = _loc(x, z, ry, lp[0], lp[1])
			b.box(reg, "woodDark", 0.045, 0.45, 0.045, p.x, 0.225, p.y, {"ry": ry, "tile": 0.8})
	else:
		for lp in [[-0.17, -0.17], [0.17, -0.17], [-0.17, 0.17], [0.17, 0.17]]:
			b.box(reg, "woodDark", 0.045, 0.45, 0.045, x + lp[0], 0.06, z + lp[1], {"ry": ry + 0.3, "rx": PI / 2.0 - 0.15, "tile": 0.8})


func _shelf(reg: String, x: float, z: float, ry: float, w: float = 1.6, h: float = 2.1, d: float = 0.42, seed_v: int = 1) -> void:
	var b: MeshKit = kit
	var cs: float = cos(ry)
	var sn: float = sin(ry)
	for s in [-1.0, 1.0]:
		var p: Vector2 = _loc(x, z, ry, s * (w / 2.0), 0.0)
		b.box(reg, "metal", 0.06, h, d, p.x, h * 0.5, p.y, {"ry": ry, "tile": 1.2})
	var bp: Vector2 = _loc(x, z, ry, 0.0, -d / 2.0)
	b.box(reg, "metalRust", w, h, 0.03, bp.x, h * 0.5, bp.y, {"ry": ry, "tile": 1.2})
	var r := NoiseX.Rng.new(seed_v * 7919 + 13)
	for i in range(4):
		var sy: float = 0.25 + i * 0.55
		b.box(reg, "metal", w, 0.04, d, x, sy, z, {"ry": ry, "tile": 1.2})
		var cursor: float = -w / 2.0 + 0.05
		while cursor < w / 2.0 - 0.15:
			var bw: float = 0.12 + r.next() * 0.3
			if r.next() < 0.72:
				var bh: float = 0.16 + r.next() * 0.22
				var cp: Vector2 = _loc(x, z, ry, cursor + bw / 2.0, (r.next() - 0.5) * 0.08)
				var mat: String = "cardboard" if r.next() < 0.45 else ("paper" if r.next() < 0.5 else ("fabric" if r.next() < 0.5 else "woodDark"))
				b.box(reg, mat, bw, bh, d * 0.62, cp.x, sy + 0.02 + bh / 2.0, cp.y, {"ry": ry + (r.next() - 0.5) * 0.25, "tile": 0.35 if mat == "paper" else 0.8})
			cursor += bw + 0.04
	game.box_collider(x, z, absf(w * cs) + absf(d * sn) + 0.05, absf(w * sn) + absf(d * cs) + 0.05, "prop")


func _file_cabinet(reg: String, x: float, z: float, ry: float) -> void:
	var b: MeshKit = kit
	b.box(reg, "metal", 0.55, 1.32, 0.58, x, 0.66, z, {"ry": ry, "tile": 1.2})
	var cs: float = cos(ry)
	var sn: float = sin(ry)
	for i in range(3):
		var y: float = 0.24 + i * 0.4
		b.box(reg, "black", 0.46, 0.02, 0.02, x + sn * 0.295, y + 0.16, z + cs * 0.295, {"ry": ry})
		b.box(reg, "metalRust", 0.18, 0.04, 0.04, x + sn * 0.31, y + 0.02, z + cs * 0.31, {"ry": ry, "tile": 0.4})
	game.box_collider(x, z, 0.7, 0.7, "prop")


func _sink(reg: String, x: float, z: float, ry: float, with_mirror: bool = true) -> void:
	var b: MeshKit = kit
	b.box(reg, "metal", 0.56, 0.78, 0.42, x, 0.39, z, {"ry": ry, "tile": 1.0})
	b.box(reg, "tileWall", 0.62, 0.12, 0.5, x, 0.84, z, {"ry": ry, "tile": 1.2})
	b.box(reg, "black", 0.44, 0.03, 0.3, x, 0.85, z, {"ry": ry})
	var cs: float = cos(ry)
	var sn: float = sin(ry)
	b.box(reg, "metal", 0.04, 0.16, 0.04, x + sn * 0.2, 0.94, z + cs * 0.2, {"ry": ry, "tile": 0.4})
	if with_mirror:
		var mx: float = x + sn * 0.27
		var mz: float = z + cs * 0.27
		b.box(reg, "woodDark", 0.7, 0.95, 0.05, mx, 1.62, mz, {"ry": ry, "tile": 1.0})
		b.panel(reg, "mirror", 0.58, 0.82, mx + sn * 0.03, 1.62, mz + cs * 0.03, {"ry": ry, "uv_rect": [0.0, 1.0, 1.0, 0.0]})
	game.box_collider(x, z, 0.7, 0.55, "prop")


func _bathtub(reg: String, x: float, z: float, ry: float) -> void:
	var b: MeshKit = kit
	b.box(reg, "metal", 1.7, 0.6, 0.72, x, 0.3, z, {"ry": ry, "tile": 1.2})
	var cs: float = cos(ry)
	var sn: float = sin(ry)
	b.box(reg, "black", 1.5, 0.04, 0.56, x, 0.61, z, {"ry": ry})
	b.box(reg, "metalRust", 1.72, 0.06, 0.74, x, 0.58, z, {"ry": ry, "tile": 1.2})
	for lp in [[-0.7, -0.26], [0.7, -0.26], [-0.7, 0.26], [0.7, 0.26]]:
		var p: Vector2 = _loc(x, z, ry, lp[0], lp[1])
		b.box(reg, "metalRust", 0.07, 0.12, 0.07, p.x, 0.06, p.y, {"ry": ry, "tile": 0.5})
	b.box(reg, "metal", 0.05, 0.22, 0.05, x + (-0.86) * cs, 0.72, z - (-0.86) * sn, {"ry": ry, "tile": 0.4})
	game.box_collider(x, z, absf(1.8 * cs) + absf(0.8 * sn), absf(1.8 * sn) + absf(0.8 * cs), "prop")


func _gurney(reg: String, x: float, z: float, ry: float) -> void:
	var b: MeshKit = kit
	b.box(reg, "metal", 0.75, 0.06, 1.95, x, 0.72, z, {"ry": ry, "tile": 1.0})
	b.box(reg, "fabric", 0.7, 0.1, 1.85, x, 0.79, z, {"ry": ry, "tile": 1.0})
	var cs: float = cos(ry)
	var sn: float = sin(ry)
	for lp in [[-0.33, -0.88], [0.33, -0.88], [-0.33, 0.88], [0.33, 0.88]]:
		var p: Vector2 = _loc(x, z, ry, lp[0], lp[1])
		b.box(reg, "metal", 0.05, 0.68, 0.05, p.x, 0.36, p.y, {"ry": ry, "tile": 0.6})
	b.box(reg, "woodDark", 0.78, 0.02, 0.12, x, 0.85, z, {"ry": ry + 0.05, "tile": 0.6})
	game.box_collider(x, z, absf(0.85 * cs) + absf(2.0 * sn), absf(0.85 * sn) + absf(2.0 * cs), "prop")


func _papers(reg: String, cx: float, cz: float, rx: float, rz: float, count: int, seed_v: int) -> void:
	var b: MeshKit = kit
	var r := NoiseX.Rng.new(seed_v)
	for i in range(count):
		var x: float = cx + (r.next() * 2.0 - 1.0) * rx
		var z: float = cz + (r.next() * 2.0 - 1.0) * rz
		var rxr: float = -PI / 2.0 + (r.next() - 0.5) * 0.12
		var ryr: float = r.next() * PI * 2.0
		b.panel(reg, "paper", 0.21, 0.29, x, 0.012 + i * 0.0006, z, {"rx": rxr, "ry": ryr, "uv_rect": [0.0, 1.0, 1.0, 0.0], "two_sided": true})


func _crate(reg: String, x: float, z: float, s: float = 0.7, ry: float = 0.0, y: float = 0.0) -> void:
	kit.box(reg, "cardboard", s, s * 0.8, s, x, y + s * 0.4, z, {"ry": ry, "tile": 0.8})
	game.box_collider(x, z, s + 0.08, s + 0.08, "prop")


func _barrel(reg: String, x: float, z: float, mat: String = "metalRust") -> void:
	var b: MeshKit = kit
	b.cylinder(reg, mat, 0.3, 0.3, 0.9, 7, x, 0.0, z, {"tile": 0.9})
	b.cylinder(reg, "metal", 0.31, 0.31, 0.05, 7, x, 0.695, z, {"tile": 0.5})
	b.cylinder(reg, "metal", 0.31, 0.31, 0.05, 7, x, 0.155, z, {"tile": 0.5})
	game.box_collider(x, z, 0.68, 0.68, "prop")


func _pipe_run(reg: String, xa: float, xb: float, z: float, y: float, r: float = 0.07, mat: String = "metalRust") -> void:
	var b: MeshKit = kit
	var length: float = xb - xa
	if length <= 0.01:
		return
	b.box(reg, mat, length, r * 2.0, r * 2.0, (xa + xb) * 0.5, y, z, {"tile": 0.8})
	var x: float = xa + 1.0
	while x < xb:
		b.box(reg, "metal", 0.1, r * 2.7, r * 2.7, x, y, z, {"tile": 0.5})
		x += 3.5


func _window_frame(reg: String, x: float, y: float, z: float, ry: float, boarded: bool = true) -> void:
	var b: MeshKit = kit
	var cs: float = cos(ry)
	var sn: float = sin(ry)
	b.box(reg, "black", 1.35, 1.35, 0.08, x, y, z, {"ry": ry})
	b.panel(reg, "nightWindow", 1.2, 1.2, x + sn * 0.055, y, z + cs * 0.055, {"ry": ry, "uv_rect": [0.0, 1.0, 1.0, 0.0]})
	b.box(reg, "woodDark", 1.45, 0.09, 0.12, x, y + 0.72, z, {"ry": ry, "tile": 0.8})
	b.box(reg, "woodDark", 1.45, 0.09, 0.12, x, y - 0.72, z, {"ry": ry, "tile": 0.8})
	b.box(reg, "woodDark", 0.09, 1.45, 0.12, x + cs * 0.68, y, z - sn * 0.68, {"ry": ry, "tile": 0.8})
	b.box(reg, "woodDark", 0.09, 1.45, 0.12, x - cs * 0.68, y, z + sn * 0.68, {"ry": ry, "tile": 0.8})
	b.box(reg, "woodDark", 0.06, 1.2, 0.06, x + sn * 0.06, y, z + cs * 0.06, {"ry": ry, "tile": 0.6})
	b.box(reg, "woodDark", 1.2, 0.06, 0.06, x + sn * 0.06, y, z + cs * 0.06, {"ry": ry, "tile": 0.6})
	if boarded:
		b.box(reg, "woodDark", 1.5, 0.16, 0.04, x + sn * 0.1, y + 0.25, z + cs * 0.1, {"ry": ry, "rz": 0.24, "tile": 0.8})
		b.box(reg, "woodDark", 1.5, 0.16, 0.04, x + sn * 0.1, y - 0.3, z + cs * 0.1, {"ry": ry, "rz": -0.16, "tile": 0.8})
	else:
		b.box(reg, "woodDark", 0.15, 0.15, 0.1, x + cs * 0.45, y + 0.35, z - sn * 0.45, {"ry": ry, "rz": 0.4, "tile": 0.5})


func _decal(reg: String, mat: String, w: float, h: float, x: float, y: float, z: float, ry: float, rx: float = 0.0) -> void:
	kit.panel(reg, mat, w, h, x, y, z, {"ry": ry, "rx": rx, "uv_rect": [0.0, 1.0, 1.0, 0.0]})


# ------------------------------------------------------------------ room dressing
func _build_room_dressing() -> void:
	var b: MeshKit = kit
	# Intake Cell 3 (start)
	var r := "intake"
	_bed(r, -20.1, -6.2, 0.0, true)
	_desk(r, -16.6, -8.7, 0.0, 1.3, 0.65)
	_chair(r, -16.6, -7.95, PI + 0.25)
	b.cylinder(r, "metalRust", 0.17, 0.13, 0.32, 7, -15.6, 0.0, -9.0, {"tile": 0.8})
	_decal(r, "scribble", 0.9, 0.9, -20.88, 1.75, -5.2, PI / 2.0)
	_papers(r, -17.2, -6.6, 1.6, 1.8, 7, 11)
	_window_frame(r, -20.86, 1.85, -8.2, PI / 2.0, true)

	# Ward Dormitory
	r = "dorm"
	_bed(r, -12.2, -7.3, 0.0, true)
	_bed(r, -12.2, -4.4, 0.0, true)
	_bed(r, -9.6, -8.55, PI / 2.0, true)
	_bed(r, -6.6, -8.55, PI / 2.0, true)
	_bed(r, -3.8, -6.4, PI, false)
	b.box(r, "woodDark", 0.45, 0.55, 0.42, -13.0, 0.275, -5.9, {"tile": 1.0})
	b.box(r, "woodDark", 0.45, 0.55, 0.42, -10.9, 0.275, -8.9, {"tile": 1.0})
	_locker(r, -12.45, -3.0, 0.0, false)
	_locker(r, -12.45, -2.4, 0.0, false)
	_locker(r, -4.35, -3.2, PI, false)
	_locker(r, -4.35, -2.55, PI, true)
	_pipe_run(r, -12.6, -5.4, -8.9, 2.55, 0.03, "metal")
	b.box(r, "fabric", 0.5, 1.6, 0.06, -11.4, 1.75, -8.85, {"rz": 0.06, "tile": 1.0})
	_chair(r, -5.3, -5.4, 0.8)
	_chair(r, -6.2, -4.9, 2.4, true)
	_crate(r, -3.6, -4.6, 0.55, 0.3)
	_papers(r, -8.5, -6.2, 3.2, 2.2, 10, 22)
	_decal(r, "graffiti", 1.9, 0.95, -13.02, 1.55, -6.0, PI / 2.0)
	_decal(r, "scribble", 0.8, 0.8, -10.4, 1.6, -9.68, 0.0)

	# Washroom
	r = "washroom"
	_sink(r, -11.8, 9.15, PI, true)
	_sink(r, -9.0, 9.15, PI, true)
	_sink(r, -6.2, 9.15, PI, true)
	_bathtub(r, -12.0, 4.6, PI / 2.0)
	for sx in [-8.3, -6.4]:
		b.box(r, "woodDark", 0.08, 2.0, 1.5, sx, 1.0, 3.1, {"tile": 1.0})
		b.box(r, "woodDark", 1.75, 1.25, 0.06, sx + 0.9, 1.38, 2.4, {"tile": 1.0})
		game.box_collider(sx + 0.9, 2.4, 1.8, 0.16, "prop")
	for tx in [-7.4, -5.5]:
		b.box(r, "tileWall", 0.4, 0.42, 0.55, tx, 0.21, 3.2, {"tile": 1.0})
		b.box(r, "tileWall", 0.42, 0.5, 0.18, tx, 0.65, 2.95, {"tile": 1.0})
		b.box(r, "black", 0.3, 0.04, 0.36, tx, 0.43, 3.2, {})
	b.cylinder(r, "metalRust", 0.24, 0.19, 0.36, 7, -5.6, 0.0, 7.2, {"tile": 0.8})
	b.box(r, "metal", 0.04, 1.25, 0.04, -5.65, 0.85, 7.3, {"rx": 0.25, "rz": 0.1, "tile": 0.5})
	_decal(r, "black", 2.0, 1.4, -9.4, 0.015, 6.2, 0.0, -PI / 2.0)
	_decal(r, "scribble", 0.8, 0.8, -5.12, 1.6, 7.4, -PI / 2.0)
	_papers(r, -8.8, 7.3, 2.2, 1.4, 6, 33)

	# Records Room
	r = "records"
	_desk(r, -0.4, 7.9, 0.0, 1.6, 0.75)
	_desk(r, 3.6, 7.9, 0.0, 1.4, 0.7)
	_chair(r, -0.4, 7.1, 0.1)
	_chair(r, 3.5, 7.15, -0.2)
	_file_cabinet(r, -2.3, 3.0, PI / 2.0)
	_file_cabinet(r, -2.3, 3.8, PI / 2.0)
	_file_cabinet(r, 6.35, 8.9, PI)
	_shelf(r, 1.8, 2.25, 0.0, 2.2, 2.2, 0.42, 5)
	_shelf(r, 5.4, 4.0, -PI / 2.0, 1.8, 2.1, 0.42, 9)
	_crate(r, 6.2, 6.2, 0.6, 0.2)
	_crate(r, 5.7, 6.3, 0.45, 0.7)
	_crate(r, -2.2, 8.9, 0.55, 0.1)
	_papers(r, 0.2, 6.4, 2.6, 1.8, 12, 44)
	b.box(r, "woodDark", 1.9, 1.1, 0.05, -0.5, 1.75, 9.6, {"tile": 1.0})
	_papers(r, -0.5, 9.5, 0.8, 0.02, 6, 55)
	_decal(r, "scribble", 0.9, 0.9, 6.88, 1.6, 5.6, -PI / 2.0)

	# Treatment Room
	r = "treatment"
	b.box(r, "metal", 0.95, 0.12, 2.1, 4.0, 0.82, -5.6, {"tile": 1.0})
	b.box(r, "fabric", 0.9, 0.08, 2.0, 4.0, 0.92, -5.6, {"tile": 1.0})
	for lp in [[-0.36, -0.85], [0.36, -0.85], [-0.36, 0.85], [0.36, 0.85]]:
		b.box(r, "metalRust", 0.07, 0.78, 0.07, 4.0 + lp[0], 0.39, -5.6 + lp[1], {"tile": 0.6})
	game.box_collider(4.0, -5.6, 1.1, 2.25, "prop")
	b.box(r, "metal", 0.7, 0.05, 0.45, 2.0, 0.92, -5.9, {"tile": 0.8})
	b.box(r, "metalRust", 0.05, 0.88, 0.05, 2.0, 0.45, -5.9, {"tile": 0.5})
	b.cylinder(r, "metal", 0.18, 0.18, 0.06, 7, 4.9, 0.52, -5.2, {"tile": 0.5})
	b.cylinder(r, "metalRust", 0.03, 0.03, 0.52, 5, 4.9, 0.0, -5.2, {"tile": 0.5})
	_gurney(r, -0.2, -7.8, 0.12)
	b.box(r, "doorMetal", 0.5, 2.0, 2.2, 8.5, 1.0, -6.8, {"tile": 1.4})
	game.box_collider(8.5, -6.8, 0.6, 2.3, "prop")
	for i in range(6):
		b.box(r, "metal", 0.42, 0.04, 1.9, 8.48, 1.25 + i * 0.2, -6.8, {"tile": 0.8})
	for i in range(5):
		var jz: float = -7.7 + i * 0.45
		b.cylinder(r, "fabric", 0.07, 0.07, 0.2, 6, 8.2, 1.76, jz, {"tile": 0.6})
		b.cylinder(r, "metalRust", 0.075, 0.075, 0.03, 6, 8.2, 1.97, jz, {"tile": 0.4})
	_sink(r, -0.65, -6.6, PI / 2.0, true)
	_decal(r, "black", 0.6, 0.6, 3.2, 0.016, -3.4, 0.0, -PI / 2.0)
	_decal(r, "graffiti", 1.5, 0.75, 8.86, 1.6, -3.6, -PI / 2.0)
	_papers(r, 4.6, -7.6, 2.0, 1.2, 6, 66)

	# Generator Room
	r = "generator"
	b.box(r, "metal", 1.9, 1.5, 1.1, 15.2, 0.75, -8.3, {"tile": 1.6})
	b.cylinder(r, "metalRust", 0.45, 0.45, 0.8, 8, 17.0, 0.55, -8.3, {"tile": 1.0})
	b.cylinder(r, "metal", 0.22, 0.22, 0.14, 8, 17.5, 0.88, -8.3, {"tile": 0.6})
	game.box_collider(15.5, -8.3, 2.8, 1.3, "prop")
	b.cylinder(r, "metalRust", 0.09, 0.09, 2.0, 6, 16.8, 1.0, -8.3, {"tile": 0.8})
	b.box(r, "black", 0.5, 0.4, 0.06, 14.6, 1.0, -7.72, {})
	b.box(r, "metal", 0.16, 0.06, 0.06, 14.6, 1.0, -7.66, {"tile": 0.4})
	_barrel(r, 11.9, -3.0)
	_barrel(r, 12.6, -2.6, "metal")
	_crate(r, 18.2, -2.8, 0.8, 0.2)
	_crate(r, 18.1, -3.6, 0.6, 0.5)
	_crate(r, 13.4, -6.9, 0.7, 0.1)
	_pipe_run(r, 11.0, 19.0, -2.4, 2.72, 0.08)
	_pipe_run(r, 11.0, 19.0, -2.15, 2.6, 0.05, "metal")
	_pipe_run(r, 11.0, 19.0, -4.0, 2.8, 0.06, "metalRust")
	_papers(r, 15.5, -5.5, 2.2, 1.8, 7, 77)

	# Day Room
	r = "dayroom"
	b.box(r, "woodDark", 0.95, 0.55, 0.5, 14.2, 0.3, 8.8, {"tile": 1.0})
	b.box(r, "woodDark", 0.95, 0.6, 0.5, 14.2, 0.88, 8.85, {"tile": 1.0})
	game.box_collider(14.2, 8.8, 1.05, 0.62, "prop")
	b.box(r, "fabric", 2.0, 0.42, 0.85, 11.0, 0.3, 7.6, {"tile": 1.0})
	b.box(r, "fabric", 2.0, 0.62, 0.22, 11.0, 0.72, 8.0, {"tile": 1.0})
	b.box(r, "fabric", 0.2, 0.5, 0.85, 10.05, 0.52, 7.6, {"tile": 1.0})
	b.box(r, "fabric", 0.2, 0.5, 0.85, 11.95, 0.52, 7.6, {"tile": 1.0})
	game.box_collider(11.0, 7.8, 2.15, 1.0, "prop")
	_chair(r, 17.4, 3.2, 0.6)
	_chair(r, 16.9, 4.1, 2.2, true)
	# small side table by the day room window (holds Matron Hale's locket)
	b.box(r, "woodDark", 0.55, 0.56, 0.45, 16.8, 0.28, 6.6, {"tile": 1.0})
	b.box(r, "fabric", 0.5, 0.02, 0.4, 16.8, 0.57, 6.6, {"tile": 1.0})
	game.box_collider(16.8, 6.6, 0.62, 0.52, "prop")
	_crate(r, 18.2, 8.8, 0.6, 0.4)
	_shelf(r, 10.0, 2.45, 0.0, 1.5, 1.9, 0.4, 21)
	_papers(r, 13.6, 5.4, 2.8, 2.2, 10, 91)
	_window_frame(r, 18.86, 1.8, 6.2, -PI / 2.0, false)
	_decal(r, "scribble", 0.9, 0.9, 9.12, 1.6, 4.6, PI / 2.0)


func _build_corridor_dressing() -> void:
	var b: MeshKit = kit
	var r := "corridor"
	_pipe_run(r, -22.0, 22.0, -1.35, 2.78, 0.07)
	_pipe_run(r, -22.0, 22.0, -1.15, 2.68, 0.045, "metal")
	_pipe_run(r, -21.0, 0.0, 1.35, 2.82, 0.05, "metalRust")
	_gurney(r, -13.6, 0.55, 0.1)
	_chair(r, -4.0, -0.95, 0.5, true)
	_crate(r, 10.6, -1.05, 0.6, 0.25)
	_crate(r, 11.25, -1.1, 0.45, 0.6)
	_barrel(r, -21.0, 0.9, "metal")
	b.box(r, "ceiling", 0.6, 0.03, 0.6, 6.5, 0.02, 0.6, {"ry": 0.4, "rz": 0.04, "tile": 2.4})
	b.box(r, "ceiling", 0.6, 0.03, 0.6, 6.9, 0.03, 0.1, {"ry": 1.2, "rz": -0.05, "tile": 2.4})
	_papers(r, -15.0, 0.2, 2.4, 1.0, 8, 101)
	_papers(r, -1.0, 0.0, 2.8, 1.0, 9, 102)
	_papers(r, 9.0, 0.3, 2.4, 1.0, 8, 103)
	_papers(r, 18.0, 0.0, 2.0, 0.9, 6, 104)
	_window_frame(r, -20.9, 1.85, 0.0, PI / 2.0, true)
	_decal(r, "graffiti", 2.0, 1.0, -14.2, 1.55, 1.48, PI)
	_decal(r, "graffiti", 1.8, 0.9, 7.0, 1.5, -1.48, 0.0)
	_decal(r, "scribble", 0.85, 0.85, 19.5, 1.6, 1.48, PI)
	_decal(r, "scribble", 0.85, 0.85, -4.6, 1.55, -1.48, 0.0)


# ------------------------------------------------------------------ doors
func _mesh_inst(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _box_mesh(w: float, h: float, d: float) -> BoxMesh:
	var bm := BoxMesh.new()
	bm.size = Vector3(w, h, d)
	return bm


func _build_doors() -> void:
	for id in game.doors:
		var d: Dictionary = game.doors[id]
		var root := Node3D.new()
		root.name = "Door_" + id
		root.position = Vector3(d.x, 0.0, d.z)
		add_child(root)
		if not d.is_exit:
			var hinge := Node3D.new()
			hinge.position = Vector3(-GData.DOOR_HW, 0.0, 0.0)
			root.add_child(hinge)
			_mesh_inst(hinge, _box_mesh(1.06, 2.1, 0.06), mats["doorGreen"], Vector3(0.53, 1.05, 0.0))
			_mesh_inst(hinge, _box_mesh(0.1, 0.26, 0.07), mats["metalRust"], Vector3(0.93, 1.03, 0.0))
			var knob := CylinderMesh.new()
			knob.top_radius = 0.03
			knob.bottom_radius = 0.03
			knob.height = 0.1
			knob.radial_segments = 6
			_mesh_inst(hinge, knob, mats["metal"], Vector3(0.9, 1.03, 0.06), Vector3(PI / 2.0, 0.0, 0.0))
			door_nodes[id] = {"root": root, "hinge": hinge}
		else:
			var slabs: Array = []
			for s in [-1.0, 1.0]:
				var pivot := Node3D.new()
				pivot.position = Vector3(0.0, 0.0, s * 0.95)
				root.add_child(pivot)
				_mesh_inst(pivot, _box_mesh(0.07, 2.26, 0.94), mats["doorMetal"], Vector3(0.0, 1.13, -s * 0.47))
				_mesh_inst(pivot, _box_mesh(0.1, 0.14, 0.06), mats["metal"], Vector3(-0.05, 1.05, -s * 0.82))
				slabs.append({"pivot": pivot, "s": s})
			door_nodes[id] = {"root": root, "pivots": slabs}
		root.rotation.y = 0.0


func _build_exit_sign() -> void:
	exit_sign_mat = StandardMaterial3D.new()
	exit_sign_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	exit_sign_mat.albedo_color = _col(0x5a0f0c)
	var sign_node := MeshInstance3D.new()
	sign_node.mesh = _box_mesh(0.12, 0.26, 0.8)
	sign_node.material_override = exit_sign_mat
	sign_node.position = Vector3(21.85, 2.62, 0.0)
	sign_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sign_node)
	var bar := MeshInstance3D.new()
	bar.mesh = _box_mesh(0.1, 0.12, 1.3)
	bar.material_override = mats["metal"]
	bar.position = Vector3(21.9, 2.86, 0.0)
	bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bar)


# ------------------------------------------------------------------ lights
func _emissive_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	return m


func _add_fixture(id: String, pos: Vector3, hex_color: int, base: float, dist: float, mode: String, seed_v: int, emissive: StandardMaterial3D = null, energy_scale: float = LIGHT_SCALE, is_exit: bool = false, is_spot: bool = false) -> Dictionary:
	var col: Color = _col(hex_color)
	var light: Light3D = null
	if is_spot:
		var sp := SpotLight3D.new()
		sp.light_color = col
		sp.spot_range = dist
		sp.spot_angle = rad_to_deg(0.62)
		sp.spot_angle_attenuation = 1.15
		sp.spot_attenuation = 1.2
		sp.light_energy = base * energy_scale
		sp.shadow_enabled = false
		sp.position = pos
		sp.rotation = Vector3(-1.249, 0.0, 0.0)
		add_child(sp)
		light = sp
	else:
		var l := OmniLight3D.new()
		l.light_color = col
		l.omni_range = dist
		l.omni_attenuation = LIGHT_ATTEN
		l.light_energy = base * energy_scale
		l.shadow_enabled = false
		l.position = pos
		add_child(l)
		light = l
	var fx := {
		"id": id, "light": light, "base": base, "energy": base * energy_scale, "mode": mode, "seed": seed_v,
		"dead": mode == "dead", "mat": emissive, "base_color": col, "factor": 1.0, "disabled": is_exit, "is_exit": is_exit, "is_spot": is_spot,
	}
	fixtures.append(fx)
	return fx


func _ceiling_fixture(reg: String, x: float, z: float, opts: Dictionary) -> Dictionary:
	var b: MeshKit = kit
	var seed_v: int = opts.get("seed", 1)
	var broken: bool = opts.get("broken", false)
	var color_hex: int = opts.get("color", 0xb9d6c8)
	var base: float = opts.get("base", 6.5)
	var dist: float = opts.get("dist", 9.0)
	var mode: String = opts.get("mode", "flicker")
	var tube_col: int = opts.get("tubeColor", 0xcfe8da)
	var ry: float = 0.34 if broken else 0.0
	var yoff: float = -0.16 if broken else 0.0
	b.box(reg, "metal", 1.3, 0.08, 0.26, x, GData.WALL_H - 0.06 + yoff, z, {"rz": ry, "tile": 1.2})
	for s in [-0.45, 0.45]:
		b.box(reg, "metalRust", 0.03, 0.35, 0.03, x + s, GData.WALL_H + 0.12 + yoff, z, {"tile": 0.4})
	var tube_mat := _emissive_mat(_col(tube_col))
	var tube := MeshInstance3D.new()
	tube.mesh = _box_mesh(1.15, 0.05, 0.12)
	tube.material_override = tube_mat
	tube.position = Vector3(x, GData.WALL_H - 0.12 + yoff, z)
	tube.rotation.z = ry
	tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(tube)
	var fx := _add_fixture(opts.get("id", "fixture"), Vector3(x, GData.WALL_H - 0.32 + yoff, z), color_hex, base, dist, mode, seed_v, tube_mat)
	if opts.get("cone", true):
		b.cylinder(reg, "cone", 0.1, 1.25, GData.WALL_H - 0.3, 7, x, 0.0, z, {"tile": GData.WALL_H - 0.3, "caps": false})
	return fx


func _build_lights() -> void:
	var b: MeshKit = kit
	# corridor fixtures
	_ceiling_fixture("corridor", -16.0, 0.0, {"seed": 2, "base": 6.5, "mode": "flicker", "id": "corr_-16"})
	_ceiling_fixture("corridor", -8.0, 0.0, {"seed": 5, "base": 7.0, "mode": "steady", "id": "corr_-8"})
	_ceiling_fixture("corridor", 0.0, 0.0, {"seed": 9, "base": 6.5, "mode": "flicker", "id": "corr_0"})
	_ceiling_fixture("corridor", 8.0, 0.0, {"seed": 13, "base": 0.0, "mode": "dead", "broken": true, "id": "corr_8"})
	_ceiling_fixture("corridor", 16.0, 0.0, {"seed": 17, "base": 6.0, "mode": "flicker", "id": "corr_16"})

	# Intake cell: bare bulb
	b.box("intake", "black", 0.03, 0.5, 0.03, -18.0, GData.WALL_H - 0.25, -5.4, {})
	b.box("intake", "metalRust", 0.3, 0.1, 0.3, -18.0, GData.WALL_H - 0.52, -5.4, {"tile": 0.6})
	var bulb_mat := _emissive_mat(_col(0xffd39a))
	var bulb := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.055
	sph.height = 0.11
	sph.radial_segments = 6
	sph.rings = 4
	bulb.mesh = sph
	bulb.material_override = bulb_mat
	bulb.position = Vector3(-18.0, GData.WALL_H - 0.57, -5.4)
	add_child(bulb)
	_add_fixture("intake_bulb", Vector3(-18.0, 2.35, -5.4), 0xffc98a, 3.2, 7.5, "flicker", 23, bulb_mat)

	# Dorm
	_ceiling_fixture("dorm", -10.0, -5.5, {"seed": 29, "base": 3.4, "mode": "steady", "color": 0x9fb8cc, "id": "dorm_a", "cone": false})
	_ceiling_fixture("dorm", -6.0, -5.5, {"seed": 31, "base": 3.2, "mode": "flicker", "color": 0x9fb8cc, "id": "dorm_b", "cone": false})
	# Washroom
	_ceiling_fixture("washroom", -9.0, 5.5, {"seed": 37, "base": 4.6, "mode": "flicker", "color": 0xa6cdc4, "id": "wash", "cone": true})
	# Records desk lamp
	b.cylinder("records", "metalRust", 0.09, 0.11, 0.03, 6, 0.0, 0.80, 7.9, {"tile": 0.4})
	b.cylinder("records", "metal", 0.015, 0.015, 0.4, 5, 0.0, 0.83, 7.9, {"tile": 0.4})
	var shade_mat := _emissive_mat(_col(0xffc070))
	var shade := MeshInstance3D.new()
	var shm := CylinderMesh.new()
	shm.top_radius = 0.05
	shm.bottom_radius = 0.13
	shm.height = 0.16
	shm.radial_segments = 6
	shm.rings = 1
	shade.mesh = shm
	shade.material_override = shade_mat
	shade.position = Vector3(0.0, 1.22, 7.9)
	add_child(shade)
	_add_fixture("records_lamp", Vector3(0.0, 1.05, 7.9), 0xffb45e, 3.0, 5.0, "steady", 41, shade_mat)

	# Day room TV glow (emissive material assigned in _build_tv)
	_add_fixture("day_tv", Vector3(14.2, 1.25, 8.4), 0x6f9cff, 2.6, 6.5, "tv", 43, null)

	# Generator cage light
	b.cylinder("generator", "metalRust", 0.16, 0.2, 0.1, 6, 15.0, GData.WALL_H - 0.25, -5.0, {"tile": 0.6})
	var gbulb_mat := _emissive_mat(_col(0xff9440))
	var gbulb := MeshInstance3D.new()
	var sph2 := SphereMesh.new()
	sph2.radius = 0.06
	sph2.height = 0.12
	sph2.radial_segments = 6
	sph2.rings = 4
	gbulb.mesh = sph2
	gbulb.material_override = gbulb_mat
	gbulb.position = Vector3(15.0, GData.WALL_H - 0.33, -5.0)
	add_child(gbulb)
	_add_fixture("gen_bulb", Vector3(15.0, 2.5, -5.0), 0xff8a3c, 4.0, 7.5, "flicker", 47, gbulb_mat)

	# Treatment surgical lamp
	b.cylinder("treatment", "metal", 0.04, 0.04, 0.7, 5, 4.0, GData.WALL_H - 0.7, -5.6, {"tile": 0.6})
	b.box("treatment", "metal", 0.08, 0.08, 0.5, 4.0, GData.WALL_H - 0.7, -5.4, {"tile": 0.6})
	b.cylinder("treatment", "metalRust", 0.14, 0.42, 0.24, 7, 4.0, GData.WALL_H - 1.0, -5.2, {"tile": 0.8})
	var surg_mat := _emissive_mat(_col(0xd9f2e4))
	var surg_bulb := MeshInstance3D.new()
	var sbm := CylinderMesh.new()
	sbm.top_radius = 0.28
	sbm.bottom_radius = 0.28
	sbm.height = 0.03
	sbm.radial_segments = 7
	sbm.rings = 1
	surg_bulb.mesh = sbm
	surg_bulb.material_override = surg_mat
	surg_bulb.position = Vector3(4.0, GData.WALL_H - 1.0, -5.2)
	add_child(surg_bulb)
	var sfx := _add_fixture("surgical", Vector3(4.0, 2.0, -5.2), 0xd8f2e2, 22.0, 8.5, "flicker", 53, surg_mat, SPOT_SCALE, false, true)
	sfx.is_spot = true

	# Exit green light (off until power restored)
	_add_fixture("exit_green", Vector3(21.4, 2.5, 0.0), 0x35ff90, 3.2, 6.5, "steady", 59, null, LIGHT_SCALE, true)
	# Faint cold spill from boarded windows
	_add_fixture("intake_window", Vector3(-20.6, 1.9, -6.5), 0x3a5a7a, 1.3, 5.5, "steady", 61, null)


# ------------------------------------------------------------------ items
func _build_items() -> void:
	var emissive_lens := _emissive_mat(_col(0xffe9a8))
	for def in game.items:
		var root := Node3D.new()
		root.name = "Item_" + str(def.id)
		root.position = Vector3(def.x, def.y, def.z)
		add_child(root)
		var glint: MeshInstance3D = null
		match def.type:
			"flashlight":
				root.rotation.y = 0.5
				var body := CylinderMesh.new()
				body.top_radius = 0.035; body.bottom_radius = 0.035; body.height = 0.24; body.radial_segments = 6; body.rings = 1
				_mesh_inst(root, body, mats["metal"], Vector3.ZERO, Vector3(0, 0, PI / 2.0))
				var head := CylinderMesh.new()
				head.top_radius = 0.06; head.bottom_radius = 0.04; head.height = 0.09; head.radial_segments = 6; head.rings = 1
				_mesh_inst(root, head, mats["metalRust"], Vector3(0.15, 0, 0), Vector3(0, 0, -PI / 2.0))
				var lens := CylinderMesh.new()
				lens.top_radius = 0.045; lens.bottom_radius = 0.045; lens.height = 0.012; lens.radial_segments = 6; lens.rings = 1
				_mesh_inst(root, lens, emissive_lens, Vector3(0.2, 0, 0), Vector3(0, 0, PI / 2.0))
				glint = _make_glint(root, Vector3(0.1, 0.08, 0.0), 0.45)
			"key":
				var ring := TorusMesh.new()
				ring.inner_radius = 0.032; ring.outer_radius = 0.058; ring.rings = 6; ring.ring_segments = 4
				_mesh_inst(root, ring, mats["keyGold"], Vector3.ZERO, Vector3(PI / 2.0, 0, 0))
				_mesh_inst(root, _box_mesh(0.14, 0.015, 0.022), mats["keyGold"], Vector3(0.09, 0, 0))
				_mesh_inst(root, _box_mesh(0.03, 0.015, 0.05), mats["keyGold"], Vector3(0.13, 0, -0.03))
				_mesh_inst(root, _box_mesh(0.03, 0.015, 0.04), mats["keyGold"], Vector3(0.08, 0, -0.025))
				glint = _make_glint(root, Vector3(0, 0.06, 0), 0.42)
			"fuse":
				root.rotation.y = 0.6
				var fb := CylinderMesh.new()
				fb.top_radius = 0.042; fb.bottom_radius = 0.042; fb.height = 0.12; fb.radial_segments = 6; fb.rings = 1
				_mesh_inst(root, fb, mats["ceramic"], Vector3.ZERO, Vector3(0, 0, PI / 2.0))
				var cap1 := CylinderMesh.new()
				cap1.top_radius = 0.046; cap1.bottom_radius = 0.046; cap1.height = 0.03; cap1.radial_segments = 6; cap1.rings = 1
				_mesh_inst(root, cap1, mats["metalRust"], Vector3(0.07, 0, 0), Vector3(0, 0, PI / 2.0))
				_mesh_inst(root, cap1, mats["metalRust"], Vector3(-0.07, 0, 0), Vector3(0, 0, PI / 2.0))
				glint = _make_glint(root, Vector3(0, 0.05, 0), 0.42)
			"note":
				var spin: float = NoiseX.hash2(int(def.x * 10.0), int(def.z * 10.0), 5) * 1.2 - 0.6
				root.rotation = Vector3(-PI / 2.0, 0.0, spin)
				_mesh_inst(root, _quad_mesh(0.21, 0.29), mats["paper"], Vector3.ZERO)
				_mesh_inst(root, _quad_mesh(0.21, 0.29), mats["paper"], Vector3(0, 0, -0.002), Vector3(0, PI, 0))
				glint = _make_glint(root, Vector3(0, 0, 0.07), 0.34)
			"file":
				root.rotation.y = 0.35
				_mesh_inst(root, _box_mesh(0.34, 0.05, 0.26), mats["cardboard"], Vector3(0, -0.03, 0))
				_mesh_inst(root, _box_mesh(0.3, 0.014, 0.22), mats["fabric"], Vector3(0, 0.0, 0))
				_mesh_inst(root, _quad_mesh(0.26, 0.2), mats["paper"], Vector3(0.03, 0.012, 0.02), Vector3(-PI / 2.0, 0.0, 0.12))
				glint = _make_glint(root, Vector3(0, 0.1, 0), 0.4)
			"tape":
				_mesh_inst(root, _box_mesh(0.42, 0.11, 0.3), mats["metalRust"], Vector3.ZERO)
				_mesh_inst(root, _box_mesh(0.44, 0.02, 0.32), mats["woodDark"], Vector3(0, 0.065, 0))
				var reel := CylinderMesh.new()
				reel.top_radius = 0.055; reel.bottom_radius = 0.055; reel.height = 0.02; reel.radial_segments = 8; reel.rings = 1
				_mesh_inst(root, reel, mats["metal"], Vector3(-0.11, 0.082, 0))
				_mesh_inst(root, reel, mats["metal"], Vector3(0.11, 0.082, 0))
				_mesh_inst(root, _box_mesh(0.02, 0.02, 0.02), _emissive_mat(_col(0xff5a3a)), Vector3(0.18, 0.085, 0.12))
				glint = _make_glint(root, Vector3(0, 0.12, 0), 0.45)
			"locket":
				root.rotation.y = 0.4
				var pendant := CylinderMesh.new()
				pendant.top_radius = 0.065; pendant.bottom_radius = 0.065; pendant.height = 0.022; pendant.radial_segments = 8; pendant.rings = 1
				_mesh_inst(root, pendant, mats["keyGold"], Vector3(0, 0.03, 0), Vector3(PI / 2.0, 0, 0))
				var clasp := TorusMesh.new()
				clasp.inner_radius = 0.012; clasp.outer_radius = 0.024; clasp.rings = 5; clasp.ring_segments = 4
				_mesh_inst(root, clasp, mats["keyGold"], Vector3(0, 0.1, 0), Vector3(PI / 2.0, 0, 0))
				_mesh_inst(root, _box_mesh(0.012, 0.06, 0.012), mats["keyGold"], Vector3(0, 0.065, 0))
				_mesh_inst(root, _quad_mesh(0.36, 0.02), mats["keyGold"], Vector3(0.12, 0.1, 0.02), Vector3(0.4, 0.3, 1.2))
				glint = _make_glint(root, Vector3(0, 0.13, 0), 0.5)
		item_nodes[def.id] = {"root": root, "base_y": def.y, "glint": glint, "def": def}


func _quad_mesh(w: float, h: float) -> QuadMesh:
	var qm := QuadMesh.new()
	qm.size = Vector2(w, h)
	return qm


func _make_glint(parent: Node3D, pos: Vector3, scale_v: float) -> MeshInstance3D:
	var g := MeshInstance3D.new()
	g.mesh = _quad_mesh(scale_v, scale_v)
	g.material_override = mats["glint"]
	g.position = pos
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(g)
	return g


func _build_mirror_ghost() -> void:
	mirror_ghost = MeshInstance3D.new()
	mirror_ghost.mesh = _quad_mesh(0.52, 0.8)
	mirror_mat = (mats["silhouette"] as ShaderMaterial).duplicate()
	mirror_mat.set_shader_parameter("alpha", 1.0)
	mirror_ghost.material_override = mirror_mat
	mirror_ghost.position = Vector3(-9.0, 1.62, 8.842)
	mirror_ghost.rotation.y = PI
	mirror_ghost.visible = false
	mirror_ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mirror_ghost)
	mirror_serial_seen = game.mirror_scare_serial


func _build_dust() -> void:
	var count: int = 260
	var rd := NoiseX.Rng.new(3131)
	var rooms: Array = GData.ROOMS
	var base: Array = []
	var seeds: Array = []
	for i in count:
		base.append(Vector3(-21.0 + rd.next() * 42.0, 0.3 + rd.next() * 2.5, -1.2 + rd.next() * 2.4))
		seeds.append(rd.next() * 100.0)
	for i in range(0, count, 3):
		var r: Dictionary = rooms[(i / 3) % rooms.size()]
		var bp: Vector3 = base[i]
		bp.x = float(r.x0) + rd.next() * (float(r.x1) - float(r.x0))
		bp.z = float(r.z0) + rd.next() * (float(r.z1) - float(r.z0))
		base[i] = bp
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var idx := PackedInt32Array()
	verts.resize(count * 4)
	uvs.resize(count * 4)
	uv2s.resize(count * 4)
	idx.resize(count * 6)
	var corners := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	for i in count:
		var c: Vector3 = base[i]
		var sd: float = seeds[i]
		for k in 4:
			verts[i * 4 + k] = c
			uvs[i * 4 + k] = corners[k]
			uv2s[i * 4 + k] = Vector2(sd, 0.0)
		var b0: int = i * 4
		idx[i * 6] = b0
		idx[i * 6 + 1] = b0 + 1
		idx[i * 6 + 2] = b0 + 2
		idx[i * 6 + 3] = b0
		idx[i * 6 + 4] = b0 + 2
		idx[i * 6 + 5] = b0 + 3
	var arrs: Array = []
	arrs.resize(Mesh.ARRAY_MAX)
	arrs[Mesh.ARRAY_VERTEX] = verts
	arrs[Mesh.ARRAY_TEX_UV] = uvs
	arrs[Mesh.ARRAY_TEX_UV2] = uv2s
	arrs[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrs)
	var dm := ShaderMaterial.new()
	dm.shader = load("res://shaders/ps1_dust.gdshader")
	dm.set_shader_parameter("albedo_tex", tex["glow"])
	dm.set_shader_parameter("size", 0.03)
	dm.set_shader_parameter("alpha", 0.26)
	dm.set_shader_parameter("tint", Color(0.75, 0.83, 0.78))
	var inst := MeshInstance3D.new()
	inst.mesh = am
	inst.material_override = dm
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	inst.custom_aabb = AABB(Vector3(-24, -2, -14), Vector3(48, 8, 28))
	add_child(inst)


func _build_tv() -> void:
	tv_img = Image.create(16, 12, false, Image.FORMAT_RGBA8)
	tv_img.fill(Color(0.3, 0.36, 0.42, 1.0))
	tv_tex = ImageTexture.create_from_image(tv_img)
	tv_screen_mat = StandardMaterial3D.new()
	tv_screen_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tv_screen_mat.albedo_texture = tv_tex
	tv_screen_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	var screen := MeshInstance3D.new()
	screen.mesh = _quad_mesh(0.72, 0.48)
	screen.material_override = tv_screen_mat
	screen.position = Vector3(14.2, 0.9, 8.59)
	screen.rotation.y = PI
	screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(screen)
	for fx in fixtures:
		if fx.id == "day_tv":
			fx.mat = tv_screen_mat
			fx.base_color = Color(1, 1, 1)


# ------------------------------------------------------------------ runtime
func _flicker(fx: Dictionary, t: float) -> float:
	if fx.dead:
		return 0.0
	if fx.mode == "steady":
		return 1.0
	if fx.mode == "tv":
		var n: float = NoiseX.hash2(int(floor(t * 9.0)), 7, 19)
		return 0.55 + n * 0.6
	var k: int = int(floor(t * 11.0 + float(fx.seed) * 3.1))
	var h: float = NoiseX.hash2(k, fx.seed, 7)
	var buzz: float = 0.88 + 0.12 * sin(t * 43.0 + float(fx.seed))
	if h > 0.8:
		return 0.05 + 0.15 * NoiseX.hash2(k, 99, fx.seed)
	return buzz * (0.7 + 0.3 * NoiseX.hash2(k, 5, fx.seed))


func update(dt: float, g: Game, camera: Camera3D) -> void:
	game = g
	time += dt
	if game.power_on and not power_on_prev:
		surge_t = 2.4
	power_on_prev = game.power_on
	if surge_t > 0.0:
		surge_t = maxf(0.0, surge_t - dt)

	# fixtures
	var cut: bool = game.cut_timer > 0.0
	for fx in fixtures:
		if fx.is_exit:
			fx.disabled = not game.power_on
		var f: float = _flicker(fx, time)
		if game.power_on:
			f = minf(1.15, f * 1.1 + (0.35 * absf(sin(time * 22.0)) if surge_t > 0.0 else 0.0))
		if cut and not fx.is_exit:
			f = 0.0
		if fx.is_exit:
			f = 0.0 if fx.disabled else 1.0
		fx.factor = f
		if fx.light != null:
			fx.light.light_energy = fx.energy * f
		if fx.mat != null:
			var c: Color = fx.base_color
			var m: float = maxf(0.04, f)
			fx.mat.albedo_color = Color(c.r * m, c.g * m, c.b * m, 1.0)

	# exit sign + fuse LED
	var on: bool = game.power_on
	exit_sign_mat.albedo_color = _col(0x28d47a) if on else _col(0x5a0f0c)
	fuse_led_mat.albedo_color = _col(0x2aff6a) if on else _col(0xff2a1a)

	# doors
	for id in game.doors:
		var d: Dictionary = game.doors[id]
		var dn: Dictionary = door_nodes.get(id, {})
		if dn.is_empty():
			continue
		if d.is_exit:
			var target: float = 1.35 if d.is_open else 0.0
			d.angle = float(d.angle) + (target - float(d.angle)) * minf(1.0, dt * 3.5)
			for sl in dn.pivots:
				sl.pivot.rotation.y = -float(sl.s) * float(d.angle) * 0.9
		else:
			d.angle = float(d.angle) + (float(d.target) - float(d.angle)) * minf(1.0, dt * 4.2)
			dn.hinge.rotation.y = float(d.angle)

	# mirror scare ghost
	if game.mirror_scare_serial != mirror_serial_seen:
		mirror_serial_seen = game.mirror_scare_serial
		mirror_active_t = 2.4
		mirror_ghost.visible = true
	if mirror_active_t > 0.0:
		mirror_active_t -= dt
		mirror_mat.set_shader_parameter("alpha", clampf(mirror_active_t / 1.6, 0.0, 1.0))
		if mirror_active_t <= 0.0:
			mirror_ghost.visible = false

	# items: hide when taken, idle bob, billboard glint
	var cam_basis: Basis = camera.global_transform.basis.orthonormalized() if camera != null else Basis.IDENTITY
	for id in item_nodes:
		var inode: Dictionary = item_nodes[id]
		var def: Dictionary = inode.def
		var root: Node3D = inode.root
		if def.taken:
			root.visible = false
			continue
		root.visible = true
		root.position.y = float(inode.base_y) + sin(time * 1.8 + float(inode.base_y) * 3.0) * 0.025
		var glint: MeshInstance3D = inode.glint
		if glint != null and camera != null:
			glint.global_transform.basis = cam_basis

	# TV static
	tv_acc += dt
	if tv_acc > 0.09:
		tv_acc = 0.0
		var kk: int = int(time * 100.0)
		for y in range(12):
			for x in range(16):
				var v: float = NoiseX.hash2(x + kk, y, 999)
				tv_img.set_pixel(x, y, Color(v * 0.7, v * 0.85, v, 1.0))
		tv_tex.update(tv_img)
