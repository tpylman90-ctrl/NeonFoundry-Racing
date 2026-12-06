# Foundry City / street detail pass

An original art pass that keeps the road graph, spawn, vehicle, renderer, and control flow. It is intended to add readability and character close to the camera without filling every street with unique materials and draw calls.

- **Foundry:** copper gate and industrial frontage with loading bays, corrugation and individual door ribs. Amber lamps, center and shoulder paint, tire lanes and inset drains.
- **Meridian Gardens:** greener low-rise façades with planted seating and pedestrian fixtures.
- **Neon Exchange:** pink/cyan storefront lighting, stepped silhouettes, pilasters, and a stepped signal spire with an illuminated crown.
- **Canalworks:** moving water, articulated bridge trusses, quay bollards and maintenance cranes. Bridge 03 gets its own lighting and portal.
- **Skyline Heights:** cool crown and glazing treatments, skyline wayfinding and the elevated road approach.

## Asset and performance notes

- `tools/art/build_city_surfaces.py` creates a seeded tileable 512-square RGBA texture: grit, patch tone, wall mottling, roughness. The asphalt and stone shaders share the same texture; generated mipmaps reduce shimmer. The water uses three analytic ripples rather than water reflections, a second camera or screen reads.
- Distant shapes and collision are still resident. High-frequency facade/storefront/street detail uses existing streamed per-block MultiMesh groups. Materials and the box mesh are shared by style. Running lamps are unshaded surfaces, not hundreds of dynamic lights or transparent decals.
- Hero gates and canal trusses use immutable batches. The dusk key light uses the existing sun node; the Yardbird and HUD use the baseline assets.
- Studio stills are rendered from the procedural city scene's transforms in Blender. They are art previews, not footage or a GPU benchmark from the Android APK.
