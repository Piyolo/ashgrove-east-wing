class_name Story
extends RefCounted
## Narrative layer for ASHGROVE: EAST WING — chapters, inner monologue, tape / vision scripts,
## endings and the persisted endings-seen record. Pure data + static helpers (headless-testable).

const ENDING_IDS := ["leave", "free", "ashes"]

const CHAPTERS := [
	{
		"id": "intake", "num": "I", "title": "INTAKE", "mono": "ch0",
		"lines": [
			"03:12 AM. You wake on the floor of Intake Cell 3 with a stranger's name in your mouth.",
			"The power is out. The east wing is exactly as you left it.",
		],
	},
	{
		"id": "rounds", "num": "II", "title": "THE ROUNDS", "mono": "ch1",
		"lines": [
			"The key, the fuses, the notes the staff left behind.",
			"Everything in the east wing is still keeping its old routine.",
		],
	},
	{
		"id": "dark", "num": "III", "title": "LIGHTS OUT", "mono": "ch2",
		"lines": [
			"The dark does not stay empty for long.",
			"She walks her rounds in the black — and she stops when you look at her.",
		],
	},
	{
		"id": "power", "num": "IV", "title": "POWER", "mono": "ch3",
		"lines": [
			"Restore the generator. Open the east door.",
			"What happened on the night of 14 November 1987 is waiting in the light.",
		],
	},
	{
		"id": "eastdoor", "num": "V", "title": "THE EAST DOOR", "mono": "ch4",
		"lines": [
			"The magnetic lock is dead. The east door is open.",
			"Leave — or look back at what you left behind.",
		],
	},
]

const FILE_DOC := {
	"title": "Patient File 41 — E. VALE",
	"text": "ASHGROVE SANITARIUM — EAST WING ADMISSIONS\n\nPatient No. 41 — VALE, Elias. Age 34. Admitted 14 Nov 1987, 03:10. Did not resist.\n\nNotes: \"Compliant. Assigned light duties under Matron E. Hale — lock-up and night rounds. Took the east door keys without complaint.\"\n\nDischarged 15 Nov 1987, 06:40 — sole survivor of the east corridor fire.\n\nPersonal effects (Matron E. Hale): gold locket, unclaimed — stored on the day room table.",
}

const TAPE_LINES := [
	{"ts": "03:09", "who": "PA · RECORDS ROOM", "dur": 3.0, "text": "\"Dr. Hale, the east door is responding. The magnetic locks are engaging on their own—\""},
	{"ts": "03:10", "who": "DR. HALE", "dur": 3.0, "text": "\"Seal the east wing. Nobody leaves until the morning audit. That is an order, Vale.\""},
	{"ts": "03:12", "who": "PA · RECORDS ROOM", "dur": 3.0, "text": "\"Power cut. Emergency lights offline. The locks are holding — nobody gets in, nobody gets out.\""},
	{"ts": "03:13", "who": "MATRON HALE", "dur": 3.2, "text": "\"The patients are still inside, Doctor. Then give me the key. I'll not leave them in the dark.\""},
	{"ts": "03:14", "who": "PA · RECORDS ROOM", "dur": 3.4, "text": "\"Smoke reported in the east corridor. Matron Hale — no response. The east door is locked.\""},
]

const POWER_VISION := [
	{"ts": "03:10", "dur": 3.0, "text": "Dr. Hale's voice on the ward PA:\n\"Seal the east wing. Nobody leaves until the morning audit.\""},
	{"ts": "03:12", "dur": 3.0, "text": "The switches drop. Magnetic locks snap shut along the corridor.\nIn the dark, a woman in a matron's gown turns against the current."},
	{"ts": "03:13", "dur": 3.2, "text": "EDITH HALE: \"The patients are still inside. Then give me the key.\"\nShe takes the ward key from your hand — the orderly's key — and walks back in."},
	{"ts": "03:14", "dur": 3.4, "text": "Smoke fills the east corridor. She never comes out. The doors stay locked.\nYou are outside, holding the lock order with your own signature on it."},
]

