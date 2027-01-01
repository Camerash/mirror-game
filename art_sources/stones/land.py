"""One whole bank of snowy land for each stage, with a soft shore: no tiles.

    python land.py sculpt N WORK          hi and low shapes
    python land.py bake N WORK colour|dusk|morning_z|morning_x [size] [samples]
    python land.py export N WORK OUT
    python land.py far N OUT               only landN_far.exr, from OUT/landN_map.png

The trees throw their shade on it, so a bake needs FIRS, the folder that
`python sculpt.py FOLDER` wrote, and the door, too (`door.py sculpt FOLDER`).

x is the game's x, y its -z. The places of the grid keep their middles; the shore goes
its own way round them. A place to stand on has a shallow hollow, like an old step under
new snow. The picture is the land from above; the wall is laid out round the shore."""
import json, os, sys
import numpy as np
from scipy.ndimage import map_coordinates, gaussian_filter
from skimage import measure
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import make                                   # noqa: E402
sculpt = make.sculpt
noise, fbm, smooth, smin, smax, bricks, signed = (getattr(sculpt, k) for k in ("noise", "fbm", "smooth", "smin", "smax", "bricks", "signed"))
WATER, STEP, PAD, EDGE = sculpt.WATER, 0.01, 1.0, 0.085
LIP = 0.080


