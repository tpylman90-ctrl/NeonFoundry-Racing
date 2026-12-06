# Afterdark City | Android preview 17

The design target is to identify where you are at driving speed, not to reproduce Bayview.

| Research | Applied in Neon Foundry |
| --- | --- |
| [EA's 2004 Underground 2 announcement](https://www.nintendoworldreport.com/pr/9517/need-for-speed-underground-2-announced) describes a free-roaming city with five distinct neighborhoods and exploration to find shops. | Give each existing district a recognizable landmark, palette and silhouette. Keep the actual shops on the map with visible entrances and the existing free-walk rooms. |
| [Bethesda's Fallout 4 modular level-design talk](https://www.gdcvault.com/play/1022930/-Fallout-4-s-Modular) uses kits to produce environments at scale. | Build twelve original prop/architecture families with five geometry-and-color variations. Assemble them into authored roadside scenes and reuse the small modules on ordinary blocks. |
| [Playground Games on Forza Horizon 5's biomes](https://forza.net/news/exploring-forza-horizon-5-biomes-and-seasons) describes designing distinct regional identities. | The switch in mood between districts is deliberate: industrial copper, green/amber gardens, pink-violet market, cyan freight, ice-blue ridge. |
| [Godot MultiMesh optimization](https://docs.godotengine.org/en/stable/tutorials/performance/using_multimesh.html) notes the high throughput of instancing and its all-or-none culling tradeoff. | Group instances by asset and active city cell, rather than one globally visible group per model. Solid and emissive surfaces are shared. |

## The play route

1. **Press Row**: copper portal and machine-yard storefronts.
2. **Meridian Terrace**: green and pale-amber public shelters and seats.
3. **Signal Arcade**: violet storefronts, magenta reflected signage and the largest damp patch.
4. **Quay 03**: steel cargo storefronts and teal spill near Canalworks.
5. **Ridge Terminal**: cool-blue mast lights and the tall north-loop marker.

Night is the default. The existing **Look: Night / Original** control is still available for comparison. The signed build uses the same package and signing key as v16. No new roads, banking, or economy changes. This is original art and layout; no EA models, textures, audio, or logos are included.

## Mobile implementation

- **60 original mesh modules**, 20,208 source triangles in the five export packs. 185 placements, all 60 modules used. Large hero groups are authored once per district; small props repeat only within cell streaming. Test cap: 12 kit groups in any cell.
- CPU-generated 1024-square color/wetness atlas drives static road glare, diffuse bounce onto walls, and stylized canal reflections. The asphalt retains photo scan detail. None of these effects creates a Light3D, a real-time shadow, or a planar reflection pass for the new city props. The existing craft headlamp is unchanged.
- The existing 14 CC0 street models and nine CC0 district scans are retained, not replaced.
- Roadside collision is unchanged. New meshes are decoration with road/setback guards, not new drivable surfaces.
- Tests check all 49 intersections, stream residency, entry/purchases, and geometry budgets. The render review uses the actual Godot Compatibility renderer. No physical Android FPS result is implied.

## Rebuild the art

```sh
blender -b --python-exit-code 1 --python tools/art/build_afterdark_kit.py -- /tmp/afterdark-art
python tools/art/bake_afterdark_circuit.py assets/city/afterdark
blender -b /tmp/afterdark-art/Afterdark_City_Kit.blend --python-exit-code 1 --python tools/art/collect_afterdark_library.py -- /tmp/Foundry-Master-Library.blend
```

Copy the five rebuilt district GLBs and asset index from the authoring output into the game only after verification. The master Blender library consolidates this pass and previous street and shop props as reusable, marked collections; the ZIP includes the asset index and source receipts. The material assets in that library reconstruct a PBR node setup from the game's tinted scans.
