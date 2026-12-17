class_name GData
extends RefCounted
## Static layout, constants and initial world-state description for ASHGROVE: EAST WING.

const WALL_H := 3.0
const EYE_H := 1.62
const DOOR_H := 2.15
const DOOR_HW := 0.56
const WALL_T := 0.2
const LOW_W := 480
const LOW_H := 270

const DOOR_IDS := ["intake", "dorm", "treatment", "generator", "washroom", "records", "dayroom"]

const CORRIDOR := {"id": "corridor", "name": "East Wing Corridor", "x0": -22.0, "x1": 22.0, "z0": -1.6, "z1": 1.6, "floor": "woodFloor", "style": "plaster"}

const ROOMS := [
	{"id": "intake", "name": "Intake Cell 3", "x0": -21.0, "x1": -15.0, "z0": -9.6, "z1": -1.6, "doorX": -18.0, "side": "S", "style": "wainscot", "floor": "concrete"},
	{"id": "dorm", "name": "Ward Dormitory", "x0": -13.0, "x1": -3.0, "z0": -9.6, "z1": -1.6, "doorX": -8.0, "side": "S", "style": "wainscot", "floor": "woodFloor"},
	{"id": "treatment", "name": "Treatment Room", "x0": -1.0, "x1": 9.0, "z0": -9.6, "z1": -1.6, "doorX": 4.0, "side": "S", "style": "tile", "floor": "tileFloor"},
	{"id": "generator", "name": "Generator Room", "x0": 11.0, "x1": 19.0, "z0": -9.6, "z1": -1.6, "doorX": 15.0, "side": "S", "style": "plaster", "floor": "concrete"},
	{"id": "washroom", "name": "Washroom", "x0": -13.0, "x1": -5.0, "z0": 1.6, "z1": 9.6, "doorX": -9.0, "side": "N", "style": "tile", "floor": "tileFloor"},
	{"id": "records", "name": "Records Room", "x0": -3.0, "x1": 7.0, "z0": 1.6, "z1": 9.6, "doorX": 2.0, "side": "N", "style": "wainscot", "floor": "woodFloor"},
	{"id": "dayroom", "name": "Day Room", "x0": 9.0, "x1": 19.0, "z0": 1.6, "z1": 9.6, "doorX": 14.0, "side": "N", "style": "wainscot", "floor": "woodFloor"},
]

const TILE := {
	"wallpaper": 2.2, "plaster": 1.8, "wainscot": 1.1, "tileWall": 1.4, "tileFloor": 1.6, "woodFloor": 2.2,
	"concrete": 2.4, "ceiling": 2.4, "metal": 1.2, "metalRust": 1.2, "woodDark": 1.1, "fabric": 1.0, "cardboard": 0.9, "paper": 0.3,
}

const FUSE_BOX := {"x": 18.78, "y": 1.45, "z": -5.2, "label": "Fuse Box"}

const NOTES := {
	"note1": {
		"title": "Intake Log — 14 Nov 1987",
		"text": "\"03:10 — Patient 41 (E. Vale) admitted to the East Wing. Did not resist. Assigned light duties under Matron E. Hale.\"\n\nSigned below in a careful hand: E. Vale, night orderly.\n\nThe water in the washroom runs by itself after 3 a.m. Do not send the orderlies alone. Matron Hale still does her rounds — nobody has seen her leave the east corridor since the fire.",
	},
	"note2": {
		"title": "Patient Diary — torn page",
		"text": "Patient 41 — written in pencil, pressed hard enough to tear the page:\n\n\"She walks the corridor when the lights go out. If you can see her, she cannot move. Do not blink. Do not turn your back on the dark.\n\nIf the power dies, find the fuse box in the generator room. Two ceramic fuses, they took them out for safety. Then the doors will open.\"",
	},
	"note3": {
		"title": "Dr. Hale's Notes — Treatment Room",
		"text": "\"My wife still walks the east corridor. The sedatives do nothing. She dislikes the surgical lamp and the flashlight beam. When she is in the light she slows down — keep the beam on her and back away toward the main doors.\n\nNever let her get close when your light is off. If anyone reads this: she is not a monster. She is a matron who would not leave her patients.\"",
	},
	"note4": {
		"title": "Night Staff Memo",
		"text": "\"Power cut at 03:12. Main doors lock automatically during an outage. Restore the generator, then leave through the east corridor main doors.\n\nSeal the east wing. Nobody leaves until the morning audit.\"\n\nSigned: E. Vale — night orderly. The key that turned the lock order was mine.\n\nIf you hear whispering, she is already behind you. Run.",
	},
}


