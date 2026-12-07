# Townships v67

The new places use three real Texas city references, not copied building art or layouts.

| In-game area | Approach | Design and reference |
|---|---|---|
| **WH and WE · West Hollow** | West Hollow County Lane | Seven cottages with individual porch, driveway and roof treatments, a planted back lane, an elementary school with wings, covered entry, marked drop-off and a fenced playground. The relationship between homes and streets draws on [McKinney’s residential walking tour](https://www.mckinneytexas.org/357/Walking-Tours). |
| **PF · Prairie Ridge Farm** | Prairie Market Road | Working barn, smaller utility shed, grain bins, stacked bales, fenced field and rows that follow the existing terrain. |
| **CW and RS · Stockyard** | South Yard Service Loop and Rail Belt Arterial | Cable works with production hall, exhaust stacks, dock frontage and outdoor cable reels; separate three-shop frontage for workers. The proximity of working buildings to commercial streets draws on [Fort Worth’s Stockyards district](https://www.fortworthtexas.gov/departments/development-services/historic-preservation/historic-stockyards). |
| **MS and MC · Mill Creek** | Mill Creek Village Lane | Four signed shop fronts, stone fountain, shade trees, benches and a play area around a small public square; separate school with library, field house and its own playground. The square borrows McKinney’s small storefront rhythm, while the walkable park draws on [Denton’s Quakertown Park](https://www.cityofdenton.com/facilities/facility/details/Quakertown-Park-23). |

Every site has a signed minimap pin, a connected gravel approach and a place to park. Use **Park & Exit** to walk around outdoors, then return to the craft to get back in. The civic, industrial and shop interiors are not accessible. Fountain jets are modeled accents, not dynamic particle effects. The new buildings retain their roof silhouettes in horizon tiles; opaque glazing, detailed props and walkable terrain collision are localized. No new dynamic lights or new texture downloads. The renderer, world streaming budget, racing and opening storyline are unchanged.

## Checks
`townships_smoke` checks the seven approaches, near and horizon scene composition, and dry grades. `townships_drive_smoke` drives the same approaches with the Exotic Free Drive touch throttle, checks stopping, dismounting, walking and reboarding. These are Godot headless checks, not an Android graphics or frame-rate measurement.
