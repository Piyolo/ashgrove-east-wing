class_name EntityView
extends Node3D
## Visual model of The Matron (low-poly PS1-style figure) synced to EntityState each frame.

var head: Node3D
var arms: Array = []
var body_root: Node3D
var arm_base_x: Array = [-0.42, -0.42]
var arm_base_z: Array = [-0.1, 0.1]

static func _mat_tex(tex: Texture2D, col: Color, emis: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.albedo_color = col
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.roughness = 1.0
	m.metallic = 0.0
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.emission_enabled = true
	m.emission = emis
	m.emission_energy_multiplier = 1.0
	return m


static func _mat_flat(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.set("disable_fog", true)
	return m


static func _mi(parent: Node, mesh: Mesh, mat: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


static func _box(w: float, h: float, d: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(w, h, d)
	return b


static func _quad(w: float, h: float) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(w, h)
	return q


func build(tex: Dictionary) -> void:
	var gown_tex: Texture2D = tex.get("gown")
	var face_tex: Texture2D = tex.get("face")
	var gown_mat := _mat_tex(gown_tex, Color("e4e0d2"), Color("14161a"))
	var skin_mat := _mat_tex(gown_tex, Color("d8d2c2"), Color("15151a"))
	var gown_side := _mat_tex(gown_tex, Color("a8a498"), Color("0a0c10"))
	var face_mat := _mat_tex(face_tex, Color("d6d6c8"), Color.BLACK)
	face_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	face_mat.emission_enabled = false
	face_mat.set("disable_fog", true)
	var hair_mat := _mat_flat(Color("08090b"))
	var eye_mat := _mat_flat(Color("e9f2dc"))

	body_root = Node3D.new()
	body_root.name = "Body"
	body_root.scale = Vector3(1.0, 1.0, 0.72)
	add_child(body_root)

	var segs := 7
	var c_low := CylinderMesh.new()
	c_low.top_radius = 0.355
	c_low.bottom_radius = 0.46
	c_low.height = 0.72
	c_low.radial_segments = segs
	c_low.rings = 1
	_mi(body_root, c_low, gown_mat, Vector3(0, 0.36, 0))

	var c_mid := CylinderMesh.new()
	c_mid.top_radius = 0.25
	c_mid.bottom_radius = 0.355
	c_mid.height = 0.44
	c_mid.radial_segments = segs
	c_mid.rings = 1
	_mi(body_root, c_mid, gown_mat, Vector3(0, 0.94, 0))

	var c_up := CylinderMesh.new()
	c_up.top_radius = 0.13
	c_up.bottom_radius = 0.25
	c_up.height = 0.30
	c_up.radial_segments = segs
	c_up.rings = 1
	_mi(body_root, c_up, gown_mat, Vector3(0, 1.31, 0))

	var hem := CylinderMesh.new()
	hem.top_radius = 0.47
	hem.bottom_radius = 0.5
	hem.height = 0.1
	hem.radial_segments = segs
	hem.rings = 1
	hem.cap_top = false
	hem.cap_bottom = false
	_mi(body_root, hem, gown_side, Vector3(0, 0.04, 0))

	# shoulders sit on the un-squashed group level
	_mi(self, _box(0.46, 0.12, 0.2), gown_mat, Vector3(0, 1.44, 0))

	# --- head ---
	head = Node3D.new()
	head.name = "Head"
	head.position = Vector3(0, 1.68, 0.02)
	head.rotation = Vector3(-0.06, 0.0, 0.13)
	add_child(head)
	_mi(head, _box(0.1, 0.16, 0.1), skin_mat, Vector3(0, -0.14, 0))
	_mi(head, _box(0.24, 0.36, 0.25), hair_mat, Vector3.ZERO)
	_mi(head, _box(0.2, 0.32, 0.02), gown_side, Vector3(0, 0, 0.0))
	_mi(head, _quad(0.24, 0.36), face_mat, Vector3(0, 0, 0.128))
	# long black hair falling past the shoulders
	_mi(head, _box(0.07, 0.82, 0.22), hair_mat, Vector3(-0.155, -0.2, -0.03))
	_mi(head, _box(0.07, 0.9, 0.22), hair_mat, Vector3(0.155, -0.24, -0.03))
	_mi(head, _box(0.3, 1.0, 0.06), hair_mat, Vector3(0, -0.3, -0.145))
	_mi(head, _box(0.275, 0.07, 0.285), hair_mat, Vector3(0, 0.2, -0.02))
	# pale eye glints
	for s in [-1.0, 1.0]:
		_mi(head, _quad(0.028, 0.022), eye_mat, Vector3(s * 0.058, 0.045, 0.131))

	# --- arms ---
	for s in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(s * 0.24, 1.4, 0.02)
		arm.rotation = Vector3(-0.42, 0.0, s * 0.1)
		add_child(arm)
		_mi(arm, _box(0.1, 0.56, 0.1), gown_mat, Vector3(0, -0.28, 0))
		_mi(arm, _box(0.055, 0.46, 0.055), skin_mat, Vector3(0, -0.78, 0))
		_mi(arm, _box(0.075, 0.2, 0.045), skin_mat, Vector3(0, -1.08, 0))
		for f in [-1.0, 0.0, 1.0]:
			_mi(arm, _box(0.016, 0.17, 0.02), skin_mat, Vector3(f * 0.022, -1.24, 0.0), Vector3(0.12, 0, 0))
		arms.append(arm)
	visible = false


func sync(e: EntityState) -> void:
	var vis: bool = e.state != "dormant"
	visible = vis
	if not vis:
		position = Vector3(0, 0, -60)
		return
	var hunt: bool = e.state == "hunt"
	var attack: bool = e.state == "attack"
	position = Vector3(e.x, sin(e.anim_t * 2.1) * 0.018 + (0.02 if hunt else 0.0), e.z)
	rotation = Vector3(0.07 if hunt else 0.0, e.yaw, 0.0)
	var sway: float = sin(e.anim_t * 2.6) * 0.09
	arms[0].rotation = Vector3(-0.42 + sway + (-1.2 if attack else 0.0), 0.0, arm_base_z[0])
	arms[1].rotation = Vector3(-0.42 - sway + (-1.2 if attack else 0.0), 0.0, arm_base_z[1])
	var tdir: float = float(e.twitch_dir) if e.twitch_dir != 0 else 1.0
	var tz: float = 0.13 + clampf(e.twitch_t, 0.0, 0.3) * 0.5 * tdir * 0.4
	var tx: float = -0.06 + (0.06 if hunt else 0.0) + sin(e.anim_t * 1.3) * 0.03
	head.rotation = Vector3(tx, 0.0, tz)
