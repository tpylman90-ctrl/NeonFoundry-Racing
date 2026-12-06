"""Generate the original Ion Service Court and Exchange street tram set.
blender -b -P tools/art/build_dusk_props.py -- assets/city/dusk
"""
import sys, math
from pathlib import Path
import bpy, bmesh
from mathutils import Vector

out=Path(sys.argv[sys.argv.index("--")+1]);out.mkdir(exist_ok=True,parents=True)
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
v,f,slots=[],[],[]
PALS=[
 ("Brushed marine aluminum","#8597a4",.67,.32,0),
 ("Ceramic pearl","#d3cfb9",.43,.31,0),
 ("Tar composite","#252f39",.14,.66,0),
 ("Deep cobalt glazing","#163947",.42,.23,0),
 ("Copper ceramic enamel","#b96142",.46,.36,0),
 ("Amber task lighting","#ffd29a",.07,.33,2.52),
 ("Ion cyan","#7feff6",.07,.29,2.20),
 ("Warning coral","#e2706a",.14,.47,.35),
 ("Poured stone","#807b71",.04,.86,0),
 ("Foundry teal","#497b81",.35,.36,0),
]
ALLOY,PEARL,DARK,GLASS,COPPER,AMBER,CYAN,CORAL,STONE,TEAL=range(len(PALS))
V=Vector

def xyz(x):return (x[0],-x[2],x[1])
def add(points,faces,m):
    z=len(v);v.extend(xyz(p) for p in points);f.extend(tuple(z+i for i in a) for a in faces);slots.extend([m]*len(faces))
def box(p,d,m,axes=None):
    a,b,c=[q*.5 for q in d]
    vv=[(-a,-b,-c),(a,-b,-c),(a,b,-c),(-a,b,-c),(-a,-b,c),(a,-b,c),(a,b,c),(-a,b,c)]
    if axes:
        t=V(p); i,j,k=axes; points=[t+i*x+j*y+k*z for x,y,z in vv]
    else:points=[(p[0]+x,p[1]+y,p[2]+z) for x,y,z in vv]
    add(points,[(0,3,2,1),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7),(4,5,6,7)],m)
def rail(a,b,w,d,m):
    a,b=V(a),V(b);z=(b-a).normalized()
    u=V((1,0,0)) if abs(z.y)>.95 else V((0,1,0));x=u.cross(z).normalized();y=z.cross(x)
    box((a+b)/2,(w,d,(b-a).length),m,(x,y,z))
def hull(cx,sections,m):
    vv=[]
    for z,w,lo,hi in sections:
        d=hi-lo
        vv.extend([(cx-w*.66,lo,z),(cx+w*.66,lo,z),(cx+w,lo+d*.25,z),(cx+w*.96,lo+d*.75,z),
                   (cx+w*.57,hi,z),(cx-w*.57,hi,z),(cx-w*.96,lo+d*.75,z),(cx-w,lo+d*.25,z)])
    n=len(sections)
    faces=[tuple(range(7,-1,-1))]+[(i*8+k,i*8+(k+1)%8,(i+1)*8+(k+1)%8,(i+1)*8+k) for i in range(n-1) for k in range(8)]
    faces.append(tuple(range(len(vv)-8,len(vv))))
    add(vv,faces,m)
def tube(points,r,m,n=9):
    t=list(map(V,points)); vv=[]
    for k,p in enumerate(t):
        axis=(t[min(k+1,len(t)-1)]-t[max(k-1,0)]).normalized()
        ref=V((0,1,0)) if abs(axis.y)<.95 else V((0,0,1));x=ref.cross(axis).normalized(); y=axis.cross(x)
        for i in range(n):
            a=i*math.tau/n;vv.append(p+(math.cos(a)*x+math.sin(a)*y)*r)
    ff=[(k*n+i,k*n+(i+1)%n,(k+1)*n+(i+1)%n,(k+1)*n+i) for k in range(len(t)-1) for i in range(n)]
    add(vv,ff,m)
def sign(text,p,size,mat,yaw):
    cv=bpy.data.curves.new(text,'FONT');cv.body=text;cv.align_x="CENTER";cv.align_y="CENTER";cv.size=size;cv.resolution_u=3
    o=bpy.data.objects.new(text,cv);bpy.context.collection.objects.link(o);o.location=xyz(p);o.rotation_euler=(math.pi/2,0,yaw)
    bpy.context.view_layer.update();d=o.evaluated_get(bpy.context.evaluated_depsgraph_get());me=d.to_mesh(); i=len(v)
    v.extend(o.matrix_world@a.co for a in me.vertices);f.extend(tuple(i+j for j in p.vertices) for p in me.polygons);slots.extend([mat]*len(me.polygons))
    d.to_mesh_clear();bpy.data.objects.remove(o,do_unlink=True)

