# Race cameras

**Status:** designed · **Updated:** 2026-12-06 · [GDD](../../GDD.md)

Four ways to see the car. Each camera is tuned for a different player: chase is for learning, T-cam and nose are for speed, and cockpit is for immersion. Cameras sell speed through field of view (FOV), small shakes and smooth lag behind the car. They serve **Speed you can feel**: the same 300 km/h should feel faster in the nose cam than in the chase cam.

## Rules
1. A `CameraManager` owns all cameras. The `camera_next` action cycles chase → T-cam → cockpit → nose. The switch is instant, with no blend.
2. **Chase:** sits behind and above the car and follows it with a critically damped spring: smooth, with no wobble or overshoot. It looks slightly ahead of the car in corners.
3. **T-cam:** fixed on top of the airbox above the driver's head, with no lag. This is the "TV onboard" look.
4. **Cockpit:** at the driver's eyes, with the halo and steering wheel visible. The head shifts a little with g-forces: forward under braking, sideways in corners.
5. **Nose** *(optional extra; not on the team's reference board)*: low on the nose, closest to the ground. It gives the strongest sense of speed.
6. FOV widens with speed in every camera.
7. Shake from kerbs, bumps and collisions is driven by a "trauma" value that fades out, and shake strength is trauma squared. There is a small constant buzz above 250 km/h.
8. Holding `look_back` shows the view behind the car; releasing it returns to the current camera.
9. Each player's camera choice is saved.
10. Cameras run in `_process` on the interpolated car position, never on the raw physics tick, otherwise the picture jitters.

## Numbers
| Name | Value | Unit | What to watch in playtests |
|---|---|---|---|
| Chase distance / height | 6.0 / 1.8 | m | Too close and you can't see corners |
| Chase spring frequency | 3.0 | Hz | Higher is tighter but loses the sense of speed |
| Chase corner look-ahead | 0.4 | m per g | |
| Base FOV chase / T-cam / cockpit / nose | 70 / 75 / 80 / 80 | ° | |
| FOV gained at 340 km/h | +12 | ° | Too much feels fish-eyed |
| Cockpit head shift | 0.02 | m per g (max 0.06 m) | |
| Shake decay | 1.5 | trauma per s | |
| Max shake offset / rotation | 0.05 / 1.5 | m / ° | |
| Near clip plane (cockpit) | 0.05 | m | The halo shouldn't clip |

## Edge cases
- The chase camera goes through a wall: pull it in with a spring-arm (`SpringArm3D`) collision check.
- The car spins: the chase camera follows the car's direction of travel, not its nose, so the player can see where they're going.
- Car reset: snap the camera instantly, without spring smoothing.
- Cutscenes and replays take over from the `CameraManager` and return control afterwards.

## Open questions
- [ASSUMPTION] Default camera is chase for new players. Experienced racing fans usually pick T-cam.
- Motion blur needs a custom compositor effect (Phase 7). Decide whether it's on by default.

## History
- 2026-12-06: designed.
- 2026-12-06: the reference board picks chase (including a low variant), T-cam and cockpit as the core set; nose cam marked optional.
