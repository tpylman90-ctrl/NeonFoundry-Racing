import bpy, math, json, os, re
from pathlib import Path
P=Path(os.environ['NFR_MASTER01'])
data=json.loads((P/'catalog.json').read_text())
module=(P/'source'/'build_library.py').read_text()
# Parse the original generator's fixed palette dictionary keys in source order, without running it.
from ast import parse
ast=parse(module)
keys=[]
for node in ast.body:
 if type(node).__name__=='Assign' and node.targets and getattr(node.targets[0],'id',None) in ('PALETTE','SIGNS'):
  keys.extend(k.value for k in node.value.keys)
lookup={k:i for i,k in enumerate(keys)}
base=bpy.data.materials.new('NFR | Story Shared Texture Atlas');base.use_nodes=True
nodes=base.node_tree.nodes;links=base.node_tree.links;bs=nodes.get('Principled BSDF')
def image(name,non=False):
 n=nodes.new('ShaderNodeTexImage');n.image=bpy.data.images.load(str(P/'atlas'/name),check_existing=True)
 n.image.filepath='//atlas/'+name;n.extension='EXTEND'
 if non:n.image.colorspace_settings.name='Non-Color'
 return n
a=image('foundry_iv_base_color.jpg');links.new(a.outputs[0],bs.inputs['Base Color'])
b=image('foundry_iv_metallic_roughness.png',True);s=nodes.new('ShaderNodeSeparateColor');links.new(b.outputs[0],s.inputs[0]);links.new(s.outputs['Green'],bs.inputs['Roughness']);links.new(s.outputs['Blue'],bs.inputs['Metallic'])
normal=image('foundry_iv_normal.png',True);n=nodes.new('ShaderNodeNormalMap');n.inputs['Strength'].default_value=.55
links.new(normal.outputs[0],n.inputs[1]);links.new(n.outputs[0],bs.inputs['Normal'])
for item in data['assets']:
 o=bpy.data.objects[item['id']]; md=o.data
 tile=item['atlas_resolution'];side=tile//128
 for l in md.uv_layers.active.data:
  x,y=l.uv[0]*tile,(1-l.uv[1])*tile
  i,j=math.floor(x/128),math.floor(y/128)
  slot=lookup[item['palette'][j*side+i]]
  l.uv=((slot%8*128+x-i*128)/1024,1-(slot//8*128+y-j*128)/1024)
 md.materials.clear();md.materials.append(base)
 assert o.asset_data is not None and o.preview is not None and min(o.preview.image_size)>0,o.name
bpy.data.orphans_purge(do_local_ids=True,do_linked_ids=False,do_recursive=True)
imgs=[x for x in bpy.data.images if x.name.startswith('foundry_iv')]
assert len(imgs)==3 and all(Path(bpy.path.abspath(x.filepath)).is_file() for x in imgs),[x.filepath for x in imgs]
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(P/'Neon-Foundry-Story-Locations.blend'),compress=True)
print('STORY_MASTER_SHARED',len(data['assets']),len(imgs),'relative texture images')
