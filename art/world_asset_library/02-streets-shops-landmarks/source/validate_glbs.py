import json, hashlib, struct, sys, io, pathlib, statistics
from PIL import Image
import numpy as np
root=pathlib.Path(sys.argv[1]); catalog=json.loads((root/(sys.argv[2] if len(sys.argv)>2 else 'catalog.json')).read_text())
counts=[]; sizes=[]
for e in catalog['assets']:
 data=(root/e['file']).read_bytes(); assert hashlib.sha256(data).hexdigest()==e['sha256']
 magic,version,size,n,typ=struct.unpack_from('<4sIII4s',data)
 assert (magic,version,size,typ)==(b'glTF',2,len(data),b'JSON')
 d=json.loads(data[20:20+n]); bs,typ=struct.unpack_from('<I4s',data,20+n)
 assert typ==b'BIN\0' and bs>=d['buffers'][0]['byteLength']
 b=data[28+n:]
 views=d['bufferViews']
 def get_view(i):
  s=views[i];v=s.get('byteOffset',0);length=s['byteLength'];assert v%4==0 and v+length<=len(b)
  return b[v:v+length]
 def array(i,dt,cols):
  a=d['accessors'][i]
  x=np.frombuffer(get_view(a['bufferView']),dtype=dt).reshape(-1,cols)
  assert len(x)==a['count']
  return x
 pos=array(0,'<f4',3);normals=array(1,'<f4',3);uv=array(2,'<f4',2);ix=array(3,'<u2',1).reshape(-1,3)
 assert np.isfinite(pos).all() and np.isfinite(uv).all()
 assert pos.min(axis=0)[1]==0. and np.max(abs((pos.min(axis=0)+pos.max(axis=0))[[0,2]]))<.00005
 assert np.allclose(np.linalg.norm(normals,axis=1),1,atol=.00002)
 assert uv.min()>0. and uv.max()<1.
 assert ix.max()<len(pos) and (np.linalg.norm(np.cross(pos[ix[:,1]]-pos[ix[:,0]],pos[ix[:,2]]-pos[ix[:,0]]),axis=1)>1e-8).all()
 assert np.allclose(pos.max(axis=0)-pos.min(axis=0),e['dimensions_m'],atol=.00051)
 assert len(ix)==e['triangles'] and len(d['materials'])==1 and len(d['meshes'][0]['primitives'])==1
 assert len(d['images'])==3
 for im in d['images']:
  assert 'uri' not in im
  image=Image.open(io.BytesIO(get_view(im['bufferView']))); image.load()
  assert image.size==(e['atlas_resolution'],)*2
 print('PASS',e['id'],e['triangles'],'tri',e['atlas_resolution'],'px',e['bytes'],'B')
 counts.append(e['triangles']);sizes.append(e['bytes'])
assert len(counts)==catalog['asset_count']
print('STATIC_VALIDATION_PASS',len(counts),'GLBs',min(counts),statistics.median(counts),max(counts),'triangles (min/median/max)',sum(sizes),'bytes')
