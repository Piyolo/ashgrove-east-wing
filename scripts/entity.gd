class_name EntityState
extends RefCounted
## THE MATRON — waypoint-graph stalker logic: observation rules, hunt slow-down, catch distance.

const STALK_SPEED := 0.95
const HUNT_SPEED := 2.85
const HUNT_SLOW_SPEED := 0.55
const CATCH_DIST := 1.05
const OBS_DIST := 19.0

var colliders: Array
var nodes: Array = []     # [{x, z, room}]
var adj: Array = []       # Array[Array[int]]

var x: float = 0.0
var z: float = 0.0
var yaw: float = 0.0
var state: String = "dormant"
var frozen: bool = false
var lit: bool = false
var observed: bool = false
var visible: bool = false
var path: Array = []
var path_i: int = 0
var repath_t: float = 0.0
var anim_t: float = 0.0
var twitch_t: float = 0.0
var twitch_dir: int = 1
var catch_dist: float = CATCH_DIST
var last_move_x: float = 0.0
var last_move_z: float = 0.0


func _init(colliders_ref: Array) -> void:
	colliders = colliders_ref
	_build_graph()


func _build_graph() -> void:
	var corridor_idx: Dictionary = {}
	for cx in range(-20, 21):
		corridor_idx[cx] = _add_node(float(cx), 0.0, "corridor")
	for i in range(40):
		_link(corridor_idx[-20 + i], corridor_idx[-20 + i + 1])
	for r in GData.ROOMS:
		var side: float = -1.0 if r.side == "S" else 1.0
		var c_idx: int = corridor_idx[int(r.doorX)]
		var a: int = _add_node(r.doorX, side * 1.15, "corridor")
		var b: int = _add_node(r.doorX, side * 2.55, r.id)
		var c: int = _add_node(r.doorX, side * (4.6 if side < 0.0 else 6.9), r.id)
		var center: int = _add_node(r.doorX, -6.0 if side < 0.0 else 5.6, r.id)
		_link(c_idx, a)
		_link(a, b)
		_link(b, c)
		_link(c, center)


func _add_node(nx: float, nz: float, room) -> int:
	nodes.append({"x": nx, "z": nz, "room": room})
	adj.append([])
	return nodes.size() - 1


func _link(a: int, b: int) -> void:
	adj[a].append(b)
	adj[b].append(a)


func set_state(new_state: String) -> void:
	state = new_state
	visible = new_state != "dormant"
	if not visible:
		path = []
		path_i = 0


func place(px: float, pz: float, new_state = null) -> void:
	x = px
	z = pz
	path = []
	path_i = 0
	repath_t = 0.0
	if new_state != null:
		set_state(new_state)


func nearest_node(px: float, pz: float) -> int:
	var best: int = 0
	var bd: float = INF
	for i in range(nodes.size()):
		var n: Dictionary = nodes[i]
		var d: float = (n.x - px) * (n.x - px) + (n.z - pz) * (n.z - pz)
		if d < bd:
			bd = d
			best = i
	return best


func find_path(from_idx: int, to_idx: int) -> Array:
	if from_idx == to_idx:
		return [to_idx]
	var prev: Array = []
	prev.resize(nodes.size())
	prev.fill(-1)
	var q: Array = [from_idx]
	prev[from_idx] = from_idx
	var head: int = 0
	while head < q.size():
		var cur: int = q[head]
		head += 1
		if cur == to_idx:
			break
		for nb in adj[cur]:
			if prev[nb] == -1:
				prev[nb] = cur
				q.append(nb)
	if prev[to_idx] == -1:
		return [to_idx]
	var out: Array = []
	var c: int = to_idx
	while c != from_idx:
		out.append(c)
		c = prev[c]
	out.append(from_idx)
	out.reverse()
	return out


func repath(px: float, pz: float) -> void:
	var a: int = nearest_node(x, z)
	var b: int = nearest_node(px, pz)
	path = find_path(a, b)
	path_i = 0
	var first: Dictionary = nodes[path[0]]
	if sqrt((first.x - x) * (first.x - x) + (first.z - z) * (first.z - z)) < 0.3 and path.size() > 1:
		path_i = 1


func pick_far_node(px: float, pz: float, min_dist: float = 9.0, prefer_corridor: bool = true) -> Dictionary:
	var best: int = -1
	var best_score: float = -1.0
	for i in range(nodes.size()):
		var n: Dictionary = nodes[i]
		var d: float = sqrt((n.x - px) * (n.x - px) + (n.z - pz) * (n.z - pz))
		if d < min_dist:
			continue
		var score: float = d + (6.0 if (prefer_corridor and n.room == "corridor") else 0.0)
		score += float((i * 37) % 11) * 0.22
		if score > best_score:
			best_score = score
			best = i
	if best < 0:
		best = nearest_node(px, pz)
	return nodes[best]


