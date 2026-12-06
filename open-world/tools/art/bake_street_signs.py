"""Original fictional brands and municipal graphics for Neon Foundry Racing."""
from PIL import Image, ImageFont, ImageDraw
import random
from pathlib import Path
R=[
("PRESS & PINE","COFFEE  /  BAKESHOP","#36463f","#eece91",0),
("RIVET SUPPLY","TOOLS  •  HARDWARE","#704a39","#f9d7a5",1),
("REFRACTORY","THREADS & WORKWEAR","#354655","#e0e5df",2),
("SUNWARD","PROVISIONS  /  08—21","#8e6238","#fff0c0",3),
("WILD JUNIPER","FLOWERS & GARDEN","#3c604d","#e9e4b0",4),
("MERIDIAN BOOKS","READ  /  TRADE  /  REPAIR","#665751","#ffcead",5),
("MOSS & MALT","BAKERY  •  TEA","#747041","#ffecad",0),
("NORTH ARBOR","CYCLE WORKS","#3f6573","#f9efcd",3),
("RELAY AUDIO","ARCHIVE & REPAIR","#4e4067","#e2cffa",2),
("SPOOL STUDIO","PRINTS  /  DESIGN","#815f36","#fff2c7",1),
("CIRCUIT DINER","FOOD UNTIL LATE","#7f3e49","#ffd897",0),
("OPTIC HOUSE","GLASS  /  LIGHT","#334e5d","#c6e4e5",5),
("QUAY CANTEEN","TAKE OUT  /  DOCK 9","#665241","#f8dcb2",0),
("TIDE & TIN","MARINE SUPPLIES","#326362","#e4ebe0",4),
("BASIN MARKET","FRESH  •  LOCAL","#40545c","#e6ddb0",2),
("BREAKWATER","REPAIR SUPPLIES","#565c3a","#ececa6",3),
("SUMMIT GOODS","OUTDOOR SUPPLY","#354951","#dae8cf",4),
("CROWN NEWS","PRINT  /  POST","#604f65","#eedce3",1),
("CLOUDLINE","CAFE  &  DELI","#74775b","#f6e3b9",0),
("FAR SIGNAL","PHOTO LAB","#574d3e","#f6e5b7",5),
("FORGE SERVICE","DELIVERIES  •  BAY 04","#744634","#f5e39a",6),
("QUAY FREIGHT","CHECK IN  •  BAY 02","#435968","#efd18f",6),
("LOADING ONLY","KEEP THIS AREA CLEAR","#826238","#fff0b3",6),
("MERIDIAN COURT","PUBLIC GARDENS  /  06—22","#395c52","#e8e6ae",4),
("PARKSIDE WALK","SEATING  •  EAST PATH","#565d45","#eaecab",4),
("FOUNDRY TRANSIT","LOCAL  •  02 / 14","#365568","#eef6ec",7),
("MERIDIAN TRANSIT","GARDENS  •  04 / 25","#436852","#f4efce",7),
("EXCHANGE TRANSIT","CENTRAL  •  03 / 11","#5e4869","#f6e8f2",7),
("CANAL TRANSIT","WATERFRONT  •  08","#39686a","#ebf3ee",7),
("SKYLINE TRANSIT","NORTH LOOP  •  05 / 19","#475568","#dcecfa",7),
("CROWN TERRACE","RESIDENCES  /  16–28","#5d5346","#edddc5",1),
("MERIDIAN ROW","RESIDENCES  /  02–12","#5b6350","#e1dfbe",1),
]
W,H=256,128
img=Image.new('RGB',(W*4,H*8))
fonts=Path('/usr/share/fonts/truetype/dejavu')
def font(size,bold=False):
 return ImageFont.truetype(str(fonts/('DejaVuSansCondensed-Bold.ttf' if bold else 'DejaVuSansCondensed.ttf')),size)
for j,(a,b,base,ink,style) in enumerate(R):
 tile=Image.new('RGB',(W,H),base); d=ImageDraw.Draw(tile)
 d.rounded_rectangle((13,13,242,114),radius=4,outline=ink,width=2)
 d.rectangle((26,77,230,79),fill=ink)
 if style==6:
  for x in range(0,247,19):
   d.polygon([(x,13),(x+9,13),(x+18,22),(x+9,22)],fill=ink)
 if style in (0,4):
  for x in [26,229]:
   d.ellipse((x-4,84,x+4,92),outline=ink,width=2)
 if style in (2,7):
  d.rectangle((25,26,229,28),fill=ink)
 if style in (1,3,5):
  for x in (21,234):
   d.ellipse((x-2,21,x+2,25),fill=ink)
 f=font(29,True)
 while f.getlength(a)>210: f=font(f.size-1,True)
 d.text((128,53),a,anchor='mm',font=f,fill=ink)
 d.text((128,94),b,anchor='mm',font=font(13),fill=ink)
 # Faint printed grain, with deterministic variation and soft texture.
 rng=random.Random(307+j)
 for _ in range(360):
  x,y=rng.randrange(15,241),rng.randrange(15,112)
  p=tile.getpixel((x,y)); v=rng.choice([-16,-9,7,14])
  d.point((x,y),tuple(max(0,min(255,c+v)) for c in p))
 img.paste(tile,((j%4)*W,(j//4)*H))
p=Path(__file__).resolve().parents[2]/'assets/city/street_detail'
p.mkdir(exist_ok=True)
img.save(p/'district_signs.jpg',quality=91,subsampling=0,optimize=True)
