"""Puts her together: one skinned mesh, one picture, her bones.

    python build.py OUTDIR [--no-shade]

Writes OUTDIR/her.blend, colour.png and normal.png. The shade that lies in the
folds of her cloth is computed by Cycles and multiplied into the colour. Needs
bpy, numpy and scipy.
"""
import sys
from pathlib import Path

import bpy
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

sys.path.insert(0, str(Path(__file__).resolve().parent))
import paint
import shape

# The kind of cloth, for the game's shader (red of the point colour, in eighths).
KIND = {'Coat': 0, 'Beanie': 1, 'Hair': 2, 'Skin': 3, 'Eye': 4, 'Boots': 5, 'Mitten': 1, 'Pompom': 1, 'Tights': 0, 'Horn': 5, 'Cord': 0}


def mesh_of(parts, boxes, name):
    verts, faces, uvs, kinds, weights = [], [], [], [], []
    S = paint.SIZE
    for p in parts:
        x, y, w, h = boxes[p.name]
        rows, cols = p.rings.shape[:2]
        base = len(verts)
        verts += [tuple(q) for q in p.rings.reshape(-1, 3)]
        kinds += [KIND[p.cloth]] * (rows * cols)
        for q in p.rings.reshape(-1, 3):
            weights.append({b: float(k) for b, k in p.weights(q).items() if k > 0.004})
        at = lambda i, j: ((x + p.u[i] * w) / S, 1.0 - (y + (1.0 - p.v[j]) * h) / S)
        for j in range(rows - 1):
            for i in range(cols):
                k = (i + 1) % cols
                faces.append((base + j * cols + i, base + j * cols + k, base + (j + 1) * cols + k, base + (j + 1) * cols + i))
                uvs += [at(i, j), at(i + 1, j), at(i + 1, j + 1), at(i, j + 1)]
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    me.update()
    layer = me.uv_layers.new(name='UVMap')
    layer.data.foreach_set('uv', np.array(uvs, float).ravel())
    lids(me, [p.name in ('Head', 'Eye.L', 'Eye.R') for p in parts for _ in range(p.rings.shape[0] * p.rings.shape[1])])
    col = me.color_attributes.new('Kind', 'FLOAT_COLOR', 'POINT')
    c = np.zeros((len(verts), 4))
    c[:, 0] = np.array(kinds) / 8.0
    # Green: her left side.
    c[:, 1] = np.array(verts)[:, 0] > 0
    c[:, 3] = 1.0
    col.data.foreach_set('color', c.ravel())
    me.polygons.foreach_set('use_smooth', [True] * len(faces))
    obj = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(obj)
    return obj, weights


def lids(me, face):
    """The second layer of places on the picture: where each point of her face
    lies from her eye (`shape.by_eye`)."""
    layer = me.uv_layers.get('Eyes') or me.uv_layers.new(name='Eyes', do_init=False)
    at = np.array([shape.by_eye(v.co) if face[v.index] else shape.NO_EYE for v in me.vertices])
    index = np.empty(len(me.loops), int)
    me.loops.foreach_get('vertex_index', index)
    # The picture is stored from the top down in the game.
    layer.data.foreach_set('uv', np.stack([at[index, 0], 1.0 - at[index, 1]], axis=1).ravel())
    me.uv_layers.active = me.uv_layers['UVMap']


def picture(name, data, colour):
    img = bpy.data.images.get(name) or bpy.data.images.new(name, data.shape[1], data.shape[0], alpha=False)
    img.colorspace_settings.name = 'sRGB' if colour else 'Non-Color'
    px = np.ones((data.shape[0], data.shape[1], 4), np.float32)
    px[..., :3] = data[::-1]
    img.pixels.foreach_set(px.ravel())
    img.update()
    return img


def cloth(colour, normal):
    mat = bpy.data.materials.new('Her')
    n = mat.node_tree.nodes
    link = mat.node_tree.links
    b = n['Principled BSDF']
    b.inputs['Roughness'].default_value = 0.85
    b.inputs['Specular IOR Level'].default_value = 0.2
    c = n.new('ShaderNodeTexImage')
    c.image = colour
    link.new(c.outputs['Color'], b.inputs['Base Color'])
    t = n.new('ShaderNodeTexImage')
    t.image = normal
    m = n.new('ShaderNodeNormalMap')
    link.new(t.outputs['Color'], m.inputs['Color'])
    link.new(m.outputs['Normal'], b.inputs['Normal'])
    return mat


