"""python noise.py OUT.png
Four soft noises that repeat, one per channel, for the water, the mist and the
light in the air. A look-up costs a phone far less than working them out."""
import sys
import numpy as np
from PIL import Image

N = 256
pick = np.random.default_rng(4)


def layer(cells):
    grid = pick.random((cells, cells))
    at = np.arange(N) * cells / N
    i = at.astype(int)
    t = at - i
    t = t * t * t * (t * (t * 6 - 15) + 10)
    a, b = grid[np.ix_(i, i)], grid[np.ix_(i, (i + 1) % cells)]
    c, d = grid[np.ix_((i + 1) % cells, i)], grid[np.ix_((i + 1) % cells, (i + 1) % cells)]
    return (a * (1 - t) + b * t) * (1 - t[:, None]) + (c * (1 - t) + d * t) * t[:, None]


out = []
for first in (4, 4, 8, 8):
    total = sum(layer(first * 2 ** o) * 0.5 ** o for o in range(4))
    total = np.argsort(np.argsort(total.ravel())).reshape(N, N) / (N * N) * 0.5 + 0.5 * (total - total.min()) / np.ptp(total)
    out.append(total)
Image.fromarray((np.dstack(out) * 255).astype(np.uint8), "RGBA").save(sys.argv[1])
