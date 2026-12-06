# Market districts preview

| Shop | Street-facing stocking | Walk-in departments |
|---|---|---|
| Talon Motors | Hover-module demonstration | Actual Kite S2 showroom, exposed hover-module samples, trim consultation and delivery kiosk |
| Forge Dynamics | Pressure-supply trolley | Working shop display, labelled spares rack, guarded dyno, test terminal and upgrade rates |
| Prism Finish | Curved paint specimens | Neutral-light paint cell, can library, finished curves, weigh station and three catalog prices |
| Bay & Beam | Opal lamp sample | Furnished garage display, stocked shelves and collection counter from the previous preview |

Nine original Blender assets; each has a metre-scale floor pivot, bevelled shapes, and a small opaque palette. Source: `tools/art/build_market_fittings.py`. Desktop reviews show real Godot cameras. All shops retain pre-baked lighting, including the updated dressing. No new realtime light nodes or changes to player progress.

## Wayfinding

A catalog location is the road centerline at the site, not the storefront. The old map placed all shop badges to the right, even for Forge and Prism, which sit to the left when looking along map +Z. Badges now draw a leader to the actual gold parking bay and extend outward on the proper side. Bay & Beam’s badge stays on the canal bank, not over the water. A test checks all four bay anchors and their signed side, then three lanes of real collision from each road approach before driving and walking the normal park-enter-shop-return flow. The store buildings and doors have not been moved.
