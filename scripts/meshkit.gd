class_name MeshKit
extends RefCounted
## Accumulates procedural geometry into per-(region, material) batches and turns
## them into ArrayMesh surfaces. Batching per region keeps light culling tight.
## All faces are passed CCW as seen from outside; _tri() reverses to Godot's
## clockwise front-face winding.

var _st: Dictionary = {}
var _keys: Array = []
var tri_count: int = 0


func _tool(region: String, mat: String) -> SurfaceTool:
	var key: String = region + "|" + mat
	var st: SurfaceTool = _st.get(key)
	if st == null:
		st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_st[key] = st
		_keys.append(key)
	return st


func _tri(region: String, mat: String, a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3, ua: Vector2, ub: Vector2, uc: Vector2) -> void:
	var st: SurfaceTool = _tool(region, mat)
	st.set_normal(na); st.set_uv(ua); st.add_vertex(a)
	st.set_normal(nc); st.set_uv(uc); st.add_vertex(c)
	st.set_normal(nb); st.set_uv(ub); st.add_vertex(b)
	tri_count += 1


func _quad(region: String, mat: String, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, n: Vector3, u0: Vector2, u1: Vector2, u2: Vector2, u3: Vector2) -> void:
	_tri(region, mat, p0, p1, p2, n, n, n, u0, u1, u2)
	_tri(region, mat, p0, p2, p3, n, n, n, u0, u2, u3)


## Axis-aligned (or euler-rotated about its center) box with per-face UVs in meters/tile.
## opts: tile (float), ry, rx, rz (radians), uv_off (Vector2), skip (Array of "+x","-x","+y","-y","+z","-z")
func box(region: String, mat: String, w: float, h: float, d: float, cx: float, cy: float, cz: float, opts: Dictionary = {}) -> void:
	var tile: float = float(opts.get("tile", GData.TILE.get(mat, 1.0)))
	var uv_off: Vector2 = opts.get("uv_off", Vector2.ZERO)
	var skip: Array = opts.get("skip", [])
	var has_rot: bool = opts.has("ry") or opts.has("rx") or opts.has("rz")
	var basis := Basis.IDENTITY
	if has_rot:
		basis = Basis.from_euler(Vector3(float(opts.get("rx", 0.0)), float(opts.get("ry", 0.0)), float(opts.get("rz", 0.0))))
	var c := Vector3(cx, cy, cz)
	var hx: float = w * 0.5
	var hy: float = h * 0.5
	var hz: float = d * 0.5
	var inv: float = 1.0 / tile
	# face definitions: name, normal, corners (CCW from outside), uv fn -> Vector2
	# +X
	if not skip.has("+x"):
		var n: Vector3 = basis * Vector3(1, 0, 0)
		var ps := [Vector3(hx, -hy, hz), Vector3(hx, -hy, -hz), Vector3(hx, hy, -hz), Vector3(hx, hy, hz)]
		var us := [Vector2(-hz, hy) * inv, Vector2(hz, hy) * inv, Vector2(hz, -hy) * inv, Vector2(-hz, -hy) * inv]
		_quad_xf(region, mat, ps, us, n, basis, c, uv_off)
	if not skip.has("-x"):
		var n: Vector3 = basis * Vector3(-1, 0, 0)
		var ps := [Vector3(-hx, -hy, -hz), Vector3(-hx, -hy, hz), Vector3(-hx, hy, hz), Vector3(-hx, hy, -hz)]
		var us := [Vector2(-hz, hy) * inv, Vector2(hz, hy) * inv, Vector2(hz, -hy) * inv, Vector2(-hz, -hy) * inv]
		_quad_xf(region, mat, ps, us, n, basis, c, uv_off)
	if not skip.has("+y"):
		var n: Vector3 = basis * Vector3(0, 1, 0)
		var ps := [Vector3(-hx, hy, hz), Vector3(hx, hy, hz), Vector3(hx, hy, -hz), Vector3(-hx, hy, -hz)]
		var us := [Vector2(-hx, hz) * inv, Vector2(hx, hz) * inv, Vector2(hx, -hz) * inv, Vector2(-hx, -hz) * inv]
		_quad_xf(region, mat, ps, us, n, basis, c, uv_off)
	if not skip.has("-y"):
		var n: Vector3 = basis * Vector3(0, -1, 0)
		var ps := [Vector3(-hx, -hy, -hz), Vector3(hx, -hy, -hz), Vector3(hx, -hy, hz), Vector3(-hx, -hy, hz)]
		var us := [Vector2(-hx, -hz) * inv, Vector2(hx, -hz) * inv, Vector2(hx, hz) * inv, Vector2(-hx, hz) * inv]
		_quad_xf(region, mat, ps, us, n, basis, c, uv_off)
	if not skip.has("+z"):
		var n: Vector3 = basis * Vector3(0, 0, 1)
		var ps := [Vector3(-hx, -hy, hz), Vector3(hx, -hy, hz), Vector3(hx, hy, hz), Vector3(-hx, hy, hz)]
		var us := [Vector2(-hx, hy) * inv, Vector2(hx, hy) * inv, Vector2(hx, -hy) * inv, Vector2(-hx, -hy) * inv]
		_quad_xf(region, mat, ps, us, n, basis, c, uv_off)
	if not skip.has("-z"):
		var n: Vector3 = basis * Vector3(0, 0, -1)
		var ps := [Vector3(hx, -hy, -hz), Vector3(-hx, -hy, -hz), Vector3(-hx, hy, -hz), Vector3(hx, hy, -hz)]
		var us := [Vector2(-hx, hy) * inv, Vector2(hx, hy) * inv, Vector2(hx, -hy) * inv, Vector2(-hx, -hy) * inv]
		_quad_xf(region, mat, ps, us, n, basis, c, uv_off)


