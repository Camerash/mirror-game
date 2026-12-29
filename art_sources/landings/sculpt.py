"""Sculpts the landings: five small piers in still water, on a zigzag. Two of
the bridges between them stand, the others have fallen. One solid shape, made
as `../bridge/sculpt.py` makes the bridge, with the same stones and snow.

    python make.py sculpt OUT.npz [grid]

x is the game's x, y is the game's -z, z is up. The camera looks from (+x, -y),
so (-1, 1) is up the picture and (1, 1) is to its right. The mirror stands on a
landing from its left corner to its right corner.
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

WATER = -1.10
STEP = 2.5           # from landing to landing
PIER = 0.57          # half a landing
EDGE = 0.502         # middle line of its kerbs and parapets
SPAN = 0.455         # half a bridge, to the outer face
RAIL = 0.400         # middle line of its parapets
R, L_, U, D = (1, 0), (-1, 0), (0, 1), (0, -1)
# Where each landing is, its edges with a kerb, with a parapet, and its open ones.
LANDINGS = {
    "start": ((0.0, 0.0), (R, D), (U,), (L_,)),
    "first": ((-STEP, 0.0), (L_, D), (), (R, U)),
    "middle": ((-STEP, STEP), (R,), (L_,), (D, U)),
    "far": ((-STEP, 2 * STEP), (R,), (U,), (D, L_)),
    "ring": ((-2 * STEP, STEP), (), (L_,), (U,)),   # no kerb hides the gold from the eye
}
# From where, which way, and whether it still stands.
SPANS = [((0.0, 0.0), L_, True), ((-STEP, STEP), U, True),
         ((-STEP, 0.0), U, False), ((-STEP, STEP), D, False), ((-STEP, 2 * STEP), L_, False)]
NO_RAIL = ((-STEP, 0.0), U, 1)   # it fell with its bridge: its image would stand before her at the ring
FIRST = 100          # the seed of the first bridge
# The middle of its rails is gone, on each side: where, and half of it. So her steps
# on it are seen, and its image is known by it.
GONE = {-1: (1.22, 0.27), 1: (1.30, 0.34)}
STUB = 0.80          # where a fallen bridge ends
LAMPS = [(-STEP - EDGE + 0.01, -EDGE + 0.01), (-STEP + EDGE - 0.01, 2 * STEP + EDGE - 0.01)]
CORNER = 0.492        # the posts at the left and right corners
GATE = PIER + 0.085  # the first and last post of a bridge


def posts_of(landing):
    """The posts on a landing: the tall ones at its left and right corner, and a
    low one where a parapet ends without them."""
    _, kerbs, walls, _ = landing
    tall = [(-CORNER, -CORNER), (CORNER, CORNER)]
    return tall, [(-CORNER, CORNER) if way in (L_, U) else (CORNER, -CORNER) for way in walls]


def gates(at, way, whole):
    """The posts of a bridge, as (s, side). There is none beside a landing's own."""
    out = []
    for s, foot in ((GATE, 0.0), (STEP - GATE, STEP)) if whole else ((GATE, 0.0),):
        middle = (at[0] + way[0] * foot, at[1] + way[1] * foot)
        near = [v for v in LANDINGS.values() if math.dist(v[0], middle) < 0.1][0]
        own = [(near[0][0] + p[0], near[0][1] + p[1]) for group in posts_of(near) for p in group]
        for side in (-1, 1):
            here = (at[0] + way[0] * s - way[1] * side * RAIL, at[1] + way[1] * s + way[0] * side * RAIL)
            if (at, way, side) == NO_RAIL:
                continue
            if all(math.dist(here, p) > 0.27 for p in own):
                out.append((s, side))
    return out