class Land:
    def __init__(self, n):
        stage = json.load(open(os.path.join(HERE, "..", "..", "stones", "stages.json")))["stages"][n - 1]
        rows = stage["map"]
        self.n, self.w, self.h = n, len(rows[0]), len(rows)
        self.door = stage.get("door")
        # Where a door leads out there is snow, and no paving for a ring.
        self.cells = {(x, -z): ("#" if k == "*" and self.door else k) for z, row in enumerate(rows) for x, k in enumerate(row) if k in "@*#T"}
        self.low = np.array([-0.5 - PAD, 0.5 - self.h - PAD])
        self.size = np.array([self.w + 2 * PAD, self.h + 2 * PAD])
        nx, ny = np.round(self.size / STEP).astype(int)
        x = self.low[0] + (np.arange(nx) + 0.5) * STEP
        y = self.low[1] + (np.arange(ny) + 0.5) * STEP
        x, y = np.meshgrid(x, y, indexing="ij")
        full = np.zeros((nx, ny), bool)
        for cx, cy in self.cells:
            full |= (np.abs(x - cx) <= 0.5) & (np.abs(y - cy) <= 0.5)
        d = signed(full, STEP) + EDGE
        # Round, also where no bank is two places wide.
        soft = 0.62 if (d < -0.62).any() else 0.40
        d = signed(d < -soft, STEP) - soft
        d = signed(d < 0.42, STEP) + 0.42
        seed = stage.get("seed", n)      # another number, another shore
        s = seed * 7.3
        # The shore swells and draws in, but it always keeps the middles of the places.
        d = d + 0.270 * noise(x * 0.80 + s, y * 0.80 + 1.7) + 0.02 + 0.050 * noise(x * 2.3, y * 2.3 + s) + 0.012 * noise(x * 6.0 + s, y * 6.0)
        for (cx, cy), k in self.cells.items():
            d = smin(d, np.hypot(x - cx, y - cy) - (0.455 if k == "*" else 0.33), 0.10)
            # Neighbours are always joined by land, never by a thread.
            for ax, ay in ((1, 0), (0, 1)):
                if (cx + ax, cy + ay) in self.cells:
                    along = np.clip((x - cx) * ax + (y - cy) * ay, 0, 1)
                    d = smin(d, np.hypot(x - cx - ax * along, y - cy - ay * along) - 0.355 + 0.09 * noise(x * 1.1 + s, y * 1.1 + 8), 0.16)
        d = signed(d < 0.32, STEP) + 0.32
        wide = signed(signed(full, STEP) < 0.40, STEP) + 0.40 - 0.045
        d = smax(d, wide, 0.05)
        if self.door:
            # A door is wider than a place: the shore goes round its foot.
            angle = self.door[2] * np.pi / 2
            ax, ay = np.cos(angle), np.sin(angle)
            along = np.clip((x - self.door[0]) * ax + (y + self.door[1]) * ay, -0.52, 0.52)
            d = smin(d, np.hypot(x - self.door[0] - ax * along, y + self.door[1] - ay * along) - 0.37 + 0.05 * noise(x * 1.7 + s, y * 1.7), 0.18)
        # Two places that only touch at a corner are not joined.
        for cx, cy in self.cells:
            for a in (-1, 1):
                if (cx + a, cy + 1) in self.cells and (cx + a, cy) not in self.cells and (cx, cy + 1) not in self.cells:
                    d = smax(d, 0.17 - np.hypot(x - cx - a * 0.5, y - cy - 0.5), 0.10)
        self.d = gaussian_filter(signed(d < 0, STEP), 2.0).astype(np.float32)
        gx, gy = np.gradient(gaussian_filter(self.d, 4.0), STEP)
        many = np.maximum(np.hypot(gx, gy), 1e-4)
        self.out = np.stack([gx / many, gy / many]).astype(np.float32)
        drift = fbm(x * 0.85 + s, y * 0.85 + 3, octaves=3)
        lumps = fbm(x * 3.3, y * 3.3 + s, octaves=3)
        top = 0.036 + 0.044 * smooth(0.02, 0.42, -self.d) + 0.034 * drift + 0.007 * lumps
        rng = np.random.default_rng(seed)
        self.bare = np.zeros_like(x)
        for (cx, cy), k in self.cells.items():
            jx, jy, turn = rng.uniform(-0.08, 0.08), rng.uniform(-0.08, 0.08), rng.uniform(0, np.pi)
            u, v = x - cx - jx, y - cy - jy
            if k == "*":
                r = np.hypot(x - cx, y - cy)
                bare = smooth(0.40, 0.325, r + 0.010 * lumps)
                top = top * (1 - smooth(0.60, 0.36, r)) + 0.024 * smooth(0.60, 0.36, r)
                self.bare = np.maximum(self.bare, bare)
            elif k == "T":
                top = top + 0.016 * np.exp(-(u ** 2 + v ** 2) / 0.10)
            else:
                a, b = u * np.cos(turn) + v * np.sin(turn), v * np.cos(turn) - u * np.sin(turn)
                q = np.hypot(a / rng.uniform(0.19, 0.25), b / rng.uniform(0.14, 0.19)) + 0.25 * lumps
                q = np.maximum(q, 0)
                top = top - rng.uniform(0.020, 0.032) * np.exp(-0.9 * q ** 2.4)
        self.top = smax(top, np.full_like(top, 0.010), 0.012).astype(np.float32)
        self.high = 0.15
        if self.door:
            import door
            u, v = x - self.door[0], y + self.door[1]
            self.top = self.top + door.drift(u * ay - v * ax, u * ax + v * ay).astype(np.float32)
            self.high = 0.34

    def look(self, table, x, y):
        return map_coordinates(table, [(x - self.low[0]) / STEP - 0.5, (y - self.low[1]) / STEP - 0.5], order=1, mode="nearest")

    def of(self, v):
        x, y, z = (v[:, i].astype(np.float32) for i in range(3))
        d, top, bare = self.look(self.d, x, y), self.look(self.top, x, y), self.look(self.bare, x, y)
        rough = fbm(x * 4.5, y * 4.5, z * 9, octaves=4)
        fine = noise(x * 30, y * 30, z * 42)
        # Rock in flat, worn layers, a little wider at the water.
        bend = z + 0.018 * noise(x * 1.6, y * 1.6 + 5)
        each = np.floor(bend / 0.058)
        layer = np.mod(np.sin(each * 12.9898 + 4.1) * 43758.5453, 1.0)
        gap = np.abs(np.mod(bend / 0.058, 1.0) - 0.5)
        crack = smooth(0.40, 0.48, gap)
        wall = d + 0.056 - 0.075 * smooth(-0.05, -0.30, z) - 0.020 * (layer - 0.5) + 0.012 * crack + 0.026 * rough + 0.003 * fine
        stone = smax(wall, z + 0.012, 0.03)
        number = np.clip(0.35 + 0.35 * layer + 0.30 * rough, 0, 1)
        dark = crack * 0.7 + 0.3 * smooth(0.1, -0.5, rough)
        for (cx, cy), k in self.cells.items():
            if k != "*":
                continue
            u, w = x - cx, y - cy
            r = np.hypot(u, w)
            paved = np.maximum(np.maximum(z - 0.004 - 0.006 * rough, r - 0.345), -z - 0.12)
            edge, m = bricks(np.arctan2(w, u) * (np.floor(r / 0.115) + 0.5) * 0.115, r, 0.17, 0.115, 15, 0.4)
            paved = paved + 0.02 * (1 - smooth(0, 0.016, edge))
            stone = np.where(r < 0.345, np.maximum(stone, z + 0.03), stone)
            number = np.where(paved < stone, 0.3 + 0.5 * m, number)
            dark = np.where(paved < stone, 1 - smooth(0, 0.022, edge), dark)
            stone = np.minimum(stone, paved)
        lie = top * (1 - bare) - 0.06 * bare
        lip = d + 0.012 * noise(x * 5, y * 5)
        hang = -z - 0.055 - 0.034 * noise(x * 2.3 + 3, y * 2.3) - 0.012 * noise(x * 9, y * 9)
        snow = smax(smax(z - lie, lip, LIP), hang, 0.022) * 0.9
        return stone, snow, number, dark

    def solid(self, v):
        stone, snow, _, _ = self.of(v)
        return smin(stone, snow, 0.008)

    def mesh(self, g):
        lo = np.array([min(c[0] for c in self.cells) - 0.62, min(c[1] for c in self.cells) - 0.62, -0.36])
        hi = np.array([max(c[0] for c in self.cells) + 0.62, max(c[1] for c in self.cells) + 0.62, self.high])
        if self.door:
            at = np.array([self.door[0], -self.door[1]])
            lo[:2], hi[:2] = np.minimum(lo[:2], at - 1.02), np.maximum(hi[:2], at + 1.02)
        axes = [np.arange(a, b, g, dtype=np.float32) for a, b in zip(lo, hi)]
        out = []
        for part in np.array_split(axes[0], max(1, len(axes[0]) // 60)):
            x, y, z = np.meshgrid(part, axes[1], axes[2], indexing="ij")
            out.append(self.solid(np.stack([x.ravel(), y.ravel(), z.ravel()], 1)).reshape(x.shape))
        v, f, _, _ = measure.marching_cubes(np.concatenate(out), 0.0, spacing=(g,) * 3)
        return (v + lo).astype(np.float32), f

    def uv(self, v):
        x, y, z = v.T
        d = self.look(self.d, x, y)
        near = smooth(-0.14, -0.03, d)
        far = np.maximum(0.03 - z, 0) * 1.10 * near
        px, py = x + self.look(self.out[0], x, y) * far, y + self.look(self.out[1], x, y) * far
        return np.stack([(px - self.low[0]) / self.size[0], (py - self.low[1]) / self.size[1]], 1).astype(np.float32)

    def ways(self, v, e=0.006):
        n = np.stack([self.solid(v + np.eye(3, dtype=np.float32)[i] * e) - self.solid(v - np.eye(3, dtype=np.float32)[i] * e) for i in range(3)], 1)
        return (n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-6)).astype(np.float32)


def names(n, work):
    return os.path.join(work, f"land{n}_")


def even(v, f, times=4):
    """Takes the teeth off thin edges, which so few points cannot follow."""
    from scipy.sparse import coo_matrix
    pairs = np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]])
    pairs = np.unique(np.concatenate([pairs, pairs[:, ::-1]]), axis=0)
    near = coo_matrix((np.ones(len(pairs)), (pairs[:, 0], pairs[:, 1])), shape=(len(v), len(v))).tocsr()
    many = np.asarray(near.sum(axis=1)).ravel()[:, None]
    for _ in range(times):
        for much in (0.50, -0.52):          # in, and out again, so that it does not shrink
            v = v + much * (near @ v / many - v)
    return v.astype(np.float32)


