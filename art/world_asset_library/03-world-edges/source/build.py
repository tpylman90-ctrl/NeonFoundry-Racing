"""Original World Edges kit. Python stdlib only; outputs GLB 2.0."""
import math, struct, json, hashlib, random, zlib
from pathlib import Path
from collections import Counter
ROOT=Path(__file__).resolve().parents[1]
C={'cement':(.48,.47,.43),'limestone':(.58,.53,.40),'dark':(.11,.13,.13),'soil':(.26,.18,.11),'grass':(.21,.32,.13),'reed':(.30,.39,.16),'gravel':(.40,.35,.27),'white':(.74,.73,.63),'rust':(.35,.21,.15),'steel':(.38,.45,.46),'orange':(.77,.36,.085),'wood':(.32,.23,.15),'algae':(.20,.26,.14),'pale_wood':(.45,.36,.23),'yellow':(.65,.54,.15),'blue':(.14,.30,.38),'green':(.20,.33,.28),'stone':(.36,.39,.35),'red':(.54,.21,.15)}
def add(a,b):return tuple(x+y for x,y in zip(a,b))
def sub(a,b):return tuple(x-y for x,y in zip(a,b))
def mul(a,b):return tuple(x*b for x in a)
def cross(a,b):return a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]
def norm(a):
 l=math.sqrt(sum(x*x for x in a));return mul(a,1/l) if l>1e-9 else (0,0,0)
class G:
 def __init__(self,seed):self.v=[];self.r=random.Random(seed)
 def tri(self,a,b,c,k,direction=None):
  n=norm(cross(sub(b,a),sub(c,a)))
  if n==(0,0,0):return
  if direction and sum(x*y for x,y in zip(n,direction))<0:n=mul(n,-1);b,c=c,b
  s=self.r.uniform(.91,1.07);col=tuple(max(0,min(1,s*x)) for x in C[k])
  for p in (a,b,c):self.v.append((*p,*n,*col))
 def face(self,p,k,d=None):
  self.tri(*p[:3],k,d)
  if len(p)>3:self.tri(p[0],p[2],p[3],k,d)
 def box(self,x,y,z,w,h,d,k,ang=0):
  if min(w,h,d)<=0: return
  cs,sn=math.cos(ang),math.sin(ang)
  pts=[(x+a*w/2*cs+b*d/2*sn,y+c*h/2,z-a*w/2*sn+b*d/2*cs) for a,c,b in [(-1,-1,-1),(1,-1,-1),(1,1,-1),(-1,1,-1),(-1,-1,1),(1,-1,1),(1,1,1),(-1,1,1)]]
  for row in [(0,3,2,1),(4,5,6,7),(0,4,7,3),(1,2,6,5),(3,7,6,2),(0,1,5,4)]:self.face([pts[i] for i in row],k)
 def tube(self,a,b,r,k,n=8,r2=None,caps=True):
  d=norm(sub(b,a)); u=norm(cross(d,(1,0,0) if abs(d[0])<.8 else (0,0,1)));v=cross(d,u)
  if not d!=(0,0,0):return
  def ring(p,s):return [add(p,add(mul(u,s*math.cos(i*math.tau/n)),mul(v,s*math.sin(i*math.tau/n)))) for i in range(n)]
  x,y=ring(a,r),ring(b,r if r2 is None else r2)
  for i in range(n):
   j=(i+1)%n;self.face([x[i],x[j],y[j],y[i]],k,sub(x[i],a))
   if caps:self.tri(a,x[i],x[j],k,mul(d,-1));self.tri(b,y[i],y[j],k,d)
 def wedge(self,x,z,w,d,h0,h1,k):
  p=[(x-w/2,0,z-d/2),(x+w/2,0,z-d/2),(x+w/2,0,z+d/2),(x-w/2,0,z+d/2)]
  q=[(a,h0 if i<2 else h1,c) for i,(a,b,c) in enumerate(p)]
  self.face(q,k,(0,1,0))
  for i,d in enumerate([(0,0,-1),(1,0,0),(0,0,1),(-1,0,0)]):
   j=(i+1)%4;self.face([p[i],p[j],q[j],q[i]],k,d)
  self.face(p,k,(0,-1,0))
 def rock(self,x,y,z,r,h,k,sx=1,sz=1):
  ring=[]
  for j,(scale,yy) in enumerate([(.84,y),(1,y+h*.36),(.56,y+h)]):
   ring.append([(x+math.cos(i*math.tau/7)*r*scale*sx*self.r.uniform(.82,1.17),yy,z+math.sin(i*math.tau/7)*r*scale*sz*self.r.uniform(.82,1.17)) for i in range(7)])
  for a,b in zip(ring,ring[1:]):
   for i in range(7):
    j=(i+1)%7;self.face([a[i],a[j],b[j],b[i]],k,(a[i][0]-x,.1,a[i][2]-z))
  for i in range(1,6):self.tri(ring[-1][0],ring[-1][i],ring[-1][i+1],k,(0,1,0))
