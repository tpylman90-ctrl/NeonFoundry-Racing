import os, math, json, struct, hashlib, csv, random, io
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
import numpy as np
from collections import Counter
OUT=Path(os.environ.get('NFR_OUTPUT','out'))
OUT.mkdir(parents=True,exist_ok=True)
SW=128; GRID=8; SIZE=SW*GRID
PALETTE={
'cream':((177,165,134),.74,0),'sage':((112,129,101),.75,0),'burgundy':((117,63,56),.66,0),'blue':((63,89,104),.69,0),
'orange':((203,109,42),.66,0),'yellow':((193,158,56),.71,0),'white':((221,218,200),.58,0),'dark':((45,50,48),.81,0),
'concrete':((142,138,126),.93,0),'tar':((71,71,63),.95,0),'gravel':((130,116,91),.97,0),'rubber':((48,47,43),.92,0),
'acacia':((125,89,59),.86,0),'wood':((100,79,55),.89,0),'rawmetal':((112,118,111),.54,1),'rust':((116,74,51),.85,0),
'metal':((88,103,111),.51,1),'green':((64,91,64),.8,0),'aluminum':((153,158,149),.46,1),'carbon':((53,61,59),.68,0),
'glass':((67,99,102),.29,0),'amber':((234,164,64),.43,0),'red':((171,59,48),.53,0),'reflect':((232,226,175),.34,0),
'grime':((86,83,65),.97,0),'soil':((120,101,72),.97,0),'felt':((76,74,69),.89,0),'teal':((61,112,101),.64,0),
'safety':((194,128,52),.67,0),'siding':((181,162,125),.85,0),'corrugate':((146,153,142),.65,1),'ruststeel':((97,95,83),.72,1)
}
SIGNS={
'hollow':('HOLLOW CREEK','COMMUNITY   /   EST. 2072','#38534b','#efe4ca'),
'bulletin':('COMMUNITY','NOTICES   /   LOT 08','#ded1a8','#3b4840'),
'office':('PARK OFFICE','OFFICE  /  LOT RENTALS','#52695a','#eee2ca'),
'lot':('LOT 08','RESIDENT PARKING','#435158','#f2e0ba'),
'garage':('FOUNDRY SALVAGE','REPAIRS  /  USED PARTS','#403b37','#f0c086'),
'service':('SERVICE','DRIVE-IN BAY 01','#534a3d','#f6d98f'),
'parts':('USED PARTS','COUNTER  /  CHECK-IN','#55403b','#f2dac1'),
'forge':('FORGE','PROVING GROUNDS','#2d3b40','#e6b35a'),
'access':('TEST SITE','AUTHORIZED ACCESS','#563e36','#f5e8c1'),
'loading':('FORGE','DOCK 07','#454f51','#e1d8c3'),
'lane':('LANE B','CALIBRATION','#374346','#eadba2'),
'recovery':('RECOVERY','HOLDING AREA','#58473a','#f0d89d'),
'mile':('MILE 14','COUNTY RTE 09','#4a6249','#f0edcf'),
'creek':('HIGH WATER','AVOID WHEN FLOODED','#ad8b41','#2e302b'),
'cross':('TRINITY','CREEK BRIDGE','#627969','#f0e7c2'),
'roadwork':('ROAD CLOSED','LOCAL ACCESS ONLY','#966038','#f5e3bb'),
'market':('PRAIRIE MARKET','FRESH  /  LOCAL','#4e6248','#f5deaf'),
'shop':('OPEN','WALK-IN','#3d5556','#f2c67f'),
'bus':('ROUTE 6','COUNTY TRANSIT','#476772','#e3e2c5'),
'hydrant':('FIRE','KEEP CLEAR','#7e473e','#f1d29e'),
'flood':('WATER LEVEL','0  1  2  3  4  5','#c2bb9d','#3e4c47'),
'quarantine':('INSPECTION','TAGGED   /   DO NOT MOVE','#b48f43','#323733'),
'fuel':('CHARGE','NFR  /  SERVICE ONLY','#46736b','#e9e0bf'),
'nfr':('NFR','LOCAL NIGHT RUNS','#413f50','#eed2a7')
}
TAGS={k:i for i,k in enumerate(list(PALETTE)+list(SIGNS))}
assert len(TAGS)<=GRID*GRID
def atlas():
  A=Image.new('RGB',(SIZE,SIZE));O=Image.new('RGB',(SIZE,SIZE),(255,215,0));N=Image.new('RGB',(SIZE,SIZE),(128,128,255))
  yy,xx=np.mgrid[0:SW,0:SW]
  for k,(rgb,rough,metal) in PALETTE.items():
    i=TAGS[k]; at=(i%GRID*SW,i//GRID*SW); rng=np.random.default_rng(782+i*33)
    micro=rng.normal(0,1,(SW,SW))
    coarse=np.asarray(Image.fromarray(rng.integers(0,255,(13,13),dtype=np.uint8)).resize((SW,SW),Image.Resampling.BICUBIC)).astype('float')/255-.5
    detail=coarse*.47+micro*.035
    if k in ['wood','acacia']:
      detail+=.075*np.sin(yy*.42+np.sin(xx*.05)*1.6)+.046*np.sin(yy*.95+coarse*5)
    if k in ['tar','gravel','concrete','soil','grime']:
      detail+=micro*.055
    if k in ['siding','corrugate','metal']:
      detail+=.06*np.cos(xx*.39)
    if k=='safety':
      stripe=(np.mod(xx+yy,31)<12)
      detail-=stripe*.64
    if k in ['rust','ruststeel']:
      detail+=np.sin(xx*.12)*np.cos(yy*.04)*.085 + micro*.03
    tile=np.clip(np.asarray(rgb)[None,None,:]*(1+detail[...,None]),0,255).astype('uint8'); tile=Image.fromarray(tile)
    dr=ImageDraw.Draw(tile)
    if k not in ['glass','reflect','teal','amber']:
      for _ in range(24):
        x,y=(int(q) for q in rng.integers(4,124,2)); clr=tuple(int(c*.76) for c in rgb)
        dr.line((x,y,min(124,x+int(rng.integers(1,14))),max(4,y+int(rng.integers(-2,3)))),fill=clr,width=1)
    A.paste(tile,at)
    orm=np.stack([np.clip(242+coarse*20,0,255),np.clip((rough+detail*.14)*255,0,255),np.ones_like(xx)*int(metal*255)],axis=-1).astype('uint8')
    O.paste(Image.fromarray(orm),at)
    dy,dx=np.gradient(detail*.16)
    normal=np.stack([np.clip(128-dx*255,0,255),np.clip(128+dy*255,0,255),np.ones_like(xx)*254],axis=-1).astype('uint8')
    N.paste(Image.fromarray(normal),at)
  fontfiles=['/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf','/usr/share/fonts/truetype/liberation2/LiberationSans-Bold.ttf']
  ff=next((f for f in fontfiles if Path(f).exists()),None)
  for k,(a,b,bg,fg) in SIGNS.items():
    i=TAGS[k]; at=(i%GRID*SW,i//GRID*SW)
    im=Image.new('RGB',(SW,SW),bg); d=ImageDraw.Draw(im)
    d.rounded_rectangle((8,8,119,119),radius=7,outline=fg,width=2)
    d.line((15,76,112,76),fill=fg,width=1)
    for txt,y,default in [(a,51,29),(b,93,15)]:
      size=default
      f=ImageFont.truetype(ff,size) if ff else ImageFont.load_default()
      while d.textbbox((0,0),txt,font=f)[2]>104 and size>6:
        size-=1; f=ImageFont.truetype(ff,size) if ff else ImageFont.load_default()
      d.text((64,y),txt,font=f,fill=fg,anchor='mm')
    for x in (15,111):
      for y in (15,111):d.ellipse((x-2,y-2,x+2,y+2),fill='#827f71')
    A.paste(im,at)
    O.paste(Image.new('RGB',(SW,SW),(255,173,0)),at)
  data=[]
  for name,img in [('base_color',A),('metallic_roughness',O),('normal',N)]:
    buf=io.BytesIO()
    img.save(buf,format='JPEG',quality=91,optimize=True,subsampling=0) if name=='base_color' else img.save(buf,format='PNG',optimize=True)
    kind='jpg' if name=='base_color' else 'png'
    (OUT/'atlas').mkdir(exist_ok=True)
    (OUT/'atlas'/f'foundry_iv_{name}.{kind}').write_bytes(buf.getvalue())
    data.append((buf.getvalue(),'image/jpeg' if kind=='jpg' else 'image/png'))
  return data

def add(a,b):return tuple(x+y for x,y in zip(a,b))
def sub(a,b):return tuple(x-y for x,y in zip(a,b))
def mul(a,v):return tuple(x*v for x in a)
def dot(a,b):return sum(x*y for x,y in zip(a,b))
def cross(a,b):return (a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0])
def length(a):return math.sqrt(dot(a,a))
def norm(a):
  l=length(a); return mul(a,1/l) if l else (0,1,0)
def yaw(p,t):
  c,s=math.cos(t),math.sin(t); x,y,z=p;return (x*c+z*s,y,-x*s+z*c)
def uv(k,u,v):
  i=TAGS[k]; return (((i%GRID)*SW+6+116*u)/SIZE,((i//GRID)*SW+6+116*v)/SIZE)
class Geo:
  def __init__(self):self.vertices=[];self.indices=[];self.facets={};self.surface_types=Counter()
  def tri(self,points,k,uvs=None,expected=None):
    if uvs is None: uvs=[(.13,.15),(.86,.16),(.78,.87)]
    n=cross(sub(points[1],points[0]),sub(points[2],points[0]))
    if length(n)<1e-8:return
    if expected and dot(n,expected)<0: points=[points[0],points[2],points[1]];uvs=[uvs[0],uvs[2],uvs[1]];n=mul(n,-1)
    n=norm(n);self.surface_types[k]+=1
    for p,t in zip(points,uvs):
      u=uv(k,*t)
      q=tuple(round(i,6) for i in (*p,*n,*u))
      if q not in self.facets:self.facets[q]=len(self.vertices);self.vertices.append(q)
      self.indices.append(self.facets[q])
  def quad(self,p,k,expected=None,rc=None):
    v=rc or [(.04,.06),(.96,.06),(.96,.94),(.04,.94)]
    self.tri(p[:3],k,v[:3],expected);self.tri([p[0],p[2],p[3]],k,[v[0],v[2],v[3]],expected)
  def box(self,c,s,k,r=.0,t=0):
    half=[v*.5 for v in s]; r=min(r,min(half)*.45)
    for axis,u,v in [(0,2,1),(1,0,2),(2,0,1)]:
      for sign in [-1,1]:
        levels=[[-half[i],-half[i]+r,half[i]-r,half[i]] if r else [-half[i],half[i]] for i in (u,v)]
        outward=[0,0,0];outward[axis]=sign
        def pt(a,b):
          p=[0.,0.,0.];p[axis]=sign*half[axis];p[u]=levels[0][a];p[v]=levels[1][b]
          if r:
            inner=[max(-half[j]+r,min(half[j]-r,p[j])) for j in range(3)]
            p=add(inner,mul(norm(sub(p,inner)),r))
          return add(c,yaw(p,t))
        n=len(levels[0])-1
        for a in range(n):
          for b in range(n):
            self.quad([pt(a,b),pt(a+1,b),pt(a+1,b+1),pt(a,b+1)],k,yaw(outward,t))
  def tube(self,a,b,r,k,n=12,r2=None,inner=0,caps=True):
    if r2 is None:r2=r
    d=norm(sub(b,a));u=norm(cross(d,(1,0,0) if abs(d[0])<.8 else (0,0,1)));v=cross(d,u)
    def ring(c,r):
      return [add(c,add(mul(u,r*math.cos(i*math.tau/n)),mul(v,r*math.sin(i*math.tau/n)))) for i in range(n)]
    ca,cb=ring(a,r),ring(b,r2)
    for i in range(n):
      j=(i+1)%n; q=norm(sub(ca[i],a)); self.quad([ca[i],ca[j],cb[j],cb[i]],k,q)
    if inner:
      ia,ib=ring(a,inner),ring(b,inner)
      for i in range(n):
        j=(i+1)%n
        self.quad([ca[i],ca[j],ia[j],ia[i]],k,mul(d,-1));self.quad([cb[i],cb[j],ib[j],ib[i]],k,d)
        self.quad([ia[i],ia[j],ib[j],ib[i]],k,sub(a,ia[i]))
    elif caps:
      for i in range(n):
        j=(i+1)%n
        self.tri([a,ca[i],ca[j]],k,None,mul(d,-1));self.tri([b,cb[i],cb[j]],k,None,d)
  def cyl(self,x,y,z,r,h,k,n=12,r2=None):
    self.tube((x,y,z),(x,y+h,z),r,k,n,r2)
  def rod(self,a,b,w,k):
    self.tube(a,b,w,k,8)
  def panel(self,x,y,z,w,h,k,back='dark',f=1,th=.05):
    self.box((x,y,z),(w+.045,h+.045,th),back,.014)
    zz=z+f*(th*.5+.002)
    # Front of each asset is +Z. Text is baked in the shared atlas.
    self.quad([(x-w/2,y+h/2,zz),(x+w/2,y+h/2,zz),(x+w/2,y-h/2,zz),(x-w/2,y-h/2,zz)],k,(0,0,f))
  def bolts(self,x,y,z,w,h,k='aluminum',r=.021,f=1):
    for dx in (-w,w):
      for dy in (-h,h):self.tube((x+dx,y+dy,z),(x+dx,y+dy,z+.023*f),r,k,8)
  def roof(self,w,d,y,rise,k,x=0,z=0):
    a=(x-w*.5,y,z-d*.5);b=(x+w*.5,y,z-d*.5);c=(x+w*.5,y,z+d*.5);e=(x-w*.5,y,z+d*.5)
    f=(x,y+rise,z-d*.5);g=(x,y+rise,z+d*.5)
    self.quad([a,f,g,e],k,(0,1,0));self.quad([f,b,c,g],k,(0,1,0))
    self.tri([a,b,f],k,None,(0,0,-1));self.tri([e,c,g],k,None,(0,0,1))
    self.quad([a,b,c,e],k,(0,-1,0))
  def cable(self,pts,k='rubber',r=.016):
    for a,b in zip(pts,pts[1:]): self.tube(a,b,r,k,7,caps=False)

def compact_atlas(maps,keys,vs):
  # Preserve complete tiles and their gutters; small props do not carry the full library atlas.
  side=1
  while side*side<len(keys):side*=2
  tile_size=side*SW
  count={name:i for i,name in enumerate(keys)}
  for v in vs:
    u,w=v[6:8]*SIZE
    i,j=int(u//SW),int(w//SW)
    key=next(k for k,t in TAGS.items() if t==j*GRID+i)
    t=count[key]
    v[6]=(u-i*SW+t%side*SW)/tile_size
    v[7]=(w-j*SW+t//side*SW)/tile_size
  compact=[]
  for data,mime in maps:
    src=Image.open(io.BytesIO(data))
    image=Image.new("RGB",(tile_size,tile_size),(128,128,128))
    for key,t in count.items():
      i=TAGS[key]; x=i%GRID*SW; y=i//GRID*SW
      image.paste(src.crop((x,y,x+SW,y+SW)),(t%side*SW,t//side*SW))
    buf=io.BytesIO()
    if mime=="image/jpeg":image.save(buf,format="JPEG",quality=90,subsampling=0,optimize=True)
    else:image.save(buf,format="PNG",optimize=True)
    compact.append((buf.getvalue(),mime))
  return compact,tile_size

def glb(g,id_,name,zone,note,maps):
  vs=np.asarray(g.vertices,dtype='<f4')
  if len(vs)==0: raise RuntimeError(id_)
  maps,atlas_size=compact_atlas(maps,list(g.surface_types),vs)
  center=(vs[:,:3].max(axis=0)+vs[:,:3].min(axis=0))*.5
  vs[:,0]-=center[0];vs[:,1]-=vs[:,1].min();vs[:,2]-=center[2]
  bounds=[vs[:,:3].min(axis=0).tolist(),vs[:,:3].max(axis=0).tolist()]
  pack=bytearray(); views=[]
  def push(data,target=None):
    pack.extend(b'\0'*(-len(pack)%4)); off=len(pack);pack.extend(data)
    v={'buffer':0,'byteOffset':off,'byteLength':len(data)}
    if target:v['target']=target
    views.append(v);return len(views)-1
  ids=[push(np.ascontiguousarray(vs[:,a:b]).tobytes(),34962) for a,b in [(0,3),(3,6),(6,8)]]
  assert len(vs)<65535,id_
  ids.append(push(np.asarray(g.indices,dtype='<u2').tobytes(),34963))
  imgs=[{'bufferView':push(data),'mimeType':mime} for data,mime in maps]
  doc={'asset':{'version':'2.0','generator':'Neon Foundry authored geometry and baked swatches'},
       'scene':0,'scenes':[{'nodes':[0]}],
       'nodes':[{'mesh':0,'name':name,'extras':{'asset_id':id_,'zone':zone,'units':'meters','front':'+Z','usage':note}}],
       'meshes':[{'name':id_,'primitives':[{'attributes':{'POSITION':0,'NORMAL':1,'TEXCOORD_0':2},'indices':3,'material':0}]}],
       'materials':[{'name':'NFR Story Atlas','pbrMetallicRoughness':{'baseColorTexture':{'index':0},'metallicRoughnessTexture':{'index':1}},'normalTexture':{'index':2,'scale':.55},'occlusionTexture':{'index':1,'strength':.4}}],
       'textures':[{'source':j,'sampler':0} for j in range(3)],'images':imgs,'samplers':[{'magFilter':9729,'minFilter':9987,'wrapS':33071,'wrapT':33071}],
       'accessors':[{'bufferView':ids[i],'componentType':5126 if i<3 else 5123,'count':len(vs) if i<3 else len(g.indices),'type':['VEC3','VEC3','VEC2','SCALAR'][i]} for i in range(4)],
       'bufferViews':views,'buffers':[{'byteLength':len(pack)}]}
  doc['accessors'][0].update(min=bounds[0],max=bounds[1])
  j=json.dumps(doc,separators=(',',':')).encode()
  j+=b' '*(-len(j)%4);pack+=b'\0'*(-len(pack)%4)
  content=struct.pack('<4sII',b'glTF',2,28+len(j)+len(pack))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(pack),b'BIN\0')+pack
  folder=OUT/'glb'/zone;folder.mkdir(parents=True,exist_ok=True)
  file=folder/(id_+'.glb');file.write_bytes(content)
  return {'id':id_,'name':name,'zone':zone,'file':str(file.relative_to(OUT)),'triangles':len(g.indices)//3,'vertices':len(vs),'surfaces':1,'atlas_resolution':atlas_size,'dimensions_m':[round(b-a,3) for a,b in zip(*bounds)],'bytes':len(content),'sha256':hashlib.sha256(content).hexdigest(),'usage':note,'palette':list(g.surface_types)}


REG=[]
def entry(zone,id_,name,note):
  def f(recipe):REG.append((zone,id_,name,note,recipe));return recipe
  return f
P='01_hollow_creek'; R='02_county_and_river'; S='03_salvage_garage'; F='04_forge_proving'; T='05_town_and_service'
def feet(g,xs,zs,h,k='dark',w=.072):
  for x in xs:
    for z in zs:g.box((x,h/2,z),(w,h,w),k,.009)
def frame(g,w,h,d,k='rawmetal',rail=.065):
  feet(g,[-w/2+rail/2,w/2-rail/2],[-d/2+rail/2,d/2-rail/2],h,k,rail)
  for y in [.13,h-.05]:
    for z in [-d/2+rail/2,d/2-rail/2]:g.box((0,y,z),(w,rail,rail),k,.008)
    for x in [-w/2+rail/2,w/2-rail/2]:g.box((x,y,0),(rail,rail,d),k,.008)
def pallet(g,w=1.23,d=.96,y=0):
  for a in [-.35,0,.35]:g.box((a*w,y+.054,0),(w*.16,.108,d),'wood',.006)
  for j in range(6):
    z=(j/5-.5)*d*.94
    g.box((0,y+.133,z),(w,.05,d*.126),'acacia',.007)
def crate(g,c,s,k='wood'):
  g.box(c,s,k,.016)
  x,y,z=c; w,h,d=s
  for p in [-.4,.4]:
    for f in [-1,1]:
      g.box((x+p*w,y,z+f*(d*.5+.013)),(.075,h*.97,.034),'acacia',.006)
      g.box((x+p*w,y+h*.51,z),(.074,.026,d),'acacia',.005)
def concrete(g,x,y,z,w,h,d):g.box((x,y,z),(w,h,d),'concrete',.025)
def strip(g,x,y,z,w,k='amber'):
  g.box((x,y,z),(w,.077,.042),'dark',.011)
  for j in range(3):g.box((x+(j-1)*w*.285,y,z+.026),(w*.185,.036,.009),k,.004)
def tread(g,x,y,z,w,d,k='rawmetal'):
  g.box((x,y,z),(w,.062,d),k,.009)
  for j in range(5):g.box((x,y+.035,z+(j-2)*d*.15),(w*.91,.011,.021),'aluminum',.002)
def fence(g,w,h,k='wood',crossed=False):
  for x in [-w*.5,w*.5]:g.box((x,h*.49,0),(.105,h,.105),k,.008)
  for y in [.31*h,.71*h]:g.box((0,y,0),(w,.105,.078),k,.01)
  if crossed:g.tube((-w*.49,.28*h,.034),(w*.49,.74*h,.034),.041,k,4)
def paper(g,x,y,z,w,h,k='cream'):
  g.box((x,y,z),(w,h,.005),k)

@entry(P,'hc_hose_reel','Hose Reel & Spigot','Trailer porch or narrow service yard; +Z points to hose connection.')
def hc_hose(g):
  concrete(g,0,.045,0,.67,.09,.47)
  g.box((0,.39,-.16),(.12,.69,.12),'rawmetal',.018)
  for z in [-.09,.028]:
    g.tube((0,.61,z),(0,.61,z+.035),.253,'sage',18,inner=.052)
  for j in range(9):
    z=-.074+j*.017
    g.tube((0,.61,z),(0,.61,z+.021),.199+j%2*.014,'teal',18,inner=.166)
  g.rod((.17,.61,.07),(.28,.61,.07),.021,'metal');g.rod((.28,.61,.07),(.28,.61,.15),.022,'rubber')
  g.cable([(-.08,.45,.09),(-.24,.33,.15),(-.24,.1,.22),(-.04,.088,.32),(.15,.14,.29)],'teal',.018)
  g.rod((.15,.14,.29),(.22,.19,.32),.027,'aluminum')
@entry(P,'hc_trailer_skirting_repair','Trailer Skirting Repair Panel','2.36 m wall module; hide final trim inside trailer shell.')
def hc_skirt(g):
  g.box((0,.36,0),(2.34,.68,.07),'siding',.015)
  for j in range(21):
    k='ruststeel' if 3<=j<=8 else ('cream' if j<15 else 'sage')
    x=(j-10)*.104
    g.box((x,.35,.047),(.085,.62,.031),k,.011)
  for y in [.05,.665]:g.box((0,y,.06),(2.36,.062,.048),'aluminum',.008)
  g.box((-.22,.26,.075),(.54,.25,.026),'grime',.009)
  for j in range(6):g.box((-.22,.16+j*.039,.099),(.47,.014,.018),'corrugate')
@entry(P,'hc_clothesline','Weathered Clothesline','Place in an occupied back yard; low-poly permanent cloth dressing.')
def hc_clothes(g):
  for x in [-1.34,1.34]:
    g.cyl(x,0,0,.036,1.92,'ruststeel',10)
    g.rod((x,1.75,-.38),(x,1.75,.38),.031,'rawmetal')
  for z in [-.31,0,.31]:
    p=[(j*.335-1.34,1.75-.14*(1-((j-4)/4)**2),z) for j in range(9)]
    g.cable(p,'metal',.009)
  for x,z,w,h,k in [(-.71,-.31,.57,.61,'blue'),(.20,-.31,.54,.46,'cream'),(.87,-.31,.4,.46,'burgundy'),(-.35,.31,.4,.38,'sage'),(.45,.31,.56,.59,'white')]:
    for j in range(3):
      a=x-w/2+j*w/3;b=a+w/3
      q=[(a,1.61,z),(b,1.61,z+.016),(b,1.61-h,z+.066),(a,1.61-h,z+.032)]
      g.quad(q,k,(0,0,1));g.quad(q,k,(0,0,-1))
    for f in [-1,1]:g.box((x+w*.36*f,1.62,z),(.025,.078,.036),'acacia',.003)
@entry(P,'hc_shared_bulletin','Shared Notice Board','Use at a road turn, lot office, or early story backdrop. No gameplay hook.')
def hc_bulletin(g):
  feet(g,[-.65,.65],[0],2.15,'wood',.112)
  g.box((0,1.46,0),(1.47,1.01,.145),'wood',.029)
  g.box((0,1.45,.095),(1.33,.86,.055),'cream',.014)
  g.roof(1.7,.47,1.99,.16,'tar')
  g.panel(0,1.76,.14,1.07,.26,'bulletin','wood',th=.018)
  for j,(x,y,k) in enumerate([(-.40,1.37,'orange'),(-.06,1.37,'white'),(.30,1.32,'white'),(.46,1.05,'sage'),(-.33,1.03,'cream')]):
    paper(g,x,y,.133,.18+.04*(j%3),.23,k)
    for a in range(3):g.box((x,y+.038-a*.034,.138),(.11,.008,.004),'grime')
@entry(P,'hc_lot_marker_post','Lot 08 Porch Address','Face road; repeat with a relabeled material for adjacent lots.')
def hc_lot(g):
  for x in [-.24,.24]:g.box((x,.40,0),(.096,.8,.109),'wood',.013)
  g.panel(0,.69,.074,.75,.34,'lot','ruststeel')
  g.bolts(0,.69,.109,.28,.11)
  g.box((0,.21,.015),(.63,.065,.09),'rust',.01)
@entry(P,'hc_park_office_kiosk','Hollow Creek Park Office Kiosk','Small closed office exterior. Park signage is baked; no interior or collision supplied.')
def hc_office(g):
  w,d,h=3.35,2.45,2.3
  concrete(g,0,.12,0,w+.28,.24,d+.4)
  g.box((0,.24+h/2,0),(w,h,d),'sage',.037)
  for j in range(11):
    y=.35+j*.20
    g.box((0,y,1.23),(w-.09,.049,.042),'siding',.009)
  for x in [-1.66,1.66]:
    g.box((x,1.39,1.26),(.12,2.26,.106),'cream',.02)
    for j in range(10):g.box((x,1.45,-1.1+j*.235),(.053,2.03,.036),'wood',.004)
  g.roof(w+.44,d+.38,2.56,.45,'tar')
  g.box((-.91,1.27,1.298),(.86,1.96,.11),'wood',.034)
  g.box((-.89,1.56,1.37),(.55,.67,.025),'glass',.022)
  g.panel(.65,2.07,1.34,1.45,.37,'office','sage')
  g.box((.65,1.29,1.30),(1.47,.78,.10),'dark',.035)
  for x in [.26,1.01]:g.box((x,1.31,1.359),(.63,.62,.026),'glass',.009)
  g.box((.65,.85,1.43),(1.6,.083,.41),'acacia',.013)
  g.box((.45,1.78,1.63),(2.31,.12,.69),'burgundy',.017)
  concrete(g,-.91,.079,1.58,1.18,.158,.61)
@entry(P,'hc_propane_pair','Propane Bottle Pair','Exterior of older trailers. Decorative, not interactive.')
def hc_propane(g):
  concrete(g,0,.042,0,.86,.085,.46)
  for x,k in [(-.2,'cream'),(.2,'sage')]:
    g.cyl(x,.085,0,.16,.061,'rawmetal',14)
    g.cyl(x,.13,0,.18,.45,k,18)
    g.cyl(x,.57,0,.18,.105,k,18,.09)
    g.tube((x,.65,0),(x,.76,0),.109,'aluminum',12,inner=.087)
    g.cyl(x,.66,0,.045,.11,'yellow',8)
  g.cable([(-.2,.73,0),(-.10,.82,0),(.09,.84,-.04),(.20,.73,0)],'rubber',.019)
@entry(P,'hc_rain_barrel','Ribbed Rain Barrel and Downspout','Position near a trailer gutter; container and hose are one prop.')
def hc_barrel(g):
  g.cyl(0,0,0,.27,.13,'teal',16,.31)
  g.cyl(0,.12,0,.31,.68,'teal',18)
  g.cyl(0,.79,0,.34,.06,'dark',18)
  for y in (.16,.33,.50,.68):g.cyl(0,y,0,.322,.036,'blue',16)
  g.tube((.21,.18,.17),(.27,.18,.31),.04,'aluminum',10)
  g.cable([(.27,.18,.31),(.36,.1,.37),(.43,.045,.41),(.52,.043,.27)],'rubber',.015)
  g.cable([(-.15,.83,-.10),(-.15,.95,-.2),(-.15,1.55,-.2)],'corrugate',.049)
@entry(P,'hc_planter_tire_cluster','Repurposed Tire Planters','Near trailer porches, gardens and informal parking.')
def hc_planters(g):
  for x,z,r in [(-.39,0,.32),(.29,.17,.24),(.11,-.32,.23)]:
    g.tube((x,.03,z),(x,.16,z),r,'rubber',18,inner=r*.76)
    g.cyl(x,.05,z,r*.75,.095,'soil',14)
    for i in range(6):
      a=i*math.tau/6; q=(x+math.cos(a)*r*.39,.17,z+math.sin(a)*r*.40)
      s=add(q,(math.cos(a)*.042,.21+.04*(i%3),math.sin(a)*.042))
      g.rod(q,s,.008,'green');g.cyl(s[0],s[1],s[2],.031,.035,'yellow' if i%2 else 'orange',7,.036)
@entry(P,'hc_lean_to_carport','Corrugated Drive-Through Carport','Open vehicle bay. Hand-author collision only for the posts.')
def hc_carport(g):
  w,d=3.95,5.45
  feet(g,[-1.87,1.87],[-2.5,0,2.5],2.49,'ruststeel',.117)
  for x in [-1.87,1.87]:g.box((x,2.43,0),(.133,.19,d),'metal',.014)
  for z in [-2.46,0,2.46]:
    for x in [-1.71,1.71]:g.rod((x,1.90,z),(x*.80,2.43,z),.048,'ruststeel')
  for i in range(16):
    x=-1.94+i*.259
    g.box((x,2.52+(1-abs(x)/2)*.24,0),(.268,.051,d+.33),'corrugate' if i%7 else 'ruststeel',.007)
  for z in [-2.85,2.85]:g.box((0,2.53,z),(4.18,.091,.085),'rawmetal',.007)
@entry(P,'hc_laundry_utility_sink','Outdoor Laundry Sink','Utility pad, washing room, or backyard; +Z is working side.')
def hc_sink(g):
  frame(g,1.15,.95,.53,'ruststeel')
  g.box((0,.94,0),(1.23,.123,.63),'aluminum',.018)
  g.box((0,1.012,.032),(.82,.025,.37),'dark',.022)
  for x in [-.43,.43]:g.box((x,1.03,.03),(.072,.07,.49),'aluminum',.013)
  g.cable([(0,1,-.215),(0,1.24,-.215),(0,1.28,-.105),(0,1.17,-.079)],'rawmetal',.024)
  for x in [-.15,.15]:g.cyl(x,1.0,-.2,.044,.081,'metal',8)
  g.rod((0,.83,0),(0,.19,0),.031,'rubber')
@entry(P,'hc_assorted_steps','Replacement Trailer Steps','Three timber treads; no collision or walk logic.')
def hc_steps(g):
  for x in [-.46,.46]:
    g.box((x,.25,-.08),(.117,.45,.77),'wood',.015)
    g.box((x,.38,-.35),(.117,.71,.43),'acacia',.019)
  for i in range(3):
    y=.20+.19*i;z=.40-i*.341
    g.box((0,y,z),(1.19,.079,.408),'acacia' if i!=1 else 'wood',.016)
    g.box((0,y+.047,z+.18),(1.06,.02,.024),'ruststeel',.003)
  feet(g,[-.52,.52],[-.42],1.27,'ruststeel')
  for x in [-.52,.52]:g.rod((x,.59,.41),(x,1.22,-.43),.03,'metal')
@entry(P,'hc_patchwork_fence','Patchwork Privacy Fence','2.50 m garden segment with aged slats, straighten on paved terrain.')
def hc_fence(g):
  fence(g,2.40,1.25,'wood')
  for j in range(20):
    h=1.02+(j*37%9)*.016
    g.box(((j-9.5)*.114,h/2,.041),(.10,h,.062),['sage','wood','acacia','cream'][j%4] if j%7 in (0,1) else 'wood',.008)
@entry(P,'hc_picnic_booth','Sun-Faded Picnic Table','Trailer communal yard or roadside diner.')
def hc_picnic(g):
  for x in [-.62,.62]:
    for f in [-1,1]:
      g.rod((x,.05,f*.56),(x,.70,-f*.25),.053,'wood')
      g.box((x,.408,0),(.13,.104,1.34),'acacia',.011)
  for z in [-.29,-.14,.01,.16,.31]:
    g.box((0,.762,z),(1.77,.074,.128),'acacia',.014)
  for z in [-.57,.57]:
    g.box((0,.486,z),(1.75,.065,.29),'wood',.013)
    g.box((0,.52,z),(1.66,.025,.203),'blue',.006)

@entry(R,'county_crossing_marker','Creek Crossing Marker Pair','Place on far shoulder between guardrail and approach; not a traffic control system.')
def r_cross(g):
  for x,s in [(-.62,'cross'),(.62,'flood')]:
    g.cyl(x,0,0,.038,1.58,'metal',10)
    concrete(g,x,.055,0,.20,.11,.20)
    g.panel(x,1.33,.045,.76 if x<0 else .34,.40 if x<0 else .74,s,'aluminum')
@entry(R,'county_box_culvert','Twin Cell Box Culvert','Open tunnel geometry. Center under a driveway, no vehicle collision included.')
def r_culvert(g):
  for x in [-.97,0,.97]:concrete(g,x,.43,0,.25,.86,1.18)
  for y in [.092,.812]:concrete(g,0,y,0,2.17,.183,1.18)
  for x in [-1.25,1.25]:g.box((x,.24,.22),(.21,.48,.85),'concrete',.033,.40*(1 if x>0 else -1))
  g.box((0,.925,0),(2.34,.084,1.28),'grime',.018)
@entry(R,'county_ditch_grate','Ditch Catch Basin and Iron Grate','Drainage stand-in for curb or low shoulder; 1.10 m wide.')
def r_drain(g):
  concrete(g,0,.074,0,1.12,.15,1.00)
  g.box((0,.153,0),(.92,.031,.78),'dark',.018)
  for x in [-.459,.459]:g.box((x,.185,0),(.07,.069,.89),'rust',.01)
  for j in range(13):g.box(((j-6)*.068,.199,0),(.042,.057,.79),'ruststeel',.006)
  for z in [-.405,.405]:g.box((0,.18,z),(.98,.086,.076),'rawmetal',.009)
@entry(R,'county_farm_gate','Ranch Entry Tube Gate','3.8 m gate with latch, hinges, and mesh-free silhouette.')
def r_gate(g):
  for x in [-1.91,1.91]:
    g.cyl(x,0,0,.084,1.52,'wood',10)
    concrete(g,x,.057,0,.30,.115,.29)
  for x in [-1.72,-.86,0,.86,1.72]:g.rod((x,.171,0),(x,1.23,0),.038,'ruststeel')
  for y in [.21,.45,.70,.95,1.20]:g.rod((-1.72,y,0),(1.72,y,0),.031,'rawmetal')
  for y in [.35,.98]:g.rod((-1.92,y,0),(-1.70,y,0),.051,'rust')
  g.rod((1.70,.91,0),(1.92,.91,.02),.032,'aluminum')
@entry(R,'county_milepost','County Route Milepost','Rural shoulder distance reference, +Z faces traffic.')
def r_mile(g):
  g.box((0,.75,0),(.082,1.5,.069),'metal',.012)
  g.panel(0,1.24,.039,.49,.53,'mile','rawmetal')
  g.cyl(0,0,0,.11,.12,'soil',10)
@entry(R,'county_detour_barrier','Fold-Out Washout Barricade','Place at a damaged side road, not across active routes. Static scenery.')
def r_barrier(g):
  for x in [-.68,.68]:
    for z in [-.28,.28]:g.rod((x,.071,z),(x,1.12,0),.034,'rawmetal')
  for y in [.43,.79]:g.box((0,y,.062),(1.53,.164,.062),'safety',.009)
  g.panel(0,.88,.113,.84,.45,'roadwork','orange')
  for x in [-.64,.64]:
    g.box((x,1.00,.107),(.13,.115,.107),'amber',.016)
@entry(R,'county_roadside_gravel_heap','Road Shoulder Gravel Heap','Scatter by culverts, construction or unpaved shoulders.')
def r_heap(g):
  rng=random.Random(944)
  m=18
  rings=[(1,0),(.76,.18),(.41,.41),(.14,.53)]
  loops=[]
  for r,y in rings:
    loops.append([(math.cos(i*math.tau/m)*(1.49*r)*(0.9+rng.random()*.22),y+rng.random()*.038,math.sin(i*math.tau/m)*(.98*r)*(0.9+rng.random()*.20)) for i in range(m)])
  for j in range(3):
    for i in range(m):
      k=(i+1)%m
      g.quad([loops[j][i],loops[j][k],loops[j+1][k],loops[j+1][i]],'gravel' if (j+i)%5 else 'soil',(0,1,0))
  for i in range(m):g.tri([(0,.56,0),loops[-1][i],loops[-1][(i+1)%m]],'gravel',None,(0,1,0))
  for _ in range(16):
    x=rng.uniform(-1.7,1.7);z=rng.uniform(-1.08,1.08)
    if (x/1.42)**2+(z/.95)**2>.52:
      r=rng.uniform(.032,.092);g.cyl(x,0,z,r,r*.55,'concrete',6,r*.72)
@entry(R,'county_handrail_bridge_end','Bridge Parapet End with Reflector','Curbside concrete end, aligned along its long X axis.')
def r_parapet(g):
  concrete(g,0,.14,0,2.05,.28,.46)
  for x,y,w,h in [(-.66,.35,.68,.58),(0,.49,.66,.85),(.67,.57,.68,1.03)]:concrete(g,x,y,0,w,h,.31)
  g.box((-.93,.43,.166),(.20,.21,.034),'safety',.012)
  g.box((-.93,.45,.185),(.155,.041,.012),'reflect',.005)
@entry(R,'county_silt_roll','Stake-and-Silt Roll','Rodent-safe ditch / erosion boundary scenery along the banks.')
def r_silt(g):
  g.tube((-1.36,.13,0),(1.36,.13,0),.132,'felt',12)
  for x in [-1.05,-.35,.35,1.05]:
    g.box((x,.24,.101),(.059,.49,.055),'acacia',.005)
    g.tube((x-.022,.13,0),(x+.022,.13,0),.138,'rust',12,inner=.127)
@entry(R,'county_flood_staff','Flood-Stage Staff Gauge','Concrete footings and printed staff for flood-prone lanes.')
def r_flood(g):
  concrete(g,0,.11,0,.48,.22,.44)
  g.box((0,1.33,0),(.141,2.53,.12),'rawmetal',.014)
  g.panel(0,1.30,.082,.245,2.10,'flood','cream')
  for j in range(8):
    g.box((.047,.45+j*.232,.126),(.075,.018,.007),'dark',.001)
@entry(R,'county_substation_box','Roadside Signal Cabinet','Place on maintenance pull-offs or rural crossroads. Opaque cabinet.')
def r_signal(g):
  concrete(g,0,.08,0,1.14,.16,.79)
  g.box((0,.85,0),(1.04,1.39,.66),'sage',.035)
  for x in [-.258,.258]:
    g.box((x,.86,.356),(.484,1.25,.045),'metal',.022)
    g.rod((x+.15,.84,.399),(x+.15,.98,.399),.019,'rubber')
  for j in range(8):g.box((-.27,.42+j*.045,.391),(.166,.015,.013),'dark')
  g.box((0,1.58,0),(1.15,.089,.75),'corrugate',.014)
@entry(R,'county_recessed_drain_pipe','Corrugated Drain Outfall','Embed rear section into bank, ring end points +Z.')
def r_outfall(g):
  g.tube((0,.43,-.62),(0,.43,.65),.42,'corrugate',20,inner=.372)
  for j in range(10):
    a=-.61+j*.133;g.tube((0,.43,a),(0,.43,a+.038),.444,'ruststeel',20,inner=.397)
  for x in [-.45,.45]:concrete(g,x,.095,.17,.16,.19,1.14)
@entry(R,'county_delineator_pair','Gravel Approach Reflector Posts','Outline paired pull-offs and unmarked rural driveways.')
def r_delineator(g):
  for j,x in enumerate([-.50,.50]):
    g.box((x,.51,0),(.079,1.02,.072),'cream' if j else 'wood',.013)
    g.box((x,.872,.047),(.097,.17,.042),'dark',.009)
    g.box((x,.887,.072),(.064,.107,.009),'amber' if j else 'reflect',.005)
    g.cyl(x,0,0,.125,.063,'gravel',10)
@entry(R,'county_wire_rail_end','Field Fence Corner Brace','One braced junction to terminate fence along road or field.')
def r_corner(g):
  for p in [(-.86,0),(0,0),(0,-.87)]:
    g.cyl(p[0],0,p[1],.071,1.31,'wood',11)
  for a,b in [((-.86,.22,0),(0,1.12,0)),((0,.20,-.87),(0,1.12,0))]:g.rod(a,b,.048,'acacia')
  for y in [.41,.70,.99]:
    g.rod((-.86,y,.02),(0,y,.02),.009,'rawmetal')
    g.rod((.02,y,-.87),(.02,y,0),.009,'rawmetal')
def shelf(g,w,h,d,k='rawmetal',rows=4):
  frame(g,w,h,d,k)
  for j in range(rows):
    y=.14+j*(h-.20)/rows
    g.box((0,y,0),(w-.06,.079,d-.025),k,.009)
    g.box((0,y+.002,d*.5),(w-.05,.072,.03),'aluminum',.006)
def drum(g,x,y,z,k='blue',r=.28,h=.88):
  g.cyl(x,y,z,r,h,k,18)
  for a in [.018,.32,.67,.96]:
    g.cyl(x,y+a*h,z,r*1.042,.028,'ruststeel',18)
  g.cyl(x+.10,y+h,z-.055,.038,.021,'rawmetal',9)
def case(g,x,y,z,w,d,k):
  g.box((x,y+.09,z),(w,.18,d),k,.025)
  g.box((x,y+.183,z),(w+.013,.044,d+.014),'dark',.02)
  for f in [-1,1]:g.box((x+f*w*.30,y+.127,z+d*.52),(.081,.07,.028),'aluminum',.006)
  for f in [-1,1]:g.box((x+f*.066,y+.091,z+d*.55),(.032,.046,.054),'dark',.005)
  g.box((x,y+.111,z+d*.605),(.139,.028,.03),'dark',.005)
def actuator(g,a,b,k='metal'):
  mid=mul(add(a,b),.5)
  g.tube(a,mid,.105,k,12)
  g.tube(mid,b,.066,'aluminum',12)
  for q in [a,b]:g.tube(add(q,(-.07,0,0)),add(q,(.07,0,0)),.083,'ruststeel',14,inner=.025)
def control(g,x,y,z,w=.3,h=.42):
  g.box((x,y,z),(w,h,.135),'dark',.024)
  g.box((x,y+h*.22,z+.073),(w*.77,h*.28,.017),'glass',.008)
  for j,k in enumerate(['amber','red','teal']):g.box((x+(j-1)*w*.22,y-h*.15,z+.085),(w*.14,.038,.02),k,.008)

@entry(S,'salvage_test_workbench','Rebuild Workbench with Vise','First repair bench or junkyard maintenance bay; +Z is working side.')
def s_bench(g):
  frame(g,2.3,1.01,.78,'blue',.08)
  g.box((0,.994,0),(2.34,.125,.84),'acacia',.034)
  for j in range(6):g.box(((j-2.5)*.36,1.059,0),(.027,.008,.80),'wood')
  for y in [.42,.60,.77]:
    g.box((-.743,y,.134),(.67,.155,.53),'blue',.016)
    g.rod((-.88,y,.424),(-.62,y,.424),.02,'aluminum')
  g.cyl(.65,1.06,.12,.20,.065,'ruststeel',14)
  g.box((.65,1.19,.13),(.28,.21,.43),'teal',.03)
  for z in [.13,.335]:g.box((.65,1.32,z),(.34,.094,.101),'rawmetal',.012)
  g.rod((.65,1.21,.16),(.65,1.21,.46),.039,'aluminum');g.rod((.52,1.21,.46),(.78,1.21,.46),.026,'aluminum')
  case(g,-.48,1.07,-.19,.42,.29,'orange')
  for j in range(4):g.rod((-.29+j*.069,1.079,.18),(-.24+j*.071,1.079,.27),.012,'aluminum')
@entry(S,'salvage_binned_shelf','Used Parts Shelf','Spares assortment and shallow bin labels; one prop for backdrop.')
def s_shelf(g):
  shelf(g,1.86,2.06,.67,'metal',5)
  for j,count in enumerate([3,4,3,3,2]):
    yy=.19+j*.367
    for i in range(count):
      x=(i-(count-1)/2)*(.40 if count>2 else .62)
      w=.36 if count>=3 else .46
      k=['teal','blue','cream','red','orange'][((i+2)*j+i)%5]
      if j%2:
        case(g,x,yy,-.05,w,.30,k)
      else:
        g.box((x,yy+.08,-.07),(w,.153,.34),k,.021)
        g.box((x,yy+.074,.111),(w*.32,.046,.021),'cream',.005)
        g.cyl(x,yy+.155,-.07,w*.25,.063,'ruststeel',10)
@entry(S,'salvage_toolwall','Pegboard Tool Wall','Wall mount for repairs; printed perforations are represented by low-poly inserts.')
def s_wall(g):
  g.box((0,.54,0),(1.58,1.08,.07),'wood',.018)
  g.box((0,.54,.041),(1.44,.94,.035),'felt',.013)
  for y in [.26,.58,.88]:
    g.box((0,y,.069),(1.37,.045,.04),'rawmetal',.005)
  for j in range(8):
    x=-.61+j*.17; y=.31+(j%3)*.267
    k='aluminum' if j%2 else 'metal'
    g.rod((x,y-.14,.114),(x,y+.015,.114),.022+(j%3)*.006,k)
    g.tube((x,y+.056,.10),(x,y+.056,.127),.046,'rawmetal',10,inner=.028)
    g.box((x,y-.124,.12),(.031,.082,.049),'orange' if j%3==0 else 'rubber',.007)
@entry(S,'salvage_hydraulic_shop_press','Manual Shop Press','Static hydraulic press and platen. Decorative mechanism.')
def s_press(g):
  for x in [-.53,.53]:g.box((x,1.10,0),(.13,2.2,.18),'burgundy',.021)
  for y in [.17,2.09]:g.box((0,y,0),(1.22,.199,.21),'burgundy',.018)
  for x in [-.53,.53]:g.box((x,.053,0),(.22,.106,.78),'rawmetal',.013)
  for j in range(9):
    for x in [-.53,.53]:g.tube((x,.4+j*.168,.095),(x,.4+j*.168,.11),.029,'dark',8)
  for z in [-.10,.10]:g.box((0,.83,z),(1.05,.148,.12),'rawmetal',.013)
  g.cyl(0,1.63,0,.17,.39,'metal',16)
  g.cyl(0,1.21,0,.077,.44,'aluminum',14)
  g.rod((.53,1.18,.15),(.87,1.42,.15),.027,'rawmetal')
@entry(S,'salvage_air_compressor','Portable Compressor Rig','Against a wall or next to paint prep; hoses are static.')
def s_compressor(g):
  g.tube((-.46,.32,0),(.46,.32,0),.278,'blue',18)
  for a,b,r2 in [((-.46,.32,0),(-.60,.32,0),.18),((.46,.32,0),(.61,.32,0),.18)]:g.tube(a,b,.278,'blue',18,r2)
  for x in [-.40,.38]:
    for z in [-.25,.25]:g.tube((x,.111,z),(x,.111,z+.075),.105,'rubber',12)
  g.box((0,.63,0),(.51,.151,.37),'rawmetal',.028)
  g.tube((-.17,.747,0),(.18,.747,0),.147,'metal',14)
  for j in range(7):
    x=-.19+j*.06;g.tube((x,.745,0),(x+.024,.745,0),.163,'rawmetal',12,inner=.134)
  g.rod((.37,.62,.17),(.37,.85,.17),.036,'rawmetal')
  g.tube((.37,.82,.20),(.37,.82,.245),.068,'white',12)
  g.cable([(.37,.67,.159),(.49,.59,.25),(.63,.25,.34),(.51,.03,.35),(.29,.025,.40),(.09,.025,.34)],'rubber',.025)
@entry(S,'salvage_oil_drain','Mobile Drain Catch Cart','Park under starter craft with optional external gameplay prompt.')
def s_oil(g):
  for x in [-.33,.33]:
    for z in [-.21,.21]:g.tube((x,.082,z),(x,.082,z+.061),.081,'rubber',10)
  g.box((0,.16,0),(.75,.10,.59),'metal',.031)
  g.cyl(0,.2,0,.234,.51,'orange',16,.196)
  g.cyl(0,.708,0,.055,.44,'rawmetal',12)
  g.cyl(0,1.135,0,.105,.128,'metal',14,.31)
  g.tube((0,1.254,0),(0,1.293,0),.317,'dark',18,inner=.275)
  g.cyl(0,1.250,0,.269,.018,'grime',16)
  g.rod((.35,.16,0),(.57,.89,0),.035,'rawmetal')
@entry(S,'salvage_recovery_cart','Manual Recovery Dolly','For the broken FORGE 07 recovery scene; supports craft separately.')
def s_dolly(g):
  for x in [-.59,.59]:
    for z in [-.72,.72]:
      g.tube((x-.11,.16,z),(x+.11,.16,z),.159,'rubber',16,inner=.055)
      g.tube((x-.12,.16,z),(x+.12,.16,z),.086,'rawmetal',12)
    g.box((x,.295,0),(.151,.156,1.79),'burgundy',.03)
  for z in [-.76,0,.76]:g.box((0,.295,z),(1.26,.144,.139),'metal',.018)
  for x in [-.46,.46]:tread(g,x,.408,0,.34,1.66,'rawmetal')
  for x in [-.26,.26]:g.rod((x,.29,.78),(0,.28,1.68),.045,'metal')
  g.tube((0,.28,1.67),(0,.28,1.76),.106,'rawmetal',12,inner=.060)
@entry(S,'salvage_breaker_station','Battery Breaker Test Stand','Fictional low-voltage salvage workflow set dressing; circuitry is visual.')
def s_breaker(g):
  frame(g,.86,.826,.56,'ruststeel')
  g.box((0,.87,0),(.94,.112,.62),'teal',.017)
  g.box((0,1.16,-.07),(.63,.43,.31),'metal',.029)
  control(g,0,1.155,.146,.54,.379)
  for k,x in [('red',-.284),('rubber',.283)]:
    g.cable([(x,1.06,.15),(x*1.22,.96,.25),(x*1.38,.65,.32),(x*1.38,.42,.39),(x*.85,.36,.40)],k,.017)
    g.rod((x*.85,.36,.40),(x*.5,.35,.39),.026,'rawmetal')
@entry(S,'salvage_torque_cart','Two-Tray Service Cart','Small shop-floor silhouette, with shop consumables and case.')
def s_cart(g):
  for x in [-.32,.32]:
    for z in [-.23,.23]:g.tube((x,.052,z),(x,.052,z+.059),.058,'rubber',12)
  frame(g,.79,.88,.51,'teal',.050)
  for y in [.23,.75]:
    g.box((0,y,0),(.76,.055,.50),'teal',.012)
    for f in [-1,1]:
      g.box((0,y+.042,f*.247),(.76,.08,.042),'metal',.008)
      g.box((f*.375,y+.043,0),(.034,.086,.48),'metal',.008)
  case(g,-.12,.784,-.04,.42,.25,'red')
  g.cyl(.24,.79,0,.071,.19,'blue',12)
  g.rod((.36,.855,-.16),(.50,.855,-.16),.022,'aluminum')
  g.rod((.50,.855,-.16),(.50,.855,.16),.027,'aluminum')
@entry(S,'salvage_fan_on_stand','Belt-Drive Shop Fan','Static fan blades and grill; no live particles or animation.')
def s_fan(g):
  g.box((0,.062,0),(.66,.124,.50),'rawmetal',.035)
  g.cyl(0,.112,-.05,.058,1.22,'dark',12)
  for z in [-.071,.148]:g.tube((0,1.42,z),(0,1.42,z+.028),.455,'metal',24,inner=.419)
  g.tube((0,1.42,-.166),(0,1.42,.037),.126,'ruststeel',13)
  for j in range(5):
    a=j*math.tau/5
    p=[(.065,0),(.21,.09),(.399,.118),(.36,-.02),(.19,-.073)]
    q=[(x*math.cos(a)-y*math.sin(a),1.42+x*math.sin(a)+y*math.cos(a),.064) for x,y in p]
    for i in [1,2,3]:g.tri([q[0],q[i],q[i+1]],'blue',None,(0,0,1))
  for j in range(9): 
    a=j*math.tau/9;g.rod((0,1.42,.177),(.424*math.cos(a),1.42+.424*math.sin(a),.178),.009,'rawmetal')
  g.tube((0,1.42,.154),(0,1.42,.191),.097,'blue',14)
@entry(S,'salvage_containment_drums','Spill Pallet and Three Drums','Use in salvage, service yards, or factory. Static industrial set dressing.')
def s_drums(g):
  g.box((0,.087,0),(1.31,.175,1.05),'dark',.033)
  for j in range(12):g.box((0,.183,(j-5.5)*.079),(1.17,.026,.027),'rawmetal',.005)
  drum(g,-.31,.187,-.17,'blue',.25,.77)
  drum(g,.29,.187,-.15,'orange',.25,.83)
  drum(g,-.07,.187,.31,'cream',.205,.55)
@entry(S,'salvage_used_parts_counter','Used-Parts Counter','Player-facing sign and work surface for salvage sales or dialogue.')
def s_counter(g):
  g.box((0,.46,0),(1.9,.92,.69),'blue',.027)
  g.box((0,.94,0),(2.04,.10,.81),'acacia',.020)
  g.panel(0,.54,.36,1.12,.46,'parts','metal')
  for x in [-.82,.82]:g.box((x,.48,.364),(.11,.87,.045),'rawmetal',.012)
  g.box((-.51,1.088,-.08),(.32,.196,.25),'dark',.023)
  g.box((-.51,1.125,.054),(.263,.127,.019),'glass',.013)
  case(g,.47,1.0,.04,.38,.24,'orange')
@entry(S,'salvage_tow_strap_caddy','Tow Straps and Hooks','Recovery prep prop for garage, delivery yard or tow zone.')
def s_straps(g):
  frame(g,.64,1.26,.44,'metal',.055)
  for x,k in [(-.18,'yellow'),(.16,'orange')]:
    g.rod((x,1.07,-.21),(x,1.07,.28),.026,'rawmetal')
    for z in [-.12,.015,.14]:
      g.tube((x,.81,z),(x,.81,z+.04),.215,k,18,inner=.181)
    g.tube((x,.57,.07),(x,.57,.103),.075,'aluminum',14,inner=.05)
  g.box((0,.19,0),(.56,.071,.33),'metal',.012)
@entry(S,'salvage_burnt_thruster_stack','Salvaged Lift-Module Stack','Scrapyard prop. Fictional non-operational hover hardware.')
def s_module(g):
  pallet(g,1.44,1.22)
  for x,z,h,k in [(-.36,0,.49,'ruststeel'),(.40,-.12,.65,'metal')]:
    g.tube((x,.16,z),(x,.16+h,z),.306,k,18,inner=.198)
    for y in [.19,.53]:
      if y<h+.16:g.tube((x,y,z),(x,y+.045,z),.335,'rawmetal',16,inner=.277)
    for j in range(10):
      a=j*math.tau/10
      g.box((x+.31*math.sin(a),.30,z+.31*math.cos(a)),(.061,.25,.061),'rust',.009,a)
  g.cable([(-.36,.65,.18),(-.26,.68,.25),(.01,.70,.32),(.20,.59,.38),(.30,.19,.46)],'rubber',.028)
@entry(S,'salvage_bay_portal','Salvage Bay Portal with Sign','Dress a wide workshop opening. Frame is static; place doors separately.')
def s_portal(g):
  for x in [-2.16,2.16]:
    concrete(g,x,.21,0,.42,.42,.60)
    g.box((x,1.70,0),(.25,2.70,.32),'burgundy',.023)
    for y in [.50,.97]:g.box((x,y,.185),(.263,.31,.068),'safety',.011)
  g.box((0,3.03,0),(4.60,.26,.43),'ruststeel',.018)
  g.panel(0,3.17,.24,2.67,.52,'garage','dark')
  for x in [-1.50,1.50]:strip(g,x,2.92,.23,.43)
@entry(S,'salvage_sheltered_parts_cage','Open Parts Cage','Use for overflow outside the salvage garage, optional simple collider.')
def s_cage(g):
  frame(g,2.23,1.87,1.35,'ruststeel',.078)
  for z in [-.655,.655]:
    for x in [-1.02,-.74,-.46,.46,.74,1.02]:g.rod((x,.18,z),(x,1.77,z),.018,'metal')
  for x in [-1.08,1.08]:
    for j in range(7):
      z=(j-3)*.185;g.rod((x,.18,z),(x,1.77,z),.018,'metal')
  g.roof(2.45,1.55,1.88,.13,'corrugate')
  for j in range(3):crate(g,(-.61+j*.61,.22,-.26),(.45,.42,.44))

@entry(F,'forge_checkpoint_booth','FORGE Proving Grounds Checkpoint','Opaque guard office and sign; standalone, allows right/left placement.')
def f_booth(g):
  concrete(g,0,.105,0,2.25,.21,1.90)
  g.box((0,1.28,0),(2.03,2.19,1.64),'metal',.075)
  g.box((0,2.46,0),(2.39,.20,1.99),'dark',.042)
  for x in [-.49,.49]:
    g.box((x,1.50,.851),(.85,.66,.07),'aluminum',.019)
    g.box((x,1.50,.894),(.71,.52,.015),'glass',.010)
  g.panel(0,.76,.873,1.43,.47,'forge','dark')
  g.box((.76,1.22,-.842),(.60,1.85,.07),'dark',.032)
  for x in [-1.04,1.04]:g.box((x,.48,.46),(.072,.47,.61),'safety',.012)
  control(g,.80,1.22,.90,.21,.27)
@entry(F,'forge_checkpoint_arm','Test Site Entry Gate Arm','Static entrance boom with caution strip. Does not block players by itself.')
def f_arm(g):
  concrete(g,-1.64,.08,0,.53,.16,.54)
  g.box((-1.64,.63,0),(.34,1.09,.39),'yellow',.038)
  g.tube((-1.64,1.04,-.22),(-1.64,1.04,.22),.16,'rawmetal',14)
  g.box((.06,1.105,.17),(3.57,.104,.105),'safety',.017)
  for x in [-.87,-.34,.24,.82,1.4]:g.box((x,1.12,.234),(.21,.043,.021),'reflect',.006)
  g.box((1.66,1.18,.17),(.16,.089,.148),'amber',.018)
@entry(F,'forge_loading_dock_07','FORGE Dock 07 Fascia','Match frame to wall or reuse detached as yard mockup.')
def f_dock(g):
  concrete(g,0,.22,0,4.54,.44,.66)
  g.box((0,1.69,-.125),(4.13,2.82,.151),'dark',.025)
  for y in range(16):g.box((0,.52+y*.158,-.035),(3.83,.149,.093),'corrugate' if y%5 else 'metal',.012)
  for x in [-2.08,2.08]:
    g.box((x,1.68,.04),(.175,2.81,.23),'ruststeel',.015)
    g.box((x,.78,.29),(.278,.63,.21),'rubber',.035)
  g.box((0,3.08,0),(4.57,.24,.43),'metal',.029)
  g.panel(0,3.34,.19,1.79,.42,'loading','dark')
  for x in [-1.49,1.49]:strip(g,x,3.10,.23,.32)
@entry(F,'forge_telemetry_pylon','Telemetry Pylon','Set back from track; status lights are color only, no dynamic lighting.')
def f_pylon(g):
  concrete(g,0,.16,0,.87,.32,.85)
  g.box((0,1.71,0),(.36,2.82,.34),'metal',.039)
  for y in [1.44,2.44]:
    g.box((0,y,0),(.45,.20,.46),'safety',.015)
  g.box((0,3.16,0),(.65,.32,.51),'dark',.044)
  strip(g,0,3.16,.275,.50,'teal')
  g.rod((0,3.28,0),(0,3.86,0),.023,'rawmetal')
  g.cyl(0,3.83,0,.065,.115,'amber',10)
  control(g,0,1.07,.21,.27,.29)
@entry(F,'forge_finish_sensor_gantry','Timing Sensor Gantry','6 m race-lane timing portal. No sensor scripts or collision.')
def f_gantry(g):
  for x in [-3.04,3.04]:
    concrete(g,x,.22,0,.65,.44,.79)
    g.box((x,1.91,0),(.211,3.35,.245),'metal',.037)
    g.box((x,.95,.149),(.238,.77,.078),'safety',.012)
    g.rod((x,3.20,0),(x*.79,3.78,0),.058,'rawmetal')
  g.box((0,3.77,0),(6.38,.35,.38),'metal',.038)
  g.panel(0,4.08,.062,1.75,.45,'lane','dark')
  for x in [-2.4,-1.3,1.3,2.4]:strip(g,x,3.77,.215,.59,'teal')
@entry(F,'forge_quarantine_stand','Tagged Inspection Stand','Use near the abandoned starter or in the factory inspection lane.')
def f_quarantine(g):
  for z in [-.412,.412]:
    g.box((0,.082,z),(1.23,.163,.32),'rawmetal',.023)
    for x in [-.43,.43]:g.box((x,.26,z),(.19,.26,.184),'orange',.020)
  for x in [-.43,.43]:tread(g,x,.39,0,.28,1.16,'rawmetal')
  for x in [-.54,.54]:g.rod((x,.22,-.34),(-x,.22,.34),.036,'metal')
  g.panel(0,.257,.59,.75,.28,'quarantine','dark')
@entry(F,'forge_inert_rail_fixture','Tooling Rail with Clamp Blocks','Factory alignment stand for hover assemblies. Decorative only.')
def f_rail(g):
  for x in [-.92,.92]:
    concrete(g,x,.079,0,.45,.156,.72)
    g.box((x,.253,0),(.23,.207,.43),'metal',.017)
  for z in [-.20,.20]:
    g.box((0,.350,z),(2.25,.110,.12),'rawmetal',.014)
    for x in [-.64,0,.66]:
      g.box((x,.43,z),(.193,.095,.199),'yellow',.027)
      g.rod((x,.45,z),(x,.59,z),.035,'dark')
  g.box((0,.28,.25),(.86,.123,.08),'safety',.016)
@entry(F,'forge_covered_rack','Covered Prototype Storage Rack','Industrial backdrop with three sample component crates and shade cover.')
def f_rack(g):
  frame(g,2.76,2.04,1.21,'metal')
  g.roof(3.02,1.53,2.06,.20,'corrugate')
  for y in [.22,1.14]:
    g.box((0,y,0),(2.69,.07,1.14),'rawmetal',.01)
    for x in [-.92,0,.92]:crate(g,(x,y+.29,0),(.71,.49,.78),'sage' if x==0 else 'wood')
  g.panel(0,1.89,.66,1.20,.31,'access','dark')
@entry(F,'forge_runoff_barrier','Modular Runoff Barrier','2.4 m tyre-backed separator for exterior track corners.')
def f_barrier(g):
  concrete(g,0,.114,0,2.54,.228,.84)
  for x in [-.84,0,.84]:
    for y in [.23,.47]:
      g.tube((x,y,-.08),(x,y+.205,-.08),.355,'rubber',16,inner=.25)
  g.box((0,.45,.371),(2.42,.28,.17),'safety',.029)
  g.box((0,.63,.343),(2.45,.095,.13),'rawmetal',.020)
@entry(F,'forge_power_service_pedestal','FORGE Power Service Pedestal','Decorative charge station with cables, designed to sit off the driving lane.')
def f_power(g):
  concrete(g,0,.115,0,.95,.23,.72)
  g.box((0,.92,0),(.73,1.38,.51),'metal',.072)
  g.box((0,1.63,0),(.79,.168,.57),'orange',.048)
  control(g,0,1.25,.30,.56,.45)
  g.panel(0,.65,.304,.53,.33,'fuel','dark')
  g.cable([(.34,1.19,.14),(.58,1.19,.23),(.70,.81,.24),(.72,.39,.28),(.52,.25,.28),(.35,.67,.25)],'rubber',.031)
  g.tube((.35,.67,.23),(.29,.73,.33),.056,'dark',10)
@entry(F,'forge_portable_floodlight','Transportable Floodlight Stand','Visual light lenses; use a separate budgeted light if needed.')
def f_light(g):
  frame(g,.91,.44,.67,'ruststeel')
  g.box((0,.24,0),(.77,.41,.55),'yellow',.034)
  g.cyl(0,.45,0,.056,2.28,'rawmetal',12)
  g.rod((-.62,2.72,0),(.62,2.72,0),.031,'metal')
  for x in [-.49,.49]:
    g.box((x,2.71,.05),(.4,.29,.147),'dark',.027)
    g.box((x,2.71,.132),(.342,.222,.025),'reflect',.017)
    for j in range(3):g.box((x+(j-1)*.093,2.71,.15),(.019,.195,.013),'aluminum')
@entry(F,'forge_recovery_framed_sign','FORGE Recovery Holding Sign','Freestanding sign for the discarded prototype rest area.')
def f_recovery(g):
  for x in [-.70,.70]:
    concrete(g,x,.10,0,.39,.20,.39)
    g.box((x,.99,0),(.12,1.83,.13),'ruststeel',.015)
  g.panel(0,1.51,.09,1.59,.65,'recovery','metal')
  for x in [-.70,.70]:g.bolts(x,1.5,.129,.043,.24)
@entry(F,'forge_diagnostic_case_pair','Trackside Diagnostic Cases','Consumable parts and hardware for factory or event staging.')
def f_cases(g):
  pallet(g,1.47,1.01)
  case(g,-.32,.159,0,.64,.59,'ruststeel')
  case(g,-.32,.382,-.02,.54,.51,'orange')
  case(g,.41,.159,-.14,.60,.43,'dark')
  control(g,.44,.425,.22,.44,.33)
  g.cable([(.45,.30,.21),(.55,.21,.34),(.32,.18,.44),(.09,.20,.42)],'rubber',.022)
@entry(F,'forge_observation_deck','Track Observer Platform','Short static trackside deck and stepped access; use custom collision if walkable.')
def f_deck(g):
  frame(g,2.69,.98,1.64,'ruststeel',.12)
  tread(g,0,1.01,0,2.72,1.72)
  for x in [-1.28,1.28]:
    for z in [-.77,.77]:g.rod((x,1.02,z),(x,1.90,z),.035,'yellow')
    for y in [1.46,1.88]:g.rod((x,y,-.77),(x,y,.77),.033,'yellow')
  for y in [1.46,1.88]:g.rod((-1.27,y,-.77),(1.27,y,-.77),.033,'yellow')
  for j in range(5):
    y=.14+j*.171;z=2.01-j*.258;tread(g,0,y,z,1.03,.314)
    for x in [-.45,.45]:g.box((x,y*.5,z),(.095,max(.11,y),.074),'rawmetal')
@entry(F,'forge_yard_stretcher','Open Prototype Transport Skid','Transport skid accepts visual load; no craft model or collider is included.')
def f_skid(g):
  for x in [-.81,.81]:
    g.box((x,.10,0),(.19,.20,2.77),'metal',.023)
    for z in [-1.22,1.22]:g.box((x,.24,z),(.27,.081,.29),'safety',.014)
  for z in [-1.22,-.41,.41,1.22]:g.box((0,.22,z),(1.81,.115,.175),'rawmetal',.013)
  for x in [-.67,.67]:
    for z in [-.71,.71]:
      g.cyl(x,.242,z,.157,.15,'rubber',12,.133)
      g.rod((x,.255,z),(x*.88,.48,z),.049,'metal')

@entry(T,'prairie_market_produce_stand','Prairie Market Produce Stall','Standalone front-of-shop stall with shaded bins.')
def t_market(g):
  frame(g,2.13,2.02,1.19,'wood',.086)
  g.box((0,.841,0),(2.10,.085,1.14),'acacia',.017)
  g.roof(2.41,1.74,1.998,.27,'green')
  g.panel(0,1.81,.87,1.5,.33,'market','wood')
  rng=random.Random(320)
  for i,x in enumerate([-.663,0,.663]):
    crate(g,(x,.97,.18),(.57,.205,.58),'wood')
    for j in range(13):
      a=x+rng.uniform(-.22,.22);z=.18+rng.uniform(-.22,.22)
      g.cyl(a,1.07,z,.043,.041,['red','orange','green'][i],8,.038)
@entry(T,'town_transit_post','County Transit Stop Pole','Use beside bus stops, schools, or neighborhood sidewalks.')
def t_bus(g):
  g.cyl(0,0,0,.13,.12,'concrete',10)
  g.cyl(0,.09,0,.043,2.48,'metal',12)
  g.panel(0,2.12,.052,.49,.55,'bus','rawmetal')
  g.box((0,1.48,.061),(.21,.33,.038),'cream',.006)
  for y in [1.38,1.45,1.52,1.58]:g.box((0,y,.084),(.15,.015,.006),'teal')
@entry(T,'town_parcel_dropbox','Street Parcel Drop Box','Residential or business frontage at curb; opaque.')
def t_parcel(g):
  concrete(g,0,.058,0,.70,.116,.62)
  g.box((0,.74,0),(.62,1.28,.53),'blue',.044)
  g.roof(.64,.535,1.365,.12,'blue')
  g.box((0,1.09,.272),(.488,.178,.045),'dark',.023)
  g.rod((-.15,1.06,.306),(.15,1.06,.306),.024,'aluminum')
  g.box((0,.61,.277),(.433,.48,.045),'metal',.026)
  g.box((.159,.67,.306),(.075,.041,.026),'orange',.007)
@entry(T,'town_bike_hoop_cluster','Three Bicycle Parking Hoops','Mount on shop or school paving; no physics setup.')
def t_bike(g):
  for x in [-.56,0,.56]:
    pts=[(x,.045,-.33),(x,.61,-.33)]
    for j in range(1,8):
      a=math.pi-math.pi*j/8;pts.append((x,.63+math.sin(a)*.325,math.cos(a)*.33))
    pts.extend([(x,.61,.33),(x,.045,.33)])
    g.cable(pts,'rawmetal',.034)
    for z in [-.33,.33]:g.cyl(x,0,z,.073,.05,'aluminum',8)
@entry(T,'town_dual_bin_station','Public Waste and Recycling Station','Streetscape corner or park. Two distinct receptacles, one asset.')
def t_bins(g):
  concrete(g,0,.063,0,1.22,.126,.69)
  for i,(x,k) in enumerate([(-.28,'green'),(.28,'blue')]):
    g.box((x,.58,0),(.48,.91,.52),k,.038)
    g.box((x,1.078,0),(.52,.092,.57),'dark',.036)
    g.box((x,1.141,0),(.31,.04,.242),'rawmetal',.025)
    g.box((x,1.169,0),(.22 if i else .17,.02,.116),'dark',.020)
    g.box((x,.774,.274),(.182,.143,.020),'cream',.014)
@entry(T,'town_bridge_lookout_bench','River Lookout Bench','Public park or Elm Reservoir lookout. Metal frame and timber slats.')
def t_bench(g):
  for x in [-.61,.61]:
    for z in [-.24,.24]:g.rod((x,.025,z),(x,.48,z*.75),.047,'metal')
    g.rod((x,.46,-.19),(x,1.0,-.30),.042,'rawmetal')
  for z in [-.20,-.07,.07,.2]:g.box((0,.49,z),(1.7,.055,.11),'acacia',.012)
  for y,z in [(.72,-.24),(.84,-.27),(.95,-.29)]:
    g.box((0,y,z),(1.70,.09,.056),'wood',.009)
@entry(T,'town_tavern_sandwich_board','Shop Walk-In Sandwich Board','On sidewalk outside small shops; use signage to direct players.')
def t_board(g):
  for x in [-.31,.31]:
    for z in [-.22,.22]:g.rod((x,.027,z),(x,1.13,z*.19),.037,'wood')
  g.box((0,.65,.128),(.65,.84,.079),'wood',.023)
  g.panel(0,.68,.177,.55,.68,'shop','wood')
  for x in [-.29,.29]:g.rod((x,.43,-.15),(x,.43,.15),.019,'rawmetal')
@entry(T,'town_back_alley_service_meter','Back-Alley Wall Service Meter','Opaque building utility prop; place against existing exterior wall.')
def t_meter(g):
  g.box((0,1.28,-.041),(.75,1.17,.092),'concrete',.021)
  g.box((-.18,1.17,.083),(.31,.80,.16),'metal',.034)
  g.box((.19,1.32,.078),(.27,.48,.15),'ruststeel',.023)
  g.tube((.19,1.37,.156),(.19,1.37,.212),.105,'aluminum',16,inner=.072)
  g.tube((.19,1.37,.18),(.19,1.37,.197),.070,'glass',16)
  g.cable([(-.19,.78,.051),(-.19,.28,.051),(-.19,.05,.051)],'rawmetal',.032)
  g.cable([(.19,1.08,.05),(.19,.83,.05),(.06,.83,.05),(.06,.02,.05)],'rubber',.029)
@entry(T,'town_fire_hydrant_set','Fire Hydrant & Curb Marker','Street corner or loading yard. One visual unit.')
def t_hydrant(g):
  g.cyl(-.27,0,0,.196,.069,'rawmetal',12)
  g.cyl(-.27,.06,0,.147,.54,'red',16)
  g.cyl(-.27,.57,0,.176,.098,'red',16,.084)
  g.cyl(-.27,.668,0,.053,.07,'dark',8)
  for x in [-.47,-.08]:g.tube((-.27,.38,0),(x,.38,0),.094,'red',12)
  g.tube((-.27,.41,0),(-.27,.41,.18),.112,'red',12)
  g.tube((-.27,.41,.17),(-.27,.41,.219),.086,'rawmetal',8)
  g.box((.37,.57,-.04),(.068,1.14,.068),'rawmetal',.012)
  g.panel(.37,.96,.011,.38,.42,'hydrant','red')
@entry(T,'town_cafe_planter','Corner Café Trough Planter','Street frontage with low-poly foliage and durable concrete lip.')
def t_planter(g):
  concrete(g,0,.235,0,1.52,.47,.60)
  for x in [-.664,.664]:concrete(g,x,.473,0,.12,.125,.65)
  for z in [-.277,.277]:concrete(g,0,.471,z,1.47,.125,.094)
  g.box((0,.453,0),(1.31,.06,.458),'soil',.009)
  for x in [-.47,-.21,.04,.27,.51]:
    for j in range(7):
      a=j*math.tau/7
      for fac in [1,-1]:
        g.tri([(x,.481,0),(x+.103*math.sin(a),.68+abs(x)*.07,.14*math.cos(a)),(x+.083*math.cos(a),.78,.09*math.sin(a))],['green','sage','teal'][j%3],None,(fac,.15,0))
@entry(T,'town_backdoor_awning','Backdoor Awning and Landing','Fits into an exterior brick wall; no door trigger.')
def t_awning(g):
  concrete(g,0,.121,0,1.49,.242,1.05)
  g.box((0,1.19,-.438),(1.18,2.19,.132),'ruststeel',.028)
  g.box((0,1.24,-.36),(.93,1.89,.08),'blue',.025)
  g.box((.31,1.10,-.301),(.126,.06,.029),'rawmetal',.008)
  for x in [-.69,.69]:g.rod((x,1.85,-.40),(x,2.29,.346),.032,'metal')
  for j in range(4):
    g.box((0,2.36-j*.018,-.29+j*.217),(1.47,.065,.23),'siding' if j%2 else 'blue',.009)
@entry(T,'town_pop_up_race_sign','NFR Street Meet Notice','Optional underground event scenery. It is not a race trigger.')
def t_race(g):
  concrete(g,0,.083,0,.77,.164,.56)
  feet(g,[-.29,.29],[0],1.32,'metal',.074)
  g.panel(0,1.03,.068,.82,.61,'nfr','dark')
  strip(g,0,.61,.104,.61,'teal')
  for x in [-.30,.30]:g.cyl(x,1.34,0,.038,.068,'amber',9)

if __name__=='__main__':
  assert len({id_ for _,id_,_,_,_ in REG})==len(REG)
  maps=atlas(); results=[]
  for zone,id_,name,note,recipe in REG:
    g=Geo();recipe(g); results.append(glb(g,id_,name,zone,note,maps))
  out={'title':'Neon Foundry Racing – Story Locations Library','revision':'v1','authoring':'Original procedural geometry and textures for NFR. No third-party models or textures.','unit':'meters','up':'+Y','front':'+Z','authoring_pivot':'center XZ; minimum Y = 0','asset_count':len(results),'assets':results}
  (OUT/'catalog.json').write_text(json.dumps(out,indent=2,ensure_ascii=False)+'\n')
  with (OUT/'catalog.csv').open('w',newline='') as f:
    w=csv.DictWriter(f,fieldnames=list(results[0]));w.writeheader();w.writerows(results)
  print('Built',len(results),'distinct assets, total triangles',sum(x['triangles'] for x in results),dict(Counter(x['zone'] for x in results)))
