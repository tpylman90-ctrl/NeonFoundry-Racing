# Hollow Creek Roadside Vol. 01 — editable source and review

[Runtime scenes and manifest](../../../game/assets/environments/hollow_creek_roadside_vol_01/)
 · [Rendered contact sheet](contact_sheet.jpg)

The base repository revision was `99c0041085728c9bf5514fc473c7f1a7b5b271dd`. The FORGE 07 starter GLB supplied the model reference for weathered cream skins, charcoal mechanical parts, and the stencil brand. Its authoring bounds measure 3.87 m wide, 2.62 m high, and 8.40 m long. The Hollow Creek v44 source overlay supplied the park name, lane width, and salvage/factory setting. The gantry's 7.50 m proving-ground road bed is a design choice for this standalone module.

The Blender generator defines the editable components and their assembly pivots in meters. It builds chamfered profiles, corrugated metal, fasteners and supports, then triangulates and exports GLB. The material baker makes a common palette of paint, timber, steel, concrete, rubber and reflectors. It adds chip, grain, streak, cast-pore and printed details before building the base color, normal and ORM atlases. Each model embeds its own atlas so it can be moved between engine projects as a single GLB. No original starter-craft geometry or textures are copied into the kit.

## Rebuild

From the repository root, using Blender 4.3.2 with Python NumPy and Pillow available to Blender. The scripts use Liberation Sans/Serif/Mono under `/usr/share/fonts/truetype/liberation`. Set `FONT_DIR` in `surfaces.py` for a different font installation.

```bash
blender -b --python-exit-code 1 --python art/environments/hollow_creek_roadside_vol_01/build.py
blender -b --python-exit-code 1 --python art/environments/hollow_creek_roadside_vol_01/render_contact_sheet.py
```

The review script opens the exported GLBs in new Blender scenes, renders them with their embedded PBR textures, and assembles the contact sheet. The guardrail tile places the terminal and straight GLB on the same seam.

## Godot verification

```bash
godot --headless --path game --editor --import
godot --headless --path game --script ../art/environments/hollow_creek_roadside_vol_01/verify_godot.gd
```

Godot 4.7.2 headless imported all 13 placement scenes and their GLBs. The check verified scale and axes from loaded mesh bounds and transforms, UV/tangent availability, material texture bindings and ORM channels, separate collision shapes, placement sockets, guardrail cross-section matching, and the gantry's opening. The actual-GLB contact sheet is the visual review. Android device performance has not been measured.
