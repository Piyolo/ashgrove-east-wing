# Changelog

All notable changes to this project are documented here. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and this project uses [Semantic Versioning](https://semver.org/).

## [1.0.0] — 2026-12-17

First public release of the Godot 4 rebuild, including the full narrative layer and Windows/Linux/Web exports.

### Added

- **Godot 4.8 rebuild of *ASHGROVE: EAST WING*** — full PS1-style first-person horror experience: 7 rooms of the East Wing, 8 doors, 11 interactable items, 4 notes, The Matron AI (dormant / apparition / stalk / hunt), flashlight and sprint mechanics, jumpscare, death screen, pause and restart.
- **Narrative layer**
  - 5 titled chapters (I INTAKE, II THE ROUNDS, III LIGHTS OUT, IV POWER, V THE EAST DOOR), each with a chapter card and updated objective.
  - Inner-monologue subtitles triggered by room entry, items, notes, blackout, chase and proximity, plus the story of Elias Vale (Patient 41, night orderly) and Matron Edith Hale.
  - Rewritten notes that form a coherent story arc.
  - Scripted sequences: the 5-line PA tape in the Records Room and the 4-slide power-restored vision with cold desaturated grading.
  - New items: Tape Recorder, Patient File 41, Matron's Locket (with procedural models), plus new HUD chips (`LOCKET`, `FILE`).
- **Three endings** chosen at the East Door (`leave` / `free` / `ashes`) with distinct text, post-process grades and unlock conditions; endings persisted to `user://endings.json`, displayed on the title screen and in the ending summary.
- **Story audio and post-processing** — chapter, tape, locket, vision and ending stings; `u_free`, `u_ash`, `u_vision` uniforms in `post.gdshader`.
- **Exports** — Linux x86_64, Windows x86_64 (single self-contained `.exe` with embedded PCK) and Web (single-threaded, no cross-origin isolation required).
- **Tests** — 107 headless logic checks (60 gameplay + 47 story layer) in `tests/test_game.gd`, with JSON report output.
- **CI** — `.github/workflows/build.yml` runs tests, exports all three platforms, uploads artifacts and publishes a GitHub Release on `v*` tags; optional `.github/workflows/pages.yml` deploys the Web build to GitHub Pages.
- **Docs** — English README with gallery, `docs/WALKTHROUGH.md` (spoilers), `docs/BUILDING.md`, `GITHUB_PUSH.md`, MIT license, DejaVu font license, contributing guide and code of conduct.

### Known limitations

- Windows build was smoke-tested under wine 6.0 + Xvfb + Mesa llvmpipe only, not on real Windows; the `.exe` is unsigned (SmartScreen may warn) and has no custom icon/version resource.
- Audio is synthesized and tested by logic/dummy-driver runs, not auditioned on real audio hardware.
- Web build verified only in Chromium on Linux; mouse pointer lock and ending-menu mouse/key event plumbing are not automated.
- macOS is not exported.
