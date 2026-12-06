"""Bake an original 20 x 96 m city-road mask strip, RGB = paint/repair/grime."""
import math
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

W, H = 512, 1024
rng = np.random.default_rng(31017)
D = Path(__file__).resolve().parents[2] / 'assets/city/realism'
D.mkdir(exist_ok=True)

def s(a, b, n):
    t = np.clip((n-a)/(b-a),0,1)
    return t*t*(3-2*t)

z = (np.arange(H)[:,None]+.5)*96/H
x = (np.arange(W)[None,:]+.5)*20/W-10
g = rng.random((H,W))
edge = abs(x + np.sin(z*math.tau/48)*.07)
squares = Image.new('L',(W,H))
d = ImageDraw.Draw(squares)
for u,v,w,h in [(-4.8,13,3.2,4.4),(4.7,34,2.2,6.1),(-1.4,51,3.7,3.2),(5.2,70,2.1,8.0),(-5.8,87,1.7,2.3)]:
    d.polygon([((mx+10)*W/20,mz*H/96) for mx,mz in [(u-w/2,v),(u+w/2,v+.20),(u+w/2-.16,v+h),(u-w/2+.12,v+h-.08)]],fill=215)
patch=np.asarray(squares.filter(ImageFilter.GaussianBlur(.72)))/255.
crack = Image.new('L',(W,H))
d=ImageDraw.Draw(crack)
for sx,sz in [(-7.7,11),(3.2,24),(7.4,46),(-7,56),(.2,77),(-6.2,88)]:
    points=[((sx+10)*W/20,sz*H/96)]
    zz=sz
    for j in range(8):
        sx+=rng.uniform(.22,.61)
        zz+=rng.uniform(-.49,.41)
        points.append(((sx+10)*W/20,zz*H/96))
    d.line(points,fill=242,width=2,joint='curve')
    px,py=points[3]
    d.line([(px,py),(px-17,py+8),(px-27,py+19)],fill=186,width=1)
cr=np.asarray(crack.filter(ImageFilter.GaussianBlur(.53)))/255.
shoulder=s(7.4,9.8,edge)*(.5+np.sin(z*math.tau/12+np.sin(z*math.tau/32))*.17)
tracks=np.maximum.reduce([np.exp(-((x-u)/.30)**2) for u in [-5.25,-3.5,3.5,5.25]])
grime=np.maximum(cr,np.clip(shoulder+tracks*(.13+.048*np.cos(z*math.tau/16))+(g-.5)*.10,0,1))
center=(1-s(.062,.112,abs(x)))*(1-s(1.48,1.68,abs((z+4)%8-4)))
sides=1-s(.058,.105,abs(edge-8.99))
paint=np.maximum(center,sides)*(.64+.36*g)
out=np.stack([paint,patch,grime],axis=2)
Image.fromarray(np.rint(out*255).astype('uint8'),'RGB').save(D/'boulevard_strip.png',optimize=True)
