# Project Apex — Product Requirements Document (PRD)

**Version:** 1.0 · **Updated:** 2026-12-07 · [GDD](GDD.md) · [Roadmap](ROADMAP.md) · [Architecture](ARCHITECTURE.md) · [Collaboration](../CONTRIBUTING.md)

This is the **one document to read first**, for a new teammate or a new Claude session. It sums up what we're making, why, what's built, how it's built and what comes next. The details live in the linked docs. When the PRD and a linked doc disagree, the linked doc is correct: fix the PRD.

---

## 1. The product in one paragraph

**Project Apex** *(working title)* is an original, realistic 3D open-wheel racing game, like a modern F1 car, built in **Godot 4.7.2**. You race through three short, separate driver stories in three invented circuits: **sunny Miami**, **neon Las Vegas at night** and a **cherry-blossom circuit in Japan**. The fun from second to second is braking late, hitting the apex and managing grip at 300+ km/h. The physics is real (tyre grip, downforce, weight transfer), but assists make it enjoyable on a gamepad ("sim-cade"). Two beginners are making it as a learning project that should grow into a Steam release.

## 2. Who it's for

| | |
|---|---|
| **Players** | Teens and adults who like racing games. Fun on a gamepad, deeper on a steering wheel [ASSUMPTION] |
| **Platform** | Windows PC first, then Linux / Steam Deck. Keyboard and gamepad; steering wheel later |
| **Session** | One race 5–12 min, one story about 1–2 h, whole game about 4–6 h [ASSUMPTION] |
| **The team** | Two beginners, about 8–10 h a week each. Each works with Claude Code as a tutor and pair programmer |

## 3. Goals and non-goals

**Goals**
1. A car that **feels like an F1 car**: predictable grip, downforce you can feel, and slides you cause and can catch.
2. **Speed you can feel**: camera, sound, rumble and effects all sell 300 km/h.
3. **Three cities, each with its own look and sound.**
4. **Everything shipped is made by us**: models, textures, sound, music.
5. **Learn game development** along the way. Every task explains the concept, not just the code.

**Non-goals** (not in this game): online multiplayer, weather and rain, career management, licensed F1 teams, drivers, circuits or the "F1" / "Formula 1" / FIA names (D-005).

## 4. Pillars (how we decide)
1. **Believable, not punishing.** Real physics plus switchable assists. No arcade drift tricks; no sim that only works on a wheel.
2. **Speed you can feel.** If a feature doesn't add to speed or control, it waits.
3. **Every city has its own soul.** Miami = sun and pastel, Vegas = neon night, Japan = dreamy blossom.
4. **Made by us.** Downloaded or AI-generated assets are greybox placeholders only.

## 5. Requirements

### 5.1 Must have for the vertical slice (M3, "Miami Time Trial")
| # | Requirement | Feature doc | Status |
|---|---|---|---|
| R1 | Car physics: raycast suspension, Magic Formula tyres with a friction circle, engine, 8-speed gearbox, brakes with bias, downforce and drag, assists (TC, ABS, steering help) | [car handling](features/car-handling/design.md) | in progress |
| R2 | Miami circuit: original 4.5–6 km layout, kerbs, run-off, gravel, barriers and a fence everywhere, surfaces with different grip | [Miami circuit](features/miami-circuit/design.md) | in progress (greybox done) |
| R3 | Lap timing: start/finish, 3 sectors, ordered checkpoints, track limits, best lap and best sectors | [lap timing](features/lap-timing/design.md) | designed |
| R4 | Cameras: chase, T-cam, cockpit, nose; smoothing; FOV widens with speed; shake | [race cameras](features/race-cameras/design.md) | designed (simple chase cam exists) |
| R5 | Our own car model from Blender (2022+ ground-effect era, livery black / turquoise / silver with an original pattern) | — | idea |
| R6 | Engine audio (V6 turbo hybrid style) plus tyres, wind, kerbs, gear shifts | — | idea |
| R7 | Miami look: golden-hour lighting, materials, tyre smoke, sparks, heat haze | — | idea |
| R8 | HUD and menus, settings, saved best laps | — | idea |

