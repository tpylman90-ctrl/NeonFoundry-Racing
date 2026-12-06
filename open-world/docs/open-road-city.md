# Foundry City / Open Road 01

Android free-drive prototype, retaining Yardbird, the starter garage, touch controls, collision and camera pivots. It is a finite city with a free choice of public routes, not the old prescribed practice loop.

## City plan

| Area | Character | Readable marker |
| --- | --- | --- |
| Foundry | Low industrial shops and broad garage boulevard | Foundry 01 sign at the mouth of the bay |
| Meridian Gardens | Low green blocks, paved paths and park lots | Green street signs |
| Neon Exchange | Tall stepped blocks with purple storefront bands | Tall Exchange beacon |
| Canalworks | Warehouses, paired quays and five crossings | Teal water and bridge edges |
| Skyline Heights | Taller rooflines and north perimeter road | Blue-gray crowns |

The playable junction grid spans 1,075 × 1,082 m, excluding the apron. It has 49 public intersections and 74 graph links including the garage exit (13.09 km of distinct road centerline). The west skyway climbs 14 m and descends before the next junction. It is an elevated route, not a stacked, two-level interchange. This preview does not include traffic AI or final authored landmarks.

## Production approach

- **One layout source.** The road graph in `city_layout.gd` drives the actual roadway and minimap. Move or remove an edge in one place. Junctions and straight connections share explicit geometry boundaries.
- **Keep the cheap layer resident.** The pavement, critical collision, land/water and inexpensive distant buildings are always present. A late detail cell can never remove the road or a building collider.
- **Stream detail, not the map.** The next 1.6 seconds of motion guide a one-block-per-physics-frame admission budget. Separate admission and retention distances reduce cell churn on boundaries. No runtime file load or shader pipeline change is implied; this preview activates deterministic, bounded block data already in memory.
- **Batch spatially.** Per-block MultiMeshes group silhouettes, facade kits and bright signage; road batches are spatial bands. No lights or individual nodes for every window.
- **Prioritize readability.** Road class, visible signs, a north-up minimap (world −Z is north) and terrain changes create different navigation cues. Return to Garage (R on desktop) resets the craft to its cradle without reloading the scene.

References: [Insomniac's Sunset Overdrive streaming postmortem](https://www.gdcvault.com/play/1022268/Streaming-in-Sunset-Overdrive-s) for planning around high-speed streaming; [Epic's World Partition HLOD documentation](https://dev.epicgames.com/documentation/unreal-engine/world-partition-hierarchical-level-of-detail-in-unreal-engine) for the resident/detailed layers; [Godot's MultiMesh performance guide](https://docs.godotengine.org/en/stable/tutorials/performance/using_multimesh.html) for spatial batches. The implementation is original and uses no assets taken from those games.

## Test gates

```sh
godot --headless --editor --import
godot --headless --script res://tests/garage_touch_smoke.gd -- --touch-preview
godot --headless --script res://tests/city_network_smoke.gd
```

The network check validates connectivity, alternatives, the five districts, bridge count, skyway heights and residence on a simulated full-speed tour. The garage test uses touch input to leave the bay, changes cameras, resets and parks in the same scene. These do not measure GPU performance or certify every turn on an Android device.
