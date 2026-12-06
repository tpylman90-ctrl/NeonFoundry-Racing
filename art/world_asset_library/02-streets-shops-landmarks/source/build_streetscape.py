import atlas_mesh as m
from atlas_mesh import Geo, OUT, add, sub, mul, norm, yaw, length, math, json, csv, random, Counter
m.PALETTE.update({
'brick':((155,91,66),.90,0),'darkbrick':((105,74,62),.91,0),'pale_brick':((178,159,132),.94,0),
'stone':((167,159,135),.92,0),'clapboard':((161,163,142),.83,0),'roof_tile':((112,83,68),.93,0),
'paver':((131,121,103),.96,0),'stucco':((184,165,132),.90,0),'mint':((108,142,126),.70,0),'purple':((89,73,99),.79,0)})
m.SIGNS={
'mercantile':('MERCANTILE','PRAIRIE COLONIES','#52574b','#e9dcc0'),
'diner':('BLUE MILE','DINER   /   EXIT 09','#365569','#f5d9b6'),
'feed':('PRAIRIE CO-OP','FEED   /   SUPPLY','#5c4938','#ebdab2'),
'pharmacy':('LE V E E','PHARMACY','#43594d','#e9e7cc'),
'coffee':('SLOW CURRENT','COFFEE   /   ROASTERS','#3a4c4e','#edd0a6'),
'cinema':('TRINITY','PICTURE HOUSE','#4c3b42','#f8dca4'),
'clinic':('NORTH BELT','COMMUNITY CLINIC','#4e6462','#e7e8d4'),
'rail':('STOCKYARD','INTERMODAL SERVICE','#48524f','#dec194'),
'workshop':('NORTH DOCK','MACHINE WORKS','#455154','#debd85'),
'boathouse':('ELM LANDING','BOATHOUSE','#456054','#f4e1b8'),
'bait':('ELM SHORE','BAIT & TACKLE','#6a4e3c','#efddb1'),
'motel':('RESERVOIR','MOTOR COURT','#50616a','#fee4b6'),
'fire':('STATION 04','FIRE & RESCUE','#773f36','#f4ddae'),
'books':('PAPER RIVER','BOOKS & PRINT','#554d59','#f0dbbb'),
'paint':('PRISM','FINISH STUDIO','#4d4764','#efdfcb'),
'decor':('BAY & BEAM','HOME   /   WORKSHOP','#465647','#ead9b3'),
'craft':('TALON','MOTORS','#39474d','#eddbb0'),
'upgrades':('FORGE','DYNAMICS','#4e4c42','#f5d08b'),
'courier':('FOUNDRY POST','PARCELS  /  ROUTE 7','#485568','#e9dfc2'),
'trail':('ELM TRAIL','SHORE PATH','#59715f','#f3ecce'),
'station':('NORTH BELT','COMMUTER STATION','#45595d','#e3e1c9'),
'pool':('PUBLIC POOL','SUMMER HOURS','#576e6d','#e9dfc1')}
m.TAGS={k:i for i,k in enumerate(list(m.PALETTE)+list(m.SIGNS))}
assert len(m.TAGS)<=64
Z=['01_prairie_colonies','02_trinity_and_north_belt','03_stockyard_freight','04_elm_reservoir','05_facades_and_side_streets']
ZONE={x:i for i,x in enumerate(Z)}
REG=[]
def use(zone,id_,name,kind,note,fn):
 REG.append((Z[zone],id_,name,kind,note,fn))
def register(zone,id_,name,kind,note):
 def wrap(fn):use(zone,id_,name,kind,note,fn);return fn
 return wrap
def box(g,x,y,z,w,h,d,k,bevel=.0,t=0):g.box((x,y,z),(w,h,d),k,bevel,t)
def beam(g,a,b,w,k,n=8):g.tube(a,b,w,k,n)
def wall(g,c,s,k,units=2.2):
 # Tile the geometry's material coordinates in physically sized strips,
 # without adding alpha or a material surface for each wall or trim piece.
 half=[v*.5 for v in s]
 for axis,u,v in [(0,2,1),(1,0,2),(2,0,1)]:
  for sign in [-1,1]:
   n=[0,0,0];n[axis]=sign
   a=max(1,math.ceil(s[u]/units));b=max(1,math.ceil(s[v]/units))
   for i in range(a):
    for j in range(b):
     def pt(q,r):
      p=[0,0,0];p[axis]=half[axis]*sign;p[u]=-half[u]+s[u]*q/a;p[v]=-half[v]+s[v]*r/b
      return add(c,p)
     g.quad([pt(i,j),pt(i+1,j),pt(i+1,j+1),pt(i,j+1)],k,n)
def win(g,x,y,z,w,h,trim='stone',glass='glass',cols=2,rows=2,reveal=.13,rot=0):
 # Window geometry can be placed on any wall; glazing is dark, fully opaque.
 def layer(dx,dy,dz,ww,hh,dd,k,r=.011):
  g.box(add((x,y,z),yaw((dx,dy,dz),rot)),(ww,hh,dd),k,r,rot)
 layer(0,0,0,w+.17,h+.17,reveal,trim,.021)
 layer(0,0,reveal*.62,w,h,.06,'dark',.010)
 for i in range(cols):
  for j in range(rows):
   dx=(i-(cols-1)/2)*w/cols;dy=(j-(rows-1)/2)*h/rows
   layer(dx,dy,reveal*.87,w/cols-.057,h/rows-.055,.025,glass,.004)
 if trim!='aluminum':
  layer(0,-.52*h-.06,reveal*.37,w+.27,.094,.25,trim,.014)
def door(g,x,y,z,w,h,k='wood',sidelight=False):
 box(g,x,y+h/2,z,w+.19,h+.15,.13,'stone',.023)
 box(g,x,y+h/2,z+.092,w,h,.074,k,.024)
 if sidelight:
  box(g,x,y+h*.64,z+.14,w*.77,h*.49,.034,'glass',.016)
  box(g,x,y+h*.64,z+.158,.047,h*.49,.012,'metal',.004)
 beam(g,(x+w*.32,y+h*.43,z+.14),(x+w*.32,y+h*.54,z+.14),.026,'aluminum')
def band(g,x,y,z,w,h,k='stone',d=.21):
 box(g,x,y,z,w,h,d,k,.021)
def step(g,x,z,w,d,n=2):
 for j in range(n):
  dd=d*(1-j/(n+1))
  box(g,x,.088+j*.158,z-.48*(d-dd),w,.177,dd,'concrete',.015)
def lamp(g,x,y,z):
 beam(g,(x,y,z),(x,y,z+.22),.025,'metal')
 g.cyl(x,y-.145,z+.22,.087,.12,'amber',10)
 g.cyl(x,y-.042,z+.22,.137,.063,'dark',10,.122)
def awning(g,x,y,z,w,d,k='burgundy',stripes=False):
 n=max(4,round(w/.38))
 for j in range(n):
  a=x-w/2+j*w/n;b=a+w/n
  key='cream' if stripes and j%3==0 else k
  g.quad([(a,y+.32,z),(b,y+.32,z),(b,y,z+d),(a,y,z+d)],key,(0,1,0))
  g.quad([(a,y,z+d),(b,y,z+d),(b,y-.24,z+d),(a,y-.24,z+d)],key,(0,0,1))
  g.quad([(a,y+.31,z),(b,y+.31,z),(b,y-.013,z+d),(a,y-.013,z+d)],key,(0,-1,0))
 for q in [-.47,.47]:beam(g,(x+w*q,y-.02,z),(x+w*q,y-.055,z+d),.023,'rawmetal')
def brickpil(g,x,y,z,h,k='brick',w=.34):
 wall(g,(x,y+h/2,z),(w,h,.35),k,1.55)
 band(g,x,y+h-.08,z,w+.095,.16,'stone',.42)
def roof_flat(g,w,d,y,k='tar',parapet='stone',x=0,z=0):
 wall(g,(x,y,z),(w+.15,.132,d+.16),k,3.1)
 for s in [-1,1]:
  wall(g,(x,y+.16,z+s*d/2),(w+.25,.32,.22),parapet,2.8)
  wall(g,(x+s*w/2,y+.16,z),(.22,.32,d),parapet,2.8)
  band(g,x,y+.36,z+s*d/2,w+.28,.10,parapet,.26)
