"""Writes her for the game and checks what it gets.

    python export.py [DIR]

DIR has her.blend; without DIR it is the one here. If colour.png and normal.png
are beside it, the game gets these pictures too.

glTF is +Y up: her front (-Y here) becomes +Z, which `world/character_visual.gd`
expects. She is 0.8 high with her feet at the origin. The pictures are beside
the model, because the two kinds of light in the game use them differently.
"""
import json
import struct
import sys
from pathlib import Path

import bpy
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
TARGET = ROOT / 'assets/character/her.glb'
ACTIONS = ('Idle', 'Walk', 'Raise', 'RaiseHold', 'Give', 'Reach', 'ReachHold', 'Lower', 'Lift', 'LiftHold', 'Wave', 'Wake', 'Fall', 'Land')
TRIANGLES, HEIGHT = 15000, 0.8


def export(folder):
    bpy.ops.wm.open_mainfile(filepath=str(folder / 'her.blend'))
    rig, her = bpy.data.objects['Girl'], bpy.data.objects['Her']
    rig.animation_data.action = None
    for pb in rig.pose.bones:
        pb.rotation_quaternion, pb.location = (1, 0, 0, 0), (0, 0, 0)
    her.data.materials.clear()
    her.data.materials.append(bpy.data.materials.new('Her'))
    her.data.color_attributes.active_color = her.data.color_attributes['Kind']
    her.data.color_attributes.render_color_index = 0
    bpy.ops.object.select_all(action='DESELECT')
    rig.select_set(True)
    her.select_set(True)
    bpy.ops.export_scene.gltf(
        filepath=str(TARGET), export_format='GLB', use_selection=True, export_yup=True, export_apply=False, export_extras=False,
        export_vertex_color='ACTIVE', export_all_vertex_colors=False, export_tangents=False, export_image_format='NONE',
        export_animations=True, export_animation_mode='ACTIONS', export_force_sampling=True, export_frame_step=1,
        export_optimize_animation_size=True, export_anim_single_armature=True, export_skins=True, export_all_influences=False,
        export_morph=False, export_rest_position_armature=True, export_reset_pose_bones=True)
    for name in ('colour', 'normal'):
        if (folder / (name + '.png')).exists():
            Image.open(folder / (name + '.png')).save(TARGET.with_name('her_%s.webp' % name), quality=94, method=6)


def check():
    data = TARGET.read_bytes()
    doc = json.loads(data[20:20 + struct.unpack_from('<I', data, 12)[0]])
    prim = [p for m in doc['meshes'] for p in m['primitives']]
    count = sum(doc['accessors'][p['indices']]['count'] // 3 for p in prim)
    lo = min(doc['accessors'][p['attributes']['POSITION']]['min'][1] for p in prim)
    hi = max(doc['accessors'][p['attributes']['POSITION']]['max'][1] for p in prim)
    names = sorted(a['name'] for a in doc['animations'])
    print('### %d triangles, %.4f..%.4f high, %d bones, %.1f MB' % (count, lo, hi, len(doc['skins'][0]['joints']), len(data) / 1e6), prim[0]['attributes'].keys())
    wrong = []
    if names != sorted(ACTIONS):
        wrong.append('motions %s' % names)
    if abs(lo) > 0.002 or abs(hi - HEIGHT) > 0.004:
        wrong.append('height')
    if count > TRIANGLES:
        wrong.append('triangles')
    print('### export', 'right' if not wrong else 'WRONG: ' + ', '.join(wrong))
    return wrong


if __name__ == '__main__':
    export(Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else Path(__file__).resolve().parent)
    sys.exit(1 if check() else 0)
