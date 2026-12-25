"""Obrazky mazlicku do oken: blender -b --factory-startup -P tools/blender/pevni/fotky.py -- SLOZKA Cindrake:1 Cindrake:4 ..."""
import os, sys
import bpy
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ikony as I
ven, *co = sys.argv[sys.argv.index("--") + 1:]
for j in co:
    jm, f = j.split(":"); pod = {"1": "Baby", "2": "Junior", "3": "Adult", "4": "Max"}[f]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.join(I.KOREN, "builds", "modely-bloky", jm.lower(), f"{jm}_{f}_{pod}.glb"))
    for o in list(bpy.data.objects):
        if o.name.startswith("Lid"): bpy.data.objects.remove(o)
    cam = I.scena(); I.V = 1024; bpy.context.scene.render.resolution_x = bpy.context.scene.render.resolution_y = 1024
    I.zamer(cam, [o for o in bpy.context.scene.objects if o.type == "MESH"], (.62, 1, .24), .93)
    c = os.path.join(ven, f"{jm}{f}.png"); bpy.context.scene.render.filepath = c
    bpy.ops.render.render(write_still=True); I.obtahni(c, .007, 512); print("FOTO", j, flush=True)
