"""Original Neon Foundry FORGE pavilion. Blender background, no add-ons or external art.
  blender -b -t 4 --python open-world/tools/build_forge_pavilion.py -- --glb out.glb --review out.png
"""
import argparse
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector

ap = argparse.ArgumentParser()
ap.add_argument("--glb", type=Path, required=True)
ap.add_argument("--review", type=Path)
opt = ap.parse_args(sys.argv[sys.argv.index("--")+1:])
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
ASSET = []
mats = {}


def mat(name, hexcode, rough, metal=0):
    hexcode = hexcode.lstrip("#")
    srgb = [int(hexcode[i:i+2], 16)/255 for i in (0,2,4)]
    rgb = [v/12.92 if v <= .04045 else ((v+.055)/1.055)**2.4 for v in srgb]
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*rgb,1)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*rgb,1)
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    mats[name] = m
    return m


mat("Basalt", "#555855", .74)
mat("Titanium", "#8f9694", .46, .35)
mat("Graphite", "#30393e", .61, .24)
mat("Visitor glass", "#486069", .34, .30)
mat("Oxide orange", "#bf663d", .64, .12)
mat("Concrete", "#9e9785", .88)
mat("Daylight marker", "#e5ce99", .56)


def box(name, at, scale, material, bevel=.0, yaw=0.0, asset=True):
    bpy.ops.mesh.primitive_cube_add(size=1, location=at)
    obj = bpy.context.object
    obj.name = name
    obj.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.rotation_euler[2] = yaw
    obj.data.materials.append(mats[material])
    if bevel > 0:
        edge = obj.modifiers.new("Machined edge", "BEVEL")
        edge.width = bevel
        edge.segments = 2
        edge.limit_method = "ANGLE"
        bpy.ops.object.modifier_apply(modifier=edge.name)
    if asset:
        ASSET.append(obj)
    return obj


def loft(name, bands, material):
    n = len(bands[0])
    verts = [p for ring in bands for p in ring]
    faces = [tuple(range(n-1,-1,-1))]
    for j in range(len(bands)-1):
        for i in range(n):
            a = j*n+i
            b = j*n+(i+1)%n
            faces.append((a,b,b+n,a+n))
    faces.append(tuple(range(len(verts)-n,len(verts))))
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts,[],faces)
    mesh.update()
    obj = bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mats[material])
    ASSET.append(obj)


def outline(z,points):
    return [(x,y,z) for x,y in points]


# Front is Blender +Y, Godot -Z. Separate angular rain canopy and main enclosed shell.
main = [(-15,-9),(12,-9),(15,-6),(15,5),(10,9),(-12,9),(-15,6)]
box("Plinth slab", (0,0,.15), (31,19,.30), "Concrete", .14)
loft("Main pavilion", [outline(.31,main), outline(4.52,main)], "Basalt")
low = [(-17,-10),(12.8,-10),(17,-6.35),(17,5.2),(11.5,12.6),(-13.5,12.6),(-17,7.4)]
mid = [(-18.4,-10.4),(13.7,-10.4),(18.4,-6.6),(18.4,5.4),(12.6,13.15),(-14.35,13.15),(-18.4,7.6)]
high = [(x*.96,y*.95) for x,y in mid]
loft("Graphite roof edge", [outline(4.34,low), outline(4.62,mid), outline(4.88,mid)], "Graphite")
loft("Machined titanium roof", [outline(4.88,mid), outline(5.21,high)], "Titanium")
lantern = [(-10.3,-4.75),(10.2,-4.75),(13,-1.65),(10.2,3.55),(-9.3,3.55),(-12.8,.6)]
loft("Raised clerestory", [outline(5.21,lantern),outline(6.19,lantern)],"Visitor glass")
loft("Lantern crown", [outline(6.19,lantern),outline(6.48,[(x*1.024,y*1.034) for x,y in lantern])], "Graphite")

for i in range(10):
    x=-11.16+i*2.43
    box("Visitor glazing", (x,9.055,2.46), (2.28,.15,3.70), "Visitor glass", .032)
    box("Vertical mullion", (x-1.20,9.15,2.47), (.105,.21,3.83), "Graphite")