func los_blocked(x0: float, z0: float, x1: float, z1: float) -> bool:
	var dx: float = x1 - x0
	var dz: float = z1 - z0
	for c in colliders:
		if not c.active:
			continue
		if c.tag != "wall" and c.tag != "door":
			continue
		var tmin: float = 0.0
		var tmax: float = 1.0
		var ok: bool = true
		for axis in range(2):
			if not ok:
				break
			var o: float = x0 if axis == 0 else z0
			var d: float = dx if axis == 0 else dz
			var lo: float = c.x0 if axis == 0 else c.z0
			var hi: float = c.x1 if axis == 0 else c.z1
			if absf(d) < 1e-6:
				if o < lo or o > hi:
					ok = false
			else:
				var t1: float = (lo - o) / d
				var t2: float = (hi - o) / d
				if t1 > t2:
					var tmp: float = t1
					t1 = t2
					t2 = tmp
				tmin = maxf(tmin, t1)
				tmax = minf(tmax, t2)
				if tmin > tmax:
					ok = false
		if ok and tmax > 0.001 and tmin < 0.999:
			return true
	return false


func is_observed(eye: Vector3, fwd: Vector3) -> bool:
	if not visible:
		return false
	var dx: float = x - eye.x
	var dy: float = 1.25 - eye.y
	var dz: float = z - eye.z
	var dist: float = sqrt(dx * dx + dy * dy + dz * dz)
	if dist > OBS_DIST:
		return false
	var dot: float = (dx * fwd.x + dy * fwd.y + dz * fwd.z) / maxf(0.001, dist)
	var hd: float = sqrt(dx * dx + dz * dz)
	var need: float = 0.35 if hd < 3.0 else 0.62
	if dot < need:
		return false
	return not los_blocked(eye.x, eye.z, x, z)


func dist_to(px: float, pz: float) -> float:
	return sqrt((x - px) * (x - px) + (z - pz) * (z - pz))


## ctx: eye (Vector3), fwd (Vector3, 3D look dir), flash_on (bool), flash_dir (Vector2, horizontal)
func update(dt: float, px: float, pz: float, eye: Vector3, fwd: Vector3, flash_on: bool, flash_dir: Vector2) -> void:
	last_move_x = 0.0
	last_move_z = 0.0
	if state == "dormant":
		frozen = false
		observed = false
		lit = false
		return
	anim_t += dt
	var dist: float = dist_to(px, pz)
	observed = is_observed(eye, fwd)
	lit = false
	var speed: float = 0.0

	if state == "apparition":
		frozen = true
		_face_towards(px, pz, dt, 6.0)
	elif state == "attack":
		frozen = false
		_face_towards(px, pz, dt, 12.0)
		var adx: float = px - x
		var adz: float = pz - z
		var ad: float = maxf(0.001, sqrt(adx * adx + adz * adz))
		var stp: float = minf(ad, 5.5 * dt)
		x += (adx / ad) * stp
		z += (adz / ad) * stp
	elif state == "stalk":
		frozen = observed
		if not frozen:
			speed = STALK_SPEED * (1.6 if dist > 22.0 else 1.0)
			repath_t -= dt
			if repath_t <= 0.0 or path.is_empty():
				repath(px, pz)
				repath_t = 0.6
			_follow_path(dt, speed)
	elif state == "hunt":
		var lit_now: bool = false
		if flash_on and flash_dir.length_squared() > 0.0:
			var ldx: float = x - px
			var ldz: float = z - pz
			var ld: float = maxf(0.001, sqrt(ldx * ldx + ldz * ldz))
			var dot: float = (ldx * flash_dir.x + ldz * flash_dir.y) / ld
			lit_now = ld < 11.5 and dot > 0.8 and not los_blocked(px, pz, x, z)
		lit = lit_now
		frozen = false
		speed = HUNT_SLOW_SPEED if (lit_now and observed) else HUNT_SPEED
		repath_t -= dt
		if repath_t <= 0.0 or path.is_empty():
			repath(px, pz)
			repath_t = 0.45
		_follow_path(dt, speed)

	if absf(last_move_x) > 0.0 or absf(last_move_z) > 0.0:
		var target_yaw: float = atan2(last_move_x, last_move_z)
		yaw = lerp_angle(yaw, target_yaw, minf(1.0, dt * 7.0))

	# twitch animation state
	twitch_t -= dt
	if twitch_t <= 0.0:
		twitch_t = 1.6 + float((int(floor(anim_t * 3.7)) * 29) % 23) * 0.11
		twitch_dir = -twitch_dir if twitch_dir != 0 else 1


func _follow_path(dt: float, speed: float) -> void:
	if path.is_empty():
		return
	if path_i >= path.size():
		path_i = path.size() - 1
	var node: Dictionary = nodes[path[path_i]]
	var dx: float = node.x - x
	var dz: float = node.z - z
	var d: float = sqrt(dx * dx + dz * dz)
	if d < 0.28:
		if path_i < path.size() - 1:
			path_i += 1
			node = nodes[path[path_i]]
			dx = node.x - x
			dz = node.z - z
			d = sqrt(dx * dx + dz * dz)
		else:
			return
	if d < 1e-4:
		return
	var step: float = minf(d, speed * dt)
	last_move_x = dx / d
	last_move_z = dz / d
	x += last_move_x * step
	z += last_move_z * step


func _face_towards(tx: float, tz: float, dt: float, rate: float) -> void:
	var dx: float = tx - x
	var dz: float = tz - z
	if absf(dx) + absf(dz) < 1e-4:
		return
	yaw = lerp_angle(yaw, atan2(dx, dz), minf(1.0, dt * rate))
