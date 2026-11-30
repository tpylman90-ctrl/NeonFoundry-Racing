import math
from pathlib import Path
import bpy
import bmesh
from mathutils import Vector

out = Path("output").resolve()
out.mkdir(exist_ok=True)
glb = out / "NFR_Switchback_Rebuilt.glb"
bpy.ops.wm.read_factory_settings(use_empty=True)

def material(name, color, metal, rough, coat=0, emission=0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    p = mat.node_tree.nodes.get("Principled BSDF")
    for name, value in {
        "Base Color": (*color, 1), "Metallic": metal, "Roughness": rough,
        "Coat Weight": coat, "Coat Roughness": .13,
        "Emission Color": (*color, 1), "Emission Strength": emission,
    }.items():
        p.inputs[name].default_value = value
    return mat

copper = material("Burnt copper clearcoat", (.38,.085,.033), .57,.27,.77)
composite = material("Graphite composite", (.027,.037,.043), .20,.39,.20)
glass = material("Smoked canopy", (.009,.028,.041), .08,.10,.88)
rubber = material("Black rubber", (.012,.013,.015), 0,.65)
titanium = material("Satin titanium", (.30,.34,.37), .89,.30)
white = material("Marker optic", (.44,.79,1), .2,.28,0,2)
amber = material("Exhaust optic", (1,.126,.022), .25,.31,0,1.7)

def mesh(name, vertices, faces, mat, radius=.024):
    data = bpy.data.meshes.new(name)
    data.from_pydata(vertices,[],faces)
    bm = bmesh.new()
    bm.from_mesh(data)
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    bm.to_mesh(data)
    bm.free()
    obj = bpy.data.objects.new(name,data)
    bpy.context.collection.objects.link(obj)
    data.materials.append(mat)
    if radius:
        bevel = obj.modifiers.new("Edge radius","BEVEL")
        bevel.width = radius
        bevel.segments = 2
        obj.modifiers.new("Face weighted normals","WEIGHTED_NORMAL")
    return obj

def loft(name, rows, mat, radius=.026):
    shape = [(-.62,0),(.62,0),(1,.29),(1,.65),(.68,1),(-.68,1),(-1,.65),(-1,.29)]
    vertices = [(x+u*w,y,lo+(hi-lo)*v) for y,x,w,lo,hi in rows for u,v in shape]
    faces = [tuple(reversed(range(8)))]
    for i in range(len(rows)-1):
        for j in range(8):
            a,b = 8*i+j,8*i+(j+1)%8
            faces.append((a,b,b+8,a+8))
    faces.append(tuple(range(len(vertices)-8,len(vertices))))
    return mesh(name,vertices,faces,mat,radius)

def box(name, loc, dims, mat, radius=.012):
    bpy.ops.mesh.primitive_cube_add(size=1,location=loc)
    obj = bpy.context.object
    obj.name = name
    obj.dimensions = dims
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    obj.data.materials.append(mat)
    if radius:
        bevel = obj.modifiers.new("Edge radius","BEVEL")
        bevel.width=radius
        bevel.segments=2
        obj.modifiers.new("Face weighted normals","WEIGHTED_NORMAL")
    return obj

loft("Central monocoque",[(-3.74,0,.64,.49,.72),(-3.30,0,.85,.44,.84),
    (-2.52,0,1.02,.42,1.0),(-1.41,0,1.10,.40,1.19),(-.35,0,1.04,.41,1.27),
    (.75,0,1.0,.43,1.26),(1.93,0,1.0,.48,1.15),(2.78,0,.83,.54,1.02),(3.15,0,.64,.60,.90)],copper,.048)
loft("Hood pressing",[(-3.73,0,.38,.70,.735),(-3.28,0,.47,.79,.887),
    (-2.54,0,.54,.97,1.062),(-1.46,0,.68,1.15,1.227)],copper,.022)
loft("Canopy surround",[(-1.81,0,.36,1.10,1.19),(-1.33,0,.54,1.17,1.41),
    (-.61,0,.66,1.24,1.57),(.19,0,.70,1.26,1.61),(.88,0,.58,1.22,1.56),(1.50,0,.34,1.17,1.39)],rubber,.025)
loft("Canopy glazing",[(-1.78,0,.32,1.13,1.21),(-1.32,0,.49,1.22,1.44),
    (-.61,0,.61,1.34,1.67),(.19,0,.64,1.38,1.73),(.88,0,.53,1.33,1.65),(1.48,0,.30,1.26,1.39)],glass,.031)
loft("Rear deck fairing",[(.89,0,.27,1.20,1.44),(1.43,0,.41,1.10,1.43),
    (2.12,0,.42,1.02,1.27),(2.91,0,.34,.90,1.03)],copper,.036)
box("Lower splitter",(0,-3.68,.477),(1.07,.32,.056),composite,.018)

def duct(name,center,forward,wide,tall):
    def ring(w,h):
        c=min(w,h)*.40
        return [(-w+c,-h),(w-c,-h),(w,-h+c),(w,h-c),
                (w-c,h),(-w+c,h),(-w,h-c),(-w,-h+c)]
    x,y,z=center
    profiles=[(-.065,wide,tall),(.043,.94*wide,.93*tall),(.041,.77*wide,.68*tall),
              (-.085,.70*wide,.60*tall)]
    vertices=[(x+u,y+d*forward,z+v) for d,w,h in profiles for u,v in ring(w,h)]
    faces=[(i*8+j,i*8+(j+1)%8,(i+1)*8+(j+1)%8,(i+1)*8+j)
           for i in range(3) for j in range(8)]
    faces.append(tuple(range(24,32)))
    obj=mesh(name,vertices,faces,copper,.006)
    obj.data.materials.append(rubber)
    for face in obj.data.polygons:
        if min(face.vertices)>=8:
            face.material_index=1
    for delta in (-.020,.020):
        box(name+" vane",(x,y+.013*forward,z+delta),(1.35*wide,.044,.012),titanium,.003)

for sign,side in [(-1,"L"),(1,"R")]:
    def mirrored(rows):
        return [(y,x*sign,w,lo,hi) for y,x,w,lo,hi in rows]
    loft(side+" graphite outrigger",mirrored([(-2.82,1.48,.22,.45,.72),(-2.43,1.59,.41,.34,.90),
        (-1.60,1.70,.54,.31,1.01),(-.67,1.67,.48,.29,1.02),(.37,1.56,.38,.31,.92),
        (1.24,1.62,.44,.32,1.07),(2.29,1.72,.54,.36,1.22),(2.96,1.76,.48,.43,1.16),
        (3.48,1.70,.42,.52,1.04)]),composite,.040)
    loft(side+" swept front fender",mirrored([(-2.86,1.48,.17,.62,.75),(-2.36,1.61,.33,.70,.95),
        (-1.59,1.72,.44,.75,1.16),(-.84,1.69,.41,.76,1.18),(-.24,1.59,.34,.74,1.07),
        (.44,1.54,.24,.72,.94)]),copper,.042)
    loft(side+" rear propulsion cover",mirrored([(.48,1.51,.20,.73,.96),(.90,1.53,.32,.74,1.13),
        (1.44,1.63,.43,.72,1.32),(2.13,1.72,.54,.71,1.46),(2.69,1.76,.48,.72,1.40),
        (3.40,1.70,.37,.74,1.12)]),copper,.045)
    loft(side+" bolster across pod channel",mirrored([(-1.70,1.14,.49,.50,.73),(-1.04,1.18,.41,.50,.72),
        (1.0,1.17,.38,.51,.71),(1.6,1.22,.44,.55,.82)]),composite)
    loft(side+" lower rocker blade",mirrored([(-2.32,1.70,.31,.34,.46),(-1.30,1.83,.33,.28,.49),
        (.43,1.68,.31,.29,.50),(2.03,1.83,.37,.35,.55),(3.01,1.81,.32,.45,.57)]),composite,.021)
    for y in (-1.92,2.33):
        box(side+" landing shoe",(1.65*sign,y,.24),(.66,.62,.20),rubber,.053)
    box(side+" front marker",(1.48*sign,-2.838,.669),(.21,.048,.035),white,.011)
    duct(side+" nose inlet",(.275*sign,-3.785,.594),-1,.25,.117)
    duct(side+" engine outlet",(1.70*sign,3.49,.77),1,.34,.157)
    box(side+" outlet optic",(1.70*sign,3.523,.898),(.31,.024,.03),amber,.008)

bpy.ops.export_scene.gltf(filepath=str(glb),export_apply=True)
bpy.ops.wm.save_as_mainfile(filepath=str(out/"NFR_Switchback_Rebuilt.blend"))
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(glb))
scene=bpy.context.scene
meshes=[obj for obj in scene.objects if obj.type=="MESH"]
assert len(meshes)>=30 and len(bpy.data.materials)>=7
for obj in meshes:
    obj.data.calc_loop_triangles()
