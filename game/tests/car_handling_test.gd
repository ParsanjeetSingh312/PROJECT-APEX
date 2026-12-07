extends SceneTree
## Car handling test drive on the flat test pad (main.tscn): suspension, acceleration,
## braking, braking in a corner, lock-ups and skid marks, gravel, and a crash into the wall.
## Targets come from docs/features/car-handling/design.md.
##
## Run from game/:  godot --headless --path . --fixed-fps 240 --script res://tests/car_handling_test.gd
## Exit code = number of failures (0 = all passed).

var car
var errors := 0


func _initialize() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	car = main.get_node("Car")
	car.transform = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)  # face the open ground
	root.add_child(main)
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	print(("  PASS  " if ok else "  FAIL  ") + what)
	if not ok:
		errors += 1


func kmh() -> float:
	return car.get_speed_kmh()


func ticks(n: int) -> void:
	for i in n:
		await physics_frame


func accelerate_to(target: float) -> float:
	var n := 0
	Input.action_press("throttle")
	while kmh() < target and n < 240 * 40:
		await physics_frame
		n += 1
	Input.action_release("throttle")
	return n / 240.0


func reset_car() -> void:
	for a in ["throttle", "brake", "steer_left", "steer_right"]:
		Input.action_release(a)
	Input.action_press("reset_car")
	await ticks(2)
	Input.action_release("reset_car")
	await ticks(240)


func brake_in_turn(speed: float, steer: float, brake: float) -> Dictionary:
	await accelerate_to(speed)
	Input.action_press("steer_right", steer)
	await ticks(120)
	Input.action_press("brake", brake)
	var r := {"slip": 0.0, "shake": 0.0, "lock": false, "smoke": false}
	for i in 240 * 2:
		await physics_frame
		r.slip = maxf(r.slip, absf(car.slip_angle_deg))
		if i > 60:
			r.shake = maxf(r.shake, car.shake)
		for w in car.wheels:
			if w.state == "lock":
				r.lock = true
			if w.get_node("Steer/Smoke").emitting:
				r.smoke = true
	return r


func _run() -> void:
	await ticks(240)
	print("1) Suspension")
	var front: float = (car.wheels[0].load + car.wheels[1].load)
	var total := 0.0
	for w in car.wheels:
		total += w.load
	print("   front share %.1f%%, vertical speed %.3f m/s" % [front / total * 100.0, car.linear_velocity.y])
	check(absf(front / total - 0.45) < 0.01 and absf(car.linear_velocity.y) < 0.01, "sits still with 45 % on the front tyres")

	print("2) Acceleration (traction control on)")
	var t100: float = await accelerate_to(100.0)
	print("   0-100 km/h: %.2f s" % t100)
	check(t100 >= 2.5 and t100 <= 3.0, "0-100 km/h in 2.5-3.0 s")
	await reset_car()

	print("3) Full brake 300 -> 75 km/h in a straight line")
	await accelerate_to(300.0)
	Input.action_press("brake")
	var n := 0
	var slip := 0.0
	var any_lock := false
	while kmh() > 75.0 and n < 2400:
		await physics_frame
		n += 1
		slip = maxf(slip, absf(car.slip_angle_deg))
		for w in car.wheels:
			any_lock = any_lock or w.state == "lock"
	print("   %.2f s, max slip %.1f deg, lock-up: %s" % [n / 240.0, slip, any_lock])
	check(absf(n / 240.0 - 3.0) <= 0.2, "takes about 3 s")
	check(slip < 1.0 and not any_lock, "straight-line braking stays straight, no lock-up")
	await reset_car()

	print("4) Light braking in a 180 km/h curve")
	var r: Dictionary = await brake_in_turn(180.0, 0.3, 0.3)
	print("   slip %.1f deg, shake %.2f" % [r.slip, r.shake])
	check(r.slip < 5.0 and r.shake < 0.1, "stays planted and calm")
	await reset_car()

	print("5) 300 km/h, 30% steer, full brake")
	r = await brake_in_turn(300.0, 0.3, 1.0)
	print("   slip %.1f deg, shake while skidding %.2f, smoke %s" % [r.slip, r.shake, r.smoke])
	check(r.slip > 15.0, "the rear snaps round (slip over 15 deg)")
	check(r.shake > 0.3, "the car keeps shaking while it skids")
	check(r.smoke, "tyre smoke")
	await reset_car()

	print("6) 180 km/h, 50% steer, full brake")
	r = await brake_in_turn(180.0, 0.5, 1.0)
	var marks: int = car.get_node("SkidMarks").multimesh.visible_instance_count
	print("   slip %.1f deg, front lock-up %s, skid mark strips so far %d" % [r.slip, r.lock, marks])
	check(r.lock and marks > 0, "front lock-up leaves skid marks")
	await reset_car()

	print("7) Gravel trap at about 150 km/h")
	car._start_transform = Transform3D.IDENTITY  # back to the real start, facing the trap
	await reset_car()
	while car.wheels[2].surface != "gravel" and car.global_position.z > -700:
		if kmh() < 150.0:
			Input.action_press("throttle")
		else:
			Input.action_release("throttle")
		await physics_frame
	Input.action_release("throttle")
	var v0 := kmh()
	await ticks(240)
	var gravel_g := (v0 - kmh()) / 3.6 / 9.81
	print("   entered gravel at %.0f km/h, 1 s later %.0f km/h (%.2f g average)" % [v0, kmh(), gravel_g])
	check(gravel_g > 0.6, "gravel slows the car hard (over 0.6 g)")

	print("8) Flat out into the wall")
	car._start_transform = Transform3D(Basis.IDENTITY, Vector3(250, 0, 0))  # lane without gravel
	await reset_car()
	Input.action_press("throttle")
	var hit_speed := 0.0
	while car.time_since_impact > 0.05 or car.impact_kmh < 10.0:
		hit_speed = maxf(hit_speed, kmh())
		await physics_frame
	Input.action_release("throttle")
	print("   hit at %.0f km/h -> IMPACT %.0f km/h, ~%.0f g, speed after %.0f km/h, shake %.2f" % [
		hit_speed, car.impact_kmh, car.impact_g, kmh(), car.shake])
	check(car.impact_kmh > 0.5 * hit_speed, "the crash is detected")

	print("RESULT: %s" % ("PASS" if errors == 0 else "FAIL (%d)" % errors))
	quit(errors)
