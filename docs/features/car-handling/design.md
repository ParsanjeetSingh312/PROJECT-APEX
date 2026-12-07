# Car handling

**Status:** in progress · **Updated:** 2026-12-07 · [GDD](../../GDD.md)

How the car moves: a rigid body that rests on four raycast wheels. Each wheel has a spring, a damper and a tire model, and the car also gets an engine, a gearbox, brakes and aerodynamics. Every number has a real physical meaning, so tuning feels like engineering rather than guessing. It serves **Believable, not punishing** and **Speed you can feel**. The player should feel the car get *stickier* as speed rises (downforce), feel the front bite when they brake into a corner (weight transfer), and catch a slide they caused.

## Rules
1. The car is one `RigidBody3D` running on Jolt at the physics tick below. We don't use `VehicleBody3D` (D-004).
2. Each corner casts a ray down. If it hits ground, a spring force (`k × compression`) plus a damper force (`c × compression speed`) pushes the body up at that corner. No hit means the wheel is in the air and gives no force.
3. A tire's grip comes from **slip**. Slip ratio is wheel speed vs road speed, forwards and backwards: it causes wheelspin and lockups. Slip angle is the angle between where the tire points and where it travels: it causes cornering. Each is turned into force with the Magic Formula `D·sin(C·atan(B·x))`, where `D = μ_peak × wheel load`.
4. Forward grip and sideways grip share one budget per tire, called the friction circle. Braking hard while turning hard gives less of each.
5. Engine torque comes from a torque curve that depends on RPM. It passes through the gear ratio, the final drive and the differential to the rear wheels, losing some to drivetrain efficiency. The rev limiter cuts torque at the limit.
6. Downforce and drag grow with speed squared: `F = ½ · ρ · v² · (C·A)`. Downforce is split front/rear by aero balance and adds to the tire loads.
7. Brake torque is split front/rear by brake bias. A locked wheel slides with less grip than its peak.
8. Steering angle is reduced as speed rises when using a gamepad or keyboard (speed-sensitive steering). A wheel controller (later) gets the full angle. Keys also lose steering input above 100 km/h, down to 40 % at 300 km/h, so a held key doesn't wash out the front tyres.
9. Assists can each be switched on or off. Traction control (TC) limits rear slip ratio, ABS limits front and rear slip ratio, and steering assist limits front slip angle.
10. Each surface sets a grip multiplier through a tag on its collider: asphalt, kerb, grass or gravel.
11. All numbers live in one `CarSpec` resource (`.tres`). Code reads them and never hard-codes them.

