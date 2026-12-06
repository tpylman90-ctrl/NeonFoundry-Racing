"""Bake the four isolated shop rooms' static irradiance into four padded height slices.
Requires NumPy + Pillow. Image values are linear intensity, not sRGB color.
"""
from pathlib import Path
import numpy as np
from PIL import Image

OUT=Path(__file__).resolve().parents[2]/'assets/interiors/lighting'
N=96
HEIGHTS=[.05,1.39,2.73,4.07]
# x,y,z; sRGB hue for art-direction; energy; plan-view falloff radius
COMMON=[(-3.8,3.85,3.8,'fbe1c8',.30,4.5),(3.8,3.9,2.1,'c0dcef',.31,4.6)]
RIGS={
 'craft':(COMMON+[(.7,3.9,-5.1,'ffc292',.65,4.6),(-2.17,3.5,-1.4,'eff7ff',.78,3.2),(4.8,2.6,1.3,'fbcd98',.33,2.2),(-5.44,2.41,1.5,'edeeff',.38,2.15)],
           [(-2.12,.17,-.82,3.6,.34,3.8),(3.85,.53,-4.63,3.1,1.06,.95),(-5.62,.47,1.52,.94,.94,2.52)]),
 'upgrade':(COMMON+[(.7,3.9,-5.1,'9cebf1',.54,5.1),(2.6,3.3,-1.9,'91f1e7',.48,3.6),(4.6,3.89,1.4,'ffc481',.56,2.8)],
           [(2.5,.32,-.63,2.75,.64,4.80),(-3.72,.53,-4.67,3.1,1.06,.95),(-6.02,.83,2.20,.78,1.65,2.72)]),
 'paint':(COMMON+[(.7,3.8,-5.1,'f2aee7',.58,5.1),(-1.78,3.49,.25,'fff3fd',.70,3.2),(-1.78,3.49,-2.6,'ffd6fb',.47,2.9),(5.65,1.85,1.8,'d5bbfc',.38,2.4)],
           [(-1.65,.15,-.89,2.8,.3,3.01),(3.82,.53,-4.61,3.1,1.06,.95),(5.45,.24,4.57,.82,.48,1.94)]),
 'decor':([(-.86,3.69,4.81,'ffebc0',.27,3.6),(-4.64,3.50,1.37,'ffe1b2',.64,3.15),
           (4.65,2.86,-3.57,'9fe8e6',.39,3.25),(4.20,3.33,3.72,'ffd593',.69,3.3),
           (-3.72,3.62,-4.53,'ffdba5',.67,2.95),(5.68,2.8,-1.0,'eabc8e',.53,2.05),
           (1.06,3.71,-5.52,'ffe1ac',.43,2.9),(6.02,1.49,4.71,'ffc58f',.24,1.65)],
           [(-3.72,.53,-4.65,3.1,1.06,.95),(5.97,.48,-.95,.88,.96,2.68),
            (1.66,.46,1.48,2.16,.91,1.16),(4.60,.46,4.35,1.89,.91,.89),
            (-6.11,1.21,2.5,.68,2.42,2.7),(-6.11,1.21,-.54,.68,2.42,2.7)])
}

xx,zz=np.meshgrid(np.linspace(-6.82,6.82,N),np.linspace(-8.14,8.14,N))
def color(hex):
    a=np.array([int(hex[i:i+2],16)/255 for i in (0,2,4)])
    return np.where(a<=.04045,a/12.92,((a+.055)/1.055)**2.4)

def hits(p,target,boxes):
    out=np.ones(p.shape[:2])
    v=target-p
    safe=np.where(abs(v)<1e-6,np.where(v>=0,1e-6,-1e-6),v)
    for *center,dx,dy,dz in boxes:
        q=np.array(center)
        d=np.array([dx,dy,dz])*.5
        low=q-d; high=q+d
        a=(low-p)/safe; b=(high-p)/safe
        near=np.max(np.minimum(a,b),axis=2); far=np.min(np.maximum(a,b),axis=2)
        # Ignore near endpoint hits to avoid darkening a model with its own envelope.
        blocked=(near>.06)&(near<.94)&(far>near)&(far>.16)
        out*=np.where(blocked,.33,1.)
    return out
for name,(lights,boxes) in RIGS.items():
    layers=[]
    for y in HEIGHTS:
        p=np.stack((xx,np.full_like(xx,y),zz),axis=2)
        rgb=np.zeros((N,N,3))
        for x0,y0,z0,hue,energy,rad in lights:
            target=np.array([x0,y0,z0])
            d=target-p
            hz=d[:,:,0]**2+d[:,:,2]**2
            vy=abs(d[:,:,1])
            # Broad diffused head, smooth wall bounce rather than a bright circular spot.
            falloff=np.exp(-hz/rad**2*1.65)*(0.63+0.37/(1+vy**2/4.0))
            rgb+=color(hue)*energy*(falloff*hits(p,target,boxes))[:,:,None]
        rgb=np.clip(rgb,0,1.0)
        # Soften the tiny baked occluder edges. Duplicate border rows for bilinear filtering.
        im=Image.fromarray(np.uint8(rgb*255+.5),'RGB')
        from PIL import ImageFilter
        row=np.asarray(im.filter(ImageFilter.GaussianBlur(.92)))
        layers.append(np.pad(row,((1,1),(1,1),(0,0)),mode='edge'))
    dest=OUT/(name+'.png')
    Image.fromarray(np.concatenate(layers,axis=0),'RGB').save(dest,optimize=True)
    print(name,dest.stat().st_size)
