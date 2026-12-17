class_name Game
extends RefCounted
## Game director: state machine, inventory, interactions, scripted scares, entity rules.
## Pure logic (no rendering) so it can be driven headless in tests and by the 3D view alike.

const DOOR_IDS := ["intake", "dorm", "treatment", "generator", "washroom", "records", "dayroom"]
const FUSE_CUT_TIME := 6.5
const WIN_TIME := 1.15
const CATCH_TIME := 0.72

var audio = null  # SynthAudio or stub, duck-typed; may be null in pure logic tests

# --- world state ---
var colliders: Array = []
var doors: Dictionary = {}
var items: Array = []
var fuse_box: Dictionary = {}
var power_on: bool = false
var cut_timer: float = 0.0
var mirror_scare_serial: int = 0  # incremented each triggerMirrorScare

# --- actors ---
var player: PlayerState
var entity: EntityState

# --- run state ---
var state: String = "title"
var time: float = 0.0
var death_t: float = 0.0
var win_t: float = 0.0
var won_t: float = 0.0
var fear: float = 0.0
var scare_fear: float = 0.0
var shake: float = 0.0
var prompt: String = ""
var hint_text: String = ""
var hint_t: float = 0.0
var note = null  # {"title","text","id"} or null
var timers: Array = []
var kills: int = 0
var amb_t: float = 10.0
var amb_k: int = 0
var inv: Dictionary = {}
var ev: Dictionary = {}

# --- story layer ---
var chapter: int = 0
var card_t: float = 0.0
var card_dur: float = 4.8
var narr_text: String = ""
var narr_t: float = 0.0
var narr_q: Array = []
var beats: Dictionary = {}
var ending_id: String = ""
var endings_seen: Dictionary = {}
var endings_file: String = "user://endings.json"
var endings_persist: bool = true
var vision_idx: int = 0
var vision_t: float = 0.0
var tape_idx: int = 0
var tape_t: float = 0.0
var choice_msg: String = ""


func _init(p_endings_file: String = "") -> void:
	if p_endings_file != "":
		endings_file = p_endings_file
	fuse_box = GData.FUSE_BOX.duplicate()
	var init_state: Dictionary = GData.make_initial_state()
	colliders = init_state.colliders
	doors = init_state.doors
	items = init_state.items
	player = PlayerState.new()
	entity = EntityState.new(colliders)
	endings_seen = Story.load_endings(endings_file)
	reset_run(true)


# ------------------------------------------------------------------ helpers
func hint(text: String, dur: float = 3.2) -> void:
	hint_text = text
	hint_t = dur


func after(t: float, fn: Callable) -> void:
	timers.append({"t": t, "fn": fn})


func _sfx(method: String, args: Array = []) -> void:
	if audio != null:
		audio.callv(method, args)


func reset_run(silent: bool = false) -> void:
	for it in items:
		it.taken = false
	for id in doors:
		var d: Dictionary = doors[id]
		d.locked = (id == "exit" or id == "treatment")
		_set_door_open_raw(d, false)
		d.angle = 0.0
		d.target = 0.0
	power_on = false
	cut_timer = 0.0001
	player.reset()
	entity.place(-20.0, 0.0, "dormant")
	entity.frozen = false
	inv = {"flashlight": false, "flashlight_on": false, "wardkey": false, "fuses": 0, "notes": 0, "notes_total": 4, "file": false, "locket": false}
	ev = {"corridor": false, "dorm": false, "mirror": false, "fuse_cut": false, "power": false, "hunt": false, "tape": false, "vision": false, "file_read": false, "ending": false}
	timers = []
	note = null
	time = 0.0
	death_t = 0.0
	win_t = 0.0
	won_t = 0.0
	fear = 0.0
	scare_fear = 0.0
	shake = 0.0
	prompt = ""
	hint_t = 0.0
	hint_text = ""
	amb_t = 10.0
	chapter = 0
	card_t = 0.0
	narr_text = ""
	narr_t = 0.0
	narr_q = []
	beats = {}
	ending_id = ""
	vision_idx = 0
	vision_t = 0.0
	tape_idx = 0
	tape_t = 0.0
	choice_msg = ""
	if not silent:
		state = "playing"
		hint("Find a light source. [E] interact  [F] flashlight", 4.5)


