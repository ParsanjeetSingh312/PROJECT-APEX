# Lap timing

**Status:** designed · **Updated:** 2026-12-06 · [GDD](../../GDD.md)

The stopwatch of the game. It knows when a lap starts and ends, splits each lap into three sectors, makes sure nobody shortcuts the track, and remembers your best times. It turns driving into a goal ("beat 1:32.4") and later feeds race positions and AI. It serves **Speed you can feel**, because a lap delta going green tells you a corner went well.

## Rules
1. Every track has a start/finish line, 2 sector lines (giving 3 sectors), and ordered checkpoints between them, each an `Area3D`.
2. A lap only counts if the car passes **every checkpoint in order**. Missing one gives no lap; it is a shortcut.
3. Time is measured on the physics tick. When the car crosses a line, the exact crossing time is interpolated between the two ticks, so a lap time is accurate to about 1 ms.
4. **Track limits:** if all 4 wheels are off the track surface (on grass, gravel or beyond the white line) for more than 0.5 s, the current lap is marked invalid. It is still timed, but it can't become a best lap.
5. Sector colours: purple is a new personal best, green is faster than this session's previous attempt, yellow is slower.
6. Live delta: the time gap to your best lap at the same distance around the track, updated about 10 times per second.
7. Best lap and best sectors per track (and later per car) are saved (handled by the settings and saves feature).
8. The first lap starts when the car first crosses start/finish. A flying start is allowed in Time Trial.
9. Resetting the car mid-lap invalidates the lap and puts the car back at the last checkpoint.

## Numbers
| Name | Value | Unit | What to watch in playtests |
|---|---|---|---|
| Checkpoint spacing | about 200 | m | Too sparse lets shortcuts through |
| Track limits grace time | 0.5 | s | Too short punishes honest mistakes |
| Delta refresh rate | 10 | Hz | |
| Time display precision | 0.001 | s | Shown as `1:32.418` |
| Delta display | ±0.01 | s | Green when ahead, red when behind |

## Edge cases
- Driving backwards across start/finish: ignored, and the lap is invalidated.
- Crossing a line during a reset or teleport: ignored.
- Several cars (AI) crossing at once: each car has its own timer.
- Pausing: the timer pauses too.

## Open questions
- [ASSUMPTION] The track limits rule uses "all 4 wheels off". Some players may prefer a warning system with strikes.
- Ghost car of your best lap: wanted, planned with Replays.

## History
- 2026-12-06: designed.
