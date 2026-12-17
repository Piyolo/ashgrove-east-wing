extends SceneTree
## Headless logic/gameplay verification for ASHGROVE: EAST WING (Godot 4).
## Run: godot --headless --path <project> --script res://tests/test_game.gd
## Mirrors the browser verification script: state machine, movement/collision, doors, inventory,
## scripted events, fuse box -> power -> hunt, exit/win, entity AI rules, death, restart, pause.

class StubAudio:
	var calls: Array = []
	func init(): calls.append("init"); return true
	func update(_dt): pass
	func click(): pass
	func pickup(): pass
	func creak(): pass
	func slam(_pan = 0.0): pass
	func stinger(_kind = "spot"): pass
	func whisper(_pan = 0.0, _dur = 1.2): pass
	func alarm(): pass
	func drip(): pass
	func step(_surface, _running): calls.append("step"); pass
	func set_growl(_lvl, _pitch = 1.0): pass
	func set_fear(_f): pass
	func set_muted(_m): pass
	func chapter(): calls.append("chapter")
	func tape(): calls.append("tape")
	func locket(): calls.append("locket")
	func vision(): calls.append("vision")
	func ending(kind = "leave"): calls.append("ending:" + str(kind))

var g: Game
var sa: StubAudio
var results: Array = []
var PI_VAL: float = PI


func _initialize() -> void:
	var epath: String = "user://test_endings.json"
	if FileAccess.file_exists(epath):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(epath))
	g = Game.new()
	g.endings_file = epath
	g.endings_seen = {}
	g.endings_persist = true
	sa = StubAudio.new()
	g.audio = sa
	_run_all()
	var passed: int = 0
	for r in results:
		if r.pass:
			passed += 1
	print("\n==== SUMMARY: %d/%d checks passed ====" % [passed, results.size()])
	var report := {"checks_passed": passed, "checks_total": results.size(), "failed": results.filter(func(r): return not r.pass), "checks": results}
	var f := FileAccess.open("res://tests/test_report.json", FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(report, "  "))
		f.close()
	quit(0 if passed == results.size() else 1)


# ------------------------------------------------------------------ helpers
func check(name: String, cond: bool, detail = "") -> bool:
	results.append({"name": name, "pass": cond, "detail": str(detail)})
	print(("PASS " if cond else "FAIL ") + name + (("  :: " + str(detail)) if str(detail) != "" else ""))
	return cond


func snap() -> Dictionary:
	var inv: Dictionary = g.inv
	var e: EntityState = g.entity
	var p: PlayerState = g.player
	var doors_out := {}
	for id in g.doors:
		var d: Dictionary = g.doors[id]
		doors_out[id] = {"open": d.is_open, "locked": d.locked}
	var taken: Array = []
	for it in g.items:
		if it.taken:
			taken.append(it.id)
	return {
		"state": g.state,
		"time": g.time,
		"player": {"x": p.x, "z": p.z, "yaw": p.yaw, "pitch": p.pitch, "stamina": p.stamina},
		"inv": inv.duplicate(),
		"objective": g.objective(),
		"prompt": g.prompt,
		"fear": g.fear,
		"cut_timer": g.cut_timer,
		"power_on": g.power_on,
		"exit_unlocked": not g.doors.exit.locked,
		"exit_open": g.doors.exit.is_open,
		"doors": doors_out,
		"items_taken": taken,
		"note": (g.note.id if g.note != null else null),
		"entity": {"x": e.x, "z": e.z, "state": e.state, "frozen": e.frozen, "observed": e.observed, "lit": e.lit, "visible": e.state != "dormant", "dist": e.dist_to(p.x, p.z)},
		"death_t": g.death_t,
		"kills": g.kills,
		"win_t": g.win_t,
		"hint": (g.hint_text if g.hint_t > 0.0 else ""),
		"ev": g.ev.duplicate(),
		"chapter": g.chapter,
		"card_t": g.card_t,
		"narr": (g.narr_text if g.narr_t > 0.0 else ""),
		"ending": g.ending_id,
	}


func step(n: int = 1, dt: float = 1.0 / 30.0) -> Dictionary:
	for i in n:
		g.update(dt)
	return snap()


func tele(x: float, z: float, yaw: float = NAN, pitch: float = NAN) -> void:
	g.player.teleport(x, z, yaw, pitch)


