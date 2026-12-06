"""Foundry Press Row, original mobile environment. Blender 4.x.
blender -b -P tools/art/build_press_row.py -- assets/city/press
Coordinates are authored in the Godot city's world space (+Y up, drive +Z).
"""
import math, sys, random
import bpy, bmesh
import numpy as np
from pathlib import Path
from mathutils import Vector
OUT=Path(sys.argv[sys.argv.index("--")+1]).resolve()
OUT.mkdir(parents=True,exist_ok=True)
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
rng=random.Random(488)
verts=[];faces=[];slots=[]
palette=[
 ("Aged concrete","#8d8274",.05,.87,0.0,"stone"),
 ("Iron black","#26343c",.44,.52,0.0,"paint"),
 ("Oxide cladding","#985b47",.27,.65,0.0,"paint"),
 ("Riveted aluminum","#839da9",.62,.39,0.0,None),
 ("Deep glazing","#1f3541",.28,.31,0.0,None),
 ("Old ivory porcelain","#d1bb9b",.10,.58,0.0,None),
 ("Tangerine safety","#d2924a",.22,.47,0.0,None),
 ("Mint instruments","#82e4dd",.06,.36,1.8,None),
 ("Amber fixtures","#fbd596",.06,.32,1.6,None),
 ("Teal ceramic","#3b777e",.45,.42,0.0,"paint"),
 ("Dry olive planting","#697553",.02,.93,0.0,None),
 ("Burnt gasket","#171b20",.05,.78,0.0,None),
]
CON,INK,RUST,ALLOY,GLASS,IVORY,SAFETY,ICE,WARM,TEAL,GREEN,DARK=range(len(palette))

def xyz(p): return (p[0],-p[2],p[1])
def add(v, f, slot):
    at=len(verts); verts.extend(xyz(x) for x in v)
    faces.extend(tuple(at+i for i in face) for face in f);slots.extend([slot]*len(f))
def v3(x): return Vector(x)
def box(p,dim,mat,axes=None):
    x,y,z=map(lambda s:s*.5,dim)
    v=[(-x,-y,-z),(x,-y,-z),(x,y,-z),(-x,y,-z),(-x,-y,z),(x,-y,z),(x,y,z),(-x,y,z)]
    if axes:
        u,b,c=axes; t=v3(p)
        v=[t+u*i+b*j+c*k for i,j,k in v]
    else:
        v=[(p[0]+i,p[1]+j,p[2]+k) for i,j,k in v]
    add(v,[(0,3,2,1),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7),(4,5,6,7)],mat)
def beam(a,b,w,t,mat):
    a=v3(a); b=v3(b); axis=(b-a).normalized()
    other=v3((0,1,0)) if abs(axis.y)<.92 else v3((0,0,1))
    u=other.cross(axis).normalized(); v=axis.cross(u)
    box((a+b)/2,(w,t,(b-a).length),mat,(u,v,axis))
def loft(xz,rings,mat):
    """Chamfered, stepped or skewed architectural volume."""
    n=len(xz)
    v=[(dx+sx*x,y,dz+sz*z) for y,sx,sz,dx,dz in rings for x,z in xz]
    f=[tuple(range(n-1,-1,-1))]
    f += [(k*n+i,k*n+(i+1)%n,(k+1)*n+(i+1)%n,(k+1)*n+i) for k in range(len(rings)-1) for i in range(n)]
    f.append(tuple(range(len(v)-n,len(v))))
    add(v,f,mat)
def pier(cx,z,w,d,v0,v1,s,mat):
    x=w/2; q=d/2; c=min(x,q)*.36
    poly=[(-x+c,-q),(x-c,-q),(x,-q+c),(x,q-c),(x-c,q),(-x+c,q),(-x,q-c),(-x,-q+c)]
    loft(poly,[(v0,1,1,cx,z),(v0+.50,1,1,cx,z),(v1,s,s,cx,z)],mat)
def tube(coords,radii,mat,seg=10,cap=True):
    points=list(map(v3,coords)); v=[]
    for k,p in enumerate(points):
        axis=(points[min(k+1,len(points)-1)]-points[max(k-1,0)]).normalized()
        ref=v3((0,1,0)) if abs(axis.y)<.9 else v3((1,0,0))
        u=ref.cross(axis).normalized(); w=axis.cross(u)
        for i in range(seg):
            a=i*math.tau/seg
            v.append(p+radii[k]*(math.cos(a)*u+math.sin(a)*w))
    f=[(k*seg+i,k*seg+(i+1)%seg,(k+1)*seg+(i+1)%seg,(k+1)*seg+i) for k in range(len(points)-1) for i in range(seg)]
    if cap: f += [tuple(range(seg-1,-1,-1)),tuple(range(len(v)-seg,len(v)))]
    add(v,f,mat)