REG=[]
def asset(zone,id,title,note):
 def dec(fn):REG.append((zone,id,title,note,fn));return fn
 return dec
R='01_road_edges';Y='02_residential_yards';B='03_riverbanks';S='04_roadside'
def strip(g,path,profile,k='cement'):
 for j in range(len(path)-1):
  rows=[]
  for x,z,nx,nz in path[j:j+2]:rows.append([(x+nx*width,h,z+nz*width) for width,h in profile])
  a,b=rows
  for i in range(len(profile)-1):
   dx=profile[i+1][0]-profile[i][0];dy=profile[i+1][1]-profile[i][1]
   nx,nz=path[j][2:];g.face([a[i],a[i+1],b[i+1],b[i]],k,(nx*-dy,dx,nz*-dy))
CURB=[(-.17,0),(-.17,.105),(-.12,.17),(.17,.17),(.17,0),(-.17,0)]
@asset(R,'edge_curb_straight','Straight Raised Curb','4 m repeat along X; 0.34 m deep. Align X endpoints.')
def curb(g):strip(g,[(-2,0,0,-1),(0,0,0,-1),(2,0,0,-1)],CURB)
@asset(R,'edge_curb_convex90','Rounded Convex Curb','90-degree corner; centerline radius 1.75 m. Continue with straight curb.')
def corner(g):
 r=1.75;strip(g,[(math.sin(i*math.pi/16)*r,math.cos(i*math.pi/16)*r,math.sin(i*math.pi/16),math.cos(i*math.pi/16)) for i in range(9)],CURB)
@asset(R,'edge_curb_concave90','Rounded Concave Curb','Reversed wall face for a recess; same centerline radius.')
def inner(g):
 r=1.75;strip(g,[(math.sin(i*math.pi/16)*r,math.cos(i*math.pi/16)*r,-math.sin(i*math.pi/16),-math.cos(i*math.pi/16)) for i in range(9)],CURB)
@asset(R,'edge_driveway_curb_cut','Driveway Curb Cut','4 m along X, 3 m clear entry; align with raised curb.')
def cut(g):
 for x in [-1.75,1.75]:g.box(x,.085,0,.50,.17,.34,'cement')
 g.box(0,.024,0,3,.048,.34,'cement')
 for s in [-1,1]:
  a=s*1.5;b=s*1.16;g.face([(a,.17,-.17),(b,.048,-.17),(b,.048,.17),(a,.17,.17)],'cement',(0,1,0))
  for z in [-.17,.17]:g.tri((a,.04,z),(a,.17,z),(b,.048,z),'cement',(0,0,z))
@asset(R,'edge_driveway_concrete_apron','Concrete Driveway Apron','4 m mouth, slopes toward front +Z. Standalone visual, no physics.')
def apron(g):
 for i in range(4):
  g.wedge(-1.5+i,0,.984,2.28,.20,.025,'cement')
 for x in [-1.93,1.93]:g.box(x,.065,0,.13,.13,2.26,'limestone')
