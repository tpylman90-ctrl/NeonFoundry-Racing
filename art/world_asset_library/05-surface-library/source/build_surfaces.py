"""Deterministic, periodic PBR study for Neon Foundry's existing modular world."""
import os,math,json,hashlib,struct
from pathlib import Path
from dataclasses import dataclass
from PIL import Image
import numpy as np

OUT=Path(os.environ.get('NFR_SURFACES_OUT','pack'))
ROOT='res://art/world_asset_library/05-surface-library'
N=1024
I=np.arange(N,dtype=np.float32)
U,V=np.meshgrid(I/N,I/N)
TAU=math.tau

@dataclass
class Surface:
 key:str; name:str; group:str; recipe:str; tone:tuple
 meters:tuple; rough:float; grain:float; wear:float
 note:str; opt_hi:bool=False
S=[
Surface('asphalt_fine','Fine rolled asphalt','01_roads','asphalt',(73,76,77),(3,3),.89,.48,.13,'Clean primary lanes and races; use paint as a separate decal.',True),
Surface('asphalt_aged','Aged city asphalt','01_roads','asphalt',(88,89,85),(4,4),.92,.72,.48,'Warm weathered arterial or neighborhood street.',True),
Surface('asphalt_utility_patch','Utility trench patches','01_roads','repair',(81,83,82),(5,5),.91,.72,.60,'Use as infrequent variation on old city asphalt.'),
Surface('asphalt_sealed_joins','Sealed asphalt joints','01_roads','seam',(88,87,81),(6,6),.93,.61,.50,'Country paved loop or industrial service drive.'),
Surface('rural_chipseal','Rural chipseal','01_roads','chip',(108,104,92),(3.5,3.5),.91,.91,.40,'Grayer country road and slip lane; coarser aggregate than asphalt.'),
Surface('asphalt_damp','Damp asphalt','01_roads','damp',(61,66,69),(4,4),.62,.43,.35,'Controlled damp look; no reflections or dynamic lights required.'),
Surface('pea_gravel_lane','Pea gravel lane','02_terrain','gravel',(130,117,96),(3,3),.95,.81,.45,'Driveways, parking aprons and maintenance tracks.',True),
Surface('caliche_packed','Packed caliche','02_terrain','dirt',(167,144,112),(4.5,4.5),.94,.59,.35,'Pale west-side dirt roads and field margins.'),
Surface('prairie_red_dirt','Prairie red dirt','02_terrain','dirt',(149,103,75),(4.5,4.5),.94,.76,.53,'Worn red-soil turnout or open farm ground.'),
Surface('river_silt','Riverbank silt','02_terrain','silt',(102,86,66),(4,4),.87,.53,.62,'Between waterline and reedy plants; not used on water.'),
Surface('lawn_short','Short dry lawn','02_terrain','lawn',(105,117,72),(4,4),.94,.71,.51,'Front yards, median banks, and clipped park verge.',True),
Surface('river_pebble_shore','Pebble shore','02_terrain','gravel',(112,112,97),(2.5,2.5),.96,1,.53,'Use sparse at water approach, retaining larger rocks as meshes.'),
Surface('sidewalk_broom','Broomed sidewalk slabs','03_concrete','slabs',(156,153,140),(3.2,3.2),.91,.52,.24,'2 x 2 slab pattern: 1.6 m joints.',True),
Surface('concrete_iron_trowel','Troweled garage concrete','03_concrete','cast',(137,136,126),(4,4),.83,.39,.45,'Starter workshop floors, shot-blast scuffs are baked in.'),
Surface('concrete_precast','Precast curb and barriers','03_concrete','cast',(160,157,145),(3,3),.94,.45,.27,'Use on existing curb profiles and median barriers.'),
Surface('concrete_formwork','Cast dock wall','03_concrete','form',(154,148,133),(4,3),.90,.54,.48,'Freight quay, wall panels with form marks and tie holes.',True),
Surface('concrete_salt_stained','Salt-stained quay concrete','03_concrete','salt',(152,148,134),(4,4),.88,.60,.60,'Waterfront terraces, retaining walls and stairs.'),
Surface('paving_terracotta','Terracotta plaza pavers','03_concrete','pavers',(142,100,79),(2.4,2.4),.90,.59,.33,'Small civic plaza or storefront apron; staggered joints.'),
Surface('brick_red_common','Red common brick','04_facades','brick',(145,81,60),(2.04,1.44),.90,.52,.39,'Trinity upper stories and traditional commercial streets.',True),
Surface('brick_smoked_industrial','Smoked industrial brick','04_facades','brick',(101,73,64),(2.04,1.44),.93,.64,.65,'Stockyard buildings and older interior workshop walls.'),
Surface('brick_painted_cream','Painted cream brick','04_facades','paintbrick',(190,177,153),(2.04,1.44),.88,.44,.48,'Low sun-washed shopfronts, darker grout behind paint flakes.'),
Surface('limestone_cut_block','Cut limestone block','04_facades','block',(167,159,137),(3.2,2.4),.94,.49,.38,'Civic walls and light stone storefront trim.'),
Surface('stucco_warm_lime','Warm lime stucco','04_facades','stucco',(189,166,133),(3,3),.91,.56,.40,'Motels and modest sunlit town exteriors.'),
Surface('stucco_tideglass_mint','Tideglass mint plaster','04_facades','stucco',(133,164,153),(3,3),.89,.43,.28,'Art Deco upper walls. Apply no additional baked sun or shadow.'),
Surface('siding_warm_clapboard','Painted clapboard','05_roofs_siding','siding',(164,152,123),(3.0,1.92),.92,.51,.43,'Trailer park skirt panels and older porch buildings.'),
Surface('roof_tar_grain','Grained tar roof','05_roofs_siding','tar',(70,71,64),(5,5),.96,.72,.44,'Flat city roof corners and high distant silhouettes.'),
Surface('roof_oxide_tile','Oxide terracotta roof','05_roofs_siding','tile',(133,84,65),(3.2,2.4),.93,.58,.48,'Porches and civic gables. Align rows across ridge.'),
Surface('roof_base_zinc','Standing seam zinc','05_roofs_siding','standing',(139,152,151),(2.4,4.0),.62,.47,.34,'Industrial metal roofing. Run ribs parallel to fall.'),
Surface('siding_weathered_zinc','Corrugated weathered zinc','05_roofs_siding','corrugate',(141,147,140),(1.8,3.2),.71,.60,.57,'Sheds, warehouse shells and rural siding.'),
Surface('roof_faded_roll','Faded rolled roofing','05_roofs_siding','rolled',(99,100,88),(4,4),.96,.59,.51,'Modest sheds, bus shelters and weathered overhangs.'),
Surface('steel_teal_enamel','Weathered teal enamel','06_workshop','enamel',(62,105,104),(2.4,2.4),.63,.51,.52,'Toolboxes, doors, salvage carts and shop equipment.',True),
Surface('steel_burgundy_enamel','Burgundy shop enamel','06_workshop','enamel',(114,62,55),(2.4,2.4),.69,.62,.56,'Starter garage fixtures, railings and industrial trim.'),
Surface('steel_brushed_oily','Brushed workshop steel','06_workshop','brush',(141,143,135),(2.4,2.4),.46,.37,.42,'Exposed worktops and lift components; opaque finish.'),
Surface('steel_oxidized','Oxidized salvage steel','06_workshop','oxide',(101,89,74),(2.6,2.6),.81,.78,.64,'Secondary rusty salvage pieces and freight yard braces.'),
Surface('rubber_workshop_tiles','Textured rubber mat','06_workshop','rubber',(58,61,57),(1.6,1.6),.87,.54,.41,'Workshop staging or caution zones with little square tiles.'),
Surface('steel_checker_safety','Safety-marked steel','06_workshop','safety',(188,128,60),(2.0,2.0),.73,.51,.45,'Painted hazard plates and clearance markers. Not road lane paint.'),
]
def clamp(a):return np.clip(a,0,1)
def smooth(lo,hi,a):
 t=clamp((a-lo)/(hi-lo));return t*t*(3-2*t)
