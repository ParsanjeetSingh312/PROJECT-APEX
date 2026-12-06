# Car handling: implementation

**Status:** in progress · **Updated:** 2026-12-06 · [design](design.md)

## Where the code lives
| File | Job |
|---|---|
| `game/vehicle/car.gd` | The car's "brain": input, steering angle, engine force (power-limited, Phase 1 stand-in), brake force by speed with front/rear bias, rear engine braking, anti-roll bars, downforce with a pitch-sensitive balance, drag, brake jolt, shake, impacts, reset |
| `game/vehicle/components/wheel.gd` + `wheel.tscn` | One corner: raycast spring and damper, tyre forces, wheel spin and steer visuals, smoke |
| `game/vehicle/components/tire_model.gd` | Magic Formula `D·sin(C·atan(B·x))` |
| `game/vehicle/effects/skid_marks.gd` | Skid marks as a MultiMesh ring buffer (4 000 strips, one draw call) |
| `game/tracks/test_pad/test_pad.tscn` | Test pad: cone corner, gravel trap (`surface` = `gravel`), concrete wall |

## How a tyre decides its force (each 240 Hz tick)
1. Sideways force from slip angle (Magic Formula), never more than what stops the sideways slide in one tick.
2. What's left of the friction circle becomes the forward capacity.
3. If the push needed to keep the tyre rolling fits, it rolls (grip). Otherwise the wheel breaks away: it locks or spins at its own speed, and forward and sideways slip combine into one slide.

## Not built yet
Real engine and gearbox (P2.6), lock-up flat spots and ABS (P2.7), floor sparks (P2.8), telemetry graphs (P2.10), `CarSpec` resource (P2.2: numbers are still `@export`s on the car and wheels).
