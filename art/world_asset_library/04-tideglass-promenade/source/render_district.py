import bpy,os,json,math,uuid
from pathlib import Path
from mathutils import Vector
P=Path(os.environ['NFR_OUTPUT']); d=json.loads((P/'catalog.json').read_text()); layout=json.loads((P/'layout.json').read_text())
zones={
 '01_signature_exteriors':'Signature Exteriors',
 '02_shopfronts_and_structures':'Shopfronts and Structures',
 '03_prom_vis_street_furniture':'Street Furniture'}
s=bpy.context.scene;s.name='Tideglass | Model Library'
for o in list(bpy.data.objects):bpy.data.objects.remove(o,do_unlink=True)
byid={};cc={};counts={};catalog=['VERSION 1']
for key,title in zones.items():
 uid=str(uuid.uuid5(uuid.NAMESPACE_DNS,'nfr.tideglass.'+key));catalog.append(f'{uid}:{title}:{title}')
 c=bpy.data.collections.new(title);s.collection.children.link(c);cc[key]=(c,uid);counts[key]=0
for a in d['assets']:
 if 'variant_of' in a:continue
 before=set(bpy.data.objects)
 bpy.ops.import_scene.gltf(filepath=str(P/a['file']))
 meshes=[o for o in set(bpy.data.objects)-before if o.type=='MESH']
 assert len(meshes)==1,a['id'];o=meshes[0];o.name=a['id'];o.data.name=a['id']+'_mesh';byid[a['id']]=o
 c,uid=cc[a['zone']]
 for owner in tuple(o.users_collection):owner.objects.unlink(o)
 c.objects.link(o)
 k=counts[a['zone']];counts[a['zone']]+=1
 o.location=((k%5)*22.0,(k//5)*18.0+list(zones).index(a['zone'])*58,0)
 o.asset_mark();o.asset_data.catalog_id=uid;o.asset_data.author='Neon Foundry Racing';o.asset_data.description=a['name']+' | '+a['usage']
 o['project_asset_id']=a['id'];o['asset_role']=a['role']
 for t in ('NFR','Tideglass Promenade',a['role']):o.asset_data.tags.new(t)
(P/'blender_assets.cats.txt').write_text('\n'.join(catalog)+'\n')
# Make all atlas paths relative, so the .blend stays portable without duplicate packed maps.
for im in bpy.data.images:
 fn=Path(im.filepath).name
 if (P/'models'/'atlas'/fn).exists():
  if im.packed_file:im.unpack(method='REMOVE')
  im.filepath='//models/atlas/'+fn

def pos(a): return Vector((a[0],-a[2],a[1]))
def aim(o,p):o.rotation_euler=(Vector(p)-o.location).to_track_quat('-Z','Y').to_euler()
def mat(name,col):
 m=bpy.data.materials.new(name);m.diffuse_color=(*col,1);m.use_nodes=True;b=m.node_tree.nodes.get('Principled BSDF')
 b.inputs['Base Color'].default_value=(*col,1);b.inputs['Roughness'].default_value=.85
 return m
S=bpy.data.scenes.new('Tideglass | Promenade Diorama');bpy.context.window.scene=S
for index,a in enumerate(layout['placements']):
 o=byid[a['id']].copy();o.asset_clear();o.name=a['id']+'_layout_'+str(index);S.collection.objects.link(o)
 o.location=pos(a['pos']);o.rotation_euler.z=a['yaw']
mats={}
for i,p in enumerate(layout['studio_surfaces']):
 bpy.ops.mesh.primitive_cube_add(size=1, location=pos(p['pos']))
 cube=bpy.context.object;cube.name=p['name'];x,y,z=p['size'];cube.scale=(x,z,y)
 col=tuple(p['color'])
 if col not in mats:mats[col]=mat(p['name'],col)
 cube.data.materials.append(mats[col])
def light(name,energy,color,loc,target):
 bpy.ops.object.light_add(type='SUN',location=loc)
 o=bpy.context.object;o.name=name;aim(o,target);o.data.energy=energy;o.data.color=color;o.data.angle=.14
 return o
sun=light('Baked reference: daytime sun',2.5,(1,.89,.74),(-29,-18,43),(0,0,0))
W=bpy.data.worlds.new('Waterfront warm air');W.use_nodes=True;bg=W.node_tree.nodes.get('Background')
bg.inputs[0].default_value=(.51,.67,.94,1);bg.inputs[1].default_value=.45;S.world=W
def camera(name,where,tgt,typ,scalar):
 bpy.ops.object.camera_add(location=where);o=bpy.context.object;o.name=name;aim(o,tgt);o.data.type=typ
 if typ=='ORTHO':o.data.ortho_scale=scalar
 else:o.data.lens=scalar
 o.data.clip_end=450;return o
aerial=camera('Whole block aerial',(-29,-44,31),(0,-10,.7),'ORTHO',75)
street=camera('Street approach at dusk',(-24.8,-19.83,5.23),(.58,-4.67,3.42),'PERSP',27)
S.camera=aerial
S.render.engine='CYCLES';S.cycles.samples=22;S.cycles.use_denoising=False
S.render.resolution_x=1560;S.render.resolution_y=1000;S.render.resolution_percentage=100
S.render.image_settings.file_format='PNG';S.render.film_transparent=True;S.view_settings.view_transform='AgX'
bpy.context.window.scene=s
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(P/'Tideglass-Promenade-Reference.blend'),compress=True)
bpy.context.window.scene=S
S.render.filepath=str(P.parent/'tideglass_day_raw.png');bpy.ops.render.render(write_still=True)
S.camera=street
S.render.film_transparent=False
sun.data.energy=.52;sun.data.color=(1,.68,.45);aim(sun,(17,3,18))
bg.inputs[0].default_value=(.29,.43,.84,1);bg.inputs[1].default_value=.25
S.render.filepath=str(P.parent/'tideglass_dusk_raw.png');bpy.ops.render.render(write_still=True)
print('BLENDER_TIDEGLASS_PASS',len(byid),'catalog objects',len(layout['placements']),'placements')
