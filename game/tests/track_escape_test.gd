extends SceneTree
## Crash test for the Miami track: fires the car at the barriers at 250 km/h, angled 35°
## off the track, in 9 places. Passes if it never reaches the grass and never gets further
## from the centreline than the barrier (34 m).
##
## Run from game/:  godot --headless --path . --fixed-fps 240 --script res://tests/track_escape_test.gd
## Exit code = number of failures (0 = all passed).

const LAYOUT := "res://tracks/miami/miami_layout.json"   # corner positions, written by the track generator

var car
var builder
var info := {}
var errors := 0


func _initialize() -> void:
	info = JSON.parse_string(FileAccess.get_file_as_string(LAYOUT))
	var main: Node = load("res://main_miami.tscn").instantiate()
	car = main.get_node("Car")
	root.add_child(main)
	_run.call_deferred()


func _run() -> void:
	await process_frame   # let the TrackBuilder build the track first
	builder = root.get_node("MainMiami/MiamiGreybox/TrackBuilder")
	var a: Dictionary = info.anchors
	# [label, metres along the lap, side: -1 = fire to the left, +1 = to the right]
	var tests := [
		["main straight, right side", 200.0, 1.0],
		["T1 outside (gravel)", float(a.T1), -1.0],
		["T2 outside, after the bridge", float(a.T2), -1.0],
		["T7 outside (off-camber)", float(a.T7), -1.0],
		["T9 hairpin outside (gravel)", float(a.T9a), 1.0],
		["T9 hairpin inside, towards the return leg", float(a.T9b) + 30.0, -1.0],
		["T10 chicane, across the raised kerbs", float(a.T10b), 1.0],
		["T12 stadium outside (gravel)", float(a.T12), 1.0],
		["T15 Art Deco street wall", float(a.T15) - 40.0, -1.0],
	]
	for t in tests:
		await _fire(t[0], t[1], t[2])
	print("RESULT: %s" % ("PASS" if errors == 0 else "FAIL (%d)" % errors))
	quit(errors)


func _fire(label: String, s: float, side: float) -> void:
	# Put the car on the centreline at s, turned 35° towards one side, then launch it.
	var xf: Transform3D = builder.transform_at(s)
	xf.origin += Vector3.UP * 0.4
	xf.basis = xf.basis.rotated(Vector3.UP, -side * deg_to_rad(35.0))
	car._start_transform = xf
	Input.action_press("reset_car")
	await physics_frame
	await physics_frame
	Input.action_release("reset_car")
	await physics_frame
	car.linear_velocity = -xf.basis.z * (250.0 / 3.6)
	var max_out := 0.0
	var grass := false
	var max_impact := 0.0
	for i in 240 * 3:
		await physics_frame
		var here: float = builder.offset_of(car.global_position)
		var centre: Vector3 = builder.transform_at(here).origin
		max_out = maxf(max_out, (car.global_position - centre).slide(Vector3.UP).length())
		for w in car.wheels:
			grass = grass or (w.in_contact and w.surface == "grass")
		max_impact = maxf(max_impact, car.impact_kmh)
	var ok := not grass and max_out < 34.0
	print("%s %-44s furthest %.1f m from centre, impact %.0f km/h, reached grass: %s" % [
		"  PASS" if ok else "  FAIL", label, max_out, max_impact, grass])
	if not ok:
		errors += 1
