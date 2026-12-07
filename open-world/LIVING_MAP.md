# Living Map · Westwood & Mill Creek

Android preview 63. It updates the same signed preview package as v62. This branch keeps the renderer, controller and cache configuration unchanged.

- **Westwood Forest Drive:** ~895 m of county gravel road linking the Outer Metro Loop and the FORGE Proving Access junction. A separate tested gravel entrance leads to the ranger post. Planting is denser inside the protected woodland, reserving the vistas and immediate roadside.
- **Wetland Station Lane:** ~723 m leaving and rejoining Mill Creek Road, with a gravel entrance to a field station. Three irregular shallow pools, willow/birch, sedge and cattails sit off the road. The existing Trinity, lake and ocean routes remain.
- **Crown and Ironworks:** Market Court and four connected gravel storefront drives, a connected Crown Preparatory approach, and a loading gate from Ironworks Drive.
- **View scales:** aerial tiles carry colored low-poly canopy batches; near tiles carry existing tree models, plus a close floor layer of original library plants, reeds, rocks and fallen timber. Geometry is instanced; the additional vegetation casts no dynamic shadows.

Try the **Westwood Forest** and **Mill Creek Wetlands** map pins in Free Drive. Make one pass above the canopy, then stop below it and circle low near the ranger post or field station. This pass was checked headlessly for road joins, grades, stream-in and mesh presence, not for final Android appearance or frame rate.

## v64 · Elm Reservoir waterfront
- **EM, Elm East Marina:** Gravel access from Elm Reservoir Drive, parking, a service shed, planted banks, timber walkway, floating docks, three moored boats and channel markers. A graded cove joins the existing reservoir without regrading through roads.
- **EO, North Elm Overlook:** Separate gravel access from Oak Prairie North, picnic shelter, a short timber path and benches above the reservoir. Both stops keep simple silhouettes on the horizon; small fittings and planted detail show nearby.
- Road joins, grades, cove depth, horizon and near residency, and the Android-compatible export can be checked without a display. Inspect phone visuals over water and in a slow pass around the dock; desktop headless checks do not measure those.

## v66 · Roadside Districts
New places to pull off and explore, placed along existing roads instead of adding disconnected building clusters:

- **PO, Prairie Orchard Stand:** Roadside produce shed with a covered stall, wooden bins and planted orchard rows. Connected to Prairie Orchard Way.
- **QH, Quarry Hills Scale:** County weigh station, grated platform, scale display tower and three sorted aggregate bays. Connected to Quarry Hills Road.
- **DT, Red Dune Travel Stop:** Desert service building, canopy, charging pedestals and a gravel turnout. Connected to Red Dune Scenic Loop. Decorative, not a shop or charging mechanic.
- **Hollow Creek:** Replaced the park arrival sign, added mailbox and utility fixtures, and dressed the salvage yard and bay with a parts pallet and rolling cabinet. No changes to the opening objectives, salvage items or craft spawn. Elm Bend keeps its own sign.

The travel stops use navigable gravel approaches, visible parking, opaque building shells, and separate horizon silhouettes. Fine fixtures and colliders load only on the near tile. No new real-time lights, streaming limits, or camera changes. Farm and quarry views intentionally leave fields and working land between buildings.

Five CC0 model/scene pairs came from [Hollow Creek Roadside Vol. 01](https://github.com/tpylman90-ctrl/NeonFoundry-Racing/tree/7eefb2dc7ebe1ca416de2a03180c35db203044c3/game/assets/environments/hollow_creek_roadside_vol_01). Retain the license and relative GLB/scene pairing. Check v66 with `roadside_districts_smoke`, `roadside_districts_drive_smoke` and `hollow_creek_smoke`. Phone visuals and performance are separate from headless validation.

### Park and explore + service work
Stop in the new gravel bays and choose **Park & Exit** to walk around, including in Exotic Free Drive. Return to the craft to reboard. On a profile with the prologue complete, bring a Dunbar Yard Tug, Dock Runner or Shift Boss to the orchard to take a pump-seal crate to the quarry. This first service job is untimed, optional and repeatable; unload at Quarry Hills for 260 credits. The cargo is session-only, but the earned credits persist through the existing profile saves. There's no new race requirement or forced side quest. Check dismount, reboarding, vehicle eligibility and reward with `service_jobs_smoke`.
