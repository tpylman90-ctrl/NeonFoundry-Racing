# Cityform | Android preview 18

This pass rebuilds the buildings behind the street dressing. It does not extend the city limits or add new streets: the 13.09 km connected road graph, bridges, shop entrances, and garage route remain intact.

- **182 building placements, 40 original profiles**, with different silhouettes, tall and low forms, window rhythms and rooftop equipment. All 40 are used in the playable map.
- **59 low streetwall infills** add human-scale frontage between the old setbacks and the roads. The 5 signature buildings have scenery unique to each lot: roof-flue bridge at Copper Pattern Works, glass wings at Palm Conservatory, an offset tower and animated-looking static signal ribbon at Signal Media, a crane structure at Depot Crane Workshop, and a trussed crown on North Loop Spire.
- **120 Blender assets** in the new collection pack: 40 whole buildings, 40 ground-level façade bay assemblies, and 40 roof assemblies. They are authored in real units and export from the game recipes, separate from the previous 123-asset master library. Exported meshes have editable paint, trim, glazing, and emissive materials.
- Window bands and skyline silhouettes stay resident, combined by cell. Close cornices, louvers and other exterior trim use the existing streaming layer. The faux sky tint on the glass is an inexpensive shader; no planar reflection pass or new live street lights were added.
- Scene collisions use simple massing footprints, with setbacks checked against the original street graph, canal and shop envelopes. Individual decorative trims and arbitrary exterior corners are not separate colliders.
- The tuned 178 km/h scripted route crossed 24 block boundaries with zero late activations. Peak was 10 of 36 detail blocks and 714 trim/sign instances in any individual block. These numbers are not a physical Android FPS benchmark.

## Authoring the Blender file

From the repository, import Godot once and run:
```sh
FOUNDRY_ARCH_OUT=/tmp/foundry-architecture-recipes.json godot --headless --script res://tests/architecture_export.gd
blender -b --python-exit-code 1 --python tools/art/build_architecture_library.py -- /tmp/foundry-architecture-recipes.json /tmp/Foundry-Cityform-Architecture.blend
```

Open **Asset Browser → Current File** in Blender. The same source of truth (`scripts/world/city_architecture.gd`) controls the shapes used at runtime. Existing street paint scans and the Afterdark lighting atlas carry across to the new exterior geometry in Godot.
