"""Hand-authored fitted props; +Z faces the customer. All dimensions in meters.
blender -b -P tools/art/build_signature_props.py -- assets/interiors/signature
"""
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
from foundry_fixture_mesh import *

# Display unit: sculpted proof-of-concept wing, inboard spar and stepped endplates.
s=Mesh()
s.cyl((0,0),[(0,.46),(.06,.5),(.17,.46)],INK)
s.bevel_box((0,.62,0),(.24,1.04,.29),TEAL)
s.bevel_box((0,1.18,0),(1.96,.145,.57),STEEL,.06)
for sign in [-1,1]:
    s.rail((0,1.19,.08),(sign*.91,1.32,-.13),.081,.091,OX)
    s.bevel_box((sign*.93,1.28,-.14),(.108,.36,.53),INK)
    s.rail((sign*.85,1.26,.20),(sign*.25,1.21,.26),.030,.038,ICE)
s.bevel_box((0,.32,.29),(.72,.18,.12),INK)
s.box((0,.34,.357),(.52,.042,.018),ICE)
s.save("Talon_Aero_Prototype")

# Dealer lounge upholstered in warm caramel stitching and powder-coated feet.
s=Mesh()
for x in [-.75,.75]:
    for z in [-.33,.33]:
        s.rail((x,.025,z),(x*.89,.22,z*.83),.076,.061,INK)
s.bevel_box((0,.31,0),(1.92,.30,.99),INK,.09)
for x in [-.43,.43]:
    s.bevel_box((x,.49,.088),(.82,.23,.79),OX,.10)
    s.bevel_box((x,.82,-.315),(.84,.56,.27),OX,.093)
    s.box((x,.524,.473),(.59,.016,.018),IVORY)
for x in [-.94,.94]:
    s.bevel_box((x,.66,.006),(.17,.35,.86),OX,.08)
s.save("Stitched_Lounge_Settee")

# Service dyno: steel wire guard, motor drum, base isolators and gauge.
s=Mesh()
s.bevel_box((0,.14,0),(1.34,.28,.96),INK)
s.box((0,.16,.48),(1.14,.06,.034),GOLD)
for x in [-.46,.46]:
    s.bevel_box((x,.42,0),(.21,.28,.63),TEAL)
s.cyl((0,0),[(.53,.31),(.60,.38),(.80,.38),(.88,.29)],STEEL,20)
for j in range(10):
    a=j*math.tau/10
    s.rail((math.cos(a)*.31,.54,math.sin(a)*.31),(math.cos(a)*.31,.85,math.sin(a)*.31),.09,.084,OX)
s.cyl((0,0),[(.878,.226),(.931,.226),(.961,.16)],INK)
s.cyl((0,0),[(.961,.134),(.978,.134)],ICE)
for x in [-.56,.56]:
    s.rail((x,.26,.36),(x,1.13,.36),.044,.052,GOLD)
    s.rail((x,1.13,.36),(x,1.13,-.4),.046,.052,GOLD)
s.rail((-.56,1.13,.36),(.56,1.13,.36),.044,.051,GOLD)
for i in range(8):
    a=-.49+i*.14
    s.rail((a,.27,.38),(a,1.13,.38),.018,.018,INK)
s.save("Flux_Bench_Dyno")

s=Mesh()
s.bevel_box((0,.19,-.10),(.82,.39,.68),INK)
for x in [-.19,.19]:
    s.cyl((x,-.13),[(.39,.17),(.85,.17),(.91,.13)],TEAL)
    s.cyl((x,-.13),[(.91,.047),(.99,.047)],STEEL,12)
    s.box((x,.64,.046),(.22,.15,.012),IVORY)
s.bevel_box((0,.59,.20),(.67,.30,.20),STEEL)
for x,m in [(-.21,ICE),(.20,WARM)]:
    s.cyl((x,.195),[(.76,.063),(.83,.063)],m,10)
s.rail((.34,.46,-.20),(.49,.58,.02),.067,.067,INK)
s.rail((.49,.58,.02),(.40,.55,.30),.067,.067,INK)
s.rail((.40,.55,.30),(.07,.36,.38),.067,.067,INK)
s.save("Prism_Mixing_Pump")

# Full-size sample molds, metallic tint and visible support ribs.
s=Mesh()
s.bevel_box((0,.08,0),(1.52,.16,.75),INK)
for x in [-.52,.52]:
    s.rail((x,.14,-.18),(x,1.34,-.28),.083,.09,STEEL)
for x,mat in [(-.45,ORCHID),(0,TEAL),(.45,OX)]:
    poly=[(-.18,-.16),(.145,-.18),(.20,-.055),(.14,.13),(-.10,.18),(-.19,.07)]
    s.skin(poly,[(.27,.82,.78,x,.04),(.40,1.,1.,x,.09),(.93,1.,1.26,x,.014),(1.25,.81,.83,x,-.09),(1.36,.56,.73,x,-.16)],mat)
    s.box((x,.21,.37),(.22,.05,.023),IVORY)
s.save("Prism_Painted_Door_Molds")

# Furniture sample, not a generic display shelf: oak bead, fabric cord, opal louvre.
s=Mesh()
s.cyl((0,0),[(0,.29),(.035,.32),(.092,.29)],INK)
s.rail((0,.09,0),(0,1.68,0),.053,.051,WOOD)
s.rail((0,1.68,0),(.30,1.68,0),.053,.051,WOOD)
s.cyl((.30,0),[(1.38,.28),(1.42,.29),(1.58,.266),(1.69,.093)],WOOD,18)
s.cyl((.30,0),[(1.372,.222),(1.39,.242)],WARM,18)
for j in range(12):
    a=j*math.tau/12
    s.rail((.30+math.cos(a)*.282,1.43,math.sin(a)*.282),(.30+math.cos(a)*.265,1.59,math.sin(a)*.265),.017,.017,IVORY)
s.save("Bay_Opal_Task_Lamp")

s=Mesh()
s.bevel_box((0,.10,0),(1.08,.20,.71),INK)
for x in [-.44,.44]:
    s.rail((x,.18,-.26),(x,.87,-.26),.09,.081,OX)
for j in range(3):
    y=.27+j*.23
    s.bevel_box((0,y,0),(.98,.195,.60),WOOD,.041)
    s.box((0,y+.023,.328),(.65,.051,.047),INK)
s.bevel_box((0,.876,0),(1.14,.14,.77),IVORY,.057)
for j in range(4):
    s.box((-.34+j*.19,.962,-.08),(.125,.046,.29),[TEAL,OX,INK,WOOD][j])
s.save("Bay_Material_Drawers")
