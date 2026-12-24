"""Blender background preview of the actual part transforms exported by blackwake-test.luau.
blender -b --factory-startup --python tools/blackwake_preview.py -- watch 800
"""
import bpy
import json
import math
from mathutils import Matrix, Vector
from pathlib import Path
import sys

root = Path(__file__).resolve().parents[1]
args = sys.argv[sys.argv.index("--") + 1:]
mode, width = args[0], int(args[1])
rows = []
for line in (root / "builds/Blackwake-Studio.log").read_text(encoding="utf-8-sig").splitlines():
    if line.startswith(f"[Pose:{mode}] "):
        rows.extend(json.loads(line.split(" ", 1)[1]))
assert any(r[0]=="Iris" for r in rows) and any(r[0]=="Crown" for r in rows), "Missing pose"
print("Blackwake:", mode, len(rows), "parts")

bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.render.engine = "CYCLES"
sc.cycles.samples = 12 if width <= 850 else 32
sc.cycles.use_denoising = True
sc.cycles.max_bounces = 4
sc.render.resolution_x = width
sc.render.resolution_y = round(width*1.25) if mode == "watch" else round(width*0.68)
sc.render.resolution_percentage = 100
sc.view_settings.view_transform = "AgX"
sc.view_settings.look = "AgX - Medium High Contrast"
sc.world = bpy.data.worlds.new("Midnight")
if bpy.app.version < (5, 0, 0):
    sc.world.use_nodes = True
sc.world.node_tree.nodes["Background"].inputs[0].default_value = (.085, .097, .18, 1)
materials = {}

def material(col, kind, name):
    key = (col, kind, name in ("SaltSkin", "Sclera", "Iris"))
    if key in materials:
        return materials[key]
    m = bpy.data.materials.new(name)
    if bpy.app.version < (5, 0, 0):
        m.use_nodes = True
    nodes = m.node_tree.nodes
    bs = nodes["Principled BSDF"]
    tone = tuple((int(col[i:i+2],16)/255)**2.2 for i in [0,2,4])+(1,)
    bs.inputs["Base Color"].default_value = tone
    bs.inputs["Roughness"].default_value = .25 if key[2] else .49
    if kind == "Neon":
        bs.inputs["Emission Color"].default_value = tone
        bs.inputs["Emission Strength"].default_value = 1.65
    if kind in ("Fabric", "Sand", "CorrodedMetal", "DiamondPlate"):
        noise = nodes.new("ShaderNodeTexNoise")
        noise.inputs["Scale"].default_value = 33 if kind=="Fabric" else 10
        bump = nodes.new("ShaderNodeBump")
        bump.inputs["Strength"].default_value = .4
        bump.inputs["Distance"].default_value = .065
        m.node_tree.links.new(noise.outputs["Fac"], bump.inputs["Height"])
        m.node_tree.links.new(bump.outputs["Normal"], bs.inputs["Normal"])
        if kind in ("CorrodedMetal", "DiamondPlate"):
            bs.inputs["Metallic"].default_value = .6
    materials[key] = m
    return m

# Roblox X, Y, Z -> Blender X, -Z, Y.
basis = Matrix(((1,0,0,0),(0,0,-1,0),(0,1,0,0),(0,0,0,1)))
meshes = {}
for is_round in (True,False):
    if is_round:
        bpy.ops.mesh.primitive_uv_sphere_add(segments=48, ring_count=28, radius=.5)
        bpy.ops.object.shade_smooth()
    else:
        bpy.ops.mesh.primitive_cube_add(size=1)
    ob = bpy.context.object
    meshes[is_round] = ob.data
    bpy.data.objects.remove(ob, do_unlink=True)