static func room_at(x: float, z: float) -> Dictionary:
	if x >= CORRIDOR.x0 and x <= CORRIDOR.x1 and z >= CORRIDOR.z0 and z <= CORRIDOR.z1:
		return CORRIDOR
	for r in ROOMS:
		if x >= r.x0 and x <= r.x1 and z >= r.z0 and z <= r.z1:
			return r
	return {}


static func room_name(x: float, z: float) -> String:
	var r := room_at(x, z)
	return r.name if not r.is_empty() else "East Wing"


static func surface_at(x: float, z: float) -> String:
	var r := room_at(x, z)
	if r.is_empty():
		return "concrete"
	match r.floor:
		"woodFloor":
			return "wood"
		"tileFloor":
			return "tile"
	return "concrete"


static func notes_text(key: String) -> Dictionary:
	return NOTES.get(key, {"title": "", "text": ""})


static func make_initial_state() -> Dictionary:
	var colliders: Array = []
	var doors: Dictionary = {}
	var items: Array = []

	# --- corridor walls (with door gaps) ---
	_add_wall_x_spans(colliders, -22.1, 22.1, -1.6, _holes_for_side("S"))
	_add_wall_x_spans(colliders, -22.1, 22.1, 1.6, _holes_for_side("N"))
	# west end wall
	colliders.append({"x0": -22.1, "x1": -21.9, "z0": -1.6, "z1": 1.6, "active": true, "tag": "wall"})
	# east end wall with exit door hole (c = 0, hw = 0.95)
	colliders.append({"x0": 21.9, "x1": 22.1, "z0": -1.6, "z1": -0.95, "active": true, "tag": "wall"})
	colliders.append({"x0": 21.9, "x1": 22.1, "z0": 0.95, "z1": 1.6, "active": true, "tag": "wall"})

	# --- room walls ---
	for r in ROOMS:
		var far_z: float = r.z0 if r.side == "S" else r.z1
		colliders.append({"x0": r.x0 - 0.1, "x1": r.x1 + 0.1, "z0": far_z - 0.1, "z1": far_z + 0.1, "active": true, "tag": "wall"})
		colliders.append({"x0": r.x0 - 0.1, "x1": r.x0 + 0.1, "z0": r.z0, "z1": r.z1, "active": true, "tag": "wall"})
		colliders.append({"x0": r.x1 - 0.1, "x1": r.x1 + 0.1, "z0": r.z0, "z1": r.z1, "active": true, "tag": "wall"})

	# --- doors ---
	var defs := [
		["intake", -18.0, -1.6, "S", "Intake Cell Door", false, ""],
		["dorm", -8.0, -1.6, "S", "Ward Dormitory Door", false, ""],
		["treatment", 4.0, -1.6, "S", "Treatment Room Door", true, "wardkey"],
		["generator", 15.0, -1.6, "S", "Generator Room Door", false, ""],
		["washroom", -9.0, 1.6, "N", "Washroom Door", false, ""],
		["records", 2.0, 1.6, "N", "Records Room Door", false, ""],
		["dayroom", 14.0, 1.6, "N", "Day Room Door", false, ""],
	]
	for df in defs:
		var col := {"x0": df[1] - DOOR_HW, "x1": df[1] + DOOR_HW, "z0": df[2] - 0.1, "z1": df[2] + 0.1, "active": true, "tag": "door"}
		colliders.append(col)
		doors[df[0]] = {
			"id": df[0], "label": df[4], "x": df[1], "z": df[2], "side": df[3], "is_exit": false,
			"locked": df[5], "needs_key": df[6], "is_open": false, "angle": 0.0, "target": 0.0, "collider": col,
		}
	# exit double door
	var exit_col := {"x0": 21.88, "x1": 22.12, "z0": -0.95, "z1": 0.95, "active": true, "tag": "door"}
	colliders.append(exit_col)
	doors["exit"] = {
		"id": "exit", "label": "Main Doors", "x": 22.0, "z": 0.0, "side": "E", "is_exit": true,
		"locked": true, "needs_key": "", "is_open": false, "angle": 0.0, "target": 0.0, "collider": exit_col,
	}

	# --- items ---
	items.append({"id": "flashlight", "type": "flashlight", "name": "Flashlight", "prompt": "Take Flashlight", "x": -16.5, "y": 0.87, "z": -8.55, "taken": false})
	items.append({"id": "wardkey", "type": "key", "name": "Ward Key", "prompt": "Take Ward Key", "x": -13.0, "y": 0.68, "z": -5.9, "taken": false})
	items.append({"id": "fuseA", "type": "fuse", "name": "Ceramic Fuse", "prompt": "Take Ceramic Fuse", "x": 0.35, "y": 0.86, "z": 7.72, "taken": false})
	items.append({"id": "fuseB", "type": "fuse", "name": "Ceramic Fuse", "prompt": "Take Ceramic Fuse", "x": 8.2, "y": 1.34, "z": -8.35, "taken": false})
	var note_pos := {"note1": [-9.6, 0.905, 9.05], "note2": [-10.9, 0.56, -8.9], "note3": [2.0, 0.96, -5.75], "note4": [1.25, 0.795, 7.95]}
	for nid in note_pos:
		var p: Array = note_pos[nid]
		var nd: Dictionary = NOTES[nid]
		items.append({"id": nid, "type": "note", "name": nd.title, "prompt": "Read Note", "x": p[0], "y": p[1], "z": p[2], "taken": false, "note_title": nd.title, "note_text": nd.text})

	# story items (optional discovery path)
	items.append({"id": "tape", "type": "tape", "name": "Ward PA Tape", "prompt": "Play Tape Recorder", "x": 3.55, "y": 0.80, "z": 7.92, "taken": false})
	var fd: Dictionary = Story.FILE_DOC
	items.append({"id": "file", "type": "file", "name": fd.title, "prompt": "Read Patient File 41", "x": -0.85, "y": 0.795, "z": 7.9, "taken": false, "note_title": fd.title, "note_text": fd.text})
	items.append({"id": "locket", "type": "locket", "name": "Matron's Locket", "prompt": "Take Matron's Locket", "x": 16.8, "y": 0.60, "z": 6.6, "taken": false})

	return {"colliders": colliders, "doors": doors, "items": items}


static func _holes_for_side(side: String) -> Array:
	var holes: Array = []
	for r in ROOMS:
		if r.side == side:
			holes.append([r.doorX, DOOR_HW])
	holes.sort_custom(func(a, b): return a[0] < b[0])
	return holes


static func _add_wall_x_spans(colliders: Array, a0: float, a1: float, z: float, holes: Array) -> void:
	var cur: float = a0
	for h in holes:
		var hc: float = h[0]
		var hw: float = h[1]
		if hc - hw - cur > 0.001:
			colliders.append({"x0": cur, "x1": hc - hw, "z0": z - 0.1, "z1": z + 0.1, "active": true, "tag": "wall"})
		cur = hc + hw
	if a1 - cur > 0.001:
		colliders.append({"x0": cur, "x1": a1, "z0": z - 0.1, "z1": z + 0.1, "active": true, "tag": "wall"})
