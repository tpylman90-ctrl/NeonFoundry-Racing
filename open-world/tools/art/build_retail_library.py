"""Blender 4.x, headless: --python build_retail_library.py -- <prepared cache> <out dir>."""
import hashlib
import json
from pathlib import Path
import sys

import bpy
from mathutils import Vector

BUDGETS = {
    "mid_century_lounge_chair": ("Kuutti Siitonen", 3500),
    "classic_laptop": ("Arrangemonk", 1800),
    "tool_cart": ("Savva Zakharov", 2600),
    "metal_tool_chest": ("John Hutcheson; Yann Kervran", 3100),
    "oil_tin": ("Niklas", 1200),
    "industrial_storage_cart": ("Jule Bielitz", 2500),
    "Drill_01": ("Fernando Quinn", 1200),
    "plastic_crate_02": ("Fabi_G", 1350),
    "binder_notebook": ("DaDrood", 650),
}
src, out = map(Path, sys.argv[sys.argv.index("--") + 1:])
out.mkdir(parents=True, exist_ok=True)
receipts = []
def triangles(obj):
    obj.data.calc_loop_triangles()
    return len(obj.data.loop_triangles)
for id, (credit, budget) in BUDGETS.items():
    folder = src / id
    if not (folder / "mobile.gltf").exists():
        continue
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(folder / "mobile.gltf"))
    objs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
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
    for v in obj.data.vertices:
        v.co -= center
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
        "original_triangles": before, "mobile_triangles": count, "max_texture_edge": 512 if id in
        {"mid_century_lounge_chair", "metal_tool_chest", "tool_cart", "industrial_storage_cart"} else 256,
        "dimensions_xyz_metres": [round(hi.x-lo.x, 4), round(hi.z-lo.z, 4), round(hi.y-lo.y, 4)],
        "sha256": hashlib.sha256(dest.read_bytes()).hexdigest(), "bytes": dest.stat().st_size,
    }
    receipts.append(receipt)
    print("PROP", id, receipt["dimensions_xyz_metres"], before, count, receipt["bytes"], flush=True)
(out / "source-manifest.json").write_text(json.dumps(receipts, indent=2) + "\n")