func start() -> bool:
	if state != "title":
		return false
	_sfx("init")
	state = "playing"
	hint("Find a light source. [E] interact  [F] flashlight", 5.0)
	_enter_chapter(0)
	return true


func restart() -> bool:
	_sfx("init")
	reset_run(false)
	_enter_chapter(0)
	return true


func toggle_pause() -> bool:
	if state == "playing":
		state = "paused"
		player.keys.clear()
		return true
	if state == "paused":
		state = "playing"
		return true
	return false


func close_note() -> bool:
	if state == "reading":
		var nid: String = str(note.id) if note != null else ""
		state = "playing"
		note = null
		_sfx("click")
		if nid != "":
			say_key("doc_" + nid)
		return true
	return false


func toggle_flashlight() -> bool:
	if state != "playing" or not inv.flashlight:
		return false
	inv.flashlight_on = not inv.flashlight_on
	_sfx("click")
	return true


# ------------------------------------------------------------------ story
func say(text: String, dur: float = 4.6) -> void:
	if text == "":
		return
	if narr_t > 0.0 and narr_text != "":
		narr_q.append({"text": text, "dur": dur})
	else:
		narr_text = text
		narr_t = dur


func say_key(key: String, dur: float = 4.6) -> bool:
	if key == "" or beats.has(key):
		return false
	var txt: String = str(Story.MONO.get(key, ""))
	if txt == "":
		return false
	beats[key] = true
	say(txt, dur)
	return true


func _enter_chapter(i: int, with_card: bool = true) -> void:
	if i < 0 or i >= Story.CHAPTERS.size():
		return
	chapter = i
	var ch: Dictionary = Story.CHAPTERS[i]
	if with_card:
		card_t = card_dur
		_sfx("chapter")
		var mk: String = str(ch.mono)
		after(card_dur * 0.55, func(): say_key(mk))
	else:
		say_key(str(ch.mono))


func _tick_story(dt: float) -> void:
	if card_t > 0.0:
		card_t = maxf(0.0, card_t - dt)
	if narr_t > 0.0:
		narr_t = maxf(0.0, narr_t - dt)
		if narr_t <= 0.0:
			narr_text = ""
	if narr_t <= 0.0 and narr_q.size() > 0:
		var nxt: Dictionary = narr_q.pop_front()
		narr_text = str(nxt.text)
		narr_t = float(nxt.dur)


func _update_chapter() -> void:
	if state != "playing" or win_t > 0.0:
		return
	match chapter:
		0:
			if inv.flashlight and ev.corridor and int(inv.notes) >= 1:
				_enter_chapter(1)
		1:
			if ev.fuse_cut:
				_enter_chapter(2)
		2:
			if ev.fuse_cut and cut_timer <= 0.0:
				_enter_chapter(3)
		3:
			var room: Dictionary = GData.room_at(player.x, player.z)
			if power_on and ev.vision and not room.is_empty() and room.id == "corridor" and player.x > 15.5:
				_enter_chapter(4)


func endings_line() -> String:
	return Story.endings_line(endings_seen)


func _register_ending(id: String) -> void:
	if id == "":
		id = "leave"
	ending_id = id
	ev.ending = id
	endings_seen[id] = true
	_sfx("ending", [id])
	if endings_persist:
		Story.save_endings(endings_file, endings_seen)


# ------------------------------------------------------------------ world helpers
func add_collider(x0: float, x1: float, z0: float, z1: float, tag: String = "wall") -> Dictionary:
	var c: Dictionary = {"x0": minf(x0, x1), "x1": maxf(x0, x1), "z0": minf(z0, z1), "z1": maxf(z0, z1), "active": true, "tag": tag}
	colliders.append(c)
	return c


func box_collider(cx: float, cz: float, w: float, d: float, tag: String = "prop") -> Dictionary:
	return add_collider(cx - w / 2.0, cx + w / 2.0, cz - d / 2.0, cz + d / 2.0, tag)