def lerp(a,b,t):return a+(b-a)*t
def periodic_noise(rng,nx,ny=None,u=U,v=V):
 if ny is None:ny=nx
 lattice=rng.random((ny,nx),dtype=np.float32)
 fx=u*nx;fy=v*ny
 x=np.floor(fx).astype(np.int32);y=np.floor(fy).astype(np.int32)
 tx=(fx-x).astype(np.float32);ty=(fy-y).astype(np.float32)
 tx=tx*tx*(3-2*tx);ty=ty*ty*(3-2*ty)
 a=lattice[y%ny,x%nx];b=lattice[y%ny,(x+1)%nx];c=lattice[(y+1)%ny,x%nx];d=lattice[(y+1)%ny,(x+1)%nx]
 return lerp(lerp(a,b,tx),lerp(c,d,tx),ty)-.5
def fr(rng,freq):
 return sum(amp*periodic_noise(rng, f*freq) for amp,f in [(1,1),(.55,2),(.27,4),(.18,8)])
def distance_mod(a):
 return np.abs((a+.5)%1-.5)
def rectangle(cx,cy,rx,ry,warp):
 x=distance_mod(U-cx);y=distance_mod(V-cy)
 return (1-smooth(rx-.007,rx+.006,x+warp*.011))*(1-smooth(ry-.007,ry+.006,y+warp*.010))
