"""Original Blender mesh library. Usage: blender -b --python ... -- <output directory>."""
import json, math, sys
from pathlib import Path
import bpy, bmesh
from mathutils import Vector
sys.path.insert(0,str(Path(__file__).parent))
from foundry_fixture_mesh import Mesh
D=Path(sys.argv[sys.argv.index("--")+1]); D.mkdir(exist_ok=True,parents=True)
districts=["Foundry","Meridian","Exchange","Canal","Skyline"]
families=["Portal","Storefront","Shelter","Mast","Blade","Utility","Bench","Planter","Guard","Kiosk","Vent","Bin"]
# Graphite, secondary, trim, simulated lamp. Silicon, stone, painted metal and plastics.
P=[("293035","805445","dc8d4b","ffd293"), ("263733","72846e","9cb67d","eff0b1"),
   ("282039","534062","b768ac","ffc2e9"), ("20373e","3a6971","51b9c5","a7fff0"),
   ("273440","55667d","89a9d1","bfddff")]
def rgb(s):
    def g(x):return x/12.92 if x<.04045 else ((x+.055)/1.055)**2.4
    return tuple(g(int(s[i:i+2],16)/255) for i in (0,2,4))+(1.,)
mats=[]
for title in ["NF_Solid","NF_Emitter"]:
    m=bpy.data.materials.new(title); m.use_nodes=True
    node=m.node_tree.nodes.new("ShaderNodeVertexColor"); node.layer_name="NF_Color"
    m.node_tree.links.new(node.outputs["Color"],m.node_tree.nodes.get("Principled BSDF").inputs["Base Color"])
    mats.append(m)

