@tool
class_name TrackBuilder
extends Node3D
## Builds a race track along a Path3D: road, kerbs, run-off, gravel, barriers, catch fence,
## grass banks.
##
## The Path3D's curve is the track's CENTRELINE. Edit it in the editor and the track
## rebuilds itself:
##   - drag a point to move a corner,
##   - a point's height (Y) lifts the road (bridges, dips),
##   - a point's TILT banks the road (positive tilt leans the road to the right).
##
## How it works: we walk along the centreline in small steps. At each step we know where we
## are (position), which way is forward, right and up (a "frame"). From the frame we place
## the edge points of each layer: road, kerb, run-off, barrier, grass bank. Joining the
## points of one step to the next gives long strips of triangles: a procedural mesh.
## Keep this node and the Path3D at the same position (the scene origin).

## The centreline to build along.
@export var path: Path3D
## Rebuild the track now (it also rebuilds by itself when the curve changes).
@export_tool_button("Rebuild track", "Reload") var rebuild_action := build

@export_group("Widths (m)")
@export var road_width := 14.0
## White line painted along each road edge.
@export var edge_line_width := 0.3
@export var kerb_width := 1.5
@export var runoff_width := 10.0
@export var gravel_width := 22.0
## Grass slope behind the barrier, down to the ground (bridges become embankments).
@export var bank_width := 20.0
## Height of the flat ground around the track.
@export var ground_height := -0.1

@export_group("Barriers (m)")
## Concrete walls (in wall_ranges) stand this far from the kerb.
@export var wall_gap := 4.0
@export var wall_height := 1.0
@export var wall_thickness := 0.6
## Everywhere else a steel guardrail stands at the outer edge of the run-off or gravel.
@export var rail_height := 1.0
@export var rail_thickness := 0.3
## See-through catch fence on top of every wall and guardrail, up to this height.
@export var fence_top := 4.5
## Metres between fence posts.
@export var post_spacing := 4.0

@export_group("Kerbs")
## Corners tighter than this radius (m) get kerbs on both sides.
@export var kerb_radius := 250.0
## Kerbs start this many metres before the corner and end this many metres after it.
@export var kerb_extend := 15.0
## Raised kerbs (in raised_kerb_ranges) climb this high (m) across their width.
@export var raised_kerb_height := 0.05
## Length of each orange / white stripe (m).
@export var stripe_length := 2.0

@export_group("Sections (metres along the lap)")
## Each Vector2 is (start, end) in metres from the start line.
@export var wall_ranges: Array[Vector2] = []
@export var gravel_left: Array[Vector2] = []
@export var gravel_right: Array[Vector2] = []
@export var raised_kerb_ranges: Array[Vector2] = []
## A road bridge crossing over the track at each of these distances.
@export var overpasses: Array[float] = []
@export var overpass_clearance := 5.5

@export_group("Detail")
## Metres between cross-sections (smaller = smoother, more triangles).
@export var step := 1.0
## The track is cut into pieces this long (m), so Godot only draws the pieces in view.
@export var chunk_length := 250.0

const COLOURS := {
	"asphalt": Color(0.17, 0.17, 0.18),
	"line": Color(0.92, 0.92, 0.9),
	"kerb_orange": Color(0.93, 0.42, 0.1),
	"kerb_white": Color(0.93, 0.93, 0.9),
	"runoff": Color(0.05, 0.6, 0.6),
	"gravel": Color(0.66, 0.58, 0.45),
	"grass": Color(0.33, 0.47, 0.26),
	"wall": Color(0.68, 0.68, 0.66),
	"rail": Color(0.55, 0.58, 0.62),
	"fence": Color(0.8, 0.83, 0.85, 0.22),   # mostly see-through
	"post": Color(0.35, 0.37, 0.4),
}

var _curve: Curve3D
var _length := 0.0
var _tools := {}        # "surface:chunk" -> SurfaceTool
var _posts: Array[Transform3D] = []
var _generated: Node3D
var _rebuild_queued := false


func _ready() -> void:
	if path and path.curve and Engine.is_editor_hint():
		path.curve.changed.connect(_queue_rebuild)
	build()


func _queue_rebuild() -> void:
	# Dragging a point fires "changed" many times a second: wait until the mouse rests.
	if _rebuild_queued:
		return
	_rebuild_queued = true
	await get_tree().create_timer(0.4).timeout
	_rebuild_queued = false
	build()


