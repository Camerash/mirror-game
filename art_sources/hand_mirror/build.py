"""python build.py OUT.glb
Her silver hand mirror, grown tall: a moulded frame with an arched top, a row
of beads and a small crest. The pane is a separate object (`Pane`). The foot
is at the origin, the frame faces along the game's z axis."""
import math, os, sys
import bpy
import numpy as np
from mathutils import Vector

HALF, STRAIGHT, TOP = 0.60, 1.42, 1.86      # the opening
bpy.ops.wm.read_factory_settings(use_empty=True)
verts, faces = [], []


def add(v, f):
    base = len(verts)
    verts.extend(v)
    faces.extend(tuple(i + base for i in q) for q in f)


def edge():
    """The opening's outline from the lower left, up, over and down: (x, z), and the way out."""
    out = []
    for i in range(16):
        out.append(((-HALF, STRAIGHT * i / 16), (-1, 0)))
    n = 40
    for i in range(n + 1):
        a = math.pi * (1 - i / n)
        c, s = math.cos(a), math.sin(a)
        p = (HALF * c, STRAIGHT + (TOP - STRAIGHT) * s)
        out.append((p, None))
    for i in range(1, 17):
        out.append(((HALF, STRAIGHT * (1 - i / 16)), (1, 0)))
    points = [p for p, _ in out]
    ways = []
    for i, (p, way) in enumerate(out):
        a, b = points[max(i - 1, 0)], points[min(i + 1, len(points) - 1)]
        t = Vector((b[0] - a[0], b[1] - a[1])).normalized()
        ways.append((-t.y, t.x))
    return points, ways


PROFILE = [(0.000, 0.000), (0.000, 0.016), (0.008, 0.022), (0.014, 0.016), (0.034, 0.013), (0.040, 0.020), (0.050, 0.034),
           (0.064, 0.044), (0.078, 0.046), (0.090, 0.040), (0.098, 0.028), (0.101, 0.014), (0.101, 0.000)]
ring = PROFILE + [(o, -d) for o, d in reversed(PROFILE[1:-1])]


def sweep(points, ways, profile):
    v, f = [], []
    k = len(profile)
    for (x, z), (wx, wz) in zip(points, ways):
        for o, d in profile:
            v.append((x + wx * o, d, z + wz * o))
    for i in range(len(points) - 1):
        for j in range(k):
            a, b = i * k + j, i * k + (j + 1) % k
            f.append((a, b, b + k, a + k))
    # Closed at both ends, or it cannot be told which side is out.
    f += [tuple(range(k))[::-1], tuple((len(points) - 1) * k + j for j in range(k))]
    return v, f


points, ways = edge()
add(*sweep(points, ways, ring))
# The foot rail, a little heavier. It ends inside the block at each side, where
# it is quite dark; the points between keep that shade from running along it.
rail = [-HALF - 0.05] + list(np.linspace(0.02 - HALF, HALF - 0.02, 20)) + [HALF + 0.05]
rail.insert(1, 0.006 - HALF)
rail.insert(-1, HALF - 0.006)
add(*sweep([(x, 0.0) for x in rail], [(0, 1)] * len(rail), [(o * 1.1 - 0.055, d * 1.1) for o, d in ring]))


def block(middle):
    """A square foot, moulded as the frame is, that the post and the rail go into."""
    rings = [(-0.062, 0.062, 0.066), (0.012, 0.062, 0.066), (0.020, 0.056, 0.060), (0.026, 0.053, 0.056), (0.098, 0.053, 0.056),
             (0.104, 0.058, 0.061), (0.114, 0.063, 0.066), (0.124, 0.061, 0.064), (0.128, 0.057, 0.058)]
    round_ = 0.007
    v, f = [], []
    for z, across, deep in rings:
        for sx, sy in ((1, 1), (-1, 1), (-1, -1), (1, -1)):
            corner = [(across, deep - round_), (across - round_ * 0.3, deep - round_ * 0.3), (across - round_, deep)]
            for x, y in corner if sx * sy > 0 else corner[::-1]:
                v.append((middle + sx * x, sy * y, z))
    k = 12
    for i in range(len(rings) - 1):
        for j in range(k):
            a, b = i * k + j, i * k + (j + 1) % k
            f.append((a, b, b + k, a + k))
    f.append(tuple(range(k))[::-1])
    f.append(tuple((len(rings) - 1) * k + j for j in range(k)))
    add(v, f)


for hand in (-1, 1):
    block(hand * (HALF + 0.0505))


def ball(at, r, sides=8, rings=5, squash=(1, 1, 1)):
    v, f = [], []
    for i in range(rings + 1):
        t = math.pi * i / rings
        for j in range(sides):
            a = math.tau * j / sides
            v.append((at[0] + r * squash[0] * math.sin(t) * math.cos(a), at[1] + r * squash[1] * math.sin(t) * math.sin(a), at[2] + r * squash[2] * math.cos(t)))
    for i in range(rings):
        for j in range(sides):
            f.append((i * sides + j, i * sides + (j + 1) % sides, (i + 1) * sides + (j + 1) % sides, (i + 1) * sides + j))
    add(v, f)


