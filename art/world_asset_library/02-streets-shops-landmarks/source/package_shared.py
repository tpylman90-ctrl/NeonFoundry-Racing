from zipfile import ZipFile,ZIP_DEFLATED
import json,hashlib
from pathlib import Path
p=Path('shared'); path=Path('NFR-Streets-Shops-Landmarks-Compact-Library.zip')
for n,key in [('shared_static','SHARED_GEOMETRY_PASS 83'),('shared_godot','GODOT_IMPORT_CHECK 83.0/83.0'),('shared_layouts','LAYOUT_CHECK 4 layouts 32 placements'),('shared_blender','BLENDER_SHARED_ATLAS_PASS 58'),('shared_blend_paths','BLEND_RELATIVE_TEXTURES_OK 3')]:
 assert key in Path('validation',n+'.log').read_text(),n
with ZipFile(path,'w',ZIP_DEFLATED,compresslevel=6) as z:
 for f in p.rglob('*'):
  if f.is_file() and 'thumbs_small' not in f.parts and f.name!='atlas_mapping.json':z.write(f,f.relative_to(p))
 for t in sorted(Path('source').glob('*')):
  if t.is_file() and t.name!='package_streetscape.py':z.write(t,t.as_posix())
 for n in ['shared_static','shared_godot','shared_layouts','lod_build']:
  z.write(Path('validation',n+'.log'),'validation/'+n+'.txt')
with ZipFile(path) as z:
 assert z.testzip() is None
 d=json.loads(z.read('catalog.json'));assert d['asset_count']==83 and d['designs']==58
 for a in d['assets']:assert hashlib.sha256(z.read(a['file'])).hexdigest()==a['sha256']
print('COMPACT ZIP',path.stat().st_size,hashlib.sha256(path.read_bytes()).hexdigest())