def do_sculpt(n, work):
    land, at = Land(n), names(n, work)
    v, f = land.mesh(0.015)
    stone, snow, number, joint = land.of(v)
    np.savez(at + "hi.npz", v=v, f=f, snow=smooth(-0.010, 0.008, stone - snow).astype(np.float32), number=number.astype(np.float32), joint=joint.astype(np.float32))
    v, f = land.mesh(0.034)
    v = even(v, f)
    f = f[~(v[f][:, :, 2] < WATER - 0.07).all(axis=1)]
    keep = np.unique(f)
    back = np.full(len(v), -1)
    back[keep] = np.arange(len(keep))
    v, f = v[keep], back[f]
    np.savez(at + "low.npz", v=v, f=f, n=land.ways(v), uv=land.uv(v))
    print("land", n, "cells", len(land.cells), "low", len(f), "faces")


def laid(kit, name, v, f, uv=None, n=None):
    obj = kit.mesh_object(name, v, f)
    if uv is not None:
        obj.data.uv_layers.new(name="UVMap").data.foreach_set("uv", uv[f.ravel()].astype(np.float32).ravel())
    if n is not None:
        obj.data.normals_split_custom_set_from_vertices(n)
    return obj


def do_bake(n, work, when, size=1536, samples=48):
    kit, bpy, land, at = make.kit, make.bpy, Land(n), names(n, work)
    scene = kit.fresh()
    q = np.load(at + "hi.npz")
    hi = [laid(kit, "Hi", q["v"], q["f"])]
    for key in ("snow", "number", "joint"):
        kit.attribute(hi[0], key, q[key])
    for (cx, cy), k in land.cells.items():
        if k == "T":
            q = np.load(os.path.join(os.environ["FIRS"], f"fir{(cx - cy) % 2}.npz"))
            fir = laid(kit, "Fir", q["v"], q["f"])
            for key in ("snow", "number", "joint"):
                kit.attribute(fir, key, q[key])
            fir.location = (cx, cy, 0.03)
            fir.data.materials.append(None)
            hi.append(fir)
    if land.door:
        q = np.load(os.path.join(os.environ["FIRS"], "door.npz"))
        door = laid(kit, "Door", q["v"], q["f"])
        for key in ("snow", "number", "joint"):
            kit.attribute(door, key, q[key])
        door.location, door.rotation_euler = (land.door[0], -land.door[1], 0.02), (0, 0, (land.door[2] - 1) * np.pi / 2)
        door.data.materials.append(None)
        hi.append(door)
    stone = kit.stone_and_snow()
    for obj in hi:
        obj.data.materials.clear()
        obj.data.materials.append(stone)
    kit.water(scene)
    kit.light(scene, "dusk" if when == "colour" else when)
    if when != "colour":
        kit.plain_stone()
    q = np.load(at + "low.npz")
    low = laid(kit, "Low", q["v"], q["f"], q["uv"], q["n"])
    image = bpy.data.images.new("bake", size, int(size * land.size[1] / land.size[0]), float_buffer=True, alpha=True)
    m = bpy.data.materials.new("Low")
    m.use_nodes = True
    slot = m.node_tree.nodes.new("ShaderNodeTexImage")
    slot.image = image
    m.node_tree.nodes.active = slot
    low.data.materials.clear()
    low.data.materials.append(m)
    for ray in ("diffuse", "glossy", "transmission", "shadow", "volume_scatter"):
        setattr(low, "visible_" + ray, False)
    bpy.ops.object.select_all(action="DESELECT")
    hi[0].select_set(True)
    low.select_set(True)
    bpy.context.view_layer.objects.active = low
    scene.cycles.samples, scene.cycles.use_adaptive_sampling = samples, False
    scene.cycles.max_bounces, scene.cycles.diffuse_bounces = 5, 4
    scene.render.threads_mode, scene.render.threads = "FIXED", int(os.environ.get("THREADS", "4"))
    how = scene.render.bake
    how.use_selected_to_active, how.cage_extrusion, how.max_ray_distance, how.margin = True, 0.03, 0.08, 8
    bpy.ops.object.bake(type="DIFFUSE", pass_filter={"COLOR"} if when == "colour" else {"DIRECT", "INDIRECT"})
    image.filepath_raw, image.file_format = os.path.abspath(at + when + ".exr"), "OPEN_EXR"
    image.save()
    print("bake", n, when, flush=True)


