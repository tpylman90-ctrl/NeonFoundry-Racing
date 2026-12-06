import bpy
from pathlib import Path
work=Path.cwd()/'shared'
for i in bpy.data.images:
 if not i.name.startswith('foundry_iv_'):continue
 name=Path(i.filepath).name
 assert (work/'models'/'atlas'/name).is_file()
 if i.packed_file:i.unpack(method='REMOVE')
 i.filepath='//models/atlas/'+name
 assert Path(bpy.path.abspath(i.filepath)).is_file(),i.filepath
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(work/'NFR-Streets-Shops-Landmarks-Shared.blend'),compress=True)
print('BLEND_RELATIVE_TEXTURES_OK',len([j for j in bpy.data.images if j.name.startswith('foundry_iv_')]))
