"""python make.py preview MESH.npz OUT.png dusk|morning [height] [samples] [x y]
Renders the landings from the game's camera."""
import math, os, sys
import bpy
from mathutils import Vector
import scene as kit

mesh, out, when = sys.argv[1:4]
height = float(sys.argv[4]) if len(sys.argv) > 4 else 15.0
scene = kit.fresh()
kit.everything(mesh)
kit.water(scene)
kit.light(scene, when)
scene.cycles.samples = int(sys.argv[5]) if len(sys.argv) > 5 else 32
scene.cycles.use_denoising = True
scene.render.resolution_x, scene.render.resolution_y = 585, 1266
cam = bpy.data.cameras.new("C")
cam.sensor_fit, cam.angle = "VERTICAL", math.radians(30)
eye = bpy.data.objects.new("C", cam)
scene.collection.objects.link(eye)
scene.camera = eye
way = Vector((0.612, -0.612, 0.5)).normalized()
aim = Vector((float(sys.argv[6]), float(sys.argv[7]), 0.0)) if len(sys.argv) > 7 else Vector((-2.5, 2.5, 0.0))
eye.location = aim + way * (height * 0.5 / math.tan(math.radians(15)))
eye.rotation_euler = way.to_track_quat("Z", "Y").to_euler()
scene.render.filepath = os.path.abspath(out)
bpy.ops.render.render(write_still=True)
