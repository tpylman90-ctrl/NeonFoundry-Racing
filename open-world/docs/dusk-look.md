# Press Row to Neon Exchange / Dusk comparison

**Look: Dusk** is the initial presentation. Tap it (G on desktop) to switch to the previous look without stopping, resetting the vehicle, moving the camera, or changing the roads. The prior geometry, materials and visible driving controls remain in both modes. The new props and their small off-road colliders, local light and dusk materials only appear in Dusk.

- Start at the garage, take the straight boulevard out through Press Row, and continue through Neon Exchange. The A/B cameras capture the pipe bridge, Ion Service court and Exchange transit. Ride the same path in both modes.
- New original 4,673-triangle, ten-surface Blender kit: charge canopies, ribbed kiosk cooling, exposed cabling, transit canopy and a parked capsule with segmented glazing and running lights. Packed in one GLB; asphalt/stone textures remain shared.
- One 256×1024 offline-authored road field maps warm/cool lamp pools, underpass occlusion and patches of sheen; no real-time bounce or wet-road screen reflections. Three static, unshadowed fixtures and one unshadowed spotlight light the nearby forms and road. A once-updated reflection probe is restricted to the Yardbird layer. Procedural sky and directional light represent dusk.
- During free drive the HUD gives render-interval p95 after sampling at least 60 frames; it discards the first 24 frames after a look switch. This is displayed frame pacing, not a GPU profiler. Compare matched routes after warming up both modes; 60 FPS gives a 16.7 ms frame budget.

Run the existing touch/road regressions and the GitHub A/B screen capture before handoff. Mesa desktop screenshots show the actual Godot scene, not phone thermals or FPS.

Scripts: `tools/art/build_dusk_props.py` (Blender); `tools/art/bake_dusk_road_field.py` (Python, NumPy, Pillow).
