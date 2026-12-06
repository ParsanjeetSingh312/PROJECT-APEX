extends CanvasLayer
## Top-left debug readout: speed, inputs, jolt, downforce, each tyre, slip, FPS.
##
## A CanvasLayer draws 2D on top of the 3D world, so the text never hides behind
## the car. This is a developer tool, not the real HUD (that's Phase 8).

@export var car: Car

@onready var _label: Label = %Readout


func _process(_delta: float) -> void:
	if car == null:
		_label.text = "No car assigned"
		return
	var gear := "R" if car.forward_speed < -0.5 else "D"
	_label.text = "\n".join([
		"SPEED   %3d km/h   %s" % [roundi(car.get_speed_kmh()), gear],
		"THROTTLE %s" % _bar(car.throttle_input),
		"BRAKE    %s" % _bar(car.brake_input),
		"STEER   %+.2f" % car.steer_input,
		"G-FORCE %+.1f g  (- = braking)" % car.longitudinal_g,
		"SHAKE    %s" % _bar(car.shake),
		"DOWNFORCE %5d N  (%d%% front)" % [roundi(car.downforce), roundi(car.aero_front_share * 100.0)],
		"TYRES  FL %s   FR %s" % [_tyre(car.wheels[0]), _tyre(car.wheels[1])],
		"       RL %s   RR %s" % [_tyre(car.wheels[2]), _tyre(car.wheels[3])],
		"SLIP    %+5.1f deg %s" % [car.slip_angle_deg, "SKID!" if absf(car.slip_angle_deg) > 8.0 else ""],
		_impact_line(),
		"FPS %d   PHYSICS %d Hz" % [Engine.get_frames_per_second(), Engine.physics_ticks_per_second],
		"R / View button = reset",
	])


func _bar(value: float) -> String:
	# Turns 0..1 into a 10-character bar, e.g. 0.6 -> "[||||||....]"
	var filled := roundi(value * 10.0)
	return "[" + "|".repeat(filled) + ".".repeat(10 - filled) + "]"


func _tyre(wheel: Wheel) -> String:
	# e.g. " 84% GRIP": share of that tyre's grip in use, and what it's doing.
	return "%3d%% %-5s" % [mini(roundi(wheel.grip_used * 100.0), 999), wheel.state.to_upper()]


func _impact_line() -> String:
	# Shows the last crash for 4 seconds: speed lost and the estimated peak g-force.
	if car.time_since_impact > 4.0:
		return "IMPACT  -"
	return "IMPACT  %d km/h  ~%d g" % [roundi(car.impact_kmh), roundi(car.impact_g)]
