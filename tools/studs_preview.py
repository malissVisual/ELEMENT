"""Render the actual StudsPets block coordinates in Blender, independently of Studio."""
import bpy, math, re
from mathutils import Vector
from pathlib import Path
root = Path(__file__).resolve().parents[1]
src = (root / "src/shared/StudsPets.luau").read_text(encoding="utf-8")
pets = {}
for line in src.splitlines():
    if match := re.match(r'^\t(\w+) = \{$', line):
        current = pets[match[1]] = []
    elif row := re.match(r'^\s*\{ "(\w+)", 0x(\w+), (.+) \},', line):
        name, color, args = row.groups()
        x, y, z, w, h, d = map(float, args.split(','))
        assert min(w,h,d)>0 and y>=0
        current.append((name,color,x,y,z,w,h,d))
        if name == 'Crown':
            for dx in [-2,2]:
                for dz in [-1.55,1.55]:
                    current.append(('Stud',color,dx,y+h,z+dz,1.25,.45,1.25))
names = dict(re.findall(r'id = "(\w+)", jmeno = "(\w+)"', (root/'src/shared/Druhy.luau').read_text(encoding='utf-8')))
assert set(pets)==set(names)
source=(root/'src/server/Systems/Tvorove.luau').read_text(encoding='utf-8')
# The table holds the junior model (phase 2). Baby and adult are derived in StudsPets.luau.
scale=float(re.search(r'MERITKA_VZHLEDU = \{ [\d.]+, ([\d.]+),',source)[1])
growth=float(re.search(r'RUST_VE_FAZI = ([\d.]+)',source)[1])
for id,parts in pets.items():
    # Check that every detail touches the body through a chain of blocks.
    connected={next(i for i,row in enumerate(parts) if row[0]=='Body')}
    pending=list(connected)
    while pending:
        _,_,x,y,z,w,h,d=parts[pending.pop()]
        for i,(_,_,u,v,t,a,b,c) in enumerate(parts):
            if i not in connected and abs(x-u)<=(w+a)/2+1e-5 and abs(z-t)<=(d+c)/2+1e-5 and y<=v+b+1e-5 and v<=y+h+1e-5:
                connected.add(i)
                pending.append(i)
    assert len(connected)==len(parts),(id,[row for i,row in enumerate(parts) if i not in connected])
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
materials = {}
def mat(c):
    if c not in materials:
        m=bpy.data.materials.new(c)
        m.diffuse_color=tuple((int(c[i:i+2],16)/255)**2.2 for i in [0,2,4])+(1,)
        m.use_nodes=True
        shader=m.node_tree.nodes.get('Principled BSDF')
        shader.inputs['Base Color'].default_value=m.diffuse_color
        shader.inputs['Roughness'].default_value=.56
        materials[c]=m
    return materials[c]
def box(p, dims, c, group=None):
    bpy.ops.mesh.primitive_cube_add(size=1,location=p)
    obj=bpy.context.object
    obj.dimensions=dims
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    obj.data.materials.append(mat(c))
    bevel=obj.modifiers.new('Edges','BEVEL')
    bevel.width=min(.045, min(dims)*.075)
    bevel.segments=2
    obj.parent=group
def point(obj, target=(0,0,0)):
    obj.rotation_euler=(Vector(target)-obj.location).to_track_quat('-Z','Y').to_euler()
for pos,power,tint in [((-33,-46,77),68000,(1,.94,.86)),((42,-25,54),37000,(.78,.93,1)),((0,48,55),67000,(.85,1,1))]:
    bpy.ops.object.light_add(type='AREA',location=pos)
    light=bpy.context.object
    light.data.energy=power
    light.data.size=47
    light.data.color=tint
    point(light)
sc.world=bpy.data.worlds.new("Sky")
sc.world.color=(.42,.51,.64)
bpy.ops.object.camera_add(location=(0,-136,78))
cam=sc.camera=bpy.context.object
point(cam,(0,0,5))
cam.data.type='ORTHO'
cam.data.ortho_scale=112
cam.data.clip_end=350
font=bpy.data.fonts.load('C:/Windows/Fonts/segoeuib.ttf')
for i,(id, parts) in enumerate(pets.items()):
    x,y=(i%5-2)*21.6,26 if i<5 else -26
    height=max(p[3]+p[6] for p in parts)
    assert sum(p[0]=='Head' for p in parts)==1
    print(id,len(parts),'blocks, height',height*scale,height*scale*(1+2*growth),flush=True)
    box((x,y,-.92),(18.8,18.8,1.3),'1B4550')
    box((x,y,-.25),(18.42,18.42,.50),'478B89')
    bpy.ops.object.empty_add(location=(x,y,0))
    pivot=bpy.context.object
    pivot.rotation_euler.z=math.radians(21 if i not in (1,4,6) else -21)
    for tag,c,px,py,pz,w,h,d in parts:
        box((-px,pz,py+h/2),(w,d,h),c,pivot)
    bpy.ops.object.text_add(location=(x,y-16,.32))
    label=bpy.context.object
    label.rotation_euler=cam.rotation_euler
    t=label.data
    t.body=names[id]
    t.font=font
    t.align_x='CENTER'
    t.align_y='CENTER'
    t.size=2.74
    t.materials.append(mat("FFF0CD"))
box((0,0,-2),(240,240,.5),'0E2632')
mat('0E2632').node_tree.nodes.get('Principled BSDF').inputs['Specular IOR Level'].default_value=0
sc.render.engine='CYCLES'
sc.cycles.samples=6
sc.cycles.use_denoising=True
sc.cycles.max_bounces=3
sc.render.resolution_x=1680
sc.render.resolution_y=840
sc.render.resolution_percentage=100
sc.view_settings.view_transform='AgX'
sc.view_settings.look='AgX - Medium High Contrast'
sc.render.image_settings.file_format='PNG'
sc.render.filepath=str(root/'docs'/'Studs-pets.png')
bpy.ops.render.render(write_still=True)
