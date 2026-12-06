# Foundry City / Shop detail pass

The four interiors and storefronts are still the same park, exit, enter, browse, and return destinations. This pass changes the art and staging, not prices, navigation, or the save format.

| Shop | Read from the street | Read from the doorway | Read up close |
| --- | --- | --- | --- |
| Talon | Floating delivery canopy and angled alloy fins | Cool terrazzo and suspended lights frame the Kite plinth | Prototype wing display, model placard and stitched delivery settee |
| Forge | Louver banks and capped copper risers | Amber task lighting and caution-banded service lane | Guarded bench dyno, load display, and exposed conduit |
| Prism | Tinted preview panels in a stepped spectrum | Neutral checking light across the orchid sample craft | Shaped door molds and labeled mixing station |
| Bay & Beam | Walnut shade slats and planted retail frontage | Staggered warm timber boards and a fully staged reading corner | Opal task lamp, finish drawers, and swatch wall |

## Source and mobile cost

Seven original Blender-authored props in `assets/interiors/signature`; they are metre-scale with a floor pivot and +Z customer side. Rebuild with `blender -b -P tools/art/build_signature_props.py -- assets/interiors/signature`. Total 3,408 triangles across the seven props, with at most two signature props live in any one room. Small architectural shapes, wayfinding, and faux light fixtures render in grouped instance batches. Colliders are simple boxes and the room still uses unshadowed fixture lighting. Phone performance has not been benchmarked.

Review capture: 4 exterior approaches, 4 interiors from the door, 4 prop close-ups, and 1 counter. Use `market_smoke.gd` for the paid-with-in-game-currency walkthrough and reload regression.
