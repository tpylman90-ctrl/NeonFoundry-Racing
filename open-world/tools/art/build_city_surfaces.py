"""Original seamless surfacing for Foundry City. Deterministic, no inputs."""
from pathlib import Path
import sys, math
import numpy as np
from PIL import Image
out=Path(sys.argv[1] if len(sys.argv)>1 else "assets/city")
out.mkdir(exist_ok=True,parents=True)
rng=np.random.default_rng(1182); n=512
yy,xx=np.mgrid[0:n,0:n].astype(float); xx*=math.tau/n; yy*=math.tau/n
def w(octaves):
    grid=np.zeros_like(xx)
    for j in range(octaves):
        k=int(rng.integers(1,2+j*2))
        m=int(rng.integers(1,2+j*2))
        grid+=np.sin(xx*k+yy*m+rng.random()*math.tau)/(1+j*.39)
        grid+=np.cos(xx*(m+1)-yy*k+rng.random()*math.tau)/(1.5+j*.39)
    return grid
bed=w(12); stain=w(7); grain=rng.normal(0,.105,xx.shape)
chips=rng.random(xx.shape)>.956
stone=np.clip(.53+bed*.061+grain+chips*rng.uniform(.10,.38,xx.shape),0,1)
patch=np.clip(.56+stain*.13+w(8)*.043+grain*.43,0,1)
concrete=np.clip(.52+w(10)*.095+grain*.58+.055*np.cos(xx*11),0,1)
rough=np.clip(.56+bed*.083+grain*.61,0,1)
pixels=(np.stack([stone,patch,concrete,rough],axis=-1)*255+.5).astype("uint8")
Image.fromarray(pixels,"RGBA").save(out/"foundry_surface_pack.png",optimize=True)
