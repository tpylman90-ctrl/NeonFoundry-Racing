"""Original Foundry shop fixture collection, Z forward Godot.
blender -b -P tools/art/build_shop_fixtures.py -- assets/interiors/library
"""
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
from foundry_fixture_mesh import *

s=Mesh()
s.bevel_box((0,.08,0),(3.04,.16,.89),INK)
s.bevel_box((0,.54,0),(2.97,.85,.84),TEAL,.055)
s.bevel_box((0,1.009,0),(3.16,.145,.97),WOOD,.072)
s.bevel_box((0,1.095,0),(3.10,.035,.93),IVORY,.038)
s.box((0,.74,.423),(2.73,.19,.065),VOID)
for k in range(20):
    s.box((-1.22+k*.128,.464,.45),(.058,.43,.039),STEEL)
s.box((0,.87,.457),(2.69,.048,.061),ICE)
for x in [-1.32,1.32]:
    s.box((x,.53,.448),(.074,.59,.052),OX)
s.save("Service_Counter")

s=Mesh()
s.bevel_box((0,.059,0),(.39,.118,.35),INK)
s.bevel_box((0,.19,-.018),(.087,.30,.11),STEEL)
s.rail((0,.260,-.091),(0,.452,-.168),.14,.14,INK)
s.bevel_box((0,.49,-.112),(.61,.386,.088),TEAL)
s.bevel_box((0,.49,-.062),(.553,.32,.033),VOID)
for j in range(5):
    s.box((-.166+j*.039,.527-j*.045,-.039),(.225-j*.027,.021,.012),ICE)
s.bevel_box((0,.12,.222),(.473,.07,.24),INK)
for j in range(9):
    for k in range(3):
        s.box((-.183+j*.046,.164,.157+k*.054),(.034,.015,.032),STEEL)
s.save("Counter_Console")

s=Mesh()
s.cyl((0,0),[(.0,1.85),(.075,1.92),(.15,1.92),(.19,1.85)],INK,n=30,ell=1.07)
s.cyl((0,0),[(.186,1.855),(.221,1.855),(.226,1.80)],ICE,n=30,ell=1.07)
s.cyl((0,0),[(.22,1.82),(.315,1.87),(.36,1.81)],STEEL,n=30,ell=1.07)
s.cyl((0,0),[(.35,1.79),(.379,1.79)],TEAL,n=30,ell=1.07)
for j in range(10):
    ang=j*math.tau/10
    s.rail((math.cos(ang)*1.56,.382,math.sin(ang)*1.65),(math.cos(ang)*1.71,.382,math.sin(ang)*1.82),.070,.014,IVORY)
s.save("Showroom_Plinth")

s=Mesh()
for x in [-.83,.83]:
    s.bevel_box((x,.115,0),(.48,.23,3.72),INK)
    s.bevel_box((x,.60,0),(.37,.15,3.58),STEEL)
    s.box((x,.688,0),(.28,.035,3.51),VOID)
    for z in [-1.48,1.48]:
        s.rail((x,.13,-z),(x,.55,z),.17,.13,OX)
        s.box((x,.662,z),(.33,.02,.20),GOLD)
    s.rail((x,.09,2.38),(x,.64,1.73),.39,.091,STEEL)
    for z in [-1.29,-.79,-.3,.22,.74,1.24]:
        s.box((x,.715,z),(.28,.027,.092),IVORY)
s.bevel_box((0,.23,.12),(1.37,.26,1.2),TEAL)
s.bevel_box((1.25,.71,-1.55),(.26,1.30,.32),INK)
s.box((1.25,1.27,-1.38),(.13,.16,.063),GOLD)
s.save("Twin_Rail_Lift")

s=Mesh()
s.bevel_box((0,.54,0),(1.19,.81,.63),OX)
s.bevel_box((0,.998,0),(1.28,.096,.72),INK)
for z in [-.265,.265]:
    for x in [-.43,.43]:
        s.cyl((x,z),[(.0,.091),(.19,.091)],INK,n=10)
for j in range(5):
    y=.225+j*.136
    s.bevel_box((0,y,.327),(1.05,.119,.065),TEAL,.016)
    s.box((0,y,.368),(.71,.042,.063),STEEL)
s.rail((-.63,.91,-.24),(-.63,.91,.24),.095,.111,STEEL)
for i in range(4):
    s.bevel_box((-.3+i*.18,1.063,-.083),(.09,.035,.37),STEEL,.013)
s.save("Mechanic_Cart")

s=Mesh()
s.bevel_box((0,1.31,-.04),(3.51,2.29,.20),INK)
s.bevel_box((0,.15,0),(3.69,.229,.57),TEAL)
for k,m in enumerate([TEAL,IVORY,ORCHID,OX,GOLD,STEEL]):
    x=(k-2.5)*.546
    s.bevel_box((x,1.56,.135),(.456,1.42,.143),m,.078)
    s.box((x,.677,.103),(.286,.105,.109),IVORY)
    s.box((x,2.351,.164),(.36,.053,.093),ICE)
s.save("Finish_Library")

s=Mesh()
for x in [-1.21,1.21]:
 for z in [-.32,.32]:
    s.bevel_box((x,1.08,z),(.137,2.16,.142),INK,.016)
for j in range(4):
 y=.17+j*.601
 s.bevel_box((0,y,0),(2.5,.098,.72),WOOD)
 for i,m in enumerate([OX,TEAL,IVORY]):
    x=(i-1)*.740
    s.bevel_box((x,y+.259,0),(.61,.403,.455),m,.077)
    s.box((x,y+.296,.235),(.268,.087,.049),INK)
 s.box((0,y+.08,.379),(2.39,.032,.035),WARM)
s.rail((-1.18,1.83,-.29),(1.18,.195,-.29),.101,.069,STEEL)
s.save("Display_Shelf")

s=Mesh()
for x in [-.72,.72]:
    s.rail((x,.06,.31),(x,.45,.20),.106,.077,STEEL)
    s.rail((x,.06,-.36),(x,.68,-.33),.106,.077,STEEL)
s.bevel_box((0,.48,0),(1.85,.203,.73),WOOD,.083)
s.bevel_box((0,.78,-.287),(1.83,.42,.197),TEAL,.081)
for x in [-.925,.925]:
    s.bevel_box((x,.64,-.013),(.119,.187,.57),STEEL)
s.save("Transit_Bench")

s=Mesh()
s.cyl((0,0),[(.0,.32),(.08,.34),(.63,.428),(.664,.405)],TEAL,n=16)
s.cyl((0,0),[(.63,.432),(.679,.432),(.701,.389)],STEEL,n=16)
s.cyl((0,0),[(.67,.386),(.678,.386)],VOID,n=16)
for k in range(9):
    a=k*math.tau/9
    x=math.cos(a);z=math.sin(a);h=1.08+(.063*(k%4))
    s.rail((0,.69,0),(x*.35,h,z*.35),.036,.044,WOOD)
    s.add([(x*.12,.82,z*.12),(x*.38-z*.128,h-.043,z*.38+x*.128),
           (x*.52,h+.19,z*.52),(x*.36+z*.128,h-.03,z*.36-x*.128)],[(0,1,2),(0,2,3),(2,1,0),(3,2,0)],LEAF)
s.save("Atrium_Planter")
