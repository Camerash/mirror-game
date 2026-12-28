"""python bake.py MESH.npz LOW.blend OUT.exr colour|dusk|morning [size] [samples]
Bakes the full sculpture into the texture of the mesh that the game draws.
`colour` is the stone and snow themselves; the other two are the light alone,
with plain materials, so that they are quick. `export.py` multiplies them."""
import os, sys, time
import bpy
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import scene as kit

mesh, low_path, out, when = sys.argv[1:5]
size = int(sys.argv[5]) if len(sys.argv) > 5 else 2048
samples = int(sys.argv[6]) if len(sys.argv) > 6 else 48
scene = kit.fresh()
parts = kit.everything(mesh)
kit.water(scene)
if when == "colour":
    kit.light(scene, "dusk")
else:
    kit.light(scene, when)
    kit.plain_stone()
with bpy.data.libraries.load(low_path) as (there, here):
    here.objects = ["Low"]
low = here.objects[0]
scene.collection.objects.link(low)
# The game's mesh must not stand in the light of the sculpture.
for ray in ("diffuse", "glossy", "transmission", "shadow", "volume_scatter"):
    setattr(low, "visible_" + ray, False)
image = bpy.data.images.new("bake", size, size, float_buffer=True, alpha=True)
m = bpy.data.materials.new("Low")
m.use_nodes = True
slot = m.node_tree.nodes.new("ShaderNodeTexImage")
slot.image = image
m.node_tree.nodes.active = slot
low.data.materials.clear()
low.data.materials.append(m)
scene.cycles.samples = samples
scene.cycles.max_bounces = 5
scene.cycles.diffuse_bounces = 4
bake = scene.render.bake
bake.use_selected_to_active = True
bake.cage_extrusion = 0.02
bake.max_ray_distance = 0.05
bake.margin = 6
bpy.ops.object.select_all(action="DESELECT")
for part in parts:
    part.select_set(True)
low.select_set(True)
bpy.context.view_layer.objects.active = low
scene.cycles.use_adaptive_sampling = False
print("sync")
began = time.time()
bpy.ops.object.bake(type="DIFFUSE", pass_filter={"COLOR"} if when == "colour" else {"DIRECT", "INDIRECT"})
print("bake", when, size, samples, round(time.time() - began, 1), "s")
image.filepath_raw, image.file_format = os.path.abspath(out), "OPEN_EXR"
image.save()