def pebbles(rng,cells=43,flatness=.80):
 # Periodic, irregular footprints from jittered cells. Their gradients wrap.
 dy=V*cells;dx=U*cells
 i=np.floor(dx).astype(np.int32);j=np.floor(dy).astype(np.int32)
 jx=rng.uniform(-.32,.32,(cells,cells)).astype(np.float32)
 jy=rng.uniform(-.32,.32,(cells,cells)).astype(np.float32)
 s=rng.uniform(.28,.66,(cells,cells)).astype(np.float32)
 colors=rng.uniform(-1,1,(cells,cells)).astype(np.float32)
 xx=dx-i-.5;yy=dy-j-.5
 D=np.full_like(U,10); C=np.zeros_like(U)
 for a,b in [(0,0),(-1,0),(1,0),(0,-1),(0,1),(-1,-1),(1,1),(1,-1),(-1,1)]:
  ia=(i+a)%cells;jb=(j+b)%cells
  x=xx-a-jx[jb,ia];y=yy-b-jy[jb,ia]
  d=(x*x+(y*flatness)**2)/s[jb,ia]**2
  C=np.where(d<D,colors[jb,ia],C);D=np.minimum(D,d)
 return (1-smooth(.15,1.,D)),C,D
def grid_block(nx,ny,mortar,warp,stagger=True):
 yy=V*ny+warp*.041
 courses=np.floor(yy).astype(np.int32)
 y=distance_mod(yy)
 xx=U*nx+(courses%2)*(.5 if stagger else 0)+warp*.037
 ix=np.floor(xx).astype(np.int32)
 x=distance_mod(xx)
 joint=1-smooth(mortar*.67,mortar*1.36,np.minimum(x,y))
 return joint,ix%nx,courses%ny
def cracks(a,b,seed,axis='x',w=.006):
 knee=(V if axis=='x' else U)+math.sin(seed)*.31+np.sin((U if axis=='x' else V)*TAU*2+seed)*.071+a*.16+b*.059
 taper=smooth(-.17,.15,b+.13*np.cos(U*TAU+seed))
 return (1-smooth(.003,w,distance_mod(knee)))*taper
def rgb(v):return np.asarray(v,np.float32)/255
def map_color(bright,tone,tint):
 out=rgb(tone)[None,None,:]*bright[:,:,None]+tint
 return clamp(out)