def rail_ends(at, way, whole, side):
    """Where the rail of a bridge starts and stops on one side."""
    have = gates(at, way, whole)
    first = GATE if (GATE, side) in have else PIER - 0.02
    if (at, way, side) == NO_RAIL:
        return first, first - 1.0
    if not whole:
        return first, STUB - 0.12 + 0.07 * side
    return first, STEP - (GATE if (STEP - GATE, side) in have else PIER - 0.02)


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


def landing(u, v, z, seed, kerbs, walls, opens, x, y):
    au, av = np.abs(u), np.abs(v)
    m = np.maximum(au, av)
    rough = fbm(x * 5, y * 5, z * 5, octaves=4)
    fine = noise(x * 34, y * 34, z * 34)
    lumps = fbm(x * 7, y * 7 + 9, octaves=3)
    drift = fbm(x * 1.7 + 3, y * 1.7, octaves=3)
    # The pier: courses of stones, a little wider at its foot.
    side = np.where(au > av, np.where(u > 0, 0.0, 1.0), np.where(v > 0, 2.0, 3.0))
    along = np.where(au > av, v, u)
    edge, number = bricks(along + side * 0.41 + 0.07, z, 0.35, 0.165, seed)
    relief = -0.030 * (1 - smooth(0.0, 0.026, edge)) + (number - 0.5) * 0.024 + rough * 0.018 + fine * 0.003
    joint = 1 - smooth(0.0, 0.034, edge)
    foot = 0.075 * smooth(-0.25, -1.05, z) + 0.05 * smooth(-0.80, -0.84, z)
    wall = box((au, PIER + foot), (av, PIER + foot), r=0.03) - relief
    body = np.maximum(smax(wall, z + 0.03, 0.02), WATER - 0.35 - z)
    e_s, _ = bricks(along + side * 0.23, z * 0 + 0.5, 0.42, 1.0, seed + 60, 0.1)
    tip = (au + av - 1.24) * 0.7     # no thin corners
    course = np.maximum(box((np.abs(m - PIER + 0.01), 0.115), (np.abs(z + 0.065), 0.045), r=0.015), tip) + 0.012 * (1 - smooth(0, 0.014, e_s)) + rough * 0.008
    body = np.minimum(body, course)
    # The paving runs round, and one pale stone lies across it where the mirror stands.
    far, right = (v - u) / math.sqrt(2), (u + v) / math.sqrt(2)
    r = np.hypot(u, v)
    row = np.floor(r / 0.185)
    e_p, n_p = bricks(np.arctan2(far, right) * (row + 0.5) * 0.185, r, 0.27, 0.185, seed + 11, 0.40)
    sill = np.maximum(np.abs(far) - 0.052, np.abs(right) - 0.92 * PIER)
    if seed == 0:
        sill = sill + 9.0
    e_sill, _ = bricks(right + 0.12, z * 0 + 0.5, 0.46, 1.0, seed + 31, 0.1)
    in_sill = sill < 0.0
    e_p = np.where(in_sill, np.minimum(-sill, e_sill), np.minimum(e_p, np.abs(sill)))
    n_p = np.where(in_sill, 1.0, n_p * 0.85)
    slab = z - (-0.012 + (np.where(in_sill, 0.75, n_p) - 0.5) * 0.018 - 0.034 * (1 - smooth(0.0, 0.022, e_p)) + rough * 0.006 + fine * 0.0016)
    paving = np.maximum(np.maximum(slab, m - PIER + 0.04), -z - 0.14)
    number = np.where(paving < body, n_p, number)
    joint = np.where(paving < body, 1 - smooth(0.0, 0.030, e_p), joint)
    stone = np.minimum(body, paving)
    # Its edges.
    trim = np.full_like(u, 9.0)
    snow = np.full_like(u, 9.0)
    heap = noise((u + v) * 1.9, u * 0 + seed) * 0.6 + noise((u - v) * 5.3 + 2, u * 0 + seed) * 0.4
    for a, b in kerbs + walls:
        out, by = u * a + v * b, u * b + v * a
        if (a, b) in kerbs:
            trim = np.minimum(trim, box((np.abs(out - EDGE), 0.058), (np.abs(by), PIER), (np.abs(z - 0.040), 0.055), r=0.016))
            snow = np.minimum(snow, np.maximum(rail_snow(out - EDGE, z, by + a * 3 + b, heap, lumps, 0.092), np.abs(by) - PIER))
        else:
            trim = np.minimum(trim, box((np.abs(out - EDGE), 0.066), (np.abs(by), PIER), (np.abs(z - 0.035), 0.035), r=0.012))
            trim = np.minimum(trim, box((np.abs(out - EDGE), 0.060), (np.abs(by), PIER - 0.04), (np.abs(z - 0.305), 0.032), r=0.018))
            snow = np.minimum(snow, np.maximum(rail_snow(out - EDGE, z, by + a * 3 + b, heap, lumps), np.abs(by) - PIER + 0.05))
    tall, short = posts_of((None, kerbs, walls, opens))
    for a, b in tall:
        trim = np.minimum(trim, post(u - a, v - b, z, 0.080, 0.44))
        snow = smin(snow, dome(u - a, v - b, z - 0.468, 0.108, 0.056 + 0.012 * math.sin(seed * 9 + a * 5), lumps), 0.012)
    for a, b in short:
        trim = np.minimum(trim, post(u - a, v - b, z, 0.074, 0.38))
        snow = smin(snow, dome(u - a, v - b, z - 0.406, 0.100, 0.050, lumps), 0.012)
    trim = trim + rough * 0.010 + fine * 0.0015
    number = np.where(trim < stone, 0.5 + 0.3 * noise(x * 1.3, y * 1.3, z * 0 + 4), number)
    joint = np.where(trim < stone, 0, joint)
    stone = np.minimum(stone, trim)
    # Snow: deep in the corners, worn where people walk, swept where the mirror stands.
    worn = np.exp(-(r / 0.30) ** 4)
    for a, b in opens:
        out, by = u * a + v * b, u * b + v * a
        worn = np.maximum(worn, np.exp(-((by - 0.05 * np.sin(out * 5 + seed)) / 0.18) ** 2) * smooth(-0.1, 0.2, out))
    if seed != 0:
        worn = np.maximum(worn, np.exp(-(far / 0.15) ** 4) * smooth(0.62, 0.44, np.abs(right)) * 1.25)
    if seed == 4:
        worn = np.maximum(worn, np.exp(-(r / 0.45) ** 6) * 1.2)
    patch = fbm(x * 1.1 + 7, y * 1.35 + 2, octaves=4)
    bare = np.clip(worn * (0.55 + 0.45 * smooth(-0.16, 0.16, patch + 0.10)) * 1.15, 0, 1)
    if seed == 0:
        bare = bare * 0.0    # nobody has walked here before her
    if seed == 4:
        # The gold half ring lies open in a swept round.
        bare = np.maximum(bare, smooth(0.545, 0.495, r + 0.02 * lumps))
    deep = 0.030 + 0.030 * drift + 0.013 * lumps + (0.018 if seed == 4 else 0.055) * smooth(0.28, 0.50, m)
    lie = deep * (1 - bare) + bare * (-0.024 + 0.010 * lumps)
    for a, b in opens:
        # Toward a bridge the ground is one with it.
        lie = lie - 0.030 * smooth(0.36, 0.57, u * a + v * b) * (1 - bare)
    snow = smin(snow, np.maximum(ground_snow(z, lie), m - PIER + 0.01), 0.012)
    slid = smooth(-0.62, 0.62, noise(along * 1.55 + 3, side * 7.0 + seed) + 0.45 * noise(along * 5.1, side * 3.0) + 0.05)
    ledge = np.maximum(np.abs(m - PIER - 0.06 + 0.010 * lumps) - 0.024 - 0.030 * slid, 0)
    high = 0.006 + 0.034 * slid + 0.010 * drift + 0.008 * lumps
    ledge = np.sqrt(ledge ** 2 + np.maximum(z + 0.026 - high * 0.4, 0) ** 2 * 1.6) - high * 0.62 - 0.046 * (slid - 0.42)
    snow = smin(snow, np.maximum(np.maximum(ledge, -z - 0.075), tip - 0.01) * 0.8, 0.016)
    # And on the wider foot, just over the water.
    low = np.sqrt(np.maximum(np.abs(m - PIER - 0.10) - 0.02, 0) ** 2 + np.maximum(np.abs(z + 0.825) - 0.004, 0) ** 2) - 0.022 - 0.020 * slid
    snow = np.minimum(snow, low)
    return stone, snow, number, joint


