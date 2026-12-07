# Project Apex — Architecture

**Updated:** 2026-12-06 · [GDD](GDD.md) · [Roadmap](ROADMAP.md)

> **Mostly still a plan.** This is the planned structure. The code that exists so far is listed in the [PRD](PRD.md#8-how-its-built-as-of-today) and each feature's `implementation.md`. This file is rewritten once the race scene exists.

## 1. Stack
| | |
|---|---|
| Engine | Godot **4.7.x** (4.7.2-stable at time of writing), standard build, **Forward+** renderer |
| Language | GDScript; C++ via GDExtension + godot-cpp from Phase 10 |
| Physics | Jolt (built into Godot), 240 Hz tick, physics interpolation on |
| Build | Godot export presets; SCons + MSVC for the C++ extension |
| Target runtime | Windows 10/11 x64 first; Linux x64 / Steam Deck next |
| Key plugins | Terrain3D, Effekseer for Godot, GdUnit4 (tests), GodotSteam (Phase 13) |
| Version control | Git + Git LFS on a private GitHub repo |
| Distribution | itch.io (playtests, demo), then Steam |

## 2. Structure

### Scene flow
```
Boot ──► Main menu ──┬─► Story ─► Chapter select ─► Cutscene ─► RACE ─► Results ─► Cutscene ─┐
                     ├─► Time Trial ──────────────────────────► RACE ─► Results ─────────────┤
                     ├─► Quick Race ──────────────────────────► RACE ─► Results ─────────────┤
                     └─► Settings                                                           │
                     ◄──────────────────────────────────────────────────────────────────────┘
```

### Inside the race scene
```
Race (scene)
├── Track ............ TrackDef data: centreline, checkpoints, sectors, grid slots, racing line, surfaces
│   ├── Road, kerbs, barriers (StaticBody3D)
│   ├── Terrain3D surroundings
│   └── Environment preset (sun, sky, fog, colour grade): one per city
├── RaceManager ...... state machine: Grid → Lights → Racing → Finished → Results
│   └── LapTimer ×N .. one per car
├── Car ×N ........... the SAME car scene for player and AI
│   ├── Controller ... PlayerController | AIController ─► CarInput {throttle, brake, steer, shift}
│   ├── Physics ...... Wheel ×4 (suspension + TireModel), Engine, Gearbox, Differential, Brakes, Aero
│   ├── Visuals ...... model, wheel spin and steer, brake glow, DRS flap
│   ├── EngineAudio, TireAudio
│   └── VFX emitters . smoke, sparks, heat haze
├── CameraManager .... Chase | T-cam | Cockpit | Nose | (TV / replay later)
└── HUD .............. reads the player car's telemetry and EventBus events
```

### The one rule that keeps it clean: data flows one way
```
Controller ──► Car physics ──► Telemetry (speed, rpm, gear, slip, load…) ──► Audio · VFX · Camera · HUD
```
Physics never knows sound, the HUD or the camera exist. This means:
- the AI and the player drive the **identical** car (fair races, one thing to tune);
- you can delete the HUD and the car still drives;
- the C++ port in Phase 10 swaps one box without touching the others.

### Game loop timing
- `_physics_process` (240 Hz): car physics, lap timing line crossings, AI decisions.
- `_process` (every frame): cameras, HUD, audio parameters, VFX, all reading **interpolated** transforms so nothing jitters.

### Global services (autoloads)
| Autoload | Job |
|---|---|
| `GameState` | Current mode, chapter, selected car and track, race results |
| `Settings` | Graphics, audio, controls and assists. Loads and saves `user://settings.cfg` |
| `EventBus` | Global signals (see §4) |
| `SceneLoader` | Threaded loading with a loading screen |
| `SaveSystem` | Best laps, story progress, versioned save file |

## 3. Module map
| Module / folder | Responsibility | Used by features |
|---|---|---|
| `game/core/` | Autoloads above | all |
| `game/vehicle/` | Car scene, physics components, controllers, `CarSpec` resources | [car handling](features/car-handling/design.md), AI opponents |
| `game/race/` | RaceManager, LapTimer, checkpoints, start lights, standings | [lap timing](features/lap-timing/design.md), race rules |
| `game/camera/` | CameraManager and camera modes | [race cameras](features/race-cameras/design.md) |
| `game/tracks/` | One folder per circuit + shared track parts | Miami / Las Vegas / Japan circuits |
| `game/ai/` | Racing-line follower, overtaking logic | AI opponents |
| `game/audio/` | EngineAudio, bus layout, sound files | engine audio |
| `game/vfx/` | Effekseer effects, particles | track look and VFX |
| `game/ui/` | HUD, menus, telemetry overlay, theme | HUD and menus, settings |
| `game/story/` | Chapters, dialogue, cutscenes, characters | story mode |
| `native/` | C++ GDExtension (tire model, force feedback) | car handling (Phase 10+) |

## 4. Cross-cutting conventions
- **Units:** SI everywhere in code: metres, kilograms, seconds, newtons, **radians**. km/h, degrees and mph appear **only in the UI**.
- **Naming:** files and folders `snake_case` (`lap_timer.gd`); classes `PascalCase` (`class_name LapTimer`); signals in past tense (`lap_completed`); constants `UPPER_SNAKE`.
- **Tuning numbers:** live in Resources (`CarSpec`, `TrackDef`, `CameraProfile`), never hard-coded. Each design note's numbers map 1:1 to a resource field.
- **EventBus signals (first set):** `race_state_changed(state)`, `checkpoint_passed(car, index)`, `lap_completed(car, lap_time, valid)`, `sector_completed(car, sector, time)`, `car_reset(car)`, `car_collided(car, impulse)`, `camera_changed(mode)`.
- **Who may emit:** only the owning system emits its signals (only `LapTimer` emits `lap_completed`). Everyone else listens.
- **Input:** Input Map actions only (`throttle`, `brake`, `steer_left`, `steer_right`, `shift_up`, `shift_down`, `camera_next`, `look_back`, `reset_car`, `pause`). Code never checks a raw key.
- **Persistence:** `user://settings.cfg` (`ConfigFile`) and `user://save.json` with a `version` field. Every format change bumps the version and adds a migration step.
- **Scenes and merge conflicts:** one person edits a given `.tscn` at a time. Small scenes composed together (car = body + 4 wheel scenes) keep conflicts rare.
- **Assets:** working files (`.blend`, `.kra`, raw `.wav`) live in `art-source/`; only game-ready exports (`.glb`, `.png`, `.ogg`) go into `game/`. Godot imports everything inside `game/`, so source files stay out of it.
- **Placeholder assets:** names start with `ph_` (`ph_palm.glb`), so the pre-release check can list and replace them (pillar 4).

## 5. File layout
```
ProjectApex/                     ← Git repo root
├── README.md                    start here
├── .gitignore / .gitattributes  Git rules; .gitattributes routes big files to Git LFS
├── docs/                        GDD, roadmap, architecture, tools, scope, features/<slug>/
├── lessons/                     one short note per finished task (P0.4.md …)
├── reference/                   YOUR screenshots and mood boards. Never shipped
│   ├── car/  miami/  las-vegas/  japan/  ui/  cameras/  sound/
├── art-source/                  working files, NOT imported by Godot
│   ├── blender/   car/  tracks/  props/  characters/
│   ├── textures/  Krita / Material Maker project files
│   ├── audio/     raw recordings, Reaper / LMMS projects
│   ├── vfx/       Effekseer projects (.efkefc)
│   └── heightmaps/
├── native/                      C++ GDExtension (Phase 10): src/, godot-cpp, SConstruct
├── tools/                       helper scripts (Python): batch export, audio processing
└── game/                        ← the Godot project (project.godot goes here in P0.3)
    ├── addons/                  plugins: terrain_3d, effekseer, gdUnit4 …
    ├── core/                    autoloads
    ├── vehicle/
    │   ├── components/          wheel, tire_model, engine, gearbox, differential, brakes, aero
    │   ├── controllers/         player_controller, ai_controller
    │   ├── specs/               car_spec.gd (Resource class) + one .tres per car
    │   └── models/              imported car .glb, textures, materials
    ├── camera/
    ├── race/
    ├── tracks/
    │   ├── _shared/             kerbs, barriers, grandstands, surface materials
    │   ├── test_pad/            flat physics test area (Phases 1–2)
    │   ├── miami/
    │   ├── las_vegas/
    │   └── japan/
    ├── ai/
    ├── audio/
    │   ├── engine/  sfx/  ambience/  music/  ui/
    ├── vfx/
    ├── ui/
    │   ├── hud/  menus/  telemetry/  theme/
    ├── story/
    │   ├── chapters/  dialogue/  cutscenes/  characters/
    ├── shaders/                 car paint, asphalt, motion blur
    ├── debug/                   dev overlay and cheats (excluded from release builds)
    └── tests/                   GdUnit4 tests
```

## 6. Performance budget
| | Dev laptop (Iris Xe, 16 GB) | Target PC (GTX 1660 / RTX 2060 class) |
|---|---|---|
| FPS | ≥ 30 at 720p–900p, Medium, FSR | ≥ 60 at 1080p, High |
| Physics (20 cars) | ≤ 4 ms per frame | ≤ 3 ms per frame |
| Draw calls | ≤ 2 000 | ≤ 3 000 |
| VRAM | ≤ 2 GB (shared memory) | ≤ 4 GB |

Rules: no allocating new objects every frame in physics code; MultiMesh for repeated props (palms, crowd, cones); visibility ranges (LOD) on all environment art; measure with Godot's profiler at every milestone.

## 7. Testing and tooling
- **Unit tests (GdUnit4)** for pure logic: tire model curves, gearbox shifting, lap timer interpolation, save migration. Run headless before each merge.
- **Telemetry recording:** dump a lap to CSV and compare tuning changes on a graph.
- **Debug keys** (debug builds only): F1 telemetry overlay, F2 free camera, F3 slow motion, F4 teleport to the next checkpoint.
- **Manual check routine** at each milestone: one lap on keyboard, gamepad and (later) wheel; an FPS reading on the Iris Xe laptop.

## 8. Build and release
- **Versioning:** `0.<milestone>.<build>` until release (M3 vertical slice = `0.3.x`), then `1.0.0`.
- **Export presets:** `Windows Desktop`, then `Linux` (Steam Deck). The `debug/` folder is excluded from release exports.
- **Channels:** itch.io `windows-playtest` (private) from M3 → public demo → Steam.
- Details: [scope and publishing](SCOPE-AND-PUBLISHING.md).

## 9. Open questions and tech risks
- **Effekseer / Terrain3D support for Godot 4.7:** check each plugin's release notes before P3.4 / P7.4. Fallbacks are `GPUParticles3D` and a hand-modelled terrain mesh.
- **240 Hz × 20 cars in GDScript** may be too slow. That's planned for: Phase 10 moves the tire model to C++.
- **Motion blur:** Godot 4.7 has none built in, so we write a `CompositorEffect` in Phase 7.
- **Git LFS quota** on GitHub's free plan is limited. Check the current limits; keep raw recordings and high-poly `.blend` files on a shared drive if needed.
- **Steering-wheel force feedback** isn't exposed by Godot. It needs C++ (stretch goal, P10.5).
