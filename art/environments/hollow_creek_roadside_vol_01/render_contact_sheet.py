"""Render the shipped GLBs and compose a labeled studio contact sheet."""
import json
from pathlib import Path
from tempfile import TemporaryDirectory

import bpy
from mathutils import Vector
from PIL import Image, ImageDraw, ImageFont

from sys import path
SOURCE = Path(__file__).resolve().parent
path.insert(0, str(SOURCE))
from surfaces import FONT_DIR

ASSETS = SOURCE.parents[2] / "game/assets/environments/hollow_creek_roadside_vol_01"


def add(obj, point, target):
    obj.location = point
    obj.rotation_euler = (Vector(target)-obj.location).to_track_quat("-Z","Y").to_euler()
    bpy.context.collection.objects.link(obj)


def render(files, camera_direction, outfile, detail_node=None):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene=bpy.context.scene
    points=[]
    for filename,offset in files:
        old=set(bpy.context.scene.objects)
        bpy.ops.import_scene.gltf(filepath=str(ASSETS/filename))
        for obj in set(bpy.context.scene.objects)-old:
            if obj.type=="MESH":
                if detail_node and obj.name != detail_node:
                    obj.hide_render=True
                    continue
                obj.location.x += offset
                bpy.context.view_layer.update()
                points.extend(obj.matrix_world@Vector(c) for c in obj.bound_box)

    lo=Vector(tuple(min(p[i] for p in points) for i in range(3)))
    hi=Vector(tuple(max(p[i] for p in points) for i in range(3)))
    center=(lo+hi)*.5
    extent=max(hi-lo)
    spin=Vector(camera_direction).to_track_quat("Z","Y")
    # Frame from the projected GLB bounds, with a margin for ground contact.
    projected=[spin.inverted()@(p-center) for p in points]
    lr=[min(p.x for p in projected),max(p.x for p in projected)]
    ud=[min(p.y for p in projected),max(p.y for p in projected)]
    target=center+spin@Vector(((lr[0]+lr[1])*.5,(ud[0]+ud[1])*.5,0))
    camera=bpy.data.cameras.new("Review Lens")
    view=bpy.data.objects.new(camera.name,camera)
    add(view,target+Vector(camera_direction).normalized()*extent*2.5,target)
    camera.type="ORTHO"
    camera.ortho_scale=max(lr[1]-lr[0],(ud[1]-ud[0])*560/360)*1.22
    camera.clip_end=300
    scene.camera=view

    bpy.ops.mesh.primitive_plane_add(size=extent*30,location=(center.x,center.y,-.012))
    plane=bpy.context.object
    plane.name="Studio Ground"
    ground=bpy.data.materials.new("Neutral Review Ground")
    ground.use_nodes=True
    shader=ground.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value=(.104,.118,.122,1)
    shader.inputs["Roughness"].default_value=.89
    plane.data.materials.append(ground)

    scene.world=bpy.data.worlds.new("Studio Ambient")
    scene.world.use_nodes=True
    ambient=scene.world.node_tree.nodes["Background"]
    ambient.inputs[0].default_value=(.45,.48,.54,1)
    ambient.inputs[1].default_value=.30
    for title,position,energy,diameter,color in [
        ("Large warm key",(-.72,-1.15,1.58),196,1.35,(1.0,.9,.80)),
        ("Road-side fill",(1.24,-.5,.78),74,.98,(.80,.90,1.0)),
        ("High rim",(.08,1.06,1.29),148,.88,(1.0,.94,.87)),
    ]:
        lamp=bpy.data.lights.new(title,"AREA")
        lamp.energy=energy*extent**2
        lamp.shape="DISK"
        lamp.size=diameter*extent
        lamp.color=color
        add(bpy.data.objects.new(title,lamp),center+Vector(position)*extent,center)
    scene.render.engine="CYCLES"
    scene.cycles.samples=52
    scene.cycles.use_denoising=False
    scene.cycles.adaptive_threshold=.023
    scene.cycles.max_bounces=4
    scene.render.resolution_x=560
    scene.render.resolution_y=360
    scene.render.resolution_percentage=100
    scene.render.image_settings.file_format="PNG"
    scene.view_settings.view_transform="AgX"
    scene.render.filepath=str(outfile)
    bpy.ops.render.render(write_still=True)


