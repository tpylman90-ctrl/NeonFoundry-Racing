# World Atlas v71

Tap the driving minimap or the on-foot **World map** button (keyboard: **M**).
The map pauses roaming. **Resume** or **Esc** returns to where you were.
Timed events keep their existing race HUD and timing; the atlas is available
again once the event ends.

- Find places by name, map code, or the road listed in their details.
- Filter the index by Districts, Shops, Homes, Exploration, or Races.
- Tap a result or a map dot to center and zoom, and see the straight-line distance.
- Pan with a drag; use **+**, **−**, **Fit world**, or **My location**.
- **Set waypoint** puts an amber marker on the driving minimap. If the destination
  is outside the minimap, the amber arrow points toward it. It isn't turn-by-turn
  routing, and a race or story gate keeps its own marker. Waypoints are session-only.

Index entries come from the same place catalogs used in the world. Roadside
stops with actual access lanes use their parking endpoints, not building centers.
The map and index are 2D; opening them does not stream new world geometry. No controls, save format, or map geometry changed.

Headless launch and input test: `res://tests/world_map_smoke.gd -- --touch-preview`.