@asset(R,'edge_road_gravel_shoulder','Compacted Gravel Shoulder','4 m along X by 1.35 m; tapered outside edge.')
def shoulder(g):
 for j in range(4):g.wedge(j-1.5,0,1.,1.35,.12,.018,'gravel')
 for _ in range(21):
  x=g.r.uniform(-1.93,1.93);z=g.r.uniform(-.56,.59);g.rock(x,.075-z*.069,z,.036,.025,'limestone')
@asset(R,'edge_storm_drain_inlet','Curb Storm-Drain Inlet','Mount in roadside curb; visual recess only.')
def drain(g):
 g.box(0,.075,0,1.78,.15,.61,'cement');g.box(0,.150,.04,1.41,.025,.47,'dark')
 for j in range(13):g.box((j-6)*.106,.168,.05,.052,.044,.452,'steel')
 for x in [-.72,.72]:g.box(x,.167,.05,.063,.056,.51,'rust')
@asset(R,'edge_sidewalk_access_ramp','Sidewalk Access Ramp','Tactile edge and sloped center. Add own collision if needed.')
def ramp(g):
 g.wedge(0,0,1.60,1.72,.185,.024,'cement')
 for x in [-.99,.99]:g.wedge(x,0,.38,1.72,.18,.058,'cement')
 g.box(0,.047,.60,1.47,.025,.33,'yellow')
 for i in range(9):
  for j in range(3):g.tube(((i-4)*.151,.06,.5+j*.09),((i-4)*.151,.073,.5+j*.09),.024,'yellow',6)
def rail(g,w,h,k='wood',n=2):
 for x in [-w/2,w/2]:g.box(x,h/2,0,.115,h,.15,k)
 for i in range(n):
  y=h*(.30+i*.49/(n-1 or 1));g.box(0,y,0,w,.085,.088,k)
@asset(Y,'yard_split_rail_straight','Split-Rail Fence Section','2.4 m between post centers; repeat along X.')
def yr(g):rail(g,2.4,1.10,'pale_wood')
@asset(Y,'yard_split_rail_corner','Split-Rail Corner Junction','2.4 m leg length; one shared corner post.')
def yc(g):
 for x,z in [(0,0),(-2.4,0),(0,-2.4)]:g.box(x,.55,z,.115,1.10,.15,'pale_wood')
 for y in [.33,.87]:
  g.box(-1.2,y,0,2.4,.085,.088,'pale_wood');g.box(0,y,-1.2,.088,.085,2.4,'pale_wood')
@asset(Y,'yard_sheet_privacy_staggered','Staggered Sheet-Metal Privacy Fence','Panel with three replacement sheets and patched rails.')
def metal_f(g):
 rail(g,2.7,1.68,'rust')
 for i in range(15):
  h=1.39+(.04 if i%4 else .13);g.box((i-7)*.172,h/2,.062,.158,h,.063,['steel','rust','green','steel','steel'][i%5])
@asset(Y,'yard_mesh_double_gate','Double Yard Gate','Low-cost welded-wire grid, gate photographed shut; decorative static mesh.')
def wire(g):
 rail(g,3.75,1.25,'steel')
 g.box(0,.58,0,.07,1.15,.088,'steel')
 for i in range(19):g.box((i-9)*.18,.58,.023,.025,1.02,.015,'steel')
 for j in range(6):g.box(0,.18+j*.163,.031,3.65,.026,.019,'steel')
 g.box(.086,.65,.095,.27,.086,.06,'rust')