func resolve_move(x: float, z: float, dx: float, dz: float, radius: float) -> Vector2:
	var nx: float = x + dx
	for c in colliders:
		if not c.active:
			continue
		if nx + radius > c.x0 and nx - radius < c.x1 and z + radius > c.z0 and z - radius < c.z1:
			if dx > 0.0:
				nx = c.x0 - radius
			elif dx < 0.0:
				nx = c.x1 + radius
	var nz: float = z + dz
	for c in colliders:
		if not c.active:
			continue
		if nx + radius > c.x0 and nx - radius < c.x1 and nz + radius > c.z0 and nz - radius < c.z1:
			if dz > 0.0:
				nz = c.z0 - radius
			elif dz < 0.0:
				nz = c.z1 + radius
	return Vector2(nx, nz)


func set_door_open(id: String, open: bool) -> void:
	var d: Dictionary = doors[id]
	_set_door_open_raw(d, open)


func _set_door_open_raw(d: Dictionary, open: bool) -> void:
	d.is_open = open
	if not d.is_exit:
		d.target = (1.72 if d.side == "S" else -1.72) if open else 0.0
	d.collider.active = not open


func unlock_exit() -> void:
	doors.exit.locked = false


func trigger_mirror_scare() -> void:
	mirror_scare_serial += 1


func find_interaction(px: float, pz: float, fx: float, fz: float):
	var best = null
	var best_score: float = -INF
	var candidates: Array = []
	for it in items:
		if it.taken:
			continue
		candidates.append(["item", it, it.prompt, it.x, it.z, 2.4, 0.45])
	for id in doors:
		var d: Dictionary = doors[id]
		var text: String = ("Close " if d.is_open else "Open ") + d.label
		var cx: float = d.x - 0.3 if d.is_exit else d.x
		if d.locked:
			if d.is_exit:
				text = "Open Main Doors" if power_on else "Main Doors — locked (no power)"
			elif d.needs_key != "":
				text = "Locked — needs the " + ("Ward Key" if d.needs_key == "wardkey" else "key")
		candidates.append(["door", d, text, cx, d.z, 2.4, 0.35])
	candidates.append(["fusebox", fuse_box, ("Fuse box — power restored" if power_on else "Fuse Box — insert 2 fuses"), fuse_box.x, fuse_box.z, 2.5, 0.35])
	for cand in candidates:
		var kind: String = cand[0]
		var ref = cand[1]
		var text2: String = cand[2]
		var wx: float = cand[3]
		var wz: float = cand[4]
		var max_dist: float = cand[5]
		var face_dot: float = cand[6]
		var dx: float = wx - px
		var dz: float = wz - pz
		var d2: float = sqrt(dx * dx + dz * dz)
		if d2 > max_dist:
			continue
		var dot: float = ((dx * fx + dz * fz) / d2) if d2 > 0.05 else 1.0
		if dot < face_dot and d2 > 0.9:
			continue
		var score: float = dot * 2.0 - d2 * 0.3 - absf(d2 - 1.2) * 0.1
		if score > best_score:
			best_score = score
			best = {"kind": kind, "ref": ref, "prompt": text2, "dist": d2, "score": score}
	return best


# ------------------------------------------------------------------ interactions
func interact():
	if state == "reading":
		return close_note()
	if state == "vision":
		vision_advance()
		return null
	if state == "tape":
		tape_advance()
		return null
	if state != "playing":
		return null
	var f: Vector2 = player.forward()
	var r = find_interaction(player.x, player.z, f.x, f.y)
	if r == null:
		return null
	match r.kind:
		"item":
			return take_item(r.ref)
		"door":
			return use_door(r.ref)
		"fusebox":
			return use_fuse_box()
	return r