def furnace(g,x,y,z,w=.94,h=.46,d=.71):
 box(g,x,y+h/2,z,w,h,d,'metal',.025)
 for j in range(5):box(g,x,y+.075+j*h*.165,z+d*.52,w*.84,.038,.027,'rawmetal',.004)
 box(g,x,y+h+.045,z,w*1.07,.09,d*1.06,'aluminum',.013)
def overhead(g,x,y,z,w,h,k='corrugate',frame='stone'):
 box(g,x,y+h/2,z,w+.27,h+.20,.174,frame,.027)
 for j in range(max(7,round(h/.22))):
  count=max(7,round(h/.22)); yy=y+(j+.5)*h/count
  box(g,x,yy,z+.12,w,h/count-.018,.077,k if j%7 else 'metal',.004)
 for dx in [-w*.52,w*.52]:box(g,x+dx,y+h/2,z+.123,.096,h,.095,'rawmetal',.009)
def blade(g,x,y,z,tag,w=.66,h=.65):
 beam(g,(x,y+.20,z),(x,y+.20,z+.59),.045,'metal')
 g.panel(x,y-.08,z+.57,w,h,tag,'dark')
def shell(g,w,d,h,k='brick',x=0,z=0,y=0,base='stone'):
 box(g,x,y+.18,z,w+.16,.36,d+.13,base,.035)
 wall(g,(x,y+h/2+.34,z),(w,h,d),k,2.25)
def row_shop(g,width,depth,height,tag,brick='brick',trim='stone',color='teal',pattern=0,x=0,z=0):
 shell(g,width,depth,height,brick,x,z)
 f=z+depth/2
 for a in [-.49,.49]:brickpil(g,x+a*width,.35,f+.09,height-.13,brick,.41)
 band(g,x,.58,f+.08,width,.24,trim,.18)
 band(g,x,2.68,f+.095,width,.29,trim,.19)
 if pattern in [1,3]:
  door(g,x-width*.30,.33,f+.04,1.19,2.14,color,True)
  win(g,x+width*.16,1.43,f+.02,width*.51,1.60,trim,'glass',3,2)
 else:
  xdoor=x if pattern==2 else x+width*.33
  door(g,xdoor,.33,f+.04,1.2,2.13,color,True)
  if pattern==2:
   for a in [-.29,.29]:win(g,x+a*width,1.44,f+.02,width*.28,1.62,trim,'glass',2,2)
  else:win(g,x-width*.13,1.5,f+.02,width*.52,1.62,trim,'glass',3,2)
 if pattern in [0,1,3]:
  awning(g,x,2.74,f+.10,width*.90,.73,color,pattern in [0,3])
 if pattern in [0,2,3]:g.panel(x,3.34,f+.12,width*.74,.54,tag,'dark')
 else:blade(g,x-width*.38,3.24,f+.12,tag,1.10,.66)
 for a in [-.40,.40]:lamp(g,x+a*width,2.86,f+.14)
 if height>5.:
  band(g,x,3.88,f+.09,width,.19,trim,.22)
  num=max(3,round(width/2.2))
  for i in range(num): 
   xx=x+(i-(num-1)*.5)*width/(num+.45)
   win(g,xx,4.95,f+.02,1.16,1.47,trim,'glass',2,2)
 roof_flat(g,width,depth,height+.35,'tar',brick,x,z);step(g,x,f+.44,width*.90,.90,2)
def porch(g,x,z,w,d,top=2.7,k='wood',roof='corrugate'):
 box(g,x,.22,z,w,.44,d,'wood',.034)
 for a in [-.43,.43]:
  for b in [-.36,.40]:
   box(g,x+a*w,top*.51,z+b*d,.13,top,.15,k,.024)
 box(g,x,top,z,w+.23,.14,d+.20,roof,.027)
 for a in [-.38,.38]: 
  beam(g,(x+a*w,.75,z+d*.49),(x+a*w,1.09,z+d*.49),.03,'wood')
 step(g,x,z+d*.63,w*.52,1.03,3)
def truss_gable(g,x,z,w,d,wall_y,rise,k='corrugate'):
 g.roof(w,d,wall_y,rise,k,x,z)
 for f in [-1,1]:
  for a in [-1,1]:
   beam(g,(x,wall_y+rise,z+f*(d*.5+.018)),(x+a*w*.51,wall_y,z+f*(d*.5+.018)),.035,'metal')
  band(g,x,wall_y-0.014,z+f*d*.51,w+.03,.11,'aluminum',.15)

@register(0,'street_prairie_mercantile','Prairie Mercantile','building','Timber porch and false front. Exterior only.')
def prairie_mercantile(g):
 shell(g,9.4,6.2,3.2,'clapboard')
 truss_gable(g,0,0,9.8,6.55,3.52,1.37,'corrugate')
 wall(g,(0,3.93,3.16),(9.50,1.12,.28),'clapboard',2.1)
 band(g,0,4.51,3.26,9.72,.16,'wood',.31)
 g.panel(0,3.94,3.33,4.41,.69,'mercantile','wood')
 for x in [-2.79,2.71]:win(g,x,1.56,3.15,2.22,1.44,'wood','glass',3,2)
 door(g,0,.36,3.18,1.21,2.09,'teal',True);porch(g,0,3.93,8.76,1.76,2.75,'wood')
 for x in [-3.53,3.73]:lamp(g,x,2.64,3.17)
@register(0,'street_blue_mile_diner','Blue Mile Roadside Diner','building','Low aluminum diner with curved entry band and roadside pylon.')
def diner(g):
 shell(g,12.3,6.25,2.82,'pale_brick')
 for x in [-4.2,-1.96,1.96,4.2]:win(g,x,1.62,3.17,1.87,1.56,'aluminum','glass',2,2)
 door(g,0,.36,3.19,1.31,2.13,'blue',True)
 roof_flat(g,12.3,6.25,3.19,'tar','aluminum')
 for yy,k,h in [(2.96,'blue',.23),(2.72,'aluminum',.10),(.60,'blue',.18)]:
  band(g,0,yy,3.28,12.57,h,k,.292)
 awning(g,0,2.49,3.23,3.27,1.01,'blue',True)
 step(g,0,3.66,3.29,.91,2)
 box(g,5.39,1.94,3.67,.156,3.86,.17,'metal',.015)
 g.panel(5.39,3.97,3.69,1.75,.96,'diner','blue')
 furnace(g,-3.9,3.33,-1.14)
@register(0,'street_coop_feed_store','Prairie Co-op Feed Store','building','Granary shop with working-looking loading door and bulk bin.')
def coop(g):
 shell(g,10.9,7.5,3.7,'siding')
 truss_gable(g,0,0,11.22,7.89,4.01,1.2,'corrugate')
 overhead(g,-2.53,.31,3.80,3.06,2.61,'ruststeel','wood')
 door(g,2.08,.31,3.82,1.14,2.13,'wood',True)
 win(g,3.92,1.5,3.83,1.33,1.28,'wood','glass',2,2)
 g.panel(0,3.53,3.84,3.81,.56,'feed','wood')
 porch(g,2.63,4.60,4.49,1.38,2.72,'ruststeel','corrugate')
 for x,z in [(-5.98,-.7),(-7.48,-.8)]:
  g.cyl(x,.1,z,.70,3.65,'corrugate',16);g.cyl(x,3.75,z,.74,.38,'aluminum',16,.43)
  for y in [.46,1.59,2.76]:g.cyl(x,y,z,.73,.077,'ruststeel',16)
@register(0,'street_prarie_l_shape_farmhouse','L-Shaped Farmhouse','building','Residential shell with offset porch and utility chimney.')
def farm(g):
 shell(g,8.9,6.,3.05,'clapboard',x=.3)
 shell(g,3.84,3.99,2.58,'clapboard',x=-1.95,z=-2.72)
 truss_gable(g,.3,0,9.31,6.40,3.41,1.48,'roof_tile')
 truss_gable(g,-1.95,-2.73,4.19,4.22,2.93,.74,'roof_tile')
 for x in [-2.45,.1,3.34]:win(g,x,1.80,3.08,1.24,1.48,'cream','glass',2,2)
 door(g,1.73,.36,3.10,1.00,2.00,'sage',True)
 porch(g,.90,3.78,5.84,1.71,2.73,'cream')
 wall(g,(3.62,3.72,-.82),(.77,2.24,.81),'darkbrick',1.3)
 box(g,3.62,4.89,-.82,.91,.20,.95,'stone',.025)
