# Miami circuit

**Status:** in progress · **Updated:** 2026-12-07 · [GDD](../../GDD.md)

Our first circuit: an original 5.4 km street-and-marina lap with a Miami feel. It is not a trace of any real track (D-005). It serves **Speed you can feel** with two long straights, and **Believable, not punishing** with braking zones long enough to judge. The greybox is generated from a centreline, so changing the layout means editing a list of corners, not modelling.

## Rules
1. The centreline is a closed `Path3D`. The point Y value sets the road height, and the point tilt sets the banking. `TrackBuilder` (`game/tracks/_shared/track_builder.gd`) generates the road, kerbs, run-off, gravel, barriers and fence from it.
2. The layout comes from `tools/track_gen/miami_layout.py`: corner points with a radius each, scaled to 5.4 km. Run it again after changing a corner. It rewrites `game/tracks/miami/miami_greybox.tscn`.
3. Every metre of the lap has a barrier with a catch fence. The car must never reach the grass or leave the track area.
4. Surfaces and their grip are set by collider metadata. Asphalt 1.0, kerb 0.9, run-off (turquoise painted asphalt) 0.85, grass 0.55, gravel 0.45.
5. No bumps in the road surface. The car's rigid tyres turn short bumps into spins. This can be revisited when the tyres get compliance.

## Numbers
- **Lap:** 5 400 m, clockwise, 17 turns. Road 14 m wide, kerbs 1.5 m (raised 5 cm in the chicane).
- **Run-off:** 10 m turquoise, or 22 m gravel outside T1, the hairpin and the stadium turn. Concrete walls on the bridge and in the Art Deco streets, 4 m from the road.
- **Barriers:** guardrail 1 m or concrete wall 1 m, with a catch fence to 4.5 m and posts every 4 m.

| Turn | What it is | Radius |
|---|---|---|
| T1 | One steady right at the end of the main straight | 60 m |
| — | Bridge straight: rises 4.5 m, crest 330 m before T2, flat for the last 160 m | — |
| T2 | 90° right after the bridge, under the overpass | 45 m |
| T3–T6 | Marina esses | 55 m |
| T7 | Off-camber left: the road leans 4° away from the corner | 60 m |
| T8 | Flat-out kink on the back straight | 450 m |
| T9 | Hairpin after the longest straight | 17 m |
| T10–T11 | Chicane with raised kerbs | 18 m |
| T12–T13 | Double-apex stadium turn, banked 10° | 55 m |
| T14–T16 | Art Deco street corners between walls | 22 m |
| T17 | Final corner onto the main straight | 35 m |

## Edge cases
- **A car fired at 250 km/h, angled 35°, at any of 9 test spots:** stopped by the barrier, never reaches grass (escape test).
- **Inside of the hairpin:** the run-off, gravel and grass bank are cut short, so they never reach across onto the road beyond.

## Open questions
- [ASSUMPTION] Braking boards (150 / 100 / 50 m) before T1, T2 and the hairpin would help judge braking. Not built yet.
- Terrain3D surroundings (P3.4) replace the flat ground later.

## History
- 2026-12-07: designed and built as a greybox (original layout, D-005). Made harder after a first drive: crest braking into the bridge corner, a tightening T1, off-camber T7, quicker esses, sharper chicane, double-apex stadium turn. Bumps removed after they spun the car. Barriers and catch fence on every metre.
- 2026-12-07: opening eased after playtest ("too little time to slow down"). Six corners in the first 1.5 km became two: T1 one 60 m corner (was 60 → 25 m), bridge kinks removed, the right-left-right jog (18–20 m) became one 45 m right. The crest moved from 170 to 330 m before that corner, so braking happens on flat road. The lap went from 21 to 17 turns.
