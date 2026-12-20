"""Round-trip both export formats. Launch with Blender -b --factory-startup --python-exit-code 1 --python verify.py."""
from pathlib import Path
import bpy,sys,math,json
base=Path(__file__).parent
sys.path.insert(0,str(base))
import props
from forms import models
stats={}
for ext in ('glb','fbx'):
    for name in models:
        p=base/'Mesh'/(name+'.'+ext)
        bpy.ops.wm.read_factory_settings(use_empty=True)
        if ext=='glb':
            bpy.ops.import_scene.gltf(filepath=str(p))
        else:
            bpy.ops.import_scene.fbx(filepath=str(p), use_image_search=False)
        objects=[o for o in bpy.context.scene.objects if o.type=='MESH']
        assert len(objects)==1,(name,len(objects))
        o=objects[0]
        m=o.data
        m.calc_loop_triangles()
        assert len(m.uv_layers)==1 and len(m.materials)==1
        assert all(math.isfinite(x) for v in m.vertices for x in v.co)
        assert all(o.dimensions[i]>0.1 for i in range(3))
        assert not m.validate()
        imgs=[n.image for n in m.materials[0].node_tree.nodes if n.type=='TEX_IMAGE' and n.image]
        assert imgs and all(im.size[0]==256 for im in imgs),name
        dim=list(o.dimensions)
        tri=len(m.loop_triangles)
        if ext=='glb':
            stats[name]={'triangleCount':tri,'dimensions':[round(n,3) for n in dim],'nativeParts':len(models[name])}
        else:
            assert stats[name]['triangleCount']==tri,(name,tri)
            assert all(abs(n-d)<.005 for n,d in zip(dim,stats[name]['dimensions'])),(name,dim)
        print('PASS',ext,name,tri,flush=True)
(base/'verified.json').write_text(json.dumps(stats,indent=2))
print('PASSED',len(stats)*2,'model imports')
