"""Write the exact model geometry with a single shared texture set."""
import json,struct,copy
from pathlib import Path
import numpy as np
from build_streetscape import m
src=Path('library'); target=Path('shared');rows=[]
names=['foundry_iv_base_color.jpg','foundry_iv_metallic_roughness.png','foundry_iv_normal.png']
for name in ('catalog.json','lod_catalog.json'):
 data=json.loads((src/name).read_text())
 for a in data['assets']:
  original=(src/a['file']).read_bytes()
  l=struct.unpack_from('<I',original,12)[0]
  doc=json.loads(original[20:20+l]);b=bytearray(original[28+l:])
  v=doc['bufferViews'][doc['accessors'][2]['bufferView']]
  coords=np.frombuffer(b,dtype='<f4',count=v['byteLength']//4,offset=v['byteOffset']).reshape(-1,2)
  old=coords*a['atlas_resolution']; idx=(old//m.SW).astype(int)
  width=a['atlas_resolution']//m.SW
  by_index=idx[:,0]+width*idx[:,1]
  global_pos=np.array([(m.TAGS[k]%m.GRID,m.TAGS[k]//m.GRID) for k in a['palette']])
  coords[:]=(old-idx*m.SW+global_pos[by_index]*m.SW)/m.SIZE
  mesh_size=max(x['byteOffset']+x['byteLength'] for x in doc['bufferViews'][:4])
  del coords
  b=bytes(b[:mesh_size]);b+=b'\0'*(-len(b)%4)
  doc['bufferViews']=doc['bufferViews'][:4]
  doc['buffers'][0]['byteLength']=len(b)
  doc['images']=[{'uri':'atlas/'+x} for x in names]
  j=json.dumps(doc,separators=(',',':')).encode();j+=b' '*(-len(j)%4)
  mesh=struct.pack('<4sII',b'glTF',2,28+len(j)+len(b))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(b),b'BIN\0')+b
  path=target/'models'/(a['id']+'.glb');path.write_bytes(mesh)
  # Exact geometry index, position and normal compatibility; UV remap is the only buffer edit.
  for i in (0,1,3):
   view=doc['bufferViews'][i];m0=view['byteOffset'];m1=m0+view['byteLength']
   assert original[28+l+m0:28+l+m1]==b[m0:m1]
  row=copy.deepcopy(a);row['file']=str(path.relative_to(target));row['atlas_resolution']=1024;row['sha256']=__import__('hashlib').sha256(mesh).hexdigest()
  row['bytes']=len(mesh);row['texture_mode']='size-saving shared textures (keep models/atlas with the models)'
  rows.append(row)
(target/'catalog.json').write_text(json.dumps({'asset_count':len(rows),'designs':sum('variant_of' not in a for a in rows),'assets':rows},indent=2,ensure_ascii=False)+'\n')
(target/'atlas_mapping.json').write_text(json.dumps(m.TAGS))
print('SHARED_GEOMETRY_PASS',len(rows),'geometry buffers unchanged;',sum(a['bytes'] for a in rows),'geometry bytes + three shared textures')
