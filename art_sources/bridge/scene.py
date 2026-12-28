"""The bridge as a Blender scene: the sculpted stone and snow, the turned
balusters, the lamp, their materials and the two lights. Used by `preview.py`
and `bake.py`. Blender's +y is the game's -z."""
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sculpt  # noqa: E402


def fresh():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.render.threads_mode = "FIXED"
    scene.render.threads = int(os.environ.get("THREADS", "4"))
    scene.view_settings.view_transform = "Standard"
    return scene


def mesh_object(name, v, f, smooth=True):
    mesh = bpy.data.meshes.new(name)
    f = np.asarray(f, dtype=np.int32)
    if f.ndim == 2:
        mesh.vertices.add(len(v))
        mesh.vertices.foreach_set("co", np.asarray(v, dtype=np.float32).ravel())
        n = f.shape[1]
        mesh.loops.add(f.size)
        mesh.loops.foreach_set("vertex_index", f.ravel())
        mesh.polygons.add(len(f))
        mesh.polygons.foreach_set("loop_start", np.arange(0, f.size, n, dtype=np.int32))
        mesh.update(calc_edges=True)
    mesh.polygons.foreach_set("use_smooth", np.full(len(mesh.polygons), smooth))
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    return obj


def attribute(obj, name, values):
    a = obj.data.attributes.new(name, "FLOAT", "POINT")
    a.data.foreach_set("value", np.asarray(values, dtype=np.float32))


def sculpted(path):
    data = np.load(path)
    obj = mesh_object("Bridge", data["v"], data["f"])
    attribute(obj, "snow", data["snow"])
    attribute(obj, "number", data["number"])
    attribute(obj, "joint", data["joint"])
    obj.data.materials.append(stone_and_snow())
    return obj


def lathe(profile, at, sides=20, squash=1.0):
    v, f = [], []
    for r, z in profile:
        for s in range(sides):
            a = math.tau * s / sides
            v.append((at[0] + r * math.cos(a) * squash, at[1] + r * math.sin(a), at[2] + z))
    rings = len(profile)
    for k in range(rings - 1):
        for s in range(sides):
            a, b = k * sides + s, k * sides + (s + 1) % sides
            f.append((a, b, b + sides, a + sides))
    return v, f


def balusters():
    """Turned stone, between the plinth and the rail."""
    shape = [(0.040, 0.05), (0.044, 0.068), (0.044, 0.088), (0.026, 0.100), (0.030, 0.112), (0.045, 0.142),
             (0.050, 0.170), (0.045, 0.198), (0.032, 0.228), (0.024, 0.252), (0.024, 0.266), (0.034, 0.274),
             (0.041, 0.286), (0.041, 0.310)]
    v, f = [], []
    for side in (-1, 1):
        y = sculpt.RAIL_END[side] - 0.11
        while y > -sculpt.LENGTH + 0.05:
            if all(abs(y - p) > 0.16 for p in sculpt.POSTS[side]):
                a, b = lathe(shape, (side * sculpt.RAIL_X, y, float(sculpt.rise(np.float64(y)))))
                f += [tuple(i + len(v) for i in q) for q in b]
                v += a
            y -= 0.158
    obj = mesh_object("Balusters", v, f)
    attribute(obj, "snow", np.zeros(len(v)))
    attribute(obj, "number", np.full(len(v), 0.55))
    attribute(obj, "joint", np.zeros(len(v)))
    obj.data.materials.append(bpy.data.materials["Stone"])
    return obj


