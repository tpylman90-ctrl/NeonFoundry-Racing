# Neon Foundry Racing | World asset library

Original art for the Android open-world hover racer, stored independently of the playable map.
This branch is an asset library: no garage/shop logic, progression, traffic, or build settings change here.

| Batch | Designs | What's in it | Runtime import |
| --- | ---: | --- | --- |
| [01 Story Locations](01-story-locations/) | 71 | Hollow Creek and county roads, salvage garage, FORGE proving grounds, and town fixtures | Textured standalone GLBs under `glb/`. |
| [02 Streets, Shops & Landmarks](02-streets-shops-landmarks/) | 58 | Four shop fronts, town blocks, public buildings, freight landmarks, Elm shore plus 25 separate LOD1 files | Copy `models/` intact, including `models/atlas/`. |
| [03 World Edges](03-world-edges/) | 32 | Modular road edges, residential yards, riverbanks, and roadside scenery | Standalone GLBs with simple opaque materials. |
| [04 Tideglass Promenade](04-tideglass-promenade/) | 28 | Original streamline waterfront exteriors, night accents, furniture, a street layout, and 10 separate LOD1 files | Keep models and their adjacent shared atlas together. |
| [05 Surface Library](05-surface-library/) | 36 materials | Roads, terrain, concrete, facades, roofs and workshop PBR; shared budget/detail presets | Keep 512 px defaults; opt in to the eight 1024 px detail sets only where needed. |

Use each batch's manifest to choose the exact GLB, and its location/usage notes to place it. Grounded pivots use meters, Godot Y-up and +Z as the front. Lighter distance files are optional companions, not new designs or automatically active. Build gameplay colliders and actual shop interiors/triggers separately. The original hand-authored source, layout suggestions, and import records are included. For road surfaces and nature work already in the playable map, use the saved game source rather than importing an entire art batch blindly.

The earlier [Hollow Creek roadside pack](https://github.com/tpylman90-ctrl/NeonFoundry-Racing/tree/assets/hollow-creek-roadside-vol-01) and older independent asset branches were not modified.

These are original project assets using no external 3D models or textures. Existing project license and distribution decisions apply; this branch does not choose a new repository-wide license.
