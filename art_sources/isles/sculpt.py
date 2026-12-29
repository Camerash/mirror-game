"""Sculpts the isles: seven small islands in still water and the three bridges
between them, made as `../bridge/sculpt.py` makes the bridge, with the same stones
and snow. The islands and the bridges are two solids: the mirror changes only the
bridges, so each island is whole without one. PART in the environment says which.

    PART=land|bridges python make.py sculpt OUT.npz [grid]

x is the game's x, y is the game's -z, z is up. The camera looks from (+x, -y),
so (-1, 1) is up the picture and (1, 1) is to its right. The mirror stands on an
island from its left corner to its right corner.
"""
import importlib.util
import math
import os
import sys
from multiprocessing import Pool
import numpy as np
from skimage import measure

_spec = importlib.util.spec_from_file_location("bridge_sculpt", os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "bridge", "sculpt.py"))
_bridge = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(_bridge)
noise, fbm, smooth, smin, smax, box, bricks = (getattr(_bridge, k) for k in ("noise", "fbm", "smooth", "smin", "smax", "box", "bricks"))

PART = os.environ.get("PART", "land")
WATER = -0.66
STEP = 2.5           # from island to island
END = 0.50           # where a bridge begins, inside the shore
SPAN = 0.455         # half a bridge, to the outer face
RAIL = 0.400         # middle line of its parapets
GATE = 0.72          # the first and last post of a bridge
# Where each island is, whether the mirror can stand there, its boulders (from the
# middle: right and up on the map, and size) and its pines (the same, and height).
ISLANDS = {
    "start": ((0.0, 0.0), False, [(0.50, -0.36, 0.15), (0.60, -0.16, 0.09)], [(0.47, 0.44, 1.00)]),
    "first": ((-STEP, 0.0), True, [(-0.56, 0.10, 0.17), (-0.54, -0.16, 0.10), (0.30, -0.58, 0.11)], []),
    "side": ((0.0, STEP), False, [(-0.06, 0.57, 0.14), (0.52, -0.40, 0.12)], [(0.30, 0.34, 1.34), (0.56, -0.02, 0.86)]),
    "middle": ((-STEP, STEP), True, [(-0.58, 0.12, 0.13), (0.55, -0.50, 0.12)], []),
    "far": ((-STEP, 2 * STEP), False, [(0.55, -0.26, 0.13)], [(0.48, 0.42, 1.10), (0.06, 0.60, 0.72)]),
    "ring": ((-2 * STEP, STEP), False, [(-0.60, -0.28, 0.12), (-0.50, -0.50, 0.08)], [(-0.62, 0.14, 0.66)]),
    "top": ((-2 * STEP, 2 * STEP), False, [(0.48, 0.52, 0.13)], [(-0.24, 0.42, 1.28), (0.20, 0.58, 0.80), (-0.58, 0.10, 0.84)]),
}
# The bridges start here and go to the left of the map (-x).
SPANS = [(0.0, 0.0), (0.0, STEP), (-STEP, 2 * STEP)]
FIRST = 100          # the seed of the first bridge
# The middle of its rails is gone, on each side: where, and half of it. So her steps
# on it are seen, and its image is known by it, and by its lamp.
GONE = {-1: (1.22, 0.27), 1: (1.30, 0.34)}
LAMP_POST = (STEP - GATE, -1)


def rise(y):
    return np.zeros_like(np.asarray(y, dtype=np.float64))


def dome(du, dv, dz, half, tall, lumps):
    q = (np.abs(du / half) ** 3.0 + np.abs(dv / half) ** 3.0) ** (1 / 3.0) * (1 + 0.10 * lumps)
    return (np.sqrt(q ** 2 + (dz / tall) ** 2 * np.where(dz < 0, 9.0, 1.0)) - 1) * 0.09 + 0.006 * lumps


