# Project Apex — Roadmap

**Updated:** 2026-12-07 · [GDD](GDD.md) · [Architecture](ARCHITECTURE.md) · [Tools](TOOLS.md) · [Scope and publishing](SCOPE-AND-PUBLISHING.md)

We build the game in **14 phases (0–13)**. Each phase ends with something you can **play**, and each one teaches a new set of game-dev skills. You don't need to know everything up front; every term is explained when you first need it.

## How each task works

1. **Explain:** Claude explains the idea twice: once in plain words, then with the real technical term, so you can search for it later.
2. **Build:** you two write the code or make the asset, with guidance. Claude shows the pattern but doesn't write everything for you, because the learning happens in the building.
3. **Exercise:** a small change you make on your own, to prove you understood it.
4. **Lesson note:** a short summary is saved in [`../lessons/`](../lessons/) so you can review it later.

Task IDs look like **P2.5** (Phase 2, task 5). To start one, just say *"let's do P2.5"*.

**Time estimates** assume two people working about 8–10 hours a week each, part-time. Beginners usually take longer than planned. That's normal, and the plan is built to survive it.

**Suggested team split:** one of you leans **Tech** (physics, code, AI) and the other leans **Art & Audio** (Blender, textures, sound). **Swap for one task in every phase** so you both learn both sides.

---

## The 10 repos: where each one fits

Fit: ✅ core part of the game · 🟡 optional or helpful · ⚠️ used indirectly · ❌ not used (with the reason)