def stack(x,z,levels,mat,seg=14):
    tube([(x,h,z) for h,r in levels],[r for h,r in levels],mat,seg)
def letter(text,at,size,mat,angle=math.pi):
    c=bpy.data.curves.new(text,"FONT");c.body=text;c.align_x="CENTER";c.align_y="CENTER";c.size=size;c.resolution_u=3
    obj=bpy.data.objects.new(text,c);bpy.context.collection.objects.link(obj)
    obj.location=xyz(at);obj.rotation_euler=(math.pi/2,0,angle)
    bpy.context.view_layer.update()
    du=obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
    me=du.to_mesh()
    offset=len(verts);verts.extend(obj.matrix_world @ p.co for p in me.vertices)
    faces.extend(tuple(offset+i for i in f.vertices) for f in me.polygons);slots.extend([mat]*len(me.polygons))
    du.to_mesh_clear();bpy.data.objects.remove(obj,do_unlink=True)

# The SOUTH PORTAL is a set of structural castings, not a sign on a stick.
for s in (-1,1):
    pier(s*13.25,57,4.7,6.1,-.06,2.1,.83,CON)
    pier(s*13.23,57,3.2,4.1,1.7,10.3,.72,INK)
    beam((s*13.8,4.4,55.2),(s*9.42,11.7,55.2),.84,.82,ALLOY)
    beam((s*13.8,4.4,59.0),(s*9.42,11.7,59.0),.84,.82,RUST)
    box((s*13.26,5.2,54.83),(.19,3.7,.11),ICE)
    box((s*12.4,2.9,54.78),(1.1,.32,.13),SAFETY)
    for z in (55.7,58.3):
        beam((s*14.1,7.65,z),(s*8.25,12.45,z),.67,.68,INK)
for z in (55.38,58.55):
    beam((-13.4,10.8,z),(-8.1,12.57,z),.80,.83,INK)
    beam((-8.1,12.57,z),(8.1,12.57,z),.87,.84,INK)
    beam((8.1,12.57,z),(13.4,10.8,z),.80,.83,INK)
    beam((-12.2,9.89,z),(12.2,9.89,z),.50,.54,ALLOY)
    for j in range(9):
        x=-11.6+j*2.56; h=11.55 if abs(x)>8 else 12.28
        beam((x,10.00,z),(x+1.85,h,z),.20,.29,RUST)
box((0,11.24,57.12),(16.1,2.0,2.9),INK)
for z in (55.60,58.64):
    box((0,12.15,z),(15.7,.12,.10),ICE)
    box((0,10.39,z),(15.7,.12,.10),ICE)
letter("F O U N D R Y   P R E S S",(0,11.47,55.59),.88,IVORY)
letter("01   /   SOUTH PORTAL   /   INDUSTRIAL QUARTER",(0,10.88,55.59),.36,WARM)
letter("G A R A G E   0 1",(0,11.47,58.67),.78,IVORY,0)

# West: refractory hall, segmented roofs and cantilevered loading shops.
poly=[(-19,-31),(8,-31),(14,-24),(14,20),(8,29),(-19,29),(-22,24),(-22,-27)]
loft(poly,[(.04,1,1,-33,88),(2.2,1,1,-33,88),(17.5,.91,.98,-33,88),(21.7,.79,.98,-34,88)],RUST)
loft(poly,[(.05,1.04,1.02,-33,88),(2.8,1.04,1.02,-33,88)],CON)
for i in range(5):
    z=63+i*10.0
    # Big roof trusses and tall clerestories alter the skyline and catch the sun.
    loft([(-13,-4.8),(12,-4.8),(12,4.8),(-13,4.8)],
         [(20.3,1,1,-34,z),(27.8,.94,.23,-35,z-2.37)],INK)
    box((-34.7,24.9,z-1.25),(21.4,4.7,.27),GLASS)
    for x in (-43,-39.5,-36,-32.5,-29,-25.5):
        box((x,24.93,z-1.07),(.25,4.75,.30),ALLOY)
    box((-34.7,23.10,z-1.06),(21.0,.21,.16),WARM)