const MONO := {
	"ch0": "Forty years I've kept away from this corridor. Tonight my feet brought me back.",
	"ch1": "Read what they left behind. Find the key. Find the fuses. Don't let the old routines fool you.",
	"ch2": "The lights just died. If the diary is right, she only moves when nobody's watching.",
	"ch3": "The dark let go. The fuse box is in the generator room — south wall.",
	"ch4": "The east door. I can walk out, same as that night. Or I can finish what she started.",
	"flashlight": "Still on the desk. My hands remember this torch.",
	"corridor": "She's standing at the end of the hall. Matron Hale. Don't look away.",
	"wardkey": "The ward key. Her key — it still fits the treatment room.",
	"fuse": "A ceramic fuse. Two of these and the east wing can wake up.",
	"blackout": "The lights are out. She stops when I look at her — the diary wasn't lying.",
	"dorm_scare": "The lockers. And someone at the wall — there, then gone.",
	"mirror": "She was in the glass. I blink, and I'm alone with my own reflection.",
	"locket": "A locket — inside, a photograph. Edith Hale, smiling, in a garden that no longer exists.",
	"warn_stalk": "She's close. Keep her in sight. Don't blink.",
	"tape_after": "She stayed behind to unlock the doors for the patients. Somebody had to. It should have been me.",
	"vision_after": "It wasn't an accident. The doors were locked on someone's order — my signature.",
	"hunt": "She's hunting now. Keep the beam on her and run east.",
	"doc_note1": "E. Vale signed the intake log. That's my handwriting.",
	"doc_note2": "Patient 41 wrote this. They knew how she moves.",
	"doc_note3": "Dr. Hale calls her 'my wife'. He knew what the lamp does to her.",
	"doc_note4": "Seal the east wing. Signed by the night orderly — E. Vale. I turned the key on her.",
	"doc_file": "Patient 41. Elias Vale, 34. I wasn't staff. I was never staff. I was one of them.",
	"room_intake": "Intake Cell 3. They kept me here the first night.",
	"room_dorm": "Eight beds. The ward slept through the fire. Nobody woke them.",
	"room_washroom": "The water still runs by itself. They said she does her rounds.",
	"room_treatment": "Dr. Hale's theatre. The surgical lamp is still warm.",
	"room_records": "The records room. Somewhere in these files is the truth about that night.",
	"room_dayroom": "The day room. They used to wait here for visitors who never came.",
	"room_generator": "The generator room. The east wing's heart — switched off by hand.",
}

const ENDINGS := {
	"leave": {
		"order": 1, "roman": "I", "name": "The East Door",
		"title": "YOU ESCAPED", "sub": "ENDING I  ·  THE EAST DOOR", "grade": "green",
		"kicker": "03:14 AM  ·  COLD NIGHT AIR",
		"epilogue": "You push through the east door into the cold.\nThe corridor keeps its lights on for nobody. Matron Hale still does her rounds.",
	},
	"free": {
		"order": 2, "roman": "II", "name": "Her Name",
		"title": "SHE RESTS", "sub": "ENDING II  ·  HER NAME", "grade": "gold",
		"kicker": "03:16 AM  ·  THE CORRIDOR IS STILL",
		"epilogue": "\"Edith Hale,\" you say, and press her locket into her open hand.\nShe smiles the way the photograph remembers — and then the corridor is only a corridor.",
	},
	"ashes": {
		"order": 3, "roman": "III", "name": "Ashes",
		"title": "THE NEW MATRON", "sub": "ENDING III  ·  ASHES", "grade": "ember",
		"kicker": "03:20 AM  ·  THE EAST WING BURNS",
		"epilogue": "You feed Patient File 41 to the ward stove and let the east wing burn around its secrets.\nBut a house always keeps a keeper. When the lights come back, someone is walking her rounds. The badge says VALE.",
	},
}

const CHOICE_PROMPT := "The magnetic lock is dead. The east door is open.\nBehind you, the dark is standing very still."


static func choice_options(inv: Dictionary) -> Array:
	var has_file: bool = bool(inv.get("file", false))
	var has_locket: bool = bool(inv.get("locket", false))
	return [
		{
			"id": "leave", "num": "1", "title": "Leave through the East Door",
			"desc": "Walk out into the cold. Let the corridor keep its ghost.",
			"available": true, "need": "",
		},
		{
			"id": "free", "num": "2", "title": "Say her name",
			"desc": "Give back Matron Hale's locket, and call her by name.",
			"available": has_file and has_locket, "need": "LOCKED — needs Matron's Locket + Patient File 41",
		},
		{
			"id": "ashes", "num": "3", "title": "Burn the records",
			"desc": "Feed Patient File 41 to the ward stove. Take her place.",
			"available": has_file, "need": "LOCKED — needs Patient File 41",
		},
	]


static func ending_for(id: String) -> Dictionary:
	return ENDINGS.get(id, ENDINGS["leave"])


static func load_endings(path: String) -> Dictionary:
	var out: Dictionary = {}
	if not FileAccess.file_exists(path):
		return out
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return out
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary:
		for k in parsed:
			if ENDINGS.has(k) and bool(parsed[k]):
				out[k] = true
	return out


static func save_endings(path: String, seen: Dictionary) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(seen))
	f.close()


static func endings_count(seen: Dictionary) -> int:
	var n: int = 0
	for id in ENDING_IDS:
		if bool(seen.get(id, false)):
			n += 1
	return n


static func endings_line(seen: Dictionary) -> String:
	var parts: Array = []
	for id in ENDING_IDS:
		var e: Dictionary = ENDINGS[id]
		parts.append(("◆ " if bool(seen.get(id, false)) else "◇ ") + str(e.name).to_upper())
	return "ENDINGS DISCOVERED  %d/%d    %s" % [endings_count(seen), ENDING_IDS.size(), "    ".join(parts)]
