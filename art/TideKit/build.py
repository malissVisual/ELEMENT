"""Blender 5.2 --background --factory-startup --python build.py -- pets|props|native|top"""
from pathlib import Path
import sys,math,bpy,bmesh
from mathutils import Matrix,Vector,Euler
from math import pi,cos,sin,radians
root=Path(__file__).parent
sys.path.insert(0,str(root))
from forms import models
import props as harbor
mode=sys.argv[-1]
props=mode in ('props','eggs')
native=mode in ('native','top','flags','homes')
names=list(models)[10:] if props else list(models)[:10]
if mode=='homes':
    import homes
    names=homes.homes+names[:4]
if mode=='flags':
    import flags
    names=[]
    for a,b,c in flags.combos():
        name='-'.join((a,b,c))
        models[name]=models['crest_'+a]+models['border_'+b]+models['tip_'+c]
        names.append(name)
labels=['Cindrake','Puddlefin','Mossback','Zephyrl','Vapurr','Magmaw','Voltail','Bloomtail','Frostnip','Dunerake']
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
def rgb(h):
    a=[int(h[i:i+2],16)/255 for i in [0,2,4]]
    return tuple((x/12.92 if x<=.04045 else ((x+.055)/1.055)**2.4) for x in a)+(1,)
def basic(name,h,rough=.52):
    m=bpy.data.materials.new(name)
    m.diffuse_color=rgb(h);m.use_nodes=True
    b=m.node_tree.nodes.get('Principled BSDF')
    b.inputs['Base Color'].default_value=rgb(h)
    b.inputs['Roughness'].default_value=rough
    return m
def orient(rot):
    return Euler(tuple(map(radians,rot)),'XYZ').to_matrix()
