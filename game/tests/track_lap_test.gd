extends SceneTree
## Test lap of the Miami track: a simple robot driver (follows the centreline, careful corner
## speeds) drives one lap and reports what the car does in 7 zones: speeds, slip, lock-ups,
## how wide it runs, kerb and airborne time. It measures; it doesn't pass or fail.
##
## Run from game/:  godot --headless --path . --fixed-fps 240 --script res://tests/track_lap_test.gd
## Screenshots (in a window, not headless):
##                  godot --path . --fixed-fps 60 --script res://tests/track_lap_test.gd -- <folder>
## Known: the robot plans braking a little too hard for low speed and runs into the T9 gravel;
## it gets put back on track ("recovery").

const LAYOUT := "res://tracks/miami/miami_layout.json"
const A_LAT := 18.0      # m/s² the robot dares in corners (a careful driver)
const A_BRAKE := 18.0    # m/s² braking it plans with

var car
var builder
var info := {}
var shot_dir := ""
var zones := []          # [name, from s, to s, screenshot s]
var stats := {}
var speed_plan := PackedFloat32Array()   # allowed speed (m/s) every 2 m


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		shot_dir = args[0]
	info = JSON.parse_string(FileAccess.get_file_as_string(LAYOUT))
	var main: Node = load("res://main_miami.tscn").instantiate()
	car = main.get_node("Car")
	root.add_child(main)
	_run.call_deferred()


func a(name: String) -> float:
	return float(info.anchors[name])


func _run() -> void:
	await process_frame
	builder = root.get_node("MainMiami/MiamiGreybox/TrackBuilder")
	var L: float = builder.get_length()
	zones = [
		["1 Bridge, then brake for T2", info.crest_s - 150, a("T2") + 40, a("T2") - 20],
		["2 T1", a("T1") - 150, a("T1") + 60, a("T1") - 10],
		["3 T7 off-camber", a("T7") - 40, a("T7") + 120, a("T7") + 30],
		["4 Esses T3-T6", a("T3") - 30, a("T6") + 30, a("T4") + 10],
		["5 Braking into the T9 hairpin", a("T9a") - 260, a("T9a"), a("T9a") - 90],
		["6 Chicane T10-T11", a("T10a") - 20, a("T11b") + 20, a("T10b") + 5],
		["7 Double-apex stadium turn T12-T13", a("T12") - 60, a("T13") + 60, a("T12") + 40],
	]
	for z in zones:
		stats[z[0]] = {"entry_kmh": -1.0, "min_kmh": 999.0, "max_slip": 0.0, "lock": 0,
			"max_offset": 0.0, "min_load": 99.0, "kerb_ticks": 0, "air_ticks": 0,
			"max_lat_g": 0.0, "shot": false}
	_build_speed_plan(L)
	await _ticks(240)
	var static_load := 0.0
	for w in car.wheels:
		static_load += w.load
	var last_s: float = builder.offset_of(car.global_position)
	var travelled := 0.0
	var t := 0
	var stuck := 0
	while travelled < L + 30.0 and t < 240 * 240:
		var s: float = builder.offset_of(car.global_position)
		var ds := s - last_s
		if ds < -L * 0.5:
			ds += L
		elif ds > L * 0.5:
			ds -= L
		travelled += ds
		last_s = s
		_drive(s, L)
		await physics_frame
		t += 1
		_record(s, static_load)
		# Recovery: stuck or spun -> put the car back on the track a little further on.
		stuck = stuck + 1 if car.get_speed_kmh() < 8.0 else 0
		var heading_err := _heading_error(s)
		if stuck > 240 * 3 or absf(heading_err) > 2.0:
			print("   ! recovery at %.0f m (heading error %.1f rad)" % [s, heading_err])
			_note_spin(s)
			car._start_transform = builder.transform_at(s + 25.0)
			car._start_transform.origin.y += 0.3
			Input.action_press("reset_car")
			await _ticks(2)
			Input.action_release("reset_car")
			stuck = 0
			last_s = s + 25.0
			travelled += 25.0
	print("LAP: %.1f s for %.0f m" % [t / 240.0, travelled])
	for z in zones:
		var st: Dictionary = stats[z[0]]
		print("%s\n   entry %.0f km/h, slowest %.0f km/h, max slip %.1f deg, lock-up ticks %d, widest %.1f m from centre, lowest load %.0f %%, kerb ticks %d, airborne ticks %d, max lateral %.1f g%s" % [
			z[0], st.entry_kmh, st.min_kmh, st.max_slip, st.lock, st.max_offset, st.min_load * 100.0,
			st.kerb_ticks, st.air_ticks, st.max_lat_g, "  SPUN/STUCK" if st.get("spun", false) else ""])
	quit()


