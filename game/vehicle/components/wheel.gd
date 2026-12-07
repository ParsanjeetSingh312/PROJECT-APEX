class_name Wheel
extends Node3D
## One corner of the car: suspension spring + damper, a tyre, and the visible wheel.
##
## This node sits where the suspension is fixed to the chassis (the "anchor").
## Every physics tick it:
##   1. SUSPENSION: casts a ray straight down. The closer the ground, the more the
##      spring is squashed, and the harder it pushes the car up (Hooke's law F = k·x).
##      The damper pushes against the squash SPEED (F = c·v) so the car doesn't bounce.
##      Spring + damper = the weight on this tyre ("load").
##   2. TYRE: measures how the tyre slides over the road and turns that into grip with
##      the Magic Formula (see TireModel). Heavier load = more grip.
##   3. Pushes the car at the contact patch (where rubber meets road). Because those
##      pushes happen at four different corners, the car pitches, rolls, slides and
##      spins by itself: nothing is faked any more.
##   4. VISUALS: moves the wheel up and down, steers it, and spins it at its real speed.
##      A locked wheel stops spinning; a wheel that spins up shows it.

## Front wheels steer. Rear wheels are driven by the engine.
@export var is_front := true
@export var is_driven := false
@export var radius := 0.36  # m
## Width of the tyre (m). Front 0.30, rear 0.40 (F1 rear tyres are fatter).
@export var tyre_width := 0.3
@export_group("Suspension")
## How far the spring can extend below the anchor (m).
@export var rest_length := 0.25
## Spring stiffness (N per m of squash). F1 cars are VERY stiff: 120 000 N/m means
## the car's weight squashes it only about 1.5 cm.
@export var spring_rate := 120000.0
## Damper strength (N per m/s of squash speed). About half of "critical", so one
## small overshoot then still.
@export var damper_rate := 4600.0
@export_group("Wheel")
## How hard it is to spin the wheel up or slow it down (kg·m²).
@export var inertia := 1.0

# Live values, read by the car, the overlay and (later) sound and tyre smoke.
var in_contact := false
var compression := 0.0     # m the spring is squashed
var load := 0.0            # N pressing the tyre onto the road
var spin_speed := 0.0      # rad/s; positive = rolling forwards
var steer_angle := 0.0     # radians; positive = right
var slip_angle_deg := 0.0  # angle between where the tyre points and where it goes
var slip_ratio := 0.0      # 0 = rolling, -1 = locked, positive = wheelspin
var grip_used := 0.0       # 0..1+ : share of this tyre's grip in use
var sliding := false       # true while the tyre has broken away (locked, spinning or skidding)
## What the tyre is doing, for the overlay: "grip", "lock", "spin" or "slide".
var state := "grip"
## 0..1: how violently the tyre is skidding right now. Drives smoke, skid marks and shake.
var slide_intensity := 0.0
## Where the tyre touches the road, and which way it's sliding over it (world space).
var contact_point := Vector3.ZERO
var slide_direction := Vector3.ZERO
## The surface under the tyre, read from the "surface" tag on the ground's collider.
var surface := "asphalt"
## Extra load from the anti-roll bar (N), set by the car each tick (can be negative).
var anti_roll_load := 0.0

var _previous_compression := 0.0
var _spin_angle := 0.0
var _excluded: Array[RID] = []

@onready var _steer: Node3D = $Steer
@onready var _spin: Node3D = $Steer/Spin
@onready var _smoke: GPUParticles3D = $Steer/Smoke


func _ready() -> void:
	# The tyre mesh is shared between wheels, so make our own copy before resizing it.
	var tyre: MeshInstance3D = $Steer/Spin/Tyre
	var mesh := tyre.mesh.duplicate() as CylinderMesh
	mesh.height = tyre_width
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	tyre.mesh = mesh
	# Put the rim markers on the OUTSIDE face (left wheels face -X, right wheels +X).
	var outside := signf(position.x) if position.x != 0.0 else 1.0
	for marker in [$Steer/Spin/Marker1, $Steer/Spin/Marker2]:
		marker.position.x = outside * (tyre_width * 0.5 + 0.005)
	# A light stripe across the tread, so you can see the wheel turn from behind.
	var tread: MeshInstance3D = $Steer/Spin/Tread
	tread.scale.x = tyre_width + 0.01
	tread.position.y = radius + 0.005
	_smoke.position.y = -radius  # smoke comes from the contact patch


