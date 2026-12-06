# Hollow Creek Roadside Vol. 01

12 asset families in 13 standalone GLBs. The guardrail terminal and its repeatable straight are separate files.

## Placement

Drag a `.tscn` into a Godot 4 scene for the model and collision. The `Visual` and `Collision` nodes are siblings. Use the GLBs alone for visual-only placement. To install the set into another Godot project, copy this directory with the GLBs beside the scenes. Scene paths are relative. Collision uses the default static layer. Adjust it in your scene if your project allocates separate prop layers.

Units are meters. Godot +Y is up and +Z is the front. Ground origins are at grade, with the porch at its rear threshold, the dock at its rear wall line, and the gantry centered on the road. A GLB containing movable components has separate mesh nodes. When adjusting the driveway pair or the lift module in a local copy of the scene, move or remove the associated collision shape as well.

- **Hollow Creek Lane** is 11.5 m wide in the v44 source. Place the park sign on the verge.
- **Guardrail** shares a ground-level seam at the origin. Place the terminal and first straight at the same transform. Duplicate straights at +3.81 m along local X. +Z faces traffic. The terminal extends in −X. The selected shoulder offset is at least 0.60 m outside a 7.50 m paved road bed.
- **Culvert** has an approximately 1.11 m clear bore and points +Z into the ditch. The cut in the terrain is placed separately.
- **Driveway markers** fit a 3.60 m driveway and reflect in both directions. Their respective mesh and collision offsets are ±1.836 m.
- **Loading dock** has approximately 3.13 m horizontal clearance at the bumpers and 3.72 m below the curtain. Set it against the warehouse face.
- **Timing gantry** spans a 7.50 m road bed with two 3.75 m lanes. There is 9.00 m between footing edges and 5.25 m specified clearance under timing equipment. The pair of piers and the timing span have separate pivots. Display faces show a powered-down state.

## File roster

[Manifest JSON](manifest.json) lists full-precision bounds, finish names, texture dimensions, collision counts, marker positions and placement guidance. All GLBs have one opaque material slot, with an embedded atlas containing base color, tangent-space normal and packed occlusion/roughness/metallic textures.

| GLB | Width × height × depth (m) | Triangles | Collision boxes |
| --- | ---: | ---: | ---: |
| [mailbox_cluster.glb](mailbox_cluster.glb) | 1.94 × 1.20 × 0.57 | 1,600 | 3 |
| [utility_pedestal.glb](utility_pedestal.glb) | 0.52 × 0.95 × 0.44 | 780 | 1 |
| [concrete_porch.glb](concrete_porch.glb) | 1.85 × 1.58 × 2.28 | 2,704 | 18 |
| [park_entrance_sign.glb](park_entrance_sign.glb) | 3.02 × 2.23 × 0.32 | 736 | 3 |
| [culvert_headwall.glb](culvert_headwall.glb) | 3.02 × 1.47 × 1.90 | 3,640 | 10 |
| [guardrail_terminal.glb](guardrail_terminal.glb) | 2.81 × 0.84 × 0.60 | 1,276 | 5 |
| [guardrail_section.glb](guardrail_section.glb) | 3.81 × 0.84 × 0.33 | 1,012 | 3 |
| [driveway_marker_pair.glb](driveway_marker_pair.glb) | 3.77 × 0.94 × 0.10 | 1,000 | 2 |
| [salvage_parts_pallet.glb](salvage_parts_pallet.glb) | 1.22 × 0.68 × 1.03 | 3,464 | 3 |
| [rolling_tool_chest.glb](rolling_tool_chest.glb) | 1.22 × 0.98 × 0.61 | 3,068 | 2 |
| [hover_lift_module_cradle.glb](hover_lift_module_cradle.glb) | 1.78 × 0.98 × 1.21 | 3,992 | 2 |
| [forge_loading_dock_shelter.glb](forge_loading_dock_shelter.glb) | 4.67 × 4.65 × 2.00 | 3,776 | 6 |
| [forge_timing_gantry.glb](forge_timing_gantry.glb) | 10.60 × 6.63 × 1.17 | 7,292 | 7 |

## Source and license

[Editable Blender scripts and contact sheet](../../../../art/environments/hollow_creek_roadside_vol_01/) are in this repository. The original meshes, baked artwork, textures, scripts and contact sheet are provided under [CC0 1.0](LICENSE-CC0-1.0.txt). Baked lettering uses [Liberation Fonts](https://github.com/liberationfonts/liberation-fonts) (SIL OFL 1.1, Google and Red Hat). The generator uses the installed fonts. The kit contains no font files.

Godot 4.7.2 imported and instantiated all scenes. Android device performance has not been measured.
