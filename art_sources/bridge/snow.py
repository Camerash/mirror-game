"""python snow.py SET.glb DUSK.webp
Tells the game's shader where the snow of the bridge is. It writes a colour for
each point into `set.glb`: red is snow (0 stone, 1 snow), green is how thin the
snow is there, so that light comes through it, and blue is where it lies deep
enough on the ground to take a step; alpha is 0 on the lantern's iron. It also
closes the broken end of the rail, and writes `deep.png`, the deep snow seen from
above. Run it after `export.py`."""
import json
import os
import struct
import sys

import numpy as np
from PIL import Image
from scipy.spatial import cKDTree

import sculpt

path, dusk = sys.argv[1:3]
data = open(path, 'rb').read()
size = struct.unpack('<I', data[12:16])[0]
doc = json.loads(data[20:20 + size])
body = bytearray(data[20 + size + 8:])


def read(index, width):
    a = doc['accessors'][index]
    view = doc['bufferViews'][a['bufferView']]
    at = view.get('byteOffset', 0) + a.get('byteOffset', 0)
    return np.frombuffer(bytes(body[at:at + a['count'] * width * 4]), '<f4').reshape(-1, width).astype(np.float64)


prim = next(m for m in doc['meshes'] if m['name'].startswith('Set'))['primitives'][0]
p, n, uv = (read(prim['attributes'][k], w) for k, w in (('POSITION', 3), ('NORMAL', 3), ('TEXCOORD_0', 2)))
# The file has y up; the sculpture has z up.
turn = lambda v: np.stack([v[:, 0], -v[:, 2], v[:, 1]], axis=1)
p, n = turn(p), turn(n)


def mend(p, n, faces):
    """Closes the end of the rail beside the break. Thinning the sculpture left a
    hollow with torn points there; it becomes one broken face of stone, a little
    uneven and worn round at its edge."""
    whole, one = np.unique(np.round(p, 5), axis=0, return_inverse=True)
    one = one.ravel()
    x, y, z = whole.T
    # Where a point is in the rail's section: 1 on its edge.
    u, w = (x - 0.756) / 0.080, (z - 0.336) / 0.040
    s = np.maximum((np.abs(u) ** 4 + np.abs(w) ** 4) ** 0.25, 1e-6)
    near = (np.abs(x - 0.756) < 0.10) & (z > 0.280) & (z < 0.392) & (y > -0.530)
    face = near & ((y > -0.462) | (s < 0.86))
    # The balusters stand below, and are not part of it.
    face &= ~((s < 0.95) & (z < 0.300) & (y < -0.460))
    if not face.any() or (whole[face][:, 1].max() < -0.436):
        return p, n
    link = [set() for _ in whole]
    ours = one[faces]
    for t in ours[near[ours].any(1)]:
        for i in range(3):
            link[t[i]].update((t[i - 1], t[i - 2]))
    in_ = np.minimum(1.0, 0.97 / s)
    flat = np.stack([u * in_, w * in_], axis=1)
    inner = [k for k in np.nonzero(face)[0] if s[k] < 0.88 or y[k] > -0.440]
    for _ in range(60):
        for k in inner:
            flat[k] = flat[list(link[k])].mean(0)
    s = (np.abs(flat[:, 0]) ** 4 + np.abs(flat[:, 1]) ** 4) ** 0.25
    chip = 0.0035 * np.sin(flat[:, 0] * 5.1 + flat[:, 1] * 2.3 + 0.6) + 0.0025 * np.sin(flat[:, 0] * 11.0 - flat[:, 1] * 6.0)
    whole[face] = np.stack([0.756 + flat[:, 0] * 0.080, -0.450 + chip - 0.014 * s ** 6, 0.336 + flat[:, 1] * 0.040], axis=1)[face]
    out = np.zeros_like(whole)
    a, b, c = (whole[ours[:, i]] for i in range(3))
    np.add.at(out, ours.ravel(), np.repeat(np.cross(b - a, c - a), 3, axis=0))
    out /= np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-12)
    beside = face.copy()
    beside[[k for f in np.nonzero(face)[0] for k in link[f]]] = True
    n = np.where(beside[one][:, None], out[one], n)
    return whole[one], n


def write(name, v):
    a = doc['accessors'][prim['attributes'][name]]
    at = doc['bufferViews'][a['bufferView']].get('byteOffset', 0) + a.get('byteOffset', 0)
    body[at:at + len(v) * 12] = np.stack([v[:, 0], v[:, 2], -v[:, 1]], axis=1).astype('<f4').tobytes()