def post(du, dv, z, half, top):
    """A square post with panels, a cap and a low lid; `top` is the cap's middle."""
    au, av = np.abs(du), np.abs(dv)
    shaft = box((au, half), (av, half), (np.abs(z - top * 0.5 + 0.03), top * 0.5 + 0.03), r=0.014)
    for a, b in ((au, av), (av, au)):
        shaft = np.maximum(shaft, -box((np.abs(a - half - 0.007), 0.015), (b, half * 0.58), (np.abs(z - top * 0.45), top * 0.26), r=0.005))
    cap = box((au, half * 1.32), (av, half * 1.32), (np.abs(z - top), 0.030), r=0.016)
    lid = smax(np.maximum(au, av) + (z - top - 0.03) * 1.5 - half * 1.08, top - z, 0.01) * 0.6
    return np.minimum(np.minimum(shaft, cap), lid)


def rail_snow(across, z, along, heap, lumps, top=0.332):
    thick = 0.036 + 0.022 * heap + 0.012 * lumps
    broad = 0.057 + 0.012 * noise(along * 3.1 + 9, along * 0 + 2) + 0.008 * lumps
    q = np.abs(across / broad)
    return ((q ** 2.8 + (np.abs(z - top) / np.maximum(thick, 0.008)) ** 2.0 * np.where(z < top, 6.0, 1.0)) ** (1 / 2.4) - 1) * 0.040


def ground_snow(z, lie):
    return np.maximum(z - lie, -z - 0.06) * 0.9


def pine(u, v, z, tall, seed):
    """A young pine under snow: tiers of branches that hang at their ends."""
    r, a = np.hypot(u, v), np.arctan2(v, u)
    green = np.maximum(np.maximum(r - 0.034 * tall, z - 0.5 * tall), -z - 0.12)
    snow = np.full_like(r, 9.0)
    many = 6 if tall > 1.0 else 5
    lies = 0.020 + 0.050 * fbm(u * 5 + seed, v * 5, z * 4, octaves=3)
    needles = 0.022 * noise(u * 26, v * 26, z * 12 + seed) * smooth(1.02 * tall, 0.75 * tall, z)
    for i in range(many):
        f = i / (many - 1)
        low, high = tall * (0.14 + 0.60 * f), tall * (0.37 - 0.11 * f)
        wide = tall * (0.275 * (1 - f) ** 0.9 + 0.075)
        arms = 9 - i
        rim = 1 + 0.13 * np.cos(arms * a + seed * 1.7 + i * 2.1) + 0.12 * noise(a * 1.9 + i * 5, a * 0 + seed)

        def tier(up, more):
            q = r / (wide * rim)
            left = (low + high - up) / high
            top = np.maximum((q ** 1.15 - np.clip(left, 0, 1.0)) * wide * 0.66, -left * high)
            under = low + 0.14 * tall * (0.55 - q) * (1 - 0.5 * f) - up
            return np.maximum(top + more, under)
        green = smin(green, tier(z, 0.0) + needles, 0.012)
        snow = np.minimum(snow, tier(z - lies, 0.010) + 0.4 * needles)
    return green, snow


