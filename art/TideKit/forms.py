# Element Isles / Tide Kit. Coordinates X across, Y away from the face, Z up.
from math import sin,cos,pi,sqrt
import math
ink='192039'; eye='130F23'; white='FFFFF0'; cream='FFEDC3'; gold='FFC04A'; blush='FF8F80'
teal='20968D'; deep='20405A'; wood='8A4730'; brass='E49C41'; coral='EA4941'
models={}
def start(name):
    global parts
    models[name]=parts=[]
def piece(k,p,r,c,rot=(0,0,0),name='Body',taper=0):
    parts.append((k,p,r,c,rot,name,taper))
def ball(p,r,c,rot=(0,0,0),name='Body',taper=0):
    if isinstance(r,(float,int)): r=(r,r,r)
    piece('Ball',p,r,c,rot,name,taper)
def box(p,r,c,rot=(0,0,0),name='Trim'):
    piece('Block',p,r,c,rot,name)
def disc(p,r,h,c,rot=(0,0,0),name='Base'):
    piece('Cylinder',p,(r,r,h),c,rot,name)
def leaf(p,r,c,rot=(0,0,0),name='Fin'):
    ball(p,r,c,rot,name,.62)
def rod(a,b,r,c,name='Trim',kind='Cylinder'):
    x,y,z=[j-i for i,j in zip(a,b)]
    h=sqrt(x*x+y*y+z*z)
    piece(kind,tuple((i+j)/2 for i,j in zip(a,b)),(r,r,h*.5),c,(0,math.degrees(math.acos(z/h)),math.degrees(math.atan2(y,x))),name)
def curl(x,y,z,r,c,tip,side=1,angle=0):
    # A segmented curled tail, thick at the tip.
    for i in range(10):
        a=(-1.8+i*.54+angle)
        k=r*(1-i*.058)
        ball((x+side*k*cos(a),y-i*.022,z+k*sin(a)),r*(.31+.011*i),tip if i>6 else c,name='Tail')
def face(y,z,w,shape='smile',bl=blush):
    # Eye highlights are set high so the expression reads from the player camera.
    for s in (-1,1):
        x=s*w
        ball((x,y,z),(.165,.118,.218),eye,(-11,0,0),'Eye')
        ball((x-.04,y-.093,z+.093),.058,white,name='Shine')
        ball((s*(w+.15),y+.081,z-.185),(.144,.065,.067),bl,(0,s*7,s*17),'Cheek')
    if shape=='beak':
        ball((0,y-.136,z-.08),(.175,.18,.13),'FFAF37',(-13,0,0),'Beak')
    elif shape=='snout':
        for s in [-1,1]:ball((.118*s,y-.083,z-.126),(.182,.106,.159),cream,name='Muzzle')
        ball((0,y-.198,z-.044),(.10,.059,.068),ink,name='Nose')
    else:
        for s in [-1,1]:
            ball((s*.062,y-.128,z-.135),(.087,.043,.039),ink,(0,-s*20,0),'Smile')
def paws(x,y,z,rx,ry,c,back=True):
    for s in (-1,1):
        ball((x*s,y,z),(rx,ry,z),c,(0,0,12*s),'Paw')
        if back: ball((x*1.12*s,-y*.9,z),(rx*1.12,ry,z),c,(0,0,-12*s),'Paw')
def tuft(p,c,d):
    x,y,z=p
    leaf((x-.13,y,z),(.23,.24,.51),c,(-22,-23,0),'Crest')
    leaf((x+.18,y,z-.084),(.2,.21,.4),d,(-18,32,0),'Crest')
def wing(s,p,c,d):
    x,y,z=p
    for i in range(3):
        leaf((s*(x+.11*(2-i)),y+.12*i,z-i*.25),(.25,.26,.68-i*.067),[c,d,c][i],(-15, s*(48+i*25),0),'Wing')
def ear(s,x,y,z,c,d,a=23,size=.65):
    leaf((x*s,y,z),(.35,.29,size),c,(-8,s*a,0),'Ear')
    leaf(((x+.055)*s,y-.155,z+.023),(.20,.17,size*.68),d,(-8,s*a,0),'Ear')
def head(p,r,c):
    ball(p,r,c,name='Head')
def mark(x,y,z,c=cream):
    for i in (-1,0,1):
        ball((x+i*.198,y+.024*abs(i),z-.069*abs(i)),(.068,.056,.14-abs(i)*.041),c,(-30,i*23,0),'Mark')
# 01. A compact fire sprite with fan gills and a little burning crest.
start('ohnivy')
a,b,d='FF812B','FFBA35','E94028'
paws(.45,-.43,.2,.26,.34,d,False)
ball((0,0,1.08),(1,.85,1.01),a)
ball((0,-.673,.79),(.62,.247,.568),cream)
for s in [-1,1]:
    wing(s,(1.02,0,1.62),d,gold)
    ball((.83*s,-.315,.73),(.25,.26,.46),b,(0,-s*26,0),'Paw')
