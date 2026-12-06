# Foundry Press Row

The opening stretch is now one authored environment rather than two generated roadside blocks. It runs from the garage exit toward the first main junction. The rest of Foundry City remains the earlier streaming map.

- South Portal: sculpted, canted steel and concrete gate with readable 3D typography and an unobstructed 20 m roadway.
- Refractory Hall: terraced industrial façade, roof clerestories, ribbed dock shutters, inset lighting and utility runs.
- Press 01: chamfered tower with a lit crown, process tanks, pipe bridge, and street-level fittings, curbs and wayfinding.
- One static Blender-authored GLB, 17,773 triangles, 12 opaque material surfaces, four tileable 256² base-color images and no added dynamic lights. Keep coarse collision separate from façade trim. Two generated city blocks cede their street frontage to the authored mesh; the road graph and vehicle remain intact.

Rebuild:
```sh
blender -b -P tools/art/build_press_row.py -- assets/city/press
```
The viewport review job captures the actual garage scene through the playable cockpit and chase cameras using desktop Godot Compatibility/Mesa, not Blender. This is a visual regression check, not a mobile FPS benchmark.