for name, rounded, kind, studs, col, sx, sy, sz, x, y, z, *r in rows:
    m = basis @ Matrix(((r[0],r[1],r[2],x),(r[3],r[4],r[5],y),(r[6],r[7],r[8],z),(0,0,0,1)))
    obj = bpy.data.objects.new(name,meshes[rounded].copy())
    sc.collection.objects.link(obj)
    obj.matrix_world = m @ Matrix.Diagonal((sx,sy,sz,1))
    obj.data.materials.append(material(col,kind,name))
    if not rounded:
        bevel = obj.modifiers.new("Edge", "BEVEL")
        bevel.segments = 2
        bevel.width = .021
        if kind == "Plastic" and studs and sx >= 1 and sz >= 1:
            for a in range(int(sx)):
                for b in range(int(sz)):
                    bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=.22, depth=.1)
                    stud = bpy.context.object
                    stud.matrix_world = m @ Matrix.Translation(Vector((a-(int(sx)-1)/2,sy/2+.03,b-(int(sz)-1)/2))) @ Matrix.Rotation(math.pi/2,4,"X")
                    stud.data.materials.append(obj.data.materials[0])

def light(name, pos, point, watts, color, size):
    bpy.ops.object.light_add(type="AREA", location=pos)
    o = bpy.context.object
    o.name = name
    o.data.energy = watts
    o.data.color = color
    o.data.shape = "DISK"
    o.data.size = size
    o.rotation_euler = (Vector(point)-o.location).to_track_quat("-Z","Y").to_euler()
light("Lantern", (4.8, 9.5, 14), (0, 0, 7), 1200, (1,.83,.74), 6)
light("Moon", (-7, -4, 13), (0, 0, 8), 2700, (.24,.87,1), 5)
light("Red", (-4, 7, 3.5), (0, 1, 7), 430 if mode=="watch" else 830, (1,.17,.22), 6)
light("Foam", (3, 5, 1), (0, 0, 3), 280, (.47,.74,1), 4)
bpy.ops.object.camera_add()
cam = bpy.context.object
sc.camera = cam
if mode == "watch":
    cam.location = (4,30,8.6)
    target = (0,0,7.11)
    cam.data.lens = 53
else:
    cam.location = (0,12.65,7.7)
    target = (0,0,7.7)
    cam.data.sensor_fit = "VERTICAL"
    cam.data.angle_y = math.radians(42)
cam.rotation_euler = (Vector(target)-cam.location).to_track_quat("-Z","Y").to_euler()
# A radial studio backdrop is kept separate from the model and does not change its lighting.
bpy.ops.mesh.primitive_plane_add(size=56, location=(0,-6,9), rotation=(math.pi/2,0,0))
backdrop = bpy.context.object
backdrop.visible_shadow = False
backdrop.visible_diffuse = False
backdrop.visible_glossy = False
mat = bpy.data.materials.new("Backdrop")
if bpy.app.version < (5, 0, 0):
    mat.use_nodes = True
nodes, links = mat.node_tree.nodes, mat.node_tree.links
tex = nodes.new("ShaderNodeTexCoord")
dist = nodes.new("ShaderNodeVectorMath")
dist.operation = "DISTANCE"
dist.inputs[1].default_value = (.5,.5,0)
links.new(tex.outputs["UV"], dist.inputs[0])
ramp = nodes.new("ShaderNodeValToRGB")
ramp.color_ramp.elements[0].color = (.014,.163,.189,1) if mode=="watch" else (.24,.015,.045,1)
ramp.color_ramp.elements[1].color = (.003,.005,.015,1)
ramp.color_ramp.elements[1].position = .201
ramp.color_ramp.interpolation = "EASE"
links.new(dist.outputs["Value"],ramp.inputs[0])
emit = nodes.new("ShaderNodeEmission")
links.new(ramp.outputs[0],emit.inputs["Color"])
links.new(emit.outputs[0],nodes["Material Output"].inputs["Surface"])
backdrop.data.materials.append(mat)
sc.render.filepath = str(root / "builds" / ("Blackwake-"+mode+".png"))
bpy.ops.render.render(write_still=True)