head((0,-.225,1.66),(1.095,.92,.905),b)
tuft((0,-.13,2.64),d,a)
mark(0,-.968,2.117)
face(-1.049,1.755,.457)
# 02. Dark water otter with a visible spiral tide tail.
start('vodni')
a,b,d='354B9F','459FE6','62E5DF'
curl(1.075,.655,1.286,.89,a,d)
paws(.46,-.57,.196,.269,.37,a)
ball((0,.139,.809),(.819,1.12,.757),a)
ball((0,-.48,.8),(.682,.654,.656),'A7F2EE')
for s in [-1,1]:
    ear(s,.693,-.37,2.02,a,d,34,.48)
    leaf((s*.77,-.436,.91),(.27,.342,.533),b,(-23,-s*36,0),'Flipper')
head((0,-.543,1.54),(1.02,.9,.806),b)
mark(0,-1.272,1.969,d)
face(-1.351,1.605,.443,'snout','AA84F9')
# 03. Broad-backed garden turtle with an acorn-shell and paired shoots.
start('zemni')
paws(.795,-.69,.294,.388,.471,'32785B')
ball((0,.224,.835),(1.333,1.32,.64),'AF633A')
ball((0,.21,1.16),(1.393,1.351,.565),'F9BD62')
ball((0,.22,1.311),(1.275,1.24,.809),'38855C',name='Shell')
for i in range(6):
    t=i*pi/3
    ball((.776*cos(t),.223+.73*sin(t),1.826),(.404,.408,.205),'7CC459',(0,23,i*60),'Scute')
ball((0,.215,2.038),(.507,.489,.194),'ADF16B')
for s in (-1,1):
    leaf((s*.343,.15,2.475),(.241,.326,.607),'87D342' if s==1 else '41AC51',(-13,s*53,0),'Sprout')
head((0,-1.021,1.074),(.922,.828,.72),'9EDA64')
ball((0,-1.516,.853),(.69,.341,.41),cream)
face(-1.758,1.159,.402)
# 04. Cloud owl. The long ears fold back like pennants.
start('vzdusny')
paws(.34,-.351,.15,.197,.256,brass,False)
ball((0,.091,1.017),(.83,.784,1.013),'8DBCE9')
ball((0,-.426,1.017),(.637,.412,.81),white)
for s in (-1,1):
    wing(s,(1.04,.018,1.42),'9FDDED',white)
    leaf((s*.714,.1,2.44),(.237,.276,.817),'667DD1',(-33,s*35,0),'Ear')
    leaf((s*.558,-.074,2.384),(.202,.231,.562),white,(-32,s*29,0),'Ear')
head((0,-.16,1.882),(1.055,.861,.875),'80CBEB')
for s in [-1,1]:
    ball((s*.399,-.777,1.875),(.539,.308,.494),white,name='Mask')
face(-1.062,1.912,.422,'beak','F1AD96')
tuft((0,0,2.696),white,'BFF2FB')
# 05. Steam kitten with a cloud boa and one brilliant ember.
start('para')
for i in range(6):
    ball((.65+.139*i,.51+i*.08,.519+i*.296),.25+i*.06,'9787E6' if i<3 else 'FCE7F7',name='Tail')
paws(.5,-.555,.203,.256,.334,'855AC4')
ball((0,.05,.883),(.894,.949,.837),'A17CCA')
for i in range(9):
    t=i*2*pi/9
    ball((.91*cos(t),.04+.9*sin(t),1.146),.352,white if i%2 else 'FFD5EA',name='Ruff')
for s in (-1,1):ear(s,.635,-.23,2.35,'976DD0','FF9364',23,.63)
head((0,-.342,1.92),(1.04,.888,.838),'BEA1EC')
leaf((0,-1.088,2.335),(.13,.065,.221),'FF9943',(-24,0,0),'Mark')
face(-1.137,1.936,.445,'snout')
# 06. A basalt hermit crab carrying a small volcano.
start('lava')
for s in [-1,1]:
    for j in range(3):
        ball((s*(1.025-j*.055),-.448+j*.555,.39),(.236,.209,.509),'993B35',(0,-s*35,0),'Paw')
    ball((1.262*s,-.646,1.055),(.502,.454,.571),'FA5829',name='Claw')
    for j in [-1,1]:
        leaf((s*(1.26+j*.26),-.714,1.477),(.223,.26,.372),gold if j==1 else 'FF7530',(0,-s*j*27,0),'Claw')
ball((0,0,1.001),(1.15,1.081,.731),'DD4331')
for i in range(3):
    r=1.18-i*.222
    disc((0,.37,1.462+i*.373),r,.207,'403549',name='Shell')
    disc((0,.37,1.665+i*.373),r*.945,.064,'FF7524',name='Band')
disc((0,.37,2.505),.49,.044,'FFCA38')
for i in [-1,0,1]:
    leaf((.31*i,.36,2.613 if i else 2.81),(.198,.221,.309 if i else .488),'FFBE34' if i else 'F9551D',(0,i*37,0),'Flame')