## Length of one lap in metres.
func get_length() -> float:
	return _length


## Where a car should sit `offset` metres along the lap, facing forward (-Z = forward).
func transform_at(offset: float) -> Transform3D:
	var f := _frame(fposmod(offset, _length))
	return path.global_transform * Transform3D(Basis(f.right, f.up, -f.forward), f.pos)


## Metres along the lap of the centreline point closest to a world position.
func offset_of(world_position: Vector3) -> float:
	return _curve.get_closest_offset(path.to_local(world_position))


func build() -> void:
	if not path or not path.curve or path.curve.point_count < 3:
		return
	if _generated:
		_generated.free()
	_generated = Node3D.new()
	_generated.name = "Generated"
	add_child(_generated)  # no owner: it is rebuilt every time, never saved in the scene
	_tools.clear()
	_posts.clear()
	_curve = path.curve
	_length = _curve.get_baked_length()

	# 1) Walk the centreline and remember a frame at every step.
	var offsets := PackedFloat32Array()
	var s := 0.0
	while s < _length:
		offsets.append(s)
		s += step
	offsets.append(_length)  # closes the loop: same point as 0
	var frames: Array[Dictionary] = []
	for o in offsets:
		frames.append(_frame(fposmod(o, _length)))
	var kerbs := _kerb_mask(offsets, frames)
	var limits := _side_limits(offsets, frames)

	# 2) Cross-sections: the edge points of every layer, on both sides.
	var sections: Array[Dictionary] = []
	for i in offsets.size():
		sections.append(_cross_section(offsets[i], frames[i], kerbs[i], limits[i]))

	# 3) Join each cross-section to the next with triangles.
	for i in offsets.size() - 1:
		_join(sections[i], sections[i + 1], offsets[i])
	_add_start_line()
	for o in overpasses:
		_add_overpass(o)
	_commit()
	_add_posts()


## Position and direction of the centreline at `s` metres.
func _frame(s: float) -> Dictionary:
	var pos := _curve.sample_baked(s, true)
	var ahead := _curve.sample_baked(fposmod(s + 0.5, _length), true)
	var behind := _curve.sample_baked(fposmod(s - 0.5, _length), true)
	var forward := (ahead - behind).normalized()
	var tilted_up := _curve.sample_baked_up_vector(s, true)
	var right := forward.cross(tilted_up).normalized()
	var up := right.cross(forward).normalized()
	# Same, but ignoring banking: run-off, barriers and grass stay level.
	var flat_right := forward.cross(Vector3.UP).normalized()
	# Signed curvature (1 / radius): + = left turn, - = right turn.
	var f_before := (_curve.sample_baked(fposmod(s - 1.0, _length), true) - _curve.sample_baked(fposmod(s - 3.0, _length), true)).normalized()
	var f_after := (_curve.sample_baked(fposmod(s + 3.0, _length), true) - _curve.sample_baked(fposmod(s + 1.0, _length), true)).normalized()
	var curvature := f_before.cross(f_after).y / 4.0
	return {"pos": pos, "forward": forward, "right": right, "up": up,
		"flat_right": flat_right, "curvature": curvature}


## True where a kerb goes: corners tighter than kerb_radius, stretched by kerb_extend.
func _kerb_mask(offsets: PackedFloat32Array, frames: Array[Dictionary]) -> Array[bool]:
	var n := offsets.size()
	var corner: Array[bool] = []
	for f in frames:
		corner.append(absf(f.curvature) > 1.0 / kerb_radius)
	var out: Array[bool] = []
	out.resize(n)
	# Distance to the nearest corner point, looking back and looking ahead.
	var last := -INF
	for i in n:
		if corner[i]:
			last = offsets[i]
		out[i] = offsets[i] - last <= kerb_extend
	last = INF
	for i in range(n - 1, -1, -1):
		if corner[i]:
			last = offsets[i]
		out[i] = out[i] or last - offsets[i] <= kerb_extend
	return out


