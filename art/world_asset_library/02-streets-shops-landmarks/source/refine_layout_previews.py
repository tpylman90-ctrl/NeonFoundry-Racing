import os,bpy
from pathlib import Path
P=Path(os.environ['NFR_OUTPUT'])
names=("Prairie Main Street","Trinity Evening Walk","Stockyard Loading Lane","Elm Shore Landing")
for s in bpy.data.scenes:
    nick=s.name.removeprefix("NFR | ")
    if nick not in names: continue
    bpy.context.window.scene=s
    s.camera.data.ortho_scale=(44 if nick in names[:2] else 37)*1.13
    if nick=='Prairie Main Street':s.objects['street_country_gravel_apron_layout'].location.y=-3.55
    if nick=='Trinity Evening Walk':
        s.objects['street_civic_transit_shelter_layout'].location.y=-4.33
        s.objects['street_dry_utility_trench_layout'].location.y=-4.61
    s.render.filepath=str(P/'previews'/('scene_'+nick.lower().replace(' ','_')+'.png'))
    bpy.ops.render.render(write_still=True)
bpy.context.window.scene=bpy.data.scenes['NFR | Streetscape inventory']
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(P/'Neon-Foundry-Streets-Shops-Landmarks.blend'),compress=True)
print("LAYOUT_REFINEMENTS_COMPLETE")
