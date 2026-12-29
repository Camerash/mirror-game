"""The landings as a Blender scene: the bridge's materials, balusters, lamps and
two lights (`../bridge/scene.py`) on the shapes of `sculpt.py`. `make.py` puts
this in the place of the bridge's scene, so that the bridge's own scripts thin,
bake and export it."""
import importlib.util
import math
import os

import numpy as np

import sculpt

_spec = importlib.util.spec_from_file_location("bridge_scene", os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "bridge", "scene.py"))
_bridge = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(_bridge)
globals().update({k: v for k, v in vars(_bridge).items() if not k.startswith("__")})
_plain_mesh = _bridge.mesh_object
RING = 0.95          # its size beside the bridge's

# One sun for every place: beyond this mirror it comes from where it comes from
# beyond the bridge's. The mirror looks along (-1, 1), so the way is turned.
LIGHTS["morning"]["from"] = (0.62, 0.80, 0.47)


def mesh_object(name, v, f, smooth=True):
    if name == "Ring":
        # `export.py` makes the half ring at the origin, open to +y. Here it lies
        # on the last landing, open up the picture.
        c = math.sqrt(0.5)
        px, py = sculpt.LANDINGS["ring"][0]
        v = [(x * RING * c - y * RING * c + px, x * RING * c + y * RING * c + py, z + 0.010) for x, y, z in v]
    return _plain_mesh(name, v, f, smooth)


def balusters():
    shape = [(0.030, 0.05), (0.034, 0.066), (0.034, 0.082), (0.020, 0.092), (0.023, 0.103), (0.034, 0.130),
             (0.038, 0.155), (0.034, 0.180), (0.024, 0.207), (0.018, 0.229), (0.018, 0.242), (0.026, 0.250),
             (0.031, 0.260), (0.031, 0.282)]
    v, f = [], []

    def put(x, y):
        a, b = lathe(shape, (x, y, 0.0), 14)
        f.extend(tuple(i + len(v) for i in q) for q in b)
        v.extend(a)
    for number, ((px, py), (a, b), whole) in enumerate(sculpt.SPANS):
        for side in (-1, 1):
            first, last = sculpt.rail_ends((px, py), (a, b), whole, side)
            have = [g for g, which in sculpt.gates((px, py), (a, b), whole) if which == side]
            first += 0.125 if first in have else 0.07
            last -= 0.07 if last not in have and whole else 0.08 if not whole else 0.125
            many = max(int(round((last - first) / 0.125)), 1)
            for i in range(many + 1 if last - first > 0.05 else 0):
                s, t = first + (last - first) * i / many, side * sculpt.RAIL
                if number == 0 and abs(s - sculpt.GONE[side][0]) < sculpt.GONE[side][1] + 0.03:
                    continue
                put(px + a * s - b * t, py + b * s + a * t)
    for (px, py), _, walls, _ in sculpt.LANDINGS.values():
        for a, b in walls:
            for i in range(7):
                t = (i - 3) * 0.118
                put(px + a * sculpt.EDGE + b * t, py + b * sculpt.EDGE + a * t)
    obj = mesh_object("Balusters", v, f)
    attribute(obj, "snow", np.zeros(len(v)))
    attribute(obj, "number", np.full(len(v), 0.55))
    attribute(obj, "joint", np.zeros(len(v)))
    obj.data.materials.append(bpy.data.materials["Stone"])
    return obj


LAMP = 0.82


def lamp_at(x, y):
    """The bridge's lamp, a little smaller."""
    sculpt.RAIL_X = 0.0
    made = _bridge.lamp(1, 0.0)
    for part in made:
        for v in part.data.vertices:
            v.co = (v.co.x * LAMP + x, v.co.y * LAMP + y, (v.co.z - 0.60) * LAMP + 0.52)
    return made


def everything(path):
    parts = [sculpted(path), balusters()]
    for at in sculpt.LAMPS:
        parts += lamp_at(*at)
    return parts
