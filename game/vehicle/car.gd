class_name Car
extends RigidBody3D
## The racing car. The player drives it now; later the AI drives the very same scene.
##
## PHASE 1 = "cheat" driving: we push the whole box with forces, like a hand pushing
## a toy. There are no wheels or tires yet. That's why it will feel a bit like a hockey
## puck. Phase 2 replaces all of this with four raycast wheels and a real tire model.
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
## Most force the engine can push with (N). Stops wheelspin-like jumps at low speed.
@export var max_drive_force := 9000.0
## Engine power reaching the road (W). 750 kW × 90 % drivetrain efficiency.
## Power = force × speed, so the faster you go, the less force the engine has left.
@export var engine_power := 675000.0
## Braking force at full brake when slow (N). 11 500 N on 800 kg is about 1.5 g.
@export var brake_force := 11500.0
## Extra braking force per (m/s)², imitating downforce: air presses the tires harder at
## speed, so they can brake harder. At 300 km/h: 1.2 × 83² ≈ +8 300 N. With air drag that
## is about 3.2 g, and a full brake takes 300 → 75 km/h in about 3 seconds.
## Phase 2 replaces this with real aerodynamics and tire grip.
@export var brake_aero_gain := 1.2
## Force used to reverse when you hold brake while (almost) stopped (N), about 0.75 g.
@export var reverse_force := 6000.0
## Top reversing speed (km/h), from the car-handling design note.
@export var max_reverse_kmh := 30.0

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

@export_group("Feel")
## How far the body tips per g of braking or acceleration (degrees). Nose dips when braking.
@export var pitch_per_g_deg := 0.6

@export_group("Air and rolling resistance")
## Air drag = this × speed². It is ½ × air density (1.225) × drag area C·A (1.2 m²).
@export var drag_coefficient := 0.735
## Rolling resistance (N): about 0.015 × weight.
@export var rolling_resistance := 120.0

@export_group("Steering and grip")
## Front wheels' maximum angle (degrees), from the car-handling design note.
@export var max_steer_angle_deg := 18.0
## At top speed, steering is reduced to this fraction (gamepad-friendly).
@export var high_speed_steer_fraction := 0.25
## Distance between front and rear axles (m).
@export var wheelbase := 3.6
## How hard the tires can push in total (any direction), as a multiple of the car's weight.
## 1.7 = 1.7 g of grip when slow.
@export var grip_coefficient := 1.7
## Extra grip per (m/s)² from downforce. The SAME air that helps the brakes helps cornering.
@export var grip_aero_gain := 1.2
## How quickly sideways sliding is cancelled while there is grip to spare (per second).
@export var side_grip_rate := 12.0
## How quickly the car's rotation follows the steering (per second). Lower = smoother.
@export var yaw_response := 5.0
## How fast the steering moves towards where you're pushing (full lock per second).
## A key press is instant (0 → 1); a real steering wheel takes time to turn. 3.0 means
## centre to full lock in about 0.33 s.
@export var steer_speed := 3.0
## How fast the steering returns to centre when you let go (per second).
@export var steer_return_speed := 5.0
## Moment of inertia around the vertical axis (kg·m²): how hard it is to start or stop
## the car spinning. For an 800 kg box 2.0 × 5.5 m: 800 × (2.0² + 5.5²) / 12 ≈ 2300.
@export var yaw_inertia := 2300.0
## Twist (N·m) that swings the rear out when you brake hard mid-corner. Braking moves the
## weight onto the front tires, so the light rear tires lose grip first.
@export var brake_oversteer_torque := 6000.0

# Live values, read by the debug overlay (and later by the HUD, sound and AI).
var throttle_input := 0.0
var brake_input := 0.0
var steer_input := 0.0
var forward_speed := 0.0  # m/s along the car's nose; negative when reversing
## Forward acceleration in g (+ = speeding up, − = braking), smoothed.
var longitudinal_g := 0.0
## 0..1: how strong the current brake jolt is (0 = calm).
var jolt := 0.0
## Share (0..1) of the tires' grip used by braking and by cornering right now.
var grip_used_braking := 0.0
var grip_used_cornering := 0.0
## Angle between where the car points and where it's actually going (degrees).
## Near 0 = gripping. Large = sliding sideways (a skid).
var slip_angle_deg := 0.0

var _start_transform: Transform3D
var _reset_requested := false
var _previous_forward_speed := 0.0
var _brake_from_keyboard := false
var _grip_budget := 1.0          # total tire force available (N)
var _brake_force_used := 0.0     # braking force applied this tick (N)
var _side_grip_available := 1.0  # what's left of the budget for cornering (N)
var _previous_brake_g := 0.0
var _pitch := 0.0
var _shudder_time := 0.0

@onready var _visual: Node3D = $Visual
@onready var _visual_rest_position: Vector3 = _visual.position


func _ready() -> void:
	# Remember where the car started, so the reset key can bring it back here.
	_start_transform = global_transform
	print("Car ready: mass %.0f kg, centre of mass %s m" % [mass, center_of_mass])