func _quad_xf(region: String, mat: String, ps: Array, us: Array, n: Vector3, basis: Basis, c: Vector3, uv_off: Vector2) -> void:
	_quad(region, mat,
		basis * ps[0] + c, basis * ps[1] + c, basis * ps[2] + c, basis * ps[3] + c,
		n, us[0] + uv_off, us[1] + uv_off, us[2] + uv_off, us[3] + uv_off)


## Horizontal quad spanning world coordinates (floors / ceilings), UV in meters/tile.
## up=true faces +Y (floor), up=false faces -Y (ceiling).
func slab_quad(region: String, mat: String, x0: float, x1: float, z0: float, z1: float, y: float, tile: float = -1.0, up: bool = true, flip_u: bool = false) -> void:
	var t: float = tile if tile > 0.0 else float(GData.TILE.get(mat, 1.0))
	var inv: float = 1.0 / t
	if up:
		var p0 := Vector3(x0, y, z1)
		var p1 := Vector3(x1, y, z1)
		var p2 := Vector3(x1, y, z0)
		var p3 := Vector3(x0, y, z0)
		_quad(region, mat, p0, p1, p2, p3, Vector3(0, 1, 0),
			Vector2(x0, z1) * inv, Vector2(x1, z1) * inv, Vector2(x1, z0) * inv, Vector2(x0, z0) * inv)
	else:
		var p0 := Vector3(x0, y, z0)
		var p1 := Vector3(x1, y, z0)
		var p2 := Vector3(x1, y, z1)
		var p3 := Vector3(x0, y, z1)
		_quad(region, mat, p0, p1, p2, p3, Vector3(0, -1, 0),
			Vector2(x0, z0) * inv, Vector2(x1, z0) * inv, Vector2(x1, z1) * inv, Vector2(x0, z1) * inv)


## Vertical quad on an X-aligned plane (normal ±Z), spanning world x/y with UV in meters/tile.
func wall_quad_z(region: String, mat: String, x0: float, x1: float, y0: float, y1: float, z: float, facing_pos_z: bool, tile: float = -1.0, uv_off: Vector2 = Vector2.ZERO) -> void:
	var t: float = tile if tile > 0.0 else float(GData.TILE.get(mat, 1.0))
	var inv: float = 1.0 / t
	var v0: float = -y0 * inv
	var v1: float = -y1 * inv
	if facing_pos_z:
		_quad(region, mat, Vector3(x0, y0, z), Vector3(x1, y0, z), Vector3(x1, y1, z), Vector3(x0, y1, z), Vector3(0, 0, 1),
			Vector2(x0 * inv, v0) + uv_off, Vector2(x1 * inv, v0) + uv_off, Vector2(x1 * inv, v1) + uv_off, Vector2(x0 * inv, v1) + uv_off)
	else:
		_quad(region, mat, Vector3(x1, y0, z), Vector3(x0, y0, z), Vector3(x0, y1, z), Vector3(x1, y1, z), Vector3(0, 0, -1),
			Vector2(-x1 * inv, v0) + uv_off, Vector2(-x0 * inv, v0) + uv_off, Vector2(-x0 * inv, v1) + uv_off, Vector2(-x1 * inv, v1) + uv_off)


