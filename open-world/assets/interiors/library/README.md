# Foundry Interior Kit

Nine original, floor-origin GLBs for walk-in market interiors. Each uses metres, Godot +Y up, opaque PBR materials, and no embedded collision. The front of a facing fixture points toward +Z in Godot. Stage and placement collisions are deliberately added by the game scene, not baked into these reusable models.

| GLB | Use |
| --- | --- |
| Service_Counter | Ribbed reception point, ivory top, wood leading edge |
| Counter_Console | Angled display terminal and compact keyboard |
| Showroom_Plinth | Oval stepped stage with a lit safety rim |
| Twin_Rail_Lift | Service rails, ramps and visible cross braces |
| Mechanic_Cart | Castors, turned handles, drawers and worktop tools |
| Finish_Library | Six rounded physical paint samples and backlights |
| Display_Shelf | Braced four-tier product rack with separate totes |
| Transit_Bench | Bronze-edged seating and angled steel frame |
| Atrium_Planter | Tapered steel pot and low-poly foliage |

Original generation source: `tools/art/build_shop_fixtures.py`. Gameplay placements: `scripts/market/shop_interior.gd`. See `docs/walk-in-shops.md` for the parking and door flow.