func take_item(it: Dictionary):
	if it.taken:
		return null
	if it.type == "note":
		it.taken = true
		inv.notes += 1
		note = {"title": it.note_title + "", "text": it.note_text + "", "id": it.id + ""}
		state = "reading"
		player.keys.clear()
		_sfx("click")
		return {"kind": "note", "id": it.id}
	if it.type == "file":
		it.taken = true
		inv.file = true
		ev.file_read = true
		note = {"title": it.note_title + "", "text": it.note_text + "", "id": "file"}
		state = "reading"
		player.keys.clear()
		_sfx("click")
		hint("Patient File 41 taken. It names the sole survivor of the east corridor fire.", 4.0)
		return {"kind": "file", "id": "file"}
	if it.type == "tape":
		start_tape()
		return {"kind": "tape", "id": "tape"}
	it.taken = true
	if it.type == "flashlight":
		_sfx("pickup")
		inv.flashlight = true
		inv.flashlight_on = true
		hint("Flashlight acquired. [F] toggles the beam — she hates the light.", 4.2)
		say_key("flashlight")
		return {"kind": "item", "id": "flashlight"}
	if it.type == "key":
		_sfx("pickup")
		inv.wardkey = true
		hint("Ward Key acquired. It opens the Treatment Room.", 3.8)
		say_key("wardkey")
		return {"kind": "item", "id": "wardkey"}
	if it.type == "fuse":
		_sfx("pickup")
		inv.fuses += 1
		hint("Ceramic fuse collected (%d/2)." % inv.fuses, 2.8)
		say_key("fuse")
		if inv.fuses >= 2 and not ev.fuse_cut:
			ev.fuse_cut = true
			cut_timer = FUSE_CUT_TIME
			scare_fear = 1.0
			shake = 0.5
			_sfx("stinger", ["hunt"])
			_sfx("whisper", [0.5, 2.2])
			after(0.4, _on_fuse_cut_wake)
			after(1.2, func(): hint("The lights are dying. Something just woke up…", 3.4))
			after(2.4, func(): say_key("blackout"))
			after(5.0, func(): hint("Find the Fuse Box in the Generator Room (east end, south side).", 4.0))
			_sfx("creak")
		return {"kind": "item", "id": it.id}
	if it.type == "locket":
		_sfx("locket")
		inv.locket = true
		hint("Matron's Locket acquired. Inside: a photograph, and the name EDITH HALE.", 4.2)
		say_key("locket")
		return {"kind": "item", "id": "locket"}
	_sfx("pickup")
	return {"kind": "item", "id": it.id}


func _on_fuse_cut_wake() -> void:
	if state != "playing" and state != "paused" and state != "reading":
		return
	var n: Dictionary = entity.pick_far_node(player.x, player.z, 8.0, true)
	entity.place(n.x, n.z, "stalk")


func use_door(d: Dictionary):
	if d.is_open:
		if d.is_exit:
			open_choice()
			return {"kind": "door", "id": "exit", "open": true, "choice": true}
		set_door_open(d.id, false)
		_sfx("click")
		_sfx("creak")
		return {"kind": "door", "id": d.id, "open": false}
	if d.locked:
		if d.is_exit:
			_sfx("click")
			hint("Main doors — magnetic locks. They need power.", 3.0)
			return {"kind": "door", "id": "exit", "locked": true}
		if d.needs_key != "":
			if inv.get(d.needs_key, false):
				d.locked = false
				set_door_open(d.id, true)
				_sfx("creak")
				_sfx("click")
				hint("Unlocked with the Ward Key.", 2.4)
				return {"kind": "door", "id": d.id, "unlocked": true}
			_sfx("click")
			_sfx("slam", [0.0])
			hint("Locked. The Ward Key should be in the dormitory.", 3.0)
			return {"kind": "door", "id": d.id, "locked": true}
	set_door_open(d.id, true)
	_sfx("creak")
	if d.is_exit:
		_sfx("slam", [0.0])
		open_choice()
		return {"kind": "door", "id": "exit", "open": true, "choice": true}
	return {"kind": "door", "id": d.id, "open": true}


# ------------------------------------------------------------------ endings choice
func open_choice() -> bool:
	if state != "playing" or win_t > 0.0:
		return false
	state = "choice"
	choice_msg = ""
	player.keys.clear()
	_sfx("click")
	return true


func cancel_choice() -> bool:
	if state != "choice":
		return false
	state = "playing"
	choice_msg = ""
	_sfx("click")
	return true


