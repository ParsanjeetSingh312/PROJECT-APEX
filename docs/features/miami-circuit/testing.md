# Miami circuit: testing

**Status:** in progress · **Updated:** 2026-12-07 · [design](design.md)

Headless tests (Godot `--headless --fixed-fps 240 --script`), last run 2026-12-07:

| Check | Result | Target |
|---|---|---|
| Escape test: 250 km/h at 35° into 9 spots (main straight, T1, T2, T7, hairpin both sides, chicane, stadium, Art Deco wall) | 9/9 stopped by the barrier, furthest 27.9 m from centre, no grass | never reaches grass, under 34 m |
| Test-driver lap (careful robot driver, 1.8 g corners) | 140.6 s for 5 430 m | completes |
| T1 | slowest 110 km/h, 0.2° slip | clean |
| Bridge, then T2 | slowest 97 km/h, 0.4° slip, no lock-up beyond 36 ticks | clean |
| T7 off-camber | 103 % lowest load, never airborne | clean |
| Hairpin | robot reaches it at 86 km/h (wants about 63), runs into the gravel, the barrier stops it | robot brakes too late; track works |
| Chicane raised kerbs | wheels airborne for 258 ticks in total | known: kerbs still lift the car a little |

Scripts: [`game/tests/track_escape_test.gd`](../../../game/tests/track_escape_test.gd) (exit code = failures) and [`game/tests/track_lap_test.gd`](../../../game/tests/track_lap_test.gd) (measures only; pass a folder after `--` in a windowed run for screenshots). Both read the corner positions from `game/tracks/miami/miami_layout.json`, which the track generator writes. Run everything with `game/tests/run_all.ps1`.