## How far (m) each side may reach before it meets another part of the track (or folds
## over itself on the inside of a tight corner). Returns Vector2(left, right).
func _side_limits(offsets: PackedFloat32Array, frames: Array[Dictionary]) -> Array[Vector2]:
	const CELL := 30.0
	const REACH := 90.0
	var grid := {}
	var stride := maxi(1, int(4.0 / step))
	for i in range(0, offsets.size(), stride):
		var p: Vector3 = frames[i].pos
		var key := Vector2i(floori(p.x / CELL), floori(p.z / CELL))
		if not grid.has(key):
			grid[key] = []
		grid[key].append(i)
	var out: Array[Vector2] = []
	for i in offsets.size():
		var f: Dictionary = frames[i]
		var limit := Vector2(INF, INF)
		var p: Vector3 = f.pos
		var c := Vector2i(floori(p.x / CELL), floori(p.z / CELL))
		var r := ceili(REACH / CELL)
		for gx in range(c.x - r, c.x + r + 1):
			for gz in range(c.y - r, c.y + r + 1):
				for j in grid.get(Vector2i(gx, gz), []):
					var gap := absf(offsets[j] - offsets[i])
					if minf(gap, _length - gap) < 120.0:
						continue  # the same stretch of road
					var d: Vector3 = frames[j].pos - p
					d.y = 0.0
					var dist := d.length()
					if dist > REACH * 2.0:
						continue
					var lateral := d.dot(f.flat_right)
					if absf(lateral) < 0.5 * dist:
						continue  # mostly ahead or behind, not beside us
					# Each stretch claims half the gap, minus a metre so the two fences
					# don't sit on top of each other.
					var share := dist * 0.5 - 1.0
					if lateral > 0.0:
						limit.y = minf(limit.y, share)
					else:
						limit.x = minf(limit.x, share)
		# Inside of a corner: never reach past the corner's centre.
		var k: float = f.curvature
		if absf(k) > 0.0001:
			var inside := 0.9 / absf(k)
			if k > 0.0:
				limit.x = minf(limit.x, inside)
			else:
				limit.y = minf(limit.y, inside)
		out.append(limit)
	return out


## Edge points of every layer at one step. Each side has three ground layers
## ([kind, inner, outer]: kerb, run-off or gravel, grass) and one barrier.
func _cross_section(s: float, f: Dictionary, kerb: bool, limits: Vector2) -> Dictionary:
	var half := road_width * 0.5
	var section := {"s": s, "f": f, "sides": [[], []], "barriers": [{}, {}]}
	var wall := _in_ranges(s, wall_ranges)
	var raised := _in_ranges(s, raised_kerb_ranges)
	for side_index in 2:
		var side := -1.0 if side_index == 0 else 1.0
		var limit := limits.x if side_index == 0 else limits.y
		var layers: Array = section.sides[side_index]
		var right: Vector3 = f.right * side
		var flat: Vector3 = f.flat_right * side
		var edge: Vector3 = f.pos + right * half
		var reach := half
		# Kerb (banked with the road).
		var kw := minf(kerb_width if kerb else 0.0, maxf(limit - reach, 0.0))
		var kerb_out: Vector3 = edge + right * kw
		if raised and kw > 0.0:
			kerb_out += f.up * raised_kerb_height
		layers.append(["kerb", edge, kerb_out])
		reach += kw
		# Run-off (or gravel, or the narrow strip in front of a concrete wall).
		var kind := "runoff"
		var width := wall_gap if wall else runoff_width
		if not wall and _in_ranges(s, gravel_left if side < 0.0 else gravel_right):
			kind = "gravel"
			width = gravel_width
		width = minf(width, maxf(limit - reach, 0.0))
		var foot := kerb_out + flat * width
		layers.append([kind, kerb_out, foot])
		reach += width
		# The barrier stands at the outer edge of the run-off.
		var thick := wall_thickness if wall else rail_thickness
		section.barriers[side_index] = {"foot": foot, "wall": wall, "flat": flat}
		# Grass bank behind the barrier, sloping down (or up) to the ground. It must stop at the
		# limit too: inside a hairpin it would otherwise reach across onto the road beyond.
		var back := foot + flat * thick
		var bw := minf(bank_width, maxf(limit - reach - thick, 0.0))
		var bank_out := back + flat * bw
		if bw > 0.5:
			bank_out.y = ground_height
		layers.append(["grass", back, bank_out])
	return section