@register(0,'street_prairie_pump_coop','Prairie Irrigation Pump House','building','Water utility landmark, decorative infrastructure.')
def pump(g):
 shell(g,5.45,4.3,2.8,'stone')
 truss_gable(g,0,0,5.81,4.62,3.12,.89,'corrugate')
 overhead(g,.3,.33,2.21,1.83,2.13,'metal')
 win(g,-1.62,1.52,2.22,.88,.84,'aluminum','glass',2,1)
 for x in [3.24,4.51]:
  g.cyl(x,.035,.58,.51,2.34,'sage',16)
  g.cyl(x,2.35,.58,.51,.28,'aluminum',16,.31)
  for y in [.30,1.16,2.15]:g.cyl(x,y,.58,.53,.066,'metal',16)
 for x in [3.24,4.51]:
  g.cable([(x,1.34,.54),(x,1.34,1.36),(x,.38,1.39),(2.78,.38,1.39)],'metal',.068)
@register(0,'street_courier_cottage_post','Prairie Parcel Post','building','Small postal annex with parcel hatch, walk-up steps and sign.')
def post(g):
 shell(g,6.8,4.2,3.17,'pale_brick')
 roof_flat(g,6.81,4.21,3.52,'tar','stone')
 g.panel(0,3.06,2.26,3.80,.56,'courier','blue')
 door(g,-1.81,.33,2.20,1.09,2.20,'blue',True)
 win(g,1.13,1.56,2.23,2.70,1.40,'stone','glass',3,2)
 band(g,1.19,.69,2.38,2.94,.116,'stone',.42)
 awning(g,0,2.51,2.20,6.52,.63,'blue')
 step(g,-1.81,2.70,2.03,.92,2)
 for x in [-2.72,2.72]:lamp(g,x,2.64,2.20)
@register(0,'street_roadside_storm_cellar','Storm Cellar and Vent','prop','Rural yard utility; no enterable underground space.')
def cellar(g):
 box(g,0,.129,0,3.24,.257,2.67,'stone',.075)
 for j in range(6):
  z=-.87+j*.296;y=.37-j*.034
  box(g,0,y,z,2.61,.113,.36,'metal',.021)
 for x in [-1.3,1.3]:
  beam(g,(x,.55,-1.08),(x,.25,1.06),.061,'stone')
 beam(g,(-.66,.40,1.03),(.65,.40,1.03),.031,'aluminum')
 g.cyl(-1.10,.44,-.84,.077,.74,'ruststeel',12)
 g.cyl(-1.10,1.15,-.84,.171,.071,'aluminum',12,.077)
@register(0,'street_elevated_farm_tank','Elevated Farm Water Tank','landmark','A distinct rural skyline silhouette; not an operating water system.')
def farm_tank(g):
 for x in [-1.05,1.05]:
  for z in [-1.05,1.05]:
   box(g,x,.104,z,.41,.208,.40,'stone',.033)
   beam(g,(x,.21,z),(x*.82,4.68,z*.82),.093,'ruststeel')
 for z in [-1.,1.]:
  for a in [-1,1]:beam(g,(a,.56,z),(-a*.82,4.04,z*.84),.048,'metal')
 g.cyl(0,4.52,0,1.01,.40,'metal',16,1.42)
 g.cyl(0,4.92,0,1.42,1.81,'sage',20)
 for y in [5.10,5.91,6.60]:g.cyl(0,y,0,1.455,.087,'ruststeel',20)
 g.cyl(0,6.69,0,1.465,.54,'aluminum',20,.52)
 for x in [-.19,.19]:beam(g,(x,.11,1.13),(x,5.02,1.13),.026,'rawmetal')
 for j in range(16):beam(g,(-.19,.30+j*.299,1.14),(.19,.30+j*.299,1.14),.019,'rawmetal')
@register(0,'street_wash_line_fence_gate','Yard Gate with Clothes Pole','prop','Place from the shoulder facing a residential lot.')
def yard_gate(g):
 for x in [-1.32,.45,1.31]:
  box(g,x,.68,0,.121,1.36,.145,'wood',.018)
 for h in [.31,.98]:band(g,-.42,h,.023,1.77,.103,'wood',.11)
 for j in range(15):
  x=-1.31+j*.123
  box(g,x,.65,.064,.098,1.16+(j%3)*.034,.051,'acacia' if j%3 else 'sage',.007)
 for h in [.30,.96]:box(g,.88,h,.008,.83,.096,.085,'metal',.006)
 beam(g,(.46,.32,.039),(1.31,1.08,.039),.043,'ruststeel')
 beam(g,(1.31,.09,-.55),(1.31,2.09,-.55),.033,'rawmetal')
 beam(g,(.86,2.09,-.55),(1.80,2.09,-.55),.030,'rawmetal')
@register(0,'street_country_gravel_apron','Country Driveway Apron','prop','Dry gravel pad with ramped edge and timber curb; conform to terrain in editor.')
def gravel_apron(g):
 w,d=5.8,4.6
 p=[(-w/2,.065,-d/2),(w/2,.065,-d/2),(w*.44,.12,d/2),(-w*.44,.12,d/2)]
 g.quad(p,'gravel',(0,1,0))
 for a in [-1,1]:
  beam(g,(a*w*.44,.098,d/2),(a*w*.48,.075,-d/2),.071,'wood')
  box(g,a*w*.46,.39,d*.36,.106,.78,.117,'ruststeel',.012)
  box(g,a*w*.46,.64,d*.36+.074,.085,.14,.028,'amber',.005)

@register(1,'street_trinity_river_pharmacy','East Levee Pharmacy','building','Opaque high street corner with a striped awning.')
def pharmacy(g):
 row_shop(g,8.7,6.05,5.76,'pharmacy','pale_brick','stone','green',0)
 for j in range(3):win(g,4.39,1.48,-2.07+j*1.87,1.29,1.42,'stone','glass',2,2,rot=math.pi/2)
 furnace(g,-2.16,6.23,-.68)
@register(1,'street_trinity_picture_house','Trinity Picture House','building','Low old cinema with marquee, tall central parapet and poster lightboxes.')
def cinema(g):
 shell(g,13.54,8.69,4.36,'darkbrick')
 roof_flat(g,13.54,8.69,4.72,'tar','darkbrick')
 for x in [-6.17,-3.81,3.81,6.17]:brickpil(g,x,.32,4.43,4.35,'brick',.44)
 wall(g,(0,5.28,4.38),(6.96,2.04,.29),'brick',2.1)
 band(g,0,6.34,4.45,7.12,.16,'stone',.39)
 g.panel(0,5.42,4.61,4.93,1.24,'cinema','purple')
 box(g,0,2.79,5.22,7.5,.55,1.71,'purple',.071)
 box(g,0,2.62,6.11,7.44,.23,.22,'amber',.031)
 for j in range(16):
  box(g,(j-7.5)*.421,2.51,6.11,.125,.061,.11,'reflect',.008)
 for x in [-2.,0,2.]:door(g,x,.36,4.47,1.39,2.06,'purple',True)
 for x,k in [(-5.11,'blue'),(5.11,'burgundy')]:
  g.panel(x,1.62,4.53,1.22,1.69,'cinema',k)
 step(g,0,4.98,8.70,1.21,2)
 for x in [-4.05,4.05]:lamp(g,x,3.57,4.46)
@register(1,'street_trinity_slow_current','Slow Current Coffee Roasters','building','Narrow two-story corner roaster with side elevation.')
def coffee(g):
 row_shop(g,6.24,6.83,5.54,'coffee','brick','stone','blue',3)
 for i in range(2):
  for y,h in [(1.57,1.4),(4.63,1.23)]:win(g,3.16,y,-1.51+2.47*i,1.46,h,'stone','glass',2,2,rot=math.pi/2)
 blade(g,2.47,3.91,3.51,'coffee',.73,.46)
@register(1,'street_north_belt_clinic','North Belt Community Clinic','building','Opaque civic shell with accessible ramp and porte-cochère.')
def clinic(g):
 shell(g,14.3,8.25,3.7,'pale_brick')
 shell(g,7.1,3.5,2.2,'stone',x=4.0,z=-2.6,y=3.30)
 roof_flat(g,14.3,8.25,4.03,'tar','stone')
 roof_flat(g,7.1,3.5,5.84,'tar','stone',4,-2.6)
 for x in [-5.02,-3.16,3.16,5.02]:win(g,x,1.77,4.18,1.61,1.37,'aluminum','glass',2,2)
 for x in [-.69,.69]:door(g,x,.36,4.20,1.30,2.13,'teal',True)
 for x in [-2.15,2.15]:box(g,x,1.49,5.88,.25,2.99,.26,'stone',.027)
 box(g,0,3.05,5.11,4.76,.35,2.46,'stone',.049)
 g.panel(0,3.39,4.26,3.84,.55,'clinic','teal')
 g.quad([(-3.72,.03,5.75),(-1.72,.34,5.75),(-1.72,.34,4.28),(-3.72,.03,4.28)],'concrete',(0,1,0))
 for z in [4.26,5.78]:
  for x in [-3.61,-1.76]:beam(g,(x,.035,z),(x,1.02,z),.040,'aluminum')
  beam(g,(-3.6,.78,z),(-1.78,1.04,z),.034,'aluminum')
 step(g,0,4.65,3.40,.89,2)