def font(name,size):
    return ImageFont.truetype(str(FONT_DIR / name),size)


def main():
    data=json.loads((ASSETS/"manifest.json").read_text())
    entries={item["filename"][:-4]:item for item in data["assets"]}
    tiles=[
        ("mailbox_cluster",(.60,-1,.36)),("utility_pedestal",(.51,-1,.36)),
        ("concrete_porch",(.76,-1,.54)),("park_entrance_sign",(.40,-1,.27)),
        ("culvert_headwall",(.61,-1,.47)),("guardrail_terminal",(-.47,-1,.32)),
        ("driveway_marker_pair",(.31,-1,.26)),("salvage_parts_pallet",(.79,-1,.63)),
        ("rolling_tool_chest",(.70,-1,.49)),("hover_lift_module_cradle",(.73,-1,.62)),
        ("forge_loading_dock_shelter",(.76,-1,.32)),("forge_timing_gantry",(.39,-1,.26)),
    ]
    names={
        "Hollow Creek Trailer Park":"HOLLOW CREEK TRAILER PARK",
        "Country Roads":"COUNTRY ROADS",
        "Starter Salvage Garage":"STARTER SALVAGE GARAGE",
        "FORGE Factory and Proving Grounds":"FORGE FACTORY & PROVING GROUNDS",
    }
    sheet=Image.new("RGB",(2376,1572),"#151d20")
    draw=ImageDraw.Draw(sheet)
    ink,accent,muted="#e7e2d2","#d4a85f","#afb6b2"
    draw.text((40,28),"NEON FOUNDRY RACING   /   ENVIRONMENT ASSETS",font=font("LiberationMono-Bold.ttf",24),fill=accent)
    draw.text((38,57),"Hollow Creek Roadside",font=font("LiberationSans-Bold.ttf",66),fill=ink)
    draw.text((2336,76),"VOLUME 01",font=font("LiberationMono-Bold.ttf",33),fill=ink,anchor="ra")
    draw.text((2336,119),"12 FAMILIES  /  13 GLBs",font=font("LiberationMono-Regular.ttf",18),fill=muted,anchor="ra")
    draw.line((40,140,2336,140),fill="#59625d",width=2)
    with TemporaryDirectory(prefix="nfr_contact_") as scratch:
        for i,(key,camera_direction) in enumerate(tiles):
            entry=entries[key]
            files=[(entry["filename"],0)]
            if key=="guardrail_terminal":
                files.append((entries["guardrail_section"]["filename"],0))
            outfile=Path(scratch)/entry["filename"].replace(".glb",".png")
            render(files,camera_direction,outfile)
            x=40+(i%4)*579
            y=157+(i//4)*457
            draw.rectangle((x,y,x+560,y+432),fill="#212a2d")
            draw.text((x+13,y+10),names[entry["group"]],font=font("LiberationMono-Bold.ttf",15),fill=accent)
            with Image.open(outfile) as rendered:
                sheet.paste(rendered.convert("RGB"),(x,y+36))
            if key=="driveway_marker_pair":
                detail=Path(scratch)/"marker_detail.png"
                render(files,(.51,-1,.29),detail,detail_node="Left Marker")
                with Image.open(detail) as rendered:
                    ix,iy=x+206,y+54
                    draw.rectangle((ix-2,iy-2,ix+153,iy+104),fill="#505957")
                    sheet.paste(rendered.resize((152,103),Image.Resampling.LANCZOS).convert("RGB"),(ix,iy))
                draw.text((ix+76,iy+108),"REFLECTOR DETAIL",font=font("LiberationMono-Bold.ttf",11),
                          fill="#273335",anchor="mt")
            caption=entry["label"] if key!="guardrail_terminal" else "Guardrail terminal + repeat section"
            draw.text((x+13,y+403),caption,font=font("LiberationSans-Bold.ttf",25),fill=ink)
    draw.line((40,1529,2336,1529),fill="#59625d",width=2)
    draw.text((40,1542),"ORTHOGRAPHIC STUDIO RENDERS  /  SHIPPED GLB GEOMETRY AND EMBEDDED MATERIALS",font=font("LiberationMono-Regular.ttf",17),fill=muted)
    sheet.save(SOURCE/"contact_sheet.jpg",quality=91,optimize=True,subsampling=0)


if __name__=="__main__":
    main()
