from pathlib import Path
import json, hashlib, sys
from PIL import Image
import numpy as np
p=Path(sys.argv[1]);data=json.loads((p/'catalog.json').read_text());files=0
def check(m,px):
 global files
 for k,spec in m.items():
  f=p/spec['file'];b=f.read_bytes()
  assert hashlib.sha256(b).hexdigest()==spec['sha256'],f
  i=Image.open(f).convert('RGB')
  assert i.size==(px,px),f
  ar=np.asarray(i).astype('float32')/255
  wrap=max(np.abs(ar[0]-ar[-1]).mean(),np.abs(ar[:,0]-ar[:,-1]).mean())
  avg=max(np.abs(ar[1:]-ar[:-1]).mean(),np.abs(ar[:,1:]-ar[:,:-1]).mean())
  assert wrap<max(.035,avg*3.6),(f,wrap,avg)
  if k=='normal':
   v=ar*2-1
   assert np.abs(np.linalg.norm(v,axis=-1)-1).mean()<.045,f
   assert np.mean(v[:,:,2])>.55,f
  files+=1
for a in data['materials']:
 check(a['maps'],512)
 if 'optional_hero' in a:check(a['optional_hero']['maps'],1024)
 print('CHECKED',a['id'])
print('TEXTURE_FILE_PASS',files,'maps; SHA256, sizes, decoded edges and normal ranges')
