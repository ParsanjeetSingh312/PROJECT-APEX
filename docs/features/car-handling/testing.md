# Car handling: testing

**Status:** in progress · **Updated:** 2026-12-07 · [design](design.md)

Headless test drives on the flat test pad, last run 2026-12-07, after the smoother-turning change (B 20 / C 1.3 tyres, rear grip 1.10, slower steering at speed). **2 checks fail**: see below.

[`game/tests/car_handling_test.gd`](../../../game/tests/car_handling_test.gd):

| Check | Result | Target |
|---|---|---|
| Car at rest | 45.0 % front load, still | 45 % |
| 0–100 km/h, traction control on | 2.67 s | 2.5–3.0 s |
| Full brake 300 → 75 km/h, straight | 3.11 s, 0° slip, no lock-up | about 3 s |
| Light braking in a 180 km/h curve | 1.0° slip, shake 0.01 | stays planted |
| 300 km/h, 30 % steer, full brake | **8.8° slip** (was 47° before the change), shake 0.55, smoke | **FAIL:** rear should snap past 15° |
| 180 km/h, 50 % steer, full brake | front lock-up, skid marks | lock-up visible |
| Gravel at 150 km/h | 0.77 g average over 1 s | slows hard |
| Wall at 311 km/h | impact detected, 310 km/h lost | detected |

[`game/tests/keyboard_steer_test.gd`](../../../game/tests/keyboard_steer_test.gd):

| Check | Result | Target |
|---|---|---|
| Key D at 60 km/h | steer 1.00 | full steering |
| Key D at 300 km/h | steer 0.40, 0.6° slip, 2.8 g | reduced steering, no spin |
| Key D at 300 km/h, then brake | **6.8° slip** (was 22°) | **FAIL:** rear should snap past 15° |
| Stick full right at 300 km/h (1 s) | steer 1.00 | full range |

**Open:** the softer tyre breakaway made braking hard mid-corner at 300 km/h forgiving: the car slides but no longer spins. The design says a spin should come from a mistake you understand. To decide: retune so this mistake snaps again (for example C 1.35, or rear grip back to 1.05), or change the design target.

Run all tests with `game/tests/run_all.ps1`.
