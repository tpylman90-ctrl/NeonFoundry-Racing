"""Original Tideglass Promenade environmental kit for Neon Foundry Racing."""
import build_streetscape as kit
from build_streetscape import box, beam, wall, win, door, band, step, lamp, awning, roof_flat, furnace, overhead
from atlas_mesh import Geo, OUT, norm, add, yaw, math, np, json, csv, struct, hashlib, random, Image, ImageDraw
m=kit.m
m.PALETTE.update({
'plaster_shell':((198,190,164),.85,0),'pastel_apricot':((191,127,100),.78,0),
'pastel_mint':((115,158,149),.77,0),'pastel_iris':((130,113,144),.79,0),
'basalt':((63,74,77),.88,0),'dusk_glass':((58,84,93),.40,0),
'glass_warm':((133,111,81),.44,0),'glow_cyan':((89,190,182),.42,0),
'glow_coral':((226,116,105),.43,0),'glow_cream':((235,200,145),.41,0),
'palm_green':((61,97,62),.84,0),'palm_young':((105,132,71),.84,0),
'terrazzo':((156,149,132),.80,0),'water_visual':((54,112,120),.77,0)
})
m.SIGNS={
'hotel':('TIDEGLASS','HOTEL   /   PROMENADE','#263c44','#b8e6d9'),
'cinema':('HALCYON','PICTURE PALACE','#443441','#f4c394'),
'charge':('PALM CORNER','CHARGE   /   SERVICE','#32584f','#e4ebce'),
'roaster':('LOW RESOLVE','COFFEE   /   RECORDS','#495a66','#f3d0ae'),
'outboard':('OUTBOARD','CUSTOMS   /   BAY 04','#3b5155','#bce4d4'),
'tower':('MARISOL','RESIDENCES','#4f5565','#e4dae0'),
'pool':('SEAFOAM','PUBLIC BATHS','#435977','#e4e8cf'),
'market':('TIDEGLASS','NIGHT MARKET','#514151','#f4c79a'),
'club':('VESPER','ARCADE','#554052','#efb6ac'),
'police':('PROMENADE','VISITOR INFORMATION','#3f6065','#e3e4cb'),
'ferry':('SOUTH LANDING','FERRY EXCHANGE','#3e555c','#e9d6ac'),
'paper':('EVENING EDITION','LOCAL NEWS   /   NFR','#555855','#ebd7a9'),
'park':('PALM WALK','WATERFRONT DISTRICT','#4c675d','#f0e1c4'),
'parking':('PROMENADE','PUBLIC PARKING','#435764','#eee5cf'),
'overlook':('TIDEGLASS','OVERLOOK','#3d595b','#e0dfc6')
}
m.TAGS={k:i for i,k in enumerate(list(m.PALETTE)+list(m.SIGNS))}

m.SIZE=m.SW*m.GRID
Z=['01_signature_exteriors','02_shopfronts_and_structures','03_prom_vis_street_furniture']
REG=[]
def design(zone,id_,title,role,note):
 def d(fn):REG.append((Z[zone],id_,title,role,note,fn));return fn
 return d

def rounded(w,d,r,segs=6):
 r=min(r,min(w,d)*.49)
 out=[]
 for x,z,a in [(w*.5-r,d*.5-r,0),(-w*.5+r,d*.5-r,90),(-w*.5+r,-d*.5+r,180),(w*.5-r,-d*.5+r,270)]:
  # Chords define silhouette; actual rounded bays, not clipping decals.
  for j in range(segs+1):
   a0=(a+90*j/segs)*math.pi/180
   out.append((x+r*math.cos(a0),z+r*math.sin(a0)))
 return out
def prism(g,pts,y,h,side,cap=None,cx=0,cz=0):
 p=[(x+cx,y,z+cz) for x,z in pts]
 q=[(x+cx,y+h,z+cz) for x,z in pts]
 center=sum(x for x,y,z in p)/len(p),y,sum(z for x,y,z in p)/len(p)
 center_q=(center[0],y+h,center[2])
 xlo,xhi=min(t[0] for t in p),max(t[0] for t in p)
 zlo,zhi=min(t[2] for t in p),max(t[2] for t in p)
 def cap_uv(v):
  return (.02+.96*(v[0]-xlo)/(xhi-xlo),.02+.96*(v[2]-zlo)/(zhi-zlo))
 travel=0.
 patch=2.30
 for i in range(len(p)):
  j=(i+1)%len(p)
  distance=math.dist(p[i],p[j])
  mid=norm(((p[i][0]+p[j][0])*.5-center[0],0,(p[i][2]+p[j][2])*.5-center[2]))
  offset=0.
  while offset<distance-1e-6:
   u=((travel+offset)/patch)%1.
   if u>1.-1e-7:u=0.
   sublen=min(distance-offset,(1.-u)*patch)
   finish=min(1.,u+sublen/patch)
   def xy(t,yy):
    return (p[i][0]+(p[j][0]-p[i][0])*t,yy,p[i][2]+(p[j][2]-p[i][2])*t)
   for k in range(max(1,math.ceil(h/patch))):
    y0=y+k*patch;y1=min(y+h,y0+patch)
    a=offset/distance;b=(offset+sublen)/distance
    top=.02+.96*(y1-y0)/patch
    g.quad([xy(a,y0),xy(b,y0),xy(b,y1),xy(a,y1)],side,mid,[(.02+u*.96,top),(.02+finish*.96,top),(.02+finish*.96,.02),(.02+u*.96,.02)])
   offset+=sublen
  travel+=distance
  a=[center,p[i],p[j]];b=[center_q,q[i],q[j]]
  g.tri(a,cap or side,[cap_uv(t) for t in a],(0,-1,0))
  g.tri(b,cap or side,[cap_uv(t) for t in b],(0,1,0))
