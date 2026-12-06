# Depot crossing lab (v54)
 
Isolated Android preview built from the v53 visibility test. Free Drive
defaults to Stream: Stock. The hours, weather, assets, placement, collision
shapes, light/shader settings and normal near/horizon tile budgets are not
changed by switching Stream. Detail: Stock and City Kit: On are the defaults;
leave both at the defaults when comparing.

## Matched phone runs

1. Enter Free Drive and tap **Depot: Face North**. This reloads Free Drive
   111 m before the intersection in the selected direction, in its stock
   daylight/camera state and with a fresh tile cache. The button now offers the
   opposite direction. Wait a moment for the spawn to settle.
2. Hold the accelerator straight across with no steering or lift. The overlay
   keeps the largest presentation-loop gap measured at the crossing, the approach peak, and the
   number of gaps at least 33 ms and cumulative prefetched attaches.
3. Tap the Depot button again for the opposite direction, settle, drive, and
   capture that result too. After the second Stock pass, switch to **Stream:
   Staged** and repeat both directions by tapping the Depot button.
   The stream choice survives Depot reloads. Desktop shortcuts: J and K.

The candidate primes one build phase per streaming tick just along the test
avenue; it will still use the stock build fallback if an expected tile is not
ready. Prepared objects stay out of render and physics until the full tile is
due. It never disables existing collisions, removes assets, or reduces view
distance. No campaign progress is involved. This preview is intentionally not
a map-wide rollout.

## Headless runner

With imported assets, run
`godot --headless --path open-world --fixed-fps 60 --script res://tests/depot_stream_smoke.gd -- --touch-preview`.
Set `NFR_DEPOT_REPORT` to a writable absolute path for JSON output. GitHub
publishes that output with logs. The sweep executes the actual driving physics
and checks the craft cell is resident throughout, no contacts, matching
geometry bounds/counts and collision shape counts, bounded prefetched tiles,
and removal of synchronous cold near-tile builds around the crossing. CPU
callback wall-clock measurements are not Android frame or GPU timings.
