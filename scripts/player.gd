class_name PlayerState
extends RefCounted
## First-person controller logic: WASD + sprint/stamina, AABB collision, head bob, footsteps.

const WALK_SPEED := 2.55
const SPRINT_SPEED := 4.35
const ACCEL := 14.0
const RADIUS := 0.3
const STRIDE_WALK := 1.45
const STRIDE_RUN := 1.9

var x: float = -18.6
var z: float = -7.4
var yaw: float = PI
var pitch: float = 0.0
var stamina: float = 100.0
var sprinting: bool = false
var vx: float = 0.0
var vz: float = 0.0
var bob_phase: float = 0.0
var bob_amt: float = 0.0
var step_dist: float = 0.0
var roll: float = 0.0
var moving: bool = false
var exhausted: bool = false
var speed: float = 0.0
var eye_h: float = GData.EYE_H
var keys: Dictionary = {}  # logical: "fwd","back","left","right","sprint"


func reset() -> void:
	x = -18.6
	z = -7.4
	yaw = PI
	pitch = 0.0
	stamina = 100.0
	sprinting = false
	vx = 0.0
	vz = 0.0
	bob_phase = 0.0
	bob_amt = 0.0
	step_dist = 0.0
	roll = 0.0
	moving = false
	exhausted = false
	speed = 0.0
	keys.clear()


func teleport(px: float, pz: float, pyaw: float = NAN, ppitch: float = NAN) -> void:
	x = px
	z = pz
	if not is_nan(pyaw):
		yaw = pyaw
	if not is_nan(ppitch):
		pitch = ppitch
	vx = 0.0
	vz = 0.0


func forward() -> Vector2:
	return Vector2(-sin(yaw), -cos(yaw))


func forward3() -> Vector3:
	# full 3D look direction (matches YXZ camera rotation: yaw around Y, pitch around X)
	var cp: float = cos(pitch)
	return Vector3(-sin(yaw) * cp, sin(pitch), -cos(yaw) * cp)


func eye_pos() -> Vector3:
	return Vector3(x, eye_h, z)


func look(dx: float, dy: float, sens: float = 0.0022) -> void:
	yaw -= dx * sens
	pitch -= dy * sens
	var lim: float = PI / 2.0 - 0.06
	pitch = clampf(pitch, -lim, lim)


func _k(name: String) -> bool:
	return keys.get(name, false)


func update(dt: float, enabled: bool, game) -> bool:
	var fwd: float = 0.0
	var strafe: float = 0.0
	if enabled:
		if _k("fwd"):
			fwd += 1.0
		if _k("back"):
			fwd -= 1.0
		if _k("right"):
			strafe += 1.0
		if _k("left"):
			strafe -= 1.0
	var want_sprint: bool = enabled and _k("sprint") and fwd > 0.0
	if want_sprint and stamina > 0.5 and not exhausted:
		sprinting = true
		stamina = maxf(0.0, stamina - 17.0 * dt)
		if stamina <= 0.5:
			exhausted = true
	else:
		sprinting = false
		stamina = minf(100.0, stamina + (9.0 if moving else 15.0) * dt)
		if exhausted and stamina > 28.0:
			exhausted = false

	var fx: float = -sin(yaw)
	var fz: float = -cos(yaw)
	var rx: float = cos(yaw)
	var rz: float = -sin(yaw)
	var mx: float = fx * fwd + rx * strafe
	var mz: float = fz * fwd + rz * strafe
	var ml: float = sqrt(mx * mx + mz * mz)
	if ml > 1e-4:
		mx /= ml
		mz /= ml
	var max_speed: float = SPRINT_SPEED if sprinting else WALK_SPEED
	var tvx: float = mx * max_speed
	var tvz: float = mz * max_speed
	var a: float = minf(1.0, dt * ACCEL)
	vx += (tvx - vx) * a
	vz += (tvz - vz) * a
	if absf(vx) < 0.01 and absf(vz) < 0.01 and ml < 1e-4:
		vx = 0.0
		vz = 0.0
	var dx: float = vx * dt
	var dz: float = vz * dt
	var res: Vector2 = game.resolve_move(x, z, dx, dz, RADIUS)
	var nx: float = res.x
	var nz: float = res.y
	if absf(nx - (x + dx)) > 1e-5:
		vx *= 0.2
	if absf(nz - (z + dz)) > 1e-5:
		vz *= 0.2
	var moved: float = sqrt((nx - x) * (nx - x) + (nz - z) * (nz - z))
	x = nx
	z = nz
	speed = moved / maxf(dt, 1e-4)
	moving = moved > 0.0005

	var stepped: bool = false
	if moving:
		bob_phase += moved * (2.6 if sprinting else 3.4)
		step_dist += moved
		var stride: float = STRIDE_RUN if sprinting else STRIDE_WALK
		if step_dist >= stride:
			step_dist -= stride
			stepped = true
			if game.audio != null:
				game.audio.step(GData.surface_at(x, z), sprinting)
		bob_amt += (1.0 - bob_amt) * minf(1.0, dt * 8.0)
	else:
		bob_amt += (0.0 - bob_amt) * minf(1.0, dt * 6.0)
	roll = sin(bob_phase) * 0.007 * bob_amt
	return stepped


func apply_camera(camera: Camera3D) -> void:
	var bob_y: float = sin(bob_phase * 2.0) * 0.028 * bob_amt
	var bob_x: float = cos(bob_phase) * 0.022 * bob_amt
	var rx: float = cos(yaw)
	var rz: float = -sin(yaw)
	camera.position = Vector3(x + rx * bob_x, eye_h + bob_y, z + rz * bob_x)
	camera.rotation = Vector3(pitch, yaw, roll + sin(bob_phase) * 0.006 * bob_amt)
