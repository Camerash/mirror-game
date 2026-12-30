"""Sculpts what the stones are made of, one file for each piece: six flat natural
stones under a cushion of snow (`s0` to `s5`), the paved one that has the ring
(`ring`), and two stones that a low, full fir covers (`fir0`, `fir1`). Each is
one unit wide, stands in the water at -0.17 and has its middle at the origin.

    python sculpt.py OUT_DIR [grid]

It uses the noise, the joints and the pine of `../isles/sculpt.py`; x is the game's
x, y is the game's -z and z is up."""
import importlib.util
import os
import sys
from multiprocessing import Pool

import numpy as np
from skimage import measure

_spec = importlib.util.spec_from_file_location("isles_sculpt", os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "isles", "sculpt.py"))
_isles = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(_isles)
noise, fbm, smooth, smin, smax, bricks = (getattr(_isles, k) for k in ("noise", "fbm", "smooth", "smin", "smax", "bricks"))

WATER = -0.17
FIR_WIDE = 1.12      # as wide as its stone, so that there is no place to stand
# Name: the seed, the height of its fir, whether it has the ring.
PIECES = {f"s{i}": (i + 1, 0.0, False) for i in range(6)}
PIECES.update({"ring": (14, 0.0, True), "fir0": (11, 1.12, False), "fir1": (23, 1.02, False)})


def field(u, v, z, seed, fir, ring):
    """How far a point is from the stone and from the snow, the number that gives
    the stone its colour, and how near a joint is (-1 on the needles)."""
    x, y = u + seed * 3.7, v + seed * 1.9
    rough = fbm(x * 5, y * 5, z * 5, octaves=4)
    fine = noise(x * 34, y * 34, z * 34)
    lumps = fbm(x * 7, y * 7 + 9, octaves=3)
    drift = fbm(x * 1.7 + 3, y * 1.7, octaves=3)
    # A square with soft corners, and a shore that no ruler drew.
    q = (np.abs(u) ** 3.6 + np.abs(v) ** 3.6) ** (1 / 3.6) + 1e-6
    rim = 0.425 + 0.030 * noise(u / q * 1.6 + seed * 3.1, v / q * 1.6) + 0.012 * noise(u / q * 5 + seed, v / q * 5)
    facet = np.abs(noise(x * 2.9, y * 2.9, z * 2.2)) * 0.07 + np.abs(noise(x * 7, y * 7, z * 5)) * 0.030
    side = (q - rim - 0.05 * smooth(-0.04, -0.30, z) + facet - 0.03 - 0.03 * fbm(x * 3, y * 3, z * 4, octaves=3)) * 0.85
    stone = smax(np.maximum(side, -0.55 - z), z + 0.028 - 0.014 * lumps, 0.035) - 0.007 * rough - 0.001 * fine
    number = np.clip(0.42 + 0.5 * noise(x * 1.1, y * 1.1) + 0.25 * rough, 0, 1)
    joint = np.zeros_like(u)
    lie = 0.030 + 0.022 * drift + 0.012 * lumps + 0.020 * smooth(0.15, 0.38, q)
    if ring:
        # Swept, round paving; the ring lies in its edge.
        r = np.hypot(u, v)
        bare = smooth(0.345, 0.30, r + 0.015 * lumps)
        lie = lie * (1 - bare) + bare * -0.05
        paved = np.maximum(np.maximum(z - 0.004 - 0.006 * rough, r - 0.335), -z - 0.12)
        e, n = bricks(np.arctan2(v, u) * (np.floor(r / 0.115) + 0.5) * 0.115, r, 0.17, 0.115, 15, 0.4)
        paved = paved + 0.02 * (1 - smooth(0, 0.016, e))
        number = np.where(paved < stone, 0.3 + 0.5 * n, number)
        joint = np.where(paved < stone, 1 - smooth(0, 0.022, e), joint)
        stone = np.minimum(stone, paved)
    snow = np.maximum(smax(z - lie, (q - rim - 0.012 - 0.016 * lumps) * 0.9, 0.060), -z - 0.055 - 0.03 * lumps) * 0.9
    if fir:
        # Wider than the pines of other places, and its skirt lies on the stone.
        green, white = _isles.pine(u / FIR_WIDE, v / FIR_WIDE, z + 0.10, fir, seed * 3 + 1)
        green, white = green * 1.15, white * 1.15
        joint = np.where(green < stone, -1.0, joint)
        number = np.where(green < stone, 0.5, number)
        stone, snow = np.minimum(stone, green), np.minimum(snow, white)
    return stone, snow, number, joint


def of(name, v):
    return field(*(v[:, i].astype(np.float32) for i in range(3)), *PIECES[name])


def make(job):
    name, out, g = job
    fir = PIECES[name][1]
    across = np.arange(-0.60, 0.60, g)
    up = np.arange(-0.50, fir * 1.06 + 0.05 if fir else 0.16, g)
    x, y, z = (a.astype(np.float32) for a in np.meshgrid(across, across, up, indexing="ij"))
    stone, snow, _, _ = field(x.ravel(), y.ravel(), z.ravel(), *PIECES[name])
    v, f, _, _ = measure.marching_cubes(smin(stone, snow, 0.010).reshape(x.shape), 0.0, spacing=(g,) * 3)
    v = (v + np.array([across[0], across[0], up[0]])).astype(np.float32)
    stone, snow, number, joint = of(name, v)
    np.savez(os.path.join(out, name + ".npz"), v=v, f=f, snow=smooth(-0.012, 0.010, stone - snow).astype(np.float32),
             number=number.astype(np.float32), joint=joint.astype(np.float32))
    print(name, len(v), "points", flush=True)


if __name__ == "__main__":
    os.makedirs(sys.argv[1], exist_ok=True)
    grid = float(sys.argv[2]) if len(sys.argv) > 2 else 0.0085
    with Pool(4) as pool:
        pool.map(make, [(name, sys.argv[1], grid) for name in PIECES], chunksize=1)