## Vertical quad on a Z-aligned plane (normal ±X).
func wall_quad_x(region: String, mat: String, z0: float, z1: float, y0: float, y1: float, x: float, facing_pos_x: bool, tile: float = -1.0, uv_off: Vector2 = Vector2.ZERO) -> void:
	var t: float = tile if tile > 0.0 else float(GData.TILE.get(mat, 1.0))
	var inv: float = 1.0 / t
	var v0: float = -y0 * inv
	var v1: float = -y1 * inv
	if facing_pos_x:
		_quad(region, mat, Vector3(x, y0, z1), Vector3(x, y0, z0), Vector3(x, y1, z0), Vector3(x, y1, z1), Vector3(1, 0, 0),
			Vector2(-z1 * inv, v0) + uv_off, Vector2(-z0 * inv, v0) + uv_off, Vector2(-z0 * inv, v1) + uv_off, Vector2(-z1 * inv, v1) + uv_off)
	else:
		_quad(region, mat, Vector3(x, y0, z0), Vector3(x, y0, z1), Vector3(x, y1, z1), Vector3(x, y1, z0), Vector3(-1, 0, 0),
			Vector2(z0 * inv, v0) + uv_off, Vector2(z1 * inv, v0) + uv_off, Vector2(z1 * inv, v1) + uv_off, Vector2(z0 * inv, v1) + uv_off)


## Vertical plane facing +Z before rotation, centered at (cx,cy,cz), size w x h.
## opts: tile OR uv_rect [u0,v0,u1,v1], ry, rx, rz, two_sided (bool)
func panel(region: String, mat: String, w: float, h: float, cx: float, cy: float, cz: float, opts: Dictionary = {}) -> void:
	var basis := Basis.from_euler(Vector3(float(opts.get("rx", 0.0)), float(opts.get("ry", 0.0)), float(opts.get("rz", 0.0))))
	var c := Vector3(cx, cy, cz)
	var hx: float = w * 0.5
	var hy: float = h * 0.5
	var u0: float = 0.0
	var v0: float = 1.0
	var u1: float = 1.0
	var v1: float = 0.0
	if opts.has("uv_rect"):
		var r: Array = opts.uv_rect
		u0 = r[0]; v0 = r[1]; u1 = r[2]; v1 = r[3]
	else:
		var t: float = float(opts.get("tile", GData.TILE.get(mat, 1.0)))
		u0 = 0.0; v0 = h / t; u1 = w / t; v1 = 0.0
	var n: Vector3 = basis * Vector3(0, 0, 1)
	var p0: Vector3 = basis * Vector3(-hx, -hy, 0) + c
	var p1: Vector3 = basis * Vector3(hx, -hy, 0) + c
	var p2: Vector3 = basis * Vector3(hx, hy, 0) + c
	var p3: Vector3 = basis * Vector3(-hx, hy, 0) + c
	_quad(region, mat, p0, p1, p2, p3, n, Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1))
	if opts.get("two_sided", false):
		var p0b: Vector3 = basis * Vector3(hx, -hy, 0) + c
		var p1b: Vector3 = basis * Vector3(-hx, -hy, 0) + c
		var p2b: Vector3 = basis * Vector3(-hx, hy, 0) + c
		var p3b: Vector3 = basis * Vector3(hx, hy, 0) + c
		_quad(region, mat, p0b, p1b, p2b, p3b, -n, Vector2(u1, v0), Vector2(u0, v0), Vector2(u0, v1), Vector2(u1, v1))


## Horizontal plane facing +Y (or -Y when up=false), centered at (cx,cy,cz), size w x d.
func panel_h(region: String, mat: String, w: float, d: float, cx: float, cy: float, cz: float, opts: Dictionary = {}) -> void:
	var ry: float = float(opts.get("ry", 0.0))
	var basis := Basis.from_euler(Vector3(float(opts.get("rx", 0.0)), ry, float(opts.get("rz", 0.0))))
	var c := Vector3(cx, cy, cz)
	var hx: float = w * 0.5
	var hz: float = d * 0.5
	var uvr: Array = opts.get("uv_rect", [0.0, 1.0, 1.0, 0.0])
	var up: bool = opts.get("up", true)
	if up:
		var p0: Vector3 = basis * Vector3(-hx, 0, hz) + c
		var p1: Vector3 = basis * Vector3(hx, 0, hz) + c
		var p2: Vector3 = basis * Vector3(hx, 0, -hz) + c
		var p3: Vector3 = basis * Vector3(-hx, 0, -hz) + c
		var n: Vector3 = basis * Vector3(0, 1, 0)
		_quad(region, mat, p0, p1, p2, p3, n, Vector2(uvr[0], uvr[3]), Vector2(uvr[2], uvr[3]), Vector2(uvr[2], uvr[1]), Vector2(uvr[0], uvr[1]))
	else:
		var p0: Vector3 = basis * Vector3(-hx, 0, -hz) + c
		var p1: Vector3 = basis * Vector3(hx, 0, -hz) + c
		var p2: Vector3 = basis * Vector3(hx, 0, hz) + c
		var p3: Vector3 = basis * Vector3(-hx, 0, hz) + c
		var n: Vector3 = basis * Vector3(0, -1, 0)
		_quad(region, mat, p0, p1, p2, p3, n, Vector2(uvr[0], uvr[1]), Vector2(uvr[2], uvr[1]), Vector2(uvr[2], uvr[3]), Vector2(uvr[0], uvr[3]))