def radius_box(g,x,y,z,w,h,d,r,side,cap=None):
 prism(g,rounded(w,d,r,getattr(g,'curve_steps',6)),y-h*.5,h,side,cap,x,z)
def roof(g,x,z,w,d,y,k='plaster_shell',r=.25):
 radius_box(g,x,y+.09,z,w+.20,.22,d+.20,r,k,'basalt')
 radius_box(g,x,y+.25,z,w+.29,.10,d+.29,r+.015,k,'tar')
def long_band(g,x,z,w,d,y,h,r,k):
 radius_box(g,x,y,z,w,d=d,h=h,r=r,side=k)
def glow(g,x,y,z,w,h,k='glow_cyan',d=.035):
 box(g,x,y,z,w,h,d,k,.008)
def sign(g,x,y,z,w,h,k):
 g.panel(x,y,z,w,h,k,'basalt',th=.083)
def storefront(g,w,d,y,accent,count=4,frontz=None,offset=0,sep=0,entryx=None):
 z=d*.5 if frontz is None else frontz
 xdoor=offset if entryx is None else entryx
 door(g,xdoor,y,z,1.39,2.34,accent,True)
 for j in range(count):
  x=(j-(count-1)*.5)*w/(count+.52)+offset
  if abs(x-xdoor)<1.02: continue
  win(g,x,y+1.43,z,w/(count+.92),1.67,'aluminum','dusk_glass',2,2)
def window_line(g,x,z,y,w,n,irr=1):
 for j in range(n):
  xx=x+(j-(n-1)*.5)*w/n
  win(g,xx,y,z,min(1.56,w/n*.69),1.22,'plaster_shell','glass_warm' if (j+irr)%5 in (0,1) else 'dusk_glass',2,1,.15)
def façade_fin(g,x,y,z,h,k,side='plaster_shell'):
 box(g,x,y+h*.5,z,.277,h,.36,side,.032)
 glow(g,x,y+h*.5,z+.202,.055,h*.92,k)
def awning_radius(g,x,y,z,w,d,k='pastel_mint',lit='glow_cyan'):
 radius_box(g,x,y,z,w,.27,d,.35,k,'basalt')
 glow(g,x,y-.016,z+d*.501,w*.82,.056,lit)
 radius_box(g,x,y-.16,z,w*.88,.074,d*.89,.25,'basalt')
def pier_col(g,x,z,y,h,k):
 radius_box(g,x,y+h/2,z,.40,h,.40,.081,k)
 radius_box(g,x,y+.105,z,.59,.21,.59,.12,'stone')
 radius_box(g,x,y+h-.095,z,.53,.19,.53,.09,'plaster_shell')
def side_detail(g,w,d,h,num,k='plaster_shell'):
 for side in [-1,1]:
  for s in range(num):
   z=(s-(num-1)*.5)*d/(num+.62)
   for j in range(max(1,round((h-1.65)/2.88))):
    yy=1.83+j*2.77
    win(g,side*(w*.5+.070),yy,z,1.11,1.24,k,'dusk_glass' if (s+j)%3 else 'glass_warm',2,1,rot=math.pi/2*side)
def ac_small(g,x,y,z):
 box(g,x,y+.235,z,.92,.47,.67,'aluminum',.029)
 for j in range(4):box(g,x,y+.10+j*.075,z+.35,.72,.026,.036,'basalt',.004)

@design(0,'deco_tideglass_hotel','Tideglass Hotel','hero exterior','Rounded bookend hotel and roof beacon. Face the front avenue; no interior.')
def hotel(g):
 w,d=15.6,10.6
 radius_box(g,0,.21,0,w+.4,.42,d+.44,1.91,'stone')
 radius_box(g,0,4.73,0,w,8.62,d,1.75,'plaster_shell')
 for y,k,h in [(2.98,'pastel_mint',.27),(5.70,'pastel_mint',.22),(8.09,'pastel_mint',.28),(9.13,'plaster_shell',.32)]:
  long_band(g,0,0,w+.31,d+.29,y,h,1.92,k)
 for y in [4.33,6.96]:window_line(g,0,d*.5+.065,y,11.9,7,round(y))
 side_detail(g,w,d,8.1,4)
 storefront(g,11.2,d,.39,'pastel_mint',6)
 for x in [-2.17,2.17]:façade_fin(g,x,2.79,5.52,6.36,'glow_cyan')
 awning_radius(g,0,2.83,6.03,6.05,1.73,'pastel_mint')
 sign(g,0,7.64,5.53,3.56,.68,'hotel')
 for x in [-.99,.99]:façade_fin(g,x,9.06,.03,2.29,'glow_cream','pastel_mint')
 radius_box(g,0,9.69,0,6.77,1.20,5.22,.56,'plaster_shell')
 radius_box(g,0,10.45,0,4.09,.77,3.60,.72,'pastel_mint')
 roof(g,0,0,5.44,3.74,10.85,'plaster_shell',.59)
 g.cyl(0,11.04,0,.32,.72,'aluminum',14,.09)
 g.cyl(0,11.74,0,.11,.24,'glow_coral',12,.076)
 step(g,0,5.71,5.88,1.37,2)

