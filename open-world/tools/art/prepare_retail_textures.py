"""Create an offline preview glTF from verified Poly Haven 1k glTF source files.

    python tools/art/prepare_retail_textures.py /path/to/source_cache
Input cache: one directory per asset, containing the original glTF, bin and textures.
"""
import json
import sys
from pathlib import Path

from PIL import Image, ImageChops

LARGE = {"mid_century_lounge_chair", "metal_tool_chest", "tool_cart", "industrial_storage_cart"}

for original in sorted(Path(sys.argv[1]).glob("*/*_1k.gltf")):
    if not (original.parent / "source.json").exists():
        continue
    data = json.loads(original.read_bytes())
    for i, mat in enumerate(data["materials"]):
        pbr = mat.get("pbrMetallicRoughness", {})
        if "baseColorTexture" not in pbr:
            continue
        def filename(binding):
            return original.parent / data["images"][data["textures"][binding["index"]]["source"]]["uri"]
        diffuse = Image.open(filename(pbr["baseColorTexture"])).convert("RGB")
        limit = 512 if original.parent.name in LARGE else 256
        diffuse.thumbnail((limit, limit), Image.Resampling.LANCZOS)
        occl = mat.pop("occlusionTexture", None)
        if occl and occl.get("texCoord", 0) == pbr["baseColorTexture"].get("texCoord", 0):
            channel = Image.open(filename(occl)).getchannel("R").resize(diffuse.size, Image.Resampling.LANCZOS)
            factor = Image.blend(Image.new("L", diffuse.size, 255), channel, .50)
            diffuse = ImageChops.multiply(diffuse, Image.merge("RGB", (factor,) * 3))
        name = f"mobile_{i}.jpg"
        diffuse.save(original.parent / name, quality=87, optimize=True)
        data["images"].append({"uri": name})
        data["textures"].append({"source": len(data["images"]) - 1})
        pbr["baseColorTexture"]["index"] = len(data["textures"]) - 1
        pbr.pop("metallicRoughnessTexture", None)
        pbr["metallicFactor"] = .20
        pbr["roughnessFactor"] = .68
        mat.pop("normalTexture", None)
    (original.parent / "mobile.gltf").write_text(json.dumps(data))