for i in range(7):
    z=62+i*7.7
    pier(-19.4,z,2.2,1.22,2.1,18.3,.64,CON)
    for y in (7.40,9.61,11.82,14.0):
        box((-20.10,y,z+2.85),(1.2,1.64,5.55),GLASS)
        for j in (-1,0,1):
            q=z+2.85+j*1.59
            box((-19.43,y,q),(.16,1.59,.17),ALLOY)
            if (i+j+int(y))%3==0:
                box((-19.48,y+.1,q+.55),(.11,.84,.90),WARM)
    # Street-height shutters, seals, concrete lips, rollers.
    box((-18.78,3.06,z+2.81),(1.02,4.98,5.72),INK)
    box((-18.21,3.07,z+2.81),(.11,4.26,4.98),GLASS)
    for rib in range(10):
        box((-18.10,1.23+rib*.39,z+2.81),(.14,.07,4.88),ALLOY if rib%3==0 else TEAL)
    box((-17.57,5.97,z+2.85),(4.05,.35,6.68),INK)
    box((-15.5,5.84,z+2.85),(.16,.14,5.93),ICE if i%3==1 else WARM)
    box((-16.62,.15,z+2.84),(4.7,.26,6.79),CON)
    for j in range(5):
        box((-14.29,.29,z+.45+j*1.07),(.15,.06,.65),SAFETY)
box((-33.3,11.0,56.73),(18.2,5.1,.76),INK)
letter("REFRACTORY HALL",(-33.3,11.78,56.3),1.23,IVORY)
letter("FOUNDRY MUNICIPAL WORKS   /   01",(-33.3,10.42,56.29),.53,WARM)
# Visible extraction pipes trace the working façade to the storage yard.
for i in range(3):
    y=16.56+i*.94; x=-18.16+i*.06
    tube([(x,y,59),(x,y,102),(x,y,108),(x-1.8,y,111),(x-5,y,113),(x-15,y,113)],
         [.23+i*.04]*6,[TEAL,RUST,ALLOY][i],9)
    for z in (62,72,84,96,107):
        tube([(x,y,z-.14),(x,y,z+.14)],[.36,.36],INK,9)

# East: a sculpted press tower with chamfered corners, braced cores and an illuminated crown.
tower=[(-12,-10),(-7,-15),(10,-15),(15,-10),(15,11),(8,16),(-8,16),(-14,10)]
loft(tower,[(.02,1.10,1.11,34,108),(4.4,1.10,1.11,34,108),(9.0,1.0,1.,34,108),
            (29.2,.82,.91,35,108),(42,.53,.62,36,110),(45,.48,.56,36,110)],CON)
for j in range(6):
    y=10.0+j*4.65
    k=1.-(y-9.)*.014
    loft(tower,[(y,k,k,34.3+j*.22,108),(y+.75,k,k,34.3+j*.22,108)],INK)
    box((34+j*.22,y-.72,108-15.4*k),(18.6*k,1.15,.69),GLASS)
    box((34-14.5*k+j*.22,y-.67,107),( .58,1.16,18.5*k),GLASS)
    for i in range(5):
        x=34+j*.22+(i-2)*3.50*k
        z=108+(i-2)*3.63*k
        box((x,y-.62,108-15.74*k),(.18,1.14,.23),ALLOY)
        box((34-14.73*k+j*.22,y-.62,z),(.18,1.14,.23),ALLOY)
        if (i+j)%3!=0:
            box((x+.78,y-.61,108-15.83*k),(1.02,.69,.10),ICE if j>2 else WARM)
            box((34-14.84*k+j*.22,y-.63,z+1),(.10,.69,1.25),ICE if j>2 else WARM)
pier(33,107,21,22,43.2,46.8,.93,TEAL)
for s in (-1,1):
    box((35+s*8.1,46.0,107),(.22,.32,18.8),ICE)
for i in range(3):
    stack(31+i*4.2,108+(i%2)*2,[(46.7,.41),(49.0+i,.30),(52.6+i,.22)],INK,9)
    stack(31+i*4.2,108+(i%2)*2,[(52.47+i,.23),(52.75+i,.23)],WARM,9)