def model(f,d):
    m=Mesh(); dark,mid,tint,lamp=P[d]; black="111b25"; steel="8999a5"
    b=m.box; cham=m.bevel_box; bar=m.rail
    def L(at,dim,c=lamp): b(at,dim,(c,1))
    def B(at,dim,c=mid): b(at,dim,(c,0))
    def C(at,dim,c=mid,e=.06): cham(at,dim,(c,0),e)
    def A(p,q,w,c=tint,t=None): bar(p,q,w,w if t is None else t,(c,0))
    def Y(p,rings,c=mid,n=12): m.cyl(p,rings,(c,0),n)
    if f=="Portal":
        w=[10.4,9.1,10.8,10.0,11.4][d]; h=[7.3,6.9,8.6,7.75,9.16][d]
        for side in (-1,1):
            C((side*w*.48,.22,0),(1.22,.44,2.2),dark)
            C((side*w*.48,h*.47,0),(.72,h*.91,1.38),mid)
            A((side*w*.48,1.15,.77),(side*w*.40,h-.7,.7),.13,tint)
            L((side*w*.48,h*.45,.72),(.055,h*.66,.05))
            if d in [0,3]:
                for k in range(5): A((side*w*.44,k+.95,.76),(side*w*.38,k+1.72,.76),.12,steel)
        C((0,h-.32,0),(w+.95,1.23,1.50),dark)
        B((0,h-.32,.74),(w*.86,.87,.11),mid)
        L((0,h+.29,.75),(w*.95,.085,.07))
        L((0,h-.94,.75),(w*.91,.055,.08),tint)
        for k in range(2+d):
            off=(k-(1+d)*.5)*w/(2+d)
            B((off,h+.54,0),(.29,.43,.48),mid)
    elif f=="Storefront":
        w=9.+d*.53; h=5.07+d*.28
        C((0,h*.49,-.24),(w,h,.52),dark)
        for side in (-1,1):
            C((side*w*.45,h*.48,.19),(.53,h*.93,.55),mid)
            L((side*w*.45,h*.54,.48),(.095,h*.73,.051))
        panes=3+(d%3)
        for i in range(panes):
            x=(i-(panes-1)*.5)*w*.81/panes
            B((x,1.96,.044),(w*.76/panes,3.18,.16),black)
            L((x,2.02,.143),(w*.59/panes,2.87,.038),dark if d==0 else mid)
            for k in range(2+(d%2)):
                B((x,.62+k*.67,.19),(w*.56/panes,.047,.24),tint)
            if d==0 or d==3:
                for j in range(9): B((x,.6+j*.29,.20),(w*.65/panes,.11,.09),mid)
        C((0,h*.82,.89),(w+.26,.34,2.08),mid)
        L((0,h*.82,1.93),(w-.16,.064,.04),lamp)
        B((0,h-.25,.18),(w*.84,.53,.41),tint)
    elif f=="Shelter":
        w=3.2+.34*d; h=2.74+.045*d
        for x in [-w*.45,w*.45]:
            for z in [-.75,.78]: A((x,0,z),(x*.92,h,z+.11),.19,dark)
        C((0,h,0),(w+.48,.25,2.19),mid)
        L((0,h+.12,1.11),(w+.26,.059,.08))
        for i in range(3+d):
            B(((i-(2+d)*.5)*(w-.6)/(3+d),1.53,-.78),(.48,1.29,.064),tint)
        C((0,.49,-.32),(w*.71,.14,.57),steel)
        for x in [-w*.24,w*.24]:B((x,.25,-.34),(.17,.5,.37),dark)
    elif f=="Mast":
        h=4.6+.48*d
        C((0,.15,0),(.66,.30,.57),dark)
        A((0,.28,0),(.12,h-.21,0),.18,mid)
        A((.1,h-.24,0),(1.11,h+.20,.17),.18,tint)
        for j in range(1+d%3):
            x=1.05-j*.51
            C((x,h+.18,.17),(.72,.19,.45),dark)
            L((x,h+.072,.17),(.58,.059,.34))
        L((.028,.78,.09),(.058,1.08,.08),tint)
    elif f=="Blade":
        h=3.5+.62*d
        C((0,.17,0),(.96,.34,.58),dark)
        C((0,h/2,0),(.48+d*.07,h,.36),mid)
        for y in ([.45,1.2,1.96] if d in [0,3] else [.55,1.48,2.44,3.10]):
            L((.04,y,.197),(.33,.28,.05),tint)
            L((.04,y,-.197),(.33,.28,.05),tint)
        L((0,h-.27,0),(.58,.41,.45))
    elif f=="Utility":
        w=1.14+.2*d; h=1.20+.17*d
        C((0,.11,0),(w+.16,.21,.92),dark)
        C((0,h*.52,0),(w,h,.78),mid)
        for i in range(4+d):
            y=.31+i*.13
            B((-.19,y,.405),(w*.46,.05,.038),dark)
        B((w*.29,h*.66,.402),(.22,.21,.04),tint)
        L((w*.29,h*.66,.435),(.11,.046,.028))
        for x in [-w*.46,w*.46]:Y((x,-.25),[(h*.7,.067),(h+.23,.067)],steel,8)
    elif f=="Bench":
        w=1.55+d*.21
        for side in [-1,1]:
            A((side*w*.40,0,.24),(side*w*.40,.48,.16),.13,dark)
            A((side*w*.40,0,-.28),(side*w*.40,.99,-.28),.10,dark)
        for i in range(4+d%2): C((0,.48,-.20+i*.116),(w,.073,.091),mid)
        for j in range(3+d%2): B((0,.63+j*.111,-.287),(w,.065,.068),tint)
        if d in [1,4]: L((0,.41,.286),(w*.74,.033,.05),tint)
    elif f=="Planter":
        w=1.21+.19*d
        C((0,.29,0),(w,.58,.73),mid,.12)
        C((0,.57,0),(w+.05,.15,.79),tint,.095)
        B((0,.66,0),(w*.83,.055,.63),black)
        for k in range(3+d%3):
            x=((k-(2+d%3)*.5)*w*.76/(3+d%3))
            for j in range(4):
                a=j*1.57+k*.47
                A((x,.66,0),(x+.13*math.cos(a),.94+.16*j,.23*math.sin(a)),.055,"577457")
    elif f=="Guard":
        w=1.65+.38*d
        for side in (-1,1):
            C((side*w*.41,.11,0),(.46,.22,.46),dark)
            C((side*w*.41,.55,0),(.18,1.04,.21),mid)
            L((side*w*.41,.92,.113),(.17,.095,.04),tint)
        for j in range(1+d%3):
            C((0,.39+j*.23,.071),(w,.17,.22),tint)
            for i in range(3): B(((i-1)*w*.28,.39+j*.23,.19),(.29,.11,.027),dark)
    elif f=="Kiosk":
        w=1.64+.19*d; h=2.13+.17*d
        C((0,h*.48,0),(w,h,.97),mid)
        C((0,h+.09,.08),(w+.29,.28,1.31),dark)
        L((0,h+.11,.75),(w*.81,.085,.035))
        C((0,1.29,.494),(w*.77,.82,.11),black)
        L((0,1.42,.562),(w*.66,.46,.024),tint)
        for j in range(3+d%3):
            B(((j-(2+d%3)*.5)*.17,.97,.567),(.13,.065,.076),steel)
        C((0,.79,.69),(w*.86,.086,.35),dark)
    elif f=="Vent":
        w=.8+.23*d
        C((0,.38,0),(w,.76,.79),dark)
        for i in range(5+d): A((-w*.43,.21+i*.047,.405),(w*.43,.21+i*.047,.405),.031,steel,.055)
        for i in range(1+d%3):
            Y((((i-(d%3)*.5)*.22),0),[(.7,.09),(1.07+.07*i,.085),(1.07+.07*i,.13),(1.14+.07*i,.13)],mid)
    else:
        rad=.27+.035*d; h=.85+.14*(d%3)
        Y((0,0),[(0,rad*.87),(.10,rad),(.17,rad*.86),(h,rad),(h+.06,rad*1.03)],mid)
        Y((0,0),[(h+.06,rad),(h+.16,rad*.90),(h+.19,rad*.79)],dark)
        B((0,h*.70,rad*.96),(rad*1.16,.17,.034),tint)
        for j in range(3+d%2): B(((j-1)*.16,h*.58,rad*.96),(.043,.09,.036),steel)
    return m