## Vertical cylinder along Y. base_y is the bottom; r_top/r_bot radii; caps optional.
func cylinder(region: String, mat: String, r_top: float, r_bot: float, h: float, segs: int, cx: float, base_y: float, cz: float, opts: Dictionary = {}) -> void:
	var tile: float = float(opts.get("tile", GData.TILE.get(mat, 1.0)))
	var inv: float = 1.0 / tile
	var caps: bool = opts.get("caps", true)
	var hh: float = h * 0.5
	var cy: float = base_y + hh
	var r_avg: float = (r_top + r_bot) * 0.5
	var slope: float = (r_bot - r_top) / maxf(h, 0.001)
	var seg_u: float = (TAU * r_avg * inv) / float(segs)
	for i in range(segs):
		var a0: float = TAU * float(i) / float(segs)
		var a1: float = TAU * float(i + 1) / float(segs)
		var s0: float = sin(a0); var c0: float = cos(a0)
		var s1: float = sin(a1); var c1: float = cos(a1)
		var n0 := Vector3(s0, slope, c0).normalized()
		var n1 := Vector3(s1, slope, c1).normalized()
		var b0 := Vector3(cx + s0 * r_bot, base_y, cz + c0 * r_bot)
		var b1 := Vector3(cx + s1 * r_bot, base_y, cz + c1 * r_bot)
		var t1 := Vector3(cx + s1 * r_top, base_y + h, cz + c1 * r_top)
		var t0 := Vector3(cx + s0 * r_top, base_y + h, cz + c0 * r_top)
		var u0: float = float(i) * seg_u
		var u1: float = float(i + 1) * seg_u
		var v0: float = h * inv
		_tri(region, mat, b0, b1, t1, n0, n1, n1, Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, 0.0))
		_tri(region, mat, b0, t1, t0, n0, n1, n0, Vector2(u0, v0), Vector2(u1, 0.0), Vector2(u0, 0.0))
		if caps:
			if r_top > 0.001:
				var ct := Vector3(cx, base_y + h, cz)
				_tri(region, mat, ct, t0, t1, Vector3(0, 1, 0), Vector3(0, 1, 0), Vector3(0, 1, 0),
					Vector2(0.5, 0.5), Vector2(0.5 + s0 * r_top * inv, 0.5 + c0 * r_top * inv), Vector2(0.5 + s1 * r_top * inv, 0.5 + c1 * r_top * inv))
			if r_bot > 0.001:
				var cb := Vector3(cx, base_y, cz)
				_tri(region, mat, cb, b1, b0, Vector3(0, -1, 0), Vector3(0, -1, 0), Vector3(0, -1, 0),
					Vector2(0.5, 0.5), Vector2(0.5 + s1 * r_bot * inv, 0.5 + c1 * r_bot * inv), Vector2(0.5 + s0 * r_bot * inv, 0.5 + c0 * r_bot * inv))


## Commits all batches into MeshInstance3D nodes under parent. materials: mat name -> Material
func commit(parent: Node3D, materials: Dictionary) -> Array:
	var insts: Array = []
	for key in _keys:
		var st: SurfaceTool = _st[key]
		var mesh: ArrayMesh = st.commit()
		var mat_name: String = key.split("|")[1]
		var mi := MeshInstance3D.new()
		mi.name = "Batch_" + key.replace("|", "_")
		mi.mesh = mesh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m: Material = materials.get(mat_name)
		if m == null:
			push_warning("MeshKit: missing material " + mat_name)
		else:
			mesh.surface_set_material(0, m)
			mi.material_override = m
		parent.add_child(mi)
		insts.append(mi)
	return insts