| # | Repo | Fit | Phase | How we use it |
|---|---|---|---|---|
| 1 | [Jolt Physics](https://github.com/jrouwe/JoltPhysics) | ✅ | 1 → all | Already built into Godot 4.7, so we only switch it on. It handles every collision and moves every rigid body; our car physics runs on top of it. |
| 2 | [Terrain3D](https://github.com/TokisanGames/Terrain3D) | ✅ | 3, 7, 12 | Hills, beaches and grass around each circuit (the road itself is a separate mesh). Essential for the Japan hills. |
| 3 | [Effekseer](https://github.com/effekseer/Effekseer) | ✅ | 7, 12 | VFX editor for tire smoke, sparks, heat haze, cherry petals and neon sparkles. Godot's own `GPUParticles3D` is the fallback if the plugin lags behind Godot 4.7. |
| 4 | [Voxel Tools](https://github.com/Zylann/godot_voxel) | ❌ | — | Made for Minecraft-style worlds and diggable terrain. Racing tracks don't need it, and it requires a custom Godot build. Skip it. |
| 5 | [Recast Navigation](https://github.com/recastnavigation/recastnavigation) | ⚠️ | 9, 11 | Godot's `NavigationServer3D` is built on Recast, so we use it *through Godot* for people walking in the paddock in story mode. Race AI does **not** use a navmesh; it follows the racing line (Phase 9 explains why). |
| 6 | Textures (guess: [WaveFunctionCollapse](https://github.com/mxgmn/WaveFunctionCollapse)) | 🟡 | 7 | Generating varied patterns (crowd colours, building windows, tile floors). Optional. |
| 7 | Character animation (unconfirmed) | 🟡 | 11 | Animating story characters. Until the real repo is confirmed we use Mixamo plus Godot's retargeting. |
| 8 | 3D models (guess: TRELLIS / Hunyuan3D) | 🟡 | 3, 5 | Quick **placeholder** props during greybox only, and never shipped (pillar 4, *Made by us*). They need a big NVIDIA GPU, so you'd use their online demos. |
| 9 | Procedural terrain (guess: [TerraForge3D](https://github.com/Jaysmito101/TerraForge3D)) | 🟡 | 3, 12 | Generating heightmaps, then importing them into Terrain3D. |
| 10 | Custom engine (guess: Wicked / Spartan) | 🟡 | 10 | **Reading only.** Studying how a real C++ engine organises physics and rendering. We don't build on it. |

Please send the original post's links for #6–10 when you find them, so we can confirm or swap these.

**Extra repos worth knowing** (all optional; we try building our own first): [godot-cpp](https://github.com/godotengine/godot-cpp) (C++ in Phase 10, needed), [GdUnit4](https://github.com/MikeSchulze/gdUnit4) (automated tests), [Road Generator](https://github.com/TheDuckCow/godot-road-generator) (road meshes from splines), [Dialogue Manager](https://github.com/nathanhoad/godot_dialogue_manager) (story dialogue fallback), [GodotSteam](https://github.com/GodotSteam/GodotSteam) (Steam achievements in Phase 13).

**Skills note:** the gamedev skill pack has no "racing" genre skill, so we combine `physics-tuning` + `camera-systems` + `game-feel` + `game-ai` with the Godot skills.

---

## Overview

| Phase | Name | Weeks | Ends with | Milestone |
|---|---|---|---|---|
| 0 | Setup and Godot basics | 1–2 | Both of you can run and share the project | |
| 1 | Greybox car | 1–2 | A box that drives | |
| 2 | Real F1 vehicle physics ★ | 4–6 | It *feels* like an F1 car | **M1** |
| 3 | Miami greybox track and lap timing | 3–4 | A full timed lap | |
| 4 | Cameras | 1–2 | 4 camera views | **M2** |
| 5 | The car in Blender | 4–8 | Our real car model | |
| 6 | Sound design | 2–4 | The engine sings | |
| 7 | Look and atmosphere (Miami) | 3–5 | It looks like your references | |
| 8 | Vertical slice: menus, HUD, saves | 2–3 | A downloadable .exe | **M3** |
| 9 | AI opponents and race rules | 4–6 | A 10-car race | **M4** |
| 10 | C++ level-up (GDExtension) | 2–3 | Tire model in C++ | |
| 11 | Story mode and Miami story | 6–10 | Story #1 playable | **M5** |
| 12 | Las Vegas and Japan | 10–16 | All 3 stories | **M6** |
| 13 | Polish, optimise, ship | 4–8 | Released | **M7** |

Phases 5–7 can overlap: the Art & Audio person models the car and records sounds while the Tech person works on tracks and cameras.

**Totals:** the vertical slice (M3) takes about **5–8 months**; the full game (M7) about **14–24 months**. See [scope](SCOPE-AND-PUBLISHING.md).

---

## Phase 0 — Setup and Godot basics (1–2 weeks)

**Goal:** both of you can open the project, build a scene, run it, and share changes through Git.

**Words you'll learn**
- **Engine / editor:** the program that runs the game (engine) and the tool you build it in (editor). Godot is both.
- **Node:** one building block with one job, such as `Camera3D`, `MeshInstance3D` (something you can see) or `RigidBody3D` (something physics moves).
- **Scene (`.tscn`):** a saved tree of nodes you can reuse many times, like a blueprint. The car is a scene; the track is a scene; the race is a scene containing both.
- **Script / GDScript:** code attached to a node. GDScript looks like Python.
- **Game loop:** what the game repeats every frame: read input → update the world → draw. In Godot, `_process(delta)` runs once per drawn frame and `_physics_process(delta)` runs at a fixed rate (the physics tick).
- **Delta time:** seconds since the last update. Multiplying movement by `delta` makes speed the same on fast and slow PCs.
- **Coordinates:** Godot 3D is **Y-up**, forward is **−Z**, and 1 unit = **1 metre**.
- **Git:** saves the history of the project. A *commit* is a save point, *push/pull* sends or receives it through GitHub, a *branch* is a safe copy to experiment on, and a *merge conflict* is when two people changed the same lines.
- **Git LFS:** stores big files (models, sounds, textures) outside normal Git so the repo stays fast.

**Tasks**
- [x] **P0.1** Install Godot 4.7.x (the standard build, not .NET), Git with Git LFS, VS Code and Blender. See [Tools](TOOLS.md).
- [x] **P0.2** Create a GitHub repo (it is public; see [CONTRIBUTING](../CONTRIBUTING.md)); both of you clone it and run `git lfs install`; commit the `ProjectApex` folder.
- [x] **P0.3** In Godot, create the project inside `ProjectApex/game/` with the **Forward+** renderer. Check that *Project Settings → Physics → 3D → Physics Engine* is **Jolt Physics** and set *Physics Ticks Per Second* to 240.
- [ ] **P0.4** Godot tour: build a "hello 3D" scene with a floor, a cube, a sun (`DirectionalLight3D`), a `WorldEnvironment` and a camera. Run it.
- [ ] **P0.5** First script: spin the cube using `delta` and show the FPS on screen. *Exercise:* move the cube with the arrow keys using an Input Map action.
- [ ] **P0.6** Team workflow: one branch per task, pull before you start, and only one person edits a given `.tscn` at a time. Cause a merge conflict on purpose and fix it together.

**Repos:** Jolt (switched on). **Skills:** `godot-gdscript`, `godot-nodes-scenes`, `godot-3d-essentials`. **Tools:** Godot, Git, GitHub, VS Code.
**Done when:** each of you can pull, run the hello scene, and push a change the other one sees.

---

## Phase 1 — Greybox car: a box that drives (1–2 weeks)

**Goal:** a box drives on a flat test pad with keyboard or gamepad, followed by a simple camera.

**Words you'll learn**
- **Rigid body:** an object that physics moves for you, based on its mass, velocity and the forces on it (`RigidBody3D`).
- **Force vs impulse:** a force is a push over time (an engine); an impulse is an instant kick (a crash).
- **Torque:** a twisting force that makes things rotate.
- **Collision shape vs mesh:** the invisible simple shape physics uses vs the detailed model you see. They are separate on purpose, for speed.
- **Fixed timestep / physics tick:** physics runs at a steady rate (we use 240 times a second) no matter the FPS, so it behaves the same on every PC.
- **Local vs global space:** "forward" for the car (its own axes, `basis`) vs "north" for the world. The car's forward is `-global_basis.z`.
- **Input Map / actions:** we name *actions* (`throttle`, `steer_left`) and bind keys or buttons to them, so the code never cares which device is used.
- **Analog input and deadzone:** a trigger gives a value from 0 to 1, not just on or off. A deadzone ignores tiny stick drift.
- **Greybox:** ugly placeholder shapes used to test how something *feels* before making art.

**Tasks**
- [x] **P1.1** Car scene: a `RigidBody3D` root named `Car` with a box collider and box mesh, mass 800 kg. Drop it and watch gravity.
- [x] **P1.2** Input actions: `throttle`, `brake`, `steer_left`, `steer_right`, `shift_up`, `shift_down`, `camera_next`, `look_back`, `reset_car`, bound to both keyboard and gamepad.
- [x] **P1.3** "Cheat" driving: push the car forward with a force, slow it with a brake force, turn it with torque. Notice how *wrong* it feels; that is the lesson for why we need tires.
- [x] **P1.4** A simple follow camera that smoothly trails the car.
- [x] **P1.5** Debug overlay: speed (km/h), FPS, physics tick rate.
- [x] **P1.6** Reset the car to the start with the R key.

**Repos:** Jolt ✅. **Skills:** `godot-physics`, `physics-tuning`, `input-systems`, `camera-systems`.
**Done when:** you can drive a box on a gamepad, reach 300 km/h and reset it.

---

## Phase 2 — Real F1 vehicle physics (4–6 weeks) ★ the heart of the game

**Goal:** replace the cheat with real physics (four suspension wheels, tire grip, engine, gearbox, brakes, downforce) and tune it until it feels like an F1 car. All target numbers are in [car handling](features/car-handling/design.md).

**Words you'll learn**
- **Raycast suspension:** each corner shoots an invisible line (a ray) down to the ground. How far the ground is tells us how much the spring is squashed. *Spring:* `F = k·x` (Hooke's law). *Damper:* `F = c·v`, which stops the bouncing.
- **Weight transfer:** braking shifts weight onto the front tires and gives them more grip. That's why you brake *into* a corner.
- **Contact patch:** the palm-sized piece of rubber touching the road. All grip happens there.
- **Slip ratio:** the wheel spinning faster than the road (wheelspin) or slower (lockup).
- **Slip angle:** the angle between where the tire points and where it's actually going. This is what makes a car corner.
- **Friction circle:** each tire has a grip budget, shared between braking or accelerating and turning.
- **Pacejka "Magic Formula":** a famous curve, used by real engineers, that turns slip into grip.
- **Torque curve, RPM, gear ratios, final drive, differential:** how engine power reaches the road.
- **Downforce and drag:** air pushes the car down (more grip) and holds it back (top speed). Both grow with **speed squared**, so twice the speed means four times the force.
- **Understeer / oversteer:** the front slides (the car goes wide) / the rear slides (the car spins).
- **TC and ABS:** traction control stops wheelspin; anti-lock brakes stop lockups.
- **Telemetry:** live graphs of numbers over time. It's how real race engineers tune a car, and how we will.
- **Resource (`.tres`):** a data file. All car numbers live in one `CarSpec` file, so you tune without touching code.

**Tasks**
- [x] **P2.1** Wheel component: a ray per corner with spring and damper forces. The car should sit and bounce like a real one.
- [ ] **P2.2** `CarSpec` resource holding every number from the design note, plus a **wing level** setting that trades downforce for drag (more grip in corners, less top speed). Each circuit gets its own baseline: low wing for long straights (Las Vegas), high wing for twisty sections (Japan). Rival teams later get their own `CarSpec`.
- [x] **P2.3** Wheel rotation: wheels spin, and engine torque drives the rear wheels.
- [x] **P2.4** Tire model v1, **forward grip** from slip ratio. See wheelspin and lockups happen.
- [x] **P2.5** Tire model v2, **sideways grip** from slip angle, sharing one grip budget per tire (friction circle).
- [ ] **P2.6** Engine and gearbox: torque curve, 8 gears, rev limiter, automatic and manual shifting.
- [ ] **P2.7** Brakes with front/rear bias and lockups.
- [ ] **P2.8** Aero: downforce and drag growing with speed squared, plus front/rear balance.
- [ ] **P2.9** Steering: correct wheel angles, and less steering at speed on a gamepad.
- [ ] **P2.10** Telemetry overlay: live graphs of speed, RPM, slip and load per tire, and g-force.
- [ ] **P2.11** Assists: TC, ABS and steering assist, each with an on/off switch.
- [ ] **P2.12** Tuning day on a test pad with cones: hit the design note's targets (0–100 km/h, top speed, braking g, cornering g).

**Repos:** Jolt ✅ (collisions and moving the body). **Skills:** `godot-physics`, `physics-tuning`, `godot-resources`, `godot-ui-control` (overlay), `performance-optimization`.
**Done when:** the targets in the design note are met **and** you can catch a slide on a gamepad. This is **Milestone M1**.

---

## Phase 3 — First track: Miami greybox and lap timing (3–4 weeks)

📸 **Before starting:** Miami aesthetic screenshots and your track layout ideas ([reference checklist](../reference/README.md)).

**Goal:** a complete, original circuit you can drive, with kerbs, walls, track limits and lap and sector timing ([lap timing](features/lap-timing/design.md)).

**Words you'll learn**
- **Racing line, apex, braking zone:** the fastest path through a corner. The apex is its innermost point.
- **Corner types:** hairpin (very tight), chicane (left-right flick), sweeper (long, fast).
- **Blockout / greybox level:** the track built from plain shapes first, to test the layout before art.
- **Spline (`Path3D` / `Curve3D`):** a smooth line through control points. Our track's centreline is a spline, and the road surface is generated along it.
- **Procedural mesh:** a 3D shape built by code (`ArrayMesh` / `SurfaceTool`), here the road surface along the spline.
- **Collision layers / masks:** which things can hit which (the car hits walls but not checkpoints).
- **Trigger (`Area3D`):** an invisible zone that tells you when something enters it. Used for checkpoints.
- **Heightmap / terrain:** a greyscale image where white means high ground. Terrain3D sculpts and paints it.
- **Signals:** Godot's "something happened" messages, for example `lap_completed`.

**Tasks**
- [x] **P3.1** Sketch an original layout on paper (about 4.5–5.5 km, 15–19 corners); write the Miami circuit design note together.
- [x] **P3.2** Track centreline spline and generated road mesh, about 12–15 m wide.
- [x] **P3.3** Kerbs, run-off areas and barriers (`StaticBody3D`); surface types with different grip.
- [ ] **P3.4** Terrain3D surroundings: beach, grass and gentle slopes. TerraForge3D heightmap optional.
- [ ] **P3.5** Start/finish line, sectors, checkpoints and the `LapTimer`.
- [ ] **P3.6** Track-limit detection, invalid laps, and respawn on track.
- [ ] **P3.7** Racing line spline, needed later for AI and the driving-line assist.

**Repos:** Terrain3D ✅, TerraForge3D 🟡, Road Generator 🟡, AI 3D models 🟡 (placeholder props). **Skills:** `level-design`, `godot-3d-essentials`, `godot-signals-groups`, `godot-physics`, `procedural-gen`.
**Done when:** you can drive a full timed lap; the best lap and sectors show; cutting the track invalidates the lap.

---

## Phase 4 — Cameras (1–2 weeks)

**Goal:** chase, T-cam, cockpit and nose cameras ([race cameras](features/race-cameras/design.md)).

**Words you'll learn:** **camera rig** (the nodes that hold and move a camera) · **critically damped spring** (smooth follow, with no wobble) · **FOV** (field of view: wider feels faster) · **camera shake / trauma** · **near clip plane** (how close the camera can see before things vanish) · **physics interpolation** (smoothing the 240 Hz physics onto your 60 Hz screen).

**Tasks**
- [ ] **P4.1** `CameraManager` and switching between cameras.
- [ ] **P4.2** Chase cam with spring smoothing, corner look-ahead and FOV that widens with speed.
- [ ] **P4.3** T-cam and nose cam.
- [ ] **P4.4** Cockpit cam with head movement from g-forces (using a greybox halo and steering wheel).
- [ ] **P4.5** Shake on kerbs and impacts.
- [ ] **P4.6** Look-back, and a free orbit camera for screenshots and debugging.

**Skills:** `camera-systems`, `game-feel`, `godot-3d-essentials`.
**Done when:** all four views work without jitter or popping. This is **Milestone M2: Miami greybox time trial.**

---

## Phase 5 — The car, modelled in Blender (4–8 weeks)

📸 **Before starting:** car design screenshots (front, side, top, rear, cockpit, wheels, livery ideas).

**Goal:** our own original open-wheel car replaces the box and matches the physics dimensions exactly.

**Words you'll learn**
- **Polygons, topology, subdivision:** what 3D models are made of, and how their wireframe flows.
- **High-poly vs low-poly and baking:** model the detail, then "bake" it into a texture (a **normal map**) so the game model stays light.
- **UV unwrapping:** flattening the 3D surface so a 2D texture can wrap around it, like unfolding a cardboard box.
- **PBR materials:** albedo (colour), roughness (shiny vs matte), metallic and normal. These make materials react to light realistically.
- **Clearcoat:** the glossy lacquer layer on car paint.
- **LOD (level of detail):** simpler versions of the model shown when it's far away, for performance.
- **Pivot / origin:** the point an object rotates around. Wheels must spin around their centre.
- **glTF (`.glb`):** the file format we export from Blender into Godot.

**Tasks**
- [ ] **P5.1** Blockout: rough proportions from your references, using the wheelbase, track width and wheel radius from the design note.
- [ ] **P5.2** Bodywork: nose, front wing, sidepods, floor, engine cover, rear wing, halo.
- [ ] **P5.3** Wheels and tires as separate objects with correct pivots; suspension arms.
- [ ] **P5.4** Cockpit and steering wheel, for the cockpit camera.
- [ ] **P5.5** UV unwrapping, baking and texturing (Blender, Material Maker, Krita).
- [ ] **P5.6** Livery system: an original team livery that can be swapped (for AI teams later).
- [ ] **P5.7** LODs, export to `.glb`, import into Godot, attach to the physics car.
- [ ] **P5.8** Moving parts: wheel spin, steering, suspension travel, glowing brake discs, rear wing flap (DRS).

**Repos:** AI 3D models 🟡 (placeholder only), WFC 🟡. **Skills:** `create-game-assets`, `godot-3d-essentials`, `godot-animation`, `godot-shaders` (car paint).
**Done when:** the box is gone; the real car's wheels spin and steer, and it looks good in sunlight.

---

## Phase 6 — Sound design (2–4 weeks)

🎧 **Before starting:** which engine era you want (current hybrid V6 or classic V10), plus links to onboard videos whose *sound* you love (reference only; we make our own).

**Goal:** you can hear what the car is doing with your eyes closed.

**Words you'll learn:** **waveform, frequency (pitch), amplitude (volume), sample rate** · **loop** and **crossfade** (blending between recordings) · **pitch shifting by RPM** · **on-load / off-load layers** (throttle pressed vs lifted) · **3D audio, attenuation, Doppler** (sounds fade with distance, and pitch drops as a car passes) · **audio buses and mixing** · **ducking** (music dips under important sounds) · **compressor / limiter** · **procedural audio** (`AudioStreamGenerator`: sound generated by code).

**Tasks**
- [ ] **P6.1** Audio bus layout: Master, Engine, Tires, SFX, Ambience, Music, UI, Voice.
- [ ] **P6.2** Make the engine source sounds: record real engines you have permission to record, or synthesise them in Vital or Audacity, as loops at several RPMs with throttle on and off.
- [ ] **P6.3** `EngineAudio`: crossfade layers by RPM and throttle; add gear-shift cracks, limiter bounce, turbo and electric-motor whine.
- [ ] **P6.4** Tire squeal from slip, road rumble per surface, kerb rattle, wind that rises with speed.
- [ ] **P6.5** Impacts, scrapes and gear clunks.
- [ ] **P6.6** Miami ambience: crowd, sea, gulls (our own recordings).
- [ ] **P6.7** Mix pass: the cockpit camera sounds different from the chase camera.

**Skills:** `godot-audio`, `audio-design`. **Tools:** Audacity, Reaper or LMMS, Vital.
**Done when:** blindfolded, you can hear the gear, the throttle and whether you're sliding.

---

## Phase 7 — Look and atmosphere: Miami lighting, materials, VFX (3–5 weeks)

**Goal:** a screenshot looks like your Miami references.

**Words you'll learn:** **directional light / sky / HDRI** · **global illumination** (light bouncing: SDFGI, VoxelGI, baked LightmapGI) · **reflections** (`ReflectionProbe`, screen-space reflections) · **shadow cascades** · **tonemapping** (AgX/ACES: fitting real brightness onto a screen) · **exposure, colour grading (LUT), bloom/glow** · **volumetric fog** · **shaders** (small GPU programs that draw surfaces) · **particles** · **MultiMesh** (thousands of palms in one draw) · **draw calls** · **graphics presets and FSR upscaling**.

**Tasks**
- [ ] **P7.1** Miami lighting preset: time of day and mood matched to your references.
- [ ] **P7.2** Track materials: asphalt with a darker rubbered-in racing line, kerbs, barriers.
- [ ] **P7.3** Environment art: palms (MultiMesh), grandstands, marina, buildings, **original** sponsor signs.
- [ ] **P7.4** VFX: tire smoke, sparks from the floor, exhaust heat haze, dust and grass off-track, confetti at the finish.
- [ ] **P7.5** Post-processing and speed effects: a motion-blur compositor effect, subtle vignette.
- [ ] **P7.6** Performance: Low/Medium/High/Ultra presets and FSR, measured on your Iris Xe laptop.

**Repos:** Effekseer ✅, Terrain3D ✅ (painting), WFC 🟡. **Skills:** `godot-shaders`, `shader-programming`, `create-game-assets`, `performance-optimization`, `game-feel`.
**Done when:** it matches the references; **30+ FPS on the Iris Xe laptop** (Medium, 720p–900p with FSR) and 60 FPS on a mid-range GPU.

---

## Phase 8 — Vertical slice: menus, HUD, settings, saves (2–3 weeks)

**Goal:** **Milestone M3, "Miami Time Trial"**: an `.exe` a friend can download and play.

**Words you'll learn:** **Control nodes, anchors, containers** (UI that fits any screen) · **themes** · **HUD readability at speed** · **focus navigation** (menus that work on a gamepad) · **scene switching, loading screens, threaded loading** · **autoloads** (always-present helper scripts) · **`ConfigFile` and save data** · **export presets**.

**Tasks**
- [ ] **P8.1** Main menu, Time Trial flow, pause menu, results screen.
- [ ] **P8.2** HUD: speed, gear, shift lights, lap and sector times, delta to best, mini-map.
- [ ] **P8.3** Settings: graphics presets, resolution, control rebinding, volume sliders, assists.
- [ ] **P8.4** Save best laps and settings.
- [ ] **P8.5** Loading screen.
- [ ] **P8.6** Setup screen: wing level, brake bias, anti-roll bars, springs and aero balance. Start from a baseline for each circuit, refine it on track, save it per track. Changing the balance shifts understeer and oversteer.
- [ ] **P8.7** Export a Windows build; three friends play it; write down their feedback.

**Skills:** `godot-ui-control`, `game-ui-ux`, `save-systems`, `input-systems`, `godot-export`.
**Done when:** friends can play it without your help. **This is the go/no-go checkpoint:** review the scope before Phase 9.

---

## Phase 9 — AI opponents and race rules (4–6 weeks)

**Goal:** a clean 10-car race in Miami (**Milestone M4**).

**Words you'll learn**
- **Why no navmesh:** a navmesh (Recast) finds a route for people walking across open ground. A race car already knows its route, the racing line; the hard part is driving it *fast*. So the AI follows a spline with speed targets.
- **Look-ahead target:** the AI steers towards a point a little way down the racing line.
- **PID controller:** proportional–integral–derivative, a classic formula that steers smoothly towards a target without overshooting.
- **Speed profile:** the maximum speed for each corner, worked out from its curve radius and grip (`v = √(μ·g·r)`, plus downforce).
- **State machine:** the AI's moods: follow, overtake, defend, recover.
- **Utility AI:** scoring options ("how good is overtaking now?") and picking the best.
- **Rubber-banding:** secretly slowing or boosting AI to keep races close. We avoid it; fair AI feels better.

**Tasks**
- [ ] **P9.1** `AIController` driving the **same** car physics as the player, with no cheating.
- [ ] **P9.2** Racing-line following with a speed profile.
- [ ] **P9.3** Overtaking, defending and avoiding other cars.
- [ ] **P9.4** Difficulty levels (driver skill, not physics cheats).
- [ ] **P9.5** Race manager: grid, start lights, positions, finish, results.
- [ ] **P9.6** Tire compounds and wear; a basic pit stop.
- [ ] **P9.7** Light damage: losing a front wing changes the aero. Wings and suspension can break; the driver's safety cell never does.
- [ ] **P9.8** Rival teams with their own car character (their own `CarSpec`: for example more downforce but slower on the straights).
- [ ] **P9.9** Rear-wing flap that opens on straights to cut drag, with our own name. This is the 2022-era system, not 2026 active aero (D-006).
- [ ] **P9.10** The moment before the start: the crew leaves the grid, it goes quiet, then the lights.
- [ ] **P9.11** Optional: brake and engine temperatures with a cooling setting (more cooling = more drag, too little = overheating).

**Repos:** Recast ⚠️ (only through Godot's navigation, for the pit lane and paddock). **Skills:** `game-ai`, `ai-behavior-trees-utility-ai`, `physics-tuning`, `performance-optimization`.
**Done when:** the AI races cleanly and a human can win on Medium.

---

## Phase 10 — C++ level-up: GDExtension (2–3 weeks)

**Goal:** move the tire model, the most-called code (240 times a second × 4 wheels × 20 cars), into C++.

**Words you'll learn:** **GDExtension** (plug-ins written in C++ that Godot loads) · **godot-cpp** (the C++ bindings) · **SCons** (the build tool) · **compile, link, DLL** · **exposing a C++ class to GDScript** · **profiling** (measuring before and after).

**Tasks**
- [ ] **P10.1** Set up godot-cpp and build a "hello" extension.
- [ ] **P10.2** Port the tire model to a C++ `TireModel` class.
- [ ] **P10.3** Automated test: the C++ results equal the GDScript results.
- [ ] **P10.4** Profile 20 cars before and after.
- [ ] **P10.5** *(Stretch)* Steering-wheel force feedback through C++.

**Repos:** godot-cpp ✅, Custom engine (#10) 🟡 for reading. **Skills:** `godot-gdscript-headless-testing`, `performance-optimization`.
**Done when:** the tests pass and physics time per frame drops.

---

## Phase 11 — Story mode framework and the Miami story (6–10 weeks)

📸 **Before starting:** character concept references and your story outline ideas.

**Goal:** the Miami story plays from start to finish (**Milestone M5**).

**Words you'll learn:** **story beats and chapters** · **data-driven content** (a chapter is a data file, not code) · **dialogue system** (lines, choices, portraits, voice) · **cutscenes** (`AnimationPlayer` moving cameras and characters) · **rigging and skinning** (a skeleton inside the model) · **animation retargeting** (using one animation on different skeletons) · **AnimationTree and blending** · **objectives**.

**Tasks**
- [ ] **P11.1** Write the Miami story outline together (3–5 chapters).
- [ ] **P11.2** Chapter and objective system (finish top 3, beat your rival, and so on).
- [ ] **P11.3** Dialogue system: our own first, with Dialogue Manager as a fallback.
- [ ] **P11.4** Main character: modelled in Blender, rigged, animated (Mixamo base plus retargeting).
- [ ] **P11.5** Cutscene pipeline.
- [ ] **P11.6** Save story progress.
- [ ] **P11.7** Miami chapters playable from start to finish.
- [ ] **P11.8** Your crew as characters: a No. 1 mechanic and team members with their own story beats (injuries, time away from family). Our own invented people, never real ones (D-005).
- [ ] **P11.9** Crash consequences: a crash in practice means the crew rebuilds the car overnight, and you may start the race on an older-spec part.

**Repos:** Character animation (#7) 🟡, Recast ⚠️ (paddock walkers). **Skills:** `dialogue-systems`, `godot-animation`, `godot-resources`, `save-systems`, `game-ui-ux`.

---

## Phase 12 — Las Vegas and Japan (10–16 weeks)

📸 **Before starting:** references for both cities.

**Goal:** all three stories done (**Milestone M6**). This is where the data-driven design pays off: new tracks and chapters, same systems.

**Words you'll learn:** **night lighting** (many lights, emissive materials and glow, baked lighting) · **neon sign shaders** · **wet-road reflections** · **foliage at scale** (blossom trees with MultiMesh and a wind shader) · **falling petal particles** · **hilly terrain**.

**Tasks**
- [ ] **P12.1** Las Vegas: original street-circuit layout, neon night lighting, luxury environment, city audio and music.
- [ ] **P12.2** Las Vegas story chapters.
- [ ] **P12.3** Japan: original hilly layout (inspired by Suzuka's *feel*, not its map), cherry blossoms, petal VFX, dreamy colour grading.
- [ ] **P12.4** Japan story chapters.
- [ ] **P12.5** Original music for each city.

**Repos:** Terrain3D ✅, Effekseer ✅, TerraForge3D 🟡.

---

## Phase 13 — Polish, optimise, ship (4–8 weeks)

**Goal:** release (**Milestone M7**). See [scope and publishing](SCOPE-AND-PUBLISHING.md).

**Words you'll learn:** **profiling and optimisation** (draw calls, occlusion culling, LODs, shader stutter) · **QA and bug tracking** · **accessibility** (colour-blind HUD, subtitles) · **code signing** · **store page, capsule art, trailer** · **Steamworks** (achievements) · **butler** (itch.io uploads).

**Tasks**
- [ ] **P13.1** Performance pass on the minimum-spec PC.
- [ ] **P13.2** Controller and steering-wheel pass.
- [ ] **P13.3** Accessibility and localisation prep.
- [ ] **P13.4** Playtests and bug fixing.
- [ ] **P13.5** itch.io demo (Miami Time Trial).
- [ ] **P13.6** Steam page, trailer, release.

**Skills:** `performance-optimization`, `godot-export`, `itch-publish`, `steam-publish`, `game-ui-ux`.