@register(1,'street_trinity_firehouse','Trinity Station 04 Firehouse','building','Brick firehouse, three bays and hose tower. Exterior only.')
def fire(g):
 shell(g,12.7,8.05,4.24,'brick')
 roof_flat(g,12.7,8.05,4.59,'tar','brick')
 shell(g,2.55,3.42,2.38,'darkbrick',x=-4.75,z=-1.73,y=4.50)
 truss_gable(g,-4.75,-1.73,2.88,3.58,7.21,.62,'roof_tile')
 for x in [-4.18,0,4.18]:
  overhead(g,x,.33,4.08,3.35,2.94,'burgundy','stone')
  win(g,x,3.77,4.13,1.97,.52,'stone','glass',3,1)
 for x in [-6.12,-2.11,2.11,6.12]:brickpil(g,x,.36,4.18,3.96,'darkbrick',.29)
 g.panel(0,4.36,4.20,3.15,.52,'fire','burgundy')
 for x in [-4.2,0,4.2]:lamp(g,x,3.27,4.25)
@register(1,'street_paper_river_books','Paper River Books & Print','building','Stepped roofline, single display wing, private upper floor.')
def books(g):
 row_shop(g,7.47,5.94,5.46,'books','darkbrick','stone','purple',1)
 wall(g,(1.63,5.76,3.04),(4.21,.76,.23),'darkbrick',2.5)
 band(g,1.63,6.16,3.05,4.37,.15,'stone',.25)
 for y in [1.5,4.82]:win(g,3.80,y,-.67,1.57,1.22,'stone','glass',2,2,rot=math.pi/2)
@register(1,'street_north_belt_station','North Belt Commuter Station','building','Glass-look opaque pavilions and long projecting platform roof.')
def station(g):
 shell(g,15.8,6.7,3.18,'stone')
 roof_flat(g,15.8,6.7,3.59,'tar','stone')
 for x in [-6.,-3.68,-1.63,1.63,3.68,6.]:
  win(g,x,1.79,3.43,1.64,1.72,'aluminum','glass',2,2)
 door(g,0,.36,3.46,1.38,2.17,'teal',True)
 for x in [-6.48,-3.25,3.25,6.48]:
  box(g,x,1.39,5.1,.18,2.78,.18,'metal',.021)
 box(g,0,2.80,4.29,14.81,.23,2.20,'metal',.04)
 for x in [-5.8,-2.9,0,2.9,5.8]:box(g,x,2.66,4.50,1.94,.075,.145,'reflect',.007)
 g.panel(0,3.20,3.54,3.39,.52,'station','teal')
 box(g,0,.13,4.32,15.18,.26,2.12,'paver',.04)
@register(1,'street_brick_walkup_dwellings','Brick Walk-Up Apartments','building','Three residential floors, side bay and visible entrance.')
def apartments(g):
 shell(g,12.2,9.5,8.1,'brick')
 wall(g,(3.56,4.43,4.87),(3.17,7.87,.69),'darkbrick',2.09)
 for x in [-4.56,-2.59,0,2.85,4.32]:
  for y in [1.82,4.32,6.81]:
   if (x==0 and y==1.82):continue
   z=5.27 if x>1 else 4.84
   win(g,x,y,z,1.13,1.53,'stone','glass',2,2)
 for y in [2.95,5.75]:band(g,-1.41,y,4.85,9.21,.16,'stone')
 door(g,0,.42,4.85,1.29,2.21,'dark',True);step(g,0,5.31,2.26,1.1,3)
 roof_flat(g,12.2,9.5,8.46,'tar','darkbrick')
 for x in [-4.07,3.0]:furnace(g,x,8.55,-1.78)
@register(1,'street_civic_transit_shelter','North Belt Transit Canopy','prop','Large stop canopy for a school, civic plaza or station.')
def transit(g):
 for x in [-2.09,0,2.09]:
  for z in [-.64,.65]:box(g,x,1.18,z,.113,2.35,.121,'metal',.013)
 box(g,0,2.41,0,4.95,.17,1.93,'aluminum',.029)
 for x in [-1.43,0,1.43]:
  box(g,x,1.35,-.66,1.32,1.59,.063,'aluminum',.021)
  box(g,x,1.35,-.615,1.21,1.43,.029,'glass',.013)
 box(g,0,.49,-.35,3.78,.091,.41,'acacia',.012)
 for x in [-1.51,1.51]:box(g,x,.25,-.33,.068,.48,.263,'metal',.013)
 g.panel(0,2.37,.991,2.14,.32,'station','metal')
@register(1,'street_pedestrian_plaza_kiosk','Civic Plaza Information Kiosk','prop','Street orientation and civic destination facing pavement.')
def plaza(g):
 box(g,0,.10,0,1.02,.20,.56,'stone',.032)
 box(g,0,.63,0,.27,1.09,.28,'metal',.036)
 box(g,0,1.35,0,.92,.52,.24,'teal',.027)
 g.panel(0,1.43,.15,.73,.41,'station','metal')
 for x in [-.44,.44]:lamp(g,x,1.70,-.07)
@register(2,'street_stockyard_three_dock','Stockyard Three-Dock Warehouse','building','Freight cross-dock with numbered-looking doors and bumpers.')
def warehouse(g):
 shell(g,17.6,10.2,5.12,'darkbrick')
 roof_flat(g,17.6,10.2,5.46,'tar','darkbrick')
 box(g,0,.57,5.56,17.1,1.14,1.48,'concrete',.061)
 for j,x in enumerate([-5.61,0,5.61]):
  overhead(g,x,1.13,5.19,3.53,2.91,['corrugate','blue','ruststeel'][j])
  for a in [-1.90,1.90]:box(g,x+a,1.39,5.44,.19,.77,.21,'rubber',.032)
  lamp(g,x,4.40,5.18)
 g.panel(0,4.85,5.30,4.29,.54,'rail','metal')
 for x in [-7.6,7.5]:win(g,x,3.07,5.15,1.0,.52,'aluminum','glass',2,1)
@register(2,'street_sawtooth_machine_works','North Dock Sawtooth Machine Works','building','Stepped sawtooth factory profile with an opaque clerestory and chimney.')
def sawtooth(g):
 w,d=15.7,9.6
 shell(g,w,d,4.27,'brick')
 for i in range(3):
  x=-w/2+(i+.5)*w/3;a=x-w/6;b=x+w/6
  q=[(a,4.58,-d/2),(b,6.38,-d/2),(b,6.38,d/2),(a,4.58,d/2)]
  g.quad(q,'corrugate',(0,1,0));g.tri([(a,4.56,d/2),(b,4.56,d/2),(b,6.38,d/2)],'brick',None,(0,0,1))
  g.tri([(a,4.56,-d/2),(b,4.56,-d/2),(b,6.38,-d/2)],'brick',None,(0,0,-1))
  wall(g,(b,5.46,0),(.118,1.87,d),'darkbrick',2.3)
  for z in [-3.,-.98,1.0,3.]:win(g,b+.081,5.51,z,1.47,.72,'aluminum','glass',2,1,rot=math.pi/2)
 for x in [-4.81,1.61]:overhead(g,x,.35,4.86,3.11,3.14,'ruststeel','stone')
 door(g,5.63,.34,4.88,1.21,2.11,'metal')
 g.panel(3.14,3.88,4.95,3.63,.53,'workshop','dark')
 g.cyl(-6.65,4.52,-3.31,.48,3.51,'brick',16,.37)
 g.cyl(-6.65,8.01,-3.31,.52,.16,'ruststeel',16)
