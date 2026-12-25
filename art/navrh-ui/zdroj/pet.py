import bpy,sys,math
from mathutils import Vector
base,*js=sys.argv[sys.argv.index('--')+1:]
for j in js:
    jm,f=j.split(':'); pod={'1':'Baby','2':'Junior','3':'Adult','4':'Max'}[f]
    bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene
    bpy.ops.import_scene.gltf(filepath=f'C:/Users/malis/SIMULATOR/builds/modely/{jm.lower()}/{jm}_{f}_{pod}.glb'); [bpy.data.objects.remove(o) for o in list(bpy.data.objects) if o.name.startswith('Lid')]; bpy.context.view_layer.update()
    pts=[o.matrix_world@v.co for o in sc.objects if o.type=='MESH' for v in o.data.vertices]
    cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera=cam; cam.data.lens=70
    d=Vector((-.55,1,.22)).normalized(); R=(-d).to_track_quat('-Z','Y'); cam.rotation_euler=R.to_euler(); Ri=R.to_matrix().inverted(); loc=[Ri@p for p in pts]; t=.5*36/70; cx=cy=0
    for _ in range(25):
        D=max(p.z+max(abs(p.x-cx),abs(p.y-cy))/(t*.96) for p in loc)
        xs=[(p.x-cx)/(D-p.z) for p in loc]; ys=[(p.y-cy)/(D-p.z) for p in loc]; cx+=(max(xs)+min(xs))/2*D*.8; cy+=(max(ys)+min(ys))/2*D*.8
    cam.location=R.to_matrix()@Vector((cx,cy,D)); cam.data.clip_end=5000
    for dd,e,c in (((-.9,.8,1.2),3.6,(1,.95,.88)),((1,.4,.4),1.2,(.6,.78,1)),((.3,-1,.6),3,(1,.8,.55))):
        l=bpy.data.lights.new('l','SUN'); l.energy=e; l.color=c; l.angle=.2; o=bpy.data.objects.new('l',l); o.rotation_euler=Vector(dd).to_track_quat('Z','Y').to_euler(); sc.collection.objects.link(o)
    w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; b=w.node_tree.nodes['Background']; b.inputs[0].default_value=(.65,.75,1,1); b.inputs[1].default_value=.7
    sc.render.engine='CYCLES'; sc.cycles.samples=32; sc.cycles.use_denoising=True
    p=bpy.context.preferences.addons['cycles'].preferences
    for ty in ('OPTIX','CUDA'):
        try: p.compute_device_type=ty; p.get_devices(); [setattr(x,'use',x.type==ty) for x in p.devices]; sc.cycles.device='GPU'; break
        except Exception: pass
    sc.render.film_transparent=True; sc.render.resolution_x=sc.render.resolution_y=1000 if j=='Frostnip:4' else 480; sc.view_settings.view_transform='Standard'
    sc.render.filepath=f'{base}/p/{jm}{f}.png'; bpy.ops.render.render(write_still=True)
