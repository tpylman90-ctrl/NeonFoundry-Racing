import json, os
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageOps
P=Path(os.environ['NFR_OUTPUT']); V=P/'previews'; D=P/'thumbs'; D.mkdir(exist_ok=True)
data=json.loads((P/'catalog.json').read_text())
S=[('01_hollow_creek','Hollow Creek Trailer Park','Home lots, communal corners, and weathered repairs.'),('02_county_and_river','County Roads & River','Mark crossings, manage washouts, and make road edges readable.'),('03_salvage_garage','Starter Salvage Garage','Tools and recovery props for rebuilding the starter craft.'),('04_forge_proving','FORGE Factory & Proving Grounds','Fabrication, inspection, storage, and the prototype recovery yard.'),('05_town_and_service','Town & Public Services','Sidewalk detail for businesses, parks, transit, and utilities.')]
def font(s,bold=False):
 return ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans'+('-Bold' if bold else '')+'.ttf',s)
ink='#eae4d4'; gold='#e3ab64'; dark='#1c2629'; muted='#b8c5c0'
cover=Image.new('RGB',(1720,1020),'#182124'); d=ImageDraw.Draw(cover)
d.text((64,60),'NEON FOUNDRY RACING',font=font(26,True),fill=gold)
d.text((60,104),'Story Locations Library',font=font(77,True),fill=ink)
d.text((64,205),'71 original game props  /  5 location sets   /   Art catalog 01',font=font(28),fill=muted)
for j,(a,t,s) in enumerate([
 ('hollow_creek_arrival','01   HOLLOW CREEK','An inexpensive place to begin.'),
 ('salvage_garage_repair','02   SALVAGE GARAGE','Where an unlikely craft gets a second life.'),
 ('forge_recovery_yard','03   FORGE GROUNDS','Where the prototype was left behind.')
]):
  x=58+j*544
  im=Image.open(V/f'scene_{a}_wide.png').convert('RGBA');im.thumbnail((521,403),Image.Resampling.LANCZOS)
  d.rounded_rectangle((x,312,x+522,829),radius=14,fill='#2b3839',outline='#49514a',width=2)
  wash=Image.new('RGBA',im.size,'#374343');wash.alpha_composite(im)
  cover.paste(wash.convert('RGB'),(x+(522-im.width)//2,330))
  d.text((x+23,708),t,font=font(25,True),fill=gold)
  d.text((x+23,761),s,font=font(17),fill=ink)
d.line((64,890,1656,890),fill='#74817a',width=1)
d.text((64,926),'Standalone Godot GLBs  •  Blender Asset Browser  •  Layout examples',font=font(23),fill=muted)
cover.save(P/'NFR-Story-Locations-Preview.jpg',quality=91,optimize=True)
pages=[cover]
for index,(zone,title,subtitle) in enumerate(S,1):
 raw=Image.open(V/f'{zone}_raw.png').convert('RGB'); w,h=raw.size
 canvas=Image.new('RGB',(w+52,h+220),dark); canvas.paste(raw,(26,164)); draw=ImageDraw.Draw(canvas)
 draw.text((47,30),f'NEON FOUNDRY  /  STORY LOCATIONS  /  {index:02}',fill=gold,font=font(19,True))
 draw.text((45,56),title,fill=ink,font=font(48,True))
 draw.text((48,120),subtitle,fill=muted,font=font(22))
 labels=json.loads((V/f'{zone}_labels.json').read_text())
 for a in labels:
  x=w*a['uv'][0]; y=h*(1-a['uv'][1]); cx=x+26; cy=y+164-4
  draw.rounded_rectangle((cx-181,cy-9,cx+181,cy+40),radius=9,fill='#202a2d')
  f=font(19,True); sz=19
  while draw.textlength(a['name'],font=f)>344:sz-=1;f=font(sz,True)
  draw.text((cx,cy+8),a['name'],fill=ink,font=f,anchor='mm')
  draw.text((cx,cy+29),f"{a['triangles']:,} tris",fill=muted,font=font(14),anchor='mm')
  crop=raw.crop((int(x-155),max(0,int(y-308)),int(x+155),int(y-10)))
  crop.thumbnail((180,180),Image.Resampling.LANCZOS)
  card=Image.new('RGB',(192,192),'#95948d')
  card.paste(crop,((192-crop.width)//2,(192-crop.height)//2))
  card.save(D/(a['id']+'.png'),optimize=True)
 draw.text((46,h+180),f'{len(labels)} MODELS • Embedded PBR • Individual scale and placement notes are in the manifest.',fill=muted,font=font(17))
 canvas.save(V/f'{zone}.jpg',quality=88,optimize=True)
 pages.append(canvas)
pages[0].save(P/'Neon-Foundry-Story-Locations-Catalog.pdf',save_all=True,append_images=pages[1:],resolution=141.0,quality=90)
print('CATALOG_PAGES',len(pages),'THUMBNAILS',len(list(D.glob('*.png'))))