@register(2,'street_quonset_service_hangar','Freight Service Hangar','building','Arched maintenance shed with separate walk-up door.')
def hangar(g):
 w,d,r=10.12,9.74,5.06
 box(g,0,.18,0,w+.31,.36,d+.32,'stone',.046)
 n=22
 cs=[]
 for i in range(n+1):
  a=math.pi*i/n;cs.append((math.cos(a)*r,.3+math.sin(a)*r*.84))
 for i in range(n):
  a,b=cs[i],cs[i+1]
  g.quad([(a[0],a[1],-d/2),(b[0],b[1],-d/2),(b[0],b[1],d/2),(a[0],a[1],d/2)],'corrugate',norm((a[0]+b[0],a[1]+b[1]-.6,0)))
  for z,side in [(-d/2,-1),(d/2,1)]:g.tri([(0,.31,z),(a[0],a[1],z),(b[0],b[1],z)],'ruststeel',None,(0,0,side))
 for z in [-3.16,-.81,1.69,3.96]:
  for i in range(n):
   a,b=cs[i],cs[i+1];beam(g,(a[0]*1.002,a[1]+.019,z),(b[0]*1.002,b[1]+.019,z),.028,'aluminum',5)
 overhead(g,-.62,.35,d/2+.054,5.45,2.97,'corrugate','rawmetal')
 door(g,3.51,.30,d/2+.054,1.11,2.01,'metal',True)
 lamp(g,3.51,2.63,d/2+.08)
@register(2,'street_bulk_loading_silos','Bulk Silos and Loading Conveyor','landmark','Two freestanding industrial silos with an elevated covered conveyor.')
def silos(g):
 for x,h,k in [(-2.0,7.1,'corrugate'),(2.13,8.5,'rawmetal')]:
  for dx in [-.85,.85]:
   for z in [-.85,.85]:
    box(g,x+dx,.8,z,.22,1.62,.24,'metal',.014)
    box(g,x+dx,.11,z,.46,.22,.45,'concrete',.03)
  g.cyl(x,1.33,0,.63,.81,'ruststeel',16,1.58)
  g.cyl(x,2.14,0,1.58,h-2.14,k,22)
  g.cyl(x,h,0,1.65,.60,'aluminum',22,.61)
  for y in [2.21,4.27,6.13,h-.13]:g.cyl(x,y,0,1.624,.094,'metal',22)
  for dx in [-.21,.21]:beam(g,(x+dx,.17,1.66),(x+dx,h-.08,1.66),.029,'ruststeel')
  for j in range(round((h-.32)/.39)):beam(g,(x-.21,.3+j*.39,1.68),(x+.21,.3+j*.39,1.68),.021,'ruststeel')
 box(g,.0,5.60,-.78,4.4,.42,.68,'yellow',.03)
 for a in [-1.23,1.23]:beam(g,(a,4.35,-.80),(a*.65,5.46,-.80),.074,'metal')
@register(2,'street_stockyard_dispatch_cabin','Stockyard Dispatch Cabin','building','Small logistics office on raised block with short side ramp.')
def cabin(g):
 shell(g,7.03,3.56,2.83,'clapboard')
 truss_gable(g,0,0,7.26,3.84,3.17,.58,'corrugate')
 for x in [-2.28,-.90,1.02]:win(g,x,1.58,1.84,1.12,1.13,'aluminum','glass',2,2)
 door(g,2.43,.35,1.84,1.02,1.98,'blue',True)
 box(g,1.16,.145,2.28,4.05,.29,1.01,'concrete',.022)
 for x in [-.82,3.17]:
  beam(g,(x,.30,2.73),(x,1.18,2.73),.031,'metal')
 beam(g,(-.82,1.18,2.73),(3.17,1.18,2.73),.031,'metal')
 g.panel(-1.28,2.81,1.88,3.21,.41,'rail','metal')
 furnace(g,-2.73,.33,-.77,.57,.44,.48)
@register(2,'street_freight_maintenance_arch','Freight Yard Height Gantry','prop','Industrial visual clearance guide, no blocking road collider.')
def clearance(g):
 for x in [-3.39,3.39]:
  box(g,x,.13,0,.55,.26,.59,'concrete',.034)
  box(g,x,1.99,0,.23,3.85,.27,'ruststeel',.029)
  box(g,x,1.12,.162,.24,.71,.063,'safety',.012)
 for z in [-.147,.147]:box(g,0,3.95,z,7.02,.18,.079,'yellow',.012)
 for x in [-1.8,0,1.8]:beam(g,(x,3.9,-.19),(x+.90,4.16,.19),.032,'metal')
 band(g,0,4.15,.18,7.01,.14,'metal',.089)
 g.panel(0,3.99,.225,2.08,.32,'rail','metal')
@register(2,'street_freight_forklift_charger','Warehouse Forklift Charging Rack','prop','Industrial staging area. Cables and status indicators are visual.')
def charger(g):
 box(g,0,.12,0,1.54,.24,.86,'concrete',.038)
 for x in [-.57,.57]:
  box(g,x,.63,.29,.17,.98,.18,'yellow',.026)
 box(g,0,.94,-.12,.64,1.46,.55,'metal',.042)
 for j,k in enumerate(['glass','amber','red']):
  box(g,0,1.41-.18*j,.178,.34,.107,.029,k,.014)
 g.cable([(-.29,.79,.17),(-.49,.71,.24),(-.47,.38,.42),(-.11,.28,.49),(.33,.33,.41),(.39,.62,.22)],'rubber',.029)
@register(2,'street_freight_bulk_bin_cluster','Freight Bulk-Bin Cluster','prop','Two mesh-free bulk bins with stacked inserts for industrial alleys.')
def bins(g):
 for x,z,w,k in [(-.63,.01,1.16,'wood'),(.56,-.10,.94,'ruststeel')]:
  box(g,x,.12,z,w,.24,.89,'wood',.029)
  box(g,x,.53,z,w*.94,.64,.81,k,.036)
  box(g,x,.87,z,w,.055,.85,'aluminum',.012)
  for a in [-.37,.37]:box(g,x+a*w,.51,z+.426,.082,.72,.078,'dark',.011)
  for j in range(3):box(g,x,.88+j*.064,z-.08,w*.71,.064,.31,'acacia',.006)
@register(2,'street_railside_utility_ladder','Service Ladder & Wall Landing','prop','Crates-and-ladder silhouette for the side of warehouse shells.')
def ladder(g):
 for x in [-.42,.42]:beam(g,(x,0,.08),(x,3.49,.08),.044,'ruststeel')
 for j in range(12):
  y=.26+j*.279;beam(g,(-.42,y,.08),(.42,y,.08),.026,'aluminum')
 for y in [.38,1.6,2.9]:
  for x in [-.42,.42]:beam(g,(x,y,-.14),(x,y,.07),.045,'rawmetal')
 box(g,0,3.32,-.42,1.65,.13,1.2,'metal',.024)
 for x in [-.78,.78]:
  beam(g,(x,3.37,-.02),(x,4.03,-.02),.031,'yellow')
  beam(g,(x,3.58,-.97),(x,4.04,-.02),.028,'yellow')
@register(2,'street_wall_exhaust_manifold','Warehouse Wall Exhaust Manifold','prop','Wall detail near loading docks; fictional nonoperating vent.')
def vent(g):
 box(g,0,1.55,-.13,1.77,2.17,.27,'ruststeel',.031)
 for x in [-.52,.52]:
  beam(g,(x,.62,0),(x,1.26,.38),.175,'metal',14)
  beam(g,(x,1.26,.38),(x,2.48,.38),.175,'corrugate',14)
  beam(g,(x,2.48,.38),(x,2.79,-.09),.18,'metal',14)
  for y in [1.34,1.81,2.29]:g.cyl(x,y,.38,.208,.069,'rawmetal',14)
@register(2,'street_industrial_barrier_with_steps','Industrial Pedestrian Stile','prop','Short path over a yard barrier. Add simple collision only if walkable.')
def stile(g):
 for x in [-1.38,1.38]:
  box(g,x,.36,0,.64,.72,.27,'concrete',.029)
  box(g,x,.73,0,.68,.11,.30,'safety',.014)
 for side in [-1,1]:
  for j in range(3):
   y=.13+j*.181;z=side*(.64-j*.23)
   box(g,0,y*.5,z,1.02,y,.30,'rawmetal',.015)
  for x in [-.55,.55]:
   beam(g,(x,.20,side*.76),(x,.81,side*.17),.03,'yellow')
   beam(g,(x,.88,side*.76),(x,1.31,side*.11),.03,'yellow')
 box(g,0,.61,0,1.11,.10,.52,'rawmetal',.018)