def shade(parts, boxes, size=1024, samples=48):
    """How much sky reaches each dot: Cycles' ambient occlusion."""
    scene = bpy.context.scene
    own = [p for p in parts if not p.mirror]
    obj, _ = mesh_of(own, boxes, 'Shade')
    rest, _ = mesh_of([p for p in parts if p.mirror], boxes, 'Others')
    mat = bpy.data.materials.new('Bake')
    node = mat.node_tree.nodes.new('ShaderNodeTexImage')
    img = bpy.data.images.new('Shade', size, size, float_buffer=True)
    node.image = img
    mat.node_tree.nodes.active = node
    obj.data.materials.append(mat)
    scene.render.engine = 'CYCLES'
    scene.cycles.samples = samples
    scene.cycles.device = 'CPU'
    world = bpy.data.worlds.get('World') or bpy.data.worlds.new('World')
    scene.world = world
    world.light_settings.distance = 0.11
    scene.render.bake.margin = 6
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.bake(type='AO')
    a = np.empty(size * size * 4, np.float32)
    img.pixels.foreach_get(a)
    a = a.reshape(size, size, 4)[::-1, :, 0].astype(float)
    for o in (obj, rest):
        bpy.data.objects.remove(o)
    a = gaussian_filter(a, 0.8)
    big = Image.fromarray((np.clip(a, 0, 1) * 65535).astype(np.uint16)).resize((paint.SIZE, paint.SIZE), Image.BICUBIC)
    return np.asarray(big, float) / 65535


def bones(name='Girl'):
    data = bpy.data.armatures.new('HerBones')
    rig = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.select_all(action='DESELECT')
    rig.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT')
    for b, (head, tail, parent) in shape.BONES.items():
        e = data.edit_bones.new(b)
        e.head, e.tail, e.roll = head, tail, 0.0
        e.use_deform = b != 'Root'
        if parent:
            e.parent = data.edit_bones[parent]
    bpy.ops.object.mode_set(mode='OBJECT')
    for pb in rig.pose.bones:
        pb.rotation_mode = 'QUATERNION'
    return rig


def main(out, shaded=True):
    out = Path(out)
    out.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    parts = shape.all_parts()
    boxes, colour, normal = paint.pictures(parts)
    if shaded:
        a = shade(parts, boxes)
        k = np.clip(a, 0, 1)[..., None]
        # Shade in cloth is not black: it takes the colour of the cloth again.
        tint = 0.55 + 0.45 * colour / np.maximum(colour.max(axis=-1, keepdims=True), 1e-3)
        much = np.full(colour.shape[:2] + (1,), 0.62)
        x, y, w, h = boxes['Head']
        much[y - 4:y + h + 4, x - 4:x + w + 4] = 0.32
        for name, (x, y, w, h) in boxes.items():
            if name.startswith('Fringe'):
                much[y - 4:y + h + 4, x - 4:x + w + 4] = 0.22
        dark = 1 - (1 - k) * much * (1.55 - 0.75 * tint)
        # Light goes into skin and comes out red: its shade is warm, never grey.
        for name in ('Head', 'Neck', 'Hand.L', 'Hand.R'):
            if name in boxes and next(p for p in parts if p.name == name).cloth == 'Skin':
                x, y, w, h = boxes[name]
                at = np.s_[y - 4:y + h + 4, x - 4:x + w + 4]
                dark[at] = np.clip(k[at], 0.02, 1) ** (np.array([0.13, 0.20, 0.215]) if name == 'Head' else np.array([0.32, 0.46, 0.49]))
        colour = colour * dark
        colour = np.clip(colour, 0, 1)
    Image.fromarray((colour * 255 + 0.5).astype(np.uint8)).save(out / 'colour.png')
    Image.fromarray(((normal * 0.5 + 0.5) * 255 + 0.5).astype(np.uint8)).save(out / 'normal.png')
    obj, weights = mesh_of(parts, boxes, 'Her')
    ci = bpy.data.images.load(str(out / 'colour.png'))
    ni = bpy.data.images.load(str(out / 'normal.png'))
    ci.name, ni.name = 'her_colour', 'her_normal'
    ni.colorspace_settings.name = 'Non-Color'
    obj.data.materials.append(cloth(ci, ni))
    rig = bones()
    groups = {b: obj.vertex_groups.new(name=b) for b in shape.BONES if b != 'Root'}
    for i, w in enumerate(weights):
        w = dict(sorted(w.items(), key=lambda q: -q[1])[:4])
        total = sum(w.values())
        for b, k in w.items():
            groups[b].add([i], k / total, 'REPLACE')
    obj.parent = rig
    mod = obj.modifiers.new('Rig', 'ARMATURE')
    mod.object = rig
    bpy.ops.wm.save_as_mainfile(filepath=str(out / 'her.blend'), compress=True)
    print('### built', len(obj.data.vertices), 'points', sum(len(p.vertices) - 2 for p in obj.data.polygons), 'triangles')


if __name__ == '__main__':
    main(sys.argv[1], '--no-shade' not in sys.argv)
