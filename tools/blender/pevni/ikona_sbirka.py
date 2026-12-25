"""Ikona Sbirka = hlava draka z hotoveho modelu: blender -b --factory-startup -P tools/blender/pevni/ikona_sbirka.py -- CESTA/tools/blender/pevni"""
import os, sys, bpy
sys.path.insert(0, sys.argv[-1])
import ikony as I
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.join(I.KOREN, "builds", "modely-bloky", "cindrake", "Cindrake_1_Baby.glb"))
for o in list(bpy.data.objects):
    if o.type == "MESH" and o.name.split("_")[0] not in ("Head", "Beak", "Smile", "Eye", "Shine"): bpy.data.objects.remove(o)
cam = I.scena(); I.zamer(cam, [o for o in bpy.data.objects if o.type == "MESH"], (.42, 1, .16), .86)
c = os.path.join(I.OUT, "Sbirka.png"); bpy.context.scene.render.filepath = c
bpy.ops.render.render(write_still=True); I.obtahni(c, .017, 256); print("IKONA Sbirka")