func _input(event: InputEvent) -> void:
	# Remember WHICH device pressed brake last: a key (on/off) or a trigger (analog).
	if event.is_action_pressed("brake"):
		_brake_from_keyboard = event is InputEventKey


func _physics_process(delta: float) -> void:
	# Runs 240 times a second (our physics tick), in step with Jolt.
	_read_input(delta)
	if Input.is_action_just_pressed("reset_car"):
		_reset_requested = true  # the actual teleport happens in _integrate_forces
	if global_position.y < FALL_RESET_HEIGHT:
		_reset_requested = true  # fell off the edge of the world

	# The car's own directions, in world space. Godot's "forward" is -Z.
	var forward := -global_basis.z
	var right := global_basis.x
	forward_speed = linear_velocity.dot(forward)
	var speed := linear_velocity.length()

	# The tires' total grip this tick. Faster = more downforce = more grip.
	_grip_budget = grip_coefficient * mass * GRAVITY + grip_aero_gain * speed * speed

	_apply_drive_and_brakes(forward, delta)
	_share_grip()
	_apply_resistance(speed)
	_apply_side_grip(right, delta)
	_apply_steering()
	_update_slip_angle(right, speed)
	_update_jolt(delta)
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
	# Returning towards centre (or crossing to the other side) uses the faster speed.
	var returning := absf(wanted_steer) < absf(steer_input) or wanted_steer * steer_input < 0.0
	var rate := steer_return_speed if returning else steer_speed
	# move_toward steps the value towards the goal by at most rate × delta per tick,
	# so steering glides instead of jumping.
	steer_input = move_toward(steer_input, wanted_steer, rate * delta)


func _apply_drive_and_brakes(forward: Vector3, delta: float) -> void:
	# ENGINE: force = power ÷ speed, capped at max_drive_force.
	# Slow = lots of force (strong acceleration); fast = little force (top speed).
	if throttle_input > 0.0:
		var drive := minf(max_drive_force, engine_power / maxf(absf(forward_speed), 1.0))
		apply_central_force(forward * drive * throttle_input)

	# BRAKES: push against the direction of travel, but never so hard that the car
	# would start going backwards within this one physics step.
	_brake_force_used = 0.0
	if brake_input > 0.0:
		if forward_speed > 0.5:
			# Faster = stronger brakes (the downforce effect described at brake_aero_gain).
			var available := brake_force + brake_aero_gain * forward_speed * forward_speed
			var stop_force := forward_speed * mass / delta  # force that stops us exactly
			_brake_force_used = minf(minf(available * brake_input, _grip_budget), stop_force)
			apply_central_force(-forward * _brake_force_used)
		elif throttle_input == 0.0 and forward_speed > -max_reverse_kmh / 3.6:
			# Nearly stopped and still holding brake: reverse, up to max_reverse_kmh.
			apply_central_force(-forward * reverse_force * brake_input)


func _share_grip() -> void:
	# FRICTION CIRCLE: a tire has ONE grip budget, shared between braking and turning.
	# Think of it as a circle: braking uses the "up-down" part, cornering the "sideways"
	# part, and together they can't go outside the circle (Pythagoras):
	#     braking² + cornering² ≤ budget²
	# So brake hard and there is little grip left to turn with: the car slides wide.
	var left_squared := _grip_budget * _grip_budget - _brake_force_used * _brake_force_used
	_side_grip_available = sqrt(maxf(left_squared, 0.0))
	grip_used_braking = _brake_force_used / _grip_budget


func _apply_resistance(speed: float) -> void:
	if speed < 0.01:
		return
	var direction := linear_velocity / speed
	# Air drag grows with speed SQUARED: twice as fast = four times the drag.
	var drag := drag_coefficient * speed * speed
	apply_central_force(-direction * (drag + rolling_resistance))


func _apply_side_grip(right: Vector3, delta: float) -> void:
	# A box on ice would keep sliding sideways forever. Real tires resist that.
	# Here we fake tires: cancel the sideways speed, but only up to what the grip allows.
	var side_speed := linear_velocity.dot(right)
	var wanted := -side_speed * mass * side_grip_rate
	# Even the full sideways speed can be cancelled within one step, no more:
	wanted = clampf(wanted, -absf(side_speed) * mass / delta, absf(side_speed) * mass / delta)
	# Only the grip the brakes left over (see _share_grip) can hold the car sideways.
	var side_force := clampf(wanted, -_side_grip_available, _side_grip_available)
	apply_central_force(right * side_force)
	grip_used_cornering = absf(side_force) / _grip_budget


