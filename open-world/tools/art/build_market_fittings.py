"""Blender-built retail fittings; meters, floor origin, customer side +Z.
blender -b -P tools/art/build_market_fittings.py -- assets/interiors/fitted_market
"""
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
from foundry_fixture_mesh import *

def shelf(s,w,h,d,levels,board=WOOD):
    for x in [-w/2,w/2]:
        for z in [-d*.4,d*.4]:
            s.box((x,h*.50,z),(.077,h,.080),INK)
            s.box((x,.032,z),(.128,.065,.138),STEEL)
    for y in levels:
        s.bevel_box((0,y,0),(w+.09,.062,d),board,.018)
        s.box((0,y+.021,d*.507),(w+.064,.025,.020),STEEL)

def tube(s,x,y,z,r,h,color,segments=14):
    s.cyl((x,z),[(y,r*.91),(y+.035,r),(y+h-.035,r),(y+h,r*.88)],color,segments)

def crate(s,x,y,z,w,h,d,mat):
    s.bevel_box((x,y+h*.50,z),(w,h,d),mat,.025)
    s.box((x,y+h*.61,z+d*.508),(w*.65,h*.10,.012),IVORY)
    s.box((x,y+h*.47,z+d*.512),(w*.31,h*.11,.016),INK)

def disc(s,x,y,z,r,mat):
    s.cyl((x,z),[(y,r*.90),(y+.030,r),(y+.11,r),(y+.129,r*.88)],mat,16)
    s.cyl((x,z),[(y+.13,r*.47),(y+.165,r*.47),(y+.184,r*.4)],INK,16)
    s.cyl((x,z),[(y+.181,r*.25),(y+.202,r*.25)],ICE,12)

s=Mesh()
s.bevel_box((0,.08,0),(2.54,.16,.94),INK)
s.bevel_box((0,.48,0),(2.35,.65,.83),TEAL,.095)
s.bevel_box((0,.870,0),(2.57,.155,.96),STEEL,.051)
s.box((0,.57,.431),(2.12,.142,.03),INK)
for i,mat in enumerate([IVORY,OX,TEAL]):
    x=(i-1)*.76
    disc(s,x,.946,-.075,.291,mat)
    s.bevel_box((x,.968,.273),(.33,.041,.20),INK,.011)
    s.box((x,.993,.283),(.242,.010,.112),IVORY)
    s.box((x,.999,.303),(.162,.004,.023),mat)
for x in [-1.10,1.10]:
    s.box((x,.567,.454),(.12,.055,.021),WARM)
s.save("Talon_Hover_Module_Display")

s=Mesh()
s.cyl((0,0),[(0,.33),(.056,.35),(.112,.30)],INK,18)
s.rail((0,.11,0),(0,1.04,-.061),.072,.065,STEEL)
s.rail((0,1.04,-.06),(0,1.35,-.21),.098,.078,INK)
s.rail((0,1.07,-.065),(0,1.35,-.21),.75,.108,INK)
s.rail((0,1.075,.003),(0,1.33,-.131),.675,.019,TEAL)
for i in range(4):
    s.box((-.165,1.125+i*.034,-.024-i*.017),(.25-i*.044,.010,.025),ICE)
s.bevel_box((.16,.991,.048),(.172,.033,.17),STEEL)
s.save("Talon_Handover_Tablet")

s=Mesh()
s.bevel_box((0,.073,0),(1.65,.145,.86),INK)
for x in [-.65,.65]:
    s.rail((x,.14,-.27),(x,.79,-.22),.067,.056,STEEL)
s.bevel_box((0,.809,0),(1.72,.112,.90),WOOD,.035)
for i in range(4):
    s.box((-.48+i*.21,.885,-.104),(.17,.041,.44),[IVORY,TEAL,OX,STEEL][i])
    s.box((-.48+i*.21,.912,.06),(.093,.012,.072),IVORY)
for i in range(3):
    s.box((.488,.894+i*.022,.125),(.35,.022,.29),[TEAL,IVORY,OX][i])
s.save("Talon_Trim_Desk")

s=Mesh()
shelf(s,2.72,2.46,.81,[.14,.74,1.33,1.93],STEEL)
for i in range(3):
    crate(s,(i-1)*.83,.174,0,.66,.37,.60,[TEAL,OX,INK][i])
for i in range(3):
    disc(s,(i-1)*.74,.779,.033,.259,[STEEL,OX,STEEL][i])