## Triangles between two neighbouring cross-sections.
func _join(a: Dictionary, b: Dictionary, s: float) -> void:
	var chunk := int(s / chunk_length)
	var half := road_width * 0.5
	var inset := half - edge_line_width
	# The road: white edge line, asphalt, white edge line.
	var fa: Dictionary = a.f
	var fb: Dictionary = b.f
	var cuts := [-half, -inset, inset, half]
	var road_colours := [COLOURS.line, COLOURS.asphalt, COLOURS.line]
	for c in 3:
		_quad("asphalt", chunk,
				fa.pos + fa.right * cuts[c], fa.pos + fa.right * cuts[c + 1],
				fb.pos + fb.right * cuts[c], fb.pos + fb.right * cuts[c + 1],
				road_colours[c], fa.up)
	var stripe := COLOURS.kerb_orange if int(s / stripe_length) % 2 == 0 else COLOURS.kerb_white
	var new_post := int(s / post_spacing) != int(b.s / post_spacing)
	for side_index in 2:
		var la: Array = a.sides[side_index]
		var lb: Array = b.sides[side_index]
		for l in la.size():
			var kind: String = la[l][0]
			var p0: Vector3 = la[l][1]
			var p1: Vector3 = la[l][2]
			var q0: Vector3 = lb[l][1]
			var q1: Vector3 = lb[l][2]
			if p0.distance_to(p1) < 0.01 and q0.distance_to(q1) < 0.01:
				continue  # this layer has no width here
			if kind == "kerb":
				_quad("kerb", chunk, p0, p1, q0, q1, stripe, fa.up)
			else:
				# Where run-off meets gravel, the step takes the colour of the first one.
				_quad(kind, chunk, p0, p1, q0, q1, COLOURS[kind], Vector3.UP)
		_barrier(a.barriers[side_index], b.barriers[side_index], chunk, new_post)


## A wall or guardrail from one step to the next, with the catch fence on top. It always
## joins the two steps, even where a wall turns into a guardrail, so there is never a gap
## a car could slip through.
func _barrier(a: Dictionary, b: Dictionary, chunk: int, new_post: bool) -> void:
	var height := wall_height if a.wall else rail_height
	var thick := wall_thickness if a.wall else rail_thickness
	var surface := "wall" if a.wall else "rail"
	var colour: Color = COLOURS.wall if a.wall else COLOURS.rail
	var p: Vector3 = a.foot
	var q: Vector3 = b.foot
	var pb: Vector3 = p + a.flat * thick
	var qb: Vector3 = q + b.flat * thick
	var up := Vector3.UP * height
	var towards_track: Vector3 = -a.flat
	_quad(surface, chunk, p, p + up, q, q + up, colour, towards_track)        # front
	_quad(surface, chunk, p + up, pb + up, q + up, qb + up, colour, Vector3.UP)  # top
	_quad(surface, chunk, pb + up, pb, qb + up, qb, colour, -towards_track)  # back
	# Catch fence: from the top of the barrier up to fence_top, above the barrier's middle.
	var mid_p: Vector3 = p + a.flat * thick * 0.5
	var mid_q: Vector3 = q + b.flat * thick * 0.5
	var top := Vector3.UP * fence_top
	_quad("fence", chunk, mid_p + up, mid_p + top, mid_q + up, mid_q + top, COLOURS.fence, towards_track)
	if new_post:
		var forward := (q - p).slide(Vector3.UP).normalized()
		if forward.length_squared() > 0.5:
			var basis := Basis(forward.cross(Vector3.UP), Vector3.UP, -forward)
			_posts.append(Transform3D(basis, mid_q + Vector3.UP * fence_top * 0.5))


func _quad(surface: String, chunk: int, a0: Vector3, b0: Vector3, a1: Vector3, b1: Vector3,
		colour: Color, facing: Vector3) -> void:
	_tri(surface, chunk, a0, b0, b1, colour, facing)
	_tri(surface, chunk, a0, b1, a1, colour, facing)


## One triangle, turned so its visible side faces `facing`. Godot draws a triangle's front
## when its corners go CLOCKWISE as you look at it, so we swap two corners if needed.
func _tri(surface: String, chunk: int, a: Vector3, b: Vector3, c: Vector3, colour: Color,
		facing: Vector3) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 1e-8:
		return
	if n.dot(facing) > 0.0:
		var t := b
		b = c
		c = t
		n = -n
	var st := _tool(surface, chunk)
	st.set_color(colour)
	st.set_normal(-n.normalized())
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)


func _tool(surface: String, chunk: int) -> SurfaceTool:
	var key := "%s:%d" % [surface, chunk]
	if not _tools.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_tools[key] = st
	return _tools[key]


