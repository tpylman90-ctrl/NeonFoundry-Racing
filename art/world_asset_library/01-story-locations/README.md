# Neon Foundry Racing | Story Locations Library, Batch 01

71 individual new, original models across five location sets:

- **Hollow Creek Trailer Park (14):** office kiosk, garden and yard objects, patched skirting, carport, and more.
- **County Roads and River (14):** drainage and culverts, flood markers, a ranch gate, washout barrier, and more.
- **Starter Salvage Garage (16):** workbench, tools, used-parts counter, recovery dolly, and more.
- **FORGE Factory and Proving Grounds (15):** checkpoint, Dock 07, telemetry and inspection props, and more.
- **Town and Public Services (12):** market, transit, park, storefront, and service-alley objects.

### What's here
- `glb/`: standalone glTF 2.0 with embedded base color, normal and combined metallic–roughness/occlusion textures. One opaque material surface per model. No external images are needed to import.
- `Neon-Foundry-Story-Locations.blend`: full-size assets in five Blender Asset Browser catalogs, plus three editable prop layouts. Keep the adjacent `atlas/` folder with this Git version of the master.
- `catalog.csv` / `catalog.json`: stable IDs, dimensions, atlas size, usage notes, triangle counts and SHA-256 hashes.
- `placement_sets.json`: relative Godot transforms for the three layouts. These are placement suggestions, not changes to the map.
- `Neon-Foundry-Story-Locations-Catalog.pdf`: reference sheets rendered from the actual models. Layout images are Blender previews, not game captures.
- `source/`: repeatable geometry, atlas, Blender, and validation scripts. `atlas/` has the original working texture sheets; individual GLBs pack only their used swatches.
- `validation/`: file and import checks.

### Import into the game
1. Copy the chosen GLBs into an assets folder under the Godot project. They are in meters, Y-up, with the prop front toward +Z. The pivot is centered in X/Z and grounded at the lowest point. Rotate to suit the wall, road, or plot you are placing them in.
2. For a block you inspect in person, use the corresponding Blender scene or `placement_sets.json` as a starter. For the open world, stream them in as needed. Use the lighter silhouettes in repeated batches and reserve the heaviest shelves/racks and fully staged clusters for up close. The source pack contains no baked separate LOD meshes.
3. Add simple collision only where players touch an object. There is no collision, glass transparency, animation, functionality, level wiring, or pricing baked into this art. Lights and electronic displays are visual only. For battery, lift and telemetry props, all hardware is fictional scenery.
4. In Blender, keep `blender_assets.cats.txt` beside the master file; register the folder as an asset library to browse all five categories with thumbnails.

These original art files were made for Neon Foundry Racing project. No marketplace models or third-party textures were used. Signs are baked images; the typeface files are not redistributed. Keep this source pack with the project and choose any repo-wide license separately. No project merge, game integration, or phone frame-rate test was performed.

### Rebuild
The art generator uses Python with NumPy and Pillow. Set `NFR_OUTPUT` to the expanded library directory, run `python source/build_library.py`, then run `python source/validate_glbs.py "$NFR_OUTPUT"`. For the editable Blender library and catalog, create the `previews/` folder, then run the Blender scripts in this order: `build_blender_library.py`, `render_wide.py` with the saved blend open, `build_catalog.py` in Python, then `install_blender_previews.py` and `export_placement_hints.py` with the saved blend open. For the independent engine check, copy `glb/`, `catalog.json`, and the validator into a clean Godot project, import, then run `godot --headless --script res://godot_validate.gd`.
