class_name SkidMarks
extends MultiMeshInstance3D
## Black rubber marks left on the road by skidding tyres.
##
## A MultiMesh draws thousands of copies of one mesh (here a flat strip) in ONE draw
## call, which is far cheaper than thousands of separate nodes. We use it as a ring
## buffer: when all strips are used, the oldest one is moved to the newest spot.
##
## top_level = true makes this node ignore the car's movement, so the marks stay on the
## road (world space) instead of following the car.

## Most strips kept on the road at once.
@export var max_marks := 4000
## A new strip is laid every this many metres a tyre slides.
@export var segment_length := 0.35

var _next := 0
var _last_point: Array[Vector3] = []   # where each wheel's current mark line ended
var _has_last: Array[bool] = []


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	var strip := PlaneMesh.new()  # flat 1 × 1 m square lying on the ground (XZ)
	strip.size = Vector2.ONE
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true  # per-strip darkness comes from its colour
	material.cull_mode = BaseMaterial3D.CULL_DISABLED  # visible from either side
	strip.material = material
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = strip
	multimesh.instance_count = max_marks
	multimesh.visible_instance_count = 0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Called every physics tick for each wheel. Lays strips while `intensity` is high
## enough, and starts a fresh line when the tyre grips again.
func update_wheel(index: int, point: Vector3, width: float, intensity: float) -> void:
	while _last_point.size() <= index:
		_last_point.append(Vector3.ZERO)
		_has_last.append(false)
	if intensity < 0.15:
		_has_last[index] = false
		return
	if not _has_last[index]:
		_last_point[index] = point
		_has_last[index] = true
		return
	var from := _last_point[index]
	var length := from.distance_to(point)
	if length < segment_length:
		return
	if length > 3.0:  # jumped (e.g. after a reset): start a new line
		_last_point[index] = point
		return
	_add_strip(from, point, width, intensity)
	_last_point[index] = point


func _add_strip(from: Vector3, to: Vector3, width: float, intensity: float) -> void:
	# Stretch the 1 × 1 square to (tyre width × segment length), pointing from → to,
	# lifted 1 cm so it doesn't flicker against the ground.
	var along := (to - from).normalized()
	# UP × along (not along × UP): the other order mirrors the strip so it faces DOWN,
	# and Godot doesn't draw the back of a surface.
	var side := Vector3.UP.cross(along).normalized()
	var basis := Basis(side * width, Vector3.UP, along * from.distance_to(to))
	var centre := (from + to) * 0.5 + Vector3.UP * 0.01
	multimesh.set_instance_transform(_next, Transform3D(basis, centre))
	multimesh.set_instance_color(_next, Color(0.02, 0.02, 0.02, 0.35 + 0.45 * intensity))
	_next = (_next + 1) % max_marks
	multimesh.visible_instance_count = mini(multimesh.visible_instance_count + 1, max_marks)


func clear() -> void:
	multimesh.visible_instance_count = 0
	_next = 0
	for i in _has_last.size():
		_has_last[i] = false