## Turn the collected triangles into meshes you can see and bodies the car can touch.
func _commit() -> void:
	var materials := {}
	var barrier_physics := PhysicsMaterial.new()
	barrier_physics.friction = 0.6
	barrier_physics.bounce = 0.05
	for key in _tools:
		var surface: String = key.get_slice(":", 0)
		var mesh: ArrayMesh = _tools[key].commit()
		if not materials.has(surface):
			var m := StandardMaterial3D.new()
			m.vertex_color_use_as_albedo = true
			m.roughness = 0.85 if surface == "asphalt" else 0.95
			if surface == "fence":
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA  # see-through mesh
				m.cull_mode = BaseMaterial3D.CULL_DISABLED          # visible from both sides
			if surface == "rail":
				m.metallic = 0.6
				m.roughness = 0.4
			materials[surface] = m
		mesh.surface_set_material(0, materials[surface])
		var body := StaticBody3D.new()
		body.name = key.replace(":", "_")
		var solid := surface in ["wall", "rail", "fence"]
		# The tyres read this tag to choose their grip (see Car.surface_grip_table).
		body.set_meta("surface", "asphalt" if solid else surface)
		if solid:
			body.physics_material_override = barrier_physics
		var view := MeshInstance3D.new()
		view.mesh = mesh
		if surface != "wall" and surface != "rail":
			view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var shape := CollisionShape3D.new()
		var trimesh := mesh.create_trimesh_shape()
		if surface == "fence":
			trimesh.backface_collision = true  # solid from both sides
		shape.shape = trimesh
		body.add_child(view)
		body.add_child(shape)
		_generated.add_child(body)
	_tools.clear()


## All fence posts in one MultiMesh: thousands of copies drawn in a single draw call.
func _add_posts() -> void:
	if _posts.is_empty():
		return
	var post := BoxMesh.new()
	post.size = Vector3(0.12, fence_top, 0.12)
	var m := StandardMaterial3D.new()
	m.albedo_color = COLOURS.post
	post.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = post
	mm.instance_count = _posts.size()
	for i in _posts.size():
		mm.set_instance_transform(i, _posts[i])
	var view := MultiMeshInstance3D.new()
	view.name = "FencePosts"
	view.multimesh = mm
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_generated.add_child(view)


func _add_start_line() -> void:
	var f := _frame(0.0)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(road_width, 0.01, 0.8)
	var m := StandardMaterial3D.new()
	m.albedo_color = COLOURS.line
	mesh.material = m
	var line := MeshInstance3D.new()
	line.name = "StartLine"
	line.mesh = mesh
	line.transform = Transform3D(Basis(f.right, f.up, -f.forward), f.pos + f.up * 0.01)
	_generated.add_child(line)


## A concrete road bridge crossing over the track, standing on two pillars.
func _add_overpass(s: float) -> void:
	var f := _frame(fposmod(s, _length))
	var span := road_width + 2.0 * (kerb_width + runoff_width + 6.0)
	var thick := 1.2
	var depth := 14.0
	var deck_y: float = f.pos.y + overpass_clearance + thick * 0.5
	var basis := Basis(f.flat_right, Vector3.UP, -f.forward.slide(Vector3.UP).normalized())
	var root := StaticBody3D.new()
	root.name = "Overpass"
	_generated.add_child(root)
	var concrete := StandardMaterial3D.new()
	concrete.albedo_color = Color(0.6, 0.6, 0.58)
	var pieces := [[Vector3(span, thick, depth), Vector3(0, deck_y, 0)]]
	var pillar_h := deck_y - thick * 0.5 - ground_height
	for side in [-1.0, 1.0]:
		pieces.append([Vector3(1.4, pillar_h, 1.4),
				Vector3(side * (span * 0.5 - 2.0), ground_height + pillar_h * 0.5, 0)])
	for piece in pieces:
		var size: Vector3 = piece[0]
		var local: Vector3 = piece[1]
		var at := Vector3(f.pos.x, 0.0, f.pos.z) + basis * Vector3(local.x, 0.0, local.z)
		at.y = local.y
		var mesh := BoxMesh.new()
		mesh.size = size
		mesh.material = concrete
		var view := MeshInstance3D.new()
		view.mesh = mesh
		view.transform = Transform3D(basis, at)
		var box := BoxShape3D.new()
		box.size = size
		var shape := CollisionShape3D.new()
		shape.shape = box
		shape.transform = view.transform
		root.add_child(view)
		root.add_child(shape)


func _in_ranges(s: float, ranges: Array[Vector2]) -> bool:
	for r in ranges:
		if s >= r.x and s <= r.y:
			return true
	return false
