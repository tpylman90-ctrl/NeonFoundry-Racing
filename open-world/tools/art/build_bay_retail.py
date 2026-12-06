"""Original Bay & Beam retail fixtures (metres, floor pivot, customer side +Z).
blender -b -P tools/art/build_bay_retail.py -- assets/interiors/bay_retail
"""
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
from foundry_fixture_mesh import *

def book(s,x,y,z,w,d,m,h=.036):
    s.box((x,y+h*.5,z),(w,h,d),m)
    s.box((x,y+h*.5,z+.002+d*.5),(w*.89,h*.42,.008),IVORY)
    s.box((x,y+h+.002,z-.045),(w*.68,.004,d*.17),GOLD)
def pack(s,x,y,z,w,h,d,m):
    s.box((x,y+h*.5,z),(w,h,d),m)
    s.box((x,y+h*.5,z+d*.5+.002),(w*.65,h*.32,.008),IVORY)
    s.box((x-.12*w,y+h*.51,z+d*.5+.007),(w*.25,h*.076,.005),INK)
    s.box((x+.13*w,y+h*.52,z+d*.5+.007),(w*.06,h*.09,.005),OX)
    s.box((x,y+h+.003,z),(w*.155,.006,d*.99),GOLD)
def jar(s,x,y,z,r,h,body):
    s.cyl((x,z),[(y,r*.92),(y+.010,r),(y+h-.023,r),(y+h,r*.87)],body,n=10)
    s.cyl((x,z),[(y+h-.02,r*.92),(y+h+.008,r*.93),(y+h+.016,r*.82)],INK,n=10)
    s.box((x,y+h*.52,z+r-.001),(r*1.07,h*.27,.026),IVORY)
def shell(s,w,h,d,shelves):
    for x in [-w/2,w/2]:
        for z in [-d*.45,d*.45]:
            s.box((x,h*.5,z),(.068,h,.07),INK)
            s.box((x,.038,z),(.138,.076,.135),STEEL)
    for y in shelves:
        s.bevel_box((0,y,0),(w+.065,.071,d),WOOD,.018)
        s.box((0,y-.007,d*.496),(w+.058,.044,.018),INK)
        s.box((0,y+.057,-d*.46),(w,.085,.029),STEEL)
    for j in range(2):
        s.rail((-w*.46,.18+j*.58,-d*.49),(w*.46,.77+j*.58,-d*.49),.047,.026,INK)

s=Mesh()
shell(s,2.72,2.44,.68,[.156,.69,1.23,1.79,2.39])
for i,(x,m) in enumerate([(-1.0,TEAL),(-.52,OX),(.46,TEAL),(.93,WOOD)]):
    pack(s,x,.195,.066,.39,.29,.43,m)
for i,x in enumerate([-.97,-.62,-.29]):
    jar(s,x,.732,.157,.125,[.26,.29,.23][i],OX if i==1 else TEAL)
for x in [.44,1.02]:
    for i in range(2):
        pack(s,x,.735+i*.155,.01,.48,.15,.43,WOOD)
for x,m in [(-1.03,INK),(-.61,OX),(-.19,STEEL),(.23,TEAL)]:
    pack(s,x,1.268,.045,.34,.33,.41,m)
for i in range(3):
    book(s,.94,1.27+i*.054,.075,.54,.37,[OX,TEAL,WOOD][i],.051)
for x,m in [(-.91,TEAL),(-.48,ORCHID),(.10,OX),(.62,TEAL),(1.08,STEEL)]:
    s.bevel_box((x,1.98,.015),(.34,.27,.38),m,.028)
    s.box((x,1.98,.208),(.16,.064,.024),INK)
    s.box((x,1.98,.222),(.064,.024,.012),GOLD)
s.box((0,2.34,.213),(2.48,.032,.095),WARM)
s.save("Stocked_Hardware_Run")

s=Mesh()
s.bevel_box((0,.13,0),(2.18,.26,1.20),INK)
s.bevel_box((0,.48,0),(1.90,.52,1.04),WOOD,.057)
s.bevel_box((0,.812,0),(2.25,.145,1.26),IVORY)
s.box((0,.558,.526),(1.75,.13,.026),INK)
for i in range(6):
    x=(i-2.5)*.296
    mat=[INK,TEAL,OX,STEEL,WOOD,IVORY][i]
    s.rail((x,.918,-.324),(x,1.115,.388),.212,.061,mat)
    s.box((x,1.109,.405),(.123,.017,.072),IVORY if mat!=IVORY else INK)
for i in range(4):
    book(s,-.65,.90+i*.032,-.267,.42,.40,[ORCHID,OX,TEAL,WOOD][i],.030)
s.box((.61,.97,-.283),(.43,.12,.296),INK)
s.box((.61,1.037,-.283),(.37,.017,.21),GOLD)
s.save("Finish_Sample_Island")

s=Mesh()
for x in [-1.21,1.21]:
    for z in [-.30,.30]:
        s.box((x,.50,z),(.095,1.0,.095),INK)
        s.box((x,.035,z),(.155,.07,.151),STEEL)
