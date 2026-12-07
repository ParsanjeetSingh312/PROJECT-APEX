# Car handling: testing

**Status:** in progress · **Updated:** 2026-12-06 · [design](design.md)

Headless test drives (Godot `--headless --fixed-fps 240 --script`), last run 2026-12-06, all passing:

| Check | Result | Target |
|---|---|---|
| Car at rest | 45.0 % front load, still | 45 % |
| 0–100 km/h, traction control on | 2.71 s | 2.6–3.0 s |
| Speed after 14 s full throttle | 328 km/h | 335–345 top speed (not yet reached; no gearbox) |
| Full brake 300 → 75 km/h, straight | 3.11 s, 0° slip, no lock-up | about 3 s |
| Light braking in a 180 km/h curve | 1.4° slip, no shake | stays planted |
| 300 km/h, 30 % steer, full brake | rear snaps to 47°, shake 0.55, smoke | skids |
| 180 km/h, 50 % steer, full brake | front lock-up, skid marks | lock-up visible |
| Gravel at 150 km/h | 0.77 g average over 1 s | slows hard |
| Wall at 311 km/h | impact detected, 310 km/h lost | detected |

2026-12-07: the tyre curve, rear grip and steering speed changed (see design history); the numbers above are from before that change and need a rerun.

The test scripts are kept outside the repo for now; moving them into `game/tests/` is part of the testing setup.