# Ion service court, deliberately a foreground asset with an exposed underside.
hull(24.6,[(126.8,5.9,5.96,6.31),(129.8,8.5,5.68,6.48),(143.4,8.9,5.75,6.40),
           (150.8,7.8,6.02,6.68),(153.9,6.5,6.11,6.48)],PEARL)
hull(24.6,[(127.4,6.0,5.77,6.00),(130.7,8.46,5.53,5.80),(145.0,8.6,5.61,5.90),(153.4,6.27,5.96,6.16)],DARK)
box((24.8,.096,140.2),(17.8,.26,25.1),STONE)
box((16.2,.20,141.4),(.22,.10,23.3),AMBER)
for x,z in [(18.5,131.7),(29.2,131.7),(18.5,148.0),(31.2,148.0)]:
    rail((x,.26,z),(x,5.71,z),.61,.50,ALLOY)
    rail((x,4.85,z),(x+1.06,5.73,z+1.06),.31,.30,ALLOY)
    box((x,.66,z),(.95,.89,.89),DARK)
    box((x,2.18,z-.26),(.14,1.05,.047),AMBER)
for z in [130.1,133.2,136.3,139.4,142.5,145.6,148.7,151.8]:
    box((24.5,5.61,z),(15.,.21,.27),ALLOY)
    for x in (19.9,24.7,29.5):
        box((x,5.45,z),(1.52,.10,.34),AMBER)
rail((16.45,5.90,131.5),(16.11,5.98,146.7),.16,.16,AMBER)
box((23.65,6.34,127.56),(9.64,1.03,.64),COPPER)
sign("I O N   /   S E R V I C E",(23.65,6.46,127.21),.52,PEARL,math.pi)
sign("FOUNDRY REFUEL", (23.65,6.095,127.21),.24,AMBER,math.pi)
for idx,z in enumerate([136.0,144.1]):
    hull(22.3,[(z-1.36,.56,.226,.45),(z-.98,1.05,.238,3.03),(z+.91,1.05,.238,3.03),
        (z+1.36,.56,.226,.45)],TEAL)
    box((21.22,2.10,z),(.12,1.26,1.65),DARK)
    box((21.132,2.29,z-.05),(.042,.51,1.17),GLASS)
    for n in range(5):
        box((21.104,2.21+n*.093,z-.36+n*.09),(.020,.034,.55-n*.061),CYAN)
    for n in range(7):
        box((21.105,1.02,z-.59+n*.188),(.061,.54,.033),ALLOY)
    box((22.27,3.05,z),(1.56,.15,1.38),AMBER)
    tube([(22.7,2.1,z+.87),(22.7,1.12,z+1.52),(22.56,.77,z+1.62),(22.4,1.71,z+1.28),
          (22.3,2.05,z+1.02)],.092,DARK)
    for x in (19.25,24.5):
        for z2 in (z-1.62,z+1.63):
            tube([(x,.17,z2),(x,.94,z2)],.105,COPPER)
# Forecourt cabinets, vent fins, curb wear panel and guard posts.
box((30.25,1.21,140.85),(2.26,2.08,5.3),DARK)
box((29.11,1.25,140.85),(.09,1.75,4.96),TEAL)
for j in range(15):
    box((28.99,1.54,138.55+j*.32),(.22,.84,.077),ALLOY)
for j in range(17):
    box((16.66,.234,130.31+j*1.1),(.22,.031,.53),COPPER)

# Exchange transit pair: canopied platform and parked capsule with bevelled railcar body.
box((-21.28,.14,313.9),(14.7,.38,45.2),STONE)
box((-14.08,.36,312.8),(.27,.16,41.4),COPPER)
hull(-20.26,[(296.4,4.43,5.21,5.78),(298.5,6.05,5.13,6.22),(330.2,6.0,5.17,6.28),
            (333.6,4.5,5.62,5.92)],DARK)