def span(s, t, z, seed, at_, way, whole, x, y):
    """A bridge from its landing (s from 0) to the next (3); a fallen one is a stub."""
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
    ends = np.maximum(PIER - 0.10 - s, s - (STEP - PIER + 0.10 if whole else 9.0))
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
    first, last = (np.where(side > 0, p, q) for p, q in zip(rail_ends(at_, way, whole, 1), rail_ends(at_, way, whole, -1)))
    along = np.maximum(first - s, s - last + (0 if whole else 1) * 0.10 * noise(z * 9, x * 9, y * 3))
    plinth = np.maximum(box((np.abs(at - RAIL), 0.062), (np.abs(z - 0.035), 0.035), r=0.012), along)
    gone = np.where(side < 0, GONE[-1][1] - np.abs(s - GONE[-1][0]), GONE[1][1] - np.abs(s - GONE[1][0])) + 0.07 * noise(z * 9, x * 9 + 2, y * 3) if seed == FIRST else -9.0
    rail = np.maximum(np.maximum(box((np.abs(at - RAIL), 0.056), (np.abs(z - 0.305), 0.031), r=0.017), along), gone)
    trim = np.minimum(plinth, rail)
    heap = noise(s * 1.9 + seed, side * 4.0)
    snow = np.maximum(np.maximum(rail_snow(at - RAIL, z, s + side * 4 + seed, heap, lumps), along + 0.03), gone + 0.02)
    if seed == FIRST:
        snow = np.minimum(snow, np.maximum(rail_snow(at - RAIL, z, s + 2, heap, lumps, 0.084), 0.03 - gone))
    for g, which in gates(at_, way, whole):
        here = np.where(side == which, 0, 5.0)
        trim = np.minimum(trim, post(s - g, at - RAIL, z, 0.070, 0.38) + here)
        snow = smin(snow, dome(s - g, at - RAIL, z - 0.406, 0.096, 0.050, lumps) + here, 0.012)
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
    if not whole:
        lie = lie - (0.10 + 0.05 * lumps) * smooth(STUB - 0.25, STUB, s) * smooth(0.15, 0.32, at)
    ground = np.maximum(np.maximum(ground_snow(z, lie), at - SPAN + 0.08), ends)
    slid = smooth(-0.62, 0.62, noise(s * 1.55 + 3, side * 7.0 + seed) + 0.45 * noise(s * 5.1, side * 3.0) + 0.10)
    ledge = np.maximum(np.abs(at - SPAN - 0.04 + 0.010 * lumps) - 0.022 - 0.028 * slid, 0)
    high = 0.006 + 0.032 * slid + 0.010 * drift + 0.008 * lumps
    ledge = np.sqrt(ledge ** 2 + np.maximum(z + 0.026 - high * 0.4, 0) ** 2 * 1.6) - high * 0.62 - 0.046 * (slid - 0.42)
    snow = smin(snow, ground, 0.010)
    snow = smin(snow, np.maximum(np.maximum(ledge, -z - 0.075), ends) * 0.8, 0.014)
    if not whole:
        # The break: the stones under the deck fell away in steps.
        low = np.maximum(-z, 0)
        crack = fbm(x * 3.1 + 5 + seed, z * 3.6, y * 3.1, octaves=5, gain=0.6)
        bite = 0.12 * smooth(0.05, 0.50, low) + 0.08 * smooth(0.28, 0.46, at) + (0.20 * (number - 0.45) + 0.12 * crack) * smooth(0.0, 0.10, low) + 0.09 * crack + 0.10 * (n_p - 0.5) * smooth(0.12, 0.02, low)
        cut = s - STUB + bite + 0.05 * rough + 0.006 * fine
        stone = smax(stone, cut, 0.012)
        snow = np.maximum(snow, cut + 0.02 + 0.03 * lumps)
    return stone, snow, number, joint


