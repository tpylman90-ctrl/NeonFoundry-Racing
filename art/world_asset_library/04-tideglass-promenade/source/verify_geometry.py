import sys, json, struct, hashlib
from pathlib import Path
from PIL import Image
import numpy as np
base=Path(sys.argv[1]);d=json.loads((base/'catalog.json').read_text())
for a in d['assets']:
 f=base/a['file'];b=f.read_bytes()
 assert hashlib.sha256(b).hexdigest()==a['sha256'],f
 magic,ver,length,n,tag=struct.unpack_from('<4sIII4s',b)
 assert (magic,ver,length,tag)==(b'glTF',2,len(b),b'JSON'),f
 g=json.loads(b[20:20+n]);bin_=b[28+n:]
 assert len(g['meshes'][0]['primitives'])==1 and len(g['materials'])==1,f
 def arr(i,dtype,cols):
  a0=g['bufferViews'][i];off=a0['byteOffset'];k=a0['byteLength']
  return np.frombuffer(bin_[off:off+k],dtype=dtype).reshape(-1,cols)
 points=arr(0,'<f4',3);uv=arr(2,'<f4',2);ix=arr(3,'<u2',3)
 assert np.isfinite(points).all() and np.isfinite(uv).all()
 assert uv.min()>=0 and uv.max()<=1 and ix.max()<len(points),f
 assert ix.shape[0]==a['triangles'] and a['vertices']==len(points),f
 assert (np.linalg.norm(np.cross(points[ix[:,1]]-points[ix[:,0]],points[ix[:,2]]-points[ix[:,0]]),axis=1)>1e-8).all(),f
 for im in g['images']:
  assert im['uri'].startswith('atlas/')
  assert Image.open(f.parent/im['uri']).size==(1024,1024)
 if 'variant_of' not in a:
  assert abs(points[:,1].min())<1e-5 and max(abs(points[:,[0,2]].min(0)+points[:,[0,2]].max(0)))<1e-4,f
print('ASSET_BYTES_AND_GEOMETRY_PASS',len(d['assets']),'verified GLBs')
