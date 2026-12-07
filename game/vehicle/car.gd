class_name Car
extends RigidBody3D
## The racing car. The player drives it now; later the AI drives the very same scene.
##
## PHASE 2: the car rests on four Wheel nodes (vehicle/components/wheel.gd). Each one has
## a spring, a damper and a tyre, and pushes the car at its own corner. This script is
## the "brain": it reads your inputs, works out how much engine and brake torque each
## wheel gets and how much the air pushes down and holds back, then lets the wheels do
## the rest. Pitch under braking, body roll, sliding and spinning all come out of the
## four tyres by themselves; nothing is faked any more.
##
## The shapes you SEE (under "Visual") are separate from the shape physics USES
## ("BodyShape"): physics only needs a simple box, which is much faster to compute.
##
## Units: metres, kilograms, seconds, newtons (N). km/h only appears in the UI.
##
## car.tscn sets Linear Damp Mode = Replace (with 0 damping). Godot's default damping
## would slow the car by 10 % of its speed every second, a hidden brake on top of our
## own air drag below.

## Emitted after the car is put back at the start, so the camera can snap to it.
signal car_reset

const GRAVITY := 9.81  # m/s²
## Below this height (m) the car has fallen off the world and is reset automatically.
const FALL_RESET_HEIGHT := -20.0

# Each @export below appears in the Inspector, so you can tune it without touching code.
@export_group("Engine and brakes")
## Most force the engine can push with (N). Stops huge jumps at low speed.
@export var max_drive_force := 9000.0
## Engine power reaching the road (W). 750 kW × 90 % drivetrain efficiency.
## Power = force × speed, so the faster you go, the less force the engine has left.
## (Phase 2's next step replaces this with a real engine, gears and RPM.)
@export var engine_power := 675000.0
## Braking force asked for at full brake when slow (N). 11 500 N on 800 kg ≈ 1.5 g.
@export var brake_force := 11500.0
## Extra braking force asked for per (m/s)². Drivers brake hardest at the top of the
## braking zone and ease off as the car slows; this does that for you, so a full brake
## takes 300 → 75 km/h in about 3 seconds. The TYRES decide if they can deliver it.
@export var brake_aero_gain := 1.2
## Share of braking on the front wheels. 0.57 = 57 % front, 43 % rear.
@export var brake_bias_front := 0.57
## Force used to reverse when you hold brake while (almost) stopped (N), about 0.75 g.
@export var reverse_force := 6000.0
## Top reversing speed (km/h), from the car-handling design note.
@export var max_reverse_kmh := 30.0
## Traction control: never lets the engine spin the rear tyres faster than they grip.
@export var traction_control := true
## Off-throttle braking on the REAR wheels when you lift (N). In F1 the hybrid motor
## recovers energy through the rear axle, so lifting mid-corner slows the rear and can
## swing it out ("lift-off oversteer").
@export var engine_braking_force := 1800.0

@export_group("Brake pedal")
## A gamepad trigger is analog (0..1) by itself. A KEY is only on or off, so on keyboard
## we build the pressure up: 4.0 per second = full brake after 0.25 s. A quick tap only
## reaches part pressure, so it's a light brake.
@export var key_brake_build_speed := 4.0
## How fast the keyboard brake pressure drops when you let go (per second).
@export var key_brake_release_speed := 8.0

@export_group("Brake jolt")
## "Jolt" = how fast the braking force RISES, in g per second (engineers call it jerk).
## Below this rise rate there's no jolt at all, so squeezing the brake gently stays calm.
@export var jolt_threshold := 4.0
## Rise rate above the threshold that gives the strongest jolt (g per second).
@export var jolt_full_range := 6.0
## Braking weaker than this (g) never jolts, even if it comes on fast (light taps).
@export var jolt_min_brake_g := 1.0
## How fast the jolt fades away (per second). 2.5 = a full jolt lasts about 0.4 s.
@export var jolt_decay := 2.5
## Strongest body shudder: how far (m) and how much (degrees) the visible body shakes.
@export var shudder_offset := 0.025
@export var shudder_angle_deg := 1.2