for i in range(3):
    x=(i-1)*.82
    tube(s,x,1.37,-.035,.198,.27,INK)
    tube(s,x,1.56,-.035,.141,.15,OX)
    for z in [-.196,.124]:
        s.box((x,1.493,z),(.22,.049,.085),STEEL)
for i in range(5):
    crate(s,(i-2)*.52,1.962,.026,.37,.25,.53,[OX,TEAL,INK,STEEL,OX][i])
s.save("Forge_Spare_Drive_Rack")

s=Mesh()
s.bevel_box((0,.12,0),(1.20,.24,.85),INK)
for j,m in enumerate([OX,TEAL]):
    x=(j-.5)*.47
    tube(s,x,.241,-.052,.222,.96,m)
    tube(s,x,1.18,-.052,.112,.11,STEEL,12)
    s.box((x,.834,.163),(.236,.13,.020),IVORY)
    s.rail((x,1.26,-.05),(x,1.30,.18),.055,.045,STEEL)
s.box((0,.95,.213),(.97,.089,.095),INK)
for x in [-.54,.54]:
    s.rail((x,.18,-.326),(x,1.28,-.326),.069,.083,INK)
s.rail((-.54,1.29,-.326),(.54,1.29,-.326),.064,.073,GOLD)
s.save("Forge_Pressure_Trolley")

s=Mesh()
s.bevel_box((0,.097,0),(1.3,.194,.88),INK)
s.bevel_box((0,.62,-.06),(1.19,.89,.75),TEAL,.057)
for i in range(9):
    s.box((-.4+i*.10,.35,.325),(.053,.258,.027),INK)
s.rail((0,.96,.281),(0,1.33,.084),1.04,.096,INK)
for i in range(5):
    y=1.068+i*.051
    s.box((-.18,y,.269-i*.026),(.60-.06*i,.019,.024),ICE)
for x,c in [( .33,GOLD),(.44,OX)]:
    tube(s,x,1.07,.247,.041,.075,c,10)
s.save("Forge_Test_Terminal")

s=Mesh()
shelf(s,2.44,2.28,.64,[.168,.73,1.29,1.90],TEAL)
for j,y in enumerate([.204,.768,1.326,1.933]):
    for i in range(3):
        x=(i-1)*.71
        m=[IVORY,ORCHID,OX,TEAL,STEEL,GOLD][(i+j)%6]
        tube(s,x,y,.066,.152,.245 if j!=3 else .216,m,10)
        s.cyl((x,.066),[(y+.208,.143),(y+.278,.143)],INK,10)
        s.box((x,y+.112,.212),(.156,.102,.020),IVORY)
        s.box((x,y+.096,.227),(.102,.022,.012),m)
s.save("Prism_Tint_Can_Library")

s=Mesh()
s.bevel_box((0,.134,0),(1.97,.27,.84),TEAL)
s.bevel_box((0,.357,0),(1.88,.21,.77),INK)
for x,m in [(-.59,TEAL),(0,IVORY),(.59,ORCHID)]:
    pol=[(-.23,-.14),(.16,-.17),(.245,-.062),(.16,.208),(-.10,.22),(-.245,.06)]
    s.skin(pol,[(.49,.78,.85,x,.10),(.69,1,1,x,.093),(1.08,1,1,x,.027),(1.24,.82,.9,x,-.07),(1.32,.61,.62,x,-.114)],m)
    s.box((x,.33,.4),(.32,.071,.022),IVORY)
for i in range(3):
    s.box((-.59+i*.59,.466,.31),(.37,.041,.078),ICE)
s.save("Prism_Test_Coupon_Stand")

s=Mesh()
s.bevel_box((0,.15,0),(1.39,.30,.84),INK)
s.bevel_box((0,.983,0),(1.50,.13,.92),STEEL,.037)
for x in [-.58,.58]:
    s.rail((x,.28,-.268),(x,.928,-.268),.091,.086,TEAL)
    s.rail((x,.28,.268),(x,.928,.268),.091,.086,TEAL)
for i in range(4):
    x=(i-1.5)*.28
    tube(s,x,1.05,-.13,.094,.225,[OX,IVORY,TEAL,ORCHID][i],10)
    s.box((x,1.14,-.037),(.117,.062,.018),IVORY)
s.bevel_box((.28,1.114,.211),(.46,.131,.26),INK)
s.box((.28,1.192,.211),(.297,.026,.178),ICE)
s.cyl((-.38,.187),[(1.05,.106),(1.08,.12),(1.15,.10)],STEEL,12)
s.save("Prism_Batch_Weigh_Bench")
