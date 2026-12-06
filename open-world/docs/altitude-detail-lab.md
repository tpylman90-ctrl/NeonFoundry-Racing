# Altitude detail lab (v55)

Separate Free Drive APK based on v54, with Depot's Stock/Staged stream test
unchanged. **Detail: Stock** is the baseline and default. **Detail: Adaptive**
sets 3D visibility ranges on named Metro decoration batches by height above
the ground. It does not change map tile size, the number of streamed tiles,
horizon/camera distance, physics, texture resolution, or lighting. It does not
fix remaining CPU spikes in building or road generation.

| Metro batch | Ground | Low Air | Full Flight |
|---|---:|---:|---:|
| Planted verges and fixtures | 240 m | 305 m | 195 m |
| Street-level reveals and furnishings | 255 m | 310 m | 225 m |
| Neighborhood props | 220 m | 295 m | 180 m |
| Freight doors | 255 m | 295 m | 225 m |
| Opaque glazing | Stock | Stock | 650 m |

Distances are measured from the current camera to each batch's bounds center,
with a 24 m hysteresis margin. Low Air enters at 14 m and drops to Ground
at 9 m; Full Flight enters at 36 m and drops to Low Air at 30 m. Ground is
always used when landed. The full building shells, landmarks, silhouette,
roads, road paint, bridges, terrain, water, existing tree LODs and collision
are kept. Compatibility uses distance hysteresis, not a smooth alpha fade.

Compare Stock and Adaptive on the same Metro street, then at the same flight
height (for example 80 m above ground). Leave Stream, City Kit, Look and the
camera unchanged. Note draw calls, frame-time statistics and visible popping;
don't compare ground versus flight as the A/B. For the Depot restart controls,
both Detail and Stream choices carry over while the tile cache starts fresh.

Headless tests check reversible ranges, altitude hysteresis, collision/
residency invariants and fresh/recycled tiles. JSON includes coarse tile-center
estimates outside each range plus margin, not rendered draw counts or GPU FPS.
