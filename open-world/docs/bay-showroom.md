# Bay & Beam retail preview

From Canal Road, park at Bay & Beam and enter. The inventory and prices have not changed. The store now separates stocked hardware and finish swatches, a fitted tool-wall workbench, a light-up pad display, a staged lounge, plinths, and fulfillment. The actual four décor SKUs share their visuals with the garage generator. You buy at the same counter; the product signs read prices from the catalog. The tall stock is at the perimeter and the low sample island does not block the main route.

Six opaque, original Blender fixtures are authored in `tools/art/build_bay_retail.py` and imported from `assets/interiors/bay_retail`. They contain 5,696 triangles in total before placement; the 2,232-triangle stocked hardware run is placed twice. Labels, product details, architecture and shelf lights reuse the existing batch renderers. The checkout and main aisle get separate geometry from surrounding stock.

## Lighting

No live lights are created for any walk-in shop. `tools/art/bake_shop_illumination.py` generates four compact offline irradiance maps with soft static occlusion. Each map holds four height bands sampled by the opaque room, floor and prop materials. Lit signs remain emissive. This is a project-specific bake for runtime-built rooms, not Godot's editor LightmapGI. It does not cast dynamic shadows.

Outside, Ion Service and the Exchange kit now use the existing baked dusk field instead of three fixed omni lamps. The moving craft projector and sun remain real-time. The home garage's ten fill lamps are only enabled in the garage/apron area, with a small hysteresis margin, and never enabled during a shop visit. There is no claim about Android FPS until measured on a phone.