### 5.2 Later (after M3)
AI opponents and race rules (M4), story mode and the Miami story (M5), the Las Vegas and Japan circuits and stories (M6), steering wheel with force feedback, replays, Steam release (M7). See the [GDD feature index](GDD.md#feature-index).

### 5.3 Non-functional requirements
| Area | Requirement |
|---|---|
| Performance | Runs at 60 fps on the dev laptop (Intel Iris Xe integrated graphics, 16 GB RAM). Graphics presets from Phase 7 |
| Physics | Jolt Physics, **240 Hz** physics tick, physics interpolation for smooth visuals |
| Determinism of tests | Every physics feature has a headless test (Godot `--headless --fixed-fps 240 --script`) with clear pass/fail numbers |
| Legal | No real teams, drivers, sponsors, logos or official circuit layouts. Reference images stay out of the public repo |
| Code | GDScript first; C++ (GDExtension) only for code that profiling shows is slow (Phase 10). Tunable numbers are `@export`s (later one `CarSpec` resource) |

## 6. Where we are now (2026-12-07)

**Milestone progress:** M1 (greybox drive) almost done, M2 (Miami greybox time trial) started.

| Phase | Done | Open |
|---|---|---|
| 0 Setup | P0.1–P0.3: tools, repo, Godot project with Jolt at 240 Hz | P0.4–P0.5 Godot tour exercises, **P0.6 team Git workflow** (do this together now) |
| 1 Greybox car | All (P1.1–P1.6): box car, input actions, chase camera, debug overlay, reset | — |
| 2 F1 physics | P2.1 suspension, P2.3 wheel spin, P2.4–P2.5 tyre model with friction circle. Also working: brakes with bias and lock-ups, downforce with aero balance, speed-sensitive steering, traction control, skid marks, smoke, crash detection | P2.2 `CarSpec` + wing level, P2.6 engine and gearbox, P2.7 ABS, P2.8 sparks, P2.10 telemetry graphs, P2.11 assist toggles, P2.12 tuning day |
| 3 Miami track | P3.1 layout and design note, P3.2 centreline and road mesh, P3.3 kerbs, run-off, barriers, fence, surfaces | **P3.4 Terrain3D surroundings** (next, needs approval to download the plugin), P3.5 lap timer, P3.6 track limits, P3.7 racing line |

**What you can do today:** open `game/project.godot` and press Play. You drive the car around the 5.4 km Miami greybox: 17 turns, a bridge with a crest, an off-camber corner, a hairpin, a chicane with raised kerbs, a banked stadium turn and walled street corners. A crash test fires the car at the barriers at 250 km/h in 9 places and it never escapes.

**Tests:** four headless test scripts in `game/tests/` (car handling, keyboard steering, track crash test, track test lap). Run them all with `game/tests/run_all.ps1`.

**Known issues:** after the 2026-12-07 smoother-turning change, braking hard mid-corner at 300 km/h no longer spins the car (2 car tests fail on purpose until the team decides: retune or change the target; see [car handling testing](features/car-handling/testing.md)). The chicane's raised kerbs still lift the car a little. The test lap's robot driver brakes too late for the T9 hairpin and runs into the gravel.

## 7. Implementation plan

The full plan, with every task explained, is in the [Roadmap](ROADMAP.md): 14 phases, each ending in something playable.

| Phase | Name | Weeks | Ends with | Milestone |
|---|---|---|---|---|
| 0 | Setup and Godot basics | 1–2 | Both can run and share the project | |
| 1 | Greybox car | 1–2 | A box that drives | |
| 2 | Real F1 vehicle physics | 4–6 | It feels like an F1 car | **M1** |
| 3 | Miami greybox track and lap timing | 3–4 | A full timed lap | |
| 4 | Cameras | 1–2 | 4 camera views | **M2** |
| 5 | The car in Blender | 4–8 | Our real car model | |
| 6 | Sound design | 2–4 | The engine sings | |
| 7 | Look and atmosphere (Miami) | 3–5 | Looks like the references | |
| 8 | Vertical slice: menus, HUD, saves | 2–3 | A downloadable .exe | **M3** |
| 9 | AI opponents and race rules | 4–6 | A 10-car race | **M4** |
| 10 | C++ level-up (GDExtension) | 2–3 | Tyre model in C++ | |
| 11 | Story mode and Miami story | 6–10 | Story #1 playable | **M5** |
| 12 | Las Vegas and Japan | 10–16 | All 3 stories | **M6** |
| 13 | Polish, optimise, ship | 4–8 | Released | **M7** |

**Suggested next tasks** (pick one each, so you never edit the same files):
- **Track side:** P3.5 lap timer and sectors → P3.6 track limits → P3.4 Terrain3D.
- **Car side:** P2.2 `CarSpec` resource → P2.6 engine and gearbox → P2.11 assist toggles.
- **Art side (any time):** collect references, start the Blender car blockout (P5.1).

**Totals:** vertical slice (M3) in about 5–8 months, full game in about 14–24 months ([scope](SCOPE-AND-PUBLISHING.md)).

## 8. How it's built (as of today)

| Path | What it is |
|---|---|
| `game/project.godot` | Godot 4.7.2 project, Forward+ renderer, Jolt, 240 Hz. Main scene: `main_miami.tscn` |
| `game/main_miami.tscn` | Miami track + car + chase camera + debug overlay |
| `game/main.tscn` | Flat test pad with cones, gravel trap and wall (for physics tests) |
| `game/vehicle/car.gd` | The car: input, steering, engine, brakes, anti-roll bars, aero, crashes, reset. All tunable numbers are `@export`s |
| `game/vehicle/components/wheel.gd`, `tire_model.gd` | One wheel: raycast spring and damper, tyre forces (Magic Formula B 20 / C 1.3), smoke |
| `game/vehicle/effects/skid_marks.gd` | Skid marks (MultiMesh ring buffer) |
| `game/tracks/_shared/track_builder.gd` | `@tool` node that builds road, kerbs, run-off, gravel, walls, guardrails, fence and posts from a `Path3D` |
| `game/tracks/miami/miami_greybox.tscn` | **Generated** Miami track. Don't edit by hand: change `tools/track_gen/miami_layout.py` and run it again |
| `tools/track_gen/miami_layout.py` | Miami layout generator (corner list → centreline, heights, banking → scene, plus `miami_layout.json` with where each turn is) |
| `game/tests/` | Headless tests: `car_handling_test`, `keyboard_steer_test`, `track_escape_test`, `track_lap_test`, and `run_all.ps1` |
| `game/camera/chase_camera.gd`, `game/ui/telemetry/` | Chase camera, debug overlay |

**Architecture rule:** data flows one way. Controller → car physics → telemetry → audio, VFX, camera and HUD. Physics never knows the HUD or sound exist, so the AI and the player drive the identical car. See [Architecture](ARCHITECTURE.md).

**Surfaces** are tagged with collider metadata `surface`: asphalt 1.0, kerb 0.9, runoff 0.85, grass 0.55, gravel 0.45 (grip multipliers).

## 9. Documentation map

| Doc | What it answers |
|---|---|
| [README](../README.md) | Front page: what the project is, folders, status |
| **PRD** (this file) | Everything in one place: context for new people and new Claude sessions |
| [CLAUDE.md](../CLAUDE.md) | Rules Claude Code follows in this repo (read automatically) |
| [CONTRIBUTING](../CONTRIBUTING.md) | How the two of us collaborate on GitHub, step by step |
| [GDD](GDD.md) | The game design: pillars, core loop, feature index, milestones, decisions D-001 to D-006 |
| [Roadmap](ROADMAP.md) | All phases and tasks, terms explained, repos and skills per phase |
| [Architecture](ARCHITECTURE.md) | Planned structure, scene flow, data flow |
| [Tools](TOOLS.md) | What to install and when |
| [Scope and publishing](SCOPE-AND-PUBLISHING.md) | Size, timeline, platforms, stores, costs, legal |
| `features/<name>/design.md` | One feature's rules and numbers ([car handling](features/car-handling/design.md), [Miami circuit](features/miami-circuit/design.md), [lap timing](features/lap-timing/design.md), [race cameras](features/race-cameras/design.md)) |
| `features/<name>/implementation.md`, `testing.md` | Where the code lives and what the tests showed (for features with code) |
| [Reference checklist](../reference/README.md) | Screenshots to collect. The images themselves stay local |

## 10. Key decisions (full table in the [GDD](GDD.md#decisions))
- **D-001** Godot 4.7, not Unreal: the dev laptop has integrated graphics; Godot iterates faster for beginners.
- **D-002** Miami first: daylight is easiest to light and debug.
- **D-003** GDScript first, C++ later only where profiling says so.
- **D-004** Our own raycast vehicle on `RigidBody3D`, not `VehicleBody3D`.
- **D-005** Fictional circuits and teams: no F1/FIA marks, no real layouts (the Miami lap is original, not a trace).
- **D-006** 2022+ ground-effect car, V6 turbo hybrid sound, livery black / turquoise / silver with our own pattern.

## 11. Risks
| Risk | How we handle it |
|---|---|
| Handling not fun on a gamepad | Test with assists on and off at M1; keyboard steering already fades with speed |
| Performance on Iris Xe | Graphics presets in Phase 7; measure at every milestone |
| Plugin support for Godot 4.7 (Terrain3D, Effekseer) | Check release notes before installing; Godot's own particles as fallback |
| Scope too big for two beginners | M3 is the go/no-go checkpoint for the full plan |
| Two people editing the same scene | One person per `.tscn` at a time; branches and pull requests ([CONTRIBUTING](../CONTRIBUTING.md)) |

## 12. How we work with Claude (both of us)
1. **Explain while building:** the code plus the game-dev idea in plain words, with the real technical term.
2. **Propose, then wait for a clear "yes"** before changing anything. Feedback ("the brakes feel weak") is not approval.
3. **After building:** run it, show screenshots from the engine, explain the key code, run the tests, update the docs, then commit and push.
4. **Docs stay true:** when a number changes in code, the feature's `design.md` history and the PRD status change too.

## Change log
**1.0 (2026-12-07):** first PRD, written so a second teammate and their Claude can pick up the project.