HOLE = 0.60          # half the opening of an arch


def _intrados(s, half, crown, middle):
    base = WATER - 0.12
    k = (crown - base) / half
    return lambda z: (np.sqrt((s - middle) ** 2 + ((z - base) / k) ** 2) - half) * min(1.0, k), base, k


# What is left of a fallen bridge: middle, half sizes, roughness. Only where the
# glass never shows it, because so little of a rock shows that its image looks cut.
ROCKS = [((-STEP - 1.22, 2 * STEP + 0.05, -1.24), (0.20, 0.23, 0.26), 0.4)]


def rock(x, y, z, middle, size, much):
    mx, my, mz = middle
    a, b, c = size
    small = min(size)
    d = (np.sqrt(((x - mx) / a) ** 2 + ((y - my) / b) ** 2 + ((z - mz) / c) ** 2) - 1) * small
    stone = d + 0.22 * much * fbm(x * 1.7 / much, y * 1.7 / much, z * 2.0 / much + 5, octaves=5)
    snow = (np.sqrt(((x - mx) / (a * 1.02)) ** 2 + ((y - my) / (b * 1.02)) ** 2 + ((z - mz - 0.05) / (c * 1.08)) ** 2) - 1) * small + 0.16 * much * fbm(x * 1.6 / much, y * 1.6 / much, z * 0 + 2, octaves=4)
    snow = np.maximum(snow, WATER + 0.10 * much + 0.10 * fbm(x * 2, y * 2, octaves=3) - z + 0.04)
    return stone, snow, 0.45 + 0.4 * noise(x * 2, y * 2, z * 2), z * 0


