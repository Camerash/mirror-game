"""python make.py snow SET.glb DUSK.webp
Tells the game's shader where the snow of the isles is, as
`../bridge/snow.py` does for the bridge: a colour for each point in `set.glb`
(red snow, green how thin it is, blue where it takes a step, alpha 0 on the
lanterns' iron), and `deep.png`, the deep snow seen from above. Run it after
`export`."""
import json
import os
import struct
import sys

import numpy as np
from PIL import Image
from scipy.spatial import cKDTree

import sculpt

path, dusk = sys.argv[1:3]
data = open(path, "rb").read()
size = struct.unpack("<I", data[12:16])[0]
doc = json.loads(data[20:20 + size])
body = bytearray(data[20 + size + 8:])


def read(index, width):
    a = doc["accessors"][index]
    view = doc["bufferViews"][a["bufferView"]]
    at = view.get("byteOffset", 0) + a.get("byteOffset", 0)
    return np.frombuffer(bytes(body[at:at + a["count"] * width * 4]), "<f4").reshape(-1, width).astype(np.float64)


prim = next(m for m in doc["meshes"] if m["name"].startswith("Set"))["primitives"][0]
p, n, uv = (read(prim["attributes"][k], w) for k, w in (("POSITION", 3), ("NORMAL", 3), ("TEXCOORD_0", 2)))
# The file has y up; the sculpture has z up.
p, n = (np.stack([v[:, 0], -v[:, 2], v[:, 1]], axis=1) for v in (p, n))
stone, snow, _, _ = sculpt.points_of(p)
white = sculpt.smooth(-0.010, 0.010, stone - snow)
thin = np.zeros(len(p))
for deep, much in ((0.035, 0.45), (0.065, 0.35), (0.100, 0.20)):
    a, b, _, _ = sculpt.points_of(p - n * deep)
    thin += much * sculpt.smooth(-0.012, 0.012, np.minimum(a, b))
# The lanterns are not part of the sculpture: their snow is what is bright on them.
picture = np.asarray(Image.open(dusk).convert("L"), float) / 255
h, w = picture.shape
bright = picture[np.clip((uv[:, 1] * h).astype(int), 0, h - 1), np.clip((uv[:, 0] * w).astype(int), 0, w - 1)]
apart = (np.minimum(np.abs(stone), np.abs(snow)) > 0.030) & (sculpt.PART == "bridges")
white = np.where(apart, (bright > 0.42) & (n[:, 2] > -0.3) & (p[:, 2] > 0.95), white)
thin = np.where(apart, 0.35, thin) * white
near = cKDTree(p).query_ball_point(p, 0.09)
thin = np.array([thin[k].mean() for k in near]) * white
ground = sculpt.smooth(0.002, 0.020, stone) * white * (np.abs(p[:, 2]) < 0.09) * (n[:, 2] > 0.5) * ~apart
colour = np.zeros((len(p), 4), np.uint8)
colour[:, 0], colour[:, 1], colour[:, 2] = np.round(white * 255), np.round(np.clip(thin, 0, 1) * 255), np.round(ground * 255)
colour[:, 3] = 255 - np.round(255 * (apart & (p[:, 2] > 0.48)) * (1 - white))
print("snow on %.0f%% of the points, on the lanterns %d" % (100 * (white > 0.5).mean(), apart.sum()))
if "COLOR_0" in prim["attributes"]:
    a = doc["accessors"][prim["attributes"]["COLOR_0"]]
    at = doc["bufferViews"][a["bufferView"]]["byteOffset"]
    body[at:at + colour.nbytes] = colour.tobytes()
else:
    body += b"\0" * (-len(body) % 4)
    doc["bufferViews"].append({"buffer": 0, "byteOffset": len(body), "byteLength": colour.nbytes, "target": 34962})
    doc["accessors"].append({"bufferView": len(doc["bufferViews"]) - 1, "componentType": 5121, "normalized": True, "count": len(p), "type": "VEC4"})
    prim["attributes"]["COLOR_0"] = len(doc["accessors"]) - 1
    body += colour.tobytes()
# The deep snow from above: the ground from x -6 to 1 and from y 6 to -1, as
# `walk` of the set in `world/two_lights.gd`.
dots = (np.arange(140) + 0.5) * 0.05
across, along = np.meshgrid(dots - 6.0, 6.0 - dots)
top = np.full(across.shape, -9.0)
for up in np.arange(0.12, -0.06, -0.006):
    open_ = top < -8
    at = np.stack([across[open_], along[open_], np.full(open_.sum(), up)], axis=-1)
    a, b, _, _ = sculpt.points_of(at)
    top[open_] = np.where(np.minimum(a, b) <= 0, up, -9.0)
a, b, _, _ = sculpt.points_of(np.stack([across, along, top], axis=-1).reshape(-1, 3))
much = (sculpt.smooth(0.002, 0.020, a) * sculpt.smooth(-0.010, 0.010, a - b)).reshape(top.shape) * (top > -8) * (top < 0.11)
Image.fromarray(np.round(much * 255).astype(np.uint8)).save(os.path.join(os.path.dirname(path), "deep.png"))
doc["buffers"][0]["byteLength"] = len(body)
text = json.dumps(doc, separators=(",", ":")).encode()
text += b" " * (-len(text) % 4)
body += b"\0" * (-len(body) % 4)
with open(path, "wb") as f:
    f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(text) + len(body)) + struct.pack("<II", len(text), 0x4E4F534A) + text
            + struct.pack("<II", len(body), 0x004E4942) + bytes(body))
