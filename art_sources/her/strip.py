"""Pictures of a motion, frame by frame, from her side and from the game's eye.

    python strip.py HER.blend ACTION OUT.jpg [count] [turn] [tilt]
"""
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from look import scene_for


def main(blend, name, out, count=8, turn=-90.0, tilt=0.0, size=(230, 330)):
    bpy.ops.wm.open_mainfile(filepath=blend)
    s, cam = scene_for(size, 6)
    rig = bpy.data.objects['Girl']
    act = bpy.data.actions[name]
    rig.animation_data.action = act
    if act.slots:
        rig.animation_data.action_slot = act.slots[0]
    bpy.ops.mesh.primitive_plane_add(size=6)
    end = act.frame_end
    loop = name in ('Idle', 'Walk') or name.endswith('Hold')
    sheet = Image.new('RGB', (size[0] * count, size[1]))
    for i in range(count):
        s.frame_set(round(end * i / (count if loop else count - 1)))
        a, b = math.radians(turn), math.radians(tilt)
        way = Vector((math.sin(a) * math.cos(b), -math.cos(a) * math.cos(b), math.sin(b)))
        cam.location = Vector((0, 0, 0.42)) + way * 3
        cam.rotation_euler = (math.pi / 2 - b, 0, a)
        cam.data.ortho_scale = 1.0
        s.render.filepath = '/tmp/strip_%s_%d.png' % (name, turn)
        bpy.ops.render.render(write_still=True)
        sheet.paste(Image.open(s.render.filepath).convert('RGB'), (i * size[0], 0))
    sheet.save(out, quality=88)


if __name__ == '__main__':
    a = sys.argv
    main(a[1], a[2], a[3], int(a[4]) if len(a) > 4 else 8, float(a[5]) if len(a) > 5 else -90.0, float(a[6]) if len(a) > 6 else 0.0)
