"""Offline render of runtime-authored transforms, not a Godot/phone screenshot."""
import json, sys, bpy, math
from pathlib import Path
from mathutils import Vector
args=sys.argv[sys.argv.index('--')+1:]
samples=json.loads(Path(args[0]).read_text())
atlas=Path(args[1]).resolve()
out=Path(args[2]).resolve()
out.mkdir(exist_ok=True)

def plane(name, xyz, dims, mat):
    bpy.ops.mesh.primitive_cube_add(size=1,location=xyz)
    o=bpy.context.object;o.name=name;o.scale=dims;o.data.materials.append(mat)
    return o

def material(tag,c):
    kind=tag.split(':')[0]
    if bpy.data.materials.get(tag): return bpy.data.materials[tag]
    m=bpy.data.materials.new(tag);m.use_nodes=True
    s=m.node_tree.nodes.get('Principled BSDF')
    s.inputs['Base Color'].default_value=(*[v**2.0 for v in c],1)
    s.inputs['Roughness'].default_value=.79
    if kind=='glass':
        s.inputs['Metallic'].default_value=.23;s.inputs['Roughness'].default_value=.25
    elif kind=='light':
        s.inputs['Emission Color'].default_value=(*[v**2.0 for v in c],1);s.inputs['Emission Strength'].default_value=.18
    else:
        # Subtle surface grain in the art review only.
        nd=m.node_tree.nodes;link=m.node_tree.links
        noise=nd.new('ShaderNodeTexNoise');noise.inputs['Scale'].default_value=60
        noise.inputs['Detail'].default_value=2.4
        bump=nd.new('ShaderNodeBump');bump.inputs['Strength'].default_value=.24;bump.inputs['Distance'].default_value=.038
        link.new(noise.outputs['Fac'],bump.inputs['Height']);link.new(bump.outputs['Normal'],s.inputs['Normal'])
    return m

for key in (args[3:] or ["0","1","3"]):
    scene_data=samples[key]
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)
    s=bpy.context.scene
    s.render.engine='CYCLES';s.cycles.samples=20;s.cycles.use_denoising=False
    s.render.threads_mode='FIXED';s.render.threads=12
    s.render.resolution_x=1140;s.render.resolution_y=490;s.render.resolution_percentage=100
    s.view_settings.view_transform='AgX'
    w,deep=scene_data['width'],scene_data['depth']
    vx,vz=scene_data['center']; qx,qz=scene_data['inward']
    def trans(v,point=False):
        x,y,z=v
        if point:x-=vx;z-=vz
        return Vector((x*qz-z*qx,x*qx+z*qz,y))
    for layer, shapes in scene_data['shapes'].items():
        vertices=[];faces=[];indices=[]; mats=[]
        for o,a,b,c,col in shapes:
            t=trans(o,True);u=trans(a);v=trans(b);e=trans(c)
            vi=len(vertices)
            vertices.extend([t+u*(x*.5)+v*(z*.5)+e*(y*.5) for x,y,z in [(-1,-1,-1),(1,-1,-1),(1,1,-1),(-1,1,-1),(-1,-1,1),(1,-1,1),(1,1,1),(-1,1,1)]])
            m=material(layer+':'+str(tuple(round(f,3) for f in col)),col)
            if m not in mats: mats.append(m)
            indices.extend([mats.index(m)]*6)
            for face in [(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)]:
                faces.append(tuple(vi+f for f in face))
        if not vertices:continue
        mesh=bpy.data.meshes.new(layer+' geometry from project');mesh.from_pydata(vertices,[],faces);mesh.update()
        ob=bpy.data.objects.new(mesh.name,mesh);bpy.context.collection.objects.link(ob)
        for m in mats:mesh.materials.append(m)
        for f,i in zip(mesh.polygons,indices):f.material_index=i
    uv_data=[];vertices=[];faces=[]
    for o,r,u,dims,tile in scene_data['signs']:
        p=trans(o,True);right=trans(r);up=trans(u)
        sx=(tile%4)/4+.008;sy=(tile//4)/8+.008
        faces.append(tuple(range(len(vertices),len(vertices)+4)))
        for x,y in [(0,0),(0,1),(1,1),(1,0)]:
            vertices.append(p+right*(x-.5)*dims[0]+up*(.5-y)*dims[1])
            uv_data.append((sx+.234*x,1-(sy+.109*y)))
    mesh=bpy.data.meshes.new('Printed street placards');mesh.from_pydata(vertices,[],faces);mesh.update()
    ob=bpy.data.objects.new(mesh.name,mesh);bpy.context.collection.objects.link(ob)
    mt=bpy.data.materials.new('Production atlas');mt.use_nodes=True
    pic=mt.node_tree.nodes.new('ShaderNodeTexImage');pic.image=bpy.data.images.load(str(atlas),check_existing=True)
    surf=mt.node_tree.nodes.get('Principled BSDF');surf.inputs['Roughness'].default_value=.77
    mt.node_tree.links.new(pic.outputs['Color'],surf.inputs['Base Color'])
    mesh.materials.append(mt)
    uv_layer=mesh.uv_layers.new(name='Atlas UV')
    for i,loop in enumerate(mesh.loops):uv_layer.data[i].uv=uv_data[loop.vertex_index]
    plane('Context / access street',(0,0,-.21),(200,200,.37),material('road:dark',(.42,.43,.42)))
    plane('Context / public sidewalk',(0,-deep*.76,.017),(200,deep*.5,.088),material('walk:context',(.64,.61,.56)))
    for j in range(-6,7):
        plane('Context / expansion joint',(j*3.1,-deep*.77,.061),(.028,deep*.5,.009),material('road:dark',(.42,.43,.42)))
    world=bpy.data.worlds.new('Warm afternoon backdrop');s.world=world;world.use_nodes=True
    nt=world.node_tree; bg=nt.nodes.get('Background');bg.inputs['Strength'].default_value=.29
    sky=nt.nodes.new('ShaderNodeTexSky');sky.sky_type='NISHITA';sky.sun_elevation=math.radians(41);sky.sun_rotation=math.radians(222);sky.sun_disc=False
    nt.links.new(sky.outputs['Color'],bg.inputs['Color'])
    bpy.ops.object.light_add(type='SUN',location=(0,-12,15))
    sun=bpy.context.object;sun.data.energy=2.65;sun.data.angle=.10;sun.rotation_euler=(math.radians(36),math.radians(-24),math.radians(-26))
    bpy.ops.object.camera_add(location=(w*.28,-22,4.25))
    cam=bpy.context.object
    cam.rotation_euler=(Vector((-w*.06,.05,2.40))-cam.location).to_track_quat('-Z','Y').to_euler()
    cam.data.lens=31;s.camera=cam
    s.render.image_settings.file_format='PNG';s.render.filepath=str(out/f'art-{key}.png')
    bpy.ops.render.render(write_still=True)