hull(-20.25,[(296.8,4.37,5.67,5.84),(299.0,5.92,5.65,6.27),(330.0,5.9,5.66,6.31),(333.2,4.51,5.79,6.0)],PEARL)
for z in [300.5,309.9,319.3,328.7]:
    rail((-15.16,.31,z),(-15.15,5.5,z),.41,.52,ALLOY)
    rail((-24.6,.31,z),(-24.69,5.5,z),.38,.48,ALLOY)
    rail((-15.08,4.71,z),(-17.43,5.62,z),.20,.22,ALLOY)
    box((-20.1,5.34,z),(9.1,.18,.19),TEAL)
    box((-19.85,5.19,z),(.92,.07,.26),CYAN)
    box((-15.01,2.38,z+.03),(.10,.48,.19),CYAN)
box((-15.0,5.58,315.4),(.18,.65,18.40),DARK)
sign("N E O N   E X C H A N G E",(-14.891,5.70,315.4),.37,CYAN,math.pi*.5)
sign("PLATFORM 02     /     NIGHT SERVICE",(-14.888,5.42,315.4),.22,PEARL,math.pi*.5)
x=-25.9
hull(x,[(301.1,.27,1.12,1.60),(302.8,1.04,.81,2.56),(306.1,1.60,.74,3.51),
        (321.7,1.60,.74,3.51),(327.5,1.51,.78,3.24),(329.2,1.19,.95,2.54),
        (330.4,.55,1.19,1.84)],PEARL)
hull(x,[(301.6,.37,.96,1.33),(304.2,1.42,.60,1.16),(309.1,1.64,.54,1.14),
        (322,1.64,.54,1.14),(328.5,1.32,.71,1.34),(330,.70,1.01,1.41)],DARK)
for side in [-1,1]:
    for idx in range(7):
        z=307.15+idx*2.98
        box((x+side*1.585,2.28,z),(.115,.91,2.51),GLASS)
        box((x+side*1.647,2.05,z),(.045,.37,2.31),TEAL)
        box((x+side*1.67,2.68,z),(.074,.12,2.58),ALLOY)
        if idx in [1,4,6]:
            box((x+side*1.713,2.33,z-.62),(.068,.063,.72),CYAN)
        if idx in [2,5]:
            box((x+side*1.674,1.73,z),(.066,.74,1.47),COPPER)
    rail((x+side*1.52,1.22,305.1),(x+side*1.54,1.22,327.4),.11,.092,CYAN)
    box((x+side*.63,1.44,302.33),(.25,.14,.35),AMBER)
    box((x+side*1.06,1.62,329.48),(.15,.13,.28),CORAL)
for j in range(10):
    box((x,3.58,311.1+j*.82),(1.17,.099,.30),ALLOY)
for z in (300.6,305.0,319.8,327.5):
    box((-17.8,.69,z),(.64,.19,2.84),COPPER)
    box((-18.0,.38,z),(.36,.67,1.91),DARK)
    box((-18.22,1.02,z),(.14,.55,2.81),TEAL)
    box((-19.5,2.10,z+.76),(.36,2.97,1.28),DARK)
    box((-19.27,2.32,z+.76),(.09,1.15,.90),GLASS)
    for i in range(4):
        box((-19.21,2.09+i*.183,z+.76),(.025,.032,.64-i*.11),CYAN)

def linear(x):return x/12.92 if x<.04045 else ((x+.055)/1.055)**2.4
mesh=bpy.data.meshes.new("Roadside_Machinery_Atlas");mesh.from_pydata(v,[],f);mesh.update()
for name,code,m,r,e in PALS:
    col=tuple(linear(int(code[i:i+2],16)/255) for i in (1,3,5))+(1,)
    mat=bpy.data.materials.new(name);mat.use_nodes=True;bs=mat.node_tree.nodes.get("Principled BSDF")
    bs.inputs["Base Color"].default_value=col;bs.inputs["Metallic"].default_value=m;bs.inputs["Roughness"].default_value=r
    if e:bs.inputs["Emission Color"].default_value=col;bs.inputs["Emission Strength"].default_value=e
    mesh.materials.append(mat)
for p,m in zip(mesh.polygons,slots):p.material_index=m
bm=bmesh.new();bm.from_mesh(mesh);bmesh.ops.recalc_face_normals(bm,faces=bm.faces);bm.to_mesh(mesh);bm.free()
ob=bpy.data.objects.new("Ion_Service_and_Exchange_Transit",mesh);bpy.context.collection.objects.link(ob);ob.select_set(True);bpy.context.view_layer.objects.active=ob
mesh.calc_loop_triangles();print("DUSK_ART",len(mesh.loop_triangles),len(mesh.materials));assert len(mesh.loop_triangles)<14500
bpy.ops.export_scene.gltf(filepath=str(out/"Foundry_Dusk_Street_Kit.glb"),export_format='GLB',use_selection=True)