a = doc['accessors'][prim['indices']]
at = doc['bufferViews'][a['bufferView']].get('byteOffset', 0) + a.get('byteOffset', 0)
kind = {5123: '<u2', 5125: '<u4'}[a['componentType']]
faces = np.frombuffer(bytes(body[at:at + a['count'] * np.dtype(kind).itemsize]), kind).reshape(-1, 3).astype(np.int64)
before = p
p, n = mend(p, n, faces)
print('mended %d points at the end of the rail' % (np.abs(p - before).max(1) > 1e-4).sum())
write('POSITION', p)
write('NORMAL', n)
stone, snow, _, _ = sculpt.points_of(p)
white = sculpt.smooth(-0.010, 0.010, stone - snow)
thin = np.zeros(len(p))
for deep, much in ((0.035, 0.45), (0.065, 0.35), (0.100, 0.20)):
    a, b, _, _ = sculpt.points_of(p - n * deep)
    thin += much * sculpt.smooth(-0.012, 0.012, np.minimum(a, b))
# The lantern is not part of the sculpture: its snow is what is bright on it.
picture = np.asarray(Image.open(dusk).convert('L'), float) / 255
h, w = picture.shape
bright = picture[np.clip((uv[:, 1] * h).astype(int), 0, h - 1), np.clip((uv[:, 0] * w).astype(int), 0, w - 1)]
apart = np.minimum(np.abs(stone), np.abs(snow)) > 0.030
white = np.where(apart, (bright > 0.42) & (n[:, 2] > -0.3) & (p[:, 2] > 1.2), white)
thin = np.where(apart, 0.35, thin) * white
# The faces of the smooth lengths are large, so it may only change slowly.
near = cKDTree(p).query_ball_point(p, 0.09)
thin = np.array([thin[k].mean() for k in near]) * white
print('snow on %.0f%% of the points, thin on %.0f%%, on the lantern %d' % (100 * (white > 0.5).mean(), 100 * (thin > 0.4).mean(), apart.sum()))
ground = sculpt.smooth(0.002, 0.020, stone) * white * (np.abs(p[:, 0]) < 0.72) * (n[:, 2] > 0.5) * ~apart
colour = np.zeros((len(p), 4), np.uint8)
colour[:, 2] = np.round(ground * 255)
colour[:, 0], colour[:, 1] = np.round(white * 255), np.round(np.clip(thin, 0, 1) * 255)
# The lantern's iron. It is no part of the sculpture and stands above the rail.
colour[:, 3] = 255 - np.round(255 * (apart & (p[:, 2] - sculpt.rise(p[:, 1]) > 0.56)) * (1 - white))
if 'COLOR_0' in prim['attributes']:
    a = doc['accessors'][prim['attributes']['COLOR_0']]
    at = doc['bufferViews'][a['bufferView']]['byteOffset']
    body[at:at + colour.nbytes] = colour.tobytes()
else:
    while len(body) % 4:
        body.append(0)
    doc['bufferViews'].append({'buffer': 0, 'byteOffset': len(body), 'byteLength': colour.nbytes, 'target': 34962})
    doc['accessors'].append({'bufferView': len(doc['bufferViews']) - 1, 'componentType': 5121, 'normalized': True, 'count': len(p), 'type': 'VEC4'})
    prim['attributes']['COLOR_0'] = len(doc['accessors']) - 1
    body += colour.tobytes()
# The same deep snow from above, for the powder that her boots throw up: the
# ground from x -0.8 to 0.8 and from y 0.2 to -4.6.
across, along = np.meshgrid((np.arange(32) + 0.5) * 0.05 - 0.8, 0.2 - (np.arange(96) + 0.5) * 0.05)
top = np.full(across.shape, -9.0)
for up in np.arange(0.12, -0.12, -0.004):
    at = np.stack([across, along, sculpt.rise(along) + up], axis=-1).reshape(-1, 3)
    a, b, _, _ = sculpt.points_of(at)
    top = np.where((top < -8) & (np.minimum(a, b).reshape(top.shape) <= 0), at[:, 2].reshape(top.shape), top)
a, b, _, _ = sculpt.points_of(np.stack([across, along, top], axis=-1).reshape(-1, 3))
much = (sculpt.smooth(0.002, 0.020, a) * sculpt.smooth(-0.010, 0.010, a - b)).reshape(top.shape) * (np.abs(across) < 0.72) * (top > -8)
Image.fromarray(np.round(much * 255).astype(np.uint8)).save(os.path.join(os.path.dirname(path), 'deep.png'))
doc['buffers'][0]['byteLength'] = len(body)
text = json.dumps(doc, separators=(',', ':')).encode()
text += b' ' * (-len(text) % 4)
body += b'\0' * (-len(body) % 4)
with open(path, 'wb') as f:
    f.write(struct.pack('<III', 0x46546C67, 2, 28 + len(text) + len(body)) + struct.pack('<II', len(text), 0x4E4F534A) + text
            + struct.pack('<II', len(body), 0x004E4942) + bytes(body))
