# Neon Foundry World Edges | Batch 03

**32 original, one-surface GLB models** for the in-between spaces of the Android map.
They use geometry and tiny opaque palette textures embedded in each GLB, with no external textures, lights or
effects. This keeps the kit light and lets Godot render the supplied weathered
color variation without large repetitive textures. There is no gameplay code,
collision, or change to the playable level.

| Set | Includes |
| --- | --- |
| Road edges (8) | Straight and rounded curbs, inside and outside corners, curb cut, apron, gravel shoulder, storm drain, tactile ramp |
| Residential yards (8) | Repeatable split rails and corner, privacy panel, double gate, garden border, mown verge, yard meter, hedge |
| Riverbanks (8) | Riprap, exposed bank wedge, reed shelf, wire gabion, twin-outlet headwall, footbridge, water-level gauge, silt fence |
| Roadside (8) | Turnout marker, delineators, rural waiting pad, sandbags, bollards, open service barrier, lane notice board, pullout stops |

## Placement

Import any GLB directly into a Godot project. Units are meters, +Y is up, and most
props face +Z. Origins are centered in XZ at the bottom of each model. Turn and
bury edge props to match the terrain rather than flattening the terrain under them.
Use simple colliders only where appropriate. No assets should be placed over a
race lane by default.

- Straight and driveway-cut curbs share a 4.0 m repeat along X, 0.34 m depth and
  0.17 m height. Put adjacent node centers 4 m apart at the same elevation.
- Quarter-circle curbs share a 1.75 m centerline radius. For the supplied +X/+Z
  quadrant, align a straight curb to either corner port: local XZ
  (-0.96, 0.79) along X or (0.79, -0.96) along Z. Rotate the rest of the
  assembly together when fitting a different road direction.
- The centerline distance between split-rail posts is 2.4 m. The straight piece
  includes both posts. If used as a repeated run, coincident posts can be removed
  when combining meshes; the corner already shares its middle post internally.
- Riverbank props and gradient wedges are visual modules. Keep water height,
  collision and existing bridge-deck routing in the level.

The catalog.json manifest lists IDs, dimensions, triangle counts, SHA-256 hashes,
and placement notes. The source/build.py generator regenerates each GLB using
Python stdlib. The source/check.gd validator checks headless Godot imports and
common curb dimensions; copy models/, catalog.json and the test script to a
clean Godot project, import, then run godot --headless --script res://check.gd.

Original art for Neon Foundry Racing. No marketplace files or external textures.
