"""Pack static reflected color + wetness for the same city corridors as circuit.json.

Run: python tools/art/bake_afterdark_circuit.py assets/city/afterdark
"""
import json, math, sys
from pathlib import Path
import numpy as np
from PIL import Image

dst=Path(sys.argv[1])
cfg=json.loads((dst/"circuit.json").read_text())
size=1024
# World rectangle x -560..560, z 0..1120 (canvas rows follow increasing world Z).
x=np.linspace(-560,560,size,dtype=np.float32)[None,:]
z=np.linspace(0,1120,size,dtype=np.float32)[:,None]
acc=np.zeros((size,size,4),dtype=np.float32)
def light(cx,cz,sx,sz,ang,spill,power,wet):
    ca,sa=math.cos(ang),math.sin(ang)
    lx=(x-cx)*ca+(z-cz)*sa
    lz=(z-cz)*ca-(x-cx)*sa
    q=(lx/sx)**2+(lz/sz)**2
    fall=np.exp(-q*1.4) * np.clip(1.-q*.164,0,1)
    for i in range(3): acc[:,:,i] += power*spill[i]*fall
    acc[:,:,3]=np.maximum(acc[:,:,3], wet*fall)
for obj in cfg["corridors"]:
    cx,cz=obj["center"]
    a=math.radians(obj["facing"])
    # Broad pool below facade; elongated strips intentionally read as reflected signage.
    for dx,depth in [(-9,8),(0,12),(9,8)]:
        px=cx+dx*math.cos(a)+depth*math.sin(a)
        pz=cz-dx*math.sin(a)+depth*math.cos(a)
        light(px,pz,5.6,16.0,-a,obj["spill"],.55 if dx else .69,obj["wet"])
    for j in [-1,1]:
        dx=j*17.; depth=8.
        px=cx+dx*math.cos(a)+depth*math.sin(a)
        pz=cz-dx*math.sin(a)+depth*math.cos(a)
        light(px,pz,3.7,9.8,-a,[.58,.74,1.0],.44,obj["wet"]*.62)
# Existing press entrance and upper bridge: paced pools, not a uniform glow sheet.
for cx,cz,rx,rz,c in [(1,63,13,8,[.34,.52,1]),(-3,91,10,8,[1,.49,.20]),(0,174,11,10,[1,.62,.35]),(-355,438,7,13,[.52,.36,1]),(273,540,14,6,[.12,.70,.91]),(0,392,6,7,[.95,.22,.72])]:
    light(cx,cz,rx,rz,0,c,.50,.66)
Image.fromarray((np.clip(acc,0,1)*255+.5).astype("uint8"),"RGBA").save(dst/"circuit_light.png",optimize=True)