@design(0,'deco_halcyon_picture_palace','Halcyon Picture Palace','hero exterior','Art Deco cinema marquee and opaque poster bays. Street-facing front.')
def cinema(g):
 w,d=13.3,8.9
 radius_box(g,0,.24,0,w+.35,.48,d+.20,1.1,'stone')
 radius_box(g,0,3.16,0,w,5.42,d,1.01,'pastel_apricot')
 radius_box(g,0,6.28,-1.94,10.1,1.34,4.44,.62,'plaster_shell')
 radius_box(g,0,7.18,-2.44,6.22,.95,3.07,.48,'pastel_apricot')
 roof(g,0,0,w,d,5.84,'plaster_shell',.95)
 for x in [-5.51,-3.54,3.54,5.51]:
  façade_fin(g,x,2.91,4.51,2.92,'glow_coral','plaster_shell')
  pane='glass_warm' if x>0 else 'dusk_glass'
  win(g,x,1.68,4.51,.85,1.76,'aluminum',pane,1,2)
 for x in [-1.54,0,1.54]:door(g,x,.44,4.52,1.31,2.20,'purple',True)
 awning_radius(g,0,2.74,5.56,8.9,2.49,'pastel_iris','glow_coral')
 glow(g,0,2.43,6.12,6.23,.084,'glow_cream')
 sign(g,0,3.71,4.69,6.32,1.00,'cinema')
 for x in [-4.91,4.91]:ac_small(g,x,5.88,-1.7)
 step(g,0,4.99,8.11,1.35,2)
@design(0,'deco_marisol_residences','Marisol Residences','hero exterior','Setback apartment massing, sunshade balconies and roof deck.')
def marisol(g):
 w,d=14.1,10.1
 radius_box(g,0,.19,0,w+.29,.38,d+.30,1.2,'stone')
 radius_box(g,0,3.78,0,w,6.80,d,1.08,'pastel_iris')
 radius_box(g,.58,8.67,-1.13,11.27,3.18,7.57,.89,'plaster_shell')
 radius_box(g,2.38,11.39,-1.5,6.84,2.22,5.73,.64,'pastel_mint')
 for y in [2.82,5.75,7.25]:long_band(g,0,0,w+.29,d+.28,y,.23,1.20,'plaster_shell')
 for y in [1.70,4.42,6.34]:window_line(g,0,5.15,y,11.2,7,round(y))
 for x in [-3.65,3.65]:
  for y in [3.47,5.93]:
   radius_box(g,x,y,5.58,3.31,.18,1.41,.30,'plaster_shell')
   for a in [-1,1]:beam(g,(x+a*1.5,y,6.28),(x+a*1.5,y+.68,6.28),.031,'metal')
   beam(g,(x-1.50,y+.68,6.28),(x+1.50,y+.68,6.28),.031,'aluminum')
 for y in [8.13,9.43]:window_line(g,.58,2.74,y,8.72,5,1)
 window_line(g,2.38,1.43,11.29,5.52,4)
 side_detail(g,w,d,6.5,4)
 door(g,0,.36,5.25,1.47,2.10,'pastel_iris',True)
 sign(g,0,2.74,5.31,3.91,.49,'tower')
 roof(g,.58,-1.13,11.22,7.61,10.3,'pastel_mint',.85)
 roof(g,2.38,-1.5,6.89,5.77,12.51,'plaster_shell',.78)
 step(g,0,5.78,2.91,1.1,2)
@design(0,'deco_south_landing_exchange','South Landing Ferry Exchange','hero exterior','Civic landmark with central clock and two low arcade wings.')
def ferry(g):
 w,d=16.7,7.66
 radius_box(g,0,.19,0,w+.35,.38,d+.34,.64,'stone')
 radius_box(g,0,2.36,0,w,4.02,d,.65,'pastel_mint')
 radius_box(g,0,5.06,-.19,5.70,3.12,5.49,.76,'plaster_shell')
 roof(g,0,0,w,d,4.44,'plaster_shell',.68)
 roof(g,0,-.19,5.65,5.47,6.64,'pastel_mint',.78)
 for x in [-6.5,-4.45,4.45,6.5]:
  win(g,x,1.71,3.98,1.42,1.86,'stone','dusk_glass',2,2)
  façade_fin(g,x+.87,.51,4.01,2.66,'glow_cream','plaster_shell')
 for x in [-1.25,1.25]:door(g,x,.37,3.99,1.29,2.12,'blue',True)
 awning_radius(g,0,2.93,4.73,6.23,1.46,'pastel_mint')
 sign(g,0,3.64,4.02,5.28,.70,'ferry')
 # Static clock hand geometry, no time synchronization.
 g.tube((0,5.52,2.55),(0,5.52,2.66),.81,'basalt',24)
 g.tube((0,5.52,2.66),(0,5.52,2.69),.73,'plaster_shell',24)
 for j in range(12):
  a=j*math.tau/12
  x=.61*math.cos(a);y=5.52+.61*math.sin(a)
  g.tube((x,y,2.69),(x,y,2.715),.032,'basalt',7)
 beam(g,(0,5.52,2.716),(-.27,5.67,2.716),.032,'basalt')
 beam(g,(0,5.52,2.718),(.31,5.90,2.718),.024,'basalt')
 step(g,0,4.48,6.62,1.31,2)
@design(0,'deco_seafoam_baths','Seafoam Public Baths','building exterior','Tile-front community pool gatehouse. Enclosed doors and opaque clerestory.')
def bath(g):
 radius_box(g,0,.18,0,11.6,.36,7.2,1.22,'stone')
 radius_box(g,0,2.26,0,11.3,3.89,7.01,1.13,'pastel_mint')
 roof(g,0,0,11.3,7.01,4.19,'plaster_shell',1.16)
 for y,c in [(.61,'stone'),(2.58,'plaster_shell'),(3.67,'pastel_iris')]:long_band(g,0,0,11.52,7.24,y,.22,1.26,c)
 for x in [-3.63,3.63]:win(g,x,1.72,3.60,1.92,1.39,'plaster_shell','dusk_glass',3,1)
 for x in [-.86,.86]:door(g,x,.32,3.62,1.16,2.39,'blue',True)
 awning_radius(g,0,2.80,4.04,4.79,.96,'pastel_mint')
 sign(g,0,3.49,3.69,4.22,.53,'pool')
 step(g,0,3.99,4.51,1.03,2)
