from pathlib import Path
import re, json, zipfile, hashlib
root=Path('library')
name=Path('Neon-Foundry-Story-Locations-71-Asset-Library.zip')
for fn,expect in [('static.log','STATIC_VALIDATION_PASS 71'),('godot_validate.log','GODOT_IMPORT_CHECK 71.0/71.0'),('blender_assets.log','BLENDER_ASSET_PREVIEWS 71')]:
 p=Path('validation',fn);t=p.read_text(); assert expect in t and "Traceback" not in t and "SCRIPT ERROR" not in t,(fn,t[-500:])
summaries={
 'static-glb-validation.txt':Path('validation/static.log').read_text(),
 'godot-import-validation.txt':Path('validation/godot_validate.log').read_text(),
 'blender-validation.txt':Path('validation/blender_assets.log').read_text(),
 'catalog-validation.txt':Path('validation/catalog.log').read_text()
}
with zipfile.ZipFile(name,'w',zipfile.ZIP_DEFLATED,compresslevel=5) as z:
 for f in sorted(root.iterdir()):
  if f.name in ('previews','thumbs') or f.name.endswith('.blend1'): continue
  if f.is_dir():
   for file in sorted(f.rglob('*')):
    if file.is_file():z.write(file,file.relative_to(root))
  else:z.write(f,f.name)
 for f in sorted(Path('source').glob('*')):
  if f.is_file():z.write(f,f.as_posix())
 for f in sorted((root/'previews').glob('*.jpg')):
  z.write(f,'preview_sheets/'+f.name)
 for n,t in summaries.items():z.writestr('validation/'+n,t)
with zipfile.ZipFile(name) as z:
 assert z.testzip() is None
 d=json.loads(z.read('catalog.json'));assert d['asset_count']==71
 for a in d['assets']:assert hashlib.sha256(z.read(a['file'])).hexdigest()==a['sha256']
 assert len(json.loads(z.read('placement_sets.json'))['layouts'])==3
 print(name.stat().st_size,'bytes, 71 hashes verified,',len(z.namelist()),'archive entries')
