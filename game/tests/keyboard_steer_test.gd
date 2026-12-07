extends SceneTree
## Keyboard vs gamepad steering at speed, using real key and stick events on the test pad.
## Keys lose steering above 100 km/h (a held key would wash the front out at 300 km/h);
## the gamepad stick keeps its full range.
##
## Run from game/:  godot --headless --path . --fixed-fps 240 --script res://tests/keyboard_steer_test.gd
## Optional: -- 0.5   tries a different keyboard_steer_at_300.
## Exit code = number of failures (0 = all passed).

var car
var errors := 0


func _initialize() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	car = main.get_node("Car")
	car.transform = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		car.keyboard_steer_at_300 = float(args[0])
		print("keyboard_steer_at_300 = ", args[0])
	root.add_child(main)
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	print(("  PASS  " if ok else "  FAIL  ") + what)
	if not ok:
		errors += 1


func key(code: Key, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	ev.keycode = code
	ev.pressed = pressed
	Input.parse_input_event(ev)


func stick(value: float) -> void:
	var ev := InputEventJoypadMotion.new()
	ev.axis = JOY_AXIS_LEFT_X
	ev.axis_value = value
	Input.parse_input_event(ev)


func ticks(n: int) -> void:
	for i in n:
		await physics_frame


func speed_up(kmh: float) -> void:
	Input.action_press("throttle")
	while car.get_speed_kmh() < kmh:
		await physics_frame
	Input.action_release("throttle")


func reset() -> void:
	key(KEY_D, false)
	key(KEY_S, false)
	stick(0.0)
	Input.action_press("reset_car")
	await ticks(2)
	Input.action_release("reset_car")
	await ticks(240)


func _run() -> void:
	await ticks(240)
	print("1) Keyboard D at 60 km/h")
	await speed_up(60.0)
	key(KEY_D, true)
	await ticks(120)
	print("   steer %.2f" % car.steer_input)
	check(car.steer_input > 0.95, "full steering at low speed")
	await reset()

	print("2) Keyboard D at 300 km/h, no brake")
	await speed_up(300.0)
	Input.action_press("throttle")
	key(KEY_D, true)
	var slip := 0.0
	var lat := 0.0
	for i in 240 * 2:
		await physics_frame
		slip = maxf(slip, absf(car.slip_angle_deg))
		lat = maxf(lat, absf(car.linear_velocity.length() * car.angular_velocity.y) / 9.81)
	Input.action_release("throttle")
	print("   steer %.2f at %.0f km/h, max slip %.1f deg, cornering %.1f g" % [car.steer_input, car.get_speed_kmh(), slip, lat])
	check(car.steer_input < 0.45 and slip < 5.0, "reduced steering, corners without spinning")
	await reset()

	print("3) Keyboard D at 300 km/h, then S (brake)")
	await speed_up(300.0)
	Input.action_press("throttle")
	key(KEY_D, true)
	await ticks(120)
	Input.action_release("throttle")
	key(KEY_S, true)
	slip = 0.0
	for i in 240 * 2:
		await physics_frame
		slip = maxf(slip, absf(car.slip_angle_deg))
	print("   max slip %.1f deg" % slip)
	check(slip > 15.0, "the rear snaps (slip over 15 deg)")
	await reset()

	print("4) Gamepad stick full right at 300 km/h")
	await speed_up(300.0)
	stick(1.0)
	# At 300 km/h the steering moves at half speed (steer_speed_at_300), so full lock takes
	# about 0.67 s: give it 1 s.
	await ticks(240)
	print("   steer %.2f" % car.steer_input)
	check(car.steer_input > 0.95, "the stick keeps its full range")
	await reset()

	print("RESULT: %s" % ("PASS" if errors == 0 else "FAIL (%d)" % errors))
	quit(errors)
