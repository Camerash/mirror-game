"""The isles as a Blender scene: the bridge's materials, balusters, lamp and two
lights (`../bridge/scene.py`) on the shapes of `sculpt.py`. `make.py` puts this in
the place of the bridge's scene, so that the bridge's own scripts thin, bake and
export it."""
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
_plain_stone = _bridge.stone_and_snow
RING = 0.95          # its size beside the bridge's

# One sun for every place. The mirror looks along (-1, 1), and the sun stands square
# to that: so the islands, which no mirror changes, and the images of the bridges
# have the sun on the same side.
LIGHTS["morning"]["from"] = (0.714, 0.714, 0.47)
NEEDLES = (0.030, 0.062, 0.050)


def mesh_object(name, v, f, smooth=True):
    if name == "Ring":
        # `export.py` makes the half ring at the origin, open to +y. Here it lies
        # on its island, open up the picture.
        c = math.sqrt(0.5)
        px, py = sculpt.ISLANDS["ring"][0]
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
    for number, (px, py) in enumerate(sculpt.SPANS):
        for side in (-1, 1):
            first, last = sculpt.GATE + 0.125, sculpt.STEP - sculpt.GATE - 0.125
            many = int(round((last - first) / 0.125))
            for i in range(many + 1):
                at = first + (last - first) * i / many
                if number == 0 and abs(at - sculpt.GONE[side][0]) < sculpt.GONE[side][1] + 0.03:
                    continue
                put(px - at, py - side * sculpt.RAIL)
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


def stone_and_snow():
    """The bridge's, and the needles of the pines (`joint` is -1 there)."""
    m = _plain_stone()
    t = m.node_tree
    last = t.nodes["Principled BSDF"].inputs["Base Color"].links[0].from_node
    joint = next(n for n in t.nodes if n.type == "ATTRIBUTE" and n.attribute_name == "joint")
    pine = t.nodes.new("ShaderNodeMapRange")
    pine.inputs["From Min"].default_value, pine.inputs["From Max"].default_value = -0.35, -0.65
    t.links.new(joint.outputs["Fac"], pine.inputs[0])
    x = t.nodes.new("ShaderNodeMix")
    x.data_type = "RGBA"
    t.links.new(pine.outputs[0], x.inputs[0])
    t.links.new(last.inputs[6].links[0].from_socket, x.inputs[6])
    x.inputs[7].default_value = (*NEEDLES, 1)
    t.links.new(x.outputs[2], last.inputs[6])
    return m


_bridge.stone_and_snow = stone_and_snow


def everything(path):
    if sculpt.PART == "land":
        return [sculpted(path)]
    at, side = sculpt.LAMP_POST
    return [sculpted(path), balusters()] + lamp_at(-at, -side * sculpt.RAIL)