## Numbers
| Name | Value | Unit | What to watch in playtests |
|---|---|---|---|
| Physics tick | 240 [ASSUMPTION] | Hz | At 60 Hz the car moves 1.6 m per tick at 340 km/h, which makes the suspension jitter |
| Mass (with driver) | 800 | kg | |
| Front weight share | 45 | % | Too much front means lazy turn-in |
| Wheelbase / track width | 3.6 / 1.6 | m | Must match the Blender model |
| Centre of mass height | 0.28 | m | Higher means more weight transfer and body roll |
| Wheel radius | 0.36 | m | |
| Spring rate front / rear | 120 000 / 140 000 | N/m | About 4 Hz ride frequency. Bottoming out at high speed means stiffer |
| Damper front / rear | 4 600 / 5 550 | N·s/m | About 0.5 damping ratio. Bouncing after kerbs means more |
| Suspension ray length | 0.25 | m | |
| Peak engine power | 750 | kW | About 1 000 hp |
| Peak torque | 650 @ 10 500 | N·m @ rpm | |
| Idle / rev limit | 4 000 / 13 000 | rpm | Shift lights from 11 500 |
| Gear ratios 1–8 | 4.35, 3.65, 3.07, 2.58, 2.16, 1.82, 1.52, 1.28 | — | 1st gear tops out near 100 km/h, 8th near 340 km/h |
| Final drive | 4.0 | — | |
| Shift time | 0.05 | s | |
| Drivetrain efficiency | 0.90 | — | |
| Differential | locked rear (v1), limited-slip (v2) [ASSUMPTION] | — | Locked rear pushes wide in slow corners |
| Max total brake torque | 19 000 | N·m | Front lockups from 300 km/h only on purpose |
| Brake bias (front) | 57 | % | Higher means more stable but more understeer |
| Downforce `C·A` | 4.0 | m² | |
| Drag `C·A` | 1.2 | m² | |
| Aero balance (front) | 42 | % | |
| Air density ρ | 1.225 | kg/m³ | |
| Tire μ_peak (dry asphalt) | 1.7 | — | |
| Forward tire curve B / C | 17 / 1.5 | — | Peak at about 10 % slip ratio; locked or spinning gives about 71 % of peak |
| Sideways tire curve B / C | 17 / 1.4 | — | Peak at about 7° slip angle; sliding gives about 81 % of peak |
| Rolling resistance | 0.015 | × load | |
| Max steering angle | 18 [ASSUMPTION] | ° | |
| Steering at 300 km/h (gamepad) | 25 | % of max | Twitchy at speed means lower |
| Grip: kerb / grass / gravel | 0.9 / 0.55 / 0.45 | × μ | |
| **Target** 0–100 km/h | 2.6–3.0 | s | With TC on |
| **Target** top speed | 335–345 | km/h | No DRS |
| **Target** peak braking at 300 km/h | about 5 | g | |
| **Target** cornering at 250 km/h / 70 km/h | about 4.5 / about 2 | g | Downforce makes the car grip harder at speed |

## Edge cases
- **Very low speed:** slip ratio divides by speed, so near 0 km/h it explodes and the car jitters. Use a minimum speed of 0.5 m/s in the formula.
- **Airborne wheel (kerb launch):** no force from that wheel; wheel spin keeps its momentum.
- **Upside down or stuck:** automatic reset to the last checkpoint after 2 s; the manual reset key works any time.
- **Reverse gear:** max 30 km/h. Neutral is allowed.
- **Tunnelling into walls at speed:** continuous collision detection on the body (Jolt).
- **Pausing:** physics freezes; the car keeps its velocity when unpaused.

## Open questions
- [ASSUMPTION] 240 Hz tick: measure the cost with 20 cars in Phase 9.
- Brake force is still asked for by speed (300 → 75 km/h in about 3 s, the player's choice) rather than a fixed brake torque; revisit with P2.7 lock-ups and ABS.

## History
- 2026-12-06: designed. First proposal, with every number open to tuning.
- 2026-12-06: car era settled as 2022+ ground-effect with V6 turbo hybrid (D-006). The existing numbers already fit, so nothing changed.
- 2026-12-06: first Phase 2 build (P2.1, P2.3–P2.5): raycast springs and dampers, per-tyre Magic Formula with combined slip, traction control, downforce split by aero balance. Added after playtests showed a skid that only rotated: tyre load sensitivity 0.08 per 2 500 N, rear tyres 1.05 × grip and 1.2 × stiffness, anti-roll bars 75 000 / 25 000 N/m, aero balance moving forward 0.8 % per mm of nose dive (max 10 points), 1 800 N rear engine braking on lift-off, gravel 0.3 × load drag, impacts counted above 8 g while the body touches something (estimated with a 50 ms pulse).
- 2026-12-07: keyboard steering fades from full at 100 km/h to 40 % at 300 km/h. Held keys were asking for full lock at speed, so the front ploughed and the brake-in-a-turn snap couldn't happen. At 0.4 the car corners at 3 g flat out and snaps (22°) when braked; 0.5 and above plough. Gamepad unchanged.
- 2026-12-07: smoother turning after playtest. Steering moves at half speed at 300 km/h (centre to full lock in about 0.67 s instead of 0.33 s), so a key tap at speed no longer jerks the nose. Sideways tyre curve B 17 / C 1.4 became B 20 / C 1.3: same grip limit (about 7.5° of slip), but a sliding tyre keeps about 91 % grip instead of 84 %, so slides can be caught. Rear tyres 1.05 became 1.10 × grip.