func choose(i: int) -> bool:
	if state != "choice":
		return false
	var opts: Array = Story.choice_options(inv)
	if i < 0 or i >= opts.size():
		return false
	var o: Dictionary = opts[i]
	if not bool(o.available):
		choice_msg = str(o.need)
		_sfx("slam", [0.0])
		return false
	choice_msg = ""
	state = "playing"
	start_win(str(o.id))
	return true


func use_fuse_box():
	if power_on:
		hint("Power is already restored.", 2.0)
		return {"kind": "fusebox", "power": true, "already": true}
	if inv.fuses >= 2:
		inv.fuses -= 2
		ev.power = true
		power_on = true
		unlock_exit()
		_sfx("alarm")
		_sfx("click")
		scare_fear = 0.7
		hint("Power restored! The main doors are unlocked — run EAST!", 4.5)
		after(0.8, _begin_vision)
		return {"kind": "fusebox", "power": true}
	_sfx("click")
	hint("The fuse box is empty — %d ceramic fuse(s) missing." % (2 - inv.fuses), 3.0)
	return {"kind": "fusebox", "power": false}


func _begin_vision() -> void:
	if state != "playing" and state != "paused" and state != "reading":
		return
	state = "vision"
	vision_idx = 0
	vision_t = float(Story.POWER_VISION[0].dur)
	player.keys.clear()
	_sfx("vision")


func vision_advance() -> void:
	if state != "vision":
		return
	vision_idx += 1
	if vision_idx >= Story.POWER_VISION.size():
		_finish_vision()
		return
	vision_t = float(Story.POWER_VISION[vision_idx].dur)
	_sfx("vision")


func _update_vision(dt: float) -> void:
	vision_t -= dt
	if vision_t <= 0.0:
		vision_advance()


func _finish_vision() -> void:
	if state != "vision":
		return
	state = "playing"
	vision_idx = 0
	vision_t = 0.0
	ev.vision = true
	if chapter < 3:
		chapter = 3
	say_key("vision_after")
	hint("Power restored! The main doors are unlocked — run EAST!", 5.5)
	_on_power_hunt()
	after(1.8, func(): say_key("hunt"))


func start_tape() -> void:
	if state != "playing":
		return
	state = "tape"
	tape_idx = 0
	tape_t = float(Story.TAPE_LINES[0].dur)
	player.keys.clear()
	ev.tape = true
	_sfx("tape")


func tape_advance() -> void:
	if state != "tape":
		return
	tape_idx += 1
	if tape_idx >= Story.TAPE_LINES.size():
		_finish_tape()
		return
	tape_t = float(Story.TAPE_LINES[tape_idx].dur)
	_sfx("click")


func _update_tape(dt: float) -> void:
	tape_t -= dt
	if tape_t <= 0.0:
		tape_advance()


func _finish_tape() -> void:
	if state != "tape":
		return
	state = "playing"
	tape_idx = 0
	tape_t = 0.0
	_sfx("click")
	hint("The tape clicks off. Dr. Hale's order is still hanging in the air.", 3.8)
	say_key("tape_after")


func _on_power_hunt() -> void:
	if state != "playing" and state != "paused" and state != "reading":
		return
	ev.hunt = true
	_sfx("stinger", ["hunt"])
	var n: Dictionary = entity.pick_far_node(player.x, player.z, 11.0, true)
	entity.place(n.x, n.z, "hunt")


func start_win(ending: String = "leave") -> void:
	if state != "playing":
		return
	ending_id = ending
	win_t = WIN_TIME
	shake = 0.35
	_sfx("stinger", ["spot"])


func die() -> void:
	if state != "playing":
		return
	state = "dead"
	death_t = 0.0
	kills += 1
	shake = 1.0
	scare_fear = 1.0
	fear = 1.0
	player.keys.clear()
	_sfx("stinger", ["jumpscare"])
	_sfx("set_growl", [0.0, 1.0])
	var e: EntityState = entity
	if e.state != "attack":
		e.set_state("attack")
	var f: Vector2 = player.forward()
	e.x = player.x + f.x * 0.62
	e.z = player.z + f.y * 0.62
	e.yaw = atan2(player.x - e.x, player.z - e.z)