def island(u, v, z, seed, stands, boulders, pines, x, y):
    rough = fbm(x * 5, y * 5, z * 5, octaves=4)
    fine = noise(x * 34, y * 34, z * 34)
    lumps = fbm(x * 7, y * 7 + 9, octaves=3)
    drift = fbm(x * 1.7 + 3, y * 1.7, octaves=3)
    q = (np.abs(u) ** 2.7 + np.abs(v) ** 2.7) ** (1 / 2.7) + 1e-6
    side = np.arctan2(v, u)
    shore = 0.665 + 0.055 * noise(u / q * 1.7 + seed * 3.1, v / q * 1.7) + 0.020 * noise(u / q * 5 + seed, v / q * 5)

    def cliff(up):
        """Grown rock: beds that lie nearly level, cracked, wider toward the water."""
        lean = 0.16 * (u * math.cos(seed * 2.3) + v * math.sin(seed * 2.3))
        bed = up + lean + 0.07 * noise(x * 1.4, y * 1.4 + seed) + 0.022 * noise(x * 5, y * 5)
        edge, number = bricks(side * 0.70 + 0.22 * noise(up * 2.2 + seed, side * 1.6) + 0.35 * bed, bed + 0.10, 0.62, 0.34, seed + 3, 1.0)
        over = np.mod((bed + 0.10) / 0.34, 1.0)
        grow = 0.02 + 0.075 * smooth(-0.12, -0.36, up) + 0.120 * smooth(-0.34, -0.66, up)
        relief = (number - 0.5) * 0.13 - 0.040 * (1 - smooth(0.0, 0.050, edge)) + 0.050 * smooth(1.0, 0.30, over)
        facet = np.abs(noise(x * 2.3 + seed, y * 2.3, up * 1.7)) * 0.13 + np.abs(noise(x * 5.1, y * 5.1 + seed, up * 3.9)) * 0.055
        d = q - shore - grow - relief + facet - 0.045 - 0.050 * fbm(x * 2.6, y * 2.6, up * 3.2, octaves=3) - 0.012 * noise(x * 11, y * 11, up * 11)
        return np.maximum(d * 0.80, WATER - 0.35 - up), number, edge
    stone, number, edge = cliff(z)
    top = z + 0.030 - 0.018 * lumps
    stone = smax(stone, top, 0.045) - 0.010 * rough - 0.0015 * fine
    joint = (1 - smooth(0.0, 0.040, edge)) * smooth(-0.02, -0.08, z) * 0.6
    number = np.clip(0.25 + 0.45 * number + 0.25 * rough, 0, 1)
    snow = np.maximum(cliff(z - 0.050 - 0.030 * lumps)[0] + 0.030 + 0.024 * smooth(-0.1, 0.35, noise(x * 3.1, y * 3.1, z * 2.0)), z + 0.02)
    for a, b, size in boulders:
        def lump(up):
            flat = np.sqrt((u - a) ** 2 + (v - b) ** 2 + ((up - size * 0.25) * 1.25) ** 2)
            return flat - size + size * 0.55 * fbm((u + seed) * 0.42 / size, v * 0.42 / size, up * 0.5 / size, octaves=3)
        here = lump(z)
        number = np.where(here < stone, 0.45 + 0.4 * noise(x * 3, y * 3, z * 3), number)
        joint = np.where(here < stone, 0, joint)
        stone = smin(stone, here, 0.02)
        snow = smin(snow, lump(z - 0.045 - 0.02 * lumps) + 0.008, 0.012)
    # Deep snow, round at the shore, where it hangs over a little.
    far, right = (v - u) / math.sqrt(2), (u + v) / math.sqrt(2)
    lie = 0.034 + 0.030 * drift + 0.014 * lumps + 0.030 * smooth(0.25, 0.62, q)
    if stands:
        # One long flat stone, swept, lies where the mirror can stand.
        sill = smax(np.abs(far + 0.008 * noise(right * 5, right * 0 + seed)) - 0.082, np.abs(right) - 0.520, 0.02)
        slab = np.maximum(smax(sill, z - 0.016 - 0.004 * rough, 0.012), -z - 0.12)
        number = np.where(slab < stone, 0.92, number)
        joint = np.where(slab < stone, 0, joint)
        stone = np.minimum(stone, slab)
        bare = smooth(0.075, 0.0, sill + 0.018 * lumps)
        lie = lie * (1 - bare) + bare * (-0.012 + 0.012 * lumps)
    if seed == 5:
        # The gold ring lies open in a swept round.
        r = np.hypot(u, v)
        bare = smooth(0.560, 0.500, r + 0.02 * lumps)
        lie = lie * (1 - bare) + bare * (-0.030 + 0.012 * lumps)
        paved = np.maximum(np.maximum(z - 0.004 - 0.008 * rough, r - 0.53), -z - 0.14)
        e_p, n_p = bricks(side * (np.floor(r / 0.185) + 0.5) * 0.185, r, 0.27, 0.185, 15, 0.40)
        paved = paved + 0.030 * (1 - smooth(0.0, 0.022, e_p))
        number = np.where(paved < stone, 0.30 + 0.55 * n_p, number)
        joint = np.where(paved < stone, 1 - smooth(0.0, 0.030, e_p), joint)
        stone = np.minimum(stone, paved)
    blanket = smax(z - lie, (q - shore - 0.050 - 0.020 * lumps) * 0.9, 0.075)
    snow = smin(snow, np.maximum(blanket, -z - 0.085 - 0.03 * lumps) * 0.9, 0.018)
    needle = np.zeros_like(u)
    for index, (a, b, tall) in enumerate(pines):
        green, white = pine(u - a, v - b, z, tall, seed * 3 + index)
        needle = np.where(green < stone, 1.0, needle)
        joint = np.where(green < stone, 0, joint)
        number = np.where(green < stone, 0.5, number)
        stone = np.minimum(stone, green)
        snow = np.minimum(snow, white)
    return stone, snow, number, joint - needle


