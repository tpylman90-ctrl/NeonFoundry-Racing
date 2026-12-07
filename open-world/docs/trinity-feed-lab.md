# Trinity prebuilt feed pilot (v57)

The benchmark is a 1.067 km run along Arts & Tower District in the actual Free
Drive world, x=1050, z=2585–3652. Use the **Route** button (not Depot) to
restart at either end. The two directions share the same fixed route. The
restart carries Stream, Detail, Shadow, and daylight/night settings to a
fresh tile cache. Camera restarts in chase view.

Compare **Stream: Sliced** (the v56 baseline) and **Stream: Baked**, holding
**Detail: Adaptive**, **Shadows: Near**, and **City Kit: On**. After a restart,
wait a moment, then hold throttle without steering. The route label captures
full-route p99 frame intervals and counts intervals >=33 ms; the count of
baked attaches is also shown. Repeat back in the opposite direction. Use
the same direction, look, and altitude in both modes.

## What changed

- Plot, building, road, sidewalk and driveway phases in the 55-cell Trinity
  support window are produced by the same existing stock generator at build
  time. The baker saves stock transformed mesh arrays, packed instancing
  buffers, collision shapes, and state needed by later phases. No fake map.
- 256 m tile grid and near/horizon windows are unchanged. Each recipe has
  individual data pages for original batches and colliders. The threaded
  loader reads only data; the main thread creates render and collision
  resources from it in paced slices. Only complete tiles are mounted; road
  and collision are present before a tile is attached. No additional
  separate physics window or new low-poly skyline in this experiment.
- Baked predicts successive row boundaries only on the narrow Trinity route,
  up to 188 m ahead. Actual travel direction and x distance gate this path.
  Bounds, culling groups, geometry, and stock fallback are preserved.
  Terrain, nature placement, horizon geometry, non-Metro systems and
  renderer are unchanged. Cold starting cells still use the regular path.

## Reproduce

Restore/import the project as usual, then run the offline baker:
`godot --headless --path open-world --fixed-fps 60 --script res://tools/bake_trinity_feed.gd -- --touch-preview`.
Include `open-world/prebaked_feed` in the export (configured in the preset).
The generated binaries are not tracked; CI regenerates them and keeps its
manifest/log with results. Re-bake on engine upgrades because mesh vertex
bytes use the pinned Godot release's serialized surface format. Use the signed preview APK for real phone timing.

The headless route exercises actual physics in both directions, checks live
craft cells and contacts, compares final positions and samples packed recipe
geometry, transforms and planning inputs against stock. Its CPU callback
timings are never Android GPU/frame timing or raster verification.

## v58 route-button hotfix

Route and Depot restarts now keep the existing world, UI, and craft alive.
A loading cover ignores duplicate taps while the old Metro tiles are retired
and the new Metro window is prepared. It resets the Metro cache and run
measurements only; the wider region stays in memory. Presses and releases in
the touch regression follow the same game input handler used on Android.