func objective() -> String:
	if not inv.flashlight:
		return "Find a light source"
	if not power_on:
		var need: Array = []
		if not inv.wardkey:
			need.append("Ward Key")
		if inv.fuses < 2:
			need.append("Fuses %d/2" % inv.fuses)
		if need.size() > 0:
			return "Explore the East Wing — find " + " & ".join(need)
		return "Restore power at the Fuse Box (Generator Room)"
	return "Escape — or choose at the Main Doors (east end of the corridor)"


# ------------------------------------------------------------------ update
func update(dt: float) -> void:
	var st: String = state
	var p: PlayerState = player
	var e: EntityState = entity

	if hint_t > 0.0:
		hint_t -= dt
	if shake > 0.0:
		shake = maxf(0.0, shake - dt * 1.6)
	if cut_timer > 0.0:
		cut_timer = maxf(0.0, cut_timer - dt)

	if st == "paused" or st == "reading":
		return
	if st == "title":
		return

	# timers (do not run while paused/reading)
	for i in range(timers.size() - 1, -1, -1):
		var tm: Dictionary = timers[i]
		tm.t -= dt
		if tm.t <= 0.0:
			timers.remove_at(i)
			tm.fn.call()

	if st == "vision":
		_update_vision(dt)
		return
	if st == "tape":
		_update_tape(dt)
		return
	if st == "choice":
		return

	if st == "dead":
		death_t += dt
		e.update(dt, p.x, p.z, p.eye_pos(), p.forward3(), false, Vector2.ZERO)
		_sfx("set_growl", [0.0, 1.0])
		return

	if st == "won":
		won_t += dt
		_sfx("set_growl", [0.0, 1.0])
		fear = maxf(0.0, fear - dt * 1.5)
		if audio != null:
			audio.set_fear(fear)
		return

	# ---------------- playing ----------------
	_tick_story(dt)
	if win_t > 0.0:
		win_t -= dt
		p.update(dt, false, self)
		if win_t <= 0.0:
			state = "won"
			won_t = 0.0
			_sfx("set_growl", [0.0, 1.0])
			_register_ending(ending_id)
		return

	time += dt
	p.update(dt, true, self)

	# scripted director events ------------------------------------------------
	var room: Dictionary = GData.room_at(p.x, p.z)
	var room_id: String = room.id if not room.is_empty() else ""
	if not ev.corridor and room_id == "corridor" and p.x > -18.2:
		ev_corridor()
	if not ev.dorm and room_id == "dorm" and p.z < -3.2:
		ev_dorm()
	if not ev.mirror and room_id == "washroom" and p.z > 4.0:
		ev_mirror()
	if card_t <= 0.0 and room_id != "" and not beats.has("room_" + room_id) and Story.MONO.has("room_" + room_id):
		if chapter >= 1 or room_id != "intake":
			say_key("room_" + room_id)
	_update_chapter()

	# entity opens unlocked doors she passes
	if e.state == "stalk" or e.state == "hunt":
		for id in DOOR_IDS:
			var d: Dictionary = doors[id]
			if not d.is_open and not d.locked and sqrt((e.x - d.x) * (e.x - d.x) + (e.z - d.z) * (e.z - d.z)) < 1.35:
				set_door_open(id, true)
				if e.dist_to(p.x, p.z) < 17.0:
					_sfx("creak")

	# entity update
	var f2: Vector2 = p.forward()
	e.update(dt, p.x, p.z, p.eye_pos(), p.forward3(), inv.flashlight and inv.flashlight_on, f2)

	# catch
	if (e.state == "stalk" or e.state == "hunt") and e.dist_to(p.x, p.z) < e.catch_dist:
		die()
		return
	if e.state == "stalk" and e.dist_to(p.x, p.z) < 4.6:
		say_key("warn_stalk", 3.4)

	# hidden auto-win if player slips past the door
	if power_on and not doors.exit.locked and p.x > 22.3:
		start_win("leave")

	# interaction prompt
	var r = find_interaction(p.x, p.z, f2.x, f2.y)
	prompt = (r.prompt + "") if r != null else ""

	# fear & audio
	var target: float = 0.0
	var est: String = e.state
	if est != "dormant" and est != "attack":
		var d3: float = e.dist_to(p.x, p.z)
		target = clampf(1.0 - d3 / 13.0, 0.0, 1.0)
		if est == "hunt":
			target = minf(1.0, target + 0.22)
		if est == "apparition":
			target = maxf(target, 0.32)
		if e.frozen:
			target = maxf(target, 0.28)
	target = maxf(target, scare_fear)
	fear += (target - fear) * minf(1.0, dt * 2.4)
	scare_fear = maxf(0.0, scare_fear - dt * 0.42)
	var growl: float = 0.0
	var gpitch: float = 1.0
	if est == "stalk" or est == "hunt" or est == "apparition" or est == "attack":
		var d4: float = e.dist_to(p.x, p.z)
		growl = clampf(1.0 - d4 / 11.0, 0.0, 1.0) * (0.55 if est == "hunt" else 0.38)
		gpitch = 1.6 if est == "hunt" else 1.0
		if e.frozen:
			gpitch *= 0.7
	if audio != null:
		audio.set_fear(fear)
		audio.set_growl(growl, gpitch)
		audio.update(dt)

	# ambient one-shots
	amb_t -= dt
	if amb_t <= 0.0:
		amb_k += 1
		amb_t = 10.0 + float((amb_k * 7) % 7) + (-3.0 if fear > 0.3 else 0.0)
		if fear > 0.15:
			_sfx("whisper", [float((amb_k % 5) - 2) * 0.3, 1.4])
		else:
			_sfx("creak")
		if room_id == "washroom" and amb_k % 2 == 0:
			_sfx("drip")