def lamp(side=1, y=-1.75):
    """An iron lantern on a post of the parapet, with snow on its roof."""
    foot = float(sculpt.rise(np.float64(y))) + 0.60
    x = side * sculpt.RAIL_X
    iron = [(0.062, 0.0), (0.062, 0.03), (0.040, 0.05), (0.030, 0.10), (0.020, 0.14), (0.017, 0.30), (0.024, 0.315),
            (0.017, 0.33), (0.015, 0.62), (0.026, 0.64), (0.016, 0.66), (0.040, 0.70), (0.058, 0.72), (0.058, 0.735)]
    parts = [lathe(iron, (x, y, foot), 16)]
    glass_low, glass_high = 0.735, 0.93
    v, f = [], []

    def add(part):
        a, b = part
        f.extend(tuple(i + len(v) for i in q) for q in b)
        v.extend(a)
    add(parts[0])
    # The cage: four slanted bars, a collar and a roof.
    for a in range(4):
        t = math.pi / 4 + a * math.pi / 2
        lo, hi = 0.055, 0.085
        c, s = math.cos(t), math.sin(t)
        w = 0.007
        p = []
        for r, z in ((lo, glass_low), (hi, glass_high)):
            for dx, dy in ((-w, -w), (w, -w), (w, w), (-w, w)):
                p.append((x + r * c + dx, y + r * s + dy, foot + z))
        add((p, [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]))
    add(lathe([(0.0, 0.925), (0.110, 0.925), (0.112, 0.94), (0.070, 0.985), (0.034, 1.015), (0.030, 1.03), (0.012, 1.045), (0.016, 1.06), (0.0, 1.085)], (x, y, foot), 16))
    iron_obj = mesh_object("LampIron", v, f)
    iron_obj.data.materials.append(plain("Iron", (0.030, 0.034, 0.042), 0.55))
    glass = lathe([(0.046, glass_low), (0.074, glass_high)], (x, y, foot), 4)
    glass_obj = mesh_object("LampGlass", *glass, smooth=False)
    glass_obj.rotation_euler = (0, 0, 0)
    glass_obj.data.materials.append(plain("Pane", (0.16, 0.19, 0.24), 0.2))
    cap = lathe([(0.112, 0.938), (0.124, 0.955), (0.118, 0.982), (0.088, 1.022), (0.050, 1.052), (0.0, 1.066)], (x + 0.004, y, foot), 24)
    snow = mesh_object("LampSnow", *cap)
    snow.data.materials.append(plain("LampSnowMat", SNOW, 0.8))
    return [iron_obj, glass_obj, snow]


SNOW = (0.86, 0.88, 0.92)


def plain(name, colour, rough):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*colour, 1)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Specular IOR Level"].default_value = 0.2
    return m