@asset(Y,'yard_stone_planter_corner','Stone Garden Corner','Open corner shape with foliage; no full collision.')
def yp(g):
 for j in range(7):
  for x,z in [(j*.27,0),(0,j*.27)] if j else [(0,0)]:
   g.rock(x,0,z,.19,.28,'limestone',1.12,1.07)
 for i in range(11):
  x=i*.15;z=.22+(i%2)*.10;g.tube((x,.11,z),(x+.06,.38+(i%3)*.06,z+.035),.028,'grass',6,.006)
@asset(Y,'yard_short_lawn_strip','Short Mown Verge Patch','4 m long; use where elevation is nearly flat.')
def lawn(g):
 for j in range(8):g.wedge(-1.75+j*.5,0,.5,1.35,.10,.04,'grass' if j%3 else 'algae')
 for i in range(21):
  x=g.r.uniform(-1.95,1.95);z=g.r.uniform(-.62,.61)
  g.tri((x,.08,z),(x+.04,.08,z+.025),(x+.05,.18,z+.012),'reed',(0,0,1))
@asset(Y,'yard_pipe_and_meter','Residential Water Meter & Marker','Small yard fixture; keep out of the driveway.')
def meter(g):
 g.box(0,.063,0,.54,.126,.43,'cement');g.box(0,.131,0,.39,.032,.31,'steel')
 for i in range(6):g.box((i-2.5)*.048,.15,0,.018,.018,.22,'dark')
 g.box(.33,.27,-.13,.068,.54,.058,'steel');g.box(.33,.47,-.088,.143,.11,.03,'blue')
@asset(Y,'yard_low_hedge_run','Irregular Low Hedge Section','1.9 m along X, visually different from fence sections.')
def hedge(g):
 for j in range(8):
  x=(j-3.5)*.24;g.rock(x,.05,g.r.uniform(-.10,.10),.21,.56,'grass',1.2,.90)
  g.rock(x,.19,.04,.18,.48+g.r.uniform(-.04,.06),'reed',1.15,.75)
@asset(B,'river_riprap_cluster','Mixed River Riprap','Battered 3 m cluster. Bury bottom slightly at the toe of the bank.')
def riprap(g):
 for i in range(18):
  x=g.r.uniform(-1.47,1.47);z=g.r.uniform(-.64,.62);r=g.r.uniform(.14,.36)
  g.rock(x,g.r.uniform(0,.12),z,r,g.r.uniform(.15,.44),['limestone','stone','algae'][i%3],1.2,.9)
@asset(B,'river_terraced_bank_wedge','Terraced Eroded Bank Wedge','3.2 m bank face with grass ledge and exposed soil.')
def erode(g):
 g.wedge(0,.25,3.2,1.53,.79,.06,'soil')
 g.wedge(0,-.68,3.2,.36,.84,.79,'grass')
 for i in range(14):
  x=g.r.uniform(-1.6,1.6);z=g.r.uniform(.31,.75);g.rock(x,.61-z*.53,z,.105,.15,'limestone')
@asset(B,'river_reed_shelf','River Reed Shelf','Cluster of low-poly reeds over a damp bank patch.')
def reed(g):
 for i in range(10):
  x=g.r.uniform(-1.01,1.01);z=g.r.uniform(-.37,.37)
  g.rock(x,0,z,.22,.12,'algae')
  for j in range(3):
   h=g.r.uniform(.30,.78);p=(x+j*.046,.06,z+j*.043)
   g.tube(p,add(p,(.05,h,.05)),.012,'reed',5,.006)
   a=add(p,(.013,h*.51,.004));b=add(p,(.055,h*.77,.086));g.tri(a,add(a,(.04,.025,0)),b,'grass',(0,0,1))
@asset(B,'river_short_gabion_wall','Wire Gabion Bank Wall','2.4 m basket with stone fill; place along X.')
def gabion(g):
 for i in range(11):
  for j in range(3):g.rock((i-5)*.208,j*.21,0,.158,.22,'stone' if i%3 else 'limestone',.88,1.32)
 for i in range(13):
  x=(i-6)*.201
  g.box(x,.37,.218,.021,.74,.025,'rust');g.box(x,.37,-.218,.021,.74,.025,'rust')
 for y in [.07,.25,.46,.72]:
  g.box(0,y,.22,2.43,.025,.026,'steel');g.box(0,y,-.22,2.43,.025,.026,'steel')
