# Neon Foundry Racing

This Godot project contains approved game content. Develop and review assets in the original Neon Foundry Racing workshop before bringing them here.

The first playable scene is the Foundry / 01 starter garage with the rear lounge, front workshop, and empty SD-02 cradle. Use WASD and mouse on desktop. On Android, move with the left thumb, look with the right thumb, and tap Low View to lower the camera.

## Open the project

Open `project.godot` and run the main scene. The branded launch screen leads to the main menu. Select **Enter Garage** to load the starter garage. The garage was verified with Godot 4.7.2. The Android preset targets ARM64 and retains the garage review renderer. Export with matching Godot templates and a local Android SDK/signing identity. Create the ignored `build/` directory before exporting to `build/Neon-Foundry-Racing.apk`.

Scene files are under `scenes/garage`, scripts under `scripts/garage`, and the approved runtime models under `assets/garage`.

## District drive prototype

From the main menu, enter the garage and walk toward the graybox craft. Tap **Enter Cockpit** or press E. On touch, drag on the left to steer and hold Throttle or Brake / Reverse on the right. On desktop, use WASD or arrows. Camera (C on desktop) switches between cockpit and chase views.

Follow the gold centerline out of the bay and up the viaduct. At the far cross street turn left, then return on the parallel road. At the near cross street turn toward the garage. Slow down near the SD-02 cradle and select **Park & Exit**.

The HUD displays the district, speed, observed FPS, and whether the next district was resident at the last boundary crossing. Peak crossing frame time is an approximate process-frame measurement, not GPU profiling. Phone performance must be measured on-device.

- `practice_world.gd` owns the shared roads, elevations, boundaries and streamed scene list.
- `scenes/world` contains the two separately loadable district scenes.
- The vehicle follows the road height profile with kinematic collision. This prototype has a new test controller, based on the existing control layout, and a graybox craft.
- This Android package installs alongside the approved launch build.
