# Trinity merged block pilot (v59)

Offline baker compiles an alternate building presentation for every eligible
urban tile in the Trinity feed. It expands the original stock box transforms
into one indexed static MeshInstance3D for a tile, sharing a concrete/masonry
surface and an opaque-glass surface under that same mesh. Original transforms,
vertex colors, silhouettes, and the live day/night materials are preserved.
The physics bodies, roads, storefront interiors, street furniture, terrain
and separate landmark details keep their existing objects.

"One object" does not mean one GPU draw: the two surfaces remain separate
material submissions. This deliberately does not create a new shader or
atlas. The original version already batches boxes by material using
MultiMesh. The merged variant may change CPU object overhead and culling
granularity, and costs additional baked mesh data. It might not improve
performance. This is a street experiment; the combined glass/shell object
doesn't use the original separate distant-glazing cutoff in full flight.

Use **Stream: Baked**, **Shadows: Near**, and **Detail: Adaptive**. Pick
**Blocks: Original** or **Blocks: Merged**, then tap **Route** to apply the
choice and reset the Metro window. Compare the same heading at street
height. The HUD exposes the number of merged blocks mounted and, after
finishing, full-route p99 and frame intervals at least 33 ms. The Route
toggle alternates headings; tap an extra time to match when needed.
The Depot button does not enable the merged presentation.

Bake schema 4 by running the existing bake_trinity_feed.gd script. The
bake uses the existing instanced placement buffers; lights, collision,
road building and streaming range are not retuned. Start-up windows for
both A/B modes use the baked feed during the explicit loading screen.
