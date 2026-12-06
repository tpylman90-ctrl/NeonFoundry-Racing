"""Original Kite S2: low twin-sponson coupe for the Foundry showroom.
blender -b -P tools/art/build_kite_s2.py -- assets/craft
"""
import sys, math
import bpy,bmesh
from pathlib import Path
from mathutils import Vector
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(exist_ok=True,parents=True)
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
v=[];f=[];indices=[]
P=[("Paint | Kite ceramic jade","327f79",.52,.26,0),("Forged carbon","262f3b",.34,.48,0),("Machined alloy","9da9af",.68,.34,0),("Deep glass","153544",.54,.21,0),("Warm ivory","ead3ab",.21,.44,0),("Ion blue","68e5f3",.12,.29,2.1),("Rear lamp","ec6442",.03,.21,2.5),("Vents","101822",.06,.64,0)]
PA,CA,AL,GL,IV,IO,RE,VE=range(len(P))
def add(points,faces,mat):
 z=len(v);v.extend([(p[0],-p[2],p[1]) for p in points]);f.extend(tuple(z+i for i in q) for q in faces);indices.extend([mat]*len(faces))
def skin(rows,mat):
 a=[]
 for z,l,r,b,t in rows:
  d=r-l; h=t-b
  a.extend([(l+.13*d,b,z),(r-.13*d,b,z),(r,b+.33*h,z),(r-.06*d,b+.73*h,z),(r-.25*d,t,z),(l+.25*d,t,z),(l+.06*d,b+.73*h,z),(l,b+.33*h,z)])
 ff=[tuple(range(7,-1,-1))]
 ff += [(i*8+k,i*8+(k+1)%8,(i+1)*8+(k+1)%8,(i+1)*8+k) for i in range(len(rows)-1) for k in range(8)]
 ff.append(tuple(range(len(a)-8,len(a))))
 add(a,ff,mat)
def panel(a,depth,mat):
 n=len(a); points=a+[(x,y-depth,z) for x,y,z in a]; ff=[tuple(range(n)),tuple(range(2*n-1,n-1,-1))]
 ff.extend((i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n));add(points,ff,mat)
def cube(x,y,z,w,d,h,m):
 panel([(x-w/2,y+d/2,z-h/2),(x+w/2,y+d/2,z-h/2),(x+w/2,y+d/2,z+h/2),(x-w/2,y+d/2,z+h/2)],d,m)
def tube(x,y,rows,mat,cap=False):
 n=20; vv=[]
 for z,r in rows:
  for j in range(n):
   a=j*math.tau/n; vv.append((x+r*math.cos(a),y+r*.75*math.sin(a),z))
 ff=[(i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j) for i in range(len(rows)-1) for j in range(n)]
 if cap:ff.extend([tuple(range(n-1,-1,-1)),tuple(range(len(vv)-n,len(vv)))])
 add(vv,ff,mat)
def side(rows,s):return [(z,l if s==1 else -r,r if s==1 else -l,b,t) for z,l,r,b,t in rows]
skin([(-1.265,-.26,.26,-.12,.073),(-1.02,-.50,.50,-.157,.109),(-.74,-.48,.48,-.20,.145),
      (.10,-.36,.36,-.20,.18),(.78,-.45,.45,-.18,.171),(1.249,-.34,.34,-.12,.19)],CA)
skin([(-1.254,-.27,.27,-.034,.117),(-1.13,-.405,.405,.011,.162),(-.82,-.43,.43,.040,.205),
      (-.50,-.335,.335,.056,.258),(-.26,-.267,.267,.077,.290)],PA)
skin([(-.41,-.24,.24,.245,.332),(-.212,-.241,.241,.22,.432),(.06,-.244,.244,.232,.435),
      (.405,-.191,.191,.235,.406),(.512,-.158,.158,.205,.332)],GL)
skin([(.38,-.232,.232,.104,.329),(.61,-.27,.27,.099,.366),(.846,-.367,.367,.092,.306),
      (1.226,-.361,.361,.04,.241)],PA)