def pieces():
    """Each part: its bounds, and what makes it."""
    out = []
    for seed, (name, ((px, py), kerbs, walls, opens)) in enumerate(LANDINGS.items()):
        out.append(((px - 0.95, py - 0.95, px + 0.95, py + 0.95), lambda x, y, z, px=px, py=py, seed=seed, k=kerbs, w=walls, o=opens: landing(x - px, y - py, z, seed, k, w, o, x, y)))
    for i, ((px, py), (a, b), whole) in enumerate(SPANS):
        ends = [(px + a * s + abs(b) * t, py + b * s + abs(a) * t) for s in (0.5, STEP - 0.5 if whole else 1.5) for t in (-0.75, 0.75)]
        xs, ys = [e[0] for e in ends], [e[1] for e in ends]
        out.append(((min(xs), min(ys), max(xs), max(ys)), lambda x, y, z, px=px, py=py, a=a, b=b, i=i, whole=whole: span((x - px) * a + (y - py) * b, (x - px) * -b + (y - py) * a, z, 100 + i * 7, (px, py), (a, b), whole, x, y)))
    for middle, size, much in ROCKS:
        out.append(((middle[0] - size[0] * 1.4, middle[1] - size[1] * 1.4, middle[0] + size[0] * 1.4, middle[1] + size[1] * 1.4), lambda x, y, z, m=middle, s=size, k=much: rock(x, y, z, m, s, k)))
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
    lo, hi = np.array([-2 * STEP - 1.05, -1.75, WATER - 0.4]), np.array([1.75, 2 * STEP + 1.05, 0.74])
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