@design(0,'deco_promenade_parking_arcade','Promenade Parking Arcade','building exterior','Two levels with open-looking shadow bands. No parking interior or collision.')
def parking(g):
 w,d=14.2,10.15
 for y in [.18,2.71,5.33]:radius_box(g,0,y,0,w+.20,.37,d+.19,.75,'stone')
 radius_box(g,0,2.76,0,w-.31,4.61,d-.33,.72,'basalt')
 for x in [-6.56,-4.38,-2.20,0,2.20,4.38,6.56]:
  pier_col(g,x,5.09,.35,4.96,'pastel_mint')
 for y in [1.0,3.79]:
  band(g,0,y,5.14,13.85,.138,'glow_cyan',.18)
 for x in [-5.69,5.66]:
  for y in [.73,3.7]:glow(g,x,y,5.29,.74,.083,'glow_cream')
 sign(g,0,4.92,5.22,4.62,.52,'parking')
 for x in [-6.5,6.50]:lamp(g,x,2.49,5.17)
@design(0,'deco_palm_corner_charge','Palm Corner Charging Station','building exterior','Distinct streamlined forecourt canopy. Fictional charge fixtures, not gameplay.')
def charger(g):
 radius_box(g,0,.16,0,10.55,.32,8.32,.75,'stone')
 radius_box(g,-1.18,1.67,-2.15,8.19,2.82,3.90,.48,'plaster_shell')
 storefront(g,7.27,0,.26,'pastel_mint',5,frontz=-.13,offset=-1.18)
 for x in [-3.6,3.65]:
  pier_col(g,x,2.77,.25,2.95,'pastel_mint')
 awning_radius(g,0,3.17,1.85,10.68,4.44,'pastel_mint')
 g.panel(0,3.97,.87,3.83,.64,'charge','basalt',th=.093)
 for x in [-2.14,2.1]:
  radius_box(g,x,.24,2.41,1.55,.26,.74,.17,'plaster_shell')
  for z in [2.24,2.62]:
   box(g,x,1.0,z,.43,1.35,.24,'pastel_mint',.035)
   box(g,x,1.27,z+.142,.317,.263,.04,'dusk_glass',.019)
   glow(g,x,.96,z+.15,.25,.042,'glow_cyan')
@design(0,'deco_corner_outboard_customs','Outboard Customs Garage','building exterior','Fictional hover customization facade and roof vents, not connected to shop logic.')
def outboard(g):
 radius_box(g,0,.18,0,12.1,.36,6.73,.75,'stone')
 radius_box(g,0,2.22,0,11.81,3.78,6.44,.62,'basalt')
 roof(g,0,0,11.81,6.44,4.11,'pastel_mint',.68)
 for x in [-3.56,0]:
  overhead(g,x,.32,3.28,2.92,2.74,'teal','stone')
  awning_radius(g,x,3.18,3.49,3.49,.51,'pastel_mint','glow_cyan')
 door(g,4.15,.32,3.33,1.19,2.19,'blue',True)
 for x in [-5.48,2.11,5.48]:façade_fin(g,x,.42,3.40,3.42,'glow_coral','pastel_iris')
 sign(g,2.70,3.79,3.31,4.41,.54,'outboard')
 for x in [-3.61,1.42]:ac_small(g,x,4.28,-1.41)
def storefront_shell(g,w,d,h,k,accent,tag,style=0):
 radius_box(g,0,.16,0,w+.21,.32,d+.18,.48,'stone')
 radius_box(g,0,.31+h*.5,0,w,h,d,.45,k)
 roof(g,0,0,w,d,h+.33,accent,.49)
 z=d*.5+.063
 if style==0: storefront(g,w*.89,d,.31,accent,4,frontz=z)
 elif style==1:
  door(g,-w*.28,.32,z,1.25,2.24,accent,True)
  win(g,w*.16,1.72,z,w*.44,1.66,'aluminum','dusk_glass',3,2)
 else:
  for x in [-.61,.61]:door(g,x,.32,z,1.08,2.25,accent,True)
  for x in [-w*.32,w*.32]:win(g,x,1.67,z,1.28,1.76,'aluminum','glass_warm',2,2)
 for x in [-w*.46,w*.46]:façade_fin(g,x,.41,z+.08,h-.42,'glow_coral' if style==2 else 'glow_cyan','plaster_shell')
 if style==1:awning(g,0,2.71,z+.1,w*.86,.74,accent,True)
 else:awning_radius(g,0,2.68,z+.54,w*.89,1.02,accent,'glow_coral' if style==2 else 'glow_cyan')
 sign(g,0,h-.02,z+.097,w*.60,.51,tag)
 step(g,0,z+.44,w*.76,.90,2)

@design(1,'deco_low_resolve_records','Low Resolve Coffee & Records','building exterior','Warm one-story walk-up next to larger hotels.')
def coffee(g):
 storefront_shell(g,7.42,6.05,3.69,'pastel_apricot','pastel_mint','roaster',1)
 for z in [-1.5,.31,2.12]:win(g,3.78,1.67,z,1.31,1.44,'plaster_shell','dusk_glass',2,2,rot=math.pi*.5)
 ac_small(g,2.19,4.12,-1.36)
