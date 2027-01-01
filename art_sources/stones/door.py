"""The old stone door that leads out of a stage: one tall worn stone with a low arch, and
lines cut round it that lap outward like the ones on the lake.

    python door.py sculpt HI [grid]
    python door.py low HI LOW.blend
    python door.py bake HI LOW.blend OUT.exr colour|dusk|morning_z|morning_x [size] [samples]
    python door.py export HI LOW.blend BAKES_DIR OUT

It faces x here, and the game turns it. It is made and lit as the firs are (`make.py`)."""
import os
import sys

import numpy as np
from skimage import measure

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import make  # noqa: E402

sculpt = make.sculpt
noise, fbm, smooth, smin, smax = (getattr(sculpt, k) for k in ("noise", "fbm", "smooth", "smin", "smax"))
TALL, HALF, THICK = 2.10, 0.49, 0.165
# The doorway: half its width, and where the arch begins.
WIDE, SPRING, ROUND = 0.275, 1.10, 0.92
LINES = (0.090, 0.150, 0.218, 0.298, 0.392, 0.505, 0.640)


def doorway(w, z):
    """How far a point of the face is from the doorway."""
    return np.hypot(w, np.maximum(z - SPRING, 0.0) * ROUND) - WIDE


def drift(t, w):
    """How high the snow lies against its foot, but not where one walks through."""
    side = np.maximum(np.abs(w) - WIDE + 0.05, 0)
    past = np.hypot(np.maximum(np.abs(t) - THICK + 0.03, 0), np.maximum(np.abs(w) - HALF + 0.04, 0))
    return (0.135 + 0.06 * noise(w * 2.4 + 1, t * 2.4 + 2)) * smooth(0.0, 0.13, side) * np.exp(-(past / 0.17) ** 1.7)


def outline(w, z):
    """Where it leans to, half its width, and its top."""
    return w - 0.030 * np.sin(z * 1.25 + 0.4), HALF - 0.060 * z + 0.016 * z * z + 0.014 * np.sin(z * 2.7 + 1.1 + np.sign(w) * 0.9), TALL + 0.07 * w - 0.95 * w * w + 0.022 * np.sin(w * 7.0 + 0.5)


def cuts(t, w, z):
    """The lines round the doorway: 1 in the middle of one."""
    w, z = w.astype(np.float32), z.astype(np.float32)
    lean, half, top = outline(w, z)
    bent = doorway(w, z) + 0.016 * np.sin(w * 7 + z * 4.1) + 0.030 * noise(w * 1.9 + 3, z * 1.9)
    cut = np.zeros_like(z)
    for i, far in enumerate(LINES):
        here = smooth(-0.30, 0.02, noise(w * 1.6 + i * 3.7, z * 1.6) + 0.34 - 0.055 * i)
        cut = np.maximum(cut, np.exp(-((bent - far) / (0.0150 - 0.0006 * i)) ** 2) * here)
    return cut * smooth(0.58, 0.86, np.abs(t) / THICK) * smooth(0.0, 0.05, half - np.abs(lean)) * smooth(0.02, 0.10, top - z)


