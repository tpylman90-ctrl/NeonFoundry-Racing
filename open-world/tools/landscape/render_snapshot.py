"""Render the exported layout in Blender, using the shipped photographs and sky."""
import os,sys
from pathlib import Path
import bpy
from mathutils import Vector
root=Path(__file__).resolve().parents[2]/'assets/city/landscape'
out=Path(sys.argv[sys.argv.index('--')+1])
kind=sys.argv[sys.argv.index('--')+2]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(out/(kind+'-geometry.glb')))
s=bpy.context.scene
desert=(kind=='Redline')
sky=bpy.data.worlds.new('Packaged sky'); sky.use_nodes=True;s.world=sky
n=sky.node_tree.nodes;l=sky.node_tree.links
env=n.new('ShaderNodeTexEnvironment')
env.image=bpy.data.images.load(str(root/('foundry_day.jpg' if desert else 'foundry_dusk.jpg')))
l.new(env.outputs['Color'],n['Background'].inputs['Color'])
n['Background'].inputs['Strength'].default_value=.85
for m in bpy.data.materials:
 if not m.name.startswith('landscape_scan_preview'): continue
 n=m.node_tree.nodes;l=m.node_tree.links
 p=n.get('Principled BSDF')
 coords=n.new('ShaderNodeTexCoord')
 sep=n.new('ShaderNodeSeparateXYZ')
 l.new(coords.outputs['Geometry'] if 'Geometry' in coords.outputs else coords.outputs['Object'],sep.inputs[0])
 axes=n.new('ShaderNodeCombineXYZ')
 for i in range(2):
  l.new(sep.outputs[i],axes.inputs[i])
 def tex(name,size):
  scale=n.new('ShaderNodeVectorMath');scale.operation='SCALE';scale.inputs['Scale'].default_value=size
  l.new(axes.outputs[0],scale.inputs[0])
  image=n.new('ShaderNodeTexImage');image.image=bpy.data.images.load(str(root/(name+'.jpg')))
  l.new(scale.outputs[0],image.inputs['Vector'])
  return image.outputs['Color']
 broad=tex('salt_sand' if desert else 'woodland',.15)
 stone=tex('scree' if desert else 'sediment',.079)
 norm=n.new('ShaderNodeNewGeometry')
 dot=n.new('ShaderNodeVectorMath');dot.operation='DOT_PRODUCT';dot.inputs[1].default_value=(0,0,1)
 l.new(norm.outputs['Normal'],dot.inputs[0])
 rem=n.new('ShaderNodeMapRange');rem.interpolation_type='SMOOTHSTEP'
 rem.inputs['From Min'].default_value=.77;rem.inputs['From Max'].default_value=.98
 l.new(dot.outputs['Value'],rem.inputs['Value'])
 mix=n.new('ShaderNodeMixRGB');l.new(rem.outputs[0],mix.inputs[0]);l.new(stone,mix.inputs[1]);l.new(broad,mix.inputs[2])
 l.new(mix.outputs[0],p.inputs['Base Color'])
 p.inputs['Roughness'].default_value=.9
def lamp(az,energy,color,angle):
 bpy.ops.object.light_add(type='SUN',location=(0,0,100))
 o=bpy.context.object;o.rotation_euler=Vector(az).to_track_quat('-Z','Y').to_euler()
 o.data.energy=energy;o.data.color=color;o.data.angle=angle
lamp((.46,-.38,-.91) if desert else (.68,-.26,-.57),2.4 if desert else 1.9,(1,.83,.67) if desert else (1,.62,.40),.25)
lamp((-.3,.3,-.89),.25,(.71,.81,1),.37)
def pos(x,z,h): return Vector((x,-z,h))
cam=pos(-1490,438,12.0) if desert else pos(-1044,1120,18.5)
look=pos(-1650,556,3.8) if desert else pos(-1178,1250,36.0)
bpy.ops.object.camera_add(location=cam)
s.camera=bpy.context.object;s.camera.rotation_euler=(look-cam).to_track_quat('-Z','Y').to_euler()
s.camera.data.lens=31 if desert else 34
s.camera.data.clip_end=2200
s.render.engine='CYCLES';s.cycles.samples=16;s.cycles.use_denoising=False
s.render.resolution_x=912;s.render.resolution_y=513;s.render.resolution_percentage=100
s.view_settings.view_transform='AgX';s.view_settings.exposure=0.4
s.render.image_settings.file_format='JPEG';s.render.image_settings.quality=94
s.render.filepath=str(out/(kind+'-scene-review.jpg'));bpy.ops.render.render(write_still=True)