def span(s, t, z, seed, x, y):
    """A bridge from the middle of an island (s from 0) to the next."""
    side = np.where(t > 0, 1, -1)
    at = np.abs(t)
    rough = fbm(x * 5, y * 5, z * 5, octaves=4)
    fine = noise(x * 34, y * 34, z * 34)
    lumps = fbm(x * 7, y * 7 + 9, octaves=3)
    drift = fbm(x * 1.7 + 3, y * 1.7, octaves=3)
    main, base, k = _intrados(s, HOLE, -0.29, STEP * 0.5)
    arch = main(z)
    edge, number = bricks(s + side * 0.13, z, 0.30, 0.165, seed + 3)
    angle = np.arctan2((z - base) / k, s - STEP * 0.5)
    e_ring, n_ring = bricks(angle * HOLE * 1.10, arch * 0 + 0.5, 0.165, 1.0, seed + 5, 0.12)
    in_ring = arch < 0.15
    edge = np.where(in_ring, np.minimum(e_ring, np.abs(0.15 - arch)), edge)
    number = np.where(in_ring, n_ring, number)
    relief = -0.028 * (1 - smooth(0.0, 0.024, edge)) + (number - 0.5) * 0.022 + np.where(in_ring, 0.018, 0) + rough * 0.016 + fine * 0.003
    joint = 1 - smooth(0.0, 0.032, edge)
    ends = np.maximum(END - s, s - STEP + END)
    body = smax(at - (SPAN + relief), z + 0.03, 0.02)
    body = np.maximum(np.maximum(smax(body, -arch, 0.015), WATER - 0.35 - z), ends)
    e_s, _ = bricks(s + side * 0.2, z * 0 + 0.5, 0.40, 1.0, seed + 21, 0.1)
    course = box((np.abs(at - SPAN + 0.02), 0.105), (np.abs(z + 0.062), 0.040), r=0.014) + 0.011 * (1 - smooth(0, 0.014, e_s)) + rough * 0.008
    body = np.minimum(body, np.maximum(course, ends))
    e_p, n_p = bricks(t + 0.07, s + 0.02 * noise(x * 4, y * 4), 0.27, 0.215, seed + 11, 0.42)
    slab = z - (-0.012 + (n_p - 0.5) * 0.018 - 0.034 * (1 - smooth(0.0, 0.022, e_p)) + rough * 0.007 + fine * 0.0016)
    paving = np.maximum(np.maximum(np.maximum(slab, at - SPAN + 0.09), -z - 0.14), ends)
    number = np.where(paving < body, n_p, number)
    joint = np.where(paving < body, 1 - smooth(0.0, 0.030, e_p), joint)
    stone = np.minimum(body, paving)
    along = np.maximum(GATE - s, s - STEP + GATE)
    plinth = np.maximum(box((np.abs(at - RAIL), 0.062), (np.abs(z - 0.035), 0.035), r=0.012), along)
    gone = np.where(side < 0, GONE[-1][1] - np.abs(s - GONE[-1][0]), GONE[1][1] - np.abs(s - GONE[1][0])) + 0.07 * noise(z * 9, x * 9 + 2, y * 3) if seed == FIRST else -9.0
    rail = np.maximum(np.maximum(box((np.abs(at - RAIL), 0.056), (np.abs(z - 0.305), 0.031), r=0.017), along), gone)
    trim = np.minimum(plinth, rail)
    heap = noise(s * 1.9 + seed, side * 4.0)
    snow = np.maximum(np.maximum(rail_snow(at - RAIL, z, s + side * 4 + seed, heap, lumps), along + 0.03), gone + 0.02)
    if seed == FIRST:
        snow = np.minimum(snow, np.maximum(rail_snow(at - RAIL, z, s + 2, heap, lumps, 0.084), 0.03 - gone))
    for g in (GATE, STEP - GATE):
        trim = np.minimum(trim, post(s - g, at - RAIL, z, 0.070, 0.38))
        snow = smin(snow, dome(s - g, at - RAIL, z - 0.406, 0.096, 0.050, lumps), 0.012)
    trim = trim + rough * 0.010 + fine * 0.0015
    number = np.where(trim < stone, 0.5 + 0.3 * noise(x * 1.3, y * 1.3, z * 0 + 4), number)
    joint = np.where(trim < stone, 0, joint)
    stone = np.minimum(stone, trim)
    worn = np.exp(-((t - 0.05 * np.sin(s * 3.0 + seed)) / 0.17) ** 2)
    patch = fbm(x * 1.1 + 7, y * 1.35 + 2, octaves=4)
    bare = np.clip(worn * (0.55 + 0.45 * smooth(-0.16, 0.16, patch + 0.10)) * 1.15, 0, 1)
    if seed == FIRST:
        # Fresh snow from side to side: it keeps her steps, and so does its image.
        bare = bare * 0.0
    lie = (0.024 + 0.030 * drift + 0.013 * lumps + 0.042 * smooth(0.20, 0.36, at)) * (1 - bare) + bare * (-0.024 + 0.010 * lumps)
    ground = np.maximum(np.maximum(ground_snow(z, lie), at - SPAN + 0.08), ends)
    slid = smooth(-0.62, 0.62, noise(s * 1.55 + 3, side * 7.0 + seed) + 0.45 * noise(s * 5.1, side * 3.0) + 0.10)
    ledge = np.maximum(np.abs(at - SPAN - 0.04 + 0.010 * lumps) - 0.022 - 0.028 * slid, 0)
    high = 0.006 + 0.032 * slid + 0.010 * drift + 0.008 * lumps
    ledge = np.sqrt(ledge ** 2 + np.maximum(z + 0.026 - high * 0.4, 0) ** 2 * 1.6) - high * 0.62 - 0.046 * (slid - 0.42)
    snow = smin(snow, ground, 0.010)
    snow = smin(snow, np.maximum(np.maximum(ledge, -z - 0.075), ends) * 0.8, 0.014)
    return stone, snow, number, joint


