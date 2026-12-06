import bpy, json, os
from pathlib import Path
P=Path(os.environ['NFR_OUTPUT']); d=json.loads((P/'catalog.json').read_text())
n=0
for a in d['assets']:
    obj=bpy.data.objects[a['id']]
    with bpy.context.temp_override(id=obj):
        bpy.ops.ed.lib_id_load_custom_preview(filepath=str(P/'thumbs'/(a['id']+'.png')))
    assert obj.preview and min(obj.preview.image_size)>0,a['id']
    assert obj.asset_data is not None,a['id']
    n+=1
# Preserve fixed preview camera framing in the editable placement scenes.
for s in bpy.data.scenes:
    if s.name.startswith('NFR | ') and s.camera:s.camera.data.ortho_scale=11.8
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(P/'Neon-Foundry-Story-Locations.blend'),compress=True)
print('BLENDER_ASSET_PREVIEWS',n)
