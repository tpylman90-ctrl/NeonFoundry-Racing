"""Build intended distant companions; do not change the primary source models."""
from build_streetscape import *
from pathlib import Path
import numpy as np
BASE=OUT
MATERIALS=m.atlas()
near=json.loads((BASE/'catalog.json').read_text())
base={a['id']:a for a in near['assets']}
class FarGeo(Geo):
 def box(self,c,s,k,r=0,t=0):super().box(c,s,k,0,t)
 def tube(self,a,b,r,k,n=12,r2=None,inner=0,caps=True):
  super().tube(a,b,r,k,min(n,10),r2,inner,caps)
lod=[]
for zone,id_,name,kind,note,recipe in REG:
 if kind not in ('building','landmark'):continue
 # Repeat the model's structural recipe and retain its signs/roof shape,
 # but replace rounded edges and use fewer radial segments.
 g=FarGeo();recipe(g)
 primary=base[id_]
 count=len(g.indices)//3
 reduction=1-count/primary['triangles']
 if reduction<.36:continue
 xyz=np.asarray(g.vertices)[:,:3]
 dims=xyz.max(axis=0)-xyz.min(axis=0)
 if max(abs(dims-np.asarray(primary['dimensions_m'])))>.18:continue
 row=m.glb(g,id_+'_lod1',name+' – Distance',zone,'Manually pair with '+id_+'; exterior only. Not activated automatically.',MATERIALS)
 row['variant_of']=id_;row['triangle_reduction_pct']=round(reduction*100.,1)
 old=BASE/row['file'];new=BASE/'lod1'/zone/old.name;new.parent.mkdir(parents=True,exist_ok=True);old.replace(new);row['file']=str(new.relative_to(BASE))
 lod.append(row)
(BASE/'lod_catalog.json').write_text(json.dumps({'asset_count':len(lod),'assets':lod,'notes':'These are simplified companions, not separate new designs. Keep primary pivots and orientation; pair manually in your scene.'},indent=2)+'\n')
print('LOD_COMPANIONS',len(lod),'average_reduction',round(sum(x['triangle_reduction_pct'] for x in lod)/max(len(lod),1),1))
