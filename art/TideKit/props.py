"""Hand-built decor compatible with both native and polygon variants."""
from forms import *
import numpy as np
from math import radians
ivory='FFE7B0'; pink='F59A7E'; aqua='55D6C1'; navy='193756'; honey='CD7437'
start('organ')
disc((0,0,.26),5.48,.26,wood)
disc((0,0,.61),5.36,.119,brass)
disc((0,0,.91),5.14,.20,deep)
disc((0,0,1.21),4.94,.118,gold)
disc((0,0,1.52),4.67,.22,wood)
# Glazed pipes and the ivory mouth on each one.
for i in range(5):
    x=i*1.17-1.6;h=8.93-abs(i-2)*.82-i*.32
    disc((x,1.21,(h+1.65)/2),.55,(h-1.65)/2,[teal,'48AEA8','377C87'][i%3],name='Flute')
    for z,col in ((h-.66,brass),(h,cream),(3.36,brass)):
        disc((x,1.21,z),.594,.097,col)
    disc((x,1.21,h+.101),.413,.054,navy)
    box((x,.672,h-1.01),(.274,.042,.098),ink)
    leaf((x,.687,h-1.48),(.155,.066,.247),cream,(0,28,0))
for i in range(3):
    x=-2.19-i*.923;z=6.98-i*1.21
    a=np.array((x,-.21,2.1));b=np.array((x,-.21,z-1.06))
    rod(a,b,.284,brass,'Horn')
    t=np.array((-.38,-.498,.794));t=t/np.linalg.norm(t)
    for j in range(4):
        r=[.35,.49,.67,.91][j]
        rod(b+t*(j*.346),b+t*((j+1)*.346+.02),r,brass if j<3 else gold,'Bell')
    rod(b+t*1.396,b+t*1.471,.781,wood,'Bell')
    rod(b+t*1.471,b+t*1.546,.486,ink,'Bell')
# Carved shell above the keyboard.
for i in range(-4,5):
    a=i*18
    ball((.27+1.92*sin(radians(a)),-1.31,2.36+1.62*cos(radians(a))),(.718,.671,1.37),pink if i%2 else ivory,(0,a,0),'Shell')
disc((.27,-1.988,3.396),1.138,.29,brass,(90,0,0))
disc((.27,-2.324,3.396),.921,.091,teal,(90,0,0))
for i in range(12):
    a=i*.435;r=.70-.044*i
    ball((.27+r*cos(a),-2.424,3.396+r*sin(a)),(.119,.093,.198),ivory,(0,-math.degrees(a),0),'Curl')
box((0,-3.18,1.878),(3.06,.921,.161),wood)
for j in range(11):
    x=(j-5)*.51
    box((x,-3.3,2.12),(.238,.743,.105),cream,name='Key')
    if j in [0,1,3,4,5,7,8]:box((x+.25,-3.036,2.284),(.142,.444,.12),ink,name='Key')
# Vertical water wheel on the right, facing out across the dock.
for y in [-.84,.12]:
    disc((4.537,y,2.558),2.13,.14,wood,(90,0,0),'Wheel')
    disc((4.537,y-.16,2.558),1.87,.063,teal,(90,0,0),'Wheel')
for i in range(10):
    t=i*pi/5
    box((4.537+2.057*cos(t),-.388,2.558+2.057*sin(t)),(.306,.782,.331),honey,(0,-36*i,0),'Paddle')
    rod((4.537,-1.093,2.558),(4.537+1.83*cos(t),-1.093,2.558+1.83*sin(t)),.109,brass,'Spoke')
disc((4.537,-1.176,2.558),.527,.244,gold,(90,0,0))
rod((1.13,2.108,1.35),(1.13,2.108,10.815),.126,wood,'Mast')
ball((1.13,2.108,10.95),.254,gold)
for i in range(6):
    box((1.442+i*.577,2.108+.226*sin(i),10.18+.086*sin(i)),(.323,.097,.491-i*.048),coral,(0,-3,15*cos(i)),'Flag')
start('skiff')
# Hull, strakes and cabin bench
ball((0,0,1.23),(5.07,2.067,1.23),wood,name='Hull')
for i,col in enumerate((navy,gold,honey)):
    ball((0,0,1.56+i*.212),(5.247,2.127,.524-i*.08),col,name='Hull')
ball((0,0,2.166),(4.92,1.947,.309),ivory,name='Deck')
for i in [-1,1]:
    box((i*2.85,0,2.521),(.42,1.517,.169),teal,name='Seat')
    for j in [-1,1]:
        rod((i*2.89,1.49*j,1.754),(i*2.89,1.49*j,2.895),.13,wood)
        ball((i*2.89,1.49*j,2.897),.195,brass)
rod((-.905,.461,2.41),(-.905,.461,9.428),.098,wood,'Mast')
ball((-.905,.461,9.428),.193,gold)
rod((-.929,.46,3.178),(3.634,.46,3.178),.103,wood,'Boom')
for i in range(11):
    width=4.46-.353*i
    box((-.833+width/2,.407-.47*sin(pi*i/10),3.523+.424*i),(width/2,.119,.225),coral if i in (0,1,9,10) else ivory,(0,0,0),'Sail')
