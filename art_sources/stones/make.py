"""Makes what the game loads for the stones, from the pieces of `sculpt.py`.

    python sculpt.py HI
    python make.py low HI LOW.blend
    python make.py bake HI LOW.blend OUT.exr colour|dusk|morning_z|morning_x [size] [samples]
    python make.py export HI LOW.blend BAKES_DIR ../../assets/sets/stones
    python frame.py ../../assets/sets/stones/frame.glb

`set.glb` has one mesh for each piece, all on one texture, with a colour at each point:
red snow, green how thin it is, blue the snow that takes a step. The pictures hold
light divided by its scale (`SCALE`, also in `stones/look.gd`). A stone and its image
have the same sun, so a mirror that turns the picture over along z needs another light
than one that does it along x: hence two mornings. `heights.png` is how high each piece
is from above, one square after another in the order of `ORDER`."""
import importlib.util
import math
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import sculpt  # noqa: E402

ORDER = ["s0", "s1", "s2", "s3", "s4", "s5", "ring", "fir0", "fir1"]
FACES = {"ring": 5200, "fir0": 11000, "fir1": 9500}
APART = 3.2                 # while they are baked, so that none is in another's shade
SCALE = {"dusk": 0.75, "morning_z": 3.0, "morning_x": 3.0}
HEIGHT = (-0.05, 0.20)      # what black and white mean in `heights.png`
DOTS = 64

if len(sys.argv) > 1:
    import bpy  # noqa: E402
    sys.path.insert(0, os.path.join(HERE, "..", "isles"))
    _mine = sys.modules.pop("sculpt")
    spec = importlib.util.spec_from_file_location("isles_scene", os.path.join(HERE, "..", "isles", "scene.py"))
    kit = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(kit)
    kit.sculpt.WATER = sculpt.WATER
    # The game's sun is (0.92, 0.50, -0.10); each light has it turned over as the mirror does.
    warm = {"colour": (1.0, 0.62, 0.27), "strength": 5.0, "horizon": (1.0, 0.62, 0.36), "zenith": (0.52, 0.42, 0.44)}
    kit.LIGHTS["morning_z"] = {**kit.LIGHTS["morning"], **warm, "from": (0.92, -0.10, 0.50)}
    kit.LIGHTS["morning_x"] = {**kit.LIGHTS["morning"], **warm, "from": (-0.92, 0.10, 0.50)}
    kit.LIGHTS["dusk"]["from"] = (-0.20, 0.62, 0.76)