@export_group("Tyres")
## Peak grip as a multiple of the load on the tyre (μ). 1.7 = racing slick on dry asphalt.
@export var tyre_grip := 1.7
## Magic Formula numbers for sideways grip: B = stiffness, C = shape.
## B 20 / C 1.3 peak at about 7.5° of slip angle, then fall gently to about 91 %, so a
## slide grows slowly and can be caught (C 1.4 fell to 84 % and snapped into spins).
@export var tyre_side_b := 20.0
@export var tyre_side_c := 1.3
## Shape for forward/backward slip (locking and wheelspin): a locked tyre keeps ~77 %.
@export var tyre_forward_c := 1.5
## Below this speed (m/s) the slip maths would divide by almost zero, so we floor it.
@export var tyre_min_speed := 1.0
## Load sensitivity: a tyre with twice the weight on it grips LESS than twice as much.
## 0.08 = grip coefficient drops 8 % for each extra "reference load" on the tyre.
## It's why moving weight around (braking, cornering) costs some total grip.
@export var tyre_load_sensitivity := 0.08
## Load (N) at which the tyre gives exactly tyre_grip.
@export var tyre_reference_load := 2500.0
## F1 rear tyres are much wider (405 mm vs 305 mm): a bit more grip, and they build it
## up at a smaller slip angle (stiffer). Both keep the rear planted.
@export var rear_grip_factor := 1.10
@export var rear_stiffness_factor := 1.2

@export_group("Suspension")
## Anti-roll bars (N per m of left/right difference). A bar links the left and right
## springs, so the body leans less. The STIFFER end of the car moves more of its weight
## to the outside tyre in corners and loses grip first, so a stiffer FRONT bar makes the
## car run wide (understeer, safe) instead of spinning.
@export var anti_roll_front := 75000.0
@export var anti_roll_rear := 25000.0

@export_group("Aerodynamics")
## Downforce = ½ × air density × speed² × this area (m²). 4.0 gives about 17 000 N at
## 300 km/h, more than twice the car's weight: the faster you go, the more grip.
@export var downforce_area := 4.0
## Share of downforce on the front axle. 0.42 = 42 % front, 58 % rear.
@export var aero_balance_front := 0.42
## How far the downforce moves FORWARD per mm the nose dives below the rear (0.008 = 0.8 %
## per mm). Braking pitches the car nose-down, the floor's sweet spot moves forward and the
## rear goes light. That's why F1 cars step out on corner entry.
@export var aero_pitch_sensitivity := 0.008
## The most the balance can move away from aero_balance_front (0.10 = 10 points).
## Without a limit it runs away: more dive moves downforce forward, which dives more.
@export var aero_max_shift := 0.10
## Air drag = this × speed². It is ½ × air density (1.225) × drag area C·A (1.2 m²).
@export var drag_coefficient := 0.735
## Rolling resistance (N): about 0.015 × weight.
@export var rolling_resistance := 120.0
@export var air_density := 1.225

@export_group("Surfaces")
## Grip of each surface compared with asphalt (from the car-handling design note).
## A collider gets a surface by giving it the metadata "surface" = "gravel" and so on.
## "runoff" is the painted (turquoise) asphalt beside the track: a little slippery.
@export var surface_grip_table := {"asphalt": 1.0, "kerb": 0.9, "runoff": 0.85, "grass": 0.55, "gravel": 0.45}
## Extra drag (× the tyre's load) while ploughing through a soft surface.
@export var surface_drag_table := {"grass": 0.08, "gravel": 0.3}

@export_group("Crashes")
## Hits that change the car's speed by less than this (km/h) are ignored (cone taps).
@export var impact_min_kmh := 10.0
## Real crash structures and barriers stretch an impact over about 50 ms. We use that to
## turn the speed lost into an estimated g-force, like the FIA's accident recorder.
@export var impact_pulse_time := 0.05

