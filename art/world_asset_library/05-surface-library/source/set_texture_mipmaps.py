"""Enable mipmaps only for manifest-listed Surface Library imports.

Run after placing the pack and performing an initial Godot editor import. This
does not change renderer or compression policy. Reimport after running it.
"""
import json,re,sys
from pathlib import Path
root=Path(sys.argv[1]).resolve()
base=(root/'art/world_asset_library/05-surface-library').resolve()
cat=json.loads((base/'catalog.json').read_text())
count=0;edits=[]
for row in cat['materials']:
 sets=[row['maps']]
 if row.get('optional_hero'):sets.append(row['optional_hero']['maps'])
 for tex in sets:
  for map_ in tex.values():
   p=(base/(map_['file']+'.import')).resolve()
   assert p.is_relative_to(base) and p.is_file(),f'Missing .import sidecar: {map_["file"]}'
   s=p.read_text()
   updated,n=re.subn(r'(?m)^mipmaps/generate=(?:true|false)$','mipmaps/generate=true',s)
   assert n==1,p
   edits.append((p,s,updated))
for p,s,txt in edits:
 if s!=txt:p.write_text(txt)
 count+=1
print('MIPMAP_IMPORT_SETTINGS',count,'textures; now reimport in Godot')
