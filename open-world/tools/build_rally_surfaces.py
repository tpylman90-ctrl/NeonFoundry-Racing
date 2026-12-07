#!/usr/bin/env python3
"""Original seamless microstructure masks. No photo inputs. CC0."""
from pathlib import Path
import numpy as np
from PIL import Image

N = 256
rng = np.random.default_rng(61938)
v,u=np.mgrid[:N,:N].astype(float)/N
tau=np.pi*2
def noise(n, a=1):
    x=u*n; y=v*n*a
    w=n; h=n*a
    seed=rng.random((h,w))
    lo=np.floor(x).astype(int); hi=np.floor(y).astype(int)
    fx=x-lo; fy=y-hi
    fx=fx*fx*(3-2*fx); fy=fy*fy*(3-2*fy)
    return (seed[hi%h,lo%w]*(1-fx)+seed[hi%h,(lo+1)%w]*fx)*(1-fy)+(seed[(hi+1)%h,lo%w]*(1-fx)+seed[(hi+1)%h,(lo+1)%w]*fx)*fy
low=noise(8); grit=noise(64); high=noise(128); grain=noise(24)
split=np.abs(np.sin(tau*(6*u+2*v + .4*(low-.5))))
angular=np.clip((.18-split)*3.4,0,.65)
shale=np.clip(.31+grain*.39+grit*.19-angular*.65+(high-.5)*.18,0,1)
bent=tau*(v*8+u*2+ .20*np.sin(tau*u*2)+.14*(low-.5))
dune=np.clip(.49+np.sin(bent)*.19+np.sin(bent*2)*.065+(grit-.5)*.25,0,1)
loam=np.clip(.32+.54*grain+.29*grit-.26*np.maximum(0,(low-.61)*3),0,1)
fiber=np.clip(.51+(high-.5)*.7+(grit-.5)*.24,0,1)
out=Path(__file__).resolve().parents[1]/'assets/city/rally/rally_micro.png'
out.parent.mkdir(parents=True,exist_ok=True)
Image.fromarray(np.rint(np.stack((shale,dune,loam,fiber),axis=-1)*255).astype('uint8'),'RGBA').save(out,optimize=True)