## Runs one physics tick for this wheel. Called by the car, in order, for all four.
func simulate(car: Car, delta: float, drive_torque: float, brake_torque: float) -> void:
	_steer.rotation.y = -steer_angle  # positive rotation around Y turns LEFT in Godot

	var up := car.global_basis.y
	var hit := _cast_down(car, up)
	in_contact = not hit.is_empty()

	if in_contact:
		var contact: Vector3 = hit.position
		var normal: Vector3 = hit.normal
		contact_point = contact
		surface = hit.collider.get_meta("surface", "asphalt")
		# 1. SUSPENSION
		var distance := global_position.distance_to(contact)
		compression = clampf(rest_length + radius - distance, 0.0, rest_length)
		var squash_speed := (compression - _previous_compression) / delta
		load = maxf(spring_rate * compression + damper_rate * squash_speed + anti_roll_load, 0.0)
		car.apply_force(up * load, contact - car.global_position)
		# 2 + 3. TYRE
		_tyre_forces(car, delta, contact, normal, drive_torque, brake_torque)
	else:
		# In the air: no forces. The wheel keeps spinning, slowed only by the brakes.
		compression = 0.0
		load = 0.0
		grip_used = 0.0
		sliding = false
		state = "air"
		slide_intensity = 0.0
		spin_speed += drive_torque / inertia * delta
		spin_speed = _apply_brake(spin_speed, brake_torque, delta)
	_previous_compression = compression

	# 4. VISUALS: wheel centre sits (rest_length - compression) below the anchor.
	_steer.position.y = -(rest_length - compression)
	# Rolling forwards moves the top of the tyre towards -Z, which is a NEGATIVE turn
	# around the X axle in Godot, hence the minus.
	_spin_angle = wrapf(_spin_angle - spin_speed * delta, -PI, PI)
	_spin.rotation.x = _spin_angle

	# 5. SMOKE while skidding on asphalt (gravel throws dust, which comes later).
	var smoking := slide_intensity > 0.15 and surface in ["asphalt", "kerb", "runoff"]  # hard surfaces
	_smoke.emitting = smoking
	if smoking:
		_smoke.amount_ratio = clampf(slide_intensity, 0.2, 1.0)


