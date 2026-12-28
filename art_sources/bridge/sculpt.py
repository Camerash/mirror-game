"""Sculpts the broken bridge as one solid shape and writes it as a mesh.

    python sculpt.py OUT.npz [grid]

The bridge runs along +y and is broken at y = 0, where the mirror stands. Its
reflection in that plane makes it whole. x is across, z is up. The deck rises
to the break along `rise`; the game puts her feet on the same curve
(`"rise"` in the level file). Needs numpy, scipy and scikit-image.
"""
import math
import sys
from multiprocessing import Pool
import numpy as np
from skimage import measure

WATER = -1.7
LENGTH = 4.6
DROP = 0.9
HALF = 0.84          # outer face of the walls
RAIL_X = 0.755       # middle line of the parapets
POSTS = {-1: (-0.62, -2.02, -3.42), 1: (-1.75, -3.15, -4.45)}
RAIL_END = {-1: -0.55, 1: -0.40}
SPAN = 2.55          # half the span of the broken arch


def rise(y):
    return -DROP * (np.minimum(np.abs(y), 6.0) / LENGTH) ** 2


# ---- noise -------------------------------------------------------------
def _hash(*c):
    h = np.zeros_like(c[0], dtype=np.uint32)
    for k, v in zip((374761393, 668265263, 2147483647 // 3), c):
        h = (h ^ (v.astype(np.int64) * k).astype(np.uint32)) * np.uint32(1274126177)
        h ^= h >> np.uint32(13)
    return (h & np.uint32(0xFFFFFF)).astype(np.float32) / float(0xFFFFFF)


def noise(*p):
    i = [np.floor(v) for v in p]
    f = [(v - k).astype(np.float32) for v, k in zip(p, i)]
    f = [v * v * (3 - 2 * v) for v in f]
    out = 0.0
    for corner in range(1 << len(p)):
        w, c = 1.0, []
        for a in range(len(p)):
            bit = corner >> a & 1
            w = w * (f[a] if bit else 1 - f[a])
            c.append(i[a] + bit)
        out = out + w * _hash(*c)
    return out * 2 - 1


def fbm(*p, octaves=4, gain=0.5):
    total, size, norm = 0.0, 1.0, 0.0
    for o in range(octaves):
        total = total + size * noise(*[v * 2.0 ** o + 17.3 * o for v in p])
        norm += size
        size *= gain
    return total / norm


def smooth(a, b, v):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def smin(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b * (1 - h) + a * h - k * h * (1 - h)


def smax(a, b, k):
    return -smin(-a, -b, k)


def box(*pairs, r=0.0):
    """Distance to a box; each pair is (|distance from its middle|, half size)."""
    q = [d - h + r for d, h in pairs]
    out = np.sqrt(sum(np.maximum(v, 0) ** 2 for v in q)) + np.minimum(np.maximum.reduce(q), 0)
    return out - r


# ---- stones ------------------------------------------------------------
def bricks(u, v, w, h, seed, jitter=0.3):
    """Courses of stones: distance to the nearest joint, and a number per stone."""
    row = np.floor(v / h)
    lean = _hash(row, row * 0 + seed)
    cell = u / w + lean * 3.7
    i = np.floor(cell)
    left = i + jitter * (_hash(i, row, row * 0 + seed) - 0.5)
    right = i + 1 + jitter * (_hash(i + 1, row, row * 0 + seed) - 0.5)
    under, over = cell < left, cell > right
    i = np.where(under, i - 1, np.where(over, i + 1, i))
    left = i + jitter * (_hash(i, row, row * 0 + seed) - 0.5)
    right = i + 1 + jitter * (_hash(i + 1, row, row * 0 + seed) - 0.5)
    fv = v / h - row
    edge = np.minimum(np.minimum(cell - left, right - cell) * w, np.minimum(fv, 1 - fv) * h)
    return edge, _hash(i, row, row * 0 + seed + 9)


def steps(x, y):
    """The dents that feet left on the way to the break."""
    out = np.zeros_like(x)
    for i in range(24):
        at, side = -4.5 + i * 0.165, 1 if i % 2 else -1
        middle = 0.10 * math.sin(at * 1.9) + side * 0.052
        d = ((x - middle) / 0.040) ** 2 + ((y - at) / 0.068) ** 2
        out = np.maximum(out, np.exp(-d * d))
    return out


def intrados(y, half, crown, middle=0.0):
    """Distance to an arch opening (negative inside it)."""
    base = WATER - 0.12
    k = (crown - base) / half
    return lambda z: (np.sqrt((y - middle) ** 2 + ((z - base) / k) ** 2) - half) * min(1.0, k), base, k


def field(x, y, z):
    """Returns (stone distance, snow distance, number of the stone, depth in a joint)."""
    side = np.where(x > 0, 1, -1)
    ax = np.abs(x)
    top = rise(y)
    h = z - top                      # height over the deck
    rough = fbm(x * 5, y * 5, z * 5, octaves=4)
    fine = noise(x * 34, y * 34, z * 34)

    # The wall's stones: courses that follow the deck, and a ring of arch stones.
    main, base, k = intrados(y, SPAN, -0.40)
    arch = main(z)
    small, sbase, sk = intrados(y, 0.52, -1.02, -3.98)
    arch2 = small(z)
    edge, number = bricks(y + side * 0.13, h, 0.34, 0.165, 3)
    angle = np.arctan2((z - base) / k, y)
    e_ring, n_ring = bricks(angle * SPAN * 0.93, arch * 0 + 0.5, 0.215, 1.0, 5, 0.12)
    in_ring = arch < 0.20
    ring_edge = np.minimum(e_ring, np.abs(0.20 - arch))
    angle2 = np.arctan2((z - sbase) / sk, y + 3.98)
    e2, n2 = bricks(angle2 * 0.6, arch * 0 + 0.5, 0.15, 1.0, 8, 0.1)
    in2 = arch2 < 0.13
    edge = np.where(in_ring, ring_edge, np.where(in2, np.minimum(e2, np.abs(0.13 - arch2)), edge))
    number = np.where(in_ring, n_ring, np.where(in2, n2, number))
    relief = -0.030 * (1 - smooth(0.0, 0.026, edge)) + (number - 0.5) * 0.022 + np.where(in_ring | in2, 0.020, 0)
    relief = relief + rough * 0.018 + fine * 0.003

    joint = 1 - smooth(0.0, 0.034, edge)
    wall = ax - (HALF + relief)
    body = smax(wall, h + 0.03, 0.02)
    body = smax(body, -arch, 0.015)
    body = smax(body, -arch2, 0.012)
    body = np.maximum(body, WATER - 0.35 - z)
    # A string course under the parapet throws a line of shadow.
    e_s, n_s = bricks(y + side * 0.2, h * 0 + 0.5, 0.47, 1.0, 21, 0.1)
    course = box((np.abs(ax - 0.80), 0.145), (np.abs(h + 0.065), 0.045), r=0.015) + (0.012 * (1 - smooth(0, 0.014, e_s))) + rough * 0.008
    body = np.minimum(body, np.maximum(course, -5.05 - y))

    # The paving.
    e_p, n_p = bricks(x + 0.07, y + 0.02 * noise(x * 4, y * 4), 0.31, 0.235, 11, 0.42)
    slab = h - (-0.012 + (n_p - 0.5) * 0.020 - 0.036 * (1 - smooth(0.0, 0.024, e_p)) + rough * 0.007 + fine * 0.0016)
    paving = np.maximum(np.maximum(slab, ax - 0.70), -h - 0.14)
    number = np.where(paving < body, n_p, number)
    joint = np.where(paving < body, 1 - smooth(0.0, 0.032, e_p), joint)
    body = np.minimum(body, paving)

    # The parapets: a plinth, a rail and posts; the balusters are added after.
    past = y - np.where(side < 0, RAIL_END[-1], RAIL_END[1])
    along = np.maximum(past + 0.10 * noise(z * 9, x * 9, y * 3), -LENGTH - y)
    plinth = np.maximum(box((np.abs(ax - RAIL_X), 0.085), (np.abs(h - 0.035), 0.035), r=0.012), along)
    rail = np.maximum(box((np.abs(ax - RAIL_X), 0.078), (np.abs(h - 0.335), 0.036), r=0.018), along)
    e_r, n_r = bricks(y, h * 0 + 0.5, 0.9, 1.0, 33, 0.1)
    rail = rail + 0.008 * (1 - smooth(0, 0.012, e_r))
    parapet = np.minimum(plinth, rail) + rough * 0.010 + fine * 0.0015
    posts = np.full_like(x, 9.0)
    for sign, places in POSTS.items():
        for at in places:
            here = np.where(side == sign, 0, 5.0)
            hp = z - float(rise(np.float64(at)))
            shaft = box((np.abs(ax - RAIL_X), 0.105), (np.abs(y - at), 0.105), (np.abs(hp - 0.20), 0.27), r=0.016)
            panel = box((np.abs(np.abs(ax - RAIL_X) - 0.112), 0.016), (np.abs(y - at), 0.062), (np.abs(hp - 0.22), 0.13), r=0.006)
            shaft = np.maximum(shaft, -panel)
            cap = box((np.abs(ax - RAIL_X), 0.140), (np.abs(y - at), 0.140), (np.abs(hp - 0.50), 0.034), r=0.018)
            lid = smax(np.maximum(np.abs(ax - RAIL_X), np.abs(y - at)) + (hp - 0.53) * 1.5 - 0.115, 0.50 - hp, 0.01) * 0.6
            posts = np.minimum(posts, np.minimum(np.minimum(shaft, cap), lid) + here)
    parapet = np.minimum(parapet, posts + rough * 0.010 + fine * 0.0015)
    number = np.where(parapet < body, 0.5 + 0.3 * noise(x * 1.3, y * 1.3, z * 0 + 4), number)
    joint = np.where(parapet < body, 0, joint)
    stone = np.minimum(body, parapet)

    # The break. The deck reaches the mirror; below it the stones fell away in
    # steps, and the wall's edges are chipped.
    low = np.maximum(-h, 0)
    crack = fbm(x * 3.1 + 5, z * 3.6, y * 2.0, octaves=5, gain=0.6)
    bite = 0.50 * smooth(0.05, 0.60, low) + 0.17 * smooth(0.56, 0.90, ax) + (0.24 * (number - 0.45) + 0.13 * crack) * smooth(0.04, 0.13, low)
    cut = y + bite + (0.05 * rough + 0.09 * crack) * smooth(0.0, 0.05, low + np.maximum(ax - 0.55, 0)) + 0.006 * fine - 0.004
    stone = smax(stone, cut, 0.012)

    # The bank at the near end: rock under snow.
    bank = (np.sqrt((x / 1.75) ** 2 + ((y + 5.75) / 1.35) ** 2 + ((z + 1.95) / 1.05) ** 2) - 1) * 0.95
    bank = bank + 0.25 * fbm(x * 1.5, y * 1.5, z * 1.8 + 5, octaves=5) + 0.03
    number = np.where(bank < stone, 0.45 + 0.4 * noise(x * 2, y * 2, z * 2), number)
    joint = np.where(bank < stone, 0, joint)
    stone = np.minimum(stone, bank)

    # ---- snow ----
    drift = fbm(x * 1.7 + 3, y * 1.7, octaves=3)
    lumps = fbm(x * 7, y * 7 + 9, octaves=3)
    worn = np.exp(-((x - 0.10 * np.sin(y * 1.9)) / 0.30) ** 2)      # the way people walk
    ring = np.exp(-((x ** 2 + y ** 2) / 0.60 ** 2) ** 2)            # swept round the ring
    deep = 0.026 + 0.036 * drift + 0.013 * lumps + 0.080 * smooth(0.36, 0.70, ax) - steps(x, y) * 0.018
    # Where it is worn the snow is only left in the joints.
    patch = fbm(x * 1.1 + 7, y * 1.35 + 2, octaves=4)
    bare = np.clip(worn * smooth(-0.16, 0.16, patch + 0.13) + ring * 1.2, 0, 1)
    lie = deep * (1 - bare) + bare * (-0.024 + 0.010 * lumps - 0.006 * ring)
    # It thins out toward the break, past the end of the parapet.
    lie = lie - (0.115 + 0.05 * lumps) * smooth(-0.46, -0.04, y) * smooth(0.40, 0.62, ax)
    snow = np.maximum(np.maximum(h - lie, ax - 0.735), -h - 0.06) * 0.9
    snow = np.maximum(snow, y + 0.02 * lumps + 0.10 * smooth(0.55, 0.8, ax) - 0.004)
    # On the string course, outside the parapet.
    # Some of it has slid off, so it lies in lengths that thin out.
    slid = smooth(-0.62, 0.62, noise(y * 1.55 + 3, side * 7.0) + 0.45 * noise(y * 5.1, side * 3.0) + 0.16) * smooth(-0.10, -0.55, y) * smooth(-5.0, -4.7, y)
    high = 0.006 + 0.036 * slid + 0.010 * drift + 0.008 * lumps
    ledge = np.maximum(np.abs(ax - 0.868 + 0.010 * lumps) - 0.030 - 0.040 * slid, 0)
    ledge = np.sqrt(ledge ** 2 + np.maximum(h + 0.026 - high * 0.4, 0) ** 2 * 1.6) - high * 0.62 - 0.052 * (slid - 0.42)
    snow = smin(snow, np.maximum(np.maximum(ledge, -h - 0.075), y + 0.16 + 0.05 * lumps) * 0.8, 0.016)
    # On the rails: a soft roll, thicker in places, that hangs over a little.
    heap = noise(y * 1.9, side * 4.0) * 0.6 + noise(y * 5.3 + 2, side * 6.0) * 0.4
    end = smooth(0.0, 0.30, -(past + 0.03))
    thick = (0.044 + 0.030 * heap + 0.013 * lumps) * (0.35 + 0.65 * end)
    broad = 0.074 + 0.014 * noise(y * 3.1 + 9, side * 2.0) + 0.008 * lumps
    lean = 0.012 * noise(y * 1.3 + 5, side * 5.0)
    q = np.abs((ax - RAIL_X - lean) / broad)
    roll = ((q ** 2.8 + (np.abs(h - 0.366) / np.maximum(thick, 0.008)) ** 2.0 * np.where(h < 0.366, 6.0, 1.0)) ** (1 / 2.4) - 1) * 0.042
    snow = smin(snow, np.maximum(np.maximum(roll, past + 0.045 + 0.06 * lumps), -LENGTH - 0.12 - y), 0.010)
    for sign, places in POSTS.items():
        for at in places:
            here = np.where(side == sign, 0, 5.0)
            hp = z - float(rise(np.float64(at)))
            q = (np.abs((ax - RAIL_X - 0.012 * drift) / 0.143) ** 3.0 + np.abs((y - at) / 0.143) ** 3.0) ** (1 / 3.0) * (1 + 0.10 * lumps)
            dome = (np.sqrt(q ** 2 + ((hp - 0.530) / (0.098 + 0.022 * math.sin(at * 9))) ** 2 * np.where(hp < 0.530, 9.0, 1.0)) - 1) * 0.09 + 0.006 * lumps
            snow = smin(snow, dome + here, 0.012)
    # On the bank, everywhere that is not steep.
    bank_snow = (np.sqrt((x / 1.82) ** 2 + ((y + 5.75) / 1.42) ** 2 + ((z + 1.90) / 1.13) ** 2) - 1) * 0.95 + 0.07 * fbm(x * 1.2, y * 1.2, z * 0 + 2, octaves=3)
    snow = smin(snow, np.maximum(bank_snow, WATER + 0.18 + 0.12 * drift - z), 0.10)
    return stone, snow, number, joint


def slab_of(job):
    wide, yy, zs, grid = job
    X, Y, Z = (v.astype(np.float32) for v in np.meshgrid(wide, yy, zs, indexing="ij"))
    stone, snow, _, _ = field(X, Y, Z)
    d = smin(stone, snow, 0.010)
    if d.min() > 0 or d.max() < 0:
        return None
    v, f, _, _ = measure.marching_cubes(d, 0.0, spacing=(grid,) * 3)
    return v + np.array([wide[0], yy[0], zs[0]]), f


def points_of(v):
    return field(*(v[:, i].astype(np.float32) for i in range(3)))


def build(path, grid):
    lo, hi = np.array([-2.0, -7.3, WATER - 0.4]), np.array([2.0, 0.05, 0.78])
    parts, shift = [], 0
    ys = np.arange(lo[1], hi[1] + grid, grid)
    xs = np.arange(lo[0], hi[0] + grid, grid)
    zs = np.arange(lo[2], hi[2] + grid, grid)
    step = 24
    jobs = []
    for start in range(0, len(ys) - 1, step):
        yy = ys[start:start + step + 1]
        wide = xs if yy[0] < -4.2 else xs[np.abs(xs) < 1.03]
        jobs.append((wide, yy, zs, grid))
    with Pool(4) as pool:
        for made in pool.imap(slab_of, jobs):
            if made is not None:
                parts.append((made[0], made[1] + shift))
                shift += len(made[0])
    v = np.concatenate([p[0] for p in parts]).astype(np.float32)
    f = np.concatenate([p[1] for p in parts])
    # Join the seams between slabs.
    key = np.round(v / (grid * 1e-2)).astype(np.int64)
    _, first, back = np.unique(key, axis=0, return_index=True, return_inverse=True)
    v, f = v[first], back.reshape(-1)[f]
    f = f[(f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 0] != f[:, 2])]
    stone, snow, number, joint = points_of(v)
    mask = smooth(-0.012, 0.010, stone - snow)
    np.savez(path, v=v, f=f, snow=mask.astype(np.float32), number=number.astype(np.float32), joint=joint.astype(np.float32))
    print("sculpt", len(v), "points", len(f), "faces")


if __name__ == "__main__":
    build(sys.argv[1], float(sys.argv[2]) if len(sys.argv) > 2 else 0.0125)