# Beads in the hollow of the moulding, on both faces.
length, last = 0.0, points[0]
for p, w in zip(points, ways):
    step = math.dist(p, last)
    length += step
    while length > 0.030:
        length -= 0.030
        t = 1 - length / max(step, 1e-6)
        at = (last[0] + (p[0] - last[0]) * t, last[1] + (p[1] - last[1]) * t)
        for face in (-1, 1):
            ball((at[0] + w[0] * 0.024, face * 0.0165, at[1] + w[1] * 0.024), 0.0095, 7, 4)
    last = p


def tube(curve, radius, sides=8, flat=0.8):
    v, f = [], []
    for i, p in enumerate(curve):
        a, b = Vector(curve[max(i - 1, 0)]), Vector(curve[min(i + 1, len(curve) - 1)])
        t = (b - a).normalized()
        across = Vector((-t.z, 0, t.x))
        for j in range(sides):
            s = math.tau * j / sides
            q = Vector(p) + across * math.cos(s) * radius[i] + Vector((0, 1, 0)) * math.sin(s) * radius[i] * flat
            v.append(tuple(q))
    for i in range(len(curve) - 1):
        for j in range(sides):
            f.append((i * sides + j, i * sides + (j + 1) % sides, (i + 1) * sides + (j + 1) % sides, (i + 1) * sides + j))
    v += [tuple(curve[0]), tuple(curve[-1])]
    for j in range(sides):
        f.append((len(v) - 2, (j + 1) % sides, j))
        f.append((len(v) - 1, (len(curve) - 1) * sides + j, (len(curve) - 1) * sides + (j + 1) % sides))
    add(v, f)


def scroll(cx, cz, start, turns, r0, r1, hand, thick):
    n = 34
    curve = []
    for i in range(n):
        t = i / (n - 1)
        a = start + hand * turns * math.tau * t
        r = r0 + (r1 - r0) * t ** 0.8
        curve.append((cx + r * math.cos(a), 0.0, cz + r * math.sin(a)))
    tube(curve, [thick * (1.0 - 0.45 * i / (n - 1)) for i in range(n)])


# The crest: five leaves fanned over two scrolls.
base = TOP + 0.085
for i, a in enumerate((-64, -34, 0, 34, 64)):
    r = math.radians(a)
    size = (0.066, 0.092, 0.118, 0.092, 0.066)[i]
    curve = [(math.sin(r) * size * t, 0.0, base + 0.004 + math.cos(r) * size * t) for t in np.linspace(0, 1, 9)]
    tube(curve, [0.004 + 0.019 * math.sin(math.pi * min(1.0, t * 0.92 + 0.10)) ** 0.8 for t in np.linspace(0, 1, 9)], 8, 0.62)
ball((0, 0, base + 0.004), 0.022, 12, 8, (1.25, 1.2, 0.9))
for hand in (-1, 1):
    scroll(hand * 0.102, base + 0.004, math.pi / 2 + hand * 0.3, 1.35, 0.043, 0.006, -hand, 0.0115)
    # A tail that runs down the shoulder.
    tail = [(hand * (0.12 + 0.20 * t), 0.0, base + 0.026 - 0.105 * t ** 1.6 + 0.012 * math.sin(math.pi * t)) for t in np.linspace(0, 1, 14)]
    tube(tail, [0.012 * (1 - 0.7 * t) for t in np.linspace(0, 1, 14)])

mesh = bpy.data.meshes.new("Frame")
mesh.from_pydata([tuple(v) for v in verts], [], faces)
mesh.update()
frame = bpy.data.objects.new("Frame", mesh)
bpy.context.scene.collection.objects.link(frame)
bpy.context.view_layer.objects.active = frame
frame.select_set(True)
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.mesh.normals_make_consistent(inside=False)
bpy.ops.object.mode_set(mode="OBJECT")
bpy.ops.object.shade_smooth()
# How deep in the moulding each point lies, for the tarnish.
mesh.color_attributes.new("Depth", "BYTE_COLOR", "POINT")
mesh.attributes.active_color_name = "Depth"
scene = bpy.context.scene
scene.render.engine, scene.cycles.device, scene.cycles.samples = "CYCLES", "CPU", 32
scene.world = bpy.data.worlds.new("w")
scene.world.light_settings.distance = 0.06
scene.render.bake.target = "VERTEX_COLORS"
frame.data.materials.append(bpy.data.materials.new("Silver"))
bpy.ops.object.bake(type="AO")
# The pane, a little behind the frame's lip.
outline = [(x, 0.0, z) for x, z in points]
pane = bpy.data.meshes.new("Pane")
pane.from_pydata(outline, [], [tuple(range(len(outline)))])
uv = pane.uv_layers.new(name="UVMap")
for loop in pane.loops:
    x, _, z = outline[loop.vertex_index]
    uv.data[loop.index].uv = (x / (2 * HALF) + 0.5, z / TOP)
obj = bpy.data.objects.new("Pane", pane)
scene.collection.objects.link(obj)
obj.data.materials.append(bpy.data.materials.new("Glass"))
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(os.path.dirname(os.path.abspath(__file__)), "hand_mirror.blend"))
bpy.ops.export_scene.gltf(filepath=os.path.abspath(sys.argv[1]), export_yup=True, export_vertex_color="ACTIVE", export_animations=False)
print("mirror", len(mesh.polygons), "faces")
