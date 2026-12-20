"""Write a native Studio kit. No meshes, scripts or external IDs required in the XML."""
from forms import models
import props
from pathlib import Path
import math, numpy as np
from xml.etree import ElementTree as ET
here=Path(__file__).parent
conv=np.array([[-1,0,0],[0,0,1],[0,1,0]])
def axes(rot):
    x,y,z=map(math.radians,rot)
    s,c=math.sin, math.cos
    return conv@np.array([[c(z),-s(z),0],[s(z),c(z),0],[0,0,1]])@np.array([[c(y),0,s(y)],[0,1,0],[-s(y),0,c(y)]])@np.array([[1,0,0],[0,c(x),-s(x)],[0,s(x),c(x)]])
def f(n):
    return str(round(float(n),5)) if abs(n)>1e-6 else '0'
def nums(n):
    return ','.join(map(f,n))
def add(p,t,n,v):
    a=ET.SubElement(p,t,name=n)
    a.text=str(v)
    return a
def vec(p,t,n,x,m=None):
    a=ET.SubElement(p,t,name=n)
    for k,i in zip('XYZ',x):ET.SubElement(a,k).text=f(i)
    if m is not None:
        for i in range(3):
            for j in range(3):ET.SubElement(a,f'R{i}{j}').text=f(m[i,j])
def item(p,kind,n):
    x=ET.SubElement(p,'Item',{'class':kind})
    a=ET.SubElement(x,'Properties')
    add(a,'string','Name',n)
    return x,a
def build(names,out):
    xml=ET.Element('roblox',version='4')
    group,_=item(xml,'Folder',out)
    lines=['--!strict','-- Generated from art/TideKit. Origin = floor under center. Forward = -Z.',
        'type D = {string | number}', 'local assets: {[string]: {D}} = {']
    for i,name in enumerate(names):
        rows=models[name]
        model,props=item(group,'Model',name)
        offset=np.array([(2-i%5)*7,0,8-(i//5)*8]) if out=='TideKit' else np.array([(1-i)*18,0,28]) if i<3 else np.array([(4.5-i)*7,0,16])
        if out=='HarborKit' and i>=7:offset=np.array([(9.5-i)*7,0,39])
        if out=='HomeKit':offset=np.array([(1.5-i)*15,0,-23])
        lines.append('    '+name+' = {')
        lo=np.ones(3)*100;hi=-lo
        for kind,p,r,color,rot,tag,taper in rows:
            mat=axes(rot);size=np.array(r)*2
            if kind=='Cylinder':
                mat=mat[:,[2,0,1]];size=size[[2,0,1]]
            assert abs(np.linalg.det(mat)-1)<1e-6 and min(size)>.05
            pos=conv@p
            rad=(np.sqrt(((mat*size)**2).sum(axis=1)) if kind=='Ball' else abs(mat)@size)/2
            lo=np.minimum(lo,pos-rad);hi=np.maximum(hi,pos+rad)
            shape={'Ball':0,'Block':1,'Cylinder':2}[kind]
            lines.append('        {"%s",%s,0x%s,%s,%s,%s},'%(tag,shape,color,nums(size),nums(pos),nums(mat.flatten())))
            obj,q=item(model,'Part',tag)
            for k,v in [('Anchored','true'),('CanCollide','false'),('CanTouch','false'),('CanQuery','false')]:add(q,'bool',k,v)
            add(q,'Color3uint8','Color3uint8',int('FF'+color,16))
            # Match Tvary.elipsoidy in the standalone Studio files, even in edit mode.
            ellipsoid=kind=='Ball' and (abs(size[0]-size[1])>.01 or abs(size[1]-size[2])>.01)
            add(q,'token','shape',1 if ellipsoid else shape)
            if ellipsoid:
                _,mesh=item(obj,'SpecialMesh','Mesh')
                add(mesh,'token','MeshType',3)
            add(q,'token','Material',272)
            add(q,'token','TopSurface',0);add(q,'token','BottomSurface',0)
            vec(q,'Vector3','size',size);vec(q,'CoordinateFrame','CFrame',pos+offset,mat)
        print(name,len(rows),'bounds',nums(lo),nums(hi))
        lines.append('    },')
    lines.append("""}
local shapes = {Enum.PartType.Ball, Enum.PartType.Block, Enum.PartType.Cylinder}
local Kit = {}
function Kit.create(id: string, floor: CFrame, scale: number?): Model?
    local rows = assets[id]
    if not rows then return nil end
    local s = scale or 1
    local model = Instance.new("Model")
    model.Name = id
    for _, row in rows do
        local d = row :: any
        local p = Instance.new("Part")
        p.Name = d[1]
        -- Native Ball can render at its smallest diameter. Preserve the designed axes.
        local size = Vector3.new(d[4],d[5],d[6])*s
        if d[2] == 0 and (math.abs(size.X-size.Y) > 0.01 or math.abs(size.Y-size.Z) > 0.01) then
            p.Shape = Enum.PartType.Block
            local mesh = Instance.new("SpecialMesh")
            mesh.MeshType = Enum.MeshType.Sphere
            mesh.Parent = p
        else
            p.Shape = shapes[d[2] + 1]
        end
        p.Color = Color3.fromRGB(math.floor(d[3]/65536), math.floor(d[3]/256)%256, d[3]%256)
        p.Material = Enum.Material.SmoothPlastic
        p.Anchored = true
        p.CanCollide = false
        p.CanTouch = false
        p.CanQuery = false
        p.TopSurface = Enum.SurfaceType.Smooth
        p.BottomSurface = Enum.SurfaceType.Smooth
        p.Size = size
        p.CFrame = floor * CFrame.new(d[7]*s,d[8]*s,d[9]*s,d[10],d[11],d[12],d[13],d[14],d[15],d[16],d[17],d[18])
        p.Parent = model
    end
    model.WorldPivot = floor
    return model
end
return Kit
""")
    (here/(out+'.luau')).write_text('\n'.join(lines),encoding='utf8')
    ET.ElementTree(xml).write(here/(out+'.rbxmx'),encoding='utf-8')
if __name__=='__main__':
    build(list(models)[:10],'TideKit')
    if len(models)>10:build(list(models)[10:],'HarborKit')
