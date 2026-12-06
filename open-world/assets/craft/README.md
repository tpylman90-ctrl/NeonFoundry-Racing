# Yardbird / Foundry 01

Original exterior and cockpit for the District Drive starter craft. The Kestrel remains a separate asset; no external meshes, textures, or generated imagery are used here. Blender's stock Bfont was converted to geometry for the two markings.

- Source generator: `tools/art/build_yardbird.py`. Export: `blender -b -P tools/art/build_yardbird.py -- /tmp/yardbird`.
- Local X is right, +Y is up in Godot, -Z is forward. Authored around the existing 1.36 × 2.60 m driving footprint; preserve the controller's collision box, vehicle pivot, cockpit, and chase camera.
- One mesh with ten opaque PBR/emissive surfaces, 13165 triangles. No texture memory, translucent canopy, additional scene lighting, or visual collision.
- Check the cockpit and chase views on the target phone before merging the preview branch.