@register(3,'street_elm_boathouse','Elm Landing Boathouse','building','Covered slips behind dark doors; fits near the water rather than in an active driving lane.')
def boat(g):
 shell(g,9.78,7.39,3.34,'clapboard',y=.40)
 truss_gable(g,0,0,10.18,7.77,4.08,1.54,'corrugate')
 for x in [-2.60,2.60]:
  overhead(g,x,.73,3.72,3.40,2.40,'teal','wood')
  lamp(g,x,3.54,3.81)
 g.panel(0,3.83,3.83,4.19,.59,'boathouse','wood')
 box(g,0,.59,4.24,10.18,.28,1.81,'acacia',.038)
 for x in [-4.63,4.62]:
  for z in [-3.40,.2,4.95]:g.cyl(x,0,z,.153,.89,'wood',10)
 for y in [.23,.99]:
  for x in [-5.0,5.0]:beam(g,(x,y,3.26),(x,y,4.96),.059,'wood')
@register(3,'street_elm_stilt_bait_shop','Elm Shore Stilt Bait Shop','building','One-room shore shop with exterior timber deck and long steps.')
def bait(g):
 for x in [-2.84,2.84]:
  for z in [-2.01,2.28,3.35]:g.cyl(x,0,z,.154,1.13,'wood',10)
 shell(g,6.04,4.61,2.68,'siding',y=.86)
 truss_gable(g,0,0,6.43,4.95,3.89,.81,'roof_tile')
 box(g,0,1.02,2.89,6.28,.223,1.55,'acacia',.027)
 door(g,-1.67,1.17,2.38,1.11,2.01,'teal',True)
 win(g,1.21,2.10,2.36,2.32,1.15,'wood','glass',3,2)
 awning(g,0,3.29,2.39,5.78,.88,'green',True)
 g.panel(0,3.63,2.46,2.89,.47,'bait','wood')
 for j in range(6):
  y=.17*(j+1);z=5.23-j*.31
  box(g,-1.51,y-.047,z,1.53,.10,.38,'acacia',.014)
 for x in [-2.35,-.68]:
  beam(g,(x,.31,5.30),(x,1.88,3.46),.039,'wood')
@register(3,'street_elm_motor_court','Reservoir Motor Court','building','Six single-story motel doors with shaded continuous landing.')
def motel(g):
 shell(g,16.7,6.09,2.81,'stucco')
 truss_gable(g,0,0,17.1,6.43,3.14,.71,'roof_tile')
 box(g,0,.22,3.62,17.06,.44,1.28,'concrete',.03)
 for j in range(6):
  x=(j-2.5)*2.65
  door(g,x-.52,.40,3.11,.85,1.92,['blue','wood','teal'][j%3])
  win(g,x+.60,1.68,3.08,.79,.87,'aluminum','glass',2,2)
  lamp(g,x-.50,2.66,3.13)
 for x in [-7.94,-5.26,-2.67,0,2.67,5.26,7.94]:
  box(g,x,1.50,4.09,.137,2.88,.14,'metal',.018)
 box(g,0,2.94,3.63,17.13,.14,1.72,'corrugate',.024)
 box(g,7.73,1.73,4.59,.15,3.46,.16,'metal',.02)
 g.panel(7.73,3.76,4.67,2.10,.82,'motel','teal')
@register(3,'street_elm_trail_pavilion','Elm Trail Picnic Pavilion','building','Open shelter with shaded seating and trail marker.')
def pavilion(g):
 box(g,0,.12,0,6.48,.24,4.72,'paver',.040)
 for x in [-2.90,2.90]:
  for z in [-1.94,1.94]:box(g,x,1.62,z,.234,2.99,.24,'wood',.025)
 for z in [-2.1,2.1]:
  for x in [-2.69,2.69]:beam(g,(x,2.34,z),(x*.75,3.15,z),.064,'wood')
 truss_gable(g,0,0,6.89,5.03,3.09,.96,'roof_tile')
 for x in [-1.40,1.40]:
  box(g,x,.84,0,1.23,.12,2.30,'acacia',.026)
  for x2 in [x-.34,x+.34]:
   for z in [-.80,.80]:box(g,x2,.43,z,.11,.83,.109,'rawmetal',.014)
  for x2 in [x-.94,x+.94]:
   box(g,x2,.50,0,.32,.104,2.07,'wood',.019)
 g.panel(0,2.92,2.22,2.28,.35,'trail','wood')
@register(3,'street_elm_lake_cabin','Shore Cottage with Stone Chimney','building','Lakeside home exterior and windowed covered landing.')
def cottage(g):
 shell(g,7.81,6.21,3.13,'clapboard')
 truss_gable(g,0,0,8.15,6.54,3.46,1.55,'roof_tile')
 for x in [-2.51,2.51]:win(g,x,1.69,3.18,1.26,1.36,'cream','glass',2,2)
 door(g,0,.37,3.21,1.19,2.06,'blue',True)
 porch(g,0,3.77,4.15,1.51,2.77,'cream')
 wall(g,(3.85,3.68,-1.72),(1.01,3.19,1.02),'stone',1.29)
 box(g,3.85,5.31,-1.72,1.17,.21,1.18,'stone',.033)
@register(3,'street_elm_ramp_landing','Shore Ramp and Pedestrian Landing','prop','For boardwalk approaches. No collision, align to waterline and terrain.')
def landing(g):
 for x in [-1.09,1.09]:
  for z in [-1.37,1.4]:g.cyl(x,0,z,.129,.72,'wood',10)
 for j in range(16):
  t=j/15;z=-1.61+t*3.24; y=.27+t*.31
  box(g,0,y,z,2.34,.099,.205,'acacia' if j%3 else 'wood',.006)
 for x in [-1.10,1.10]:
  beam(g,(x,.85,-1.45),(x,1.19,1.46),.049,'wood')
  for z,t in [(-1.45,0),(.12,.5),(1.46,1)]:
   beam(g,(x,.23+.29*t,z),(x,.87+.32*t,z),.063,'wood')
@register(3,'street_elm_dock_bollards','Dock Cleats & Mooring Posts','prop','Low-poly tie-off details for piers or boat ramps.')
def mooring(g):
 box(g,0,.082,0,1.8,.164,.72,'acacia',.024)
 for x in [-.64,.65]:
  g.cyl(x,.165,0,.087,.67,'wood',12)
  g.cyl(x,.66,0,.112,.083,'metal',12)
  beam(g,(x-.16,.71,0),(x+.16,.71,0),.036,'rawmetal')
  for j in range(3):g.tube((x,.337+j*.028,0),(x,.357+j*.028,0),.103,'wood',12,inner=.083)
@register(3,'street_elm_trail_map_portal','Elm Trail Map Portal','prop','Small map and bike-safe pedestrian wayfinding for footpaths.')
def trail(g):
 for x in [-.84,.84]:box(g,x,1.12,0,.14,2.23,.137,'wood',.02)
 box(g,0,1.75,.009,1.55,.89,.11,'acacia',.025)
 g.panel(0,1.80,.085,1.35,.62,'trail','wood')
 truss_gable(g,0,0,2.01,.63,2.24,.27,'roof_tile')
 box(g,0,.49,.06,1.59,.115,.51,'wood',.021)
@register(3,'street_elm_shore_utility_hut','Elm Water Utility Hut','building','Service hut with roof vent and a short protected roadside stair.')
def hut(g):
 shell(g,3.68,3.11,2.62,'stone')
 truss_gable(g,0,0,3.98,3.47,2.98,.66,'corrugate')
 door(g,.62,.35,1.61,1.01,2.10,'metal')
 for j in range(7):box(g,-.94,1.20+j*.104,1.64,.66,.067,.083,'rawmetal',.007)
 step(g,.62,1.92,1.30,.73,2)
 g.cyl(-1.33,3.08,-.74,.17,.67,'rawmetal',12)
 g.cyl(-1.33,3.70,-.74,.25,.088,'metal',12)
@register(3,'street_reservoir_lifeguard_platform','Reservoir Lifeguard Platform','prop','Elevated shore lookout with flat seat and angled steps.')
def lifeguard(g):
 for x in [-.69,.69]:
  for z in [-.63,.63]:beam(g,(x,.04,z),(x*.75,1.83,z*.82),.075,'wood')
  beam(g,(x*.75,1.87,-.53),(x*.75,3.07,-.53),.058,'acacia')
 box(g,0,1.87,0,1.24,.123,1.40,'wood',.019)
 box(g,0,2.45,-.32,1.13,.097,.47,'cream',.014)
 g.roof(1.64,1.62,3.10,.25,'teal',0,-.12)
 for i in range(7):
  y=.25+i*.239;z=1.52-i*.132
  box(g,0,y,z,.78,.074,.23,'acacia',.012)
 for x in [-.42,.42]:beam(g,(x,.05,1.64),(x,2.06,.56),.044,'wood')
