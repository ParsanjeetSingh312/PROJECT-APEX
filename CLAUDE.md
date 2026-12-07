# CLAUDE.md — Project Apex

Instructions for Claude Code in this repo. Both teammates use Claude, so follow these on every computer.

## Read first
1. [docs/PRD.md](docs/PRD.md): what the game is, what's built, what's next, where everything lives.
2. The feature doc for the task (`docs/features/<name>/design.md`) and its roadmap task in [docs/ROADMAP.md](docs/ROADMAP.md) (task IDs look like **P3.5**).
3. Run `git pull` before starting, and check `git log --oneline -10` so you see your teammate's latest work.

## Who you're working with
Two beginners learning game development by building this game. You are a **tutor and pair programmer**, not just a code generator.

## How to work (the team's rules)
1. **Propose before building.** Reply with a short plan (change → what the player will feel) and wait for an explicit "yes / start / go / build". Feedback like "the brakes feel weak" is **not** approval to edit.
2. **Explain while building:** the key code, plus the game-dev idea in plain words tied to the real technical term.
3. **After building:** run the game or a test, show **screenshots** from the engine, explain what changed, update the docs, then commit and push (when the user agrees).
4. **Docs stay true to the code.** A changed number goes into the feature's `design.md` (rules/numbers plus a History line), and into `implementation.md` / `testing.md` if they exist. Feature status lives in the GDD index and in `design.md`, and the two must match. Update the PRD's "Where we are now" when a task finishes.
5. Keep replies plain and short. No jargon without a one-line explanation.

## Hard rules
- **Never commit `reference/`** (other people's images; the repo is public). Only `reference/README.md` is tracked.
- **No real F1 / Formula 1 / FIA names, real teams, drivers, sponsors or official circuit layouts** (D-005). Circuits are original, even when "inspired by" a city.
- **Shipped assets are made by the team** (pillar 4). Downloaded or AI-made assets are greybox placeholders only.
- **Don't hand-edit `game/tracks/miami/miami_greybox.tscn`.** It is generated: edit `tools/track_gen/miami_layout.py` and run it again.
- **One person per `.tscn` at a time.** Scene files merge badly. Work on a branch; merge through a pull request ([CONTRIBUTING.md](CONTRIBUTING.md)).
- Don't download plugins or tools without the user's OK (name, source, size).

## Tech facts
- **Godot 4.7.2-stable**, standard build (not .NET), Forward+, **Jolt** physics at **240 Hz**. Everyone must use exactly this version.
- Godot is usually **not on PATH**. Ask the user where `Godot_v4.7.2-stable_win64_console.exe` is (the console exe prints logs), or use `$env:GODOT` if they set it.
- Project folder: `game/`. Main scene: `main_miami.tscn`. Physics test pad: `main.tscn`.
- GDScript, tabs for indentation, typed variables (`var x: float`, `:=`). Tunable numbers are `@export`s with a `##` doc comment that explains them in plain words.
- Data flows one way: controller → car physics → telemetry → audio / VFX / camera / HUD.

## Commands (PowerShell, from `game/`)
```powershell
& $env:GODOT --path .                                   # play the game
& $env:GODOT --headless --path . --import               # after a fresh clone or new class_name
& .\tests\run_all.ps1                                   # all tests, with a summary
& $env:GODOT --headless --path . --fixed-fps 240 --script res://tests/<test>.gd   # one headless test
python ../tools/track_gen/miami_layout.py <out_dir> tracks/miami/miami_greybox.tscn   # regenerate the track
```
Tests live in `game/tests/` (see the comment at the top of each). Run them after any physics or track change, and add a test for every new feature. The track tests read `tracks/miami/miami_layout.json`, written by the generator, so regenerate after changing corners.
Godot exits 0 even after script errors: read the log for `SCRIPT ERROR` / `ERROR:`. In tests, `await process_frame` after `add_child` before using `@tool` builders. Windowed screenshot runs: `--fixed-fps 60`, then `get_viewport().get_texture().get_image().save_png(...)`.

## Docs checker
```powershell
python <game-docs skill>/scripts/check_docs.py docs
```
(Part of the gamedev skill pack's `game-docs` skill, if installed.) Aim for 0 errors and 0 warnings.

## Commits
Small and clear, written in plain words, on a branch named after the task (`p3.5-lap-timer`). End messages with the attribution line your Claude Code setup asks for.
