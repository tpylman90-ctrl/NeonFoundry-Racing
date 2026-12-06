"""Blender 4.x, headless: --python build_street_library.py -- <prepared cache> <out dir>."""
import hashlib
import json
from pathlib import Path
import sys

import bpy
from mathutils import Vector

# (triangle ceiling, physical target height in meters, mesh subset)
BUDGETS = {
    "rollershutter_door": (1500, 3.08, "plain_shutter"),
    "concrete_road_barrier": (1200, .99, ""),
    "barrel_03": (1000, .95, ""),
    "fire_hydrant": (1400, .82, "aged"),
    "street_lamp_02": (2400, 6.5, ""),
    "planter_box_02": (1500, .54, ""),
    "painted_wooden_bench": (1900, 1.02, ""),
    "quiver_tree_01": (4500, 6.2, ""),
    "quiver_tree_02": (4400, 8.25, ""),
    "metal_trash_can": (1300, .84, "rust"),
    "rock_07": (1600, 1.34, ""),
    "concrete_cat_statue": (2300, 1.68, ""),
    "shrub_03": (1800, .80, "shrub"),
    "potted_plant_04": (1500, 1.20, "pot"),
}
LARGE = {"quiver_tree_01", "quiver_tree_02", "street_lamp_02", "rollershutter_door"}
def use(obj, variant):
    if variant == "plain_shutter":
        return "graffiti" not in obj.name
    if variant in ("aged", "rust"):
        return variant in obj.name
    if variant == "shrub":
        return obj.name == "shrub_03_b"
    if variant == "pot":
        return "ground" not in obj.name
    return True
src, out = map(Path, sys.argv[sys.argv.index("--") + 1:])
out.mkdir(parents=True, exist_ok=True)
receipts = []
index = json.loads((src / "model-index.json").read_text())
def triangles(obj):
    obj.data.calc_loop_triangles()
    return len(obj.data.loop_triangles)
for id, (budget, height, variant) in BUDGETS.items():
    credit = "; ".join(index[id]["authors"])
    folder = src / id
    if not (folder / "mobile.gltf").exists():
        continue
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(folder / "mobile.gltf"))
    objs = [o for o in bpy.context.scene.objects if o.type == "MESH" and use(o, variant)]
    assert objs
    transforms = {o: o.matrix_world.copy() for o in objs}
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.parent = None
        o.matrix_world = transforms[o]
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    if len(objs) > 1:
        bpy.ops.object.join()
    obj = bpy.context.object
    obj.name = id
    # Strip unused slots introduced by the source variant and keep light fixture geometry unlit.
    bpy.ops.object.material_slot_remove_unused()
    if id=="street_lamp_02":
        for slot in obj.material_slots:
            if slot.material and "bulb" in slot.material.name and slot.material.use_nodes:
                for node in slot.material.node_tree.nodes:
                    if node.type=="BSDF_PRINCIPLED":
                        node.inputs["Emission Color"].default_value=(1.0,.80,.53,1)
                        node.inputs["Emission Strength"].default_value=.8
    before = triangles(obj)
    if before > budget:
        mod = obj.modifiers.new("Mobile triangle budget", "DECIMATE")
        mod.ratio = .98 * budget / before
        mod.use_collapse_triangulate = True
        bpy.ops.object.modifier_apply(modifier=mod.name)
    bpy.context.view_layer.update()
    lo = Vector(min(v.co[i] for v in obj.data.vertices) for i in range(3))
    hi = Vector(max(v.co[i] for v in obj.data.vertices) for i in range(3))
    center = Vector(((lo.x + hi.x) * .5, (lo.y + hi.y) * .5, lo.z))
    scale = height / (hi.z-lo.z)
    for v in obj.data.vertices:
        v.co = (v.co-center) * scale
    dest = out / f"{id}.glb"
    bpy.ops.export_scene.gltf(filepath=str(dest), export_format="GLB", use_selection=True,
                              export_image_format="JPEG", export_jpeg_quality=88,
                              export_animations=False, export_skins=False, export_morph=False)
    count = triangles(obj)
    assert count <= budget and count > 0
    receipt = {
        "asset": id, "page": f"https://polyhaven.com/a/{id}",
        "author": credit, "license": "CC0-1.0", "license_url": "https://polyhaven.com/license",
        "source_files": json.loads((folder / "source.json").read_text()),
        "original_triangles": before, "mobile_triangles": count, "max_texture_edge": 512 if id in LARGE else 256,
        "dimensions_xyz_metres": [round((hi.x-lo.x)*scale, 4), round(height, 4), round((hi.y-lo.y)*scale, 4)],
        "sha256": hashlib.sha256(dest.read_bytes()).hexdigest(), "bytes": dest.stat().st_size,
    }
    receipts.append(receipt)
    print("PROP", id, receipt["dimensions_xyz_metres"], before, count, receipt["bytes"], flush=True)
(out / "source-manifest.json").write_text(json.dumps(receipts, indent=2) + "\n")
