"""Run in the project after updating the native Roblox kit. Does not launch Play."""
from pathlib import Path
import math, json, re, itertools
import xml.etree.ElementTree as ET
import numpy as np
base = Path(__file__).parent
root = base.parent.parent
shared = root/'src/shared'
def read(path):
    return path.read_text(encoding='utf-8-sig')
def name(e):
    return e.findtext('./Properties/string[@name="Name"]')
pets = dict(re.findall(r'id = "(\w+)", jmeno = "(\w+)"', read(shared/'Druhy.luau')))
signs = re.findall(r'id = "(\w+)", jmeno = "', read(shared/'Molo.luau'))
flags = {'-'.join((a,b,c)) for a,b,c in itertools.product(signs, repeat=3) if a!=b and b!=c}
assert len(pets)==10 and len(flags)==36
models = json.loads(read(base/'verified.json'))
assert set(models)==set(pets)|{'egg_'+p for p in pets}|{'organ','skiff','hatchery'}
gallery = read(base/'gallery.client.luau')
assert all('"'+v+'"' in gallery for v in pets.values())
v = read(root/'src/server/Systems/Tvorove.luau')
scale = float(re.search(r'MERITKO_VZHLEDU = ([\d.]+)', v)[1])
level = int(re.search(r'MAX_LEVEL = (\d+)', read(shared/'Config.luau'))[1])
growth = float(re.search(r'\(tvor.level - 1\) \* ([\d.]+)',v)[1])
plots = [np.array([int(x),int(z)]) for x,z in re.findall(r'Vector3.new\((-?\d+), 0, (-?\d+)\)',read(shared/'Pozemky.luau'))]
assert len(plots)==12
gap = min(np.linalg.norm(a-b) for a,b in itertools.combinations(plots,2))
radii = []
counts = []
for k,expected in [('TideKit',set(pets)), ('HarborKit',set(models)-set(pets)), ('FlagKit',flags), ('HomeKit',{'Ohen','Voda','Zeme','Vzduch'})]:
    path=k+'.luau'
    assert read(shared/path)==read(base/path),k+' has local edits'
    tree=ET.parse(base/(k+'.rbxmx'))
    objects=tree.findall('Item/Item')
    assert set(name(m) for m in objects)==expected and len(objects)==len(expected)
    total=0
    for i,m in enumerate(objects):
        parts=m.findall('Item')
        total+=len(parts)
        if name(m) in models:
            assert models[name(m)]['nativeParts']==len(parts)
        if k=='TideKit':
            assert sum(name(p)=='Head' for p in parts)==1
            origin=np.array([(2-i%5)*7,0,8-(i//5)*8])
            ext=np.zeros(3)
        coords=[]
        for p in parts:
            assert p.attrib['class']=='Part'
            q=p.find('Properties')
            attrs={e.attrib['name']:e.text for e in q.findall('bool')}
            assert attrs==dict(Anchored='true',CanCollide='false',CanTouch='false',CanQuery='false')
            cf=q.find('CoordinateFrame')
            rot=np.array([float(cf.findtext('R%d%d'%(j,l))) for j in range(3) for l in range(3)]).reshape(3,3)
            assert abs(np.linalg.det(rot)-1)<.00005
            pos=np.array([float(cf.findtext(t)) for t in 'XYZ'])
            coords.append(pos)
            size=np.array([float(q.find('Vector3').findtext(t)) for t in 'XYZ'])
            assert np.isfinite(pos).all() and min(size)>.05
            if p.find('Item') is not None:
                assert p.find('Item').attrib['class']=='SpecialMesh'
                assert p.findtext('Item/Properties/token[@name="MeshType"]')=='3'
                assert q.findtext('token[@name="shape"]')=='1'
            if k=='TideKit':
                ext=np.maximum(ext,abs(pos-origin)+abs(rot)@size/2)
        if k=='TideKit':
            radii.append(max(ext[0],ext[2])*(1+(level-1)*growth)*scale)
        if k=='FlagKit':
            assert np.all(np.ptp(coords,axis=0)<[6,8,1])
        if k=='HomeKit':
            assert sum(name(p)=='Vybeh' for p in parts)==1
            assert len(parts)<=18
    counts.append(total)
    print(k,len(expected),'models',total,'parts')
print('Level', level, 'minimum axis clearance at scale',scale,round(gap-2*max(radii),2),'studs')
assert gap>2*max(radii)
print('Passed native verification of all 63 assets,',sum(counts),'parts')