HOLE = 0.60          # half the opening of an arch


def _intrados(s, half, crown, middle):
    base = WATER - 0.12
    k = (crown - base) / half
    return lambda z: (np.sqrt((s - middle) ** 2 + ((z - base) / k) ** 2) - half) * min(1.0, k), base, k


def pieces():
    """Each part: its bounds, and what makes it."""
    out = []
    if PART == "land":
        for seed, ((px, py), stands, boulders, pines) in enumerate(ISLANDS.values()):
            out.append(((px - 1.10, py - 1.10, px + 1.10, py + 1.10), lambda x, y, z, px=px, py=py, seed=seed, s=stands, b=boulders, p=pines: island(x - px, y - py, z, seed, s, b, p, x, y)))
    else:
        for i, (px, py) in enumerate(SPANS):
            out.append(((px - STEP + 0.35, py - 0.75, px - 0.35, py + 0.75), lambda x, y, z, px=px, py=py, i=i: span(px - x, py - y, z, FIRST + i * 7, x, y)))
    return out


PIECES = pieces()


def field(x, y, z):
    """Returns (stone distance, snow distance, number of the stone, depth in a joint)."""
    shape = x.shape
    x, y, z = x.ravel(), y.ravel(), z.ravel()
    stone, snow = np.full(len(x), 0.5, np.float32), np.full(len(x), 0.5, np.float32)
    number, joint = np.full(len(x), 0.5, np.float32), np.zeros(len(x), np.float32)
    for (x0, y0, x1, y1), make in PIECES:
        near = np.nonzero((x > x0) & (x < x1) & (y > y0) & (y < y1))[0]
        if not len(near):
            continue
        a, b, n, j = make(x[near], y[near], z[near])
        ours = a < stone[near]
        number[near] = np.where(ours, n, number[near])
        joint[near] = np.where(ours, j, joint[near])
        stone[near] = np.minimum(a, stone[near])
        snow[near] = smin(b, snow[near], 0.02)
    return tuple(v.reshape(shape) for v in (stone, snow, number, joint))


