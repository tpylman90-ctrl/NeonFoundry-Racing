"""Blender 4.x. Supply the JSON produced by tests/architecture_export.gd and an output .blend.

Example: blender -b --python-exit-code 1 --python tools/art/build_architecture_library.py -- /tmp/building-recipes.json /tmp/City-Kit.blend
"""
import json, sys
from pathlib import Path
import bpy
from mathutils import Vector

source,dst=map(Path,sys.argv[sys.argv.index("--")+1:])
entries=json.loads(source.read_text())
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
kinds={}
stems={}
def material(k):
    m=bpy.data.materials.new(k.title())
    m.use_nodes=True
    nodes=m.node_tree.nodes
    shader=nodes.get("Principled BSDF")
    color=nodes.new("ShaderNodeVertexColor");color.layer_name="Foundry Palette"
    m.node_tree.links.new(color.outputs["Color"],shader.inputs["Base Color"])
    shader.inputs["Roughness"].default_value=.33 if k=="glass" else .74
    if k=="glass": shader.inputs["Metallic"].default_value=.19
    if k=="glow":
        m.node_tree.links.new(color.outputs["Color"],shader.inputs["Emission Color"])
        shader.inputs["Emission Strength"].default_value=.85
    return m
materials={k:material(k) for k in ["shell","trim","glow","glass"]}
pts=((-1,-1,-1),(1,-1,-1),(1,1,-1),(-1,1,-1),(-1,-1,1),(1,-1,1),(1,1,1),(-1,1,1))
faces=((0,3,2,1),(4,5,6,7),(0,1,5,4),(3,7,6,2),(0,4,7,3),(1,2,6,5))
def make(entry,col):
    verts,polys,colors,groups=[],[],[],[]
    for key,items in entry["parts"].items():
        for origin,x,y,z,color in items:
            off=len(verts)
            p=Vector(origin);a=Vector(x);b=Vector(y);c=Vector(z)
            for vx,vy,vz in pts:
                v=p+(vx*a+vy*b+vz*c)*.5
                verts.append((v.x,-v.z,v.y))
            polys.extend(tuple(off+i for i in f) for f in faces)
            colors.extend([tuple(color)+(1.,)]*6);groups.extend([key]*6)
    me=bpy.data.meshes.new(entry["name"])
    me.from_pydata(verts,[],polys);me.update()
    keys=list(materials)
    for m in materials.values():me.materials.append(m)
    vc=me.color_attributes.new(name="Foundry Palette",type="FLOAT_COLOR",domain="CORNER")
    for face,key,color in zip(me.polygons,groups,colors):
        face.material_index=keys.index(key)
        for idx in face.loop_indices:vc.data[idx].color=color
    ob=bpy.data.objects.new(entry["name"],me);col.objects.link(ob)
    me.calc_loop_triangles()
    return ob,len(me.loop_triangles)
index=[]
p=(0.,0.,0.)
for e in entries:
    district=e["district"];cat=e["collection"]
    if district not in stems:
        c=bpy.data.collections.new(district);scene.collection.children.link(c);stems[district]=c
    key=(district,cat)
    if key not in kinds:
        c=bpy.data.collections.new(cat);stems[district].children.link(c);kinds[key]=[c,0]
    root,idx=kinds[key];kinds[key][1]+=1
    group=bpy.data.collections.new(e["name"]);root.children.link(group)
    ob,tri=make(e,group)
    di=list(stems).index(district)
    layer=["Whole Buildings","Facade Bays","Roof Kits"].index(cat)
    p=((idx%4)*48.+layer*224.,di*115.+(idx//4)*48.,0.)
    ob.location=p;group.instance_offset=p
    group.asset_mark();meta=group.asset_data
    meta.author="Neon Foundry Racing";meta.description="Original meter-scale "+cat+" kit from "+district+". Built from the in-game city recipe."
    for tag in [district,cat,"Original","Neon Foundry"]:meta.tags.new(tag)
    index.append({"name":group.name,"district":district,"group":cat,"triangles":tri,"units":"meters","provenance":"Original Neon Foundry architecture"})
txt=bpy.data.texts.new("READ ME - Architecture Kits")
txt.write("Select Asset Browser > Current File. Each tile is a drag-ready collection with its origin grounded and a meter-scale layout. The sample scene is organized by district, with complete buildings on the left, facades in the middle, and roof assemblies on the right. This original kit uses the same data as the Godot city. Color and glass are editable and do not require external files. The game adds its district photo scans through surface shaders.\n")
# Open in a tilt view over the first asset row, rather than the default origin closeup.
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type=="VIEW_3D":
            space=area.spaces.active
            space.region_3d.view_distance=107.
            space.region_3d.view_location=(51.,19.,11.)
            space.clip_end=2400.
            space.shading.color_type='VERTEX'
dst.parent.mkdir(parents=True,exist_ok=True)
(dst.parent/"architecture-asset-index.json").write_text(json.dumps(index,indent=2)+"\n")
bpy.ops.wm.save_as_mainfile(filepath=str(dst),compress=True)
print("ARCHITECTURE_BLEND",len(index),sum(e["triangles"] for e in index))
