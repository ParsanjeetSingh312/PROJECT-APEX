# Usage: python tools/track_gen/miami_layout.py <out_dir> game/tracks/miami/miami_greybox.tscn
# (out_dir gets a top-down preview and layout_line.npz; miami_layout.json with the corner positions
#  is written to out_dir and beside the scene, where the tests in game/tests/ read it)
# Generates the Miami greybox centreline: corner points with radii -> filleted polyline ->
# heights (bridge crest, dip, banking raise) and tilt -> Curve3D control points.
# Writes the track scene and a top-down preview.
import json
import math
import sys

import numpy as np

OUT_DIR = sys.argv[1]
SCENE = sys.argv[2]
TARGET_LENGTH = 5400.0

# Corner points in "sketch" units (x right, y down, like the drawing) and corner radius in metres.
# Order = driving order. The lap starts on the T17 -> T1 edge (main straight).
# Names match the turn numbers in docs/features/miami-circuit/design.md (a/b = two halves of one turn).
CORNERS = [
    ("T1", (136, 420), 60),    # one steady right-hander (no tightening)
    ("T2", (165, 72), 45),     # one 90 deg right at the end of the bridge straight
    ("T3", (300, 72), 55),     # marina esses T3-T6
    ("T4", (345, 112), 55),
    ("T5", (395, 66), 55),
    ("T6", (445, 106), 55),
    ("T7", (630, 80), 60),     # off-camber, onto the back straight
    ("T8", (640, 260), 450),   # fast kink on the back straight
    ("T9a", (640, 440), 17),   # hairpin
    ("T9b", (612, 440), 17),
    ("T10a", (560, 372), 18),  # chicane T10-T11, raised kerbs
    ("T10b", (536, 362), 18),
    ("T11a", (558, 342), 18),
    ("T11b", (540, 328), 30),
    ("T12", (545, 232), 55),   # banked stadium turn: first apex
    ("T13", (512, 192), 55),   # second apex
    ("T14", (455, 195), 22),   # Art Deco streets
    ("T15", (455, 330), 22),
    ("T16", (400, 330), 22),
    ("T17", (400, 420), 35),   # final corner onto the main straight
]
START_SKETCH = (330, 420)


def to_metres(p, k):
    # The main straight runs WEST in the sketch: sketch west -> Godot -Z (the car's forward).
    mx, my = p
    return np.array([-(my - START_SKETCH[1]) * k, (mx - START_SKETCH[0]) * k])


def fillet(points, radii):
    """Closed polygon with a circular arc of the given radius at every vertex."""
    n = len(points)
    out = []
    for i in range(n):
        a, v, b = points[i - 1], points[i], points[(i + 1) % n]
        d1 = (a - v) / np.linalg.norm(a - v)
        d2 = (b - v) / np.linalg.norm(b - v)
        theta = math.acos(np.clip(d1 @ d2, -1, 1))  # interior angle
        phi = math.pi - theta                        # how much the road turns
        r = radii[i]
        t = r * math.tan(phi / 2)
        limit = 0.48 * min(np.linalg.norm(a - v), np.linalg.norm(b - v))
        if t > limit:
            print(f"  corner {i} radius cut from {r} to {limit / math.tan(phi / 2):.1f} m")
            t = limit
            r = t / math.tan(phi / 2)
        p1, p2 = v + d1 * t, v + d2 * t
        bis = (d1 + d2) / np.linalg.norm(d1 + d2)
        centre = v + bis * (r / math.cos(phi / 2))
        a1 = math.atan2(*(p1 - centre)[::-1])
        a2 = math.atan2(*(p2 - centre)[::-1])
        da = (a2 - a1 + math.pi) % (2 * math.pi) - math.pi
        steps = max(4, int(abs(da) * r / 0.5))
        for s in range(steps + 1):
            ang = a1 + da * s / steps
            out.append(centre + r * np.array([math.cos(ang), math.sin(ang)]))
    return np.array(out)