def material(spec,k):
 rng=np.random.default_rng(14041+k*7703)
 macro=fr(rng,3)
 mid=periodic_noise(rng,23)
 detail=periodic_noise(rng,84)
 micro=periodic_noise(rng,233)
 specular=periodic_noise(rng,15)
 pin=periodic_noise(rng,174)
 g=spec.grain;w=spec.wear;r=spec.recipe
 bright=1.+macro*.20*w+mid*.09+detail*.09*g+micro*.057*g
 h=.23*mid+.24*detail*g+.10*micro*g
 ao=np.full_like(U,.96);rough=clamp(spec.rough+specular*.055+detail*.034*g)
 metal=np.zeros_like(U)
 tint=np.zeros((N,N,3),np.float32)
 def tint_by(value,col):
  return value[:,:,None]*rgb(col)[None,None,:]
 if r in ('asphalt','repair','seam','damp','chip','dirt','silt','lawn','gravel','tar'):
  b,bc,_=pebbles(rng,73 if r in ('asphalt','seam','repair','damp','tar') else (44 if r in ('gravel','chip') else 93),.75 if r in ('gravel','chip') else .86)
  strength=g*(.28 if r in ('gravel','chip') else .12)
  bright+=b*(bc*strength+strength*.45)
  h+=b*g*(.48 if r in ('gravel','chip') else .16)
  if r in ('gravel','chip'):
   tint+=tint_by(b*bc*.035,(212,172,118))
   ao-=b*.08
  if r=='asphalt' and w>.3:
   sh=smooth(.12,.40,macro+.51*mid)
   bright+=sh*.065
  if r=='repair':
   r1=rectangle(.23,.44,.12,.28,macro)
   r2=rectangle(.79,.84,.18,.085,macro*.81)
   patched=np.maximum(r1,r2)
   joint=smooth(.13,.30,patched)*(1-smooth(.73,.96,patched))
   bright=bright*(1-.27*patched-.19*joint)
   h+=patched*.075
   rough-=patched*.053
  if r=='seam':
   sh=cracks(macro,mid,k,'x',.010)
   sh2=cracks(macro,mid,k+3,'z',.014)*smooth(.04,.36,np.sin(V*TAU)*.38+mid*.4)
   seam=np.maximum(sh,sh2)
   bright*=1-.52*seam
   h-=seam*.17
   ao-=seam*.12
  if r=='damp':
   wet=smooth(-.14,.37,macro)*.63
   bright*=1-wet*.27
   rough-=wet*.14
   h*=1.-wet*.4
  if r in ('dirt','silt'):
   rut=(np.cos(U*TAU*3+np.sin(V*TAU)*.61+macro*1.8)*.5+.5)
   dry=smooth(.01,.59,macro+mid*.28)
   bright+=(rut-.4)*.08 + dry*.16
   h+=.115*(rut-.47)
   if r=='silt':
    ripple=np.sin(V*TAU*13+macro*3)
    h+=ripple*.13
    bright+=ripple*.065
    rough-=smooth(-.10,.36,macro)*.13
  if r=='lawn':
   blade=periodic_noise(rng,204,91)
   band=smooth(.35,.65,.5+.5*np.cos(V*TAU*4+.15*np.sin(U*TAU)))
   yellow=smooth(-.13,.39,macro+detail*.15)
   bright+=blade*.31+band*.096
   tint+=tint_by(yellow*.15,(213,177,81))
   h+=blade*.35
 if r in ('slabs','cast','form','salt','pavers','stucco','brick','paintbrick','block'):
  pock=smooth(.27,.45,pin)
  bright-=pock*(.16+g*.18)
  h-=pock*.33
  ao-=pock*.061
  if r in ('cast','salt','form','slabs'):
   lines=periodic_noise(rng,167,4)
   bright+=lines*.065
   h+=lines*.13
   blot=smooth(.09,.38,macro+.22*mid)
   bright-=blot*.13*w
   if r=='salt':
    tide=np.sin(V*TAU*2+macro*.88)
    film=smooth(.31,.94,tide+mid*.32)*smooth(-.24,.31,macro)
    tint+=tint_by(film*.12,(223,223,200))
    bright-=smooth(.41,.93,-tide)*.14
   if r in ('form','slabs'):
    nx=2;ny=2 if r=='slabs' else 1
    grout,ix,iy=grid_block(nx,ny,.009,macro*.12,False)
    bright*=1-grout*.39
    ao-=grout*.23;h-=grout*.28
   if r=='form':
    holes=np.zeros_like(U)
    for x in (.125,.375,.625,.875):
     for y in (.23,.73):
      rr=np.sqrt(distance_mod(U-x)**2+distance_mod(V-y)**2)
      holes=np.maximum(holes,1-smooth(.003,.010,rr))
    bright*=1-holes*.64;h-=holes*.53;ao-=holes*.31
  if r in ('pavers','brick','paintbrick','block'):
   nx,ny,width=(8,10,.041) if r=='pavers' else (9,18,.08) if r in ('brick','paintbrick') else (4,6,.037)
   grout,ix,iy=grid_block(nx,ny,width,macro*.14+mid*.05)
   table=rng.normal(0,.083 if r!='block' else .049,(ny,nx)).astype('float32')
   bright+=table[iy,ix]
   mortar_tones=(104,104,95) if r=='pavers' else (143,132,112) if r in ('brick','paintbrick') else (120,116,102)
   face=1.-grout
   corner=1-smooth(.01,.19,grout)
   bright*=face
   tint+=tint_by(grout*.83,mortar_tones)
   h=face*(h+.26+mid*.04)
   ao-=grout*.24
   rough=lerp(rough,.96,grout)
   if r=='paintbrick':
    plants=smooth(.28,.46,detail+.18*macro)*face
    bright-=plants*.23
    tint+=tint_by(plants*.107,(167,102,72))
  if r=='stucco':
   scatter=periodic_noise(rng,129,173)
   h+=scatter*.34;bright+=scatter*.092
   bright+=smooth(.12,.4,macro)*.054
 if r in ('siding','standing','corrugate','tile','rolled'):
  if r=='siding':
   p=V*15+.43+macro*.037
   dark=1-smooth(.004,.041,distance_mod(p))
   phase=p%1;profile=phase**1.8*(1-smooth(.78,1.,phase))
   bright+=profile*.091-dark*.27;h+=profile*.24-dark*.24;ao-=dark*.16
   h+=periodic_noise(rng,17,141)*.16
  if r in ('standing','corrugate'):
   p=U*(8 if r=='standing' else 12)
   shape=smooth(.33,.49,distance_mod(p)) if r=='standing' else .5+.5*np.cos(p*TAU)
   h+=shape*.48;bright+=shape*.088
   filth=smooth(.20,.49,macro+.18*mid)
   tint+=tint_by(filth*.063,(171,110,66))
   bright-=filth*.19
   metal=clamp((.71 if r=='standing' else .58)-filth*.22)
   rough+=filth*.13
  if r=='tile':
   c=V*6+.46;shift=((np.floor(c)%2)*.5)
   rib=.5+.5*np.cos((U*8+shift)*TAU)
   lay=c%1;lip=(1-smooth(.026,.097,lay))*smooth(0,.035,lay)
   fade=smooth(.004,.115,lay)*(1-smooth(.875,.997,lay))
   h+=rib*.66*fade-lip*.32
   grout=(1-smooth(.035,.091,distance_mod(U*8+shift)))*fade
   bright*=1-(lip*.22+grout*.25);ao-=grout*.20+lip*.11
  if r=='rolled':
   overlap=1-smooth(.009,.068,distance_mod(U*4+.46+macro*.065))
   bright*=1-overlap*.21;h+=overlap*.22;ao-=overlap*.068
 if r in ('enamel','brush','oxide','rubber','safety'):
  grains=periodic_noise(rng,7,209)
  nick=periodic_noise(rng,14,181)
  scar=smooth(.28,.48,nick+macro*.08)
  if r in ('enamel','safety'):
   bright+=grains*.16
   dark=smooth(.24,.44,macro+.63*mid+.29*detail)
   rust=smooth(.39,.61,macro+.72*mid+.49*detail)
   tint+=tint_by(rust*.43,(144,82,51))
   bright*=1-.49*rust-.08*dark
   metal=scar*.78
   h-=scar*.19
   tint+=tint_by(scar*.13,(162,149,121))
   rough+=rust*.16
   if r=='safety':
    stripe=smooth(.43,.54,.5+.5*np.cos((U+V)*TAU*5+macro*.05))
    bright*=1-.73*stripe
    h+=stripe*.052
  if r=='brush':
   bright+=grains*.22-.16*smooth(.07,.45,macro)
   h+=grains*.24-scar*.12;metal=clamp(.81-.21*smooth(-.08,.38,macro))
   rough+=.21*smooth(-.17,.31,macro)
  if r=='oxide':
   patch=smooth(-.24,.50,macro+.4*detail)
   tint+=tint_by(patch*.31,(207,107,52))
   bright*=1-.27*patch
   metal=clamp(.56-.50*patch);rough+=patch*.13
   h+=patch*.24+scar*.18
  if r=='rubber':
   px=distance_mod(U*8);py=distance_mod(V*8)
   p=smooth(.30,.44,np.maximum(px,py))
   studs=1-smooth(.16,.36,np.sqrt(distance_mod(U*24+.5)**2+distance_mod(V*24+.5)**2))
   h+=.27*studs-.36*p
   bright+=.11*studs-.29*p
   ao-=p*.14
 color=map_color(bright,spec.tone,tint)
 # Heights are only used to derive tangent normals; they are not a runtime texture.
 # v grows down the raster, so the green channel follows +Y tangent convention.
 scale=2.1+spec.grain*1.5
 dx=(np.roll(h,-1,axis=1)-np.roll(h,1,axis=1))*scale
 dy=(np.roll(h,-1,axis=0)-np.roll(h,1,axis=0))*scale
 xyz=np.stack([-dx,dy,np.ones_like(dx)],axis=-1);xyz/=np.linalg.norm(xyz,axis=-1,keepdims=True)
 normal=xyz*.5+.5
 orm=np.stack([clamp(ao),clamp(rough),clamp(metal)],axis=-1)
 return color,normal,orm

