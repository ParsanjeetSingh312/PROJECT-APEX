class_name Car
extends RigidBody3D
## The racing car. The player drives it now; later the AI drives the very same scene.
##
## Phase 1 (P1.1): a greybox. One box-shaped collision shape with the real car's
## size and mass, so Jolt physics can drop it, settle it and (in P1.3) push it.
## The shapes you SEE (under "Visual") are separate from the shape physics USES
## ("BodyShape"): physics only needs a simple box, which is much faster to compute.
##
## Numbers come from docs/features/car-handling/design.md. In Phase 2 they move into
## a CarSpec resource; for now they are set on the node in car.tscn.


func _ready() -> void:
	# Runs once, when the car enters the scene tree.
	print("Car ready: mass %.0f kg, centre of mass %s m" % [mass, center_of_mass])


func get_speed_kmh() -> float:
	# linear_velocity is in metres per second; × 3.6 converts to km/h.
	return linear_velocity.length() * 3.6
