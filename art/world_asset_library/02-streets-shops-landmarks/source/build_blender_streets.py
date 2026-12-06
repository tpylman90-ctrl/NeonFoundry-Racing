import bpy, os, json, math, sys, uuid
from pathlib import Path
from mathutils import Vector
P=Path(os.environ['NFR_OUTPUT'])
data=json.loads((P/'catalog.json').read_text())
zones={
 '01_prairie_colonies':'01 Prairie Colonies',
 '02_trinity_and_north_belt':'02 Trinity and North Belt',
 '03_stockyard_freight':'03 Stockyard Freight',
 '04_elm_reservoir':'04 Elm Reservoir',
 '05_facades_and_side_streets':'05 Facades and Side Streets'}
def link(obj,collection):
  for c in list(obj.users_collection): c.objects.unlink(obj)
  collection.objects.link(obj)
def mat(name,col):
 m=bpy.data.materials.new(name);m.diffuse_color=(*col,1);m.use_nodes=True
 n=m.node_tree.nodes.get('Principled BSDF');n.inputs['Base Color'].default_value=(*col,1);n.inputs['Roughness'].default_value=.9
 return m
def clear_scene():
  for o in list(bpy.context.scene.objects):
    bpy.data.objects.remove(o,do_unlink=True)
  for c in list(bpy.data.collections): 
    if not c.objects: bpy.data.collections.remove(c)
def use_scene(scene):
  bpy.context.window.scene=scene
  return scene
def cube(name,place,size,material,scene):
  bpy.ops.mesh.primitive_cube_add(size=1,location=place)
  o=bpy.context.object;o.name=name;o.scale=size;o.data.materials.append(material)
  return o
def setup_scene(name):
 s=bpy.data.scenes.new(name);use_scene(s)
 w=bpy.data.worlds.new(name+' | Studio');w.use_nodes=True
 b=w.node_tree.nodes.get('Background');b.inputs[0].default_value=(.67,.75,.95,1);b.inputs[1].default_value=.37;s.world=w
 s.render.engine='CYCLES';s.cycles.samples=16;s.cycles.use_denoising=False;s.render.image_settings.file_format='PNG'
 s.view_settings.view_transform='AgX'
 return s
def aim(o,at):o.rotation_euler=(Vector(at)-o.location).to_track_quat('-Z','Y').to_euler()
def lights(s):
 bpy.ops.object.light_add(type='SUN',location=(3,-4,7));o=bpy.context.object;aim(o,(0,0,0))
 o.data.energy=2.7;o.data.color=(1.,.89,.74);o.data.angle=.115
def camera(s,center,off,view):
 bpy.ops.object.camera_add(location=Vector(center)+Vector(off));cam=bpy.context.object;aim(cam,center)
 cam.data.type='ORTHO';cam.data.ortho_scale=view;cam.data.clip_end=500;s.camera=cam
 return cam