def downsample(ar,px,normal=False):
 if px==1024:return ar
 m=1024//px
 out=ar.reshape(px,m,px,m,3).mean((1,3))
 if normal:
  out=out*2-1
  out/=np.maximum(1e-7,np.linalg.norm(out,axis=-1,keepdims=True))
  out=out*.5+.5
 return out
def to_rgb(x):return Image.fromarray(np.rint(clamp(x)*255).astype(np.uint8))
def wrap_jump(x):
 measured=max(float(np.mean(abs(x[:,0]-x[:,-1]))),float(np.mean(abs(x[0]-x[-1]))))
 interior=max(float(np.mean(abs(x[:,1:]-x[:,:-1]))),float(np.mean(abs(x[1:]-x[:-1]))))
 return measured,interior
def save_maps(folder,ar,px):
 folder.mkdir(parents=True,exist_ok=True)
 files={}
 for key,values in zip(('albedo','normal','orm'),ar):
  out=downsample(values,px,normal=key=='normal')
  gap,noise=wrap_jump(out)
  # Allow a single legitimate grout line to sit on the tile boundary; check
  # its gradual wrap slope rather than requiring identical endpoint pixels.
  assert gap<max(.030,noise*3.15),(folder,key,gap,noise)
  img=to_rgb(out)
  if key=='albedo':
   p=folder/'base_color.jpg';img.save(p,quality=91,optimize=True,subsampling=0)
  else:
   p=folder/(key+'.png')
   # Palette-quantized packed maps are decoded as RGB data, never as sRGB.
   img.quantize(colors=224,method=0,dither=Image.Dither.NONE).save(p,optimize=True)
  files[key]={'file':str(p.relative_to(OUT)),'bytes':p.stat().st_size,'sha256':hashlib.sha256(p.read_bytes()).hexdigest(),'mean_wrap_jump':round(gap,6)}
 return files

