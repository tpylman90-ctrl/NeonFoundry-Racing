# Rally Terrain v69

This pass builds ground to explore before the rally fleet arrives. It does not add or alter craft, landing gear, damage, or controls.

| Pin | Terrain |
|---|---|
| **IC · Ironcap Escarpment** | Shale benches split by runoff cuts, fractured outcrops, scree and low scrub. |
| **CB · Copper Basin** | Wind-shaped orange dunes, a broad shallow pan, exposed sandstone and yucca. |
| **JH · Juniper Chalk Hills** | Grass shelves and pale broken rock along a meandering erosion cut. |

World shapes are shared between the analytical driving height and terrain mesh. Paved roads and their shoulders fade out the new relief. Local near tiles use the finer mesh and collision; horizon tiles retain the major shapes without collision or the fine scatter. A portable, original CC0 texture packs shale, sand ripples, loam and fine grain into one lookup, distance-gated in the three regions. Nearby formations use the project's existing sediment material. No new lights or terrain effects elsewhere in the city.

Validation: headless checks cover protected road samples, streamed geometry, collision on representative gentler footholds, and near/far boundaries. The actual fragment bodies also link on a Mesa GLES3 software driver; this is not an Android render/performance measurement. These are promising places to test the future gear, not landing restrictions or certification that every slope admits a landing.
