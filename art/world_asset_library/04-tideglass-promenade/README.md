# Tideglass Promenade | Batch 04

A fully original, retro waterfront district study for Neon Foundry Racing.
The target is a town that reads by silhouette at speed, with stepped plaster
buildings, cobalt shadow glass, coral and mint bands, palm-lined walking areas,
and a few strong night markers. It does not recreate a real city or a level from
another game. This is an art kit, not a live-map change.

- **28 original designs**: eight signature exteriors; eight shop fronts,
  buildings and structures; twelve street or waterfront details.
- **10 distance companions** for exterior shells. They retain the same origin
  as the near model and reduce triangle counts by about 40% on average.
  City streaming or LOD switching must be set by the game.
- **38 Godot-imported models** with one opaque PBR surface each. The selected
  glow accents are masked emissive textures, not real-time props or lights.
- **One street assembly** with 28 placements and a continuous 9.1 m clear test
  lane. The example uses one studio sun; the models contain no real-time lamps.
- **Blender preview master** with 28 marked assets and the assembled layout.
  The daylight and dusk renders are offline Blender previews, not Android
  screenshots or performance comparisons.

### Use in Godot or Blender

Place this directory at `res://art/world_asset_library/04-tideglass-promenade` if
you want the authored Godot preview scene to open as-is. The individual GLBs
resolve textures from the adjacent `models/atlas/` folder, regardless of where
you place the complete models folder. Keep the atlas and models together.
The GLBs are in meters, centered in X/Z with grounded primary pivots; +Z is front.
No collision, shops, route logic, or walkable interiors are baked into this art.
Keep `models/` and `blender_assets.cats.txt` beside the Blender master.

Start with the Tideglass Hotel and Halcyon Picture Palace as silhouettes, then
dress the block with the smaller Low Resolve/Vesper fronts. Use the palms and
rounded rail modules on the promenade, not the travel lane. The art preview's
water is a studio surface; it does not replace the game's river shader or terrain.

### Reproduce and verify

Set `NFR_OUTPUT` to an empty output directory. In a Python environment with
NumPy/Pillow, run `source/build_promenade.py` then `source/build_example.py`.
Use `source/render_district.py` with Blender to generate the design master and
reference renders. Validation logs in this folder are from a clean Godot 4.7.2
Compatibility project. Runtime import and valid material references were
verified. No mobile FPS or console-quality parity claim is made.

All meshes, designs, textures and fictional signs were made for this project.
No external models, game content, or texture packs are included.