for s in (-1,1):
 skin(side([(-1.24,.21,.426,-.069,.111),(-1.02,.315,.565,-.16,.197),(-.66,.381,.593,-.172,.221),
   (-.26,.405,.636,-.184,.204),(.35,.31,.610,-.214,.245),(.91,.342,.67,-.163,.314),(1.219,.395,.626,-.113,.21)],s),AL)
 skin(side([(-.985,.339,.532,.061,.183),(-.685,.405,.581,.076,.227),(-.22,.423,.629,.066,.229),
   (.21,.38,.583,.086,.249),(.735,.396,.656,.074,.298),(.955,.417,.644,.107,.315),(1.154,.442,.589,.084,.23)],s),PA)
 skin(side([(-.26,.199,.36,.1,.274),(-.11,.209,.373,.10,.31),(.29,.21,.383,.08,.308),(.48,.21,.347,.10,.31)],s),CA)
 panel([(s*.204,.17,-1.135),(s*.263,.166,-1.142),(s*.341,.212,-.941),(s*.301,.22,-.91)],.009,IO)
 for j in range(8):
  z=.38+j*.058
  panel([(s*.421,.253+j*.006,z),(s*.572,.248+j*.006,z+.024),(s*.579,.258+j*.006,z+.046),(s*.42,.255+j*.006,z+.020)],.014,VE if j%2 else CA)
 panel([(s*.552,.288,.617),(s*.605,.314,.744),(s*.645,.487,1.225),(s*.578,.407,1.211)],.028,CA)
 panel([(s*.605,.316,.747),(s*.61,.313,.742),(s*.651,.493,1.223),(s*.643,.493,1.224)],.007,IV)
 tube(s*.516,.024,[(1.11,.116),(1.23,.112),(1.30,.092),(1.297,.074),(1.256,.075)],AL)
 tube(s*.516,.024,[(1.256,.073),(1.245,.053),(1.239,.013)],VE,True)
 tube(s*.516,.024,[(1.287,.074),(1.288,.067),(1.262,.067)],IO)
 for k in range(4):
  cube(s*(.213+.052*k),.173,1.216,.044,.016,.058,RE)
panel([(-.046,.165,-1.126),(.029,.165,-1.126),(.045,.183,-1.033),(.046,.242,-.624),
       (-.03,.242,-.623),(-.043,.188,-1.051)],.003,IV)
# Low cockpit leaves the original camera's line of sight clear over the hood.
cube(0,.287,-.205,.247,.032,.107,VE)
for k in range(4):
 cube(.018-.012*k,.309+k*.010,-.22-k*.017,.101-k*.013,.006,.008,IO)
def gamma(c):return c/12.92 if c<.04045 else ((c+.055)/1.055)**2.4
me=bpy.data.meshes.new("Kite_S2");me.from_pydata(v,[],f);me.update()
for name,code,metal,rough,em in P:
 m=bpy.data.materials.new(name);m.use_nodes=True; b=m.node_tree.nodes.get('Principled BSDF')
 col=tuple(gamma(int(code[i:i+2],16)/255) for i in (0,2,4))+(1,)
 for key,val in [('Base Color',col),('Metallic',metal),('Roughness',rough),('Emission Color',col),('Emission Strength',em)]:
  b.inputs[key].default_value=val
 me.materials.append(m)
for face,id in zip(me.polygons,indices):face.material_index=id
bm=bmesh.new();bm.from_mesh(me);bmesh.ops.recalc_face_normals(bm,faces=bm.faces);bm.to_mesh(me);bm.free()
o=bpy.data.objects.new("Kite_S2",me);bpy.context.collection.objects.link(o);o.select_set(True);bpy.context.view_layer.objects.active=o
me.calc_loop_triangles(); print("KITE_S2_ASSET",len(me.loop_triangles),"triangles")
assert len(me.loop_triangles)<4000
bpy.ops.export_scene.gltf(filepath=str(out/"Kite_S2.glb"),export_format='GLB',use_selection=True)
