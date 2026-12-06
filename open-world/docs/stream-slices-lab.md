# Streaming slices and near shadows (v56)

This Free Drive preview keeps the v55 map, altitude-detail profiles, collider
coverage and tile grid. Three Stream choices: Stock; Staged, the v55
whole-phase prefetch baseline; and Sliced, the cooperative build candidate.
Sliced is active on the Depot approach only. Do not interpret it as a
map-wide streaming change.

The candidate allows a nominal 3.5 ms slice on each available physics tick.
It checks the time budget between rows, lots, yard rows, and driveway steps,
and prefetches up to 155 m ahead. It still creates the same mesh batches and
the same collision nodes and mounts only a complete tile. Atomic work such
as resource upload, mesh creation or a terrain pass can take longer than
3.5 ms. Prepared/partial tile storage is bounded to five. Reversal or leaving
the approach cancels unused work. The normal synchronous fallback is kept
if a predicted tile is not ready.

**Shadows: Near** is an independent switch, reducing the sun's maximum shadow
distance from 68 m to 42 m in Free Drive. The sun remains shadow-enabled;
we do not drop casters just because they are outside the main camera view,
since their shadows can land on screen. Near keeps the existing cascade
count, split ratios, lighting, and shadow fade settings.

## Phone tests

- Choose Detail Adaptive and leave **Shadows Stock** while comparing **Staged**
  versus **Sliced**. Use the Depot start button, wait for the reset to settle,
  hold throttle without steering, and try both directions. Compare Approach
  worst frame interval before comparing Depot. The button cycles directions.
- Keep your chosen Stream mode unchanged and try **Shadows Stock** versus
  **Shadows Near** on the same stretch and same Look. Check near shadows,
  p95, and draw calls. Headless tests validate the setting, not rendered savings.
- Settings survive a Depot reset, which starts with a fresh tile cache.

The GitHub Actions artifact includes raw headless samples, both directions,
geometry and collision comparisons, and regression logs.