func _apply_steering() -> void:
	# 1. How far are the front wheels turned? Less at high speed (speed-sensitive steering).
	var speed_kmh := absf(forward_speed) * 3.6
	var fraction := lerpf(1.0, high_speed_steer_fraction, clampf(speed_kmh / 300.0, 0.0, 1.0))
	var steer_angle := deg_to_rad(max_steer_angle_deg) * steer_input * fraction

	# 2. "Bicycle model": a car with this steering angle and speed turns at
	#    yaw rate = speed × tan(angle) ÷ wheelbase. Standing still = no turning.
	var wanted_yaw_rate := forward_speed * tan(steer_angle) / wheelbase

	# 3. The tires can't turn the car harder than the grip LEFT OVER after braking:
	#    sideways force = mass × speed × yaw rate must stay under _side_grip_available.
	var max_yaw_rate := _side_grip_available / (mass * maxf(absf(forward_speed), 1.0))
	wanted_yaw_rate = clampf(wanted_yaw_rate, -max_yaw_rate, max_yaw_rate)

	# 4. Positive rotation around +Y turns LEFT in Godot, but positive steer means RIGHT,
	#    hence the minus sign. Twist (torque) the car towards the wanted rotation speed.
	#    The less grip is left for turning, the weaker the tires can hold the car straight.
	var grip_left := _side_grip_available / _grip_budget
	var yaw_error := -wanted_yaw_rate - angular_velocity.y
	apply_torque(Vector3.UP * yaw_error * yaw_inertia * yaw_response * grip_left)

	# 5. Rear steps out: if the brakes leave LESS grip than the turn the car is already
	#    making needs, the tail swings outwards (the car rotates further INTO the corner).
	#    Sideways force the current turn needs = mass × speed × yaw rate (centripetal).
	#    A light brake in a gentle curve leaves enough grip, so nothing happens.
	if brake_input > 0.0 and forward_speed > 5.0:
		var turn_need := mass * absf(forward_speed * angular_velocity.y)
		var excess := clampf((turn_need - _side_grip_available) / _grip_budget, 0.0, 1.0)
		# Twist the same way the car is already turning (yaw rate sign).
		var spin := brake_oversteer_torque * excess * brake_input  # harder brake = bigger swing
		apply_torque(Vector3.UP * signf(angular_velocity.y) * spin)


func _update_slip_angle(right: Vector3, speed: float) -> void:
	# atan2(sideways speed, forward speed) = the angle between heading and travel.
	if speed < 3.0:
		slip_angle_deg = 0.0
		return
	slip_angle_deg = rad_to_deg(atan2(linear_velocity.dot(right), absf(forward_speed)))


func _update_jolt(delta: float) -> void:
	# How fast did the braking force rise since the last tick? (g per second)
	var brake_g := _brake_force_used / (mass * GRAVITY)
	var rise_rate := (brake_g - _previous_brake_g) / delta
	_previous_brake_g = brake_g

	# Only a FAST rise of STRONG braking counts as a stamp on the pedal.
	var how_sudden := clampf((rise_rate - jolt_threshold) / jolt_full_range, 0.0, 1.0)
	var how_strong := smoothstep(jolt_min_brake_g, jolt_min_brake_g + 0.6, brake_g)
	# Keep the biggest jolt, then let it fade away.
	jolt = maxf(move_toward(jolt, 0.0, jolt_decay * delta), how_sudden * how_strong)


func _update_feel(delta: float) -> void:
	# 1. Measure acceleration: change in speed ÷ time, smoothed so it doesn't flicker.
	var raw_g := (forward_speed - _previous_forward_speed) / delta / GRAVITY
	_previous_forward_speed = forward_speed
	longitudinal_g = lerpf(longitudinal_g, raw_g, 1.0 - exp(-10.0 * delta))

	# 2. Fake nose dive / squat: tip only the VISUAL body, not the physics box.
	#    Rotating around X by a negative angle points the nose (-Z) down.
	#    Phase 2's real suspension makes this happen by itself.
	var wanted_pitch := deg_to_rad(clampf(longitudinal_g * pitch_per_g_deg, -3.0, 3.0))
	_pitch = lerpf(_pitch, wanted_pitch, 1.0 - exp(-12.0 * delta))

	# 3. Shudder: a quick, uneven shake of the visible body after a brake stamp.
	#    Squaring the jolt keeps small jolts tiny and big ones strong.
	#    Mixing sine waves of unrelated speeds looks random but is smooth.
	_shudder_time += delta
	var s := jolt * jolt
	var t := _shudder_time
	_visual.position = _visual_rest_position + Vector3(
		sin(t * 97.0) * 0.6, sin(t * 131.0 + 0.7), 0.0) * shudder_offset * s
	var angle := deg_to_rad(shudder_angle_deg) * s
	_visual.rotation.x = _pitch + sin(t * 113.0 + 2.1) * angle * 0.5
	_visual.rotation.z = sin(t * 83.0 + 1.1) * angle

	# 4. Rumble the gamepad only during a jolt (does nothing on keyboard).
	if jolt > 0.05:
		Input.start_joy_vibration(0, jolt * 0.6, jolt, 0.1)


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
		# Physics interpolation would otherwise draw the car sliding to the start.
		call_deferred("reset_physics_interpolation")
		car_reset.emit.call_deferred()


func get_speed_kmh() -> float:
	# linear_velocity is in metres per second; × 3.6 converts to km/h.
	return linear_velocity.length() * 3.6
