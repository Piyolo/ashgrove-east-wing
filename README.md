# ASHGROVE: EAST WING

![ASHGROVE: EAST WING title screen](docs/screenshots/01_title.jpg)

![Godot](https://img.shields.io/badge/Godot-4.8--stable-478cbf?logo=godot-engine&logoColor=white)
![License](https://img.shields.io/badge/license-MIT-green)
![Platform](https://img.shields.io/badge/platform-Windows%20%7C%20Linux%20%7C%20Web-lightgrey)
![Tests](https://img.shields.io/badge/tests-107%2F107-brightgreen)

A PS1-style first-person horror short story rebuilt in **Godot 4.8** — no external art or audio assets, everything (rooms, models, textures, shaders, UI and synthesized sound) is generated in GDScript at runtime.

**14 November 1987, 3 a.m. — Ashgrove Sanitarium, East Wing.** The power is out. The doors are locked. Matron Hale still does her rounds.

You are **Elias Vale**, Patient 41 and night orderly. You signed the lock order that sealed the East Wing, and you ran. Forty years later you wake on the floor of Intake Cell 3 with the lights dead and the corridor exactly as you left it. Find the fuses, restore the power, walk out of the East Door — or face what you left behind.

---

## Screenshots

| | |
|---|---|
| ![Chapter card](docs/screenshots/16_chapter_card.jpg) | ![Intake cell and flashlight](docs/screenshots/02_intake_flashlight.jpg) |
| Chapter I card — every chapter opens with a title card and a new objective | Intake Cell 3 — find a light source |
| ![Corridor figure](docs/screenshots/03_corridor_figure.jpg) | ![Dorm apparition](docs/screenshots/04_dorm_apparition.jpg) |
| The corridor goes dark and someone is standing at the far end | Ward Dormitory — the lockers slam and an apparition appears |
| ![Washroom mirror](docs/screenshots/05_washroom_mirror.jpg) | ![Generator fuse box](docs/screenshots/07_generator_fusebox.jpg) |
| Washroom mirror | Generator Room — insert two fuses |
| ![Corridor hunt](docs/screenshots/08_corridor_hunt.jpg) | ![Note overlay](docs/screenshots/11_note.jpg) |
| Power restored — the Matron hunts | Read the notes scattered around the wing |
| ![PA tape](docs/screenshots/17_tape.jpg) | ![Power vision](docs/screenshots/18_vision.jpg) |
| Records Room — play the PA tape from 1987 | The vision behind the power switch |
| ![Final choice](docs/screenshots/19_choice.jpg) | ![Ending: She Rests](docs/screenshots/20_ending_free.jpg) |
| Final choice at the East Door | Ending II — *Her Name* |
| ![Ending: The New Matron](docs/screenshots/21_ending_ashes.jpg) | ![Title with endings](docs/screenshots/22_title_endings.jpg) |
| Ending III — *The New Matron* | Discovered endings are tracked on the title screen |

More in [`docs/screenshots/`](docs/screenshots/) (16 screenshots).

---

## Features

- **Complete narrative** — 5 titled chapters with full-screen chapter cards and updated objectives, inner-monologue subtitles triggered by location / events / progress, 4 rewritten notes that fit together into one story, and two scripted story sequences (a PA tape in the Records Room and a vision when the power returns).
- **Three endings** chosen at the East Door with different text, colour grading and results. Endings are saved to `user://endings.json`, shown on the title screen and in the ending summary.
- **PS1 aesthetic** — 480×270 internal 3D resolution upscaled with nearest-neighbour, vertex snapping, affine texture warp, 30-level ordered dithering, scanlines, chromatic aberration, fog, film grain, VHS roll bars.
- **The Matron AI** — dormant until the power returns; stalks during blackouts (frozen while you look at her), hunts after power is restored (slowed by flashlight + gaze). Getting caught triggers a jumpscare and a death screen.
- **Fully procedural content** — 30+ pixel textures, merged box/panel geometry, synthesized ambience loops and sound effects, all UI built in code. No external models, images or audio files (only four DejaVu font files).
- **Story sound & post-processing** — chapter stingers, tape mechanics, locket chime, vision pulse, per-ending music stings; `u_free` (warm gold), `u_ash` (ember orange), `u_vision` (cold desaturated) post-process grades.
- **Headless-testable logic** — game logic (`game.gd`, `player.gd`, `entity.gd`, `story.gd`) is independent of rendering; 107 automated checks run without a GPU.
- **Three exports** — Linux x86_64, Windows x86_64 (single self-contained `.exe`) and single-threaded Web (works on plain static hosting, no COOP/COEP headers needed).

---

## Controls

| Input | Action |
|---|---|
| `W A S D` / Arrow keys | Move |
| Mouse | Look (click the window to capture the pointer) |
| `Shift` | Sprint (uses stamina) |
| `E` | Interact / pick up / open door / read / close note; advance tape & vision |
| `F` | Toggle flashlight |
| `Esc` | Pause / resume; close note; skip tape & vision; back out of the ending choice |
| `R` | Restart run (keeps discovered endings) |
| `M` | Mute |
| `Enter` / `Space` / left click | Start on title; restart on death/ending screen; advance tape & vision |
| `1` `2` `3` (or numpad, or click a panel) | Choose an ending at the East Door |

---

## Story

**1987.** Elias Vale is the East Wing's night orderly and Patient 41. Under Matron Edith Hale he did the light work. The night the wing burned, Dr. Hale ordered him to sign the lock order — *"Seal the east wing. Nobody leaves until the morning audit. That is an order, Vale."* Matron Hale went back into the east corridor for her patients. She never came out. Elias signed, and ran.

**Now.** He wakes in Intake Cell 3, forty years later. The power is out, the doors are locked, and Matron Hale still walks her rounds. Restoring power opens the East Door — and the truth about what happened that night.

### Chapters

| # | Chapter | Chapter card opens with | New objective | Advances when |
|---|---|---|---|---|
| I | **INTAKE** | 03:12 AM. You wake on the floor of Intake Cell 3 with a stranger's name in your mouth. | Find a light source | Flashlight acquired & switched on + corridor event triggered + at least 1 note read |
| II | **THE ROUNDS** | The rounds begin | Find the ward key and 2 fuses | Collecting the 2nd fuse (triggers the blackout) |
| III | **LIGHTS OUT** | The lights go out for 6.5 seconds | Survive the dark | Blackout timer expires, lights return |
| IV | **POWER** | The fuse box in the Generator Room | Restore the power | Power restored + power vision finished + back in the east corridor (x > 15.5) |
| V | **THE EAST DOOR** | The East Door waits at the end of the corridor | Escape — or choose at the Main Doors | Choosing an ending at the Main Doors |

### Three endings

| # | Id | Choice | Title | Unlock condition | Result |
|---|---|---|---|---|---|
| 1 | `leave` | Leave through the East Door | **YOU ESCAPED** — Ending I · The East Door | Always available | You push through into the cold. The corridor keeps its lights on for nobody; Matron Hale still does her rounds. Green-white victory grade. |
| 2 | `free` | Say her name | **SHE RESTS** — Ending II · Her Name | **Matron's Locket** (Day Room) + **Patient File 41** (Records Room) | "Edith Hale," you say, and press her locket into her open hand. She smiles the way the photograph remembers — then the corridor is only a corridor. Warm gold grade. |
| 3 | `ashes` | Burn the records | **THE NEW MATRON** — Ending III · Ashes | **Patient File 41** | You feed Patient File 41 to the ward stove and let the East Wing burn down around its secrets. But a house always keeps a keeper — when the lights come back, someone is walking her rounds. The badge says VALE. Ember orange grade. |

Locked options are dimmed and show `LOCKED — needs …`; pressing a locked option plays a refusal sound and shows what is missing. The choice menu freezes the simulation and `Esc` returns to play.

> **Full walkthrough, item coordinates and spoiler details:** [`docs/WALKTHROUGH.md`](docs/WALKTHROUGH.md)
>
> <details>
> <summary>Spoiler: quick walkthrough (click to expand)</summary>
>
> 1. **Intake Cell 3** — take the flashlight from the bedside table (-16.5, -8.55), press `F`. Leave into the corridor: the lights die and the Matron appears at the far end.
> 2. **Ward Dormitory** — take the **Ward Key** (-13.0, -5.9) from the nightstand; read note2; a locker slams and an apparition flashes past.
> 3. **Treatment Room** (needs key) — take **Fuse B** (8.2, -8.35); note3 is on the tray.
> 4. **Records Room** — take **Fuse A** (0.35, 7.72) from the floor; note4 is on the desk; the **PA tape** (3.55, 7.92) replays the night of the fire; **Patient File 41** (-0.85, 7.90) is in the box on the floor.
> 5. **Washroom** — note1 is by the sink; walking up to the mirror triggers the mirror scare.
> 6. Picking up the second fuse cuts the power for 6.5 s and Chapter III begins; the Matron stalks the corridor — **keep looking at her to freeze her**.
> 7. **Generator Room** — insert both fuses at the fuse box (18.78, -5.2). The power vision plays (skip with `E`), then the Matron hunts. Run east.
> 8. **Day Room** (optional) — take **Matron's Locket** (16.8, 6.6) from the small table.
> 9. **Main Doors** (22.0, 0.0) — press `E`, then choose ending 1, 2 or 3.
>
> </details>

---

## How to Play

### Download a build

Pre-built binaries are attached to the repository's **Releases** page (tag `v1.0.0`):

| Platform | File | Notes |
|---|---|---|
| **Windows 10/11 x64** | `ashgrove-windows-x64.zip` | Unzip and double-click `ashgrove.exe` — a single self-contained executable. If SmartScreen warns, choose *More info → Run anyway* (unsigned Godot export). |
| **Linux x64** | `ashgrove-linux-x64.zip` | `chmod +x ashgrove.x86_64 && ./ashgrove.x86_64` |
| **Web** | `ashgrove-web.zip` | Serve the folder with any static HTTP server, e.g. `python3 -m http.server 8080`, then open `http://localhost:8080/`. No COOP/COEP headers needed. |

The Web build can also be published with GitHub Pages using the optional workflow in `.github/workflows/pages.yml` (enable *Settings → Pages → Source: GitHub Actions*, then run the workflow).

### Run from source

Requires **Godot 4.8-stable** (standard build, not .NET). No plugins or external assets needed.

```bash
git clone https://github.com/YOUR_GITHUB_USERNAME/ashgrove-east-wing.git
cd ashgrove-east-wing

# First import (creates the .godot cache and registers classes)
godot --headless --path . --import

# Play
godot --path .
```

In the editor: `godot --path . -e`, then press **F5** (main scene is `main.tscn`).

On a headless server without a GPU (Xvfb + Mesa llvmpipe):

```bash
DISPLAY=:1 LIBGL_ALWAYS_SOFTWARE=1 godot --path . --rendering-driver opengl3 --resolution 1600x900
```

---

## Project Structure

```
ashgrove-repo/
├─ project.godot / main.tscn / export_presets.cfg
├─ scripts/
│  ├─ noise.gd        deterministic noise / mulberry32 RNG
│  ├─ story.gd        story data: 5 chapters, monologues, PA tape, power vision, 3 endings + endings save/load
│  ├─ data.gd         pure data: colliders, rooms, doors, items, note texts, initial state
│  ├─ player.gd       PlayerState: movement, collision slide, sprint stamina, pitch (pure logic)
│  ├─ entity.gd       EntityState: The Matron state machine and waypoint AI (pure logic)
│  ├─ game.gd         Game: state machine, interactions, events, timers, chapter flow, ending choice, win/lose
│  ├─ texgen.gd       TexGen: all 64–128 px procedural pixel textures
│  ├─ meshkit.gd      MeshKit: merges boxes/panels/quads into low-draw-call ArrayMeshes
│  ├─ world.gd        WorldView: builds the East Wing, lights, doors, mirror scare, dust, prop models
│  ├─ entity_view.gd  EntityView: layered cylinder/limb Matron model and animation sync
│  ├─ audio.gd        SynthAudio: AudioStreamGenerator synth loops and SFX (incl. chapter/tape/locket/vision/ending)
│  ├─ hud.gd          GameHud: title, HUD, notes, chapter cards, monologue, tape/vision overlays, choice menu, ending screen
│  └─ main.gd         Main: render pipeline, input, flashlight/fill light, post-process, `-- --shots` capture mode
├─ shaders/
│  ├─ ps1.gdshader        vertex snapping + point-filtered textures + vertex colour/fog
│  ├─ ps1_decal.gdshader  decals / silhouettes / light cones
│  ├─ ps1_add.gdshader    additive glow decals
│  ├─ ps1_dust.gdshader   camera-facing dust motes
│  └─ post.gdshader       full-screen post: CA, dithering, scanlines, grain, vignette, fear/death/win/free/ash/vision grades
├─ fonts/             DejaVu Sans Mono + DejaVu Serif (with LICENSE-DejaVu.txt)
├─ tests/
│  ├─ test_game.gd    headless logic tests (107 checks)
│  └─ test_report.json  generated by the last run (git-ignored)
├─ docs/
│  ├─ WALKTHROUGH.md  full spoiler walkthrough, item table, The Matron rules
│  ├─ BUILDING.md     export and CI details
│  └─ screenshots/    16 optimized screenshots (1280×720 JPEG)
├─ packaging/         README files bundled into release zips
├─ .github/workflows/ build.yml (test + exports + release), pages.yml (optional Web deploy)
├─ CHANGELOG.md / CONTRIBUTING.md / CODE_OF_CONDUCT.md / GITHUB_PUSH.md
├─ LICENSE / .gitignore / .gitattributes / .editorconfig
└─ README.md
```

---

## Testing

Logic is decoupled from rendering, so the entire game can be tested headless:

```bash
godot --headless --path . --import      # once, to register class_name Story etc.
godot --headless --path . --script res://tests/test_game.gd
```

Expected output ends with:

```
==== SUMMARY: 107/107 checks passed ====
```

and writes `tests/test_report.json` (`checks_passed: 107`, `checks_total: 107`, `failed: 0`). The script exits non-zero if any check fails.

What is covered (60 original gameplay checks + 47 story-layer checks):

- initial state, objectives, movement/sprint stamina, wall and door collision, all 8 doors (prompt/open/close/locked), corridor event and apparition, flashlight pickup and toggle, note overlay freezing simulation, ward key, fuses, blackout timer, stalk wake-up, gaze-freeze, flashlight+gaze slow, capture → death → `death_t`, restart reset, kill counter persistence, pause freeze/resume, fuse box → exit unlock → hunt distance, objectives
- story data (5 chapters, 3 endings), 11 items, chapter card timer, chapter 0 monologue, full chain 0→1→2→3→4 (note document monologue, blackout end, fuse box → vision, corridor east → Chapter V card), Chapter 2→3 light restore, room-entry monologue triggers only once, Patient File 41 (document, flag, notes count, monologue, unlock), Matron's Locket, PA tape (clock frozen, line advance, end monologue, replayable), ending choice unlock matrix (no items / file only / file + locket), locked refusal + message, cancel, leave/free/ashes win sequences and recording, endings line `3/3`, distinct grades, `user://` JSON persistence across `Game` instances

Headless smoke test (starts the real main scene for 90 frames):

```bash
godot --headless --path . --quit-after 90
```

Screenshot mode (writes 20 PNGs to `screenshots/`, requires a display or Xvfb):

```bash
DISPLAY=:1 LIBGL_ALWAYS_SOFTWARE=1 godot --path . --rendering-driver opengl3 --resolution 1600x900 -- --shots
```

---

## Building & Exporting

Full details (template installation, CI caching notes, manual commands) are in [`docs/BUILDING.md`](docs/BUILDING.md). Short version:

1. Install **Godot 4.8-stable** and its **export templates** into `~/.local/share/godot/export_templates/4.8.stable/` (Linux, Windows x86_64, and `web_nothreads_release.zip` for the Web preset).
2. Import once: `godot --headless --path . --import`
3. Export with the presets defined in `export_presets.cfg`:

```bash
godot --headless --path . --export-release "Linux"           build/linux/ashgrove.x86_64
godot --headless --path . --export-release "Windows Desktop" build/windows/ashgrove.exe
godot --headless --path . --export-release "Web"             build/web/index.html
```

| Preset | Output | Notes |
|---|---|---|
| `Linux` | `build/linux/ashgrove.x86_64` | x86_64, PCK embedded, single file (~77 MB) |
| `Windows Desktop` | `build/windows/ashgrove.exe` | x86_64, `embed_pck=true`, single self-contained PE32+ GUI exe (~106 MB), unsigned |
| `Web` | `build/web/index.html` + `.wasm` + `.pck` | Single-threaded, no COOP/COEP required |

All presets exclude `tests/*, tools/*, screenshots/*, build/*`.

### CI / GitHub Actions

[`.github/workflows/build.yml`](.github/workflows/build.yml) runs on pushes, PRs, tags and manual dispatch:

- **test job** — downloads Godot 4.8-stable (cached), imports the project, runs the 107-check headless suite, asserts the report is exactly 107/107 and uploads `test_report.json`.
- **export job** — downloads Godot + the matching export templates (extracting only Linux, Windows x86_64 and Web templates, cached), exports all three platforms, packages `ashgrove-linux-x64.zip`, `ashgrove-windows-x64.zip`, `ashgrove-web.zip` plus `SHA256SUMS.txt`, uploads them as workflow artifacts, and **on any `v*` tag** publishes a GitHub Release with those zips via `softprops/action-gh-release@v2`.

[`.github/workflows/pages.yml`](.github/workflows/pages.yml) is an optional manual/tag workflow that exports the Web build and deploys it to GitHub Pages.

> The workflow files were syntax-checked locally and mirror commands verified in a Linux sandbox, but they have not been executed on GitHub-hosted runners yet. See `docs/BUILDING.md` for the one-time setup (Pages source, release permissions) and troubleshooting notes.

---

## Known Limitations

- **Windows build not tested on real Windows** — it was smoke-tested on Linux under wine 6.0 + Xvfb + Mesa llvmpipe (headless start + full 20-screen scripted capture, no script errors). It is an unsigned Godot export: SmartScreen/antivirus may warn, and no custom icon or version resource is embedded. `macOS` is not exported.
- **Audio not auditioned by ear** — all sound is synthesized in code and is exercised in logic tests and dummy-driver runs, but has not been mixed or listened to on real audio hardware; tone parameters are design values only.
- **UI event paths** — ending choice logic is covered by tests via `Game.choose()`; the `1/2/3` key and mouse-click event plumbing into `Game.choose()` is wired in `main.gd`/`hud.gd` but is not automated, and pointer-lock mouse look cannot be tested under Xvfb.
- **Web** — verified only in Chromium (Google Chrome + SwiftShader on Linux); Firefox/Safari and touch/gamepad controls are untested. Keyboard is the only input.
- **Software rendering only in CI/sandbox testing** — no frame-rate claims are made for real GPUs.
- **Screenshot mode** (`-- --shots`) teleports the player and sets state directly for deterministic captures; the time/notes values shown on ending screenshots 12/20/21 are scripted presentation values.
- **Fonts** — DejaVu Sans Mono / Serif are used instead of the original web build's Manrope / IBM Plex to avoid network fonts; see `fonts/LICENSE-DejaVu.txt`.
- **Pause** freezes the simulation but does not silence ambient loops.

---

## Credits

- **Engine** — [Godot Engine](https://godotengine.org) 4.8-stable (MIT).
- **Fonts** — DejaVu Sans Mono and DejaVu Serif, Bitstream Vera / DejaVu license (`fonts/LICENSE-DejaVu.txt`).
- **Design, code, art & sound** — original PS1-style horror short *ASHGROVE: EAST WING*; this Godot 4 rebuild recreates the earlier WebGL/three.js version with every texture, model, shader, UI element and sound generated procedurally in code.
- **CI** — GitHub Actions with `actions/checkout`, `actions/cache`, `actions/upload-artifact`, `softprops/action-gh-release`, `actions/deploy-pages`.

## License

[MIT](LICENSE) for the source code and original assets. The DejaVu fonts are covered by their own license in [`fonts/LICENSE-DejaVu.txt`](fonts/LICENSE-DejaVu.txt). Godot Engine is MIT-licensed.

## Contributing

See [`CONTRIBUTING.md`](CONTRIBUTING.md) and [`CODE_OF_CONDUCT.md`](CODE_OF_CONDUCT.md). Run the headless test suite before opening a pull request.

## Repository Setup

New to this repository? [`GITHUB_PUSH.md`](GITHUB_PUSH.md) contains copy-paste commands for pushing it to GitHub, attaching release binaries to `v1.0.0`, and enabling GitHub Pages for the Web build.
