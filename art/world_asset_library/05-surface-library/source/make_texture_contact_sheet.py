import json,os,math
from pathlib import Path
from PIL import Image,ImageFont,ImageDraw
import numpy as np
P=Path(os.environ['NFR_SURFACES_OUT']);d=json.loads((P/'catalog.json').read_text())
G=['ROADS','TERRAIN & VERGES','CONCRETE & PAVERS','FACADES','ROOFS & SIDING','WORKSHOP']
def f(s,b=False):return ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans'+('-Bold' if b else '')+'.ttf',s)
title='#efe9dc';muted='#adc0c0';gold='#e5ad76';back='#18252a'
canvas=Image.new('RGB',(1880,1708),back);D=ImageDraw.Draw(canvas)
D.text((48,34),'NEON FOUNDRY RACING   /   WORLD ASSET LIBRARY 05',font=f(24,True),fill=gold)
D.text((43,71),'Surface Library',font=f(62,True),fill=title)
D.text((46,150),'36 tileable materials    •    512 px default    •    shared Godot presets',font=f(23),fill=muted)
tile=276
for z,g in enumerate(G):
 y=220+z*240
 D.text((48,y-8),g,font=f(21,True),fill=gold)
 for x,a in enumerate(d['materials'][z*6:z*6+6]):
  x0=48+x*301; y0=y+31
  paths={k:P/s['file'] for k,s in a['maps'].items()}
  color=np.asarray(Image.open(paths['albedo']).convert('RGB')).astype('float32')/255
  n=np.asarray(Image.open(paths['normal']).convert('RGB')).astype('float32')/127.5-1
  o=np.asarray(Image.open(paths['orm']).convert('RGB')).astype('float32')/255
  light=np.asarray([-.47,.56,.68]);light/=np.linalg.norm(light)
  dot=np.sum(n*light[None,None,:],axis=-1)
  view=dot.clip(0,1)
  shade=(.82+view*.36)*(.87+.13*o[:,:,0])
  lit=np.clip(color*shade[:,:,None],0,1)
  im=Image.fromarray((lit*255).astype('uint8')).resize((tile,154),Image.Resampling.LANCZOS)
  D.rounded_rectangle((x0-2,y0-2,x0+tile+1,y0+198),radius=7,fill='#27363d')
  canvas.paste(im,(x0,y0))
  s=21
  while D.textlength(a['name'],font=f(s,True))>tile-12:s-=1
  D.text((x0+8,y0+158),a['name'],font=f(s,True),fill=title)
  D.text((x0+8,y0+182),f'{a["tile_m"][0]} × {a["tile_m"][1]} m repeat',font=f(13),fill=muted)
D.text((46,1666),'SHADED TEXTURE SWATCHES   /   ORIGINAL ART   /   NOT AN ANDROID SCREENSHOT',font=f(18,True),fill=muted)
(P/'previews').mkdir(exist_ok=True)
canvas.save(P/'previews'/'NFR-Surfaces-Preview.jpg',quality=89,optimize=True)
# Also show enough texels to judge actual albedo and grit without scaled contact sheet.
# Six surfaces over a 2x3 section: one repeat each, no mesh art hidden underneath.
focus=['asphalt_aged','sidewalk_broom','brick_red_common','roof_base_zinc','steel_teal_enamel','pea_gravel_lane']
q=Image.new('RGB',(1600,1240),back);draw=ImageDraw.Draw(q)
draw.text((44,28),'NEON FOUNDRY  /  SURFACES AT CLOSE RANGE',font=f(24,True),fill=gold)
rows={a['id']:a for a in d['materials']}
for j,key in enumerate(focus):
 x=40+(j%3)*515;y=100+(j//3)*555
 row=rows[key]; im=Image.open(P/row['maps']['albedo']['file']).convert('RGB').resize((490,490),Image.Resampling.LANCZOS)
 q.paste(im,(x,y));draw.text((x,y+500),row['name'],font=f(25,True),fill=title)
q.save(P/'previews'/'NFR-Surfaces-Close.jpg',quality=88,optimize=True)