def of(name, v):
    t, w, z = (v[:, i].astype(np.float32) for i in range(3))
    lean, half, top = outline(w, z)
    rough = fbm(t * 3.1, w * 3.1, z * 3.1 + 4, octaves=4)
    grain = noise(t * 26, w * 26, z * 34)
    bed = np.abs(np.mod((z + 0.05 * noise(w * 1.4, t * 2.0) + 0.06 * w) / 0.31, 1.0) - 0.5)
    layer = smooth(0.44, 0.497, bed) * smooth(-0.15, 0.25, noise(w * 2.2, z * 1.7 + 9))
    stone = smax(smax(np.abs(lean) - half, np.abs(t) - (THICK - 0.014 * z), 0.085), z - top, 0.17)
    open_ = doorway(w, z)
    # A worn lip round the doorway.
    lip = 0.022 * smooth(0.078, 0.052, open_) * smooth(-0.02, 0.01, open_) * smooth(0.5, 0.9, np.abs(t) / THICK)
    cut = cuts(t, w, z)
    stone = stone + 0.030 * rough + 0.0035 * grain + 0.010 * layer - lip + 0.021 * cut
    stone = smax(stone, -open_ + 0.010 * noise(t * 7, w * 7, z * 7), 0.030)
    # Snow on its head. What the wind blew against its foot is in the land (`drift`).
    lies = np.sqrt(np.maximum(np.abs(w - 0.01) - (HALF - 0.060 * TALL + 0.016 * TALL ** 2) + 0.085, 0) ** 2 + np.maximum(np.abs(t) - 0.060, 0) ** 2 + ((z - top + 0.005) * 1.12) ** 2)
    cap = lies - (0.098 + 0.020 * noise(w * 4.5, t * 4.5) + 0.006 * noise(w * 15, t * 15))
    # A little on the lip over the doorway and on the worn beds.
    sill = np.sqrt((open_ - 0.066) ** 2 + np.maximum(np.abs(t) - THICK - 0.005, 0) ** 2 * 1.3) - 0.021 * smooth(0.55, 0.95, (z - SPRING) / (WIDE / ROUND)) * smooth(-0.2, 0.3, noise(w * 9, t * 3))
    sill = np.maximum(sill, THICK * 0.8 - np.abs(t))
    snow = np.minimum(cap, sill)
    number = np.clip(0.42 + 0.35 * rough + 0.10 * noise(w * 1.3, z * 1.3), 0, 1)
    dark = np.clip(0.95 * cut + 0.45 * layer + 0.35 * smooth(0.1, -0.5, rough) + 0.5 * smooth(0.045, 0.0, open_), 0, 1)
    return stone, snow, number, dark


def make_hi(out, grid=0.0085):
    os.makedirs(out, exist_ok=True)
    g = float(grid)
    axes = [np.arange(-0.56, 0.56, g), np.arange(-0.92, 0.92, g), np.arange(-0.04, 2.52, g)]
    parts = []
    for part in np.array_split(axes[0], 12):
        x, y, z = (a.astype(np.float32) for a in np.meshgrid(part, axes[1], axes[2], indexing="ij"))
        stone, snow, _, _ = of("door", np.stack([x.ravel(), y.ravel(), z.ravel()], 1))
        parts.append(smin(stone, snow, 0.008).reshape(x.shape))
    v, f, _, _ = measure.marching_cubes(np.concatenate(parts), 0.0, spacing=(g,) * 3)
    v = (v + np.array([a[0] for a in axes])).astype(np.float32)
    stone, snow, number, joint = of("door", v)
    np.savez(os.path.join(out, "door.npz"), v=v, f=f, snow=smooth(-0.010, 0.008, stone - snow).astype(np.float32), number=number.astype(np.float32), joint=joint.astype(np.float32))
    print("door", len(v), "points", flush=True)


def draw_lines(out):
    """The cut lines seen on its face, for the light that runs through them in the game."""
    from PIL import Image
    w, z = np.meshgrid((np.arange(512) + 0.5) / 512 * 1.28 - 0.64, 2.56 - (np.arange(1024) + 0.5) / 1024 * 2.56)
    Image.fromarray(np.round(np.clip(cuts(np.full(w.shape, THICK), w, z), 0, 1) * 255).astype(np.uint8)).save(os.path.join(out, "door_lines.png"))


if __name__ == "__main__":
    make.ORDER, make.FACES, make.NAME, sculpt.of = ["door"], {"door": 15000}, "door", of
    what, rest = sys.argv[1], sys.argv[2:]
    if what == "bake":
        make.bake(*rest[:4], int(rest[4]) if len(rest) > 4 else 1024, int(rest[5]) if len(rest) > 5 else 32)
    else:
        {"sculpt": make_hi, "low": make.low, "export": make.export}[what](*rest)
        if what == "export":
            draw_lines(rest[3])