func _build_speed_plan(L: float) -> void:
	var n := int(L / 2.0) + 1
	var corner := PackedFloat32Array()
	corner.resize(n)
	for i in n:
		var f: Dictionary = builder._frame(fposmod(i * 2.0, L))
		var r := 1.0 / maxf(absf(f.curvature), 1e-4)
		corner[i] = minf(sqrt(A_LAT * r), 95.0)   # v = sqrt(a · r)
	speed_plan.resize(n)
	# Allowed speed = the slowest of (corner ahead + room to brake for it): v² = c² + 2·a·d.
	for i in n:
		var v := 95.0
		for d in range(0, 160):   # look 320 m ahead
			var c := corner[(i + d) % n]
			v = minf(v, sqrt(c * c + 2.0 * A_BRAKE * d * 2.0))
		speed_plan[i] = v


func _drive(s: float, L: float) -> void:
	# Steering: "pure pursuit", aim at a point on the centreline further ahead at speed.
	var v: float = car.linear_velocity.length()
	var look := clampf(v * 0.45, 8.0, 35.0)
	var target: Vector3 = builder.transform_at(s + look).origin
	var local: Vector3 = car.global_transform.affine_inverse() * target
	var steer := clampf(atan2(local.x, -local.z) * 2.2, -1.0, 1.0)
	# Inputs are pressed again every tick: a window that loses focus drops held keys.
	Input.action_release("steer_left")
	Input.action_release("steer_right")
	if steer > 0.0:
		Input.action_press("steer_right", steer)
	elif steer < 0.0:
		Input.action_press("steer_left", -steer)
	var want: float = speed_plan[int(fposmod(s, L) / 2.0) % speed_plan.size()]
	var err := want - v
	Input.action_release("throttle")
	Input.action_release("brake")
	if err > 0.5:
		Input.action_press("throttle", clampf(err / 4.0, 0.3, 1.0))
	elif err < -1.0:
		Input.action_press("brake", clampf(-err / 6.0, 0.2, 1.0))


func _heading_error(s: float) -> float:
	var fwd: Vector3 = -builder.transform_at(s).basis.z
	var car_fwd: Vector3 = -car.global_transform.basis.z
	return fwd.slide(Vector3.UP).signed_angle_to(car_fwd.slide(Vector3.UP), Vector3.UP)


func _note_spin(s: float) -> void:
	for z in zones:
		if s >= z[1] - 50 and s <= z[2] + 50:
			stats[z[0]]["spun"] = true


func _record(s: float, static_load: float) -> void:
	for z in zones:
		if s < z[1] or s > z[2]:
			continue
		var st: Dictionary = stats[z[0]]
		var kmh: float = car.get_speed_kmh()
		if st.entry_kmh < 0.0:
			st.entry_kmh = kmh
		st.min_kmh = minf(st.min_kmh, kmh)
		st.max_slip = maxf(st.max_slip, absf(car.slip_angle_deg))
		var total := 0.0
		for w in car.wheels:
			total += w.load
			if w.state == "lock":
				st.lock += 1
			if w.surface == "kerb":
				st.kerb_ticks += 1
			if not w.in_contact:
				st.air_ticks += 1
		st.min_load = minf(st.min_load, total / static_load)
		var centre: Vector3 = builder.transform_at(s).origin
		st.max_offset = maxf(st.max_offset, (car.global_position - centre).slide(Vector3.UP).length())
		st.max_lat_g = maxf(st.max_lat_g, absf(car.linear_velocity.length() * car.angular_velocity.y) / 9.81)
		if shot_dir != "" and not st.shot and s >= z[3]:
			st.shot = true
			_shot(z[0])


func _shot(zone: String) -> void:
	# The last drawn frame (don't wait for frame_post_draw: it never comes if the window is hidden).
	var file := "%s/check_%s.png" % [shot_dir, zone.substr(0, 1)]
	root.get_viewport().get_texture().get_image().save_png(file)
	print("   screenshot %s at %.0f km/h" % [file.get_file(), car.get_speed_kmh()])


func _ticks(n: int) -> void:
	for i in n:
		await physics_frame