@asset(B,'river_precast_headwall_pair','Precast Twin-Outlet Headwall','Concrete with two visual open outlet tubes. No flow simulation.')
def outfall(g):
 g.box(0,.115,0,2.45,.23,1.09,'cement')
 for x in [-.63,.63]:
  g.tube((x,.48,-.49),(x,.48,.62),.34,'cement',12,caps=False)
  g.tube((x,.48,.61),(x,.48,.20),.29,'stone',12,caps=False)
 for x in [-1.15,0,1.15]:
  g.box(x,.491,0,.18,.60,1.08,'cement')
 g.box(0,.84,0,2.50,.15,1.06,'cement')
@asset(B,'river_box_footbridge_deck','Timber Footbridge Deck','4.2 m deck along Z; static scenery, custom collision needed to walk.')
def bridge(g):
 for i in range(18):
  z=(i-8.5)*.233;g.box(0,.27,z,1.78,.105,.226,'wood' if i%5 else 'pale_wood')
 for x in [-.61,.61]:g.box(x,.143,0,.13,.22,4.25,'wood')
 for x in [-.85,.85]:
  for z in [-1.92,-.64,.64,1.92]:g.box(x,.70,z,.10,.92,.10,'wood')
  for y in [.79,1.15]:g.box(x,y,0,.087,.075,4.02,'pale_wood')
@asset(B,'river_flood_hazard_post','Water Level Reference Gauge','Decorative graduated gauge, not a safety device.')
def gauge(g):
 g.box(0,.07,0,.34,.14,.34,'cement')
 g.box(0,1.04,0,.095,1.80,.11,'steel')
 g.box(0,1.08,.076,.23,1.50,.042,'white')
 for i in range(13):g.box(-.01,1.75-i*.104,.104,.09+(i%2)*.051,.027,.013,'red' if i<4 else 'dark')
@asset(B,'river_silt_fence_battered','Battered Silt Fence Run','3 m along X, for construction setbacks near a bank.')
def silt(g):
 for x in [-1.5,-.5,.5,1.5]:g.box(x,.33,0,.057,.66,.066,'wood')
 for i in range(6):
  a=(i-3)*.5;b=a+.5
  g.face([(a,.011,.024),(b,.011,.024),(b,.45+((i+1)%3)*.038,.051),(a,.45+(i%3)*.038,.052)],'dark',(0,0,1))
  g.face([(a,.011,.022),(b,.011,.022),(b,.45+((i+1)%3)*.038,.049),(a,.45+(i%3)*.038,.05)],'dark',(0,0,-1))
  g.rock(a+.23,0,-.04,.14,.15,'soil',1.5,1)
@asset(S,'roadside_turnout_marker','County Turnout Marker','Reflective-look county marker with visible screw heads.')
def marker(g):
 g.box(0,.06,0,.32,.12,.34,'cement')
 g.box(0,.77,0,.082,1.45,.08,'steel')
 g.box(0,1.21,.062,.48,.28,.052,'green')
 for x in [-.13,0,.13]:g.box(x,1.21,.093,.077,.034,.012,'white')
 for x in [-.193,.193]:g.tube((x,1.21,.084),(x,1.21,.105),.019,'steel',6)
@asset(S,'roadside_snowplow_pole_pair','Twin Ditch Delineators','Place by shoulder washout, ditch edge or culvert.')
def delineate(g):
 for x,k in [(-.34,'steel'),(.34,'orange')]:
  g.box(x,.52,0,.033,1.01,.039,k)
  g.box(x,.92,.03,.063,.145,.025,'white')
  g.rock(x,.0,0,.08,.08,'gravel')
