"""Four 12-stud habitats. Release version uses plain Parts with spherical meshes."""
from forms import *
import native
homes=['Ohen','Voda','Zeme','Vzduch']
for key,base,rim,inner in zip(homes,['692F38','0D5775','75442B','525181'],['FDA435','92EDDD','D8E773','F4CA78'],['BC4430','269EC4','71B844','96ACDF']):
    start(key)
    disc((0,0,.079),4.34,.079,base,name='Foot')
    disc((0,0,.163),4.286,.052,rim,name='Rim')
    disc((0,0,.235),4.018,.065,inner,name='Vybeh')
    if key=='Ohen':
        for s in (-1,1):
            for j in range(3):
                x=s*(4.41-.804*j)
                y=1.6+1.123*j
                h=[.936,1.462,.711][j]
                box((x,y,h/2),(.633,.623,h/2),base,(0,0,s*(19+24*j)),'Basalt')
                box((x,y,h),(.526,.523,.056),rim if j!=1 else 'FF6230',(0,0,s*(19+24*j)),'Ember')
        for s in (-1,1):
            box((.52*s,-3.56,.326),(.523,.144,.04),rim,(0,0,s*21),'Chevron')
    if key=='Voda':
        for s in (-1,1):
            for j in range(3):
                x=s*(4.196-.62*j); y=.41+1.576*j
                ball((x,y,.265),(.654,.979,.337),'FAFFEF' if j!=1 else rim,(0,0,s*17*j),'Surf')
            rod((4.344*s,2.13,.1),(4.492*s,2.4,1.874),.286,'FF7964','Coral')
            rod((4.401*s,2.27,.64),(5.112*s,2.18,1.27),.244,'FF7964','Coral')
            ball((4.49*s,2.4,1.88),.288,cream,name='Pearl')
        for i in range(2):
            ball((-.45+i*.89,-3.55,.309),(.607,.212,.048),rim,(0,0,-12),'Wave')
    if key=='Zeme':
        for s in (-1,1):
            for j in range(3):
                x=s*(4.31-.548*j); y=.65+j*1.488
                ball((x,y,.326),(.838,1.067,.559+j*.193),['37834C','55AC46','22765A'][j],(0,0,s*14*j),'Fern')
            for j in range(2):
                x=s*(4.66-.739*j); y=2.4+j*1.77
                rod((x,y,.09),(x,y,1.518-j*.55),.224,cream,'Stem')
                ball((x,y,1.52-j*.55),(.78,.78,.524),coral if j==0 else gold,name='Cap')
        ball((0,-3.53,.323),(.885,.234,.051),rim,(0,0,9),'Leaf')
    if key=='Vzduch':
        for s in (-1,1):
            for j in range(4):
                x=s*(4.267-j*.485); y=.393+j*1.23
                ball((x,y,.304),(.943,1.05,.648+j*.17),cream if j==2 else 'FBFFFF',name='Cloud')
            for a in (0,90):
                ball((s*4.344,2.724,2.04),(.183,.16,.693),gold,(0,a,0),'Gleam')
        for x in (-1,0,1):
            box((x*.706,-3.526+.081*abs(x),.312),(.24,.24,.046),cream,(0,0,45),'Star')
if __name__=='__main__':
    native.build(homes,'HomeKit')
