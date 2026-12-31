"""python ice.py OUT.glb : the mirror as one sheet of pond ice, two places wide. Its top has
melted unevenly, water has run down it and frozen again, and it stands in the water."""
import os, sys
import numpy as np
from skimage import measure
import importlib.util
HERE = os.path.dirname(os.path.abspath(__file__))
s = importlib.util.spec_from_file_location("sk", os.path.join(HERE, "sculpt.py")); sk = importlib.util.module_from_spec(s); s.loader.exec_module(sk)
import bpy
HALF, TOP, THICK, G = 0.985, 2.78, 0.115, 0.022
rng = np.random.default_rng(4)
RUNS = [(-0.62, 0.34, 1), (0.60, 0.52, 1), (0.71, 0.24, 1), (-0.15, 0.20, 1), (0.30, 0.38, -1), (-0.70, 0.46, -1), (-0.35, 0.22, -1)]


def top(x):
    return TOP + 0.050 * x + 0.060 * sk.noise(x * 1.6 + 3, x * 0 + 1) + 0.030 * sk.noise(x * 4.3, x * 0 + 7) + 0.004 * sk.noise(x * 11, x * 0)


def ice(x, y, z):
    side = HALF + 0.016 * sk.noise(z * 1.7 + 2, np.sign(x) * 3.0 + z * 0) + 0.006 * sk.noise(z * 6, np.sign(x) * 5 + z * 0)
    t = top(x)
    d2 = sk.smax(np.abs(x) - side, z - t, 0.10)
    thick = THICK + 0.012 * sk.noise(x * 1.8, z * 1.2, np.sign(y) * 2) + 0.004 * sk.noise(x * 7, z * 4, np.sign(y) * 2) + 0.010 * sk.smooth(0.5, -0.1, z) + 0.010 * np.exp(-((t - z - 0.05) / 0.07) ** 2)
    d = sk.smax(d2, np.abs(y) - thick, 0.085)
    for at, long, face in RUNS:
        along = np.clip((t - 0.05 - z) / long, 0, 1)
        r = 0.026 * (1 - along) ** 0.6 + 0.010 + 0.010 * np.exp(-((along - 0.93) / 0.09) ** 2)
        off = np.maximum(np.maximum(z - (t - 0.04), (t - 0.05 - long) - z), 0)
        d = sk.smin(d, np.sqrt((x - at - 0.012 * sk.noise(z * 5, z * 0 + at)) ** 2 + (y + face * thick * 0.90) ** 2 + off ** 2) - r, 0.030)
    return np.maximum(d, -0.30 - z)


x, y, z = (np.arange(a, b, G, dtype=np.float32) for a, b in ((-1.1, 1.1), (-0.24, 0.24), (-0.34, 3.02)))
X, Y, Z = np.meshgrid(x, y, z, indexing="ij")
v, f, _, _ = measure.marching_cubes(ice(X, Y, Z), 0.0, spacing=(G,) * 3)
v = (v + np.array([x[0], y[0], z[0]])).astype(np.float32)
e = 0.008
n = np.stack([ice(*(v + np.eye(3)[i] * e).T) - ice(*(v - np.eye(3)[i] * e).T) for i in range(3)], 1)
n = n / np.linalg.norm(n, axis=1, keepdims=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
mesh = bpy.data.meshes.new("Ice")
mesh.from_pydata(v.tolist(), [], f.tolist())
mesh.polygons.foreach_set("use_smooth", np.ones(len(f), bool))
mesh.normals_split_custom_set_from_vertices(n)
# How far inside its outline a point is: red.
rim = np.minimum(HALF - np.abs(v[:, 0]), top(v[:, 0]) - v[:, 2])
layer = mesh.color_attributes.new("Rim", "BYTE_COLOR", "POINT")
r = np.clip(rim / 0.5, 0, 1)
layer.data.foreach_set("color", np.stack([r, r, r, np.ones(len(v))], 1).astype(np.float32).ravel())
mesh.attributes.active_color_name = "Rim"
obj = bpy.data.objects.new("Ice", mesh)
bpy.context.scene.collection.objects.link(obj)
obj.data.materials.append(bpy.data.materials.new("Ice"))
thin = obj.modifiers.new("thin", "DECIMATE"); thin.ratio = min(1.0, 30000 / len(f))
bpy.ops.export_scene.gltf(filepath=os.path.abspath(sys.argv[1]), export_yup=True, export_vertex_color="ACTIVE", export_animations=False, export_apply=True)
print("ice", len(f), "faces, highest", v[:, 2].max())
