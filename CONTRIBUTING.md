# Contributing

Thanks for taking a look at *ASHGROVE: EAST WING*! Contributions of all sizes are welcome — bug reports, fixes, performance improvements, accessibility tweaks or documentation updates.

## Ground rules

- Be kind and constructive; see [`CODE_OF_CONDUCT.md`](CODE_OF_CONDUCT.md).
- Keep the project dependency-free: pure GDScript, Godot 4.8-stable, **no external assets** (all textures, models, audio and UI are generated in code; the only binary assets are the bundled DejaVu fonts).
- Preserve the PS1-era look and the existing gameplay balance unless the change is explicitly about them.

## Getting set up

```bash
git clone https://github.com/YOUR_GITHUB_USERNAME/ashgrove-east-wing.git
cd ashgrove-east-wing
godot --headless --path . --import
godot --headless --path . --script res://tests/test_game.gd   # expect 107/107
godot --path .                                               # play
```

Godot 4.8-stable is required (the project uses `class_name`, `4.8` features and export presets for 4.8 templates).

## Making a change

1. Open an issue first for larger changes so the direction can be agreed on.
2. Create a topic branch: `git checkout -b fix/flashlight-flicker`.
3. Keep logic in the headless-testable pure-logic scripts (`game.gd`, `player.gd`, `entity.gd`, `story.gd`, `data.gd`) and presentation in the view scripts (`world.gd`, `hud.gd`, `audio.gd`, `main.gd`).
4. Code style: GDScript tabs for indentation, `snake_case` functions/variables, `PascalCase` classes, typed signatures where practical. `.editorconfig` and `.gitattributes` take care of line endings.
5. **Tests**: add or update checks in `tests/test_game.gd` for every logic change. The suite must finish with `107/107` or more and exit code 0. For story changes, update `docs/WALKTHROUGH.md`.
6. If you change the UI or shaders, run the screenshot mode on a machine with OpenGL/Xvfb and inspect the output:
   ```bash
   DISPLAY=:1 LIBGL_ALWAYS_SOFTWARE=1 godot --path . --rendering-driver opengl3 \
     --resolution 1600x900 -- --shots
   ```
7. Commit with a clear message (e.g. `fix: freeze stalk timer during pause`) and open a pull request describing what changed and how you verified it.

## Reporting bugs

Please include:

- your OS and Godot version (or which release zip you ran),
- steps to reproduce,
- what you expected vs. what happened,
- any console output (`godot --path .` logs, or the browser console for the Web build),
- whether it happens from source, the Linux build, the Windows build or the Web build.

## Adding content

- Story text, chapter data, endings and save helpers belong in `scripts/story.gd`.
- New interactables go in `scripts/data.gd` (initial state) plus model/dressing in `scripts/world.gd`.
- New synthesized sounds go in `scripts/audio.gd` and follow the existing `if not ok: return` guard pattern.
- New post-process effects are uniforms in `shaders/post.gdshader`, driven from `scripts/main.gd` (`_sync_visual`).

## License

By contributing you agree that your contributions are licensed under the MIT License (see [`LICENSE`](LICENSE)).
