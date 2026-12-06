# Neon Foundry Racing | Streets, Shops & Landmarks | Batch 02

58 designs (24 building exteriors, 2 landmarks, 10 facade pieces, 22 scene props)
and 25 simplified distance companions. The full near geometry, original signs and
textures are here. This edition saves storage and project texture memory by using
one shared set of three PBR atlas images instead of embedding duplicate copies in
every GLB. The four Blender layout examples and the 58-asset Blender catalog are
included.

**Godot:** copy or unzip the entire `models/` folder as a unit. Keep
`models/atlas/` beside the GLBs, and do not move individual GLBs without their
atlas references. All models have one opaque material surface. They are in meters,
Y-up and face +Z. Pair each optional `_lod1.glb` with its primary using
`catalog.json`; distance switching is not automatic. IDs, model roles, dimensions,
LOD savings and geometry hashes are listed in the catalog. For new collision, use
simple shapes only where the player can touch the model.

**Blender:** the master blend uses the same project-relative atlas. Keep the models folder beside it. Keep `blender_assets.cats.txt`
next to it to browse the five catalog categories. Four placement scenes show
the props arranged at full size; the included JSON gives the corresponding
relative Godot transforms. All storefront glazing is opaque; no rooms, triggers,
animators, driving features or purchase mechanics are included.

These original art files were produced for Neon Foundry Racing project.
No marketplace meshes or outside textures are redistributed. Preview examples are
Blender renders. No branch was pushed, no part of the live game was changed, and no
mobile frame rate was measured.
