# Foundry City / walk-in shops

Pull the craft into a gold-outlined parking bay beside a store and slow to a crawl. **Park & exit craft** appears when you are inside the bay. The craft stays there. Walk along the markers through the illuminated door, then follow the floor stripe to the **Service Counter** to browse. Close the shop menu to keep walking around. Use **Exit to parking** at the door, then walk back to the parked craft and board it normally. The courier still works as a roadside interaction at Ion Service.

| Interior | Landmark and product displays |
| --- | --- |
| Talon Motors | A lit showroom plinth with a full-scale Kite S2, aluminum wall ribs and product lighting. |
| Forge Dynamics | Twin hydraulic lift, six-fin drive cutaway, tool cart and parts racks. |
| Prism Finish | Walk-by finishing cell, orchid display craft and finish samples. |
| Bay & Beam | Walkable furnishings showroom with two-tiered display areas, bench, décor samples and lit shelving. |

Rooms are isolated behind their doors in the same scene, not seamless frontages. The town and parked craft are retained when a door hides the exterior; collision primitives are separate from the art. Only one shop interior is built at a time and it is released on exit. Existing wallet, purchase, paint and upgrade saves are unchanged. 

## Reusable asset library

The original fixtures are in `assets/interiors/library/`: `Service_Counter`, `Counter_Console`, `Showroom_Plinth`, `Twin_Rail_Lift`, `Mechanic_Cart`, `Finish_Library`, `Display_Shelf`, `Transit_Bench`, and `Atrium_Planter`. Each is a standalone GLB with a floor-centered origin, opaque physically based materials, and no embedded collision. Place instances through `scripts/market/shop_interior.gd`; it specifies walkable aisle layout and simple collider dimensions. Rebuild the library from original geometry with:
```sh
blender -b -P tools/art/build_shop_fixtures.py -- assets/interiors/library
```

The integrated test starts with zero credits and walks from bay to door to counter and back, rejects road purchases, drives the scripted courier checkpoints, buys/equips/paints the Kite, places garage décor, and checks the persisted save. Desktop Godot captures come from the game scene rather than Blender. Measure Android frame pacing separately.