@asset(S,'roadside_bus_pullout_pad','Rural Waiting Pad','Concrete pullout with narrow timber bench; decorative only.')
def bus(g):
 g.box(0,.085,0,3.18,.17,1.33,'cement')
 for x in [-.52,.52]:
  for z in [-.32,.16]:g.box(x,.30,z,.071,.42,.069,'steel')
 g.box(0,.52,-.08,1.72,.074,.44,'wood');g.box(0,.82,-.31,1.71,.22,.06,'pale_wood')
 g.box(1.18,.66,-.37,.069,1.15,.073,'steel');g.box(1.18,1.18,-.32,.23,.25,.032,'blue')
@asset(S,'roadside_sandbag_endcap','Stacked Sandbag Endcap','Temporary road crew containment, 1.1 m wide.')
def sand(g):
 for j,n in enumerate([4,3,2]):
  for i in range(n):
   x=(i-(n-1)/2)*.29;g.rock(x,j*.11,(-1)**i*.052,.165,.17,['soil','gravel','limestone'][(i+j)%3],1.22,.85)
@asset(S,'roadside_service_bollards','Service Bollards with Footings','Two close-set bollards for equipment protection, not on carriageway.')
def bollards(g):
 for x in [-.50,.50]:
  g.box(x,.054,0,.34,.108,.34,'cement')
  g.tube((x,.10,0),(x,.91,0),.071,'yellow',10)
  g.tube((x,.88,0),(x,.97,0),.075,'orange',10,.051)
  g.tube((x,.71,0),(x,.79,0),.074,'dark',10)
@asset(S,'roadside_gate_counterweight','Service Barrier Counterweight','Industrial driveway barrier fixed in open position; no motor controls.')
def gate(g):
 g.box(0,.09,0,.43,.18,.49,'cement');g.box(0,.56,0,.25,.93,.29,'steel')
 g.tube((-.06,.88,-.07),(1.04,1.83,.03),.034,'rust',8)
 g.box(-.20,.73,-.02,.39,.25,.13,'steel')
 for i in range(5):g.tube((i*.19,.88+i*.17,0),(.10+i*.19,.97+i*.17,0),.039,'white' if i%2 else 'red',8)
@asset(S,'roadside_worn_resident_sign','Resident Lane Notice Board','Small weathered, blank board; decals can be fitted by the game.')
def notice(g):
 for x in [-.43,.43]:g.box(x,.66,-.06,.092,1.32,.09,'wood')
 g.box(0,1.09,.015,1.15,.42,.083,'wood')
 g.box(0,1.09,.067,1.04,.34,.022,'green')
 for x in [-.46,.46]:
  for y in [.95,1.23]:g.tube((x,y,.074),(x,y,.092),.012,'steel',6)
@asset(S,'roadside_gravel_turnout_wheelstop','Gravel Pullout Wheel Stops','Pair of low parking stops with graded gravel base.')
def stops(g):
 g.wedge(0,0,2.36,1.48,.067,.025,'gravel')
 for x in [-.62,.62]:
  g.box(x,.102,-.32,.93,.09,.22,'cement')
  for a in [-.31,.31]:g.box(x+a,.152,-.32,.08,.022,.16,'yellow')
