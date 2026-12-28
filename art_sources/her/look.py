"""Renders her from the sides of the drawing, beside the drawing.

    python look.py HER.blend OUT.jpg [samples] [body|head]
"""
import math
import sys
from pathlib import Path

import bpy
import numpy as np
from mathutils import Vector
from PIL import Image

HERE = Path(__file__).resolve().parent
DRAWING = HERE.parents[1] / 'docs/art/her/beanie_b.jpg'
UNIT = 0.8 / 570                        # the drawing's dots are this large
VIEWS = ((0, 197), (38, 473), (180, 745))   # turn, and the middle of the figure


def scene_for(size, samples):
    s = bpy.context.scene
    s.render.engine = 'CYCLES'
    s.cycles.samples = samples
    s.cycles.use_denoising = True
    s.cycles.device = 'CPU'
    s.render.resolution_x, s.render.resolution_y = size
    s.view_settings.view_transform = 'Standard'
    w = bpy.data.worlds.get('Look') or bpy.data.worlds.new('Look')
    s.world = w
    w.node_tree.nodes['Background'].inputs[0].default_value = (0.74, 0.76, 0.81, 1)
    w.node_tree.nodes['Background'].inputs[1].default_value = 0.86
    for name, energy, way in (('Key', 1.25, (0.35, 0.8, -0.8)), ('Rim', 0.9, (-0.9, -0.8, -0.25))):
        sun = bpy.data.lights.new(name, 'SUN')
        sun.energy, sun.angle = energy, 1.6
        o = bpy.data.objects.new(name, sun)
        o.rotation_euler = Vector(way).to_track_quat('-Z', 'Y').to_euler()
        s.collection.objects.link(o)
    cam = bpy.data.objects.new('Cam', bpy.data.cameras.new('Cam'))
    cam.data.type = 'ORTHO'
    s.collection.objects.link(cam)
    s.camera = cam
    return s, cam


def shoot(s, cam, turn, middle, wide, path):
    a = math.radians(turn)
    cam.location = Vector((math.sin(a) * 3, -math.cos(a) * 3, middle))
    cam.rotation_euler = (math.pi / 2, 0, a)
    cam.data.ortho_scale = wide
    s.render.filepath = path
    bpy.ops.render.render(write_still=True)


def main(blend, out, samples=24, what='body'):
    bpy.ops.wm.open_mainfile(filepath=blend)
    x0, y0, w, h = (-130, 150, 260, 600) if what == 'body' else (-105, 150, 210, 240)
    k = 1.7 if what == 'body' else 3.6
    size = (int(w * k), int(h * k))
    s, cam = scene_for(size, samples)
    art = Image.open(DRAWING).convert('RGB')
    row = []
    for turn, mid in VIEWS:
        row.append(art.crop((mid + x0, y0, mid + x0 + w, y0 + h)).resize(size, Image.LANCZOS))
        shoot(s, cam, -turn if turn == 38 else turn, (730 - y0 - h / 2) * UNIT, max(w, h) * UNIT, '/tmp/her_look.png')
        row.append(Image.open('/tmp/her_look.png').convert('RGB'))
    sheet = Image.new('RGB', (size[0] * 6, size[1]))
    for i, im in enumerate(row):
        sheet.paste(im, (i * size[0], 0))
    sheet.save(out, quality=90)


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2], int(sys.argv[3]) if len(sys.argv) > 3 else 24, sys.argv[4] if len(sys.argv) > 4 else 'body')
