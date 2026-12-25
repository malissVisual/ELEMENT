import bpy,json,sys,math
from mathutils import Matrix,Vector
# blender -b -P ren.py -- <slozka s modely.json> <stavba> <px> <kam>
base,jm,size,ven=sys.argv[sys.argv.index('--')+1:]; size=int(size)
rows=json.load(open(base+'/modely.json'))[jm]
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
def lin(h): return tuple(((int(h[i:i+2],16)/255)**2.2) for i in (0,2,4))
mats={}
def mat(h,neon,al):
    k=(h,neon,al)
    if k not in mats:
        m=bpy.data.materials.new(h); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']; c=lin(h)
        g=sum(c)/3; c=tuple(max(0,g+(v-g)*1.18) for v in c)
        b.inputs['Base Color'].default_value=(*c,1); b.inputs['Roughness'].default_value=.38
        b.inputs['Alpha'].default_value=1-al
        if neon: b.inputs['Emission Color'].default_value=(*c,1); b.inputs['Emission Strength'].default_value=2.6
        mats[k]=m
    return mats[k]
C=Matrix(((1,0,0,0),(0,0,-1,0),(0,1,0,0),(0,0,0,1)))
pts=[]
for n,tvar,h,ma,al,sx,sy,sz,cf in rows:
    sx,sy,sz=float(sx),float(sy),float(sz); v=list(map(float,cf.split(',')))
    if tvar=='Cylinder': bpy.ops.mesh.primitive_cylinder_add(radius=.5,depth=1,vertices=64,rotation=(0,math.pi/2,0))
    elif 'Sphere' in tvar or tvar=='Ball': bpy.ops.mesh.primitive_uv_sphere_add(radius=.5,segments=32,ring_count=16)
    else: bpy.ops.mesh.primitive_cube_add(size=1)
    o=bpy.context.object; bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
    o.data.transform(Matrix.Diagonal((sx,sy,sz,1)))
    M=Matrix(((v[3],v[4],v[5],v[0]),(v[6],v[7],v[8],v[1]),(v[9],v[10],v[11],v[2]),(0,0,0,1)))
    o.matrix_world=C@M
    o.data.materials.append(mat(h,ma=='Neon',float(al)))
    if tvar=='Block':
        b=o.modifiers.new('b','BEVEL'); b.width=min(.11,min(sx,sy,sz)*.22); b.segments=3
        # studs na vodorovnych vrsich velkych kostek
        if ma=='Plastic' and sx>=1.5 and sz>=1.5 and sy>=.2 and abs(v[7])>.99:
            nx,nz=int(sx//1),int(sz//1)
            if nx*nz<=330:
                # Roblox studs: nizky hranaty vystupek se zkosenou hranou, jako SurfaceType.Studs ve hre (zadne kulate cepy)
                mesh=bpy.data.meshes.new('s'); vs=[];fs=[]
                for i in range(nx):
                    for j in range(nz):
                        cx=(i-(nx-1)/2)*sx/nx; cz=(j-(nz-1)/2)*sz/nz; k=len(vs)
                        for r,y in ((.29,0),(.25,.085)):
                            for ax,az in ((-1,-1),(1,-1),(1,1),(-1,1)): vs.append((cx+r*ax,sy/2+y,cz+r*az))
                        for q in range(4): fs.append((k+q,k+(q+1)%4,k+4+(q+1)%4,k+4+q))
                        fs.append((k+4,k+5,k+6,k+7))
                mesh.from_pydata(vs,[],fs); so=bpy.data.objects.new('s',mesh); so.matrix_world=C@M; mesh.materials.append(mat(h,False,0.0)); sc.collection.objects.link(so)
    elif tvar!='Block': bpy.ops.object.shade_smooth_by_angle(angle=.7)
    for c in o.bound_box: pts.append(o.matrix_world@Vector(c))
PET={'habitat_Ohen':('cindrake','Cindrake'),'habitat_Voda':('puddlefin','Puddlefin'),'habitat_Zeme':('mossback','Mossback'),'habitat_Vzduch':('zephyrl','Zephyrl')}
if jm in PET:
    a,bb=PET[jm]; pred=set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=f'C:/Users/malis/SIMULATOR/builds/modely-bloky/{a}/{bb}_3_Adult.glb')
    [bpy.data.objects.remove(o) for o in list(bpy.data.objects) if o.name.startswith('Lid')]
    nove=[o for o in bpy.data.objects if o not in pred]; bpy.context.view_layer.update()
    b=[o.matrix_world@Vector(c) for o in nove if o.type=='MESH' for c in o.bound_box]
    lo=[min(p[i] for p in b) for i in range(3)]; hi=[max(p[i] for p in b) for i in range(3)]
    k=min(10.5/(hi[2]-lo[2]),14/max(hi[0]-lo[0],hi[1]-lo[1]))
    P=Matrix.Translation((0,0,.5))@Matrix.Rotation(math.radians(8),4,'Z')@Matrix.Scale(k,4)@Matrix.Translation((-(lo[0]+hi[0])/2,-(lo[1]+hi[1])/2,-lo[2]))
    for o in nove:
        if o.parent is None: o.matrix_world=P@o.matrix_world
    bpy.context.view_layer.update()
    pts+=[P@p for p in b]
cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera=cam
cam.data.lens=70
d=Vector((-.62,1,.62 if jm!='strom' else .3)).normalized()
R=(-d).to_track_quat('-Z','Y'); cam.rotation_euler=R.to_euler()
Ri=R.to_matrix().inverted(); loc=[Ri@p for p in pts]
t=.5*36/70
# najdi stred a vzdalenost
cx=cy=0; D=0
for _ in range(30):
    D=max(p.z+max(abs(p.x-cx),abs(p.y-cy))/(t*.95) for p in loc)
    xs=[(p.x-cx)/(D-p.z) for p in loc]; ys=[(p.y-cy)/(D-p.z) for p in loc]
    cx+=(max(xs)+min(xs))/2*D*.8; cy+=(max(ys)+min(ys))/2*D*.8
cam.location=R.to_matrix()@Vector((cx,cy,D)); cam.data.clip_end=1000
def sun(d,e,c,a):
    l=bpy.data.lights.new('l','SUN'); l.energy=e; l.color=c; l.angle=a; o=bpy.data.objects.new('l',l); o.rotation_euler=(-Vector(d)).to_track_quat('-Z','Y').to_euler(); sc.collection.objects.link(o)
sun((-.9,.6,1.3),(2.9 if jm=='habitat_Vzduch' else 4.2),(1,.94,.84),.12); sun((1,.3,.5),1.1,(.55,.75,1),.5); sun((.2,-1,.5),2.4,(1,.72,.45),.3)
w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.6,.72,1,1); w.node_tree.nodes['Background'].inputs[1].default_value=.55
sc.render.engine='CYCLES'; sc.cycles.samples=48; sc.cycles.use_denoising=True
try:
    p=bpy.context.preferences.addons['cycles'].preferences
    for ty in ('OPTIX','CUDA'):
        try: p.compute_device_type=ty; p.get_devices(); [setattr(x,'use',x.type==ty) for x in p.devices]; sc.cycles.device='GPU'; break
        except Exception: pass
except Exception as e: print(e)
sc.render.film_transparent=True; sc.render.resolution_x=sc.render.resolution_y=size; sc.view_settings.view_transform='Standard'
sc.render.filepath=f'{ven}/{jm}.png'; bpy.ops.render.render(write_still=True)