def glb(g,path):
 n=len(g.v); mins=[min(p[i] for p in g.v) for i in range(3)];maxs=[max(p[i] for p in g.v) for i in range(3)]
 center=[(mins[0]+maxs[0])/2,mins[1],(mins[2]+maxs[2])/2]
 p=[tuple(row[i]-center[i] for i in range(3)) for row in g.v]
 xyz=[min(q[i] for q in p) for i in range(3)],[max(q[i] for q in p) for i in range(3)]
 colors=list(dict.fromkeys(tuple(round(c*255) for c in row[6:9]) for row in g.v))
 side=2
 while side*side<len(colors):side*=2
 pix=side*4
 places={color:((i%side+.5)/side,(i//side+.5)/side) for i,color in enumerate(colors)}
 rows=[]
 for y in range(pix):
  row=bytearray(b'\0')
  for x in range(pix):
   ii=(y//4)*side+x//4
   row.extend(colors[ii] if ii<len(colors) else (128,128,128))
  rows.append(row)
 def png_chunk(k,b):return struct.pack('>I',len(b))+k+b+struct.pack('>I',zlib.crc32(k+b))
 image=b'\x89PNG\r\n\x1a\n'+png_chunk(b'IHDR',struct.pack('>II5B',pix,pix,8,2,0,0,0))+png_chunk(b'IDAT',zlib.compress(b''.join(rows),9))+png_chunk(b'IEND',b'')
 uvs=[places[tuple(round(c*255) for c in row[6:9])] for row in g.v]
 chunks=[struct.pack('<'+'f'*n*3,*(v for row in p for v in row)),struct.pack('<'+'f'*n*3,*(v for row in g.v for v in row[3:6])),struct.pack('<'+'f'*n*2,*(v for row in uvs for v in row)),image]
 offs=0;views=[]
 for i,block in enumerate(chunks):
  view=dict(buffer=0,byteOffset=offs,byteLength=len(block))
  if i<3:view['target']=34962
  views.append(view);offs+=len(block)
 m={'asset':{'version':'2.0','generator':'Neon Foundry World Edges Generator'},'scene':0,'scenes':[{'nodes':[0]}],
 'nodes':[{'mesh':0,'name':path.stem}],'meshes':[{'primitives':[{'attributes':{'POSITION':0,'NORMAL':1,'TEXCOORD_0':2},'material':0}]}],
 'images':[{'bufferView':3,'mimeType':'image/png'}],'textures':[{'source':0,'sampler':0}],
 'samplers':[{'minFilter':9728,'magFilter':9728,'wrapS':33071,'wrapT':33071}],
 'materials':[{'name':'Landscape solid','pbrMetallicRoughness':{'metallicFactor':0.,'roughnessFactor':.91,'baseColorTexture':{'index':0}}}],
 'buffers':[{'byteLength':offs}],'bufferViews':views,'accessors':[
 {'bufferView':0,'componentType':5126,'count':n,'type':'VEC3','min':xyz[0],'max':xyz[1]},
 {'bufferView':1,'componentType':5126,'count':n,'type':'VEC3'},
 {'bufferView':2,'componentType':5126,'count':n,'type':'VEC2'}]}
 j=json.dumps(m,separators=(',',':')).encode();j+=b' '*(-len(j)%4);b=b''.join(chunks);b+=b'\0'*(-len(b)%4)
 out=struct.pack('<4sII',b'glTF',2,28+len(j)+len(b))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(b),b'BIN\0')+b
 path.write_bytes(out);return out,[round(maxs[i]-mins[i],4) for i in range(3)]
def main():
 rows=[]
 for i,(zone,id_,title,note,f) in enumerate(REG):
  g=G(3801+i*37);f(g)
  p=ROOT/'models'/zone/(id_+'.glb');p.parent.mkdir(parents=True,exist_ok=True)
  data,dimensions=glb(g,p)
  rows.append(dict(id=id_,name=title,zone=zone,file=str(p.relative_to(ROOT)),dimensions_m=dimensions,triangles=len(g.v)//3,material_surfaces=1,sha256=hashlib.sha256(data).hexdigest(),placement_notes=note))
 assert len(rows)==32
 (ROOT/'catalog.json').write_text(json.dumps(dict(title='World Edges and Roadside | Batch 03',asset_count=len(rows),axes='meters, +Y up, +Z front except repeat rails/edges along X',assets=rows),indent=2)+'\n')
 print('GENERATED',len(rows),dict(Counter(r['zone'] for r in rows)),sum(r['triangles'] for r in rows),'triangles')
if __name__=='__main__':main()