func _tyre_forces(car: Car, delta: float, contact: Vector3, normal: Vector3,
		drive_torque: float, brake_torque: float) -> void:
	# The tyre's own directions on the road: where it points (forward) and its side.
	var forward := (-_steer.global_basis.z).slide(normal).normalized()
	var side := forward.cross(normal).normalized()  # points to the tyre's right

	# How fast the road moves under the tyre: the car's speed PLUS its rotation.
	var centre_of_mass := car.global_transform * car.center_of_mass
	var velocity := car.linear_velocity + car.angular_velocity.cross(contact - centre_of_mass)
	var v_forward := velocity.dot(forward)
	var v_side := velocity.dot(side)
	# Below about walking pace the slip maths divides by almost zero, so we floor it.
	var speed_floor := maxf(absf(v_forward), car.tyre_min_speed)

	# Peak grip of this tyre right now = grip coefficient × load (the "D" of the formula).
	# Load sensitivity: the grip coefficient falls a little as the load rises.
	var load_factor := clampf(1.0 - car.tyre_load_sensitivity * (load / car.tyre_reference_load - 1.0), 0.6, 1.2)
	var grip_coefficient := car.tyre_grip * load_factor * car.surface_grip(surface)
	var side_b := car.tyre_side_b
	if not is_front:
		grip_coefficient *= car.rear_grip_factor
		side_b *= car.rear_stiffness_factor
	var peak := grip_coefficient * load
	# Mass this tyre "carries" (a quarter of the car), used to stop forces overshooting.
	var corner_mass := car.mass * 0.25
	# The wheel's inertia felt at the road, as a mass (I ÷ r²), about 8 kg.
	var wheel_mass := inertia / (radius * radius)

	# --- Sideways grip from slip angle ---------------------------------------------
	var slip_angle := atan2(v_side, speed_floor)
	slip_angle_deg = rad_to_deg(slip_angle)
	var side_force := -TireModel.magic_formula(slip_angle, peak, side_b, car.tyre_side_c)
	# Never push harder than what would stop the sideways sliding in this one tick
	# (otherwise the tyre would flick the car back and forth at low speed).
	var side_limit := absf(v_side) * corner_mass / delta
	side_force = clampf(side_force, -side_limit, side_limit)

	# --- Forward grip: is the tyre still rolling, or has it broken away? ----------
	# Friction circle: whatever grip cornering uses, braking/accelerating can't.
	var forward_capacity := sqrt(maxf(peak * peak - side_force * side_force, 0.0))

	# Traction control: never ask the rear tyres for more push than they can give.
	if is_driven and car.traction_control and drive_torque > 0.0:
		drive_torque = minf(drive_torque, forward_capacity * radius * 0.97)

	# Force the road must give to keep the tyre rolling (wheel speed = road speed):
	#   engine push − brake (never more than it takes to stop) + catch-up if the wheel
	#   is spinning faster or slower than the road.
	var brake_push := minf(brake_torque / radius, absf(v_forward) * corner_mass / delta)
	var rolling_force := drive_torque / radius - signf(v_forward) * brake_push \
			+ (spin_speed * radius - v_forward) * wheel_mass / delta

	var forward_force := 0.0
	if not sliding and absf(rolling_force) <= forward_capacity:
		# GRIP: the tyre keeps rolling and passes the whole push to the road.
		forward_force = rolling_force
		spin_speed = v_forward / radius
		slip_ratio = 0.0
	else:
		# BROKEN AWAY: the wheel spins at its own speed (locking or spinning up), and the
		# tyre slides. Forward and sideways slip combine into one slide, and the
		# Magic Formula gives the grip left for it, pointed against the slide.
		slip_ratio = (spin_speed * radius - v_forward) / speed_floor
		var side_slip := v_side / speed_floor
		var total_slip := sqrt(slip_ratio * slip_ratio + side_slip * side_slip)
		if total_slip > 0.0001:
			var forward_share := absf(slip_ratio) / total_slip
			var c := lerpf(car.tyre_side_c, car.tyre_forward_c, forward_share)
			var grip := TireModel.magic_formula(total_slip, peak, side_b, c)
			forward_force = grip * slip_ratio / total_slip
			side_force = clampf(-grip * side_slip / total_slip, -side_limit, side_limit)
		# The road's push turns the wheel back towards rolling; engine and brake act too.
		spin_speed += (drive_torque - forward_force * radius) / inertia * delta
		spin_speed = _apply_brake(spin_speed, brake_torque, delta)
		# Back to normal grip once wheel speed matches road speed again (within 3 %).
		sliding = absf(spin_speed * radius - v_forward) > 0.03 * speed_floor
	if not sliding and absf(rolling_force) > forward_capacity:
		sliding = true  # starts breaking away from the next tick on

	# Soft surfaces (gravel, grass) also drag the tyre back as it ploughs through.
	var surface_drag := -signf(v_forward) * car.surface_drag(surface) * load * clampf(absf(v_forward), 0.0, 1.0)
	car.apply_force(forward * (forward_force + surface_drag) + side * side_force,
			contact - car.global_position)

	grip_used = Vector2(forward_force, side_force).length() / maxf(peak, 1.0)

	# How hard is it skidding? A locked or spinning wheel, or a tyre pushed far past its
	# best slip angle (about 7°), at a speed where that actually matters.
	var slip_velocity := Vector2(v_forward - spin_speed * radius, v_side)
	slide_direction = (forward * slip_velocity.x + side * slip_velocity.y).normalized()
	var lock_amount := clampf(absf(slip_ratio) * 1.5, 0.0, 1.0) if sliding else 0.0
	var side_amount := clampf((absf(slip_angle_deg) - 8.0) / 16.0, 0.0, 1.0)
	slide_intensity = maxf(lock_amount, side_amount) * clampf(slip_velocity.length() / 6.0, 0.0, 1.0)
	if not sliding:
		# Rolling, but pushed past the peak of the curve sideways = skidding sideways.
		state = "slide" if absf(slip_angle_deg) > 9.0 else "grip"
	elif slip_ratio < -0.5:
		state = "lock"
	elif slip_ratio > 0.3:
		state = "spin"
	else:
		state = "slide"


func _apply_brake(speed: float, brake_torque: float, delta: float) -> float:
	# Brakes slow the wheel towards zero but can never spin it backwards.
	return move_toward(speed, 0.0, brake_torque / inertia * delta)


func _cast_down(car: Car, up: Vector3) -> Dictionary:
	# Ray from the anchor straight down, as long as spring + wheel. It ignores the car
	# itself and loose objects such as cones (the car body still knocks those away).
	var space := car.get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(
			global_position, global_position - up * (rest_length + radius), 1)
	_excluded.clear()
	_excluded.append(car.get_rid())
	for attempt in 3:
		query.exclude = _excluded
		var hit := space.intersect_ray(query)
		if hit.is_empty() or not hit.collider is RigidBody3D:
			return hit
		_excluded.append(hit.rid)
	return {}


func reset() -> void:
	spin_speed = 0.0
	sliding = false
	_previous_compression = 0.0
