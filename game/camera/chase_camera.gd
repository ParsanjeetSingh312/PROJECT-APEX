class_name ChaseCamera
extends Camera3D
## Follows the car from behind and above, smoothly.
##
## Why _process and not _physics_process? Cameras should update once per DRAWN frame,
## using the car's interpolated (smoothed) position. Otherwise the picture stutters,
## because physics (240 Hz) and the screen (about 60 Hz) don't tick together.
## For the same reason this camera's own physics interpolation is OFF (set in main.tscn).
##
## Phase 4 turns this into the full CameraManager (T-cam, cockpit, shake …).

@export var target: Car
## How far behind the car (m) and how high above it (m).
@export var distance := 6.0
@export var height := 1.8
## Where on the car we aim: a bit above its origin and a bit ahead of the nose (m).
@export var look_height := 0.8
@export var look_ahead := 4.0
## How quickly the camera catches up (per second). Higher = stiffer, lower = floatier.
@export var follow_speed := 6.0
## Field of view (degrees) at rest, and how much wider it gets at 340 km/h.
@export var base_fov := 70.0
@export var fov_gain_at_top_speed := 12.0

@export_group("Braking impact")
## Camera lurches towards the car by this much per g of braking above 1 g (m), like your
## head being thrown forward. Gentle braking (under 1 g) doesn't move the camera at all.
@export var lurch_per_g := 0.35
## Field of view narrows by this much per g of braking above 1 g (degrees): a "tunnel" punch.
@export var fov_punch_per_g := 1.5
## Strongest camera shake (m), reached at full Car.shake (stamp, skid or crash).
@export var max_shake := 0.08

var _shake_time := 0.0


func _ready() -> void:
	if target == null:
		push_warning("ChaseCamera has no target car")
		return
	# Signals: the car announces "I was reset", and the camera reacts by snapping.
	# The car doesn't need to know a camera exists. That's the point of signals.
	target.car_reset.connect(_snap_to_target)
	_snap_to_target()


func _process(delta: float) -> void:
	if target == null:
		return
	var desired := _desired_transform()

	# Frame-rate independent smoothing: each frame, close a fraction of the gap.
	# 1 - exp(-speed × delta) gives the same feel at 30 FPS or at 144 FPS,
	# unlike a fixed fraction such as lerp(a, b, 0.1).
	var t := 1.0 - exp(-follow_speed * delta)

	# Braking impact: move the target point towards the car while braking hard.
	var hard_braking := maxf(-target.longitudinal_g - 1.0, 0.0)
	var to_car := (_look_target() - desired.origin).normalized()
	var goal := desired.origin + to_car * hard_braking * lurch_per_g
	global_position = global_position.lerp(goal, t)

	# Shake: only while the car is shaking (brake stamp, skidding tyres or a crash).
	# Squared, like the car's shudder, so small shakes stay subtle.
	_shake_time += delta
	var shake := target.shake * target.shake * max_shake
	var wobble := Vector3(sin(_shake_time * 53.0), sin(_shake_time * 71.0 + 1.3), 0.0) * shake
	look_at(_look_target() + wobble, Vector3.UP)

	# Wider field of view at speed makes speed FEEL faster; braking punches it narrower.
	var speed_ratio := clampf(target.get_speed_kmh() / 340.0, 0.0, 1.0)
	var wanted_fov := base_fov + fov_gain_at_top_speed * speed_ratio - hard_braking * fov_punch_per_g
	fov = lerpf(fov, wanted_fov, t)


func _desired_transform() -> Transform3D:
	# Use only the car's heading (yaw), so the camera doesn't tilt when the car pitches.
	var car := target.get_global_transform_interpolated()
	var back := car.basis.z  # the car's "backwards" direction (forward is -Z)
	back.y = 0.0
	back = back.normalized() if back.length() > 0.01 else Vector3.BACK
	return Transform3D(Basis.IDENTITY, car.origin + back * distance + Vector3.UP * height)


func _look_target() -> Vector3:
	var car := target.get_global_transform_interpolated()
	var forward := -car.basis.z
	forward.y = 0.0
	return car.origin + Vector3.UP * look_height + forward.normalized() * look_ahead


func _snap_to_target() -> void:
	# Jump straight into place, no smoothing (used at the start and after a reset).
	global_position = _desired_transform().origin
	look_at(_look_target(), Vector3.UP)
