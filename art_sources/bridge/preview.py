"""python preview.py MESH.npz OUT.png dusk|morning [height] [samples]
Renders the bridge from the game's camera. Morning is seen from the mirrored
side, so it shows what the player sees through the mirror (flipped)."""
import math, os, sys
import bpy
from mathutils import Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import scene as kit

mesh, out, when = sys.argv[1:4]
height = float(sys.argv[4]) if len(sys.argv) > 4 else 7.0
scene = kit.fresh()
kit.everything(mesh)
kit.water(scene)
kit.light(scene, when)
scene.cycles.samples = int(sys.argv[5]) if len(sys.argv) > 5 else 32
scene.cycles.use_denoising = True
scene.render.resolution_x, scene.render.resolution_y = 480, 1040
cam = bpy.data.cameras.new("C")
cam.sensor_fit, cam.angle = "VERTICAL", math.radians(30)
eye = bpy.data.objects.new("C", cam)
scene.collection.objects.link(eye)
scene.camera = eye
way = Vector((0.612, -0.612 if when == "dusk" else 0.612, 0.5)).normalized()
aim = Vector((-0.1, -1.0 if when == "dusk" else -0.9, -0.2))
eye.location = aim + way * (height * 0.5 / math.tan(math.radians(15)))
eye.rotation_euler = way.to_track_quat("Z", "Y").to_euler()
scene.render.filepath = out
bpy.ops.render.render(write_still=True)
