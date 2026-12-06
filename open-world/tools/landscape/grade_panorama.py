"""Blend mobile-grade photographed sky into the authored horizon. Input is Radiance RGBE."""
from pathlib import Path
from PIL import Image
import numpy as np
import sys,io
root=Path(__file__).resolve().parents[2]/'assets/city/landscape'
sources=Path(sys.argv[1])
def read_rgbe(path):
 with open(path,'rb') as f:
    while f.readline().strip():
       pass
    _,h,_,w=f.readline().decode().split()
    h,w=int(h),int(w)
    frame=np.zeros((h,w,4),dtype=np.uint8)
    for y in range(h):
        prefix=f.read(4)
        assert prefix[:2]==b'\x02\x02' and int.from_bytes(prefix[2:],'big')==w
        for ci in range(4):
            x=0
            while x<w:
                n=f.read(1)[0]
                if n>128:
                    frame[y,x:x+n-128,ci]=f.read(1)[0]
                    x+=n-128
                else:
                    frame[y,x:x+n,ci]=np.frombuffer(f.read(n),dtype=np.uint8)
                    x+=n
    sh=np.exp2(frame[:,:,3].astype('float32')-136.)
    return frame[:,:,:3].astype('float32')*sh[:,:,None]

for tone,slug,amount in [('day','kloppenheim_05_puresky',.76),('dusk','qwantani_dusk_2_puresky',.65)]:
    path=root/f'foundry_{tone}.jpg'
    drawn=np.asarray(Image.open(path)).astype(np.float32)/255.
    h,w=drawn.shape[:2]
    raw=read_rgbe(sources/(slug+'.hdr'))
    brightness=(raw*np.array([.2126,.7152,.0722])).sum(2)
    # Match the warm break to the baked western horizon; leave the upper sky subdued.
    peak=brightness[int(.31*len(raw)):int(.53*len(raw))].max(axis=0).argmax()
    rolled=np.roll(raw,int(raw.shape[1]*.375)-peak,axis=1)
    bright=np.percentile(brightness[:int(.49*len(raw))],68)
    linear=rolled*(.37/max(bright,.00001))
    # Shoulder rolls photographic highlights instead of clipping the whole sunset.
    output=np.clip((linear/(linear+.61)),0,1)**(1/2.2)
    photo=np.asarray(Image.fromarray((output*255).astype('uint8')).resize((w,h),Image.Resampling.LANCZOS)).astype(np.float32)/255
    if tone=='dusk':
        photo*=np.array([.70,.73,.84])
    weight=np.clip((.52-np.arange(h)[:,None]/h)/.15,0,1)*amount
    graded=drawn*(1-weight[:,:,None])+photo*weight[:,:,None]
    Image.fromarray((np.clip(graded,0,1)*255).astype('uint8')).save(path,quality=95,subsampling=0,optimize=True)
