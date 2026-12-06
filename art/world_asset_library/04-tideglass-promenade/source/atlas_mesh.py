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
    if k=='plaster_shell' or k.startswith('pastel_'):detail*=.34
    if k=='safety':
      stripe=(np.mod(xx+yy,31)<12)
      detail-=stripe*.64
    if k in ['rust','ruststeel']:
      detail+=np.sin(xx*.12)*np.cos(yy*.04)*.085 + micro*.03
    if k in ['brick','darkbrick','pale_brick','stone','paver']:
      course=np.floor_divide(yy,16 if k!='stone' else 32)
      b=32 if k!='stone' else 64
      height=16 if k!='stone' else 32
      offset=np.where((course%2)==0,0,b//2)
      mortar=(yy%height<2)|((xx+offset)%b<2)
      tint=rng.uniform(-.11,.12,(12,8))
      each=tint[course,np.floor_divide((xx+offset)%128,b)]
      detail+=each
      if k=='stone':detail+=.06*np.sin(yy*.16+coarse*5)
      detail[mortar]=-.44
    if k in ['clapboard','roof_tile']:
      period=16 if k=='clapboard' else 19
      detail+=.038*(yy%period)-.11
      detail[yy%period<2]-=.33
    tile=np.clip(np.asarray(rgb)[None,None,:]*(1+detail[...,None]),0,255).astype('uint8'); tile=Image.fromarray(tile)
    dr=ImageDraw.Draw(tile)
    if k not in ['glass','reflect','teal','amber']:
      for _ in range(9 if k=='plaster_shell' or k.startswith('pastel_') else 24):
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