colors=list(dict.fromkeys(row[3] for n in names for row in models[n]))
assert len(colors)<256
key='Harbor' if props else 'Tide'
out=root/'Mesh';out.mkdir(exist_ok=True)
im=bpy.data.images.new(key+'Palette',width=256,height=256,alpha=False)
# Each flat color occupies its own 16 x 16 tile, sampled at the middle.
pix=[]
for y in range(256):
    for x in range(256):
        i=(y//16)*16+x//16
        h=colors[i] if i<len(colors) else 'FFFFFF'
        pix.extend([int(h[j:j+2],16)/255 for j in (0,2,4)]+[1])
im.pixels.foreach_set(pix)
if not native:
    im.filepath_raw=str(out/(key+'Palette.png')); im.file_format='PNG'; im.save()
    bpy.data.images.remove(im)
    im=bpy.data.images.load(str(out/(key+'Palette.png')))
else:
    im.colorspace_settings.name='Non-Color'
    im.pixels.foreach_set([v if i%4==3 else v**2.2 for i,v in enumerate(pix)])
mat=basic(key+' enamel','FFFFFF',.43)
node=mat.node_tree.nodes.new('ShaderNodeTexImage');node.image=im
mat.node_tree.links.new(node.outputs['Color'],mat.node_tree.nodes.get('Principled BSDF').inputs['Base Color'])
def geo(name,rows):
    verts=[];faces=[];indices=[];smooth=[]
    for kind,pos,r,h,rot,tag,taper in rows:
        center=Vector(pos);M=orient(rot)
        if native:taper=0
        def v(x,y,z):
            scale=1-taper*z
            verts.append(tuple(center+M@Vector((x*r[0]*scale,y*r[1]*scale,z*r[2]))))
            return len(verts)-1
        def face(ids,sm=False):
            faces.append(ids);indices.append(colors.index(h));smooth.append(sm)
        if kind=='Ball':
            seg,n=(16,10) if max(r)>.65 else ((12,8) if max(r)>.28 else (10,6))
            rings=[]
            for j in range(1,n):
                a=j*pi/n
                rings.append([v(sin(a)*cos(i*2*pi/seg),sin(a)*sin(i*2*pi/seg),cos(a)) for i in range(seg)])
            top=v(0,0,1);bot=v(0,0,-1)
            for i in range(seg):
                k=(i+1)%seg
                face((top,rings[0][i],rings[0][k]),True)
                face((bot,rings[-1][k],rings[-1][i]),True)
                for a,b in zip(rings,rings[1:]):face((a[i],b[i],b[k],a[k]),True)
        else:
            seg=4 if kind=='Block' else (24 if max(r[:2])>.5 else 12)
            pts=[(-1,-1),(1,-1),(1,1),(-1,1)] if seg==4 else [(cos(i*2*pi/seg),sin(i*2*pi/seg)) for i in range(seg)]
            a=[v(x,y,1) for x,y in pts];b=[v(x,y,-1) for x,y in pts]
            face(a);face(b[::-1])
            for i in range(seg):
                k=(i+1)%seg
                face((a[i],b[i],b[k],a[k]),seg!=4)
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(verts,[],faces);mesh.update()
    assert not mesh.validate(),name
    mesh.materials.append(mat)
    layer=mesh.uv_layers.new(name='Swatches')
    for f,idx,sm in zip(mesh.polygons,indices,smooth):
        f.use_smooth=sm
        for li in f.loop_indices:layer.data[li].uv=((idx%16+.5)/16,(idx//16+.5)/16)
    o=bpy.data.objects.new(name,mesh);sc.collection.objects.link(o)
    mesh.calc_loop_triangles()
    print('MODEL',name,len(mesh.loop_triangles),list(o.dimensions),flush=True)
    return o
def select(o):
    bpy.ops.object.select_all(action='DESELECT')
    bpy.context.view_layer.objects.active=o;o.select_set(True)
def export(o):
    select(o)
    bpy.ops.export_scene.gltf(filepath=str(out/(o.name+'.glb')),export_format='GLB',use_selection=True,export_yup=True,export_cameras=False,export_lights=False)
    bpy.ops.export_scene.fbx(filepath=str(out/(o.name+'.fbx')),use_selection=True,object_types={'MESH'},use_mesh_modifiers=True,mesh_smooth_type='FACE',add_leaf_bones=False,axis_forward='-Z',axis_up='Y',path_mode='COPY',embed_textures=True,bake_anim=False)
pets=[]
for n in names:
    o=geo(n,models[n]);pets.append(o)
    if not native:export(o)
im.pack()
def aim(obj,p):
    obj.rotation_euler=(Vector(p)-obj.location).to_track_quat('-Z','Y').to_euler()
def light(p,w,size,col):
    d=bpy.data.lights.new('Softbox','AREA');d.energy=w;d.shape='DISK';d.size=size;d.color=col
    o=bpy.data.objects.new('Softbox',d);sc.collection.objects.link(o);o.location=p;aim(o,(0,0,0))
light((-7,-9,16),3600,12,(1,.89,.76));light((10,-4,12),2350,11,(.67,.88,1));light((2,12,10),4300,9,(1,.92,.79))
sc.world=bpy.data.worlds.new('Studio');sc.world.use_nodes=True
sc.world.node_tree.nodes.get('Background').inputs[0].default_value=(.51,.64,.79,1)
sc.world.node_tree.nodes.get('Background').inputs[1].default_value=.51
bg=basic('Deep lagoon','102A38',1);rim=basic('Copper','E1A758');topmat=basic('Sea glass','397585',.87)
bg.node_tree.nodes.get('Principled BSDF').inputs['Specular IOR Level'].default_value=0.0
bpy.ops.mesh.primitive_plane_add(size=200, location=(0,0,-.24))
bpy.context.object.data.materials.append(bg)
camera=bpy.data.objects.new('Overview',bpy.data.cameras.new('Overview'));sc.collection.objects.link(camera)
sc.camera=camera;camera.data.type='ORTHO'
elev=radians(55 if mode=='top' else 41 if mode=='homes' else 28)
camera.location=(0,-42*cos(elev),42*sin(elev)+1.4);aim(camera,(0,0,1.4))
camera.data.ortho_scale=25.8
def platform(x,y,r):
    for h,rad,m in [(-.139,r,rim),(-.064,r-.047,topmat)]:
        bpy.ops.mesh.primitive_cylinder_add(vertices=64,radius=rad,depth=.138,location=(x,y,h))
        obj=bpy.context.object;obj.data.materials.append(m)
        bevel=obj.modifiers.new('Rim','BEVEL');bevel.width=.048;bevel.segments=2
font=bpy.data.fonts.load('C:/Windows/Fonts/segoeuib.ttf')
font.pack()
def label(x,z,txt,size,col):
    m=bpy.data.materials.get('Ink'+col)
    if not m:
        m=bpy.data.materials.new('Ink'+col);m.use_nodes=True
        nt=m.node_tree;source=nt.nodes.new('ShaderNodeEmission')
        source.inputs[0].default_value=rgb(col);source.inputs[1].default_value=1.3
        nt.links.new(source.outputs[0],nt.nodes.get('Material Output').inputs[0])
    data=bpy.data.curves.new('Caption',type='FONT');data.body=txt;data.font=font;data.align_x='CENTER';data.align_y='CENTER';data.size=size
    obj=bpy.data.objects.new('Caption',data);sc.collection.objects.link(obj)
    obj.rotation_euler=camera.rotation_euler
    obj.location=camera.location+camera.rotation_euler.to_matrix()@Vector((x,z,-14))
    obj.visible_shadow=False;data.materials.append(m)
if mode=='homes':
    for i,o in enumerate(pets):
        j=i%4
        x=(j-1.5)*6.32
        y=(2.32 if i<4 else -2.94)/sin(elev)
        if i<4:
            o.location=(x,y,0);o.scale=(.49,)*3
            other=o.copy();sc.collection.objects.link(other)
            other.location=(x,-2.94/sin(elev),0)
        else:
            o.location=(x,y,.148);o.scale=(.49*1.9,)*3
            label(x,-5.62,['Ember reef','Pearl cove','Moss garden','Cloud bank'][j],.512,'FFF1D6')
    label(-8.57,5.75,'ELEMENT ISLES',.927,'FFF2CF')
    label(7.85,5.7,'TIDE KIT     /     HABITATS     /     05',.431,'9BE4D4')
elif mode=='flags':
    # Ordered by the first sign. Keep a single readable sight line per row.
    for i,o in enumerate(pets):
        x=(i%9-4)*2.77
        z=3.30-(i//9)*2.89
        o.location=(x-1.024,z/sin(elev),0)
        o.scale=(.35,)*3
        o.rotation_euler.x=radians(-15)
        platform(x-1.024,z/sin(elev),.257)
        code='   '.join(dict(slunce='SUN',vlna='WAVE',hvezda='STAR',musle='SHELL')[n] for n in o.name.split('-'))
        label(x,z-1.33,code,.211,'D0F9F5')
    label(-8.57,5.97,'ELEMENT ISLES',.927,'FFF2CF')
    label(7.85,5.91,'TIDE KIT     /     36 PENNANTS     /     03',.431,'9BE4D4')
    camera.data.ortho_scale=28.4
elif not props:
    for i,o in enumerate(pets):
        x=(i%5-2)*4.96;z=2.84 if i<5 else -2.72
        y=z/sin(elev)
        o.location=(x,y,0);o.rotation_euler.z=radians(10 if i in (0,2,3,7,9) else -8)
        platform(x,y,1.91 if mode=='top' else 2.073)
        label(x,z-2.67,labels[i],.56,'FFF1D6')
        label(x,z-3.13,('%02d  /  '%(i+1))+o.name.upper(),.293,'85DAD6')
    label(-8.57,5.75,'ELEMENT ISLES',.927,'FFF2CF')
    label(7.85,5.7,'TIDE KIT     /     '+{'top':'OVERHEAD','native':'PART STUDY'}.get(mode,'COMPANIONS')+'     /     01',.431,'9BE4D4')
elif mode=='eggs':
    for i,o in enumerate(pets):
        if i<3:
            o.hide_render=True
            continue
        j=i-3
        x=(j%5-2)*4.96;z=2.69 if j<5 else -2.91
        y=z/sin(elev)
        o.location=(x,y,0);o.scale=(.797,)*3;o.rotation_euler.z=radians(7)
        platform(x,y,1.94)
        label(x,z-2.687,labels[j],.56,'FFF1D6')
    label(-8.57,5.75,'ELEMENT ISLES',.927,'FFF2CF')
    label(7.85,5.7,'TIDE KIT     /     HATCHERY     /     04',.431,'9BE4D4')
else:
    layout=[(-7.79,2.39,.363,6,'Tide organ'),(0,2.39,.46,-12,'Sailboat'),(7.79,2.39,.543,8,'Shell hatchery')]
    layout.extend([(x,-3.05,.734,8,title) for x,title in zip((-9,-3,3,9),('Fire','Water','Earth','Air'))])
    for i,o in enumerate(pets):
        if i>=7:
            o.hide_render=True
            o.location=((i-9.5)*5,19,0)
            continue
        x,z,s,yaw,txt=layout[i];y=z/sin(elev)
        o.location=(x,y,0);o.scale=(s,)*3;o.rotation_euler.z=radians(yaw)
        platform(x,y,2.58 if i<3 else 1.94)
        label(x,z-(2.87 if i<3 else 2.61),txt,.508,'FFF2D6')
    label(-8.57,5.75,'ELEMENT ISLES',.927,'FFF2CF')
    label(7.85,5.7,'TIDE KIT     /     HARBOR     /     02',.431,'9BE4D4')
sc.render.engine='CYCLES';sc.cycles.samples=6;sc.cycles.max_bounces=3;sc.cycles.use_denoising=True
sc.render.resolution_x=1824;sc.render.resolution_y=960;sc.render.resolution_percentage=100
sc.view_settings.view_transform='AgX';sc.view_settings.look='AgX - Medium High Contrast'
sc.render.image_settings.file_format='PNG';sc.render.filepath=str(root.parent.parent/'docs'/('Tide-'+mode+'.png'))
if not native and mode!='eggs':
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(root/(key+'Kit.blend')))
bpy.ops.render.render(write_still=True)