@export_group("Steering")
## Front wheels' maximum angle (degrees), from the car-handling design note.
@export var max_steer_angle_deg := 18.0
## At 300 km/h, steering is reduced to this fraction (gamepad-friendly).
@export var high_speed_steer_fraction := 0.25
## How fast the steering moves towards where you're pushing (full lock per second).
## A key press is instant (0 → 1); a real steering wheel takes time to turn. 3.0 means
## centre to full lock in about 0.33 s.
@export var steer_speed := 3.0
## How fast the steering returns to centre when you let go (per second).
@export var steer_return_speed := 5.0
## Both speeds above shrink to this fraction at 300 km/h, so steering is calmer at speed.
## 0.5 = centre to full lock takes about 0.67 s at 300 km/h instead of 0.33 s.
@export var steer_speed_at_300 := 0.5
## KEYBOARD ONLY: a key is on or off, so holding it always asks for full steering. At
## speed that's far more than the tyres can use: the fronts wash out and the car runs
## straight on. So keys get less steering as speed rises. 0.4 = 40 % of the stick's range
## at 300 km/h, enough to corner hard, or to snap the rear if you brake at the same time.
@export var keyboard_steer_at_300 := 0.4
## Below this speed (km/h) keys still get full steering.
@export var keyboard_steer_fade_start_kmh := 100.0

# Live values, read by the debug overlay (and later by the HUD, sound and AI).
var throttle_input := 0.0
var brake_input := 0.0
var steer_input := 0.0
var forward_speed := 0.0  # m/s along the car's nose; negative when reversing
## Forward acceleration in g (+ = speeding up, − = braking), smoothed.
var longitudinal_g := 0.0
## 0..1: how strong the current brake jolt is (0 = calm).
var jolt := 0.0
## Angle between where the car points and where it's actually going (degrees).
## Near 0 = gripping. Large = sliding sideways (a skid).
var slip_angle_deg := 0.0
## Downforce right now (N), and the share of it on the front axle.
var downforce := 0.0
var aero_front_share := 0.42
## 0..1: how hard the car is shaking right now, from ALL causes: a brake stamp (jolt),
## skidding tyres, or a crash. Drives the body shudder, camera shake and rumble.
var shake := 0.0
## 0..1: shake coming from skidding / locked tyres.
var tyre_shake := 0.0
## The last crash: speed lost (km/h), estimated peak g, and seconds since it happened.
var impact_kmh := 0.0
var impact_g := 0.0
var time_since_impact := 99.0

var _start_transform: Transform3D
var _reset_requested := false
var _previous_forward_speed := 0.0
var _brake_from_keyboard := false
var _steer_from_keyboard := false
var _brake_force_asked := 0.0  # total braking force asked of the tyres this tick (N)
var _previous_brake_g := 0.0
var _shudder_time := 0.0
var _impact_shake := 0.0
var _impact_speed_lost := 0.0  # m/s, summed over the last few ticks of a crash
var _previous_velocity := Vector3.ZERO

@onready var _visual: Node3D = $Visual
@onready var _visual_rest_position: Vector3 = _visual.position
## The four wheels, front-left, front-right, rear-left, rear-right.
@onready var wheels: Array[Wheel] = [$Wheels/WheelFL, $Wheels/WheelFR, $Wheels/WheelRL, $Wheels/WheelRR]
@onready var _skid_marks: SkidMarks = $SkidMarks


func _ready() -> void:
	# Remember where the car started, so the reset key can bring it back here.
	_start_transform = global_transform
	print("Car ready: mass %.0f kg, centre of mass %s m, %d wheels" % [
		mass, center_of_mass, wheels.size()])


func _input(event: InputEvent) -> void:
	# Remember WHICH device pressed brake / steering last: a key (on/off) or an analog
	# trigger or stick.
	if event.is_action_pressed("brake"):
		_brake_from_keyboard = event is InputEventKey
	if event.is_action_pressed("steer_left") or event.is_action_pressed("steer_right"):
		_steer_from_keyboard = event is InputEventKey