@design(1,'deco_vesper_arcade','Vesper Arcade','building exterior','Inset dark glazing, coral fins, and distinct night sign. No interior.')
def arcade(g):
 storefront_shell(g,8.6,6.61,3.88,'pastel_iris','purple','club',2)
 radius_box(g,0,4.42,-.92,6.77,.82,3.91,.67,'pastel_iris')
 roof(g,0,-.92,6.77,3.91,4.84,'plaster_shell',.67)
 glow(g,0,4.36,1.052,4.70,.10,'glow_coral')
@design(1,'deco_palm_walk_visitors','Palm Walk Visitor Center','building exterior','Lighter civic storefront with shaded side deck.')
def visitors(g):
 storefront_shell(g,7.17,5.5,3.37,'plaster_shell','pastel_mint','police',0)
 for z in [-1.61,0,.86]:win(g,3.65,1.48,z,1.04,1.54,'plaster_shell','dusk_glass',2,1,rot=math.pi*.5)
 radius_box(g,3.50,.19,.50,2.89,.38,4.69,.49,'stone')
 for z in [-1.48,2.30]:pier_col(g,4.68,z,.30,2.43,'pastel_mint')
 awning_radius(g,4.19,2.74,.48,1.55,4.37,'pastel_mint')
@design(1,'deco_corner_balcony_module','Corner Balcony & Ribbon Window','facade insert','Opaque glazing, corner radius and sun band. Mount on a matching shell.')
def balcony(g):
 radius_box(g,0,1.49,0,4.47,2.98,.64,.27,'pastel_iris')
 win(g,-.78,1.75,.39,2.22,1.29,'plaster_shell','dusk_glass',3,1)
 for y in [.50,2.47,2.68]:radius_box(g,.28,y,.51,4.19,.16,1.32,.56,'plaster_shell')
 for x in [-1.57,2.13]:
  beam(g,(x,.55,1.13),(x,1.10,1.13),.035,'metal')
 beam(g,(-1.52,1.10,1.13),(2.11,1.10,1.13),.031,'aluminum')
 glow(g,.26,2.64,1.16,3.39,.041,'glow_coral')
@design(1,'deco_promenade_double_shop_bay','Split-Reveal Shop Bay','facade insert','Independent inset doors and display windows; place in a plain shell.')
def shop_bay(g):
 radius_box(g,0,1.72,0,6.94,3.44,.42,.13,'plaster_shell')
 for x in [-2.1,2.1]:win(g,x,1.52,.244,1.80,1.69,'aluminum','dusk_glass',3,2)
 for x in [-.59,.59]:door(g,x,.24,.263,1.04,2.15,'pastel_mint',True)
 awning_radius(g,0,2.81,.66,6.66,.96,'pastel_mint')
 band(g,0,3.32,.26,7.05,.15,'stone',.18)
@design(1,'deco_tideglass_market_canopy','Tideglass Night Market Canopy','structure','Open-air counter bays. Off-road placement with clear walking aisles.')
def market(g):
 radius_box(g,0,.135,0,7.40,.27,4.13,.46,'stone')
 for x in [-3.34,0,3.34]:
  for z in [-1.65,1.61]:pier_col(g,x,z,.23,2.43,'pastel_iris')
 awning_radius(g,0,2.69,0,7.66,4.21,'pastel_iris','glow_coral')
 for x in [-1.63,1.61]:
  radius_box(g,x,.68,.18,2.64,1.05,1.04,.18,'pastel_iris')
  radius_box(g,x,1.21,.19,2.77,.119,1.11,.19,'acacia')
  for j in range(3):box(g,x+(j-1)*.57,1.385,.103,.37,.23,.34,'wood' if j%2 else 'sage',.022)
 sign(g,0,3.08,2.07,2.97,.53,'market')
@design(1,'deco_quay_lifeguard_kiosk','Quay Lifeguard Kiosk','structure','Small elevated shore kiosk and viewing deck.')
def kiosk(g):
 for x in [-1.77,1.77]:
  for z in [-1.32,1.36]:pier_col(g,x,z,0,.92,'pastel_mint')
 radius_box(g,0,.98,0,4.38,.27,3.39,.56,'stone')
 radius_box(g,0,2.17,-.38,3.01,2.10,2.08,.44,'plaster_shell')
 win(g,0,2.45,.744,2.23,1.00,'aluminum','dusk_glass',3,1)
 awning_radius(g,0,3.29,-.12,3.34,2.73,'pastel_mint')
 for j in range(5):
  y=.16+j*.17;z=2.66-j*.22
  box(g,0,y,z,1.49,.112,.305,'wood',.016)
 for x in [-.76,.76]:beam(g,(x,.29,2.72),(x,1.65,1.67),.035,'aluminum')
@design(1,'deco_promenade_laundry_court','Palmsider Service Court','building exterior','Service frontage with vent and overhead doors, read from alley.')
def service(g):
 radius_box(g,0,.16,0,7.18,.32,5.21,.48,'stone')
 radius_box(g,0,1.97,0,7.0,3.30,5.0,.41,'pastel_apricot')
 roof(g,0,0,6.98,5.0,3.61,'plaster_shell',.41)
 overhead(g,-.9,.33,2.57,2.83,2.42,'pastel_mint','stone')
 door(g,2.21,.34,2.58,1.03,2.09,'pastel_iris',True)
 for x in [-2.89,2.86]:façade_fin(g,x,.45,2.61,2.64,'glow_cream','plaster_shell')
 for x in [.24,1.36]:ac_small(g,x,3.74,-1.38)