def do_export(n, work, out):
    from PIL import Image
    from scipy.spatial import cKDTree
    kit, bpy, land, at = make.kit, make.bpy, Land(n), names(n, work)
    kit.fresh()
    q = np.load(at + "low.npz")
    v, f, ways, uv = q["v"], q["f"], q["n"], q["uv"]
    stone, snow, _, _ = land.of(v)
    white = smooth(-0.010, 0.010, stone - snow)
    thin = np.zeros(len(v))
    for deep, much in ((0.035, 0.45), (0.065, 0.35), (0.100, 0.20)):
        thin += much * smooth(-0.012, 0.012, land.solid(v - ways * deep))
    near = cKDTree(v).query_ball_point(v, 0.07)
    thin = np.array([(thin * white)[k].mean() for k in near]) * white
    takes = smooth(0.002, 0.020, stone) * white * (ways[:, 2] > 0.6)
    made = laid(kit, "land", v, f, uv, ways)
    made.data.materials.append(bpy.data.materials.new("Set"))
    layer = made.data.color_attributes.new("Snow", "BYTE_COLOR", "POINT")
    layer.data.foreach_set("color", np.stack([white, np.clip(thin, 0, 1), takes, np.ones(len(v))], 1).astype(np.float32).ravel())
    made.data.attributes.active_color_name = "Snow"
    name = os.path.join(out, f"land{n}")
    bpy.ops.export_scene.gltf(filepath=name + ".glb", export_yup=True, export_animations=False, export_vertex_color="ACTIVE", export_materials="PLACEHOLDER")
    colour = make.picture(at + "colour.exr")
    h, w = colour.shape[:2]
    for when, scale in make.SCALE.items():
        light = make.clean(make.picture(at + when + ".exr"), w, h) * colour[..., :3]
        known = colour[..., 3] > 0
        print(n, when, [round(float(np.quantile(light[known], k)), 3) for k in (0.5, 0.95, 0.995)])
        light = np.clip(light / scale, 0, 1)
        srgb = np.where(light <= 0.0031308, light * 12.92, 1.055 * light ** (1 / 2.4) - 0.055)
        Image.fromarray(np.round(srgb[::-1] * 255).astype(np.uint8)).save(name + "_" + when + ".webp", quality=90, method=5)
    # From above: how far inside the shore, and how high the snow is. The game's z goes down.
    k = 4
    flat = [np.clip(t, 0, 1)[k // 2::k, k // 2::k].T[::-1] for t in (0.5 - land.d, (np.where(land.bare > 0.5, 0.006, land.top) + 0.05) / 0.25)]
    Image.fromarray(np.round(np.dstack(flat + [flat[0] * 0]) * 255).astype(np.uint8)).save(name + "_map.png")
    far(bpy, flat[0], name + "_far.exr")


def far(bpy, inside, out, room=3, dots=25):
    """How far the water is from the shore, in places, for the lines of the lake. It is
    softer farther out, and it needs halves: in bytes the lines would have steps."""
    land = np.pad(inside, room * dots) > 0.5
    d = signed(land, 1.0 / dots)
    near, mid, wide = (gaussian_filter(d, s * dots) for s in (0.06, 0.20, 0.42))
    a, b = np.clip(d / 0.35, 0, 1), np.clip((d - 0.35) / 0.8, 0, 1)
    d = (near * (1 - a) + a * (mid * (1 - b) + wide * b))[::2, ::2].astype(np.float32)
    image = bpy.data.images.new("far", d.shape[1], d.shape[0], float_buffer=True, alpha=False)
    image.colorspace_settings.name = "Non-Color"
    image.pixels.foreach_set(np.dstack([d, d, d, d * 0 + 1])[::-1].astype(np.float32).ravel())
    scene = bpy.context.scene
    how = scene.render.image_settings
    how.file_format, how.color_mode, how.color_depth, how.exr_codec = "OPEN_EXR", "BW", "16", "ZIP"
    scene.view_settings.view_transform = "Raw"
    image.save_render(os.path.abspath(out), scene=scene)


def do_far(n, out):
    from PIL import Image
    name = os.path.join(out, f"land{n}")
    far(make.bpy, np.asarray(Image.open(name + "_map.png").convert("RGB"))[..., 0] / 255.0, name + "_far.exr")


if __name__ == "__main__":
    what, n, rest = sys.argv[1], int(sys.argv[2]), sys.argv[3:]
    {"sculpt": do_sculpt, "bake": do_bake, "export": do_export, "far": do_far}[what](n, *[int(r) if r.isdigit() else r for r in rest])
