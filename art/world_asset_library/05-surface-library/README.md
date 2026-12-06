# Neon Foundry Racing | Surface Library 05

36 original tileable PBR materials in six families: paved roads, gravel and
terrain, concrete and pavers, masonry and plaster, roofs and siding, and workshop
finishes. The library is separate from the current game map and renderer.

## Which preset to place

- **Budget**: 512 px base color + one packed ORM map. No normal sampling.
- **Detail**: the same 512 px textures plus a tangent-space normal.
- **Hero (eight selected surfaces)**: optional 1024 px sets for close-up photo
  angles, not a default for entire districts.

Every runtime preset is opaque. None adds light sources, transparency,
parallax, reflections, emission, or texture animation. The presets are not
a replacement for optimizing the game's night light/shadow setup. File size
is not GPU memory or an FPS result.

### Use in Godot

Keep the folder at `res://art/world_asset_library/05-surface-library` to use the
included .tres and both demo scenes on their authored paths. For existing geometry,
set the material override on a surface or link the shared preset from the
model scene. Bake or set mesh UVs according to each texture's **meters per repeat**
in `catalog.json` (for example, sidewalk repeats every 3.2 m). A mesh UV of 0 to 1
maps exactly one tile. Each file repeats in U and V; keep normals facing as authored.
Opacity and road marking geometry should be handled separately.

Base color is sRGB. Normals and ORM are data maps. ORM packs red **occlusion**,
green **roughness** and blue **metallic**. See
[Godot ORMMaterial3D](https://docs.godotengine.org/en/stable/classes/class_ormmaterial3d.html).
Enable mipmaps after the first import with `python source/set_texture_mipmaps.py <your Godot project root>`, then reimport. Check distant shimmer; keep mobile GPU
compression settings consistent with the target build. Package the textures and
resolution tier you use, not the full artist library in every APK.

Start with `asphalt_aged`, `sidewalk_broom`, `brick_red_common`, and
`steel_teal_enamel`. Keep distant/default tiles on Budget. For side-by-side
Godot previews use `SurfaceGallery_budget.tscn` and `SurfaceGallery_detail.tscn`.
Those are standalone material galleries, not actual map scenes; each uses one
studio directional light.

### Provenance and verification

All masks, color fields, and normals are original deterministic procedural art
for Neon Foundry Racing, not sampled from a commercial game or external texture
pack. Python + NumPy/Pillow source is included along with decode/edge checks and a
headless Godot preset validator. Set `NFR_SURFACES_OUT` and run
`python source/build_surfaces.py` to regenerate the textures, then
`python source/build_gallery.py` to regenerate the previews.
No map assets were replaced, no lighting settings or `main` changed, and
no on-device performance claims are made.
