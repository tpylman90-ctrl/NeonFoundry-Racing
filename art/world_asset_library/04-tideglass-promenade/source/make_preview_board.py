from PIL import Image, ImageDraw, ImageFont, ImageOps
from pathlib import Path
def font(px,b=False):return ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans'+('-Bold' if b else '')+'.ttf',px)
W,H=1800,1300
c=Image.new('RGB',(W,H),'#17252c');d=ImageDraw.Draw(c)
d.text((50,36),'NEON FOUNDRY RACING    •    WORLD ASSET LIBRARY 04',font=font(23,True),fill='#e6b181')
d.text((47,78),'Tideglass Promenade',font=font(71,True),fill='#f4ece0')
d.text((53,172),'A waterfront block recognizable from the air and at street level.',font=font(26),fill='#aac1c2')
p0=Image.open('tideglass_day_raw.png').convert('RGBA')
p0.thumbnail((1640,565))
back=Image.new('RGBA',p0.size,'#243641');back.alpha_composite(p0)
d.rounded_rectangle((49,223,1750,824),radius=12,fill='#243641')
c.paste(back.convert('RGB'),((W-back.width)//2,237))
d.text((72,770),'01   DAYLIGHT   /   DISTRICT SILHOUETTE',font=font(22,True),fill='#e6b181')
p=Image.open('tideglass_dusk_raw.png').convert('RGB')
p=ImageOps.fit(p,(1170,390),centering=(.52,.60))
d.rounded_rectangle((49,850,1750,1238),radius=12,fill='#202e3a')
c.paste(p,(50,850))
d.text((1260,900),'02  DUSK',font=font(30,True),fill='#e6b181')
for i,txt in enumerate(['Tinted windows and','emissive trim.','No dynamic street lamps.']):
 d.text((1262,959+i*42),txt,font=font(24),fill='#f1e9da')
d.text((55,1260),'OFFLINE BLENDER ART STUDY  /  NOT AN ANDROID SCREENSHOT',font=font(19,True),fill='#9fb2b3')
c.save('pack/previews/Tideglass-Preview.jpg',quality=88,optimize=True)
for key,src in [('Daylight','tideglass_day_raw.png'),('Dusk','tideglass_dusk_raw.png')]:
 im=Image.open(src).convert('RGBA')
 sky=Image.new('RGBA',im.size,'#283b48');sky.alpha_composite(im);sky.convert('RGB').save('pack/previews/Tideglass-'+key+'.jpg',quality=88,optimize=True)