box((34,20.6,93.06),(9.8,5.45,1.0),TEAL)
letter("PRESS 01",(34,21.27,92.52),1.7,IVORY)
letter("REFORMING WORKS",(34,19.73,92.51),.64,ICE)
for s in [-1,1]:
    beam((34+s*12,4.5,90.1),(34+s*8.7,19.4,94.1),1.12,.91,RUST)

# Three ribbed process vessels on a raised yard, below the main tower.
for idx,(x,z,h,r) in enumerate([(32,65,17.6,4.45),(46,71,21.5,5.4),(49,52,12.7,3.35)]):
    stack(x,z,[(.1,r*1.05),(1.4,r*1.05),(2,r)],CON,16)
    stack(x,z,[(2,r*.88),(4,r),(h-1.95,r),(h-.62,r*.76),(h+.18,r*.34)],TEAL if idx!=1 else RUST,16)
    for y in [4.2,7.6,12.2,h-2.15]:
        if y<h-1.8:
            stack(x,z,[(y-.19,r*(1.065)),(y+.19,r*(1.065))],ALLOY,16, )
    stack(x,z,[(h+.15,r*.20),(h+1.08,r*.20)],INK,12)
    for j in range(5):
        th=j*math.tau/5
        tx=x+math.cos(th)*r*.82; tz=z+math.sin(th)*r*.82
        box((tx,1.9,tz),(.48,3.8,.48),INK)
    for j in range(9):
        box((x-r*.86,2.45+j*.76,z-r*.56),(.32,.11,1.15),ALLOY)
    tube([(x,h+1,z),(x,h+2.2,z),(x-1,h+3.0,z+1),(x-4,h+3.0,z+4),(x-7,h+3,z+8)],
         [.36]*5,INK,9)
# Process pipes, footbridge and suspended conduits linking the two silhouettes.
for i in range(3):
    y=15.4+i*.97
    tube([(-25,y,106),(-18,y,106),(-15,y+.85,108),(14,y+.85,108),(17,y,110),(29,y,110)],
         [.31+i*.045]*6,[RUST,TEAL,ALLOY][i],12)
    for x in range(-12,15,4):
        tube([(x-.10,y+.85,108),(x+.10,y+.85,108)],[.46+i*.025]*2,INK,12)
beam((-22,13.45,108),(22.2,13.45,108),2.5,.49,INK)
beam((-22,15.10,106.84),(22.2,15.10,106.84),.25,.22,ALLOY)
for x in range(-21,22,4):
    beam((x,13.71,106.86),(x,15.12,106.86),.19,.18,ALLOY)
    beam((x,13.72,106.86),(x+3.9,13.72,106.86),.10,.12,ICE)
for s in (-1,1):
    pier(s*17.5,108,2.1,2.7,.06,14.9,.75,INK)

# Sidewalk sub-assembly: concrete seams, posts, utilities, curb strip and intersection paint.
for s in (-1,1):
    box((s*13.68,.023,91.8),(5.5,.24,96.0),CON)
    box((s*10.91,.10,91.8),(.22,.23,96.0),IVORY)
    for j in range(32):
        z=45.7+j*2.93
        box((s*13.65,.148,z),(5.35,.027,.041),DARK)
        if j%4==2:
            stack(s*11.48,z,[(.12,.17),(.31,.15),(1.00,.125),(1.13,.13)],INK,7)
            stack(s*11.48,z,[(.86,.131),(.95,.131)],SAFETY,7)
        if j%7==1:
            box((s*14.86,1.36,z),(1.07,2.43,2.27),INK)
            box((s*14.32,1.94,z),(.12,.26,1.11),TEAL)
            box((s*14.27,1.25,z),(.10,.09,.97),ALLOY)
        if j%10==3:
            p=(s*11.78,.17,z)
            beam(p,(p[0],6.15,p[2]),.20,.25,INK)
            beam((p[0],6.08,p[2]),(p[0]-s*2.0,6.78,p[2]),.23,.25,INK)
            box((p[0]-s*2.1,6.72,p[2]),(.67,.21,.44),IVORY)
            box((p[0]-s*2.1,6.61,p[2]),(.58,.08,.35),WARM)
        if j%12==0:
            for b in range(3):
                box((s*(16+b*.84),.51+(.2 if b==2 else 0),z+.43*b),(.63,1.00,1.27),TEAL if b%2 else RUST)
    for i in range(11):
        box((s*(1.35+i*.80),.016,44.0),( .30,.006,1.86),IVORY)
