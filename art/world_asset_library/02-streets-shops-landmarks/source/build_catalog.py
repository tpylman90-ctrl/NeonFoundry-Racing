import json, os
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageOps
P=Path(os.environ['NFR_OUTPUT']); V=P/'previews'; D=P/'thumbs'; D.mkdir(exist_ok=True)
data=json.loads((P/'catalog.json').read_text())
S=[
 ('01_prairie_colonies','Prairie Colonies','Timber porches, low roadside signs and service buildings.'),
 ('02_trinity_and_north_belt','Trinity & North Belt','Main-street brick, neighborhood services, and civic architecture.'),
 ('03_stockyard_freight','Stockyard Freight','Sawtooth roofs, loading bays, bulk silos and yard fixtures.'),
 ('04_elm_reservoir','Elm Reservoir','Low shore profiles, stilt decks, cabins and shore details.'),
 ('05_facades_and_side_streets','Facades & Side Streets','Four distinct shop fronts, façade inserts, and alley pieces.')]
def font(s,bold=False):
 return ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans'+('-Bold' if bold else '')+'.ttf',s)
ink='#eae4d4'; gold='#e3ab64'; dark='#1c2629'; muted='#b8c5c0'
cover=Image.new('RGB',(1720,1020),'#182124'); d=ImageDraw.Draw(cover)
d.text((64,60),'NEON FOUNDRY RACING',font=font(26,True),fill=gold)
d.text((60,104),'Streets, Shops & Landmarks',font=font(77,True),fill=ink)
d.text((64,205),'58 original designs  /  5 location sets   /   Art catalog 02',font=font(28),fill=muted)
for j,(a,t,s) in enumerate([
 ('prairie_main_street','01   PRAIRIE MAIN STREET','Familiar town landmarks and low rooflines.'),
 ('trinity_evening_walk','02   TRINITY CENTER','Small businesses with distinct shop fronts.'),
 ('elm_shore_landing','03   ELM SHORE LANDING','Waterfront buildings and walk-up decks.')
]):
  x=58+j*544
  im=Image.open(V/f'scene_{a}.png').convert('RGBA');im.thumbnail((521,403),Image.Resampling.LANCZOS)
  d.rounded_rectangle((x,312,x+522,829),radius=14,fill='#2b3839',outline='#49514a',width=2)
  wash=Image.new('RGBA',im.size,'#374343');wash.alpha_composite(im)
  cover.paste(wash.convert('RGB'),(x+(522-im.width)//2,330))
  d.text((x+23,708),t,font=font(25,True),fill=gold)
  d.text((x+23,761),s,font=font(17),fill=ink)
d.line((64,890,1656,890),fill='#74817a',width=1)
d.text((64,926),'Standalone Godot GLBs  •  Blender Asset Browser  •  Layout examples',font=font(23),fill=muted)
cover.save(P/'NFR-Streets-Shops-Landmarks-Preview.jpg',quality=91,optimize=True)
pages=[cover]
for index,(zone,title,subtitle) in enumerate(S,1):
 raw=Image.open(V/f'{zone}_raw.png').convert('RGB'); w,h=raw.size
 canvas=Image.new('RGB',(w+52,h+220),dark); canvas.paste(raw,(26,164)); draw=ImageDraw.Draw(canvas)
 draw.text((47,30),f'NEON FOUNDRY  /  STREETS, SHOPS & LANDMARKS  /  {index:02}',fill=gold,font=font(19,True))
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
pages[0].save(P/'Neon-Foundry-Streets-Shops-Landmarks-Catalog.pdf',save_all=True,append_images=pages[1:],resolution=141.0,quality=90)
print('CATALOG_PAGES',len(pages),'THUMBNAILS',len(list(D.glob('*.png'))))