# ------------------------------------------------------------------ scripted events
func ev_corridor() -> void:
	ev.corridor = true
	cut_timer = 0.55
	_sfx("stinger", ["spot"])
	_sfx("whisper", [0.7, 1.6])
	scare_fear = maxf(scare_fear, 0.55)
	shake = maxf(shake, 0.22)
	if entity.state == "dormant" or entity.state == "apparition":
		entity.place(18.6, 0.0, "apparition")
	say_key("corridor")
	after(0.25, func(): hint("There is someone standing at the far end of the corridor…", 3.2))
	after(2.6, _on_corridor_figure_fade)


func _on_corridor_figure_fade() -> void:
	if entity.state == "apparition":
		var n: Dictionary = entity.pick_far_node(player.x, player.z, 13.0, true)
		entity.place(n.x, n.z, "hunt" if ev.power else "stalk")


func ev_dorm() -> void:
	ev.dorm = true
	_sfx("slam", [-0.5])
	cut_timer = 0.35
	scare_fear = maxf(scare_fear, 0.6)
	shake = maxf(shake, 0.3)
	after(0.18, func(): _sfx("creak"))
	if entity.state == "dormant" or entity.state == "apparition":
		entity.place(-11.6, -3.5, "apparition")
		after(1.3, _on_dorm_apparition_fade)
	say_key("dorm_scare")
	after(0.5, func(): hint("The lockers slammed shut on their own…", 2.8))


func _on_dorm_apparition_fade() -> void:
	if entity.state == "apparition":
		if ev.power:
			entity.set_state("hunt")
		elif ev.corridor:
			var n: Dictionary = entity.pick_far_node(player.x, player.z, 10.0, true)
			entity.place(n.x, n.z, "stalk")
		else:
			entity.set_state("dormant")


func ev_mirror() -> void:
	ev.mirror = true
	after(0.45, _on_mirror_trigger)
	after(1.0, func(): hint("A figure in the mirror. You blink — the glass is empty.", 3.2))


func _on_mirror_trigger() -> void:
	trigger_mirror_scare()
	_sfx("stinger", ["spot"])
	_sfx("whisper", [-0.3, 1.7])
	scare_fear = maxf(scare_fear, 0.85)
	shake = maxf(shake, 0.25)
	say_key("mirror")
