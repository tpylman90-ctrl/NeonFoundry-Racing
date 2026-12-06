"""Shared opaque material palette and metre-scale mesh authoring for Foundry fixtures."""
import math,sys
from pathlib import Path
import bpy,bmesh
from mathutils import Vector
root=Path(sys.argv[sys.argv.index("--")+1]);root.mkdir(exist_ok=True,parents=True)
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
swatches=[
 ("Graphite powdercoat","27323b",.45,.51,0),("Brushed steel","95a6ad",.61,.34,0),
 ("Warm walnut","9e6e4c",.06,.67,0),("Copper enamel","af6e55",.38,.4,0),
 ("Blue slate","305862",.20,.42,0),("Ivory veneer","d0c2a7",.09,.55,0),
 ("Gold safety","eab56a",.27,.38,0),("Soft cool lamp","92ebf6",.06,.32,1.8),
 ("Warm lamp","ffce92",.06,.33,1.6),("Shadow lining","152532",.10,.58,0),
 ("Orchid sample","b2639b",.42,.31,0),("Vine","66846a",.05,.77,0)]
INK,STEEL,WOOD,OX,TEAL,IVORY,GOLD,ICE,WARM,VOID,ORCHID,LEAF=range(len(swatches))
V=Vector
mats=[]
for name,code,metal,rough,em in swatches:
    def gamma(v):return v/12.92 if v<.04045 else ((v+.055)/1.055)**2.4
    c=tuple(gamma(int(code[i:i+2],16)/255) for i in (0,2,4))+(1,)
    m=bpy.data.materials.new(name);m.use_nodes=True;bs=m.node_tree.nodes.get("Principled BSDF")
    for k,x in [('Base Color',c),('Metallic',metal),('Roughness',rough),('Emission Color',c),('Emission Strength',em)]:
        bs.inputs[k].default_value=x
    mats.append(m)

class Mesh:
    def __init__(self):
        self.v=[];self.f=[];self.i=[]
    def add(self,vs,fs,mat):
        n=len(self.v); self.v.extend([(p[0],-p[2],p[1]) for p in vs]);self.f.extend(tuple(n+x for x in face) for face in fs);self.i+= [mat]*len(fs)
    def skin(self,poly,rings,mat):
        n=len(poly);vs=[(ox+x*sx,y,oz+z*sz) for y,sx,sz,ox,oz in rings for x,z in poly]
        fs=[tuple(range(n-1,-1,-1))]
        fs.extend((i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j) for i in range(len(rings)-1) for j in range(n))
        fs.append(tuple(range(len(vs)-n,len(vs))));self.add(vs,fs,mat)
    def bevel_box(self,pos,dim,mat,edge=.04):
        x,y,z=pos;a,b,c=[p*.5 for p in dim]; e=min(edge,a*.5,b*.6,c*.5)
        poly=[(-a+e,-c),(a-e,-c),(a,-c+e),(a,c-e),(a-e,c),(-a+e,c),(-a,c-e),(-a,-c+e)]
        self.skin(poly,[(y-b,1-e*.65/a,1-e*.65/c,x,z),(y-b+e,1,1,x,z),(y+b-e,1,1,x,z),(y+b,1-e*.65/a,1-e*.65/c,x,z)],mat)
    def box(self,pos,dim,mat,axes=None):
        x,y,z=pos;a,b,c=[p*.5 for p in dim]
        vs=[(-a,-b,-c),(a,-b,-c),(a,b,-c),(-a,b,-c),(-a,-b,c),(a,-b,c),(a,b,c),(-a,b,c)]
        if axes:
            u,d,t=axes;o=V(pos);vs=[o+u*p+d*q+t*r for p,q,r in vs]
        else:
            vs=[(x+p,y+q,z+r) for p,q,r in vs]
        self.add(vs,[(0,3,2,1),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7),(4,5,6,7)],mat)
    def rail(self,a,b,w,d,mat):
        a,b=V(a),V(b);t=(b-a).normalized();r=V((0,1,0)) if abs(t.y)<.95 else V((0,0,1))
        u=r.cross(t).normalized();v=t.cross(u)
        self.box((a+b)/2,(w,d,(b-a).length),mat,(u,v,t))
    def cyl(self,p,rings,mat,n=16,ell=1):
        poly=[(math.cos(i*math.tau/n),math.sin(i*math.tau/n)*ell) for i in range(n)]
        self.skin(poly,[(y,r,r,p[0],p[1]) for y,r in rings],mat)
    def save(self,name):
        mesh=bpy.data.meshes.new(name);mesh.from_pydata(self.v,[],self.f);mesh.update()
        unique=sorted(set(self.i))
        for idx in unique:mesh.materials.append(mats[idx])
        for face,idx in zip(mesh.polygons,self.i):face.material_index=unique.index(idx)
        bm=bmesh.new();bm.from_mesh(mesh);bmesh.ops.recalc_face_normals(bm,faces=bm.faces);bm.to_mesh(mesh);bm.free()
        ob=bpy.data.objects.new(name,mesh);bpy.context.collection.objects.link(ob)
        ob.select_set(True);bpy.context.view_layer.objects.active=ob
        mesh.calc_loop_triangles()
        assert len(mesh.loop_triangles)<2600
        bpy.ops.export_scene.gltf(filepath=str(root/(name+".glb")),export_format='GLB',use_selection=True)
        print("FIXTURE",name,len(mesh.loop_triangles),len(unique))
        bpy.data.objects.remove(ob,do_unlink=True)

