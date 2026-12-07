# Miami circuit: implementation

**Status:** in progress · **Updated:** 2026-12-07 · [design](design.md)

## Where the code lives
| File | Job |
|---|---|
| `tools/track_gen/miami_layout.py` | Corner list (sketch point + radius) → rounded line scaled to 5.4 km → heights, banking → writes the track scene and a preview |
| `game/tracks/miami/miami_greybox.tscn` | Generated: sky, sun, ground, the `Path3D` centreline and the `TrackBuilder` with its sections (walls, gravel, raised kerbs, overpass) |
| `game/tracks/_shared/track_builder.gd` | `@tool` node: builds road, kerbs, run-off, gravel, grass bank, walls/guardrails, catch fence and posts from the curve, in 250 m chunks; "Rebuild track" button in the Inspector |
| `game/main_miami.tscn` | Main scene: the track, the car on the start line, chase camera, debug overlay |

## How a cross-section is built (every 1 m)
1. Road (14 m) with white edge lines, tilted with the curve's banking.
2. Each side: kerb (where the road curves tighter than 250 m), then run-off, gravel or the 4 m strip in front of a wall, then the barrier, then a grass bank down to the ground.
3. Side limits stop layers from overlapping other parts of the track: each stretch claims half the gap to its neighbour minus 1 m, and never more than 0.9 × the corner radius on the inside.
4. Collision is a trimesh per surface. The `surface` metadata tells the wheels which grip to use.

## Not built yet
Terrain3D surroundings (P3.4), start/finish timing and sectors (P3.5), track limits (P3.6), racing line (P3.7), braking boards.