for i in range(4):
    box("East light slot", (15.05,-4.9+2.8*i,3.28), (.15,2.62,1.39), "Visitor glass", .035)
    box("West light slot", (-15.05,-4.9+2.8*i,3.28), (.15,2.62,1.39), "Visitor glass", .035)
for i in range(11):
    box("Rear standing seam", (-12.5+i*2.4,-9.085,2.24), (.11,.14,3.88), "Graphite")
for x in [-12.4,11.0]:
    box("Canopy support", (x,11.02,2.25), (.47,.55,4.50), "Graphite", .06)
    box("Plinth for post", (x,11.02,.21), (.78,.83,.42), "Concrete", .05)
box("Orange fascia inset", (0,13.16,4.67), (18.6,.14,.23), "Oxide orange", .022)
box("Entry door frame", (0,9.20,1.71), (4.42,.32,3.42), "Graphite", .04)
for x in [-1.07,1.07]:
    box("Entry door leaf", (x,9.38,1.66), (2.01,.11,3.15), "Visitor glass", .035)
    box("Entry pull", (x*.22,9.49,1.43), (.095,.14,.73), "Titanium", .034)

# Roof louvers and narrow daylight strips are readable from above and below.
for x in [-10.5,-4.1,2.3,8.7]:
    box("Canopy soffit light", (x,11.8,4.31), (2.55,.14,.065), "Daylight marker", .03)
for x in [-10.1,-6.06,-2.02,2.02,6.06,10.1]:
    box("Roof standing seam", (x,-6.18,5.235), (.08,5.55,.09), "Graphite")
for i in range(7):
    box("Shade fin", (-5.25+i*1.75,3.61,5.69), (.095,.25,.93), "Titanium", .023)
for i in range(3):
    box("Vestibule apron", (0,9.86+i*.72,.22-i*.058), (9.6+i*.52,.71,.25), "Concrete", .04)

# Join the original asset by material before export. Pose and units remain untouched.
joined=[]
groups = {m.name: [o for o in ASSET if o.data.materials[0] == m] for m in mats.values()}
for material in mats.values():
    group = groups[material.name]
    if not group:
        continue
    bpy.ops.object.select_all(action="DESELECT")
    for obj in group:
        obj.select_set(True)
    bpy.context.view_layer.objects.active=group[0]
    bpy.ops.object.join()
    group[0].name="FORGE Pavilion / " + material.name
    joined.append(group[0])
bpy.ops.object.select_all(action="DESELECT")
for obj in joined:
    obj.select_set(True)
opt.glb.parent.mkdir(parents=True,exist_ok=True)
bpy.ops.export_scene.gltf(filepath=str(opt.glb),export_format="GLB",use_selection=True,export_apply=True)
if opt.review:
    box("Review base", (0,0,-.28), (46,36,.51), "Concrete", .25, asset=False)
    scene=bpy.context.scene
    scene.render.engine="CYCLES"
    scene.cycles.samples=32
    scene.cycles.use_denoising=False
    scene.render.resolution_x=1250
    scene.render.resolution_y=820
    scene.render.resolution_percentage=100
    scene.world.color=(.32,.32,.32)
    bpy.ops.object.light_add(type="SUN")
    sun=bpy.context.object
    sun.rotation_euler=(math.radians(29),math.radians(-33),math.radians(12))
    sun.data.energy=2.4
    bpy.ops.object.light_add(type="AREA",location=(-5,18,19))
    light=bpy.context.object
    light.rotation_euler=(Vector((0,0,2))-light.location).to_track_quat("-Z","Y").to_euler()
    light.data.energy=3800
    light.data.shape="DISK"
    light.data.size=16
    bpy.ops.object.camera_add(location=(43,53,29))
    cam=bpy.context.object
    cam.rotation_euler=(Vector((0,1.0,2.1))-cam.location).to_track_quat("-Z","Y").to_euler()
    cam.data.type="ORTHO"
    cam.data.ortho_scale=54
    scene.camera=cam
    scene.render.filepath=str(opt.review)
    bpy.ops.render.render(write_still=True)