def tres(p,files,spec,detail=False):
 p.parent.mkdir(parents=True,exist_ok=True)
 def res(k):
  return f'[ext_resource type="Texture2D" path="{ROOT}/{files[k]["file"]}" id="{k}"]'
 txt=[f'[gd_resource type="ORMMaterial3D" load_steps={4 if detail else 3} format=3]',res('albedo'),res('orm')]
 if detail:txt.append(res('normal'))
 txt+=['[resource]',f'resource_name = "{spec.name}'+(' (detail)"' if detail else ' (budget)"'),
       'albedo_texture = ExtResource("albedo")','orm_texture = ExtResource("orm")','ao_enabled = true',
       'texture_filter = 3','texture_repeat = true']
 if detail:txt+=['normal_enabled = true',f'normal_scale = {round(.38+spec.grain*.25,2)}','normal_texture = ExtResource("normal")']
 p.write_text('\n\n'.join(txt)+'\n')
 return str(p.relative_to(OUT))

def build():
 assets=[]
 for i,s in enumerate(S):
  ar=material(s,i)
  maps=save_maps(OUT/'textures'/s.group/s.key,ar,512)
  mats={k:tres(OUT/'materials'/s.group/(s.key+'_'+k+'.tres'),maps,s,k=='detail') for k in ('budget','detail')}
  hi={}
  if s.opt_hi:
   a=save_maps(OUT/'hero_1024'/s.group/s.key,ar,1024)
   hi={'size_px':1024,'maps':a,'preset':tres(OUT/'hero_1024'/s.group/(s.key+'_hero.tres'),a,s,True)}
  r={'id':s.key,'name':s.name,'group':s.group,'tile_m':s.meters,'primary_px':512,'placement':s.note,'maps':maps,'presets':mats}
  if hi:r['optional_hero']=hi
  assets.append(r)
  print('BUILT',s.key,flush=True)
 (OUT/'catalog.json').write_text(json.dumps({'title':'Neon Foundry Surface Library | Batch 05','count':len(assets),'color_space':{'albedo':'sRGB','normal':'linear tangent space +Y','orm':'linear, R occlusion G roughness B metallic'},'materials':assets},indent=2)+'\n')
 print('SURFACES_PASS',len(assets),sum('optional_hero' in a for a in assets))

if __name__=='__main__':build()
