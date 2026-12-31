"""Sculpts the two firs that stand on the snowy land (`fir0`, `fir1`), and holds the
noise and the joints that `land.py` and `ice.py` use. x is the game's x, y the game's
-z, z is up.

    python sculpt.py OUT_DIR [grid]"""
import importlib.util
import os
import sys
from multiprocessing import Pool

import numpy as np
from scipy.ndimage import distance_transform_edt
from skimage import measure

HERE = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location("isles_sculpt", os.path.join(HERE, "..", "isles", "sculpt.py"))
_isles = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(_isles)
noise, fbm, smooth, smin, smax, bricks = (getattr(_isles, k) for k in ("noise", "fbm", "smooth", "smin", "smax", "bricks"))

WATER = -0.24
FIR_WIDE = 1.02
FIRS = {"fir0": (11, 1.12), "fir1": (23, 1.02)}
ORDER = list(FIRS)
REACH = 0.62


def signed(inside, step):
    return (distance_transform_edt(~inside) - distance_transform_edt(inside)) * step


def fir(u, v, z, seed, tall):
    green, white = _isles.pine(u / FIR_WIDE, v / FIR_WIDE, z + 0.07, tall, seed * 3 + 1)
    r = np.hypot(u, v)
    mound = np.maximum(z - 0.075 * smooth(0.46, 0.10, r + 0.05 * noise(u * 5, v * 5 + seed)) - 0.012, r - 0.47)
    return green, np.minimum(white, np.maximum(mound, -z - 0.02)) * 0.95, np.full_like(u, 0.5), np.where(green < mound, -1.0, 0.0)


def of(name, v):
    u, w, z = (v[:, i].astype(np.float32) for i in range(3))
    return fir(u, w, z, *FIRS[name])


def make(job):
    name, out, g = job
    across = np.arange(-REACH, REACH, g)
    up = np.arange(-0.03, FIRS[name][1] * 1.06 + 0.05, g)
    x, y, z = (a.astype(np.float32) for a in np.meshgrid(across, across, up, indexing="ij"))
    stone, snow, _, _ = of(name, np.stack([x.ravel(), y.ravel(), z.ravel()], axis=1))
    v, f, _, _ = measure.marching_cubes(smin(stone, snow, 0.008).reshape(x.shape), 0.0, spacing=(g,) * 3)
    v = (v + np.array([across[0], across[0], up[0]])).astype(np.float32)
    stone, snow, number, joint = of(name, v)
    np.savez(os.path.join(out, name + ".npz"), v=v, f=f, snow=smooth(-0.010, 0.008, stone - snow).astype(np.float32),
             number=number.astype(np.float32), joint=joint.astype(np.float32))
    print(name, len(v), "points", flush=True)


if __name__ == "__main__":
    os.makedirs(sys.argv[1], exist_ok=True)
    grid = float(sys.argv[2]) if len(sys.argv) > 2 else 0.0085
    with Pool(4) as pool:
        pool.map(make, [(name, sys.argv[1], grid) for name in ORDER], chunksize=1)
