import bpy, math, os, json
from pathlib import Path
P=Path(os.getcwd());src=P/'library';dst=P/'shared'
d=json.loads((src/'catalog.json').read_text())
m=json.loads((dst/'atlas_mapping.json').read_text())
base=bpy.data.materials.new('NFR | Shared Streetscape Atlas');base.use_nodes=True
nodes=base.node_tree.nodes
bs=nodes.get('Principled BSDF');links=base.node_tree.links
def img(name,non):
 n=nodes.new('ShaderNodeTexImage')
 n.image=bpy.data.images.load(str(dst/'models'/'atlas'/name));n.extension='EXTEND'
 if non:n.image.colorspace_settings.name='Non-Color'
 return n
albedo=img('foundry_iv_base_color.jpg',False); links.new(albedo.outputs['Color'],bs.inputs['Base Color'])
orm=img('foundry_iv_metallic_roughness.png',True);sep=nodes.new('ShaderNodeSeparateColor');links.new(orm.outputs['Color'],sep.inputs[0])
links.new(sep.outputs['Green'],bs.inputs['Roughness']);links.new(sep.outputs['Blue'],bs.inputs['Metallic'])
norm=img('foundry_iv_normal.png',True);bump=nodes.new('ShaderNodeNormalMap');bump.inputs['Strength'].default_value=.55
links.new(norm.outputs['Color'],bump.inputs['Color']);links.new(bump.outputs['Normal'],bs.inputs['Normal'])
for a in d['assets']:
 obj=bpy.data.objects[a['id']]
 mesh=obj.data; tile=a['atlas_resolution'];side=tile//128
 for l in mesh.uv_layers.active.data:
  x,y=l.uv[0]*tile,(1-l.uv[1])*tile
  i,j=math.floor(x/128),math.floor(y/128)
  slot=m[a['palette'][j*side+i]]
  nx=(slot%8*128+(x-i*128))/1024;ny=(slot//8*128+(y-j*128))/1024
  l.uv=(nx,1-ny)
 mesh.materials.clear();mesh.materials.append(base)
 assert obj.asset_data is not None
for image in bpy.data.images:
 if not image.users:bpy.data.images.remove(image)
bpy.data.orphans_purge(do_local_ids=True,do_linked_ids=False,do_recursive=True)
bpy.ops.file.pack_all()
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(dst/'NFR-Streets-Shops-Landmarks-Shared.blend'),compress=True)
print('BLENDER_SHARED_ATLAS_PASS',len(d['assets']),len([i for i in bpy.data.images if i.packed_file]))
