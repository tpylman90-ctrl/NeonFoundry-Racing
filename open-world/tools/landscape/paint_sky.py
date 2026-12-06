"""Bake two original, periodic panorama textures; no runtime cloud-noise cost."""
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

dest=Path(__file__).resolve().parents[2]/'assets/city/landscape'
dest.mkdir(parents=True,exist_ok=True)
H,W=1024,2048
rng=np.random.default_rng(2603)
y,x=np.mgrid[0:H,0:W].astype('float32')
v=y/(H-1); az=x/W*2*np.pi
el=(.5-v)*np.pi
def noise(w,h):
    vals=rng.random((h,w),dtype=np.float32)
    # Bicubic tile wrap at the seam.
    a=np.pad(vals,((0,0),(2,2)),mode='wrap')
    b=np.asarray(Image.fromarray(a).resize((round(W*(w+4)/w),H),Image.Resampling.BICUBIC))
    at=(b.shape[1]-W)//2
    return b[:,at:at+W]
def s(a,b,q):
    t=np.clip((q-a)/(b-a),0,1)
    return t*t*(3-2*t)
def rgb(h):
    return np.array([int(h[j:j+2],16) for j in (0,2,4)],dtype=np.float32)/255
def mix(a,b,t):
    return a*(1-t[...,None])+b*t[...,None]
west=np.clip((np.cos(az-np.pi*.75)+1)*.5,0,1)
near=np.exp(-np.maximum(el,0)*8)
cloud_lat=np.exp(-((el-.18)/.23)**2)
fractal=(noise(14,19)*.42+noise(30,33)*.27+noise(65,68)*.16+noise(152,117)*.10+noise(340,218)*.05)
ribbon=(noise(20,41)*.57+noise(31,82)*.29+noise(71,156)*.14)*.98
twilight=np.exp(-((el-.07)/.16)**2)*west**6
cloud=s(.485,.625,fractal)*s(-.035,.07,el)*(1-s(.83,1.28,el))
high=s(.55,.72,ribbon)*np.exp(-((el-.52)/.32)**2)
ground=s(-.02,-.23,el)
for look in ('dusk','day'):
    if look=='dusk':
        upper,air,horizon=map(rgb,['172542','53658b','8f83a2'])
        glow=rgb('d88157')
        cloud_dark=rgb('303346'); rim=rgb('df9d8e')
        earth=rgb('243044')
    else:
        upper,air,horizon=map(rgb,['284b75','7e9cb1','cfbcaa'])
        glow=rgb('f4b479')
        cloud_dark=rgb('858295'); rim=rgb('fff0d9')
        earth=rgb('75847f')
    sky=mix(air,upper,s(.055,1.28,el))
    sky=mix(sky,horizon,near*.76)
    sky=mix(sky,glow,twilight*(.76 if look=='dusk' else .55))
    depth=gaussian_filter(cloud,sigma=(3,2),mode=('nearest','wrap'))
    lit_edge=s(.008,.10,cloud-np.roll(depth,5,axis=0))*.58
    under=mix(cloud_dark,rim,(lit_edge+cloud_lat*.20+west*.11).clip(0,1))
    sky=mix(sky,under,cloud*(.62 if look=='dusk' else .60))
    sky=mix(sky,mix(air,rim,west*.65),high*(.36 if look=='dusk' else .28))
    if look=='dusk':
        stars=np.zeros_like(el)
        for trial in range(360):
            row=int(rng.integers(15,365)); col=int(rng.integers(0,W))
            stars[row,col]=rng.uniform(.12,.66)*(1-cloud[row,col])
        sky+=gaussian_filter(stars,.45,mode='wrap')[...,None]
        uu=(az-np.pi*1.46)*np.cos(.46); vv=el-.46
        moon=s(.0122,.009,np.hypot(uu,vv))-s(.0128,.009,np.hypot(uu+.0042,vv-.0025))
        sky=mix(sky,rgb('f4e6c9'),np.clip(moon,0,1)*(1-cloud*.66)*.9)
    sky=mix(sky,earth,ground)
    sky+=rng.uniform(-.0017,.0017,(H,W,1)).astype(np.float32)
    Image.fromarray(np.uint8(np.clip(sky*255,0,255))).save(dest/(f'foundry_{look}.jpg'),quality=95,subsampling=0,optimize=True)
