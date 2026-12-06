import bpy, os, json
from pathlib import Path
P=Path(os.environ['NFR_OUTPUT'])
d=json.loads((P/'catalog.json').read_text())
kits=[]
for s in bpy.data.scenes:
    if not s.name.startswith('NFR | ') or s.name.endswith('All story assets'): continue
    nodes=[]
    for o in s.objects:
        if not o.name.endswith('_layout'): continue
        x,y,z=o.location
        nodes.append({'id':o['nfr_asset_id'],'position_m':[round(x,3),round(z,3),round(-y,3)],'yaw_rad':round(o.rotation_euler.z,4),'scale':1})
    kits.append({'name':s.name.split('| ')[-1],'props':nodes})
(P/'placement_sets.json').write_text(json.dumps({'notes':'Relative placement only. Godot Y-up; use a parent transform for the level anchor. Stage ground and walls shown in Blender are not included. No collisions or gameplay hooks.', 'layouts':kits},indent=2)+'\n')
