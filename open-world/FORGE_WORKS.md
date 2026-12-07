# FORGE Works · Factory Campus

Version 65 of the existing Android preview. **FG** is the original factory marker. No progression changes: Hollow Creek still supplies the first FORGE 07 and the proving range remains separate.

## Reference and original design

The real-world reference is [Porsche Leipzig's factory overview](https://www.porsche-leipzig.com/en/production/factory-leipzig-overview/) and [its visitor and deliveries gate map](https://www.porsche-leipzig.com/fileadmin/user_upload/Werksabholung_ENWW_Web.pdf#page=20). The FORGE interpretation follows the separation of public and freight access and the progression from body work through finish, assembly, and QA. The buildings, layout measurements, colors and branding are original FORGE, not copies of Porsche assets.

- **Gate 1 / Visitor Court.** Marked parking, landscaped walk and a custom beveled Blender pavilion with a raised roof lantern. The exterior display presents a bare P07 lift-frame study and a Hollow Creek surplus-program placard. The visitor pavilion has opaque glazing; it is not a new enterable shop.
- **Gate 2 / Freight.** A separate entrance, operating yard, numbered load bays, parked delivery trucks, pallets and a parked forklift, with no crosswalk through the delivery lane.
- **Production flow.** Body systems, surface finish, final assembly and end-of-line QA read as different buildings. Enclosed transfer bridges, skylights, duct banks, roof seams and calibration stands show the plant's logic from ground or flight.
- **Pilot shop.** P07 has an independent spur off the internal spine. Its aged materials and markings distinguish the early development area from the modern plant.
- **Mobile scope.** Distant geometry is simplified. Small fittings are cut off with distance; the lamp strips are self-lit instead of additional dynamic lights. No renderer, craft physics, or cache-budget changes.

## Repeatable assets and checks

The original pavilion is tracked at `assets/city/forge_factory/FORGE_Visitor_Pavilion.glb`; the authored generator is `tools/build_forge_pavilion.py` (Blender background mode). The in-game campus dress is defined in `scripts/world/forge_campus.gd`. No third-party geometry or textures were added.

`forge_campus_smoke` checks road connections, grades, and near/horizon geometry. `forge_campus_drive_smoke` drives the four approaches through the touch-preview scene. `hollow_creek_smoke` checks the original start and progression. A Blender placement review is not an Android render or FPS measurement.