for x,z in [(-12.7,72),(-12.7,88),(13.3,96),(13.3,125)]:
    box((x,.39,z),(1.82,.68,4.9),CON)
    box((x,.74,z),(1.59,.09,4.68),DARK)
    for i in range(7):
        a=rng.uniform(-.61,.61); b=rng.uniform(-2.04,2.04)
        stack(x+a,z+b,[(.75,.43),(1.11+rng.random()*.55,.40),(1.69+rng.random()*.42,.06)],GREEN,6)

def linear(v): return v/12.92 if v<.04045 else ((v+.055)/1.055)**2.4
def rgb(h): return tuple(int(h[i:i+2],16)/255 for i in (1,3,5))
def mat_texture(name,tint,kind,index):
    n=256
    ng=np.random.default_rng(900+index)
    frequencies=np.fft.fftfreq(n)*n
    fx,fy=np.meshgrid(frequencies,frequencies)
    def field(hx,hy):
        white=ng.standard_normal((n,n))
        filt=np.exp(-.5*((fx/hx)**2+(fy/hy)**2))
        value=np.fft.ifft2(np.fft.fft2(white)*filt).real
        return (value-value.mean())/(value.std()+1e-8)
    if kind=="stone":
        strength=1.+field(3.6,4.3)*.071+field(11,14)*.038+field(41,43)*.020
        strength+=ng.normal(0,.027,(n,n))
        strength=np.clip(strength,.74,1.17)
    else:
        strength=1.+field(3.2,2.5)*.052+field(17,4.2)*.027+field(44,39)*.017
        strength+=ng.normal(0,.019,(n,n))
        strength=np.clip(strength,.80,1.15)
    im=bpy.data.images.new(f"{name} tiling swatch",width=n,height=n,alpha=True)
    c=np.ones((n,n,4),dtype=np.float32)
    for k in range(3):
        srgb=np.clip(tint[k]*strength,0,1);c[:,:,k]=srgb
    im.pixels.foreach_set(c.reshape(-1)); im.pack()
    return im

mats=[]
for i,(name,hex,m,r,e,tex) in enumerate(palette):
    mat=bpy.data.materials.new(name); mat.use_nodes=True
    bs=mat.node_tree.nodes.get('Principled BSDF')
    tint=rgb(hex); c=tuple(linear(v) for v in tint)+(1,)
    bs.inputs['Base Color'].default_value=c
    bs.inputs['Metallic'].default_value=m;bs.inputs['Roughness'].default_value=r
    if e: bs.inputs['Emission Color'].default_value=c;bs.inputs['Emission Strength'].default_value=e
    if tex:
        node=mat.node_tree.nodes.new("ShaderNodeTexImage");node.image=mat_texture(name,tint,tex,i)
        mat.node_tree.links.new(node.outputs['Color'],bs.inputs['Base Color'])
    mats.append(mat)
mesh=bpy.data.meshes.new("Press_Row_Hero_Street")
mesh.from_pydata(verts,[],faces);mesh.update()
for mat in mats: mesh.materials.append(mat)
for p,i in zip(mesh.polygons,slots):p.material_index=i
uv=mesh.uv_layers.new(name="WorldTile")
for p in mesh.polygons:
    n=p.normal
    ax=max(range(3),key=lambda index:abs(n[index]))
    for ind in p.loop_indices:
        v=mesh.vertices[mesh.loops[ind].vertex_index].co
        coords=(v.y,v.z) if ax==0 else ((v.x,v.z) if ax==1 else (v.x,v.y))
        uv.data[ind].uv=(coords[0]/5.8,coords[1]/5.8)
bm=bmesh.new();bm.from_mesh(mesh);bmesh.ops.recalc_face_normals(bm,faces=bm.faces);bm.to_mesh(mesh);bm.free()
obj=bpy.data.objects.new("Press_Row_Mobile",mesh);bpy.context.collection.objects.link(obj)
obj.select_set(True);bpy.context.view_layer.objects.active=obj;mesh.calc_loop_triangles()
count=len(mesh.loop_triangles); print("PRESS_ROW_ASSET",count,"triangles",len(mats),"surfaces",len(verts),"vertices")
assert 0<count<37000
bpy.ops.export_scene.gltf(filepath=str(OUT/"Foundry_Press_Row.glb"),export_format='GLB',use_selection=True)
