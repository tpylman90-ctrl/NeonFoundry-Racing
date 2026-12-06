"""Generate foliage cutouts from original procedural branch layouts."""
from pathlib import Path
from PIL import Image, ImageDraw
from random import Random
from math import cos, sin, tau
BASE=Path(__file__).resolve().parents[2]/'assets/city/landscape'
SIZE=768
for mode in ('needle','leaf'):
    r=Random(12 if mode=='needle' else 31)
    img=Image.new('RGBA',(SIZE,SIZE),(46,69,38,0))
    d=ImageDraw.Draw(img)
    line=[(384,745),(390,549),(372,358),(394,171),(381,83)]
    for i in range(len(line)-1):
        d.line((line[i],line[i+1]),fill=(66,55,37,255),width=(10-i*2))
    for i in range(14 if mode=='needle' else 11):
        h=i/14
        y=696-i*(44 if mode=='needle' else 55)
        for sign in (-1,1):
            spread=(265 if mode=='needle' else 284)*(1-h*.74)*r.uniform(.59,1.15)
            x=376+r.randint(-20,16)
            tip=(x+sign*spread,y-spread*r.uniform(.46,.72))
            d.line((x,y,*tip),fill=(67,62,43,255),width=r.randint(3,6))
            n=(43 if mode=='needle' else 18)
            for j in range(1,n+1):
                t=j/(n+2)
                knotx=x+(tip[0]-x)*t
                knoty=y+(tip[1]-y)*t
                for s in (-1,1):
                    shift=r.uniform(.38,1.1)*(1-t*.48)
                    if mode=='needle':
                        dx=sign*(.33+s*.27)*spread*.67*shift
                        dy=(-1 if s==1 else .75)*spread*.28*shift-13
                        c=r.choice([(75,104,54,255),(87,112,60,255),(64,91,51,255),(111,130,73,255),(55,81,47,255)])
                        d.polygon([(knotx-2,knoty),(knotx+3,knoty+5),(knotx+dx,knoty+dy)],fill=c)
                    else:
                        length=r.uniform(15,43)*(1-t*.39)
                        vx=r.uniform(.18,.70)*sign; vy=s*r.uniform(.55,.94)
                        cx=knotx+vx*length;cy=knoty+vy*length
                        shade=r.randrange(-18,25)
                        c=(max(0,89+shade),max(0,133+shade),max(0,54+shade),255)
                        poly=[(knotx,knoty),(cx-vy*length*.46,cy+vx*length*.46),(cx+vx*length*.59,cy+vy*length*.59),(cx+vy*length*.46,cy-vx*length*.46)]
                        d.polygon(poly,fill=c)
                        d.line((knotx,knoty,cx,cy),fill=(120+shade,153+shade,69+shade,255),width=1)
    img.resize((512,512),Image.Resampling.LANCZOS).save(BASE/(mode+'.png'),optimize=True)
