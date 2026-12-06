"""Consolidate the shipped street/retail kits into a texture-packed asset browser file.

Run from the repository: blender -b Afterdark_City_Kit.blend --python this_script -- /path/to/library.blend
"""
import bpy,json,sys
from pathlib import Path
src=Path.cwd()
out=Path(sys.argv[sys.argv.index("--")+1])
materials_path=src/"assets/city/district_materials"
old=bpy.data.collections.new("01 - Original Afterdark kit")
bpy.context.scene.collection.children.link(old)
for child in list(bpy.context.scene.collection.children):
    if child.asset_data:
        old.children.link(child)
        bpy.context.scene.collection.children.unlink(child)
M=[
("02 - Free street models",src/"assets/city/street_library"),
("03 - Free retail models",src/"assets/interiors/library_real"),
("04 - Original shop fixtures",src/"assets/interiors/library"),
("05 - Original signature fixtures",src/"assets/interiors/signature"),
("06 - Original Bay and Beam",src/"assets/interiors/bay_retail"),
("07 - Original department fittings",src/"assets/interiors/fitted_market"),
]
entries=[]
for i,(label,directory) in enumerate(M):
    tab=bpy.data.collections.new(label);bpy.context.scene.collection.children.link(tab)
    receipt=directory/"source-manifest.json"
    listed={r["asset"]:r for r in json.loads(receipt.read_text())} if receipt.exists() else {}
    files=sorted(directory.glob("*.glb"))
    for j,path in enumerate(files):
        prev=set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=str(path))
        meta=listed.get(path.stem,{})
        name=path.stem.replace("_"," ").title()
        group=bpy.data.collections.new(name);tab.children.link(group)
        at=(j%10*4.2, 100.+i*14.+j//10*4.2,0.)
        for o in set(bpy.data.objects)-prev:
            for c in list(o.users_collection): c.objects.unlink(o)
            group.objects.link(o)
            if not o.parent:
                for d in range(3):o.location[d]+=at[d]
        group.instance_offset=at
        group.asset_mark()
        group.asset_data.author=meta.get("author","Neon Foundry Racing")
        group.asset_data.description=meta.get("page","Original Neon Foundry modular game asset.")
        group.asset_data.tags.new("CC0" if meta else "Original")
        group.asset_data.tags.new(label[5:])
        entries.append({"asset":group.name,"license":"CC0-1.0" if meta else "Original project content","folder":label,"file":str(path.relative_to(src)),"source":meta.get("page"),"author":meta.get("author","Neon Foundry Racing")})
# Reconstruct a normal vector from the same two channels used by the in-game shaders.
mats=json.loads((materials_path/"source-manifest.json").read_text())["materials"]
T=["#a47666","#b8aa86","#7b7091","#527177","#8297b4","#9f9874","#9b8da4","#697f81","#555960"]
def linear(v):
    return v/12.92 if v<=.04045 else ((v+.055)/1.055)**2.4
for number,((id,rec),tone) in enumerate(zip(mats.items(),T)):
    import numpy as np
    im=bpy.data.images.load(str(materials_path/(id+".png")))
    im.colorspace_settings.name="Non-Color"
    w,h=im.size; p=np.empty(w*h*4,dtype="float32"); im.pixels.foreach_get(p)
    imarr=p.reshape(h,w,4).copy()
    rgb=np.array([linear(int(tone[i:i+2],16)/255.) for i in (1,3,5)],dtype=np.float32)
    color=np.zeros_like(imarr);color[:,:,:3]=np.minimum(rgb[None,None,:]*imarr[:,:,0,None]/.56,1.);color[:,:,3]=1.
    normal=np.ones_like(imarr);normal[:,:,:2]=imarr[:,:,1:3];dx=normal[:,:,:2]*2-1
    normal[:,:,2]=.5+.5*np.sqrt(np.clip(1-(dx*dx).sum(axis=-1),0,1))
    rough=np.ones_like(imarr);rough[:,:,:3]=imarr[:,:,3,None]
    def pack(title,a):
        baked=bpy.data.images.new(id+" "+title,w,h,alpha=False)
        baked.colorspace_settings.name="Non-Color"
        baked.pixels.foreach_set(a.ravel())
        baked.pack()
        return baked
    mat=bpy.data.materials.new(id.replace("_"," ").title()+" / City Scan")
    mat.use_nodes=True;mat.asset_mark()
    mat.asset_data.author="Poly Haven / Neon Foundry color grade"
    mat.asset_data.description="CC0 photo scan adapted to the city palette: https://polyhaven.com/a/"+rec["asset"]
    mat.asset_data.tags.new("CC0");mat.asset_data.tags.new("PBR")
    nodes=mat.node_tree.nodes; link=mat.node_tree.links.new
    bs=nodes.get("Principled BSDF")
    def texture(label,data,xy):
        node=nodes.new("ShaderNodeTexImage");node.label=label;node.image=pack(label,data);node.location=xy
        return node.outputs["Color"]
    link(texture("Tinted color",color,(-590,310)),bs.inputs["Base Color"])
    link(texture("Roughness",rough,(-590,-30)),bs.inputs["Roughness"])
    n=nodes.new("ShaderNodeNormalMap");n.location=(-270,-340)
    link(texture("GL normal",normal,(-580,-370)),n.inputs["Color"]);link(n.outputs["Normal"],bs.inputs["Normal"])
    bpy.data.images.remove(im)
    bpy.ops.mesh.primitive_plane_add(size=3.6,location=(number*4.2,-14.,0.))
    bpy.context.object.name=id+" material tile";bpy.context.object.data.materials.append(mat)
    entries.append({"asset":mat.name,"license":"CC0-1.0","source":"https://polyhaven.com/a/"+rec["asset"],"folder":"Material Scan","author":"Poly Haven"})
t=bpy.data.texts.new("READ ME - Foundry Master Library")
t.write("Open Asset Browser > Current File. Collection assets are real-scale and can be dragged into any scene. Textures are packed. Original Afterdark assets are the first display grid; shop fixtures and sourced props appear in separate rows. The ZIP index and two provenance manifests distinguish original project art from CC0 assets.\n")
original=json.loads((src/"assets/city/afterdark/asset-index.json").read_text())
entries=[{"asset":o["name"],"license":"Original project content","folder":"01 - Original Afterdark kit","triangles":o["triangles"],"author":"Neon Foundry Racing"} for o in original]+entries
(out.parent/"master-asset-index.json").write_text(json.dumps(entries,indent=2)+"\n")
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=str(out),compress=True)
print("MASTER",len(entries),sum(c.asset_data is not None for c in bpy.data.collections),sum(m.asset_data is not None for m in bpy.data.materials))
