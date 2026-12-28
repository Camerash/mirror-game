"""python export.py LOW.blend BAKES_PREFIX OUT_DIR
Writes what the game loads: `set.glb` (the bridge and the half ring) and the
two lights, `dusk.webp` and `morning.webp`. Each picture holds light divided
by its scale, which the game multiplies back (`SCALE`, also in the level's
set in `world/two_lights.gd`)."""
import math, os, sys
import bpy
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import scene as kit

low_path, prefix, out = sys.argv[1:4]
SCALE = {"dusk": 0.75, "morning": 3.0}
kit.fresh()
with bpy.data.libraries.load(os.path.abspath(low_path)) as (there, here):
    here.objects = ["Low"]
low = here.objects[0]
low.name = low.data.name = "Set"
bpy.context.scene.collection.objects.link(low)
low.data.materials.clear()
low.data.materials.append(bpy.data.materials.new("Set"))
# The half ring: a band of gold set in the paving, up to the break.
v, f = [], []
steps = 48
band = [(0.463, -0.03), (0.463, -0.004), (0.467, 0.001), (0.493, 0.001), (0.497, -0.004), (0.497, -0.03)]
for i in range(steps + 1):
    a = math.pi + math.pi * i / steps
    for r, z in band:
        x, y = r * math.cos(a), r * math.sin(a)
        v.append((x, y, z + float(kit.sculpt.rise(np.float64(y)))))
k = len(band)
for i in range(steps):
    for j in range(k - 1):
        f.append((i * k + j, i * k + j + 1, (i + 1) * k + j + 1, (i + 1) * k + j))
ring = kit.mesh_object("Ring", v, f)
ring.data.materials.append(bpy.data.materials.new("Gold"))
os.makedirs(out, exist_ok=True)
bpy.ops.export_scene.gltf(filepath=os.path.join(out, "set.glb"), export_yup=True, export_animations=False)


def picture(name):
    source = bpy.data.images.load(os.path.abspath(f"{prefix}_{name}.exr"))
    w, h = source.size
    px = np.empty(w * h * 4, np.float32)
    source.pixels.foreach_get(px)
    return px.reshape(h, w, 4)


def clean(px):
    """Takes the grain out of a light, which is baked with few samples."""
    import pyoidn
    known = px[..., 3] > 0
    light = np.ascontiguousarray(np.nan_to_num(px[..., :3])).astype(np.float32)
    out = px.copy()
    out[..., :3] = np.where(known[..., None], pyoidn.denoise(light, hdr=True), light)
    return out


def larger(px, w, h):
    """The light is baked smaller than the colour."""
    from scipy.ndimage import map_coordinates
    if px.shape[:2] == (h, w):
        return px
    y = (np.arange(h) + 0.5) * px.shape[0] / h - 0.5
    x = (np.arange(w) + 0.5) * px.shape[1] / w - 0.5
    grid = np.meshgrid(y, x, indexing="ij")
    return np.dstack([map_coordinates(px[..., c], grid, order=1, mode="nearest") for c in range(px.shape[2])])


colour = picture("colour")
for when, scale in SCALE.items():
    h, w = colour.shape[:2]
    px = larger(clean(picture(when)), w, h).astype(np.float32)
    px[..., :3] *= colour[..., :3]
    light = np.clip(px[..., :3] / scale, 0, 1)
    print(when, "top", [round(float(np.quantile(px[..., :3][px[..., 3] > 0], q)), 3) for q in (0.5, 0.95, 0.995)])
    srgb = np.where(light <= 0.0031308, light * 12.92, 1.055 * light ** (1 / 2.4) - 0.055)
    made = bpy.data.images.new(when, w, h)
    made.pixels.foreach_set(np.dstack([srgb, np.ones((h, w))]).astype(np.float32).ravel())
    made.filepath_raw, made.file_format = os.path.join(out, when + ".webp"), "WEBP"
    made.save()