@register(3,'street_elm_bank_terraces','Riprap Shore Terrace','prop','Stone shore reinforcement strip; irregular edges and planted pockets.')
def terrace(g):
 rng=random.Random(41)
 for row in range(3):
  for j in range(7):
   x=(j-3)*.60+rng.uniform(-.11,.11);z=(row-1)*.36+rng.uniform(-.07,.07);y=.125+.123*row
   g.box((x,y,z),(rng.uniform(.43,.71),rng.uniform(.23,.41),rng.uniform(.39,.63)),['stone','gravel','concrete'][(j+row)%3],.10,rng.uniform(-.18,.19))
 for x in [-1.63,.88,1.91]:
  for i in range(6):
   a=i*math.tau/6
   g.tri([(x,.35,.33),(x+.11*math.cos(a),.43,.37+.07*math.sin(a)),(x+.19*math.cos(a),.74,.39+.17*math.sin(a))],'sage',None,(0,.45,1))

def façade(g,w,h,tag,k,accent,variant):
 wall(g,(0,h/2,0),(w,h,.28),k,1.91)
 for x in [-w*.47,w*.47]:brickpil(g,x,0,.143,h,k,.30)
 f=.164
 if variant==0: # Wide, upmarket showroom plinth, two entrance leaves.
  for x in [-w*.30,w*.30]:win(g,x,1.74,f,w*.29,2.29,'aluminum','glass',3,2)
  for x in [-.57,.57]:door(g,x,.15,f,1.03,2.60,'metal',True)
  box(g,0,3.17,.63,w*.99,.26,1.08,'stone',.039)
  g.panel(0,h-.68,.22,w*.65,.53,tag,'metal')
  for x in [-w*.44,w*.44]:lamp(g,x,3.59,.22)
 elif variant==1: # Repair front: roller door, inset personnel entrance and frosted transom.
  overhead(g,-w*.14,.14,f,w*.55,2.71,'ruststeel')
  door(g,w*.32,.14,f,1.12,2.11,accent,True)
  win(g,w*.32,2.72,f,.77,.40,'aluminum','glass',2,1)
  band(g,0,3.01,.236,w,.203,'stone')
  g.panel(-w*.14,h-.60,.22,w*.62,.60,tag,'rawmetal')
  for x in [-w*.37,w*.37]:lamp(g,x,3.17,.27)
 elif variant==2: # Angled fins and asymmetric glazed door.
  win(g,-w*.19,1.53,f,w*.42,1.84,'aluminum','glass',3,2)
  door(g,w*.29,.17,f,1.38,2.38,accent,True)
  for x in [-w*.38,-w*.28,-w*.18,-w*.08]:
   box(g,x,2.74,.34,.086,.66,.34,accent,.011,.38)
  g.panel(w*.14,h-.55,.25,w*.57,.55,tag,'purple')
  band(g,0,3.16,.26,w,.135,'aluminum',.35)
 else: # Slower home-goods frontage with full-length fabric awning and plinth.
  for x in [-w*.30,w*.28]:win(g,x,1.42,f,w*.26,1.61,'stone','glass',2,2)
  door(g,0,.17,f,1.19,2.16,accent,True)
  awning(g,0,2.64,.23,w*.89,.92,accent,True)
  g.panel(0,h-.57,.25,w*.54,.49,tag,'wood')
  for x in [-w*.45,w*.43]:lamp(g,x,2.91,.219)
 band(g,0,h-.09,.163,w+.13,.15,'stone',.31)
for id_,title,tag,k,accent,w,h,v,note in [
 ('talon_motors','Talon Motors Showroom Front','craft','pale_brick','blue',8.6,4.58,0,'Wide opaque showroom. Keep the actual showroom interior and store trigger separate.'),
 ('forge_dynamics','Forge Dynamics Workshop Front','upgrades','darkbrick','yellow',8.1,4.25,1,'Motor upgrade entrance with a roller door. No shop wiring.'),
 ('prism_finish','Prism Finish Paint Studio Front','paint','stone','purple',7.3,4.02,2,'Opaque paint studio streetfront with projecting metal fins.'),
 ('bay_and_beam','Bay & Beam Home Shop Front','decor','brick','green',7.1,3.96,3,'Wood siding detail under a projecting awning. Store signage is visual only.')
]:
 use(4,'street_front_'+id_,title,'facade',note,lambda g,w=w,h=h,tag=tag,k=k,accent=accent,v=v:façade(g,w,h,tag,k,accent,v))

@register(4,'street_modular_arch_pair','Recessed Brick Arch Pair','facade','Two arches backed by opaque shadow panels; not a doorway mesh.')
def arches(g):
 for x in [-1.48,1.48]:
  wall(g,(x,1.8,-.05),(2.80,3.6,.39),'darkbrick',1.62)
  box(g,x,1.32,.17,1.96,2.42,.037,'dark',.019)
  for a in [-1.03,1.03]:wall(g,(x+a,1.13,.264),(.265,2.27,.25),'brick',1.39)
  n=12
  for i in range(n):
   a=math.pi*i/n;b=math.pi*(i+1)/n
   def pt(r,t,z):return (x+r*math.cos(t),2.25+r*math.sin(t),z)
   g.quad([pt(1.0,a,.43),pt(1.0,b,.43),pt(1.26,b,.43),pt(1.26,a,.43)],'brick' if i%4 else 'stone',(0,0,1))
   g.quad([pt(1.0,a,.19),pt(1.0,b,.19),pt(1.0,b,.43),pt(1.0,a,.43)],'brick',(0,-1,0))
  for y in [.22,2.16]:band(g,x,y,.24,2.38,.14,'stone')
@register(4,'street_modular_masonry_balcony','Iron Balcony & Sash Window Bay','facade','Projects 0.85 m from façade. Opaque windows and low-cost iron detail.')
def balcony(g):
 wall(g,(0,1.48,-.10),(4.02,2.96,.20),'brick',1.87)
 for x in [-1.13,1.13]:win(g,x,1.73,.07,1.13,1.73,'stone','glass',2,2)
 box(g,0,.35,.41,3.54,.19,.88,'stone',.03)
 for x in [-1.63,1.63]:
  beam(g,(x,.27,.21),(x,.10,-.058),.061,'rawmetal')
 for x in [-1.67,1.67]:
  for z in [.11,.85]:beam(g,(x,.44,z),(x,1.22,z),.043,'metal')
  beam(g,(x,1.21,.10),(x,1.21,.86),.031,'metal')
 for j in range(19):
  x=(j-9)*.182;beam(g,(x,.44,.86),(x,1.21,.86),.021,'metal')
 beam(g,(-1.67,1.22,.86),(1.67,1.22,.86),.044,'metal')
@register(4,'street_modular_bay_window','Angled Residential Bay Window','facade','Perspective-friendly silhouette facing +Z, three opaque glazing bays.')
def bay(g):
 wall(g,(0,1.67,-.07),(4.48,3.33,.24),'clapboard',1.88)
 g.box((0,.94,.40),(2.73,1.73,.76),'stone')
 win(g,0,1.90,.82,1.67,1.42,'cream','glass',3,2)
 for a in [-1,1]:
  g.box((a*1.33,1.68,.45),(.86,2.15,.14),'cream',.019,a*-0.59)
  win(g,a*1.36,1.99,.512,.63,1.23,'cream','glass',1,2,rot=a*-.59)
 g.roof(3.56,1.07,2.84,.31,'roof_tile',0,.38)
 band(g,0,.22,.47,3.10,.13,'stone',.94)