head((0,-.67,1.061),(.889,.651,.663),'FF8939')
face(-1.255,1.144,.384)
# 07. Thunder glider. Wide bat wings and a zigzag lightning crest.
start('blesk')
paws(.29,-.29,.168,.182,.237,'493B64',False)
ball((0,.05,.904),(.702,.692,.761),'453867')
ball((0,-.486,.83),(.446,.24,.578),gold)
for s in [-1,1]:
    for j in range(3):
        leaf((s*(.899+.43*j),.045,.977+.24*j),(.365,.243,.698-j*.049),'FCAD1F' if j==1 else 'FFF36C',(-10,34*s,0),'Wing')
    rod((.58*s,-.04,1.475),(1.978*s,-.04,2.08),.105,'3C3568','Wing')
    ear(s,.533,-.046,2.082,'FCA52B','4A3864',20,.68)
head((0,-.316,1.61),(.875,.777,.733),'FFCE33')
for s in [-1,1]:ball((s*.39,-.898,1.656),(.324,.188,.289),'FFE880')
for p,q in [((-.1,-.28,2.21),(.13,-.25,2.56)),((.13,-.25,2.56),(-.088,-.22,2.56)),((-.088,-.22,2.56),(.15,-.207,2.96))]:
    rod(p,q,.096,'FF8A1C','Bolt','Block')
face(-1.064,1.678,.381)
# 08. A walking waterlily with a pair of rabbit-like leaf ears.
start('priroda')
paws(.493,-.493,.19,.278,.325,'388A78')
ball((0,.027,.88),(.936,.894,.847),'24B79A')
for i in range(8):
    t=2*pi*i/8
    leaf((.903*cos(t),.109+.903*sin(t),.93),(.318,.374,.627),'00896D' if i%2 else '78D968',(0,73,i*45),'Leaf')
for s in [-1,1]:
    ear(s,.497,.104,2.529,'18A68A','AAEA63',19,.824)
head((0,-.222,1.64),(.972,.898,.861),'87EAC1')
for i in range(5):
    t=i*2*pi/5
    ball((.628+.323*cos(t),-.839,2.185+.324*sin(t)),(.164,.144,.26),'FF7394',(0,90-i*72,0),'Petal')
ball((.628,-.968,2.185),.15,gold,name='Pollen')
face(-1.026,1.684,.438,'snout')
# 09. Crystal seal with forked tail and transparent-looking blue ear fins.
start('led')
ball((0,.307,.651),(.923,1.489,.643),'6099EC')
ball((0,-.362,.657),(.841,.878,.581),'C8FCFF')
for s in [-1,1]:
    leaf((s*.986,-.159,.425),(.289,.394,.682),'9BEFFC',(-25,66*s,0),'Flipper')
    leaf((s*.366,1.596,1.193),(.336,.244,.63),'77DEFF',(-25,44*s,0),'Tail')
    for i in (0,1):
        leaf((s*(.844+.115*i),-.22,1.891-.314*i),(.205,.154,.62-i*.17),'93E8FA' if i else '478BDD',(-20,(44+i*31)*s,0),'Ear')
head((0,-.658,1.279),(.963,.839,.813),'C7F5FF')
for i in range(-1,2):
    box((i*.292,-.78,2.116-.12*abs(i)),(.114,.112,.313-.069*abs(i)),'71CFFF',(-20,i*30,45),'Crystal')
face(-1.41,1.35,.405,'snout','799CE5')
# 10. Dune runner with tall sail ears, striped plume and sandy freckle mask.
start('pisek')
paws(.45,-.573,.221,.231,.299,'AE5A38')
ball((0,.19,.922),(.773,1.051,.803),'E69A41')
for j in range(6):
    ball((-1.02-.297*sin(j*.64),.522+.16*j,.628+j*.231),(.384,.356,.398),['C67C41','D87934','F4A43C','803F30','FFF0AD','FFDB82'][j],name='Tail')
for s in (-1,1):
    ear(s,.873,-.202,2.328,'D37A37','FFDA89',34,1.059)
head((0,-.398,1.535),(1.064,.88,.79),'F6B758')
for s in [-1,1]:leaf((s*.733,-.763,1.342),(.257,.248,.497),cream,(0,67*s,0),'Ruff')
mark(0,-1.105,1.97,'BA5A30')
face(-1.196,1.574,.454,'snout','CF6A3F')

# Tilt the face toward the overhead game camera, keeping its curves against the skull.
for species,rows in models.items():
    _,(_,cy,cz),(_,ry,rz),*_=next(r for r in rows if r[5]=='Head')
    tilt=math.radians(18 if species not in ('priroda','para') else 12)
    for i,(k,(x,y,z),r,c,rot,tag,taper) in enumerate(rows):
        if tag in ('Eye','Shine','Nose','Muzzle','Smile','Beak','Cheek','Mask','Mark') or (species=='blesk' and c=='FFE880'):
            dy,dz=(y-cy)/ry,(z-cz)/rz
            p=(x,cy+ry*(dy*cos(tilt)+dz*sin(tilt)),cz+rz*(-dy*sin(tilt)+dz*cos(tilt)))
            rows[i]=(k,p,r,c,(rot[0]-math.degrees(tilt),rot[1],rot[2]),tag,taper)