s.bevel_box((0,.93,0),(2.65,.155,.86),WOOD,.043)
s.box((0,.962,.435),(2.51,.083,.034),OX)
s.box((-.67,.45,-.026),(1.04,.80,.67),TEAL)
s.bevel_box((.675,.255,-.033),(1.0,.098,.66),INK)
for i in range(4):
    y=.244+.154*i
    s.bevel_box((-.67,y,.34),(.968,.136,.075),INK,.023)
    s.box((-.67,y+.005,.387),(.62,.036,.044),STEEL)
for x,c in [( .37, OX),(.73,TEAL)]:
    pack(s,x,.312,-.044,.36,.19,.36,c)
# Bench vise with stepped jaws and a sliding screw handle.
s.cyl((.82,.19),[(1.01,.16),(1.065,.158),(1.074,.124)],STEEL,n=14)
s.bevel_box((.82,1.147,.185),(.21,.15,.305),INK)
for z in [.072,.233]:
    s.box((.82,1.244,z),(.225,.050,.072),STEEL)
s.rail((.70,1.134,.35),(.97,1.134,.37),.028,.026,STEEL)
# Pillar drill: wood mounting plate, column, motor housing, chuck, and feed lever.
s.bevel_box((-.72,1.038,-.05),(.39,.058,.405),INK,.028)
s.cyl((-.72,-.17),[(1.063,.052),(1.645,.052)],STEEL,n=10)
s.bevel_box((-.72,1.624,-.056),(.255,.198,.36),OX,.038)
s.bevel_box((-.72,1.33,.03),(.244,.046,.255),STEEL,.011)
s.cyl((-.72,.068),[(1.383,.022),(1.421,.035),(1.489,.051),(1.54,.059)],INK,n=10)
s.rail((-.59,1.59,-.083),(-.43,1.50,.05),.033,.032,STEEL)
s.bevel_box((-.409,1.489,.065),(.077,.068,.083),TEAL,.018)
book(s,.056,1.014,-.109,.275,.28,TEAL)
s.save("Fitted_Workbench")

s=Mesh()
for i,(x,z) in enumerate([(-.37,-.04),(-.35,-.04),(-.38,-.04),(-.37,-.04)]):
    book(s,x,i*.031,z,.45,.32,[TEAL,WOOD,OX,TEAL][i],.028)
# Receipt printer, roll, paper tail, card stand, and tray.
s.bevel_box((.31,.081,-.135),(.26,.162,.27),INK,.028)
s.box((.31,.17,-.12),(.187,.030,.122),STEEL)
s.box((.31,.189,-.05),(.135,.012,.098),IVORY)
s.rail((.31,.194,-.001),(.31,.16,.076),.131,.008,IVORY)
s.box((.31,.166,.038),(.09,.009,.013),WOOD)
s.bevel_box((.20,.021,.164),(.30,.041,.24),WOOD,.02)
s.rail((-.08,.019,.136),(-.08,.179,.114),.212,.024,TEAL)
s.box((-.08,.103,.136),(.166,.093,.019),IVORY)
s.box((-.08,.116,.147),(.115,.026,.009),OX)
s.save("Counter_Paperwork")

s=Mesh()
# Stock being unpacked, kept behind the order counter.
for x in [-.43,.43]:
    for z in [-.24,.24]:
        s.cyl((x,z),[(0,.078),(.139,.078)],INK,n=10)
        s.box((x,.145,z),(.095,.068,.098),STEEL)
s.bevel_box((0,.21,0),(1.15,.13,.68),TEAL)
for z in [-.222,.222]:
    s.rail((-.52,.23,z),(-.54,.94,z),.042,.04,INK)
s.rail((-.54,.94,-.223),(-.54,.94,.223),.052,.055,INK)
pack(s,-.11,.274,-.07,.61,.38,.42,WOOD)
pack(s,.36,.274,.065,.29,.33,.41,OX)
pack(s,-.15,.655,-.10,.40,.235,.34,TEAL)
s.box((.354,.615,.074),(.17,.014,.31),IVORY)
s.save("Dispatch_Trolley")

s=Mesh()
s.cyl((0,0),[(0,.47),(.08,.49),(.19,.46),(.25,.37)],INK,n=20)
s.cyl((0,0),[(.245,.37),(.28,.37),(.305,.33)],OX,n=20)
s.cyl((0,0),[(.301,.33),(.91,.265),(.96,.305)],WOOD,n=16)
for i in range(12):
    a=math.tau*i/12
    s.rail((.323*math.cos(a),.313,.323*math.sin(a)),(.261*math.cos(a),.921,.261*math.sin(a)),.026,.019,OX)
s.cyl((0,0),[(.95,.303),(.98,.323),(1.025,.320),(1.044,.296)],INK,n=20)
s.cyl((0,0),[(1.043,.274),(1.053,.275)],WARM,n=20)
s.bevel_box((0,1.088,0),(.235,.069,.199),STEEL,.032)
for sx in [-1,1]:
    s.rail((sx*.04,1.109,-.013),(sx*.18,1.45,.018),.06,.09,STEEL)
    s.rail((sx*.18,1.45,.018),(sx*.10,1.27,.062),.034,.061,OX)
s.bevel_box((0,1.31,.029),(.11,.26,.137),TEAL,.024)
s.save("Beam_Cup_Trophy")
