# ASHGROVE: EAST WING — Full Walkthrough (SPOILERS)

> This document contains the complete solution, item coordinates and story spoilers.
> For a spoiler-free overview see the root [`README.md`](../README.md).

All coordinates are `(x, y, z)` in metres in the game world. The initial state contains 41 colliders (the Day Room table adds one prop collider at runtime), 8 doors, 11 interactable items and 4 notes.

---

## Story recap (full spoilers)

**14 November 1987, 03:10.** Dr. Hale orders the East Wing sealed until the morning audit. The order is signed by night orderly **Elias Vale** — also registered as **Patient 41** ("E. VALE", intake log, 03:10). Matron **Edith Hale**, the doctor's wife and the wing's night matron, refuses to leave her patients locked inside; she demands the keys to go back into the east corridor. Smoke fills the corridor. The East Door locks.

The wing burns. Matron Hale dies looking for her patients. Elias signs the lock order and runs.

**Forty years later.** Elias wakes on the floor of Intake Cell 3. The power is dead, the doors are locked, and the old Matron still walks her rounds. The PA tape in Records Room and the vision triggered by restoring the power replay the last five minutes of that night in order.

The three endings are Elias's choices when he finally stands at the East Door:

1. **Leave through the East Door** — walk out, leave the ghost to her rounds.
2. **Say her name** (requires **Matron's Locket** + **Patient File 41**) — say "Edith Hale", return her locket, let her rest.
3. **Burn the records** (requires **Patient File 41**) — destroy your file in the ward stove and let the house keep a new keeper: someone whose badge says VALE.

---

## Chapters

| # | Id | Title | Opens with | Objective | Enters next chapter when |
|---|---|---|---|---|---|
| 0 | `intake` | I · INTAKE | 03:12 AM. You wake on the floor of Intake Cell 3… | Find a light source | `inv.flashlight && inv.flashlight_on && ev.corridor && inv.notes >= 1` |
| 1 | `rounds` | II · THE ROUNDS | The rounds begin | Find the ward key and 2 fuses | `ev.fuse_cut` (second fuse collected) |
| 2 | `dark` | III · LIGHTS OUT | The lights go out | Survive the dark | `ev.fuse_cut && cut_timer <= 0` (6.5 s blackout ends) |
| 3 | `power` | IV · POWER | The fuse box in the Generator Room | Restore the power | `power_on && ev.vision && room.id == "corridor" && player.x > 15.5` |
| 4 | `eastdoor` | V · THE EAST DOOR | The East Door waits… | Escape — or choose at the Main Doors | Choosing an ending at the Main Doors |

Each chapter shows a full-screen chapter card (chapter numeral, title, two lines of atmosphere) for 4.8 s and plays a chapter stinger; a line of Elias's inner monologue follows. Chapter cards and narration are overlays and do not freeze the simulation. Finishing the power vision while still in Chapter III jumps directly to Chapter IV without a card (so a card never appears during the hunt).

---

## Step-by-step

### 1. Intake Cell 3 — Chapter I

- Start at about (-18.6, -7.4), facing the south wall.
- Take the **Flashlight** from the bedside table at **(-16.50, 0.87, -8.55)** — prompt *Take Flashlight*. Press `F` to switch it on. Monologue: *"Still on the desk. My hands remember this torch."*
- Leave left through the door into the **East Wing Corridor**. Entering the corridor triggers the corridor event: the lights fail briefly and the Matron appears at the far end (apparition, fades after 2.6 s). Monologue: *"She's standing at the end of the hall. Matron Hale. Don't look away."*
- Read any note to reach at least one note read, then Chapter II begins.

### 2. Ward Dormitory

- Take the **Ward Key** from the nightstand at **(-13.00, 0.68, -5.90)** — prompt *Take Ward Key*.
- Walk near the beds to trigger the locker slam and dorm apparition (disappears after 2.6 s).
- Note2 *Patient Diary — torn page* is on the other nightstand at **(-10.90, 0.56, -8.90)**. Reading it freezes the simulation; closing it plays the `doc_note2` monologue and counts toward `inv.notes`.
- Other notes: reading note2 + flashlight on + corridor event done triggers **Chapter II · THE ROUNDS** as soon as all three conditions hold.

### 3. Treatment Room (requires Ward Key)

- Door at (4.0, -1.6). Unlock/use with `E`.
- **Fuse B** on the east shelf at **(8.20, 1.34, -8.35)**.
- Note3 *Dr. Hale's Notes — Treatment Room* on the tray at **(2.00, 0.96, -5.75)** — mentions "my wife".
- The surgical lamp and table are set dressing.

### 4. Records Room

- **Fuse A** on the floor at **(0.35, 0.86, 7.72)**.
- Note4 *Night Staff Memo* on the desk at **(1.25, 0.795, 7.95)** — the lock order, signed E. Vale, night orderly.
- **Tape Recorder** on the desk at **(3.55, 0.80, 7.92)** — prompt *Play Tape Recorder*. Pressing `E` opens the PA tape overlay (freezes the simulation, 5 lines, 03:09–03:14):
  1. 03:09 — Dr. Hale orders the East Wing sealed.
  2. 03:10 — Dr. Hale: *"Seal the east wing. Nobody leaves until the morning audit. That is an order, Vale."*
  3. 03:11 — Matron Hale asks for the keys to go back for her patients.
  4. 03:12 — Smoke in the east corridor; someone is still calling from the dormitory.
  5. 03:14 — The East Door locks; Matron Hale goes back alone.
  Advance lines with `E`/`Enter`/`Space`/left click; `Esc` skips. The tape item is not consumed and can be replayed. Closing it gives a hint and the `tape_after` monologue.
- **Patient File 41** in the box on the floor at **(-0.85, 0.795, 7.90)** — prompt *Read Patient File 41*. Opens as a document, sets `inv.file`, `ev.file_read`, counts as a note read (`inv.notes`), lights the `FILE` chip, and closing it plays the `doc_file` monologue. Do **not** miss this if you want endings II or III.

### 5. Washroom

- Note1 *Intake Log — 14 Nov 1987* by the sink at **(-9.60, 0.905, 9.05)** — shows "E. VALE / Patient 41".
- Walk close to the centre mirror (x ≈ -9, z > 4.0) to trigger the blue silhouette and whisper.

### 6. Second fuse → blackout — Chapter III & Chapter IV

- Picking up the **second fuse** triggers the blackout: all lights die for **6.5 s** (`cut_timer`), Chapter III card appears, and The Matron wakes in `stalk` state.
- **Stalk rules:** she moves at 0.95 m/s along waypoints. Looking at her (in view cone, < 19 m, not occluded by walls) freezes her completely. When she gets within 4.6 m, Elias whispers a warning line.
- Survive until the timer reaches zero: lights come back and **Chapter IV · POWER** starts.

### 7. Generator Room — power, vision, hunt

- **Fuse Box** on the south wall at **(18.78, 1.45, -5.20)** — prompt *Fuse Box — insert 2 fuses*.
- Pressing `E` with both fuses: consumes them, restores the power, unlocks the East Door, and 0.8 s later opens the **power vision** (state `vision`, 4 slides, simulation frozen, cold desaturated post-process, silhouette overlay):
  1. Dr. Hale's voice on the ward PA: *"Seal the east wing. Nobody leaves until the morning audit."*
  2. Matron Hale: *"Give me the keys. My patients are still in there."*
  3. Smoke; the east corridor; a door that will not open.
  4. The East Door locks. Somebody signs the order. / Forty years, and the corridor is still waiting.
- Advance with `E`/`Enter`/`Space`, `Esc` skips all remaining slides. When the vision ends: `ev.vision = true`, `vision_after` monologue, hint *"Power restored! The main doors are unlocked — run EAST!"*, The Matron enters `hunt`, appearing at a waypoint at least 9 m from the player (with a `hunt` stinger and a second monologue after 1.8 s).
- **Hunt rules:** 2.85 m/s; slowed to 0.55 m/s while illuminated by the flashlight beam **and** looked at.
- Objective changes to *"Escape — or choose at the Main Doors (east end of the corridor)"*.

### 8. Day Room (optional, needed for ending II)

- The Day Room is on the south side of the corridor's east section. On the small table is **Matron's Locket** at **(16.80, 0.60, 6.60)** — prompt *Take Matron's Locket*. Sets `inv.locket` and lights the `LOCKET` chip.
- Reaching the corridor's east section (x > 15.5) with power on and the vision done triggers **Chapter V · THE EAST DOOR**.

### 9. Main Doors — ending choice

- The Main Doors are at **(22.0, 0.0)** at the east end of the corridor. Press `E`: the door opens over 1.35 s, then the **ending choice** screen appears (simulation frozen, mouse released):
  1. **Leave through the East Door** — always available.
  2. **Say her name** — needs `inv.locket && inv.file`.
  3. **Burn the records** — needs `inv.file`.
- Choose with `1`/`2`/`3` (top row or numpad), or click a panel. Locked options are dimmed with `LOCKED — needs …`; selecting one plays a refusal sound and shows the missing requirement under the panels. `Esc` returns to the game (you can walk away and come back).
- The win sequence lasts 1.15 s, then the ending screen appears with title, subtitle, epilogue, `Ending / Time / Notes read / Caught` stats and the discovered-endings line. The ending is registered and saved to `user://endings.json` when the win finishes.
- Press `R`, `Enter`, `Space` or click to restart. Discovered endings persist across runs and are shown on the title screen (`ENDINGS DISCOVERED n/3`, `◆` seen / `◇` unseen).

---

## Endings

| # | Id | Option | Title / Subtitle | Requires | Grade (post-process) |
|---|---|---|---|---|---|
| 1 | `leave` | Leave through the East Door | YOU ESCAPED / Ending I · The East Door | nothing | `green` (fade to pale green-white) |
| 2 | `free` | Say her name | SHE RESTS / Ending II · Her Name | `inv.locket` + `inv.file` | `gold` (warm gold, `u_free`) |
| 3 | `ashes` | Burn the records | THE NEW MATRON / Ending III · Ashes | `inv.file` | `ember` (ember orange-red, `u_ash`) |

Ending saves: `user://endings.json` (on Windows: `%APPDATA%\Godot\app_userdata\<project>\endings.json`). The `-- --shots` screenshot mode disables persistence so captures never pollute a real save.

---

## Items and points of interest

| Item | Position (x, y, z) | Room | Effect |
|---|---|---|---|
| Flashlight | (-16.50, 0.87, -8.55) | Intake Cell 3 | `inv.flashlight`; toggle with `F` |
| Ward Key | (-13.00, 0.68, -5.90) | Ward Dormitory | opens Treatment Room |
| Ceramic Fuse A | (0.35, 0.86, 7.72) | Records Room | inserts into fuse box |
| Ceramic Fuse B | (8.20, 1.34, -8.35) | Treatment Room | inserts into fuse box |
| Note1 — *Intake Log — 14 Nov 1987* | (-9.60, 0.905, 9.05) | Washroom sink | note / monologue |
| Note2 — *Patient Diary — torn page* | (-10.90, 0.56, -8.90) | Ward Dormitory nightstand | note / monologue |
| Note3 — *Dr. Hale's Notes — Treatment Room* | (2.00, 0.96, -5.75) | Treatment Room tray | note / monologue |
| Note4 — *Night Staff Memo* | (1.25, 0.795, 7.95) | Records Room desk | note / monologue |
| Tape Recorder | (3.55, 0.80, 7.92) | Records Room desk | plays PA tape (5 lines); not consumed, replayable |
| Patient File 41 | (-0.85, 0.795, 7.90) | Records Room floor box | document; `inv.file`, `ev.file_read`, counts as note |
| Matron's Locket | (16.80, 0.60, 6.60) | Day Room small table | `inv.locket`; required for `free` |
| Fuse Box | (18.78, 1.45, -5.20) | Generator Room south wall | power, vision, unlock exit, hunt |
| Main Doors | (22.0, 0.0) | East corridor | ending choice |
| Mirror silhouette | (-9.0, 1.62, 8.842) | Washroom (proximity) | 2.4 s scare |

HUD chips: `FLASHLIGHT`, `WARD KEY`, `FUSES 0/2`, `NOTES 0/4`, `LOCKET`, `FILE`.

---

## The Matron

| State | Behaviour |
|---|---|
| `dormant` | Invisible and non-colliding before power is restored |
| `apparition` | Scripted scares (corridor end, dormitory, treatment room), timed, harmless |
| `stalk` | Blackout phase: 0.95 m/s, freezes when looked at (or lit + looked at); warns when within 4.6 m |
| `hunt` | After power: 2.85 m/s, slowed to 0.55 m/s when lit by the flashlight and looked at |
| Capture | Distance < 1.05 m: jumpscare → 0.72 s capture timer → death screen "SHE FOUND YOU"; `R` restarts, catch counter kept |
| Doors | Opens any unlocked door she reaches (creak sound) |

---

## Reset / persistence rules

- `R` restarts the run: items, doors, fuses, notes, chapter, events and objectives reset; `kills` (times caught) is kept within the session, and `endings_seen` persists for the session and on disk.
- Walking into the same room again does not replay its first-entry monologue (`beats["room_…"]`).
- The tape can be replayed; `ev.tape` is recorded on the first play.