def palm(g,h,lean,k,seed=8):
 rng=random.Random(seed);rings=11;path=[]
 for j in range(rings+1):
  t=j/rings;path.append((t*t*lean,t*h,.17*t*t))
 for j in range(rings):
  t=j/rings
  g.tube(path[j],path[j+1],.17*(1-t*.55),'wood' if j%3 else 'acacia',8,.17*(1-(j+1)/rings*.55),caps=True)
 top=path[-1]
 for j in range(8):
  a=j*math.tau/8+rng.uniform(-.19,.19)
  le=h*(.38+rng.random()*.13)
  def pt(t,w):
   z=(math.cos(a)*le*t)+math.sin(a)*w
   x=(math.sin(a)*le*t)-math.cos(a)*w
   y=h*.23*math.sin(t*2.63)-t*t*h*.14
   return add(top,(x,y,z))
  for i in range(5):
   ta=i/5;tb=(i+1)/5
   for s in [-1,1]:
    aa=math.sin(math.pi*ta)*.27*s;bb=math.sin(math.pi*tb)*.24*s
    face=[pt(ta,0),pt(tb,0),pt(tb,bb),pt(ta,aa)]
    g.quad(face,k if (i+j)%3 else 'palm_young',(0,1,0))
    g.quad(face,k,(0,-1,0))
@design(2,'deco_street_palm_double','Paired Leaning Palms','prop','Two individually shaped palms in a shared planter. One opaque surface.')
def palms(g):
 for off,h,lean in [(-1.08,4.87,.49),(1.19,5.94,-.42)]:
  class Shift:
   def tube(self,a,b,*args,**kw):g.tube(add(a,(off,.18,0)),add(b,(off,.18,0)),*args,**kw)
   def quad(self,p,*args):g.quad([add(x,(off,.18,0)) for x in p],*args)
  palm(Shift(),h,lean,'palm_green',round(h*10))
 radius_box(g,0,.10,0,3.46,.20,1.43,.35,'terrazzo','soil')
@design(2,'deco_street_palm_single','Tall Street Palm','prop','Single uneven crown, ground-level origin for sidewalk or park.')
def palm2(g):palm(g,6.24,.68,'palm_green',74)
@design(2,'deco_neon_street_pylon','Two-Sided Promenade Pylon','prop','Static glow mask only. No real-time lamp.')
def pylon(g):
 radius_box(g,0,.16,0,1.32,.32,.80,.25,'stone')
 radius_box(g,0,1.72,0,1.01,2.88,.52,.20,'pastel_mint')
 for f in [-1,1]:
  g.panel(0,2.25,.30*f,.72,.90,'park','basalt',f=f,th=.036)
  for x in [-.33,.33]:glow(g,x,1.83,.31*f,.069,2.23,'glow_cyan')
 roof(g,0,0,.99,.50,3.21,'pastel_mint',.19)
@design(2,'deco_arc_lamp_pair','Twin Art Deco Street Lamp','prop','Warm lenses are emissive texture only; no actual light nodes.')
def streetlight(g):
 g.cyl(0,0,0,.22,.18,'stone',12,.18)
 g.cyl(0,.15,0,.14,.48,'pastel_mint',12,.094)
 g.cyl(0,.58,0,.059,3.16,'metal',12)
 for side in [-1,1]:
  g.cable([(0,3.34,0),(.36*side,3.68,0),(.74*side,3.77,0),(1.06*side,3.70,0),(1.16*side,3.43,0)],'metal',.040)
  g.cyl(1.16*side,3.25,0,.19,.17,'glow_cream',12,.25)
  g.cyl(1.16*side,3.42,0,.27,.13,'pastel_mint',14,.19)
@design(2,'deco_paver_corner_and_tree_grate','Promenade Corner Paver & Tree Grate','prop','Raised-radius corner plate: place only where street width supports it.')
def corner(g):
 radius_box(g,0,.09,0,4.22,.18,4.22,1.47,'terrazzo','paver')
 radius_box(g,.43,.198,.42,1.47,.044,1.47,.38,'metal','basalt')
 for x in [-.02,.19,.41,.63,.85]:
  for z in [-.01,.21,.43,.65,.87]:box(g,x,.225,z,.031,.022,.151,'aluminum',.002)
@design(2,'deco_low_bench_planter','Terrazzo Bench Planter','prop','Low plaza planter with recessed earth and planting.')
def bench(g):
 radius_box(g,0,.31,0,2.68,.62,1.15,.29,'terrazzo')
 radius_box(g,0,.627,-.23,2.35,.045,.61,.23,'soil')
 radius_box(g,0,.662,.37,2.67,.089,.38,.16,'acacia')
 rng=random.Random(91)
 for i in range(35):
  x=rng.uniform(-1.043,1.043);z=rng.uniform(-.48,-.06)
  a=(x-.03,.63,z);b=(x+.055,.72,z-.041);c=(x+rng.uniform(-.137,.18),rng.uniform(.75,1.07),z+rng.uniform(-.14,.14))
  for f in [-1,1]:g.tri([a,b,c],'sage' if i%3 else 'palm_green',None,(0,0,f))
@design(2,'deco_bollard_triplet','Promenade Bollard Row','prop','Low-visibility glows are texture only. Place off the driving lane.')
def bollards(g):
 for x in [-.93,0,.93]:
  g.cyl(x,0,0,.15,.11,'stone',11)
  g.cyl(x,.10,0,.095,.72,'pastel_mint',12,.075)
  g.cyl(x,.75,0,.094,.069,'glow_cyan',12)
  g.cyl(x,.81,0,.097,.07,'metal',12,.049)
