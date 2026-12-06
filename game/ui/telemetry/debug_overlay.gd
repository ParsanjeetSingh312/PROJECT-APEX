extends CanvasLayer
## Top-left debug readout: speed, inputs, FPS and physics rate.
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
		"FPS %d   PHYSICS %d Hz" % [Engine.get_frames_per_second(), Engine.physics_ticks_per_second],
		"R / View button = reset",
	])


func _bar(value: float) -> String:
	# Turns 0..1 into a 10-character bar, e.g. 0.6 -> "[||||||....]"
	var filled := roundi(value * 10.0)
	return "[" + "|".repeat(filled) + ".".repeat(10 - filled) + "]"