func _physics_process(delta: float) -> void:
	# Runs 240 times a second (our physics tick), in step with Jolt.
	_read_input(delta)
	if Input.is_action_just_pressed("reset_car"):
		_reset_requested = true  # the actual teleport happens in _integrate_forces
	if global_position.y < FALL_RESET_HEIGHT:
		_reset_requested = true  # fell off the edge of the world

	var forward := -global_basis.z
	forward_speed = linear_velocity.dot(forward)
	var speed := linear_velocity.length()

	_apply_aero(speed)
	_drive_wheels(delta)
	_update_skids()
	_update_slip_angle(speed)
	_update_jolt(delta)
	_update_crash(delta)
	_update_feel(delta)


func _read_input(delta: float) -> void:
	# get_action_strength returns 0..1: a trigger pressed halfway gives 0.5.
	throttle_input = Input.get_action_strength("throttle")

	var raw_brake := Input.get_action_strength("brake")
	if _brake_from_keyboard:
		# A key jumps straight to 1.0, so build the pressure up (and let it down) gradually.
		var rate := key_brake_build_speed if raw_brake > brake_input else key_brake_release_speed
		brake_input = move_toward(brake_input, raw_brake, rate * delta)
	else:
		brake_input = raw_brake  # the trigger already tells us how hard you press

	# get_axis returns -1 (full left) .. +1 (full right): where you WANT the steering.
	var wanted_steer := Input.get_axis("steer_left", "steer_right")
	if _steer_from_keyboard:
		# Keys: full steering up to 100 km/h, fading to keyboard_steer_at_300 at 300 km/h.
		var fade := inverse_lerp(keyboard_steer_fade_start_kmh, 300.0, absf(forward_speed) * 3.6)
		wanted_steer *= lerpf(1.0, keyboard_steer_at_300, clampf(fade, 0.0, 1.0))
	# Returning towards centre (or crossing to the other side) uses the faster speed.
	var returning := absf(wanted_steer) < absf(steer_input) or wanted_steer * steer_input < 0.0
	var rate := steer_return_speed if returning else steer_speed
	# At speed the wheel turns more slowly: a quick jab at 250 km/h would jerk the nose.
	var rate_scale := lerpf(1.0, steer_speed_at_300, clampf(absf(forward_speed) * 3.6 / 300.0, 0.0, 1.0))
	# move_toward steps the value towards the goal by at most rate × delta per tick,
	# so steering glides instead of jumping.
	steer_input = move_toward(steer_input, wanted_steer, rate * rate_scale * delta)


func _apply_aero(speed: float) -> void:
	# DOWNFORCE: the wings and floor turn the airflow into a push DOWN, which presses the
	# tyres into the road (more load = more grip). It grows with speed squared.
	downforce = 0.5 * air_density * speed * speed * downforce_area
	# Nose dive (mm): how much more the front springs are squashed than the rear ones.
	# It moves the downforce forward (braking) or backward (accelerating).
	var front_squash := (wheels[0].compression + wheels[1].compression) * 0.5
	var rear_squash := (wheels[2].compression + wheels[3].compression) * 0.5
	var dive_mm := (front_squash - rear_squash) * 1000.0
	var shift := clampf(aero_pitch_sensitivity * dive_mm, -aero_max_shift, aero_max_shift)
	aero_front_share = aero_balance_front + shift
	var down := -global_basis.y
	var front_axle := global_basis * Vector3(0, 0.3, -1.8)
	var rear_axle := global_basis * Vector3(0, 0.3, 1.8)
	apply_force(down * downforce * aero_front_share, front_axle)
	apply_force(down * downforce * (1.0 - aero_front_share), rear_axle)

	# DRAG + rolling resistance: hold the car back, against its direction of travel.
	if speed > 0.01:
		var drag := drag_coefficient * speed * speed
		apply_central_force(-linear_velocity / speed * (drag + rolling_resistance))