@register(4,'street_fire_escape_ladder','Folded Iron Fire Escape','facade','Static service stair against exterior wall; no climb logic.')
def escape(g):
 for z in [.13,1.07]:
  box(g,0,2.55,z,2.68,.127,.158,'rawmetal',.018)
 for j in range(9):
  x=(j-4)*.277;box(g,x,2.58,.61,.058,.074,1.05,'metal',.006)
 for x in [-1.31,1.31]:
  beam(g,(x,2.55,1.04),(x,1.49,.1),.053,'metal')
  for z in [.16,1.04]:beam(g,(x,2.59,z),(x,3.33,z),.045,'ruststeel')
  beam(g,(x,3.33,.16),(x,3.33,1.04),.031,'rawmetal')
 for j in range(10):
  x=(j-4.5)*.262;beam(g,(x,2.60,1.04),(x,3.32,1.04),.018,'metal')
 beam(g,(-1.30,3.33,1.05),(1.30,3.33,1.05),.035,'ruststeel')
 for x in [.53,1.07]:beam(g,(x,.01,.997),(x,2.51,.997),.030,'metal')
 for j in range(9):beam(g,(.53,.28*j,.997),(1.07,.28*j,.997),.023,'metal')
@register(4,'street_dockside_town_handrails','Stone Planter with Seat Edge','prop','Civic corner planter with a dark timber seat lip.')
def street_planter(g):
 wall(g,(0,.27,0),(2.85,.54,.83),'stone',1.74)
 for z in [-.41,.41]:box(g,0,.54,z,2.94,.13,.162,'paver',.023)
 box(g,0,.625,.43,2.73,.053,.23,'acacia',.014)
 rng=random.Random(96)
 for i in range(28):
  x=rng.uniform(-1.20,1.20);z=rng.uniform(-.27,.27);h=rng.uniform(.39,.8)
  g.tri([(x,.57,z),(x+.042,.61,z+.054),(x+.10,h+.17,z+.02)],'sage' if i%3 else 'green',None,(0,0,1))
  g.tri([(x,.57,z),(x-.042,.61,z-.054),(x-.10,h+.17,z-.02)],'sage' if i%3 else 'green',None,(0,0,-1))
@register(4,'street_alley_trash_compactor','Alley Waste Compactor','prop','Rear-of-shop prop with opaque status and working-looking door.')
def compactor(g):
 box(g,0,.16,0,2.23,.31,1.51,'rawmetal',.038)
 box(g,0,.93,-.15,2.03,1.35,1.22,'green',.061)
 box(g,0,1.64,-.18,2.14,.18,1.32,'metal',.034)
 box(g,0,.90,.497,1.64,.83,.092,'ruststeel',.028)
 for x in [-.79,.79]:box(g,x,.88,.556,.14,.22,.098,'metal',.018)
 beam(g,(-.37,1.19,.575),(.37,1.19,.575),.033,'aluminum')
 box(g,.90,.983,.47,.288,.332,.155,'dark',.027)
 for i,k in enumerate(['amber','red','teal']):box(g,.89,.91+i*.080,.558,.069,.032,.030,k,.010)
@register(4,'street_dry_utility_trench','Covered Utility Trench','prop','Paver, trench and removable-looking utility covers.')
def trench(g):
 wall(g,(0,.085,0),(2.58,.17,1.4),'paver',1.41)
 box(g,0,.194,0,2.38,.115,.91,'stone',.022)
 for j in range(3):
  x=(j-1)*.722
  box(g,x,.274,0,.68,.068,.75,'ruststeel',.014)
  for z in [-.30,-.20,-.1,0,.1,.2,.30]:box(g,x,.31,z,.62,.019,.037,'metal',.004)
  box(g,x,.324,.290,.146,.021,.054,'dark',.005)
@register(4,'street_loading_bike_repair','Bicycle Service Stand','prop','Street trailhead with a repair clamp, hose hook and rack.')
def repair(g):
 box(g,0,.09,0,.67,.18,.49,'concrete',.024)
 g.cyl(0,.18,0,.072,1.32,'teal',12)
 box(g,0,1.47,.08,.31,.15,.28,'teal',.022)
 beam(g,(-.26,1.50,.145),(.25,1.50,.145),.038,'rawmetal')
 g.tube((.08,1.43,.215),(.08,1.43,.288),.083,'metal',12,inner=.049)
 for j,k in enumerate(['blue','rubber','aluminum']):
  a=(j-1)*.105
  g.cable([(a,1.46,.206),(a-.075,1.01,.24),(a-.060,.74,.21),(a+.05,.69,.18)],k,.012)
@register(4,'street_market_steel_awning','Freestanding Steel Market Canopy','prop','Open corner roof for street markets and forecourts.')
def steel_canopy(g):
 for x in [-1.91,1.91]:
  for z in [-.91,.91]:
   box(g,x,.09,z,.27,.18,.29,'stone',.013)
   box(g,x,1.33,z,.113,2.59,.13,'rawmetal',.011)
 for z in [-.91,.91]:box(g,0,2.61,z,4.17,.13,.14,'metal',.013)
 for j in range(11):box(g,(j-5)*.393,2.76+math.sin((j+1)*.25)*.069,0,.42,.062,2.31,'corrugate',.01)
 for x in [-1.78,1.78]:
  for z in [-.87,.87]:beam(g,(x,1.95,z),(x*.75,2.65,z),.033,'rawmetal')
@register(4,'street_architecture_util_chase','Building Utility Chase','facade','Electrical conduit and louvers, designed as alley dressing.')
def utility_chase(g):
 wall(g,(0,1.24,-.15),(1.88,2.48,.30),'pale_brick',1.44)
 for x,y,w,h in [(-.39,1.57,.53,.71),(.32,.95,.44,.77)]:
  box(g,x,y,.09,w,h,.221,'metal',.029)
  for j in range(8):box(g,x,y-h*.35+j*h*.10,.211,w*.74,.050,.035,'rawmetal',.008)
 for j in range(3):
  a=-.54+j*.25;g.cable([(a,.03,.05),(a,.92,.051),(a,.98,.05),(a+.25,1.06,.06),(a+.25,2.47,.06)],'ruststeel',.031)
@register(4,'street_rooftop_climate_bank','Roof Mechanical Equipment Bank','prop','Three rooftop cabinets with ducts and service platform.')
def rooftop(g):
 box(g,0,.17,0,3.53,.34,1.58,'concrete',.037)
 for x,w,h,d in [(-1.14,.88,.91,.82),(.05,.95,.72,.76),(1.21,.76,1.03,.83)]:
  furnace(g,x,.32,0,w,h,d);g.tube((x,.41,-.50),(x,.41,-.83),.161,'rawmetal',14)
 g.cable([(-1.43,.39,-.81),(-.89,.33,-.86),(0,.34,-.89),(1.44,.38,-.85)],'ruststeel',.108)
@register(4,'street_glassless_stairwell_entry','Pressed Metal Basement Bulkhead','facade','Recessed-looking double leaf. No subterranean scene.')
def bulkhead(g):
 box(g,0,.16,0,2.73,.32,1.53,'stone',.048)
 for a in [-1,1]:
  p=[(.015*a,.34,.66),(1.23*a,.34,.66),(1.23*a,.87,-.66),(.015*a,.87,-.66)]
  g.quad(p,'metal',(0,1,0))
  p2=[(x,y-.048,z) for x,y,z in p];g.quad(p2,'metal',(0,-1,0))
  for j in range(4):g.quad([p[j],p[(j+1)%4],p2[(j+1)%4],p2[j]],'ruststeel')
  beam(g,(a*.25,.59,.19),(a*.25,.63,.10),.032,'rawmetal')
 for x in [-1.25,1.25]:beam(g,(x,.326,.64),(x,.876,-.65),.029,'stone')

if __name__=='__main__':
 assert len({x[1] for x in REG})==len(REG)
 maps=m.atlas(); results=[]
 for zone,id_,name,kind,note,recipe in REG:
  mesh=Geo();recipe(mesh);record=m.glb(mesh,id_,name,zone,note,maps)
  record['kind']=kind
  record['density_hint']='hero or close' if record['triangles']>=6500 or kind=='landmark' else ('individual or local repeat' if record['triangles']>=2300 or kind=='building' else 'candidate for repeated use')
  record['interior']='none';record['collision']='none';results.append(record)
 out={'title':'Neon Foundry Racing – Streets, Shops & Landmarks','revision':'Batch 02','authoring':'Original procedural geometry, fictional signs and textures. No marketplace models or textures.','unit':'meters','up':'+Y','front':'+Z','asset_count':len(results),'assets':results}
 (OUT/'catalog.json').write_text(json.dumps(out,indent=2,ensure_ascii=False)+'\n')
 with (OUT/'catalog.csv').open('w',newline='') as f:
  w=csv.DictWriter(f,fieldnames=list(results[0]));w.writeheader();w.writerows(results)
 print('Built',len(results),'distinct assets',dict(Counter(x['kind'] for x in results)),dict(Counter(x['zone'] for x in results)))
