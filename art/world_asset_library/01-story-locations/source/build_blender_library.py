import bpy, os, json, math, sys, uuid
from pathlib import Path
from mathutils import Vector
P=Path(os.environ['NFR_OUTPUT'])
data=json.loads((P/'catalog.json').read_text())
zones={
 '01_hollow_creek':'01 Hollow Creek Trailer Park',
 '02_county_and_river':'02 County Roads and River',
 '03_salvage_garage':'03 Starter Salvage Garage',
 '04_forge_proving':'04 FORGE Factory and Proving Grounds',
 '05_town_and_service':'05 Town and Public Services'}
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
library=bpy.context.scene;library.name='NFR | All story assets'
catalog={}
for zid,label in zones.items():
  id_=uuid.uuid5(uuid.NAMESPACE_URL,'NeonFoundry/StoryLibrary/'+zid)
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
    o.location=((n%7)*5.5,(n//7)*5.7+list(zones).index(zid)*23,0)
    o['nfr_title']=d['name'];o['nfr_asset_id']=d['id'];o['nfr_zone']=zid;o['nfr_usage']=d['usage'];o['nfr_triangle_count']=d['triangles']
    o.asset_mark();o.asset_data.author='Neon Foundry Racing';o.asset_data.description=d['name']+' — '+d['usage'];o.asset_data.catalog_id=str(id_)
    for tag in ['NFR','Story Locations',label[3:]]:o.asset_data.tags.new(tag)
    n+=1
(P/'blender_assets.cats.txt').write_text('# Neon Foundry Racing asset catalogs\nVERSION 1\n'+'\n'.join(f'{catalog[k]}:{v}:{v}' for k,v in zones.items())+'\n')

vignettes={
 'Hollow Creek Arrival':[
   ('hc_park_office_kiosk',(-1.4,.95,0),0),('hc_shared_bulletin',(1.15,-.6,0),0),('hc_lot_marker_post',(-2.52,-2.45,0),.23),('hc_patchwork_fence',(1.65,1.45,0),0),('hc_propane_pair',(-3.36,1.1,0),.33),('hc_planter_tire_cluster',(-1.45,-.9,0),.12),('hc_picnic_booth',(2.28,-1.30,0),-.31),('hc_rain_barrel',(.46,.67,0),.3),('hc_assorted_steps',(-1.92,-1.20,0),.0)],
 'Salvage Garage Repair':[
   ('salvage_test_workbench',(-.80,1.05,0),0),('salvage_toolwall',(-.80,1.02,1.32),0),('salvage_binned_shelf',(1.70,1.20,0),0),('salvage_hydraulic_shop_press',(-2.62,.63,0),-.13),('salvage_torque_cart',(.58,-.83,0),.3),('salvage_recovery_cart',(-1.12,-1.71,0),.33),('salvage_burnt_thruster_stack',(2.08,-1.24,0),-.28),('salvage_air_compressor',(-2.45,-1.47,0),-.22),('salvage_fan_on_stand',(.29,1.58,0),.1)],
 'FORGE Recovery Yard':[
   ('forge_loading_dock_07',(-2.13,1.30,0),0),('forge_covered_rack',(2.12,1.15,0),0),('forge_quarantine_stand',(0,-1.45,0),.25),('forge_diagnostic_case_pair',(2.25,-1.21,0),-.21),('forge_power_service_pedestal',(-2.93,-.32,0),.10),('forge_telemetry_pylon',(3.50,1.10,0),0),('forge_recovery_framed_sign',(-2.25,-2.03,0),.06),('forge_yard_stretcher',(-1.03,-.72,0),-.16)]
}
ground=mat('Studio | weathered concrete',(.27,.26,.225))
grass=mat('Studio | dry green',(.21,.237,.144))
asphalt=mat('Studio | charcoal pavement',(.105,.115,.111))
layout=mat('Catalog | matte neutral',(.306,.315,.300))
for name,items in vignettes.items():
 s=setup_scene('NFR | '+name)
 for id_,pos,a in items:
  o=bpy.data.objects[id_].copy();o.asset_clear();o.name=id_+'_layout';s.collection.objects.link(o);o.location=pos;o.rotation_euler.z=a
 g=grass if name=='Hollow Creek Arrival' else ground
 cube('Staging slab',(0,0,-.12),(7.7,6.25,.24),g,s)
 cube('Approach',(0,-2.71,.008),(7.4,1.28,.016),asphalt,s)
 if name=='Salvage Garage Repair':
  cube('Mock wall',(0,1.97,1.55),(6.75,.22,3.1),ground,s)
  cube('Partial side wall',(-3.32,.83,1.55),(.20,2.52,3.1),ground,s)
 if name=='FORGE Recovery Yard':
  cube('Factory wall',(-.40,1.68,1.79),(7.18,.31,3.58),ground,s)
 if name=='Hollow Creek Arrival':
  cube('Concrete walk',(-1.88,-1.45,.018),(1.04,2.02,.036),ground,s)
 camera(s,(0,-.05,1.01),(6.2,-11.3,7.8),9.7);lights(s)
 s.render.film_transparent=True
 s.render.resolution_x=1260;s.render.resolution_y=840;s.render.resolution_percentage=100
 s.render.filepath=str(P/'previews'/('scene_'+name.lower().replace(' ','_')+'.png'))
 bpy.ops.render.render(write_still=True)

# Save the full-scale editable library before making temporary catalog sheets.
use_scene(library)
for o in list(bpy.context.selected_objects):o.select_set(False)
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=str(P/'Neon-Foundry-Story-Locations.blend'),compress=True)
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