func _drive_wheels(delta: float) -> void:
	# 1. STEERING: how far the front wheels turn. Less at high speed.
	var speed_kmh := absf(forward_speed) * 3.6
	var fraction := lerpf(1.0, high_speed_steer_fraction, clampf(speed_kmh / 300.0, 0.0, 1.0))
	var steer_angle := deg_to_rad(max_steer_angle_deg) * steer_input * fraction

	# 2. ENGINE: force = power ÷ speed, capped. Split equally over the two rear wheels.
	var drive_force := 0.0
	if throttle_input > 0.0:
		drive_force = minf(max_drive_force, engine_power / maxf(absf(forward_speed), 1.0)) * throttle_input

	# 3. BRAKES, or REVERSE when (nearly) stopped and still holding brake.
	_brake_force_asked = 0.0
	if brake_input > 0.0:
		if forward_speed > 0.5:
			_brake_force_asked = (brake_force + brake_aero_gain * forward_speed * forward_speed) * brake_input
		elif throttle_input == 0.0 and forward_speed > -max_reverse_kmh / 3.6:
			drive_force = -reverse_force * brake_input

	# Lifting off (no throttle, no brake) slows the rear wheels a little: engine braking.
	var rear_engine_braking := 0.0
	if throttle_input == 0.0 and brake_input == 0.0 and forward_speed > 5.0:
		rear_engine_braking = engine_braking_force * clampf(forward_speed / 30.0, 0.0, 1.0)

	# 4. Anti-roll bars: push down on the more-squashed side, up on the other.
	var front_roll := (wheels[0].compression - wheels[1].compression) * anti_roll_front
	var rear_roll := (wheels[2].compression - wheels[3].compression) * anti_roll_rear
	wheels[0].anti_roll_load = front_roll
	wheels[1].anti_roll_load = -front_roll
	wheels[2].anti_roll_load = rear_roll
	wheels[3].anti_roll_load = -rear_roll

	# 5. Hand each wheel its torque (force × wheel radius) and let it work.
	for wheel in wheels:
		var share_of_brakes := brake_bias_front if wheel.is_front else 1.0 - brake_bias_front
		var brake_torque := _brake_force_asked * share_of_brakes * 0.5 * wheel.radius
		if not wheel.is_front:
			brake_torque += rear_engine_braking * 0.5 * wheel.radius
		var drive_torque := drive_force * 0.5 * wheel.radius if wheel.is_driven else 0.0
		wheel.steer_angle = steer_angle if wheel.is_front else 0.0
		wheel.simulate(self, delta, drive_torque, brake_torque)


func _update_skids() -> void:
	# Skid marks behind every skidding tyre, and a shake from the worst one.
	tyre_shake = 0.0
	for i in wheels.size():
		var wheel := wheels[i]
		var intensity := wheel.slide_intensity if wheel.in_contact else 0.0
		_skid_marks.update_wheel(i, wheel.contact_point, wheel.tyre_width, intensity)
		tyre_shake = maxf(tyre_shake, intensity)


## Grip and drag multipliers for a surface name (unknown names count as asphalt).
func surface_grip(surface: String) -> float:
	return surface_grip_table.get(surface, 1.0)


func surface_drag(surface: String) -> float:
	return surface_drag_table.get(surface, 0.0)


func _update_slip_angle(speed: float) -> void:
	# atan2(sideways speed, forward speed) = the angle between heading and travel.
	if speed < 3.0:
		slip_angle_deg = 0.0
		return
	slip_angle_deg = rad_to_deg(atan2(linear_velocity.dot(global_basis.x), absf(forward_speed)))


func _update_jolt(delta: float) -> void:
	# How fast did the braking force rise since the last tick? (g per second)
	var brake_g := _brake_force_asked / (mass * GRAVITY)
	var rise_rate := (brake_g - _previous_brake_g) / delta
	_previous_brake_g = brake_g

	# Only a FAST rise of STRONG braking counts as a stamp on the pedal.
	var how_sudden := clampf((rise_rate - jolt_threshold) / jolt_full_range, 0.0, 1.0)
	var how_strong := smoothstep(jolt_min_brake_g, jolt_min_brake_g + 0.6, brake_g)
	# Keep the biggest jolt, then let it fade away.
	jolt = maxf(move_toward(jolt, 0.0, jolt_decay * delta), how_sudden * how_strong)