@design(2,'deco_curved_promenade_guard','Decco Promenade Guardrail','prop','3.8 m along X; curved end returns away from the pavement.')
def guard(g):
 for x,z in [(-1.80,0),(-.86,.02),(0,.02),(.84,.02),(1.74,-.23)]:
  pier_col(g,x,z,0,.87,'pastel_mint')
 for y in [.39,.73]:
  g.cable([(-1.8,y,0),(-.84,y,.02),(0,y,.02),(.85,y,.02),(1.45,y,-.06),(1.76,y,-.25),(1.80,y,-.45)],'metal',.035)
@design(2,'deco_evening_edition_stand','Evening Edition News Stand','prop','Walk-up street vendor with folded papers and closed display.')
def paper(g):
 radius_box(g,0,.14,0,1.24,.28,.72,.22,'stone')
 radius_box(g,0,.82,0,1.18,1.19,.64,.20,'pastel_mint')
 radius_box(g,0,1.40,0,1.26,.17,.76,.18,'plaster_shell')
 win(g,0,1.10,.354,.87,.43,'aluminum','dusk_glass',2,1)
 g.panel(0,.60,.365,.81,.39,'paper','pastel_mint')
 for j in range(5):box(g,(j-2)*.14,1.509,.064,.132,.058,.24,'cream',.008)
@design(2,'deco_public_bus_canopy','Streamline Bus Shelter','prop','Opaque rear panels and continuous curved canopy; no timetable logic.')
def transit(g):
 radius_box(g,0,.14,0,4.42,.28,1.52,.39,'stone')
 for x in [-1.86,1.86]:
  for z in [-.59,.55]:pier_col(g,x,z,.26,2.21,'pastel_mint')
 for x in [-1.17,0,1.17]:
  win(g,x,1.43,-.60,1.08,1.49,'aluminum','dusk_glass',1,1)
 awning_radius(g,0,2.51,0,4.61,1.62,'pastel_mint')
 radius_box(g,0,.72,-.26,3.42,.093,.41,.18,'acacia')
@design(2,'deco_shore_stair_with_landing','Shore Stair and Landing','prop','Visual sidewalk-to-boardwalk transition; placement kit leaves water behavior alone.')
def shore(g):
 radius_box(g,0,.54,-1.28,3.03,1.08,1.68,.23,'stone')
 for i in range(7):
  y=.073+i*.152;z=1.54-i*.296
  box(g,0,y*.5,z,2.89,max(.12,y),.318,'terrazzo',.014)
 for x in [-1.41,1.41]:
  for i in [0,3,6]:
   y=.073+i*.152;z=1.54-i*.296
   beam(g,(x,y,z),(x,y+.79,z),.038,'metal')
  beam(g,(x,.87,1.63),(x,1.82,-.45),.039,'aluminum')
@design(2,'deco_promenade_round_lookout','Round Promenade Overlook','structure','Rounded visual platform; add custom ground support before placing a player over water.')
def lookout(g):
 g.cyl(0,0,0,2.18,.39,'stone',28)
 g.cyl(0,.39,0,2.24,.134,'terrazzo',28)
 for j in range(13):
  a=(j/12*1.50+.25)*math.pi
  x=2.08*math.cos(a);z=2.08*math.sin(a)
  g.cyl(x,.51,z,.053,.92,'pastel_mint',8)
 for y in [.85,1.42]:
  g.cable([(2.08*math.cos((i/20*1.50+.25)*math.pi),y,2.08*math.sin((i/20*1.50+.25)*math.pi)) for i in range(21)],'aluminum',.032)
 g.panel(0,1.03,-1.38,1.47,.49,'overlook','basalt')

class Near(Geo):
 def box(self,c,s,k,r=0,t=0):
  # Small mullions, edge strips and hardware read from material lines. Reserve
  # geometry bevels for the player's eye-level silhouettes, not 5 mm highlights.
  use=r if r>=.027 and min(s)>=.14 else 0.
  super().box(c,s,k,use,t)
class Distance(Geo):
 curve_steps=3
 def box(self,c,s,k,r=0,t=0):super().box(c,s,k,0,t)
 def tube(self,a,b,r,k,n=12,r2=None,inner=0,caps=True):super().tube(a,b,r,k,min(n,9),r2,inner,caps)

