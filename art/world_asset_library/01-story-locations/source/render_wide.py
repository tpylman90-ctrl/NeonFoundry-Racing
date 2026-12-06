import bpy, os
from pathlib import Path
P=Path(os.environ['NFR_OUTPUT'])
for s in bpy.data.scenes:
    if s.name.split('| ')[-1] not in {'Hollow Creek Arrival','Salvage Garage Repair','FORGE Recovery Yard'}: continue
    bpy.context.window.scene=s
    s.camera.data.ortho_scale=11.8
    s.cycles.samples=18
    name=s.name.split('| ')[-1].lower().replace(' ','_')
    s.render.filepath=str(P/'previews'/('scene_'+name+'_wide.png'))
    bpy.ops.render.render(write_still=True)