def bake(m,name):
    me=bpy.data.meshes.new(name); me.from_pydata(m.v,[],m.f); me.update()
    for mat in mats: me.materials.append(mat)
    for p,(_,channel) in zip(me.polygons,m.i): p.material_index=channel
    col=me.color_attributes.new(name="NF_Color",type="FLOAT_COLOR",domain="CORNER")
    for face,(c,_) in zip(me.polygons,m.i):
        for loop in face.loop_indices: col.data[loop].color=rgb(c)
    bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(me); bm.free()
    me.calc_loop_triangles()
    o=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(o)
    assert len(me.loop_triangles)<1700
    return o,len(me.loop_triangles)

entries=[]
for d, district in enumerate(districts):
    for f in families:
        name=district+"_"+f
        o,n=bake(model(f,d),name)
        entries.append({"name":name,"district":district,"family":f,"triangles":n,"origin":"Original Neon Foundry mesh", "meter_units":True})
for district in districts:
    for ob in bpy.context.scene.objects:
        ob.select_set(ob.name.startswith(district + "_"))
    bpy.ops.export_scene.gltf(filepath=str(D/(district+"_Kit.glb")),export_format="GLB",use_selection=True,export_vertex_color="ACTIVE")
(D/"asset-index.json").write_text(json.dumps(entries,indent=2)+"\n")
for i,o in enumerate(bpy.context.scene.objects):
    group=bpy.data.collections.new(o.name)
    bpy.context.scene.collection.children.link(group)
    for c in list(o.users_collection): c.objects.unlink(o)
    group.objects.link(o)
    x=(i%12)*13.; y=(i//12)*17.
    o.location=(x,y,0)
    group.instance_offset=(x,y,0)
    group.asset_mark(); group.asset_data.tags.new("Afterdark"); group.asset_data.description="Original Neon Foundry modular road-scene asset, at meter scale."
bpy.ops.wm.save_as_mainfile(filepath=str(D/"Afterdark_City_Kit.blend"),compress=True)
print("AFTERDARK KIT",len(entries),sum(e["triangles"] for e in entries))
