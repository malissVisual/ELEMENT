"""Modular pennants, one crest + one brocade + one cut, no externally hosted images."""
from forms import *
import native
signs=['slunce','vlna','musle','hvezda']
base=['B94238','14696B','753F79','253B78']
acc=['FFB739','47DFCB','FF9EA2','A8ACFF']
def applique(x,z,r,c):
    disc((x,-.151,z),r,.046,c,(90,0,0),'Symbol')
for idx,key in enumerate(signs):
    start('crest_'+key)
    # Hoist, face and medallion. Coordinates relative to bottom of flagstaff.
    disc((0,0,3.54),.12,3.54,wood,name='Mast')
    ball((0,0,7.17),.205,gold,name='Finial')
    disc((0,0,.147),.315,.147,brass)
    for z in [4.1,6.69]:disc((0,0,z),.158,.136,gold)
    box((1.55,0,5.392),(1.463,.069,1.281),base[idx],name='Cloth')
    box((.253,-.091,5.39),(.057,.041,1.284),acc[idx],name='Binding')
    x=1.606;z=5.39
    if idx==0:
        applique(x,z,.532,gold)
        for j in range(8):
            a=j*pi/4
            box((x+.804*cos(a),-.15,z+.804*sin(a)),(.159,.066,.059),cream,(0,-45*j,0),'Ray')
    elif idx==1:
        for i in range(6):
            a=i*pi/3
            ball((x+.66*cos(a),-.165,z+.52*sin(a)),(.137,.061,.302),cream,(0,-60*i,0),'Foam')
        applique(x+.114,z+.118,.24,acc[idx])
        ball((x-.367,-.168,z-.403),(.593,.084,.144),cream,(0,-19,0),'Wave')
    elif idx==2:
        for j in range(-2,3):
            a=j*pi/6
            ball((x+.597*sin(a),-.17,z-.433+.63*cos(a)),(.186,.079,.623),cream if j%2==0 else acc[idx],(0,j*30,0),'Shell')
        applique(x,z-.55,.194,gold)
    else:
        for j in [0,45,90,135]:
            r=.992 if j%90==0 else .701
            ball((x,-.135,z),(.125,.083,r),cream if j%90==0 else acc[idx],(0,j,0),'Star')
        disc((x,-.236,z),.229,.052,gold,(90,0,0),'Core')
    start('border_'+key)
    box((3.477,0,5.392),(.464,.068,1.281),acc[idx],name='Border')
    for j in range(3):
        z=4.655+j*.743
        if idx==0:applique(3.477,z,.205,base[idx])
        if idx==1:
            for s in [-1,1]:box((3.477+s*.157,-.119,z),(.196,.059,.068),base[idx],(0,-s*28,0),'Wave')
        if idx==2:
            for s in [-1,1]:ball((3.477+s*.111,-.133,z),(.11,.06,.265),base[idx],(0,s*27,0),'Leaf')
        if idx==3:box((3.477,-.144,z),(.181,.059,.181),base[idx],(0,45,0),'Diamond')
    start('tip_'+key)
    # Four cut profiles: rounded, twin streamer, three scallops, swallowtail.
    if idx==0:
        box((4.181,0,5.392),(.241,.068,1.281),base[idx],name='Tip')
        disc((4.422,0,5.392),1.281,.044,base[idx],(90,0,0),'Tip')
        applique(4.87,5.39,.245,acc[idx])
    if idx==1:
        for s in [-1,1]:
            box((4.827,0,5.392+s*.728),(.888,.066,.553),base[idx],name='Tip')
            box((5.451,-.095,5.392+s*.728),(.077,.044,.541),acc[idx],name='Stitch')
    if idx==2:
        for j in [-1,0,1]:
            x=4.799 if j==0 else 4.586
            box(((x+3.94)*.5,0,5.392+j*.854),((x-3.94)*.5,.063,.427),base[idx],name='Tip')
            disc((x,0,5.392+j*.854),.427,.065,base[idx],(90,0,0),'Tip')
    if idx==3:
        for j in range(-3,4):
            w=.627+.383*abs(j)
            box((3.941+w*.5,0,5.392+j*.366),(w*.5,.067,.183),base[idx],name='Tip')
def combos():
    return [(a,b,c) for a in signs for b in signs for c in signs if a!=b and b!=c]
if __name__=='__main__':
    folder=native.here
    native.build([n for n in models if n.startswith(('crest_','border_','tip_'))],'FlagKit')
    path=folder/'FlagKit.luau'
    code=path.read_text(encoding='utf8')
    code=code.replace('    local rows = assets[id]\n    if not rows then return nil end','''    local keys = string.split(id,"-")
    if #keys ~= 3 or keys[1] == keys[2] or keys[2] == keys[3] then return nil end
    local rows: {D} = {}
    for i, prefix in {"crest_", "border_", "tip_"} do
        local pieces = assets[prefix .. keys[i]]
        if not pieces then return nil end
        for _, piece in pieces do table.insert(rows,piece) end
    end''')
    assert 'local keys' in code and len(combos())==36
    path.write_text(code,encoding='utf8')
    # Replace the intermediate set of parts with a ready-made gallery.
    import xml.etree.ElementTree as ET
    import copy
    a=ET.parse(folder/'FlagKit.rbxmx')
    group=a.getroot().find('Item')
    groups={obj.find('./Properties/string').text:obj for obj in group.findall('Item')}
    for obj in groups.values():group.remove(obj)
    for i,(l,m,t) in enumerate(combos()):
        model,_=native.item(group,'Model','-'.join((l,m,t)))
        for key in ['crest_'+l,'border_'+m,'tip_'+t]:
            obj=groups[key];j=list(groups).index(key)
            for part in obj.findall('Item'):
                p=copy.deepcopy(part)
                cf=p.find('./Properties/CoordinateFrame')
                for k,delta in zip('XYZ',[(4-i%9)*7+3-(1-j)*18 if j<3 else (4-i%9)*7+3-(4.5-j)*7,0,52+(3-i//9)*14-(28 if j<3 else 16)]):
                    v=cf.find(k);v.text=native.f(float(v.text)+delta)
                model.append(p)
    a.write(folder/'FlagKit.rbxmx',encoding='utf-8')