func _update_crash(delta: float) -> void:
	# How much did the velocity change since the last tick? Our own tyres and brakes can
	# never change it by more than about 6 g, so anything beyond 8 g WHILE the body is
	# touching something (a wall, a barrier, another car) is an impact.
	var change := (linear_velocity - _previous_velocity).length()
	_previous_velocity = linear_velocity
	if get_contact_count() > 0:
		_impact_speed_lost += maxf(change - 8.0 * GRAVITY * delta, 0.0)

	time_since_impact += delta
	_impact_shake = move_toward(_impact_shake, 0.0, 1.5 * delta)
	# A crash is spread over a few ticks, so sum them and let the sum fade (80 ms).
	_impact_speed_lost *= exp(-delta / 0.08)
	var kmh := _impact_speed_lost * 3.6
	if kmh >= impact_min_kmh and (time_since_impact > 0.5 or kmh > impact_kmh):
		if time_since_impact > 0.5:
			impact_kmh = 0.0
		impact_kmh = maxf(impact_kmh, kmh)
		impact_g = impact_kmh / 3.6 / impact_pulse_time / GRAVITY
		time_since_impact = 0.0
		_impact_shake = maxf(_impact_shake, clampf(impact_g / 40.0, 0.3, 1.0))


func _update_feel(delta: float) -> void:
	# 1. Measure acceleration: change in speed ÷ time, smoothed so it doesn't flicker.
	var raw_g := (forward_speed - _previous_forward_speed) / delta / GRAVITY
	_previous_forward_speed = forward_speed
	longitudinal_g = lerpf(longitudinal_g, raw_g, 1.0 - exp(-10.0 * delta))

	# 2. Shudder: a quick, uneven shake of the visible body after a brake stamp.
	#    Squaring the jolt keeps small jolts tiny and big ones strong.
	#    Mixing sine waves of unrelated speeds looks random but is smooth.
	#    (The nose dive and body roll are real now: they come from the suspension.)
	# All the shake sources together; the biggest one wins.
	shake = maxf(maxf(jolt, tyre_shake * 0.55), _impact_shake)
	_shudder_time += delta
	var s := shake * shake
	var t := _shudder_time
	_visual.position = _visual_rest_position + Vector3(
		sin(t * 97.0) * 0.6, sin(t * 131.0 + 0.7), 0.0) * shudder_offset * s
	var angle := deg_to_rad(shudder_angle_deg) * s
	_visual.rotation.x = sin(t * 113.0 + 2.1) * angle * 0.5
	_visual.rotation.z = sin(t * 83.0 + 1.1) * angle

	# 3. Rumble the gamepad: the heavy motor for skids and crashes, the light (buzzy) one
	#    for brake stamps and lock-ups. Does nothing on keyboard.
	if shake > 0.05:
		Input.start_joy_vibration(0, maxf(jolt, tyre_shake) * 0.8, maxf(_impact_shake, tyre_shake * 0.6), 0.1)


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	# Jolt calls this during its own step. It's the only safe place to TELEPORT a
	# rigid body: setting `position` directly would fight the physics engine.
	if _reset_requested:
		_reset_requested = false
		state.transform = _start_transform
		state.linear_velocity = Vector3.ZERO
		state.angular_velocity = Vector3.ZERO
		_previous_forward_speed = 0.0
		longitudinal_g = 0.0
		_previous_brake_g = 0.0
		jolt = 0.0
		_impact_speed_lost = 0.0
		_previous_velocity = Vector3.ZERO
		for wheel in wheels:
			wheel.reset()
		# Physics interpolation would otherwise draw the car sliding to the start.
		call_deferred("reset_physics_interpolation")
		car_reset.emit.call_deferred()


func get_speed_kmh() -> float:
	# linear_velocity is in metres per second; × 3.6 converts to km/h.
	return linear_velocity.length() * 3.6
