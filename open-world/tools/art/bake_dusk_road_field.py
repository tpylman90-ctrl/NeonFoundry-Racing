"""Offline light-pool/occlusion bake for the XZ driving surface.
Output RGBA: warm lamps, cyan lamps, underpass occlusion, paved-strip sheen.
Authored fixture coordinates in metres match the Ion/Exchange kit and Press Row.
"""
from pathlib import Path
import sys
import numpy as np
from PIL import Image
path=Path(sys.argv[1] if len(sys.argv)>1 else "assets/city/dusk/dusk_road_field.png")
width,height=256,1024
x,z=np.meshgrid(np.linspace(-50,50,width),np.linspace(12,418,height))
def s(t):t=np.clip(t,0,1);return t*t*(3-2*t)
def light(xc,zc,sx,sz,power):
    return power*np.exp(-.5*((x-xc)/sx)**2-.5*((z-zc)/sz)**2)
def strip(a,b,s0,s1):
    return s((z-a)/s0)*(1-s((z-b)/s1))
warm=np.zeros_like(x);cool=np.zeros_like(x)
for xc,zc,sx,sz,p in [(-7,51,4.6,6.8,.65),(8.2,61,5.7,6.14,.64),(-4,103,6.5,5.61,.75),
                        (10.3,131,6.9,7.5,.82),(12.0,142,6.2,9.0,.96),(9.9,153,5.8,6.6,.84),
                        (8.5,192,5.2,5.1,.37),(-9.7,245,5.1,5.0,.35),(8,354,5.9,8,.32)]:
    warm+=light(xc,zc,sx,sz,p)
for xc,zc,sx,sz,p in [(-9.2,76,5.6,7.60,.35),(12,105,6.4,5.4,.50),(-9.5,285,6.5,7,.48),
                        (-10.5,305.6,7.0,7,.79),(-10.9,319.7,7.4,8.9,1.0),(-7.8,334.4,6.8,8.1,.74),
                        (7.5,375.0,6.0,10.0,.65),(0.,388.0,9,6.3,.44)]:
    cool+=light(xc,zc,sx,sz,p)
contact=np.exp(-.5*((np.abs(x)-9.8)/1.4)**2)*strip(37,361,16,24)*.31
contact+=strip(102,111,3,4)*s((14-np.abs(x))/5)*.48
contact+=strip(52,59,2,3)*s((15-np.abs(x))/7)*.25
sparse=np.exp(-.5*((np.abs(x)-6.9)/1.68)**2)
mottle=.65+.21*np.sin(z*.169+x*.19)+.11*np.sin(z*.31-x*.67)
sheen=np.clip(sparse*(warm+cool)*mottle*.80,0,.83)
fade=strip(12,397,10,21)*s((50-np.abs(x))/9)
atlas=np.stack([warm*fade,cool*fade,contact*fade,sheen*fade],axis=-1).clip(0,1)
path.parent.mkdir(exist_ok=True,parents=True)
Image.fromarray(np.round(atlas*255).astype("uint8"),"RGBA").save(path,optimize=True)
