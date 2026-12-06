"""Verify and admit the released fleet ZIP into a v25 Godot project."""
from pathlib import Path
import hashlib
import json
import re
import sys
from zipfile import ZipFile

local = Path(__file__).resolve().parents[2]
output = local / "assets/craft/fleet"
output.mkdir(parents=True, exist_ok=True)
legacy = {
    "forge07": "forge07", "codex": "codex", "yard_tug": "dunbar_yard_tug",
    "kite_s2": "kite", "slipstream_d2": "slipstream_d2",
    "breakwater_d2": "breakwater_d2", "kestrel_k21": "kestrel_k21",
    "violet_r9": "violet", "x4": "axiom_x4",
}
v25_files = {
    "forge07": local / "assets/craft/forge07/FORGE-07-Android.glb",
    "codex": local / "assets/craft/roster/Vantage-Codex.glb",
    "yard_tug": local / "assets/craft/roster/Dunbar-Yard-Tug.glb",
    "slipstream_d2": local / "assets/craft/roster/Slipstream-D2.glb",
    "breakwater_d2": local / "assets/craft/roster/Breakwater-D2.glb",
    "kestrel_k21": local / "assets/craft/roster/Kestrel-K21.glb",
    "x4": local / "assets/craft/roster/Axiom-X4.glb",
}
base_price = {"E": 430, "D": 850, "C": 1330, "B": 1830, "A": 2480, "Exotic": 3450}
step = {"E": 35, "D": 40, "C": 45, "B": 60, "A": 80, "Exotic": 180}
special_price = {"obsidian": 3130, "axiom_codex_helix": 4350, "foundry_one": 3990}
speed = {"E": .98, "D": 1.055, "C": 1.105, "B": 1.145, "A": 1.183, "Exotic": 1.225}
lengths = {"E": 2.66, "D": 2.77, "C": 2.85, "B": 2.88, "A": 2.93, "Exotic": 3.00}
handling = {
    "Grip": (-.012, .025, .06), "Sprint": (.023, .053, -.023),
    "Endurance": (-.009, .018, .012), "Hybrid": (0., .031, .035),
    "Handling": (-.005, .029, .08), "Flight": (.007, .021, .042),
}
def gd(x):
    return json.dumps(x, allow_nan=False, ensure_ascii=False, separators=(",", ":"))
def sha(x):
    return hashlib.sha256(x).hexdigest()

with ZipFile(sys.argv[1]) as archive:
    base_roster = json.loads(archive.read("roster.json"))
    assert base_roster["count"] == len(base_roster["vehicles"]) == 51
    assert len(set(r["id"] for r in base_roster["vehicles"])) == 51
    assert len([x for x in archive.namelist() if x.endswith(".glb")]) == 49
    craft_entries = []
    craft_ids = []
    receipt = []
    order = {}
    for r in base_roster["vehicles"]:
        id = r["id"]
        tier = r["vehicle_class"]
        role = r["role"]
        assert re.fullmatch(r"[a-z][a-z0-9_]+", id)
        assert tier in base_price
        attrs = {"vehicle_class": tier, "maker": r["manufacturer"], "role": role}
        if r["source"]:
            data = archive.read(r["source"])
            assert len(data) == r["bytes"] and sha(data) == r["sha256"] and data[:4] == b"glTF"
        if id in legacy:
            if id in v25_files:
                assert v25_files[id].read_bytes() == data, f"v25 source changed: {id}"
            receipt.append(dict(r,canonical_id=legacy[id],decision="retain_v25"))
            continue
        assert r["source"]
        filename = Path(r["source"]).name
        (output / filename).write_bytes(data)
        i = order.get(tier, 0)
        order[tier] = i+1
        price = special_price.get(id, base_price[tier]+i*step[tier])
        v = speed[tier]
        boost, pull, steer = handling[role]
        card_name = {"obsidian": "FORGE Obsidian", "axiom_codex_helix": "Axiom Codex Helix"}.get(id, r["name"])
        base = dict(kind="craft",name=card_name,**attrs,description=r["design_note"],
                    price=price,factory_livery=True,model=f"res://assets/craft/fleet/{filename}",
                    length=round(lengths[tier] + (.04 if role in ["Endurance","Hybrid"] else -.04 if role=="Grip" else 0),2),
                    triangles=r["triangles"],pace="PACE")
        tuning = f"Vector3({v+boost:.3f},{1.+(v-.98)*.82+pull:.3f},{1.+(v-.98)*.19+steer:.3f})"
        craft_entries.append(f"    {gd(id)}:{gd(base).replace(chr(34)+'PACE'+chr(34),tuning)},")
        craft_ids.append(gd(id))
        receipt.append(dict(r,canonical_id=id,decision="admit_unchanged",price=price))
    assert len(craft_ids)==42

catalog_path = local / "scripts/market/catalog.gd"
catalog = catalog_path.read_text()
assert '"dock_runner":' not in catalog, "Run only against v25"
for r in base_roster["vehicles"]:
    if r["id"] not in legacy:
        continue
    id = legacy[r["id"]]
    pat = rf'^    "{id}":\{{.*$'
    match = re.search(pat,catalog,re.M)
    line = match.group()
    # Preserve v25 price, tuning, descriptions, model paths, and user-visible names.
    add = {
        "vehicle_class": r["vehicle_class"], "maker": r["manufacturer"], "role": r["role"],
    }
    if r.get("triangles"):
        add["triangles"] = r["triangles"]
    for key,value in add.items():
        if f'"{key}":' not in line:
            line = line[:-2]+f",{gd(key)}:{gd(value)}"+"},"
    catalog = catalog[:match.start()] + line + catalog[match.end():]
catalog = catalog.replace('"name":"Yardbird 01","description"', '"name":"Yardbird 01","vehicle_class":"E","description"')
catalog = catalog.replace('    "drive":{"kind"', "\n".join(craft_entries)+'\n    "drive":{"kind"')
catalog = catalog.replace('"kestrel_k21","axiom_x4"],"upgrade"', '"kestrel_k21","axiom_x4",\n        '+",".join(craft_ids)+'],"upgrade"')
catalog_path.write_text(catalog)
(local / "tools/fleet/admission_receipt.json").write_text(json.dumps(receipt,ensure_ascii=False,indent=2)+"\n")
(output / "CREDITS.txt").write_text(
    "Neon Foundry Full Fleet GLB Library, handed off by Tim Pylman.\n"
    "First-pass Blender craft and Codex Helix: supplied by the Neon Foundry Racing project.\n"
    "Prior Meshy 6 Lite-derived craft were revised in Blender and supplied under CC BY 4.0.\n"
    "https://creativecommons.org/licenses/by/4.0/\n"
    "Source meshes retained byte-for-byte; fitted and tuned in the game scene.\n"
)
print("Verified 49 GLBs; reused seven identical v25 assets and two preview models; admitted 42.")
