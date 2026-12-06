# Trinity visibility lab

The APK installs beside the game. In Free Drive, tap Detail: Stock / Ranged (desktop: H). Compare the same straight run, with the same craft, camera, and lighting. Keep the City Kit on. Run Stock, Ranged, then Stock again. Toggling clears the rolling p50/p95 window. The overlay also shows sampled draw calls, resident/horizon tiles and cumulative near-tile builds. These counters are not GPU time.

Ranged shortens visibility only for Metro fixtures, street-level furnishings, Neighborhood props, and freight doors. Roads, paint, barriers, terrain, collisions, shells and all glazing are unchanged. Range margins use hysteresis, not a transparent fade. Both states use the same assets, scene state and residency; cached tiles receive the active setting on attach. This tests detail distance, not occluder baking, tile-build scheduling, or lighting.

The headless workflow checks the policy at the Free Drive spawn and two later Trinity positions, including Dusk at 20 m. Its JSON and logs are scene-policy evidence, not proof of a gain in Android FPS.
