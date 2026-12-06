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
## Braking force at full brake when slow (N). 20 000 N on 800 kg is about 2.5 g.
@export var brake_force := 20000.0
## Extra braking force per (m/s)², imitating downforce: air presses the tires harder at
## speed, so they can brake harder. 2.8 × 83 m/s² ≈ +19 000 N, about 5 g in total at 300 km/h.
## Phase 2 replaces this with real aerodynamics and tire grip.
@export var brake_aero_gain := 2.8
## Force used to reverse when you hold brake while (almost) stopped (N), about 0.75 g.
@export var reverse_force := 6000.0
## Top reversing speed (km/h), from the car-handling design note.
@export var max_reverse_kmh := 30.0

@export_group("Feel")
## How far the body tips per g of braking or acceleration (degrees). Nose dips when braking.
@export var pitch_per_g_deg := 0.6
## Controller rumble starts above this much braking (g).
@export var rumble_threshold_g := 3.0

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
## How hard the tires can push sideways, as a multiple of the car's weight.
## 1.7 = 1.7 g of cornering before the car starts to slide.
@export var grip_coefficient := 1.7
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

# Live values, read by the debug overlay (and later by the HUD, sound and AI).
var throttle_input := 0.0
var brake_input := 0.0
var steer_input := 0.0
var forward_speed := 0.0  # m/s along the car's nose; negative when reversing
## Forward acceleration in g (+ = speeding up, − = braking), smoothed.
var longitudinal_g := 0.0

var _start_transform: Transform3D
var _reset_requested := false
var _previous_forward_speed := 0.0

@onready var _visual: Node3D = $Visual


func _ready() -> void:
	# Remember where the car started, so the reset key can bring it back here.
	_start_transform = global_transform
	print("Car ready: mass %.0f kg, centre of mass %s m" % [mass, center_of_mass])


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

	_apply_drive_and_brakes(forward, delta)
	_apply_resistance(speed)
	_apply_side_grip(right, delta)
	_apply_steering()
	_update_feel(delta)


func _read_input(delta: float) -> void:
	# get_action_strength returns 0..1: a trigger pressed halfway gives 0.5.
	throttle_input = Input.get_action_strength("throttle")
	brake_input = Input.get_action_strength("brake")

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
	if brake_input > 0.0:
		if forward_speed > 0.5:
			# Faster = stronger brakes (the downforce effect described at brake_aero_gain).
			var available := brake_force + brake_aero_gain * forward_speed * forward_speed
			var stop_force := forward_speed * mass / delta  # force that stops us exactly
			var force := minf(available * brake_input, stop_force)
			apply_central_force(-forward * force)
		elif throttle_input == 0.0 and forward_speed > -max_reverse_kmh / 3.6:
			# Nearly stopped and still holding brake: reverse, up to max_reverse_kmh.
			apply_central_force(-forward * reverse_force * brake_input)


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
	var max_grip := grip_coefficient * mass * GRAVITY  # 1.7 × 800 × 9.81 ≈ 13 300 N
	apply_central_force(right * clampf(wanted, -max_grip, max_grip))


func _apply_steering() -> void:
	# 1. How far are the front wheels turned? Less at high speed (speed-sensitive steering).
	var speed_kmh := absf(forward_speed) * 3.6
	var fraction := lerpf(1.0, high_speed_steer_fraction, clampf(speed_kmh / 300.0, 0.0, 1.0))
	var steer_angle := deg_to_rad(max_steer_angle_deg) * steer_input * fraction

	# 2. "Bicycle model": a car with this steering angle and speed turns at
	#    yaw rate = speed × tan(angle) ÷ wheelbase. Standing still = no turning.
	var wanted_yaw_rate := forward_speed * tan(steer_angle) / wheelbase

	# 3. The tires can't turn the car harder than their grip allows:
	#    sideways acceleration = speed × yaw rate must stay under grip × g.
	var max_yaw_rate := grip_coefficient * GRAVITY / maxf(absf(forward_speed), 1.0)
	wanted_yaw_rate = clampf(wanted_yaw_rate, -max_yaw_rate, max_yaw_rate)

	# 4. Positive rotation around +Y turns LEFT in Godot, but positive steer means RIGHT,
	#    hence the minus sign. Twist (torque) the car towards the wanted rotation speed.
	var yaw_error := -wanted_yaw_rate - angular_velocity.y
	apply_torque(Vector3.UP * yaw_error * yaw_inertia * yaw_response)


func _update_feel(delta: float) -> void:
	# 1. Measure acceleration: change in speed ÷ time, smoothed so it doesn't flicker.
	var raw_g := (forward_speed - _previous_forward_speed) / delta / GRAVITY
	_previous_forward_speed = forward_speed
	longitudinal_g = lerpf(longitudinal_g, raw_g, 1.0 - exp(-10.0 * delta))

	# 2. Fake nose dive / squat: tip only the VISUAL body, not the physics box.
	#    Rotating around X by a negative angle points the nose (-Z) down.
	#    Phase 2's real suspension makes this happen by itself.
	var pitch := deg_to_rad(clampf(longitudinal_g * pitch_per_g_deg, -3.0, 3.0))
	_visual.rotation.x = lerpf(_visual.rotation.x, pitch, 1.0 - exp(-12.0 * delta))

	# 3. Rumble the gamepad under heavy braking (does nothing on keyboard).
	var braking_g := -longitudinal_g
	if braking_g > rumble_threshold_g:
		var strength := clampf((braking_g - rumble_threshold_g) / 2.0, 0.2, 1.0)
		Input.start_joy_vibration(0, strength * 0.5, strength, 0.1)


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
		# Physics interpolation would otherwise draw the car sliding to the start.
		call_deferred("reset_physics_interpolation")
		car_reset.emit.call_deferred()


func get_speed_kmh() -> float:
	# linear_velocity is in metres per second; × 3.6 converts to km/h.
	return linear_velocity.length() * 3.6