def glb(g,d,vectors,atlas_files):
 vs=np.asarray(g.vertices,dtype='<f4'); assert len(vs)<65535,(d["id"],len(vs))
 pivot=np.asarray(vectors,dtype='<f4');vs[:,:3]-=pivot
 low=vs[:,:3].min(0);hi=vs[:,:3].max(0)
 buf=bytearray();view=[]
 def push(b,target):
  buf.extend(b'\0'*(-len(buf)%4));idx=len(view);view.append({'buffer':0,'byteOffset':len(buf),'byteLength':len(b),'target':target});buf.extend(b);return idx
 for a,b in [(0,3),(3,6),(6,8)]:push(np.ascontiguousarray(vs[:,a:b]).tobytes(),34962)
 push(np.asarray(g.indices,dtype='<u2').tobytes(),34963);buf.extend(b'\0'*(-len(buf)%4))
 assert len(g.indices)%3==0
 uses_glow=any(k in EMIT for k in g.surface_types)
 mat={'name':'Tideglass atlas with baked accents' if uses_glow else 'Tideglass shared opaque atlas','pbrMetallicRoughness':{'baseColorTexture':{'index':0},'metallicRoughnessTexture':{'index':1}},'normalTexture':{'index':2,'scale':.36},'occlusionTexture':{'index':1,'strength':.30}}
 if uses_glow:mat.update(emissiveTexture={'index':3},emissiveFactor=[.74,.74,.74])
 tx=atlas_files if uses_glow else atlas_files[:3]
 doc={'asset':{'version':'2.0','generator':'Neon Foundry original Tideglass Promenade meshes'},'scene':0,'scenes':[{'nodes':[0]}],
  'nodes':[{'name':d['name'],'mesh':0,'extras':{'id':d['id'],'units':'meters','forward':'+Z'}}],
  'meshes':[{'primitives':[{'attributes':{'POSITION':0,'NORMAL':1,'TEXCOORD_0':2},'indices':3,'material':0}]}],
  'materials':[mat],'samplers':[{'magFilter':9729,'minFilter':9987,'wrapS':33071,'wrapT':33071}],
  'textures':[{'source':i,'sampler':0} for i in range(len(tx))],'images':[{'uri':'atlas/'+f} for f in tx],
  'buffers':[{'byteLength':len(buf)}],'bufferViews':view,
  'accessors':[{'bufferView':i,'componentType':5126 if i<3 else 5123,'count':len(vs) if i<3 else len(g.indices),'type':['VEC3','VEC3','VEC2','SCALAR'][i]} for i in range(4)]}
 doc['accessors'][0].update(min=low.tolist(),max=hi.tolist())
 j=json.dumps(doc,separators=(',',':')).encode();j+=b' '*(-len(j)%4)
 b=struct.pack('<4sII',b'glTF',2,28+len(j)+len(buf))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(buf),b'BIN\0')+buf
 p=OUT/'models'/(d['id']+'.glb');p.write_bytes(b)
 d.update(file=str(p.relative_to(OUT)),triangles=len(g.indices)//3,vertices=len(vs),surfaces=1,texture_mode='shared PBR atlas',emissive_mask=uses_glow,dimensions_m=[round(b,4) for b in (hi-low).tolist()],center_shift_m=[round(float(x),4) for x in ((hi+low)*.5).tolist()],sha256=hashlib.sha256(b).hexdigest(),bytes=len(b))

EMIT={'glow_cyan':(139,241,210),'glow_coral':(255,119,114),'glow_cream':(255,220,163),
      'hotel':(22,75,67),'cinema':(82,37,41),'club':(80,39,51),'charge':(34,77,61),'market':(57,37,59),'ferry':(40,56,64)}
def maps():
 (OUT/'models'/'atlas').mkdir(parents=True,exist_ok=True)
 tex=m.atlas()
 names=['foundry_iv_base_color.jpg','foundry_iv_metallic_roughness.png','foundry_iv_normal.png']
 for (b,_),n in zip(tex,names):(OUT/'models'/'atlas'/n).write_bytes(b)
 em=Image.new('RGB',(m.SIZE,m.SIZE),(0,0,0));d=ImageDraw.Draw(em)
 for key,rgb in EMIT.items():
  if key not in m.TAGS:continue
  i=m.TAGS[key];x=i%m.GRID*m.SW;y=i//m.GRID*m.SW
  d.rectangle((x+2,y+2,x+m.SW-3,y+m.SW-3),fill=rgb)
 em.save(OUT/'models'/'atlas'/'tideglass_emissive.png',optimize=True)
 # m.atlas writes standalone working copies; avoid duplicating the maps in the pack.
 for n in names:(OUT/'atlas'/n).unlink()
 try:(OUT/'atlas').rmdir()
 except OSError:pass
 return names+['tideglass_emissive.png']

if __name__=='__main__':
 keys=set()
 m.GRID=16;m.SIZE=16*m.SW
 for _,_,_,_,_,recipe in REG:
  geom=Near();recipe(geom);keys.update(geom.surface_types)
 m.GRID=8;m.SIZE=8*m.SW
 m.PALETTE={k:v for k,v in m.PALETTE.items() if k in keys}
 m.SIGNS={k:v for k,v in m.SIGNS.items() if k in keys}
 m.TAGS={k:i for i,k in enumerate(list(m.PALETTE)+list(m.SIGNS))}
 assert len(m.TAGS)==len(keys)<=64,(len(m.TAGS),len(keys),keys-set(m.TAGS))
 textures=maps();assets=[];lod=[]
 for zone,id_,name,type_,note,recipe in REG:
  g=Near();recipe(g)
  p=np.asarray(g.vertices)[:,:3]; lo=p.min(0);hi=p.max(0);pivot=((lo[0]+hi[0])*.5,lo[1],(lo[2]+hi[2])*.5)
  base={'zone':zone,'id':id_,'name':name,'role':type_,'usage':note}
  glb(g,base,pivot,textures);assets.append(base)
  if type_ in ('hero exterior','building exterior'):
   cheap=Distance();recipe(cheap)
   saved=1-(len(cheap.indices)/len(g.indices))
   if saved>.27:
    b={'zone':zone,'id':id_+'_lod1','name':name+' (distance)','role':'distance companion','usage':'Pair with '+id_+' using the same placement transform.','variant_of':id_,'triangle_reduction_pct':round(100*saved,1)}
    glb(cheap,b,pivot,textures);lod.append(b)
 (OUT/'catalog.json').write_text(json.dumps({'title':'Tideglass Promenade | Batch 04','designs':len(assets),'asset_count':len(assets+lod),'distance_count':len(lod),'assets':assets+lod},indent=2,ensure_ascii=False)+'\n')
 print('TIDEGLASS_BUILD',len(assets),'primary',len(lod),'distance companions;',len(m.TAGS),'used material swatches')