for i in range(9):
    t=i*.653;r=.824-.071*i
    ball((.677+r*cos(t),-.197,5.069+r*sin(t)),(.136,.102,.256),teal,(0,-math.degrees(t),0),'Crest')
for i in range(3):
    box((-1.24-i*.59,.461,8.885),(.341,.09,.379-.064*i),teal,(0,-4,0),'Pennant')
start('hatchery')
disc((0,0,.182),4.72,.182,wood)
disc((0,0,.418),4.814,.094,brass)
disc((0,0,.671),4.61,.189,teal)
disc((0,0,.936),4.394,.118,gold)
disc((0,0,1.09),3.976,.105,'D89450')
for i in range(14):
    a=i*360/14;t=radians(a)
    ball((3.938*cos(t),3.938*sin(t),1.269),(.513,1.021,.39),cream if i%2 else 'FFD699',(0,0,a),'Rim')
for i in range(-4,5):
    a=i*17;t=radians(a)
    ball((2.347*sin(t),2.793-.631*abs(sin(t)),1.461+1.388*cos(t)),(.719,.502,1.758),pink if i%2 else ivory,(-15,a,0),'Shell')
disc((0,-4.415,1.028),.761,.148,brass,(90,0,0))
disc((0,-4.576,1.028),.565,.105,navy,(90,0,0))
ball((0,-4.743,1.028),.312,aqua,name='Pearl')
for i,(kind,main,accent,detail) in enumerate([('ohnivy','FF9140','EF3C26',gold),('vodni','4B85DE','254995',aqua),('zemni','98CD56','26785A','FFE29F'),('vzdusny','C6ECFF','727AD2','FFFCED')]):
    start('egg_'+kind)
    ball((0,0,2.198),(1.678,1.678,2.198),main,name='Egg',taper=.202)
    disc((0,0,1.73),1.776,.143,accent)
    disc((0,0,1.888),1.766,.063,brass)
    for j in range(8):
        t=j*pi/4
        ball((1.574*cos(t),1.574*sin(t),2.315),(.147,.229,.397),detail,(0,-15,45*j),'Inlay')
    disc((0,-1.692,1.822),.494,.165,ivory,(90,0,0))
    disc((0,-1.884,1.822),.313,.085,accent,(90,0,0))
    if i==0:tuft((0,0,4.474),accent,detail)
    if i==1:
        for j in [-1,1]:leaf((j*.417,0,4.42),(.318,.211,.61),detail,(0,j*54,0),'Fluke')
    if i==2:
        for j in [-1,1]:leaf((j*.37,0,4.482),(.212,.328,.522),accent,(0,j*50,0),'Leaf')
    if i==3:
        for j in [-1,1]:wing(j,(1.574,.052,3.09),detail,accent)

# Hybrid silhouettes echo the pet and both parents. Same hatchery socket.
for kind,main,accent,detail in [('para','C3A6FF','7B56AA','FFC377'),('lava','4E3649','F06826','FFC541'),
        ('blesk','FFCE2F','463773','FFF689'),('priroda','55CDAC','207C61','FFE898'),
        ('led','A5E4FD','4266C8','F2FEFF'),('pisek','F2AE56','994637','FFEDBC')]:
    start('egg_'+kind)
    ball((0,0,2.198),(1.678,1.678,2.198),main,name='Egg',taper=.202)
    disc((0,0,1.73),1.776,.143,accent)
    disc((0,0,1.888),1.766,.063,brass)
    for j in range(8):
        t=j*pi/4
        ball((1.574*cos(t),1.574*sin(t),2.315),(.147,.229,.397),detail,(0,-15,45*j),'Inlay')
    disc((0,-1.692,1.822),.494,.165,ivory,(90,0,0))
    disc((0,-1.884,1.822),.313,.085,accent,(90,0,0))
    if kind=='para':
        for i in range(-2,3):ball((i*.351,-.21,4.274-.14*abs(i)),.442,white,name='Cloud')
        leaf((0,0,4.785),(.219,.249,.379),detail,(0,17,0),'Ember')
    elif kind=='lava':
        disc((0,0,3.668),1.224,.106,accent)
        disc((0,0,3.93),1.011,.166,main)
        disc((0,0,4.095),.984,.061,detail)
        leaf((0,0,4.44),(.38,.343,.633),accent,(0,14,0),'Flame')
    elif kind=='blesk':
        for s in [-1,1]:
            leaf((s*1.572,0,3.01),(.296,.272,.823),accent,(0, s*54,0),'Wing')
        for p,q in [((-.16,0,4.176),(.199,0,4.721)),((.199,0,4.72),(-.176,0,4.72)),((-.176,0,4.72),(.206,0,5.25))]:
            rod(p,q,.145,'FF8726','Bolt','Block')
    elif kind=='priroda':
        for j in range(6):
            t=j*pi/3
            ball((.592*cos(t),.592*sin(t),4.19),(.301,.314,.659),'FF7795',(0,64,j*60),'Petal')
        ball((0,0,4.451),.363,detail)
    elif kind=='led':
        for i in [-2,-1,0,1,2]:
            box((.461*i,0,4.429-abs(i)*.242),(.196,.184,.593-.060*abs(i)),accent if i%2 else detail,(0,i*21,45),'Crystal')
    elif kind=='pisek':
        for s in [-1,1]:ear(s,.72,0,4.118,accent,detail,41,.966)