clear_scene()
library=bpy.context.scene;library.name='NFR | Streetscape inventory'
catalog={}
for zid,label in zones.items():
  id_=uuid.uuid5(uuid.NAMESPACE_URL,'NeonFoundry/Streetscape/'+zid)
  catalog[zid]=id_
  c=bpy.data.collections.new(label);library.collection.children.link(c)
  c.color_tag='COLOR_04'
  n=0
  for d in [a for a in data['assets'] if a['zone']==zid]:
    prev=set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(P/d['file']))
    meshes=[o for o in set(bpy.data.objects)-prev if o.type=='MESH']
    assert len(meshes)==1,d['id']
    o=meshes[0];link(o,c);o.name=d['id'];o.data.name=d['id']+'_mesh'
    o.location=((n%5)*21.0,(n//5)*17.0+list(zones).index(zid)*67,0)
    o['nfr_title']=d['name'];o['nfr_asset_id']=d['id'];o['nfr_zone']=zid;o['nfr_usage']=d['usage'];o['nfr_triangle_count']=d['triangles']
    o.asset_mark();o.asset_data.author='Neon Foundry Racing';o.asset_data.description=d['name']+' — '+d['usage'];o.asset_data.catalog_id=str(id_)
    for tag in ['NFR','Streetscape',label[3:]]:o.asset_data.tags.new(tag)
    n+=1
(P/'blender_assets.cats.txt').write_text('# Neon Foundry Racing asset catalogs\nVERSION 1\n'+'\n'.join(f'{catalog[k]}:{v}:{v}' for k,v in zones.items())+'\n')

vignettes={
 'Prairie Main Street':[
  ('street_prairie_mercantile',(-7.65,1.43,0),0),('street_blue_mile_diner',(4.74,1.4,0),0),
  ('street_courier_cottage_post',(-15.9,1.1,0),0),('street_prairie_pump_coop',(15.6,2.61,0),.12),
  ('street_elevated_farm_tank',(-12.45,5.68,0),-.11),('street_country_gravel_apron',(4.8,-3.55,0),0),
  ('street_wash_line_fence_gate',(-12.66,-3.26,0),0),('street_dockside_town_handrails',(-3.3,-3.45,0),0)],
 'Trinity Evening Walk':[
  ('street_trinity_river_pharmacy',(-9.15,1.4,0),0),('street_trinity_slow_current',(-1.55,1.56,0),0),
  ('street_trinity_picture_house',(8.64,1.57,0),0),('street_paper_river_books',(-17.62,1.21,0),.04),
  ('street_pedestrian_plaza_kiosk',(-11.02,-4.2,0),.09),('street_dockside_town_handrails',(-3.49,-4.36,0),0),
  ('street_civic_transit_shelter',(13.71,-4.33,0),0),('street_dry_utility_trench',(4.80,-4.61,0),0)],
 'Stockyard Loading Lane':[
  ('street_sawtooth_machine_works',(-8.21,1.64,0),0),('street_stockyard_three_dock',(8.70,2.51,0),0),
  ('street_bulk_loading_silos',(-16.33,4.57,0),.12),('street_stockyard_dispatch_cabin',(13.17,-5.29,0),0),
  ('street_freight_bulk_bin_cluster',(-9.89,-5.2,0),-.14),('street_freight_forklift_charger',(2.04,-3.44,0),.12),
  ('street_freight_maintenance_arch',(-.2,-6.36,0),0),('street_industrial_barrier_with_steps',(7.01,-5.62,0),0)],
 'Elm Shore Landing':[
  ('street_elm_boathouse',(5.51,1.73,0),0),('street_elm_stilt_bait_shop',(-3.51,2.67,0),0),
  ('street_elm_trail_pavilion',(-11.93,.71,0),.13),('street_elm_lake_cabin',(14.28,3.3,0),0),
  ('street_elm_ramp_landing',(4.25,-5.57,0),0),('street_elm_trail_map_portal',(-9.4,-2.32,0),0),
  ('street_elm_dock_bollards',(8.06,-6.59,0),0),('street_elm_bank_terraces',(-3.17,-6.86,0),-.04)]
}
ground=mat('Studio | weathered concrete',(.27,.26,.225))
grass=mat('Studio | dry green',(.21,.237,.144))
asphalt=mat('Studio | charcoal pavement',(.105,.115,.111))
layout=mat('Catalog | matte neutral',(.306,.315,.300))
for name,items in vignettes.items():
 s=setup_scene('NFR | '+name)
 for id_,pos,a in items:
  o=bpy.data.objects[id_].copy();o.asset_clear();o.name=id_+'_layout';s.collection.objects.link(o);o.location=pos;o.rotation_euler.z=a
 g=grass if name in ('Prairie Main Street','Elm Shore Landing') else ground
 slab=44 if name in ('Prairie Main Street','Trinity Evening Walk') else 37
 cube('Staging slab',(0,0,-.15),(slab,20,.30),g,s)
 if name=='Elm Shore Landing':
  water=mat('Studio | opaque reservoir water',(.066,.16,.15))
  cube('Water strip',(0,-8.1,.004),(slab,3.6,.008),water,s)
  cube('Shore walk',(0,-4.24,.017),(slab*.86,1.30,.034),ground,s)
 else:
  cube('Frontage walk',(0,-4.42,.025),(slab*.97,1.24,.05),ground,s)
  cube('Approach',(0,-7.39,.006),(slab-.40,4.00,.014),asphalt,s)
  paint=mat('Studio | faded center paint',(.46,.36,.20))
  for i in range(9):cube('Road marks',((i-4)*slab*.103,-7.41,.018),(slab*.064,.081,.012),paint,s)
 camera(s,(0,-.25,1.55),(10.3,-24.2,19.3),slab*1.13);lights(s)
 s.render.film_transparent=True
 s.render.resolution_x=1380;s.render.resolution_y=870;s.render.resolution_percentage=100
 s.render.filepath=str(P/'previews'/('scene_'+name.lower().replace(' ','_')+'.png'))
 bpy.ops.render.render(write_still=True)

# Save the full-scale editable library before making temporary catalog sheets.
use_scene(library)
for o in list(bpy.context.selected_objects):o.select_set(False)
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=str(P/'Neon-Foundry-Streets-Shops-Landmarks.blend'),compress=True)
from bpy_extras.object_utils import world_to_camera_view
for zone,label in zones.items():
 s=setup_scene('Catalog '+label)
 these=[d for d in data['assets'] if d['zone']==zone]
 s.render.film_transparent=False
 s.render.resolution_x=1680;s.render.resolution_y=1460;s.render.resolution_percentage=100
 right=Vector((.93,.367,0)).normalized();forward=Vector((-.367,.93,0)).normalized()
 cam=camera(s,(0,0,.1),(4.4,-11.2,24),17.2)
 lights(s)
 cube('Catalog Surface',(0,0,-.19),(25,25,.32),layout,s)
 pts=[]
 for i,d in enumerate(these):
  x=(i%4-1.5)*4.0;y=(1.5-i//4)*3.71
  base=right*x+forward*y
  o=bpy.data.objects[d['id']].copy();o.asset_clear();s.collection.objects.link(o)
  scale=2.18/max(d['dimensions_m']);o.scale=(scale,scale,scale);o.location=base
  pts.append({'id':d['id'],'name':d['name'],'triangles':d['triangles'],'uv':list(world_to_camera_view(s,cam,base+forward*(-1.33)))[:2]})
 s.render.filepath=str(P/'previews'/(zone+'_raw.png'));bpy.ops.render.render(write_still=True)
 (P/'previews'/(zone+'_labels.json')).write_text(json.dumps(pts))