def block(job):
    xs, ys, zs, grid = job
    X, Y, Z = (v.astype(np.float32) for v in np.meshgrid(xs, ys, zs, indexing="ij"))
    stone, snow, _, _ = field(X, Y, Z)
    d = smin(stone, snow, 0.010)
    if d.min() > 0 or d.max() < 0:
        return None
    v, f, _, _ = measure.marching_cubes(d, 0.0, spacing=(grid,) * 3)
    return v + np.array([xs[0], ys[0], zs[0]]), f


def points_of(v):
    return field(*(v[:, i].astype(np.float32) for i in range(3)))


def build(path, grid):
    lo, hi = np.array([-2 * STEP - 1.15, -1.75, WATER - 0.4]), np.array([1.75, 2 * STEP + 1.15, 1.55 if PART == "land" else 0.74])
    xs, ys, zs = (np.arange(lo[i], hi[i] + grid, grid) for i in range(3))
    size = 40
    jobs = []
    for i in range(0, len(xs) - 1, size):
        for j in range(0, len(ys) - 1, size):
            a, b = xs[i:i + size + 1], ys[j:j + size + 1]
            if any(a[-1] > x0 and a[0] < x1 and b[-1] > y0 and b[0] < y1 for (x0, y0, x1, y1), _ in PIECES):
                jobs.append((a, b, zs, grid))
    parts, shift = [], 0
    with Pool(4) as pool:
        for made in pool.imap(block, jobs):
            if made is not None:
                parts.append((made[0], made[1] + shift))
                shift += len(made[0])
    v = np.concatenate([p[0] for p in parts]).astype(np.float32)
    f = np.concatenate([p[1] for p in parts])
    key = np.round(v / (grid * 1e-2)).astype(np.int64)
    _, first, back = np.unique(key, axis=0, return_index=True, return_inverse=True)
    v, f = v[first], back.reshape(-1)[f]
    f = f[(f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 0] != f[:, 2])]
    stone, snow, number, joint = points_of(v)
    mask = smooth(-0.012, 0.010, stone - snow)
    np.savez(path, v=v, f=f, snow=mask.astype(np.float32), number=number.astype(np.float32), joint=joint.astype(np.float32))
    print("sculpt", len(v), "points", len(f), "faces")