def stone_and_snow():
    m = bpy.data.materials.new("Stone")
    m.use_nodes = True
    t = m.node_tree
    n, link = t.nodes, t.links
    b = n["Principled BSDF"]
    b.inputs["Roughness"].default_value = 0.85
    b.inputs["Specular IOR Level"].default_value = 0.15

    def node(kind, **values):
        made = n.new(kind)
        for key, value in values.items():
            if key in made.inputs:
                made.inputs[key].default_value = value
            else:
                setattr(made, key, value)
        return made

    def ramp(source, *stops):
        r = node("ShaderNodeValToRGB")
        while len(r.color_ramp.elements) < len(stops):
            r.color_ramp.elements.new(0.5)
        for e, (at, c) in zip(r.color_ramp.elements, stops):
            e.position, e.color = at, (*c, 1)
        link.new(source, r.inputs[0])
        return r.outputs[0]

    def mix(kind, factor, a, c):
        x = node("ShaderNodeMix", data_type="RGBA", blend_type=kind)
        for index, value in ((0, factor), (6, a), (7, c)):
            if hasattr(value, "links"):
                link.new(value, x.inputs[index])
            else:
                x.inputs[index].default_value = value if index == 0 else (*value, 1)
        return x.outputs[2]

    place = node("ShaderNodeTexCoord").outputs["Object"]

    def tex(scale, detail=6.0, rough=0.6):
        x = node("ShaderNodeTexNoise", Scale=scale, Detail=detail, Roughness=rough)
        link.new(place, x.inputs["Vector"])
        return x.outputs[0]

    number = node("ShaderNodeAttribute", attribute_name="number").outputs["Fac"]
    snow = node("ShaderNodeAttribute", attribute_name="snow").outputs["Fac"]
    stone = ramp(number, (0.0, (0.155, 0.160, 0.172)), (0.45, (0.235, 0.232, 0.232)), (0.75, (0.290, 0.275, 0.258)), (1.0, (0.345, 0.330, 0.310)))
    stone = mix("MULTIPLY", 0.75, stone, ramp(tex(3.4), (0.30, (0.50, 0.52, 0.56)), (0.68, (1.15, 1.12, 1.08))))
    stone = mix("MULTIPLY", 0.55, stone, ramp(tex(38.0, 4.0), (0.30, (0.55, 0.55, 0.57)), (0.62, (1.12, 1.12, 1.12))))
    # Lichen, a wet dark foot, dirt in the joints, frost on what looks up.
    stone = mix("MIX", ramp(tex(6.5, 5.0), (0.60, (0, 0, 0)), (0.72, (0.42, 0.42, 0.42))), stone, (0.170, 0.190, 0.140))
    apart = node("ShaderNodeSeparateXYZ")
    link.new(place, apart.inputs[0])
    wet = node("ShaderNodeMapRange", **{"From Min": sculpt.WATER + 0.05, "From Max": sculpt.WATER + 0.55, "To Min": 0.30, "To Max": 1.0})
    link.new(apart.outputs[2], wet.inputs[0])
    stone = mix("MULTIPLY", 1.0, stone, wet.outputs[0])
    joint = node("ShaderNodeAttribute", attribute_name="joint").outputs["Fac"]
    stone = mix("MULTIPLY", 0.9, stone, ramp(joint, (0.10, (1, 1, 1)), (0.85, (0.26, 0.26, 0.29))))
    geometry = node("ShaderNodeNewGeometry")
    up = node("ShaderNodeSeparateXYZ")
    link.new(geometry.outputs["Normal"], up.inputs[0])
    dust = node("ShaderNodeMath", operation="MULTIPLY")
    link.new(ramp(up.outputs[2], (0.45, (0, 0, 0)), (0.95, (0.55, 0.55, 0.55))), dust.inputs[0])
    link.new(ramp(tex(14.0, 5.0), (0.42, (0, 0, 0)), (0.62, (1, 1, 1))), dust.inputs[1])
    stone = mix("MIX", dust.outputs[0], stone, SNOW)
    flakes = ramp(tex(60.0, 3.0), (0.25, (0.93, 0.94, 0.96)), (0.70, (1.0, 1.0, 1.0)))
    white = mix("MULTIPLY", 1.0, SNOW, flakes)
    link.new(mix("MIX", snow, stone, white), b.inputs["Base Color"])
    bump = node("ShaderNodeBump", Strength=0.55, Distance=0.006)
    link.new(tex(90.0, 6.0, 0.7), bump.inputs["Height"])
    fade = node("ShaderNodeMapRange", **{"To Min": 0.60, "To Max": 0.16})
    link.new(snow, fade.inputs[0])
    link.new(fade.outputs[0], bump.inputs["Strength"])
    link.new(bump.outputs[0], b.inputs["Normal"])
    return m


