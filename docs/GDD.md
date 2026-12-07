# Project Apex — Game Design Document

*"Project Apex" is a working title. Rename it any time before release.*

**Version:** 0.2 · **Updated:** 2026-12-06 · [Features](#feature-index) · [Decisions](#decisions) · [Change log](#change-log) · [Architecture](ARCHITECTURE.md) · [Roadmap](ROADMAP.md)

## Summary
You drive a modern open-wheel formula car (the kind of car raced in F1) through three short, separate story campaigns. Each follows a different driver in a different city: sunny Miami, neon Las Vegas at night, and a cherry-blossom circuit in Japan inspired by Suzuka. From second to second the fun is in braking late, hitting the apex and managing grip at more than 300 km/h. The three stories never meet, but the drivers are all fighting for the same thing [ASSUMPTION: one seat in a top team]. A chapter ends when its race ends. The game is finished when all three stories are done, and Time Trial and Quick Race stay open for replaying.

| | |
|---|---|
| Genre and camera | 3D "sim-cade" circuit racing: real physics, but playable on a gamepad. Chase, T-cam, cockpit and nose cameras |
| Audience | Teens and adults who like racing games. Fun on a gamepad, deeper on a steering wheel [ASSUMPTION] |
| Platforms and input | Windows PC first, then Linux / Steam Deck. Keyboard and gamepad; steering wheel later |
| Session | One race: 5–12 min. One story: about 1–2 h. Whole game: about 4–6 h [ASSUMPTION] |
| Engine | Godot 4.7, scripted in GDScript, with C++ (GDExtension) later for code that must run very fast. See D-001 |
| Scope | A learning project by two beginners that grows into a Steam release. Vertical slice first ([Roadmap](ROADMAP.md)) |
| References | *Battlefield 1* war stories: separate characters, one shared cause (we borrow only the structure). Real onboard footage: how the car behaves and sounds. All art, sound and music are our own |

## Pillars
1. **Believable, not punishing.** The car obeys real physics (tire grip, downforce, weight transfer), and assists (traction control, ABS, steering help, a racing line) let a gamepad player enjoy it. This rules out arcade drift tricks and a hardcore sim that only works on a wheel.
2. **Speed you can feel.** Camera, sound, controller rumble and visual effects all sell 300 km/h. A feature that doesn't add to the feeling of speed or control waits.
3. **Every city has its own soul.** Each story has its own colours, light, music and sound, and no city reuses another's look. Miami is sun and pastel, Vegas is neon at night, Japan is dreamy blossom.
4. **Made by us.** Every model, texture, sound and piece of music we ship is made by the team. Downloaded or AI-generated assets are greybox placeholders only, and we replace them before release.

## Core loop
```
brake → turn in → hit the apex → power out → faster lap / overtake → better result → next chapter (new track, tougher rivals) → back
```
- **Seconds:** [car handling](features/car-handling/design.md) and [race cameras](features/race-cameras/design.md)
- **Minutes:** laps and sectors ([lap timing](features/lap-timing/design.md)), overtaking AI, tire wear (later)
- **Session and between sessions:** a story chapter (cutscene → race → result → cutscene), and saved best laps in Time Trial

## Feature index

| Feature | Status | Scope | Summary | Docs |
|---|---|---|---|---|
| Car handling | in progress | MVP | Raycast suspension, a tire model, engine, gearbox, brakes and aero on a RigidBody3D, tuned to F1-like numbers | [design](features/car-handling/design.md) |
| Lap timing | designed | MVP | Start/finish line, 3 sectors, ordered checkpoints, track limits, best lap and best sectors | [design](features/lap-timing/design.md) |
| Race cameras | designed | MVP | Chase, T-cam, cockpit and nose cameras with smoothing, FOV that widens with speed, and shake | [design](features/race-cameras/design.md) |
| Miami circuit | in progress | MVP | First original circuit, set in a Miami-style palm-beach summer | [design](features/miami-circuit/design.md) |
| Car model | idea | MVP | Our own open-wheel car modelled in Blender: halo, wings, swappable livery, animated wheels | — |
| Engine audio | idea | MVP | Engine sound layered by RPM and throttle, plus tires, wind, kerbs and gear shifts | — |
| Track look and VFX | idea | MVP | Lighting presets per city, track materials, tire smoke, sparks, heat haze | — |
| HUD and menus | idea | MVP | Speed, gear, shift lights, lap delta, mini-map; main menu, pause, results | — |
| Settings and saves | idea | MVP | Graphics presets, control rebinding, assists; saved best laps and settings | — |
| AI opponents | idea | later | AI drivers follow the racing line using the player's physics, then overtake and defend | — |
| Race rules | idea | later | Grid, start lights, positions, flags, penalties, tire wear, pit stops | — |
| Story mode | idea | later | Three separate driver stories; chapters with objectives, dialogue and cutscenes | — |
| Las Vegas circuit | idea | later | Night street circuit with neon and a rich, luxury look | — |
| Japan circuit | idea | later | Hilly cherry-blossom circuit, inspired by Suzuka but not a copy of its layout | — |
| Wheel support | idea | later | Steering wheel and pedals, with force feedback through C++ | — |
| Replays | idea | later | Recorded race playback with TV-style cameras | — |

## Milestones
1. **M1, greybox drive:** car handling on a flat test pad · done when: a box car hits the handling targets and a slide can be caught on a gamepad.
2. **M2, Miami greybox time trial:** Miami circuit (greybox), lap timing, race cameras · done when: a full timed lap with sectors, track limits and all 4 cameras.
3. **M3, vertical slice "Miami Time Trial":** car model, engine audio, track look, HUD and menus, settings and saves · done when: a friend can download an .exe, set a lap and say it looks and sounds real.
4. **M4, race day:** AI opponents and race rules · done when: a clean 10-car race in Miami that a human can win on Medium.
5. **M5, first story:** story mode, Miami story · done when: the Miami story plays from start to finish with cutscenes.
6. **M6, all three stories:** Las Vegas and Japan circuits and stories · done when: all three stories complete.
7. **M7, release:** polish, wheel support, store release · done when: live on Steam (itch.io demo before that).

## Screens and flow
`Boot → Main menu → Story (Chapter select → Cutscene → Race → Results → Cutscene) | Time Trial | Quick Race | Settings → Main menu`

## Direction
*Source: the team's reference board (`reference/F1_Miami_Visual_Reference_Board.pdf`, kept local only). It shows other people's cars and branding: we take the mood, never the logos or liveries.*

- **Overall:** realistic and cinematic. Realistic lighting and materials (PBR), with colour grading that gives each city its own mood. The car must be easy to read against every background.
- **Car:** 2022+ ground-effect era: low, wide, aggressive. Livery colours are **midnight black, electric turquoise and silver**, finished in glossy carbon fibre with subtle metallic reflections. The livery *pattern* and sponsors are our own design, so it never reads as a real team's car (D-005, D-006).
- **Miami:** golden hour with low, warm sun and long shadows; palms, marina, skyline and Art Deco buildings; a neon-pink sunset sky. **Turquoise run-off on dark asphalt, orange and white kerbs**, grandstands along the main straight. All signs and brands are invented.
- **Cameras:** chase (normal and low), T-cam, and cockpit through the halo are the core set. The nose cam is an optional extra.
- **HUD and menus:** minimal and futuristic. Dark background, white text, electric turquoise highlights, a big gear number, a minimal speed readout, RPM shift lights, live lap timing and a leaderboard.
- **Audio:** the engine is the star of the soundtrack, in the style of a **V6 turbo hybrid**. Miami music is original electronic: tropical house, deep house, synthwave and Miami Vice-style retro electronic.
- **Feel:** grip you can predict; kerbs you can feel through rumble and sound; a spin that comes from a mistake you understand, never at random.

## Decisions

| ID | Date | Decision | Alternatives considered | Why | Affects |
|---|---|---|---|---|---|
| D-001 | 2026-12-06 | Godot 4.7 | Unreal Engine 5 | The dev laptop has Intel Iris Xe integrated graphics and 16 GB RAM, and UE5's lighting (Lumen) needs a dedicated GPU. The chosen repos are Godot-based. Godot iterates faster for beginners | everything |
| D-002 | 2026-12-06 | Miami is the first circuit [ASSUMPTION] | Las Vegas, Japan | Daylight is the easiest to light and debug. Night neon (Vegas) and thousands of trees (Japan) are harder | Miami circuit |
| D-003 | 2026-12-06 | GDScript first; move speed-critical code to C++ GDExtension in Phase 10 | C++ from day one; C# | Learn one thing at a time, and use C++ only where profiling shows it's needed | car handling, AI |
| D-004 | 2026-12-06 | Our own physics vehicle (RigidBody3D plus raycast wheels and a tire model), not Godot's VehicleBody3D | VehicleBody3D | VehicleBody3D's tire grip model is too simple for an F1 feel, and building our own teaches the physics | car handling |
| D-005 | 2026-12-06 | Fictional circuits and teams, inspired by the cities. No "F1"/"Formula 1"/FIA marks, real teams, drivers or official layouts | Licensed content | Licences cost far beyond an indie budget, and original content is safe to publish ([scope](SCOPE-AND-PUBLISHING.md#legal-and-ip)) | all tracks, car, title |
| D-006 | 2026-12-06 | Car based on the 2022+ ground-effect era, with V6 turbo hybrid sound; livery colours midnight black, electric turquoise and silver, with an original pattern | Classic V10 era; 2026-regulation car | Chosen on the team's reference board. Matches the existing physics numbers. The colours are close to one real team's, so the pattern must be clearly our own | car model, engine audio, car handling |

## Open questions
- **Assumptions to confirm:** the shared cause of the three stories; audience and session length; Miami first (D-002).
- **Risks:**
  - *Is the handling fun on a gamepad?* We find out at M1 by testing with assists on and off.
  - *Performance on Iris Xe:* graphics quality presets from Phase 7, measured every milestone.
  - *Plugin support for Godot 4.7* (Terrain3D, Effekseer): check each plugin's release notes before installing it.
  - *Scope:* three tracks plus three stories is big for two beginners. M3 is the go/no-go checkpoint for the full plan.

## Change log
**0.2 (2026-12-06):** Direction filled in from the team's reference board (car, Miami, cameras, HUD, audio); D-006 logged.
**0.1 (2026-12-06):** first draft. Car handling, lap timing and race cameras designed; D-001 to D-005 logged.