print("Reimported",len(meshes),"meshes and",sum(len(o.data.loop_triangles) for o in meshes),"triangles")
floor=material("Studio floor",(.07,.084,.10),.1,.54)
box("Studio floor",(0,0,-.09),(200,200,.08),floor,0)
scene.world=bpy.data.worlds.new("Studio")
scene.world.use_nodes=True
scene.world.node_tree.nodes["Background"].inputs[0].default_value=(.21,.27,.36,1)
scene.world.node_tree.nodes["Background"].inputs[1].default_value=.5

def aim(obj,point):
    obj.rotation_euler=(Vector(point)-obj.location).to_track_quat("-Z","Y").to_euler()

for name,pos,watts,color,sizes in [
    ("Softbox",(3,-4,7),2000,(1,.89,.78),(4,7)),
    ("Fill",(-5,-2,4),1300,(.65,.82,1),(4,5)),
    ("Rim",(1,5,6),2400,(.79,.88,1),(3,6))]:
    data=bpy.data.lights.new(name,"AREA")
    data.shape="RECTANGLE"
    data.size,data.size_y=sizes
    data.energy=watts
    data.color=color
    obj=bpy.data.objects.new(name,data)
    scene.collection.objects.link(obj)
    obj.location=pos
    aim(obj,(0,0,0))

cam=bpy.data.objects.new("Inspection camera",bpy.data.cameras.new("Inspection camera"))
scene.collection.objects.link(cam)
scene.camera=cam
cam.data.type="ORTHO"
cam.data.ortho_scale=9.5
scene.render.engine="CYCLES"
scene.cycles.samples=28
scene.render.resolution_x=1280
scene.render.resolution_y=820
scene.render.image_settings.file_format="PNG"
for angle,pos in [("Front",(8,-10,6)),("Rear",(-8,9,5))]:
    cam.location=pos
    aim(cam,(0,0,.66))
    scene.render.filepath=str(out/f"Switchback_{angle}.png")
    bpy.ops.render.render(write_still=True)
