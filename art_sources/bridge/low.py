"""python low.py MESH.npz OUT.blend [faces]
Makes the mesh that the game draws: the sculpture with fewer faces, the
balusters and the lamp, as one object with one set of texture coordinates."""
import os, sys, time
import bpy
import numpy as np
import xatlas
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import scene as kit

mesh, out = sys.argv[1:3]
faces = int(sys.argv[3]) if len(sys.argv) > 3 else 90000
kit.fresh()
parts = kit.everything(mesh)
bridge = parts[0]
began = time.time()
thin = bridge.modifiers.new("thin", "DECIMATE")
thin.ratio = min(1.0, faces / len(bridge.data.polygons))
bpy.context.view_layer.update()
vs, fs, count = [], [], 0
graph = bpy.context.evaluated_depsgraph_get()
for part in parts:
    seen = part.evaluated_get(graph).to_mesh()
    seen.calc_loop_triangles()
    v = np.empty(len(seen.vertices) * 3, np.float32)
    seen.vertices.foreach_get("co", v)
    f = np.empty(len(seen.loop_triangles) * 3, np.int32)
    seen.loop_triangles.foreach_get("vertices", f)
    vs.append(v.reshape(-1, 3)); fs.append(f.reshape(-1, 3) + count); count += len(seen.vertices)
v, f = np.concatenate(vs), np.concatenate(fs)
# Nobody sees what lies under the water.
f = f[~(v[f][:, :, 2] < kit.sculpt.WATER - 0.08).all(axis=1)]
print("thin", len(f), "faces", round(time.time() - began, 1), "s")
atlas = xatlas.Atlas()
# The far end and the bank are never seen close, so they get fewer texels: the
# atlas is laid out on a copy that shrinks away from the break.
near = np.clip((v[:, 1] + 4.6) / 2.2, 0, 1)[:, None]
atlas.add_mesh(v * (0.42 + 0.58 * near * near * (3 - 2 * near)), f.astype(np.uint32))
charts = xatlas.ChartOptions()
charts.max_iterations = 2
charts.normal_deviation_weight = 1.2
charts.max_cost = 6.0
pack = xatlas.PackOptions()
pack.resolution, pack.padding, pack.bilinear = 4096, 3, True
atlas.generate(charts, pack)
back, tri, uv = atlas[0]
print("atlas", atlas.width, atlas.height, "charts", atlas.chart_count, "used", round(float(atlas.utilization), 3), round(time.time() - began, 1), "s")
low = kit.mesh_object("Low", v[back], tri.astype(np.int32))
layer = low.data.uv_layers.new(name="UVMap")
layer.data.foreach_set("uv", uv[tri.ravel()].astype(np.float32).ravel())
# Shade across the seams of the texture as if they were not there.
smooth_from = kit.mesh_object("Whole", v, f)
normals = np.empty(len(v) * 3, np.float32)
smooth_from.data.vertices.foreach_get("normal", normals)
low.data.normals_split_custom_set_from_vertices(normals.reshape(-1, 3)[back])
for obj in [o for o in bpy.data.objects if o != low]:
    bpy.data.objects.remove(obj)
bpy.ops.outliner.orphans_purge(do_recursive=True)
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(out))