func look(yaw: float, pitch: float = 0.0) -> void:
	g.player.yaw = yaw
	g.player.pitch = pitch


func keys(arr: Array) -> void:
	g.player.keys.clear()
	for k in arr:
		g.player.keys[k] = true


func press(code: String) -> void:
	match code:
		"KeyF":
			g.toggle_flashlight()
		"KeyE":
			g.interact()
		"Escape":
			if g.state == "reading":
				g.close_note()
			elif g.state == "playing" or g.state == "paused":
				g.toggle_pause()
		"KeyR":
			if g.state != "title":
				g.restart()
		"Enter":
			if g.state == "title":
				g.start()
			elif g.state == "dead" or g.state == "won":
				g.restart()


func place_entity(x: float, z: float, st: String = "stalk") -> void:
	g.entity.place(x, z, st)


func restart() -> void:
	g.restart()
	step(1)


# ------------------------------------------------------------------ test body
func _run_all() -> void:
	# ---------------- boot / title
	check("title state on load", g.state == "title", g.state)
	check("title objective = find light", "light" in g.objective().to_lower(), g.objective())
	check("world state built (walls, 8 doors, 11 items)", g.colliders.size() > 20 and g.doors.size() == 8 and g.items.size() == 11, "colliders=%d doors=%d items=%d" % [g.colliders.size(), g.doors.size(), g.items.size()])
	check("story data: 5 chapters, 3 endings", Story.CHAPTERS.size() == 5 and Story.ENDING_IDS.size() == 3, [Story.CHAPTERS.size(), Story.ENDING_IDS.size()])
	var t_title: float = g.time
	step(10)
	check("title does not advance sim clock", g.time == t_title and g.state == "title", g.time)

	# ---------------- start
	check("start() from title", g.start() is bool and g.state == "playing", g.state)
	var s: Dictionary = step(2)
	check("start -> playing", s.state == "playing", s.state)
	check("audio.init called on start", sa.calls.has("init"), str(sa.calls))
	check("spawn in intake cell", absf(s.player.x + 18.6) < 0.01 and absf(s.player.z + 7.4) < 0.01, s.player)
	check("initial objective = find light", "light" in str(s.objective).to_lower(), s.objective)
	check("start opens Chapter I card", s.chapter == 0 and s.card_t > 0.0 and sa.calls.has("chapter"), [s.chapter, s.card_t])

	# ---------------- movement / sprint / collision
	tele(-18.6, -7.4, PI_VAL, 0.0)
	keys(["fwd"])
	var s1: Dictionary = step(30)
	keys([])
	var walk: float = sqrt(pow(s1.player.x + 18.6, 2.0) + pow(s1.player.z + 7.4, 2.0))
	check("WASD forward moves player", walk > 0.8, "walked %.2fm in 1s facing door" % walk)
	tele(-19.5, -4.0, PI_VAL / 2.0, 0.0)
	keys(["fwd"])
	var s2: Dictionary = step(60)
	keys([])
	var blocked_x: float = s2.player.x
	check("collision: west wall stops player", blocked_x > -20.68 and blocked_x < -20.55, "x=%.3f (wall inner face -20.9 + radius 0.3)" % blocked_x)
	tele(-18.6, -7.4, PI_VAL, 0.0)
	step(1)
	keys(["fwd", "sprint"])
	var s3: Dictionary = step(30)
	keys(["fwd"])
	var s4: Dictionary = step(30)
	keys([])
	check("sprint drains stamina", s3.player.stamina < 95.0, "stamina=%.1f" % s3.player.stamina)
	tele(-18.6, -7.4, PI_VAL, 0.0)
	step(1)
	keys(["fwd"])
	var sa_s: Dictionary = step(30)
	keys([])
	tele(-18.6, -7.4, PI_VAL, 0.0)
	step(1)
	keys(["fwd", "sprint"])
	var sb_s: Dictionary = step(30)
	keys([])
	var d_walk: float = sqrt(pow(sa_s.player.x + 18.6, 2.0) + pow(sa_s.player.z + 7.4, 2.0))
	var d_sprint: float = sqrt(pow(sb_s.player.x + 18.6, 2.0) + pow(sb_s.player.z + 7.4, 2.0))
	check("sprint is faster than walk", d_sprint > d_walk * 1.25, "walk %.2fm vs sprint %.2fm (incl. accel)" % [d_walk, d_sprint])
	var sb2: Dictionary = step(60)
	check("stamina regenerates after sprint", sb2.player.stamina > sb_s.player.stamina, "%.1f -> %.1f" % [sb_s.player.stamina, sb2.player.stamina])

	# ---------------- doors
	restart()
	tele(-18.0, -2.45, PI_VAL, 0.0)
	s = step(2)
	check("prompt: intake door", "Open Intake Cell Door" in str(s.prompt), s.prompt)
	var r = g.interact()
	step(2)
	s = snap()
	check("open intake door", s.doors.intake.open == true and r != null and r.kind == "door", s.doors.intake)
	step(25)
	keys(["fwd"])
	s = step(45)
	keys([])
	check("walk through opened door into corridor", s.player.z > -0.9, "z=%.2f" % s.player.z)
	check("corridor scripted event fired on entry", s.ev.corridor == true, s.ev)
	check("corridor apparition placed while event runs", s.entity.state == "apparition" or s.entity.state == "stalk", s.entity)
	tele(-18.0, -0.75, 0.0, 0.0)
	step(3)
	r = g.interact()
	step(1)
	s = snap()
	check("close door again", s.doors.intake.open == false, s.doors.intake)
	tele(4.0, -0.85, 0.0, 0.0)
	s = step(2)
	check("prompt: locked treatment door", "Locked" in str(s.prompt) and "Ward Key" in str(s.prompt), s.prompt)
	r = g.interact()
	s = snap()
	check("locked door refuses to open", r != null and r.get("locked", false) == true and s.doors.treatment.open == false and s.doors.treatment.locked == true, r)
	tele(20.4, 0.0, -PI_VAL / 2.0, 0.0)
	s = step(2)
	check("prompt: exit door locked (no power)", "locked" in str(s.prompt).to_lower(), s.prompt)
	r = g.interact()
	s = snap()
	check("exit door locked before power", r != null and r.get("locked", false) == true and s.exit_open == false and s.exit_unlocked == false, r)

	# ---------------- flashlight + note + key
	tele(-16.5, -7.55, 0.0, -0.25)
	s = step(2)
	check("prompt: take flashlight", "Take Flashlight" in str(s.prompt), s.prompt)
	r = g.interact()
	s = step(3)
	check("flashlight picked up & on", s.inv.flashlight and s.inv.flashlight_on and s.items_taken.has("flashlight"), s.inv)
	press("KeyF")
	s = step(2)
	var off: bool = s.inv.flashlight_on == false
	press("KeyF")
	s = step(2)
	check("F toggles flashlight off/on", off and s.inv.flashlight_on == true, s.inv)
	tele(-10.9, -8.15, 0.0, -0.45)
	s = step(2)
	check("prompt: read note", "Read Note" in str(s.prompt), s.prompt)
	r = g.interact()
	s = step(2)
	check("note opens reading overlay (sim paused)", s.state == "reading" and s.note == "note2" and s.inv.notes == 1, [s.state, s.note])
	var t_before: float = s.time
	s = step(30)
	check("simulation frozen while reading", absf(s.time - t_before) < 1e-6, "%.3f -> %.3f" % [t_before, s.time])
	g.close_note()
	s = step(2)
	check("close note resumes play", s.state == "playing" and s.note == null, s.state)
	tele(-12.2, -5.9, PI_VAL / 2.0, -0.1)
	s = step(2)
	check("prompt: take ward key", "Ward Key" in str(s.prompt), s.prompt)
	r = g.interact()
	s = step(2)
	check("ward key picked up", s.inv.wardkey == true, s.inv)
	tele(4.0, -0.85, 0.0, 0.0)
	s = step(2)
	r = g.interact()
	s = step(2)
	check("ward key unlocks treatment door", r != null and r.get("unlocked", false) == true and s.doors.treatment.open == true and s.doors.treatment.locked == false, r)

	# ---------------- fuses + lights-out
	tele(8.2, -7.5, 0.0, -0.45)
	s = step(2)
	check("prompt: take ceramic fuse", "Ceramic Fuse" in str(s.prompt), s.prompt)
	r = g.interact()
	s = step(2)
	check("fuse B collected (1/2)", s.inv.fuses == 1, s.inv.fuses)
	tele(0.35, 6.95, PI_VAL, -0.45)
	s = step(2)
	r = g.interact()
	s = step(2)
	check("fuse A collected (2/2)", s.inv.fuses == 2, s.inv.fuses)
	check("lights-out scripted event on 2nd fuse", s.ev.fuse_cut == true and s.cut_timer > 5.0, [s.ev.fuse_cut, s.cut_timer])
	s = step(15)
	check("entity wakes up after lights-out (stalk, visible)", s.entity.state == "stalk" and s.entity.visible == true, s.entity)
	var yaw_to_e: float = atan2(-(float(s.entity.x) - float(s.player.x)), -(float(s.entity.z) - float(s.player.z)))
	look(yaw_to_e, 0.0)
	var s2b: Dictionary = step(190)
	check("lights restore after outage", s2b.cut_timer <= 0.0, "cutTimer=%.2f" % s2b.cut_timer)
	check("player survived outage while watching her", s2b.state == "playing", s2b.state)

	# ---------------- fuse box -> power -> hunt
	tele(17.0, -5.2, -PI_VAL / 2.0, 0.05)
	s = step(2)
	check("prompt: fuse box", "Fuse Box" in str(s.prompt), s.prompt)
	r = g.interact()
	s = step(2)
	check("fuse box restores power & unlocks exit", r != null and r.get("power", false) == true and s.power_on == true and s.exit_unlocked == true and s.inv.fuses == 0, [r, s.power_on, s.exit_unlocked])
	check("objective switches to escape", "escape" in str(s.objective).to_lower(), s.objective)
	s = step(30)
	check("power-on opens the vision cutscene", s.state == "vision" and s.ev.vision == false, [s.state, s.ev.vision])
	var vguard: int = 0
	while g.state == "vision" and vguard < 10:
		g.vision_advance()
		vguard += 1
	s = step(2)
	check("entity begins hunt after power-on", s.ev.vision == true and s.ev.hunt == true and s.entity.state == "hunt", [s.ev.hunt, s.entity.state, s.entity.dist])
	check("hunt spawns entity far from player (>=9m)", s.entity.dist >= 9.0, s.entity.dist)
	tele(2.0, 0.10, -PI_VAL / 2.0, 0.0)
	place_entity(6.6, 0.0, "hunt")
	s = step(14)
	check("hunt re-engages player in corridor", s.entity.state == "hunt" and s.entity.dist < 6.0 and s.entity.dist > 3.0, [s.entity.state, s.entity.dist])

	# ---------------- exit -> final choice -> leave ending -> win
	tele(20.5, 0.0, -PI_VAL / 2.0, 0.0)
	s = step(2)
	check("prompt: open main doors", "Open Main Doors" in str(s.prompt), s.prompt)
	r = g.interact()
	s = step(1)
	check("opening main doors opens the final choice", r != null and r.get("choice", false) == true and s.state == "choice" and s.exit_open == true, [r, s.state])
	check("choice: leave always available", Story.choice_options(s.inv)[0].available == true, Story.choice_options(s.inv))
	var chose0: bool = g.choose(0)
	s = step(1)
	check("choosing leave starts win sequence", chose0 == true and s.win_t > 0.5 and s.ending == "leave", [chose0, s.win_t, s.ending])
	s = step(45)
	check("state -> won", s.state == "won" and s.ev.ending == "leave" and sa.calls.has("ending:leave"), [s.state, s.ev.ending])
	step(40)

	# ---------------- entity AI rules (fresh run)
	restart()
	tele(2.0, 0.0, -PI_VAL / 2.0, 0.0)
	step(2)
	place_entity(10.0, 0.0, "stalk")
	s = step(2)
	check("entity is observed when in view with LOS", s.entity.observed == true, s.entity)
	var s_a: Dictionary = step(60, 1.0 / 30.0)
	check("stalk: frozen while observed", s_a.entity.frozen == true and absf(float(s_a.entity.x) - 10.0) < 0.05, "x 10 -> %.2f in 2s" % s_a.entity.x)
	look(PI_VAL / 2.0, 0.0)
	var s_b: Dictionary = step(60, 1.0 / 30.0)
	check("stalk: advances while unobserved", s_b.entity.frozen == false and s_b.entity.observed == false and s_b.entity.x < 9.1, "x %.2f -> %.2f in 2s" % [s_a.entity.x, s_b.entity.x])
	g.inv.flashlight = true
	g.inv.flashlight_on = true
	tele(-2.0, 0.0, -PI_VAL / 2.0, 0.0)
	place_entity(6.0, 0.0, "hunt")
	step(1)
	var a: Dictionary = step(18, 1.0 / 30.0)
	press("KeyF")
	step(1)
	var b: Dictionary = step(18, 1.0 / 30.0)
	var dx_lit: float = 6.0 - float(a.entity.x)
	var dx_dark: float = float(a.entity.x) - float(b.entity.x)
	check("hunt: slowed when lit & watched", a.entity.lit == true and dx_lit > 0.1 and dx_lit < 0.6, "dx_lit=%.2fm in 0.6s" % dx_lit)
	check("hunt: fast when unlit", b.entity.lit == false and dx_dark > dx_lit * 2.5 and dx_dark > 1.1, "dx_dark=%.2fm in 0.6s" % dx_dark)
	place_entity(-0.9, 0.0, "hunt")
	step(1)
	look(-PI_VAL / 2.0, 0.0)
	s = step(12, 1.0 / 30.0)
	check("entity catch -> dead", s.state == "dead" and s.kills == 1, [s.state, s.kills, s.entity.dist])
	s = step(30)
	check("death timer advances past jumpscare window", s.state == "dead" and s.death_t > 0.72, s.death_t)
	g.restart()
	s = step(2)
	check("restart resets run", s.state == "playing" and absf(s.player.x + 18.6) < 0.001 and not s.inv.flashlight and not s.power_on and s.entity.state == "dormant" and s.items_taken.size() == 0 and s.doors.exit.locked and s.doors.treatment.locked and not s.doors.intake.open, s.player)
	check("restart keeps death counter", s.kills == 1, s.kills)

	# ---------------- pause
	t_before = s.time
	press("Escape")
	s = step(20)
	var paused_ok: bool = s.state == "paused" and absf(s.time - t_before) < 1e-6
	press("Escape")
	s = step(5)
	check("ESC pauses (sim frozen) and resumes", paused_ok and s.state == "playing", [paused_ok, s.state])

	# ================= story layer =================
	# ---------------- chapter card + narration timing
	g.restart()
	step(2)
	check("restart enters chapter 0 with title card", g.chapter == 0 and g.card_t > 4.0 and g.state == "playing", [g.chapter, g.card_t])
	check("chapter 0 card has title + 2 mood lines", str(Story.CHAPTERS[0].title) == "INTAKE" and Story.CHAPTERS[0].lines.size() == 2, Story.CHAPTERS[0].title)
	var card_before: float = g.card_t
	step(10)
	check("chapter card timer ticks down in play", g.card_t < card_before - 0.1, [card_before, g.card_t])
	step(80)
	check("chapter 0 monologue plays after the card intro", g.beats.has("ch0") and g.narr_t > 0.0 and "Forty years" in g.narr_text, [g.narr_text, g.narr_t])

	# ---------------- chapter transitions 0 -> 1 -> 2 -> 3 -> 4
	g.restart()
	step(2)
	tele(-16.5, -7.55, 0.0, -0.25)
	step(2)
	g.interact()
	step(2)
	tele(-10.9, -8.15, 0.0, -0.45)
	step(2)
	g.interact()
	step(2)
	g.close_note()
	step(2)
	check("still chapter 0 before corridor", g.chapter == 0, g.chapter)
	tele(-17.0, 0.0, -PI_VAL / 2.0, 0.0)
	s = step(3)
	check("chapter 0 -> 1 after flashlight + corridor event + note", s.chapter == 1 and g.card_t > 4.0 and s.ev.corridor == true and s.inv.notes >= 1, [s.chapter, g.card_t, s.ev.corridor, s.inv.notes])
	check("note close triggers doc monologue", g.beats.has("doc_note2"), g.beats.keys())
	tele(8.2, -7.5, 0.0, -0.45)
	step(2)
	g.interact()
	step(2)
	tele(0.35, 6.95, PI_VAL, -0.45)
	step(2)
	g.interact()
	s = step(2)
	check("chapter 1 -> 2 on collecting the 2nd fuse", s.chapter == 2 and s.ev.fuse_cut == true and s.cut_timer > 5.0, [s.chapter, s.ev.fuse_cut, s.cut_timer])
	g.entity.place(-30.0, -30.0, "dormant")
	g.cut_timer = 0.05
	s = step(4)
	check("chapter 2 -> 3 when the lights return", s.chapter == 3 and g.card_t > 4.0, [s.chapter, g.card_t])
	tele(17.0, -5.2, -PI_VAL / 2.0, 0.05)
	s = step(2)
	g.interact()
	s = step(30)
	check("fuse box opens the power vision", s.state == "vision" and s.power_on == true and s.exit_unlocked == true and g.vision_idx == 0, [s.state, s.power_on, g.vision_idx])
	var vt_before: float = s.time
	s = step(10)
	check("sim clock frozen during vision", absf(s.time - vt_before) < 1e-6, [vt_before, s.time])
	g.vision_advance()
	check("vision advances manually", g.vision_idx == 1 and s.state == "vision", g.vision_idx)
	var vg2: int = 0
	while g.state == "vision" and vg2 < 10:
		g.vision_advance()
		vg2 += 1
	s = step(2)
	check("vision ends -> playing, hunt begins, ev.vision set", s.state == "playing" and s.ev.vision == true and s.ev.hunt == true and s.entity.state == "hunt", [s.state, s.ev.vision, s.ev.hunt, s.entity.state])
	check("vision_after monologue triggered", g.beats.has("vision_after"), g.beats.keys())
	tele(10.0, 0.0, -PI_VAL / 2.0, 0.0)
	s = step(2)
	check("still chapter 3 mid-corridor", s.chapter == 3, s.chapter)
	tele(17.0, 0.0, -PI_VAL / 2.0, 0.0)
	s = step(2)
	check("chapter 3 -> 4 near the east door", s.chapter == 4 and g.card_t > 4.0, [s.chapter, g.card_t])

	# ---------------- room monologue fires once per run
	g.restart()
	step(2)
	g.card_t = 0.0
	tele(15.0, -5.0, 0.0, 0.0)
	s = step(2)
	var gen_said: bool = g.beats.has("room_generator") and "generator room" in g.narr_text
	g.narr_t = 0.0
	g.narr_text = ""
	g.narr_q = []
	step(4)
	check("first room entry triggers monologue once", gen_said and g.beats.has("room_generator") and g.narr_t <= 0.0, [gen_said, g.beats.has("room_generator"), g.narr_t])

	# ---------------- patient file + locket + tape
	g.restart()
	step(2)
	g.card_t = 0.0
	tele(-0.85, 7.15, PI_VAL, -0.45)
	s = step(2)
	check("prompt: read patient file", "Patient File 41" in str(s.prompt), s.prompt)
	r = g.interact()
	s = step(2)
	check("patient file opens as document, sets inv.file", s.state == "reading" and s.note == "file" and s.inv.file == true and s.ev.file_read == true and s.inv.notes == 0, [s.state, s.note, s.inv.file, s.inv.notes])
	step(5)
	g.close_note()
	s = step(2)
	check("closing file plays doc_file monologue", s.state == "playing" and g.beats.has("doc_file"), [s.state, g.beats.keys()])
	tele(16.8, 6.0, PI_VAL, -0.35)
	s = step(2)
	check("prompt: take Matron's locket", "Locket" in str(s.prompt), s.prompt)
	r = g.interact()
	s = step(2)
	check("locket picked up", s.inv.locket == true and s.items_taken.has("locket"), s.inv)
	tele(3.55, 7.0, PI_VAL, -0.35)
	s = step(2)
	check("prompt: play tape recorder", "Tape" in str(s.prompt), s.prompt)
	r = g.interact()
	s = step(2)
	check("tape opens tape overlay (sim frozen)", s.state == "tape" and s.ev.tape == true and g.tape_idx == 0, [s.state, s.ev.tape, g.tape_idx])
	var tt_before: float = g.time
	s = step(20)
	check("sim clock frozen while tape plays", absf(g.time - tt_before) < 1e-6, [tt_before, g.time])
	g.tape_advance()
	check("tape advances line by line", g.tape_idx == 1 and s.state == "tape", g.tape_idx)
	var tguard: int = 0
	while g.state == "tape" and tguard < 10:
		g.tape_advance()
		tguard += 1
	s = step(2)
	check("tape ends -> playing + tape_after monologue", s.state == "playing" and g.beats.has("tape_after"), [s.state, g.beats.has("tape_after")])
	check("tape item can be replayed (not consumed)", g.items.filter(func(it): return it.id == "tape" and not it.taken).size() == 1, "")

	# ---------------- endings: leave already recorded in legacy run above
	check("leave ending recorded in seen set", bool(g.endings_seen.get("leave", false)), g.endings_seen)
	g.restart()
	step(2)
	g.card_t = 0.0
	s = step(2)
	check("restart keeps ending record", bool(g.endings_seen.get("leave", false)) and s.ev.ending == false, [g.endings_seen, s.ev.ending])

	# no items: free + ashes locked, message shown, cancel returns to play
	g.inv.flashlight = true
	g.inv.flashlight_on = true
	g.power_on = true
	g.unlock_exit()
	tele(20.5, 0.0, -PI_VAL / 2.0, 0.0)
	step(2)
	g.interact()
	s = step(1)
	check("choice state entered at unlocked main doors", s.state == "choice", s.state)
	var opts: Array = Story.choice_options(s.inv)
	check("choice: free & ashes locked without items", opts[1].available == false and opts[2].available == false and opts[0].available == true, opts)
	var bad1: bool = g.choose(1)
	var bad2: bool = g.choose(2)
	s = step(1)
	check("locked choices are refused with a message", bad1 == false and bad2 == false and s.state == "choice" and g.choice_msg != "", [bad1, bad2, s.state, g.choice_msg])
	var cancelled: bool = g.cancel_choice()
	s = step(1)
	check("cancel choice returns to play", cancelled == true and s.state == "playing", s.state)

	# free ending: locket + file
	g.restart()
	step(2)
	g.card_t = 0.0
	g.inv.flashlight = true
	g.inv.flashlight_on = true
	g.inv.locket = true
	g.inv.file = true
	g.power_on = true
	g.unlock_exit()
	tele(20.5, 0.0, -PI_VAL / 2.0, 0.0)
	step(2)
	g.interact()
	step(1)
	opts = Story.choice_options(g.inv)
	check("choice: locket + file unlocks free ending", opts[1].available == true and opts[2].available == true, opts)
	var ok_free: bool = g.choose(1)
	s = step(1)
	check("free choice starts win sequence", ok_free == true and s.win_t > 0.5 and s.ending == "free", [ok_free, s.win_t, s.ending])
	s = step(45)
	check("free ending -> won, recorded", s.state == "won" and bool(g.endings_seen.get("free", false)) and s.ev.ending == "free" and sa.calls.has("ending:free"), [s.state, g.endings_seen, s.ev.ending])

	# ashes ending: file only
	g.restart()
	step(2)
	g.card_t = 0.0
	g.inv.flashlight = true
	g.inv.flashlight_on = true
	g.inv.file = true
	g.power_on = true
	g.unlock_exit()
	tele(20.5, 0.0, -PI_VAL / 2.0, 0.0)
	step(2)
	g.interact()
	step(1)
	opts = Story.choice_options(g.inv)
	check("choice: file only leaves free locked, ashes open", opts[1].available == false and opts[2].available == true, opts)
	var ok_ash: bool = g.choose(2)
	s = step(1)
	s = step(45)
	check("ashes ending -> won, all 3 endings recorded", ok_ash == true and s.state == "won" and Story.endings_count(g.endings_seen) == 3 and s.ev.ending == "ashes", [s.state, g.endings_seen])
	check("endings line shows 3/3", "3/3" in Story.endings_line(g.endings_seen), Story.endings_line(g.endings_seen))
	check("ending colors differ by ending", str(Story.ending_for("leave").grade) == "green" and str(Story.ending_for("free").grade) == "gold" and str(Story.ending_for("ashes").grade) == "ember", "")
	# persistence: reload from disk in a fresh Game
	var g2 := Game.new(g.endings_file)
	check("endings persist across sessions (user:// json)", Story.endings_count(g2.endings_seen) == 3, g2.endings_seen)