def place(i):
    return ((i % 3) * APART, (i // 3) * APART, 0.0)


def whole(folder, scene_parts=True):
    made = []
    for i, name in enumerate(ORDER):
        d = np.load(os.path.join(folder, name + ".npz"))
        obj = kit.mesh_object(name, d["v"], d["f"])
        for key in ("snow", "number", "joint"):
            kit.attribute(obj, key, d[key])
        obj.location = place(i)
        made.append(obj)
    return made


def low(folder, out):
    import xatlas
    kit.fresh()
    parts = whole(folder)
    pieces = []
    for obj in parts:
        thin = obj.modifiers.new("thin", "DECIMATE")
        thin.ratio = min(1.0, FACES.get(obj.name, 3200) / len(obj.data.polygons))
        bpy.context.view_layer.update()
        seen = obj.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
        seen.calc_loop_triangles()
        v = np.empty(len(seen.vertices) * 3, np.float32)
        seen.vertices.foreach_get("co", v)
        n = np.empty(len(seen.vertices) * 3, np.float32)
        seen.vertices.foreach_get("normal", n)
        f = np.empty(len(seen.loop_triangles) * 3, np.int32)
        seen.loop_triangles.foreach_get("vertices", f)
        v, n, f = v.reshape(-1, 3), n.reshape(-1, 3), f.reshape(-1, 3)
        f = f[~(v[f][:, :, 2] < sculpt.WATER - 0.06).all(axis=1)]
        pieces.append((obj.name, v, n, f))
    atlas = xatlas.Atlas()
    for _, v, _, f in pieces:
        atlas.add_mesh(v, f.astype(np.uint32))
    charts = xatlas.ChartOptions()
    charts.max_iterations, charts.normal_deviation_weight, charts.max_cost = 2, 1.2, 6.0
    pack = xatlas.PackOptions()
    pack.resolution, pack.padding, pack.bilinear = 2048, 3, True
    atlas.generate(charts, pack)
    print("atlas", atlas.width, atlas.height, "used", round(float(atlas.utilization), 3))
    for obj in parts:
        bpy.data.objects.remove(obj)
    for i, (name, v, n, f) in enumerate(pieces):
        back, tri, uv = atlas[i]
        obj = kit.mesh_object("Low_" + name, v[back], tri.astype(np.int32))
        obj.data.uv_layers.new(name="UVMap").data.foreach_set("uv", uv[tri.ravel()].astype(np.float32).ravel())
        obj.data.normals_split_custom_set_from_vertices(n[back])
        obj.location = place(i)
        print(name, len(back), "points", len(tri), "faces")
    bpy.ops.outliner.orphans_purge(do_recursive=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(out))


def lows(path):
    with bpy.data.libraries.load(os.path.abspath(path)) as (_, here):
        here.objects = ["Low_" + name for name in ORDER]
    for obj in here.objects:
        bpy.context.scene.collection.objects.link(obj)
    return here.objects


def bake(folder, low_path, out, when, size, samples):
    scene = kit.fresh()
    parts = whole(folder)
    stone = kit.stone_and_snow()
    for obj in parts:
        obj.data.materials.append(stone)
    kit.water(scene)
    kit.light(scene, "dusk" if when == "colour" else when)
    if when != "colour":
        kit.plain_stone()
    thin = lows(low_path)
    image = bpy.data.images.new("bake", size, size, float_buffer=True, alpha=True)
    m = bpy.data.materials.new("Low")
    m.use_nodes = True
    slot = m.node_tree.nodes.new("ShaderNodeTexImage")
    slot.image = image
    m.node_tree.nodes.active = slot
    for obj in thin:
        for ray in ("diffuse", "glossy", "transmission", "shadow", "volume_scatter"):
            setattr(obj, "visible_" + ray, False)
        obj.data.materials.clear()
        obj.data.materials.append(m)
    bpy.ops.object.select_all(action="DESELECT")
    for obj in thin:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = thin[0]
    bpy.ops.object.join()
    for obj in parts:
        obj.select_set(True)
    scene.cycles.samples, scene.cycles.use_adaptive_sampling = samples, False
    scene.cycles.max_bounces, scene.cycles.diffuse_bounces = 5, 4
    scene.render.threads_mode, scene.render.threads = "FIXED", int(os.environ.get("THREADS", "4"))
    how = scene.render.bake
    how.use_selected_to_active, how.cage_extrusion, how.max_ray_distance, how.margin = True, 0.02, 0.05, 6
    bpy.ops.object.bake(type="DIFFUSE", pass_filter={"COLOR"} if when == "colour" else {"DIRECT", "INDIRECT"})
    image.filepath_raw, image.file_format = os.path.abspath(out), "OPEN_EXR"
    image.save()
    print("bake", when, size, samples, flush=True)


def picture(path):
    source = bpy.data.images.load(os.path.abspath(path))
    w, h = source.size
    px = np.empty(w * h * 4, np.float32)
    source.pixels.foreach_get(px)
    return px.reshape(h, w, 4)


def clean(px, w, h):
    """Takes the grain out of a light, and makes it as large as the colour."""
    import pyoidn
    from scipy.ndimage import map_coordinates
    known = px[..., 3] > 0
    light = np.ascontiguousarray(np.nan_to_num(px[..., :3])).astype(np.float32)
    light = np.where(known[..., None], pyoidn.denoise(light, hdr=True), light)
    if px.shape[:2] == (h, w):
        return light
    at = np.meshgrid((np.arange(h) + 0.5) * px.shape[0] / h - 0.5, (np.arange(w) + 0.5) * px.shape[1] / w - 0.5, indexing="ij")
    return np.dstack([map_coordinates(light[..., c], at, order=1, mode="nearest") for c in range(3)])


def export(folder, low_path, bakes, out):
    from PIL import Image
    from scipy.spatial import cKDTree
    kit.fresh()
    os.makedirs(out, exist_ok=True)
    plain = bpy.data.materials.new("Set")
    for obj, name in zip(lows(low_path), ORDER):
        obj.name, obj.data.name, obj.location = name, name, (0, 0, 0)
        obj.data.materials.clear()
        obj.data.materials.append(plain)
        v = np.empty(len(obj.data.vertices) * 3, np.float32)
        obj.data.vertices.foreach_get("co", v)
        n = np.empty(len(obj.data.vertices) * 3, np.float32)
        obj.data.vertices.foreach_get("normal", n)
        v, n = v.reshape(-1, 3), n.reshape(-1, 3)
        stone, snow, _, _ = sculpt.of(name, v)
        white = sculpt.smooth(-0.010, 0.010, stone - snow)
        thin = np.zeros(len(v))
        for deep, much in ((0.035, 0.45), (0.065, 0.35), (0.100, 0.20)):
            a, b, _, _ = sculpt.of(name, v - n * deep)
            thin += much * sculpt.smooth(-0.012, 0.012, np.minimum(a, b))
        near = cKDTree(v).query_ball_point(v, 0.07)
        thin = np.array([(thin * white)[k].mean() for k in near]) * white
        takes = sculpt.smooth(0.002, 0.020, stone) * white * (v[:, 2] < 0.10) * (n[:, 2] > 0.5) * (not name.startswith("fir"))
        layer = obj.data.color_attributes.new("Snow", "BYTE_COLOR", "POINT")
        # Written as it is: the glTF keeps it linear, and so does the game.
        layer.data.foreach_set("color", np.stack([white, np.clip(thin, 0, 1), takes, np.ones(len(v))], axis=1).astype(np.float32).ravel())
        obj.data.attributes.active_color_name = "Snow"
    bpy.ops.export_scene.gltf(filepath=os.path.join(out, "set.glb"), export_yup=True, export_animations=False, export_vertex_color="ACTIVE", export_materials="PLACEHOLDER")
    colour = picture(os.path.join(bakes, "colour.exr"))
    h, w = colour.shape[:2]
    for when, scale in SCALE.items():
        light = clean(picture(os.path.join(bakes, when + ".exr")), w, h) * colour[..., :3]
        print(when, [round(float(np.quantile(light[colour[..., 3] > 0], q)), 3) for q in (0.5, 0.95, 0.995)])
        light = np.clip(light / scale, 0, 1)
        srgb = np.where(light <= 0.0031308, light * 12.92, 1.055 * light ** (1 / 2.4) - 0.055)
        Image.fromarray(np.round(srgb[::-1] * 255).astype(np.uint8)).save(os.path.join(out, when + ".webp"), quality=88, method=6)
    tall = np.zeros((DOTS, DOTS * len(ORDER)), np.uint8)
    for i, name in enumerate(ORDER):
        v = np.load(os.path.join(folder, name + ".npz"))["v"]
        # The game's z goes down the picture.
        col, row = (np.clip(((q + 0.5) * DOTS).astype(int), 0, DOTS - 1) for q in (v[:, 0], -v[:, 1]))
        top = np.full((DOTS, DOTS), HEIGHT[0])
        np.maximum.at(top, (row, col), v[:, 2])
        tall[:, i * DOTS:(i + 1) * DOTS] = np.round(np.clip((top - HEIGHT[0]) / (HEIGHT[1] - HEIGHT[0]), 0, 1) * 255)
    Image.fromarray(tall).save(os.path.join(out, "heights.png"))


if __name__ == "__main__":
    what, rest = sys.argv[1], sys.argv[2:]
    if what == "bake":
        bake(*rest[:4], int(rest[4]) if len(rest) > 4 else 2048, int(rest[5]) if len(rest) > 5 else 32)
    else:
        {"low": low, "export": export}[what](*rest)