def plain_stone():
    """For the light alone: the right brightness of stone and snow for the
    bounces, with a little grain, and nothing slow."""
    m = bpy.data.materials["Stone"]
    t = m.node_tree
    b = t.nodes["Principled BSDF"]
    for link in list(b.inputs["Base Color"].links) + list(b.inputs["Normal"].links):
        t.links.remove(link)
    snow = t.nodes.new("ShaderNodeAttribute")
    snow.attribute_name = "snow"
    x = t.nodes.new("ShaderNodeMix")
    x.data_type = "RGBA"
    t.links.new(snow.outputs["Fac"], x.inputs[0])
    x.inputs[6].default_value = (0.21, 0.205, 0.20, 1)
    x.inputs[7].default_value = (*SNOW, 1)
    t.links.new(x.outputs[2], b.inputs["Base Color"])
    grain = t.nodes.new("ShaderNodeTexNoise")
    grain.inputs["Scale"].default_value, grain.inputs["Detail"].default_value = 75.0, 2.0
    where = t.nodes.new("ShaderNodeTexCoord")
    t.links.new(where.outputs["Object"], grain.inputs["Vector"])
    bump = t.nodes.new("ShaderNodeBump")
    bump.inputs["Distance"].default_value = 0.006
    fade = t.nodes.new("ShaderNodeMapRange")
    fade.inputs["To Min"].default_value, fade.inputs["To Max"].default_value = 0.55, 0.16
    t.links.new(snow.outputs["Fac"], fade.inputs[0])
    t.links.new(fade.outputs[0], bump.inputs["Strength"])
    t.links.new(grain.outputs[0], bump.inputs["Height"])
    t.links.new(bump.outputs[0], b.inputs["Normal"])


# Directions point from the place to the light, in Blender's axes, for the
# real half. The game mirrors the morning's for the other side.
LIGHTS = {
    "dusk": {"from": (-0.55, 0.30, 0.78), "colour": (0.62, 0.76, 1.0), "strength": 0.95, "angle": 34,
             "zenith": (0.150, 0.225, 0.420), "horizon": (0.250, 0.330, 0.500), "below": (0.030, 0.042, 0.070), "sky": 0.80},
    "morning": {"from": (0.80, -0.62, 0.47), "colour": (1.0, 0.70, 0.40), "strength": 5.4, "angle": 2.2,
                "zenith": (0.36, 0.40, 0.56), "horizon": (0.95, 0.66, 0.50), "below": (0.16, 0.11, 0.10), "sky": 0.72},
}


def light(scene, name):
    for obj in [o for o in scene.objects if o.type == "LIGHT"]:
        bpy.data.objects.remove(obj)
    spec = LIGHTS[name]
    sun = bpy.data.lights.new("Sun", "SUN")
    sun.energy, sun.color, sun.angle = spec["strength"], spec["colour"], math.radians(spec["angle"])
    obj = bpy.data.objects.new("Sun", sun)
    obj.rotation_euler = Vector(spec["from"]).to_track_quat("Z", "Y").to_euler()
    scene.collection.objects.link(obj)
    world = bpy.data.worlds.new(name)
    scene.world = world
    world.use_nodes = True
    t = world.node_tree
    where = t.nodes.new("ShaderNodeTexCoord")
    apart = t.nodes.new("ShaderNodeSeparateXYZ")
    ramp = t.nodes.new("ShaderNodeValToRGB")
    t.links.new(where.outputs["Generated"], apart.inputs[0])
    half = t.nodes.new("ShaderNodeMapRange")
    half.inputs["From Min"].default_value = -1.0
    t.links.new(apart.outputs[2], half.inputs[0])
    t.links.new(half.outputs[0], ramp.inputs[0])
    stops = ((0.40, "below"), (0.52, "horizon"), (0.95, "zenith"))
    ramp.color_ramp.elements.new(0.5)
    for e, (at, key) in zip(ramp.color_ramp.elements, stops):
        e.position, e.color = at, (*spec[key], 1)
    back = t.nodes["Background"]
    t.links.new(ramp.outputs[0], back.inputs[0])
    back.inputs[1].default_value = spec["sky"]


def water(scene):
    """Only for the preview: the dark water, which also darkens the bake's feet."""
    size = 40
    obj = mesh_object("Water", [(-size, -size, sculpt.WATER), (size, -size, sculpt.WATER), (size, size, sculpt.WATER), (-size, size, sculpt.WATER)], [(0, 1, 2, 3)], False)
    obj.data.materials.append(plain("WaterMat", (0.020, 0.032, 0.055), 0.08))
    return obj


def everything(path):
    parts = [sculpted(path), balusters()] + lamp(1, sculpt.POSTS[1][0]) + lamp(-1, sculpt.POSTS[-1][1])
    return parts
