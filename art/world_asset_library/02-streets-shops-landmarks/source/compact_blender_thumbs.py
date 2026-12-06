import bpy,json
from pathlib import Path
p=Path.cwd(); root=p/'shared';names=json.loads((p/'library'/'catalog.json').read_text())['assets']
for a in names:
 o=bpy.data.objects[a['id']]
 with bpy.context.temp_override(id=o):bpy.ops.ed.lib_id_load_custom_preview(filepath=str(root/'thumbs_small'/(a['id']+'.png')))
 assert o.preview and min(o.preview.image_size)>0
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(root/'NFR-Streets-Shops-Landmarks-Shared.blend'),compress=True)