def resample(poly, step):
    closed = np.vstack([poly, poly[:1]])
    seg = np.linalg.norm(np.diff(closed, axis=0), axis=1)
    cum = np.concatenate([[0], np.cumsum(seg)])
    total = cum[-1]
    s = np.arange(0, total, step)
    x = np.interp(s, cum, closed[:, 0])
    z = np.interp(s, cum, closed[:, 1])
    return np.stack([x, z], 1), total


def smoothstep(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


def bump(s, a, b, ramp):
    """1 inside [a, b], easing in/out over `ramp` metres (cosine)."""
    up = 0.5 - 0.5 * np.cos(np.pi * np.clip((s - (a - ramp)) / ramp, 0, 1))
    down = 0.5 - 0.5 * np.cos(np.pi * np.clip(((b + ramp) - s) / ramp, 0, 1))
    return np.minimum(up, down)


# 1) Scale so the lap is about TARGET_LENGTH.
k = 3.0
for _ in range(6):
    pts = np.array([to_metres(p, k) for _, p, _ in CORNERS])
    poly = fillet(pts, [r for *_, r in CORNERS])
    line, total = resample(poly, 1.0)
    k *= TARGET_LENGTH / total
print(f"scale {k:.3f} m per sketch unit, lap {total:.0f} m")

# 2) Start at the start line (nearest point to the origin), driving direction kept.
start = int(np.argmin(np.linalg.norm(line, axis=1)))
line = np.roll(line, -start, axis=0)
line -= line[0]
n = len(line)
s = np.arange(n) * (total / n)


def s_at(sketch_point):
    q = to_metres(sketch_point, k) - to_metres(START_SKETCH, k) + 0  # same origin shift
    return float(s[int(np.argmin(np.linalg.norm(line - (to_metres(sketch_point, k)), axis=1)))])


# Re-centre helper: the origin is already the start line because START_SKETCH -> (0, 0).
anchors = {name: s_at(p) for name, p, _ in CORNERS}
for name in anchors:
    print(f"  {name}: s = {anchors[name]:.0f} m")

# Heading and signed curvature (+ = left turn when seen from above in Godot: x right, z down).
fwd = np.roll(line, -2, 0) - np.roll(line, 2, 0)
heading = np.unwrap(np.arctan2(fwd[:, 1], fwd[:, 0]))
curv = np.gradient(heading) / (total / n)   # rad per metre
radius = 1 / np.maximum(np.abs(curv), 1e-6)
print(f"tightest radius {radius.min():.1f} m at s = {s[np.argmin(radius)]:.0f}")

# 3) Heights.
BASE = 0.0
crest_h = 4.5
rise_start = anchors["T1"] + 110
crest_s = anchors["T2"] - 330
dip_s = anchors["T2"] - 160           # bottom of the descent, under the overpass
h_bridge = np.where(
    (s >= rise_start) & (s <= crest_s),
    crest_h * (0.5 - 0.5 * np.cos(np.pi * (s - rise_start) / (crest_s - rise_start))),
    0.0)
h_bridge = np.where(
    (s > crest_s) & (s <= dip_s),
    crest_h * (0.5 + 0.5 * np.cos(np.pi * (s - crest_s) / (dip_s - crest_s))),
    h_bridge)

bank_a, bank_b = anchors["T12"] - 90, anchors["T13"] + 90
bank_deg = 10.0
bank_w = bump(s, bank_a, bank_b, 50)
bank_raise = (7.0 + 1.5) * math.sin(math.radians(bank_deg)) + 0.25
height = BASE + h_bridge + bank_raise * bank_w

# Tilt: bank into the corner. Positive Curve3D tilt leans the road's up vector to the RIGHT of
# travel. curv > 0 here is a RIGHT turn (heading angle grows clockwise in Godot's top view),
# so the tilt has the same sign as the curvature.
turn_sign = np.sign(np.mean(curv[(s > bank_a) & (s < bank_b)]))
tilt = turn_sign * math.radians(bank_deg) * bank_w
oc_w = bump(s, anchors["T7"] - 50, anchors["T7"] + 50, 90)
oc_sign = np.sign(np.mean(curv[(s > anchors["T7"] - 30) & (s < anchors["T7"] + 30)]))
tilt = tilt - oc_sign * math.radians(4.0) * oc_w
height = height + ((7.0 + 1.5) * math.sin(math.radians(4.0)) + 0.2) * oc_w
print(f"stadium turn sign {turn_sign:+.0f} (tilt {np.degrees(tilt.min()):.1f}..{np.degrees(tilt.max()):.1f} deg)")

# 4) Control points: keep a point wherever the line bends, plus at most every 25 m.
keep = [0]
acc_angle = 0.0
for i in range(1, n):
    acc_angle += abs(curv[i]) * (total / n)
    dist = s[i] - s[keep[-1]]
    if dist >= 25 or (acc_angle > math.radians(6) and dist >= 3):
        keep.append(i)
        acc_angle = 0.0
if total - s[keep[-1]] < 8:
    keep.pop()
print(f"{len(keep)} control points")

P = np.array([[line[i, 0], height[i], line[i, 1]] for i in keep])
T = np.array([tilt[i] for i in keep])
m = len(P)
data_pts = []
for i in range(m):
    prev, nxt = P[i - 1], P[(i + 1) % m]
    tangent = nxt - prev
    tangent /= np.linalg.norm(tangent)
    lin = np.linalg.norm(P[i] - prev) / 3
    lout = np.linalg.norm(nxt - P[i]) / 3
    data_pts.append((-tangent * lin, tangent * lout, P[i]))

# 5) Sections (metres along the lap).
def rng(a, b):
    return (round(a, 1), round(b, 1))

sections = {
    "wall_ranges": [rng(rise_start + 50, anchors["T2"] + 60),               # bridge + T2
                    rng(anchors["T14"] - 50, anchors["T17"] + 30)],           # Art Deco streets
    "gravel_left": [],
    "gravel_right": [],
    "raised_kerb_ranges": [rng(anchors["T10a"] - 30, anchors["T11b"] + 30)],
    "overpasses": [round(dip_s, 1)],
}
# Gravel on the OUTSIDE of the hairpin, T1 and the stadium sweeper.
for a, b in [(anchors["T9a"] - 30, anchors["T9b"] + 40), (anchors["T1"] - 70, anchors["T1"] + 70),
             (bank_a + 30, bank_b - 30)]:
    sign = np.sign(np.mean(curv[(s > a) & (s < b)]))
    # curv > 0 means the heading angle increases; in Godot's top view (x right, z down) that
    # is a clockwise turn on screen = a RIGHT turn for the driver -> the outside is the left.
    (sections["gravel_left"] if sign > 0 else sections["gravel_right"]).append(rng(a, b))
print(json.dumps(sections))

np.savez(f"{OUT_DIR}/layout_line.npz", line=line, height=height, s=s, tilt=tilt, curv=curv)
info = {"scale": k, "length": total, "anchors": anchors, "crest_s": crest_s, "dip_s": dip_s,
        "bank": [bank_a, bank_b], "rise_start": rise_start}
json.dump(info, open(f"{OUT_DIR}/miami_layout.json", "w"), indent=1)
# A copy beside the scene: the tests in game/tests/ read the corner positions from it.
import os
json.dump(info, open(os.path.join(os.path.dirname(SCENE), "miami_layout.json"), "w", newline="\n"), indent=1)

# 6) Preview.
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
fig, ax = plt.subplots(figsize=(8, 8))
sc = ax.scatter(line[:, 0], line[:, 1], c=height, s=2, cmap="viridis")
ax.plot(P[:, 0], P[:, 2], "r.", ms=3)
for name, val in anchors.items():
    i = int(val / (total / n)) % n
    ax.annotate(name, line[i], fontsize=8)
ax.plot([0], [0], "k*", ms=12)
ax.set_aspect("equal")
ax.invert_yaxis()   # +Z down, like Godot's top view
plt.colorbar(sc, label="height (m)")
ax.set_title(f"Miami greybox: {total:.0f} m, min radius {radius.min():.0f} m")
fig.savefig(f"{OUT_DIR}/miami_layout.png", dpi=90)


# 7) Scene file.
def v3(v):
    return ", ".join(f"{x:.3f}" for x in v)

points_str = ", ".join(f"{v3(a)}, {v3(b)}, {v3(c)}" for a, b, c in data_pts)
tilts_str = ", ".join(f"{t:.4f}" for t in T)


def arr2(name):
    items = ", ".join(f"Vector2({a}, {b})" for a, b in sections[name])
    return f"{name} = Array[Vector2]([{items}])"


scene = f'''[gd_scene format=3]

[ext_resource type="Script" path="res://tracks/_shared/track_builder.gd" id="1_builder"]
[ext_resource type="Shader" path="res://shaders/grid_floor.gdshader" id="2_grid"]

[sub_resource type="ProceduralSkyMaterial" id="SkyMat_1"]
sky_top_color = Color(0.22, 0.45, 0.78, 1)
sky_horizon_color = Color(0.95, 0.75, 0.6, 1)
ground_horizon_color = Color(0.95, 0.75, 0.6, 1)
ground_bottom_color = Color(0.2, 0.2, 0.22, 1)
sun_angle_max = 20.0

[sub_resource type="Sky" id="Sky_1"]
sky_material = SubResource("SkyMat_1")

[sub_resource type="Environment" id="Env_1"]
background_mode = 2
sky = SubResource("Sky_1")
ambient_light_source = 3
reflected_light_source = 2
tonemap_mode = 4
glow_enabled = true
fog_enabled = true
fog_light_color = Color(0.9, 0.78, 0.68, 1)
fog_density = 0.0004
fog_sky_affect = 0.0

[sub_resource type="ShaderMaterial" id="GrassMat_1"]
render_priority = 0
shader = ExtResource("2_grid")
shader_parameter/base_color = Color(0.32, 0.46, 0.25, 1)
shader_parameter/line_color = Color(0.36, 0.5, 0.29, 1)
shader_parameter/major_line_color = Color(0.4, 0.55, 0.32, 1)
shader_parameter/cell_size = 10.0

[sub_resource type="PlaneMesh" id="GroundMesh_1"]
material = SubResource("GrassMat_1")
size = Vector2(4000, 4000)

[sub_resource type="BoxShape3D" id="GroundShape_1"]
size = Vector3(4000, 2, 4000)

[sub_resource type="Curve3D" id="Curve_1"]
closed = true
bake_interval = 0.5
_data = {{
"points": PackedVector3Array({points_str}),
"tilts": PackedFloat32Array({tilts_str})
}}
point_count = {m}

[node name="MiamiGreybox" type="Node3D"]

[node name="WorldEnvironment" type="WorldEnvironment" parent="."]
environment = SubResource("Env_1")

[node name="Sun" type="DirectionalLight3D" parent="."]
rotation_degrees = Vector3(-35, 35, 0)
light_energy = 1.2
shadow_enabled = true
directional_shadow_max_distance = 250.0

[node name="Ground" type="StaticBody3D" parent="."]
position = Vector3({v3((line[:, 0].mean(), -0.1, line[:, 1].mean()))})
metadata/surface = "grass"

[node name="Mesh" type="MeshInstance3D" parent="Ground"]
mesh = SubResource("GroundMesh_1")

[node name="Shape" type="CollisionShape3D" parent="Ground"]
position = Vector3(0, -1, 0)
shape = SubResource("GroundShape_1")

[node name="TrackPath" type="Path3D" parent="."]
curve = SubResource("Curve_1")

[node name="TrackBuilder" type="Node3D" parent="." node_paths=PackedStringArray("path")]
script = ExtResource("1_builder")
path = NodePath("../TrackPath")
ground_height = -0.1
{arr2("wall_ranges")}
{arr2("gravel_left")}
{arr2("gravel_right")}
{arr2("raised_kerb_ranges")}
overpasses = Array[float]([{", ".join(str(x) for x in sections["overpasses"])}])
'''
open(SCENE, "w", newline="\n").write(scene)
print("wrote", SCENE)
